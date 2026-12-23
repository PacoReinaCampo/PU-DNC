////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              Peripheral-DNC for MPSoC                                      //
//              Differentiable Neural Computer for MPSoC                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2020-2021 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

// Compute the read weighting from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_read_weighting #(
  // Data and control widths in bits.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // Clock and reset inputs.
  input wire clk,
  input wire rst,

  // Request and completion handshake.
  input  wire  start,
  output logic ready,
  input  wire  pi_in_i_enable,
  input  wire  pi_in_p_enable,
  output logic pi_out_i_enable,
  output logic pi_out_p_enable,
  input  wire  b_in_i_enable,
  input  wire  b_in_j_enable,
  output logic b_out_i_enable,
  output logic b_out_j_enable,
  input  wire  c_in_i_enable,
  input  wire  c_in_j_enable,
  output logic c_out_i_enable,
  output logic c_out_j_enable,
  input  wire  f_in_i_enable,
  input  wire  f_in_j_enable,
  output logic f_out_i_enable,
  output logic f_out_j_enable,
  output logic w_out_i_enable,
  output logic w_out_j_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_r_in,
  input  wire  [CONTROL_SIZE-1:0] size_n_in,
  input  wire  [   DATA_SIZE-1:0] pi_in,
  input  wire  [   DATA_SIZE-1:0] b_in,
  input  wire  [   DATA_SIZE-1:0] c_in,
  input  wire  [   DATA_SIZE-1:0] f_in,
  output logic [   DATA_SIZE-1:0] w_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Read modes select backward, content and forward weights, respectively.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [1:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_OUTPUT
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                 current_state;
  // Active dimension bounds for local loops.
  logic            [        $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_n;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_j;
  logic            [      $clog2(MAX_DIM*3+1)-1:0] count_pi;
  logic            [              $clog2(3+1)-1:0] pos_pi_1;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_b;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_b_1;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_c;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_c_1;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_f;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_f_1;

  // Buffered pi values.
  dnc_word pi_buf[      0:MAX_DIM*3-1];
  dnc_word b_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word c_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word f_buf [0:MAX_DIM*MAX_DIM-1];


  // Sequence the read weighting datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state   <= STATE_STARTER;
      ready           <= 1'b0;
      pi_out_i_enable <= 1'b0;
      pi_out_p_enable <= 1'b0;
      b_out_i_enable  <= 1'b0;
      b_out_j_enable  <= 1'b0;
      c_out_i_enable  <= 1'b0;
      c_out_j_enable  <= 1'b0;
      f_out_i_enable  <= 1'b0;
      f_out_j_enable  <= 1'b0;
      w_out_i_enable  <= 1'b0;
      w_out_j_enable  <= 1'b0;
      w_out           <= ZERO_DATA;
      idx_i           <= 0;
      idx_j           <= 0;
      len_r           <= 0;
      len_n           <= 0;
      count_pi        <= 0;
      pos_pi_1        <= 0;
      count_b         <= 0;
      pos_b_1         <= 0;
      count_c         <= 0;
      pos_c_1         <= 0;
      count_f         <= 0;
      pos_f_1         <= 0;
    end else begin
      ready           <= 1'b0;
      pi_out_i_enable <= 1'b0;
      pi_out_p_enable <= 1'b0;
      b_out_i_enable  <= 1'b0;
      b_out_j_enable  <= 1'b0;
      c_out_i_enable  <= 1'b0;
      c_out_j_enable  <= 1'b0;
      f_out_i_enable  <= 1'b0;
      f_out_j_enable  <= 1'b0;
      w_out_i_enable  <= 1'b0;
      w_out_j_enable  <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_r <= size_r_in;
            len_n <= size_n_in;
            idx_i <= 0;
            idx_j <= 0;
            if (size_r_in == 0 || size_n_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_pi        <= 0;
              pos_pi_1        <= 0;
              pi_out_i_enable <= 1'b1;
              pi_out_p_enable <= 1'b1;
              count_b         <= 0;
              pos_b_1         <= 0;
              b_out_i_enable  <= 1'b1;
              b_out_j_enable  <= 1'b1;
              count_c         <= 0;
              pos_c_1         <= 0;
              c_out_i_enable  <= 1'b1;
              c_out_j_enable  <= 1'b1;
              count_f         <= 0;
              pos_f_1         <= 0;
              f_out_i_enable  <= 1'b1;
              f_out_j_enable  <= 1'b1;
              current_state   <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_pi < len_r * 3 && pi_in_p_enable == 1'b1 && (pi_in_i_enable == 1'b1 || pos_pi_1 != 0)) begin
            pi_buf[count_pi] <= pi_in;
            count_pi         <= count_pi + 1;
            if (count_pi + 1 < len_r * 3) begin
              if (pos_pi_1 + 1 == 3) begin
                pi_out_i_enable <= 1'b1;
              end
              pi_out_p_enable <= 1'b1;
            end
            if (pos_pi_1 + 1 == 3) begin
              pos_pi_1 <= 0;
            end else begin
              pos_pi_1 <= pos_pi_1 + 1;
            end
          end
          if (count_b < len_r * len_n && b_in_j_enable == 1'b1 && (b_in_i_enable == 1'b1 || pos_b_1 != 0)) begin
            b_buf[count_b] <= b_in;
            count_b        <= count_b + 1;
            if (count_b + 1 < len_r * len_n) begin
              if (pos_b_1 + 1 == len_n) begin
                b_out_i_enable <= 1'b1;
              end
              b_out_j_enable <= 1'b1;
            end
            if (pos_b_1 + 1 == len_n) begin
              pos_b_1 <= 0;
            end else begin
              pos_b_1 <= pos_b_1 + 1;
            end
          end
          if (count_c < len_r * len_n && c_in_j_enable == 1'b1 && (c_in_i_enable == 1'b1 || pos_c_1 != 0)) begin
            c_buf[count_c] <= c_in;
            count_c        <= count_c + 1;
            if (count_c + 1 < len_r * len_n) begin
              if (pos_c_1 + 1 == len_n) begin
                c_out_i_enable <= 1'b1;
              end
              c_out_j_enable <= 1'b1;
            end
            if (pos_c_1 + 1 == len_n) begin
              pos_c_1 <= 0;
            end else begin
              pos_c_1 <= pos_c_1 + 1;
            end
          end
          if (count_f < len_r * len_n && f_in_j_enable == 1'b1 && (f_in_i_enable == 1'b1 || pos_f_1 != 0)) begin
            f_buf[count_f] <= f_in;
            count_f        <= count_f + 1;
            if (count_f + 1 < len_r * len_n) begin
              if (pos_f_1 + 1 == len_n) begin
                f_out_i_enable <= 1'b1;
              end
              f_out_j_enable <= 1'b1;
            end
            if (pos_f_1 + 1 == len_n) begin
              pos_f_1 <= 0;
            end else begin
              pos_f_1 <= pos_f_1 + 1;
            end
          end
          if (count_pi == len_r * 3 && count_b == len_r * len_n && count_c == len_r * len_n &&
              count_f == len_r * len_n) begin
            current_state <= STATE_OUTPUT;
          end
        end

        STATE_OUTPUT: begin
          w_out <= fp_add(
            fp_add(
              fp_mul(
                pi_buf[int'(idx_i)*3+0], b_buf[int'(idx_i)*int'(len_n)+int'(idx_j)]
              ),
              fp_mul(
                pi_buf[int'(idx_i)*3+1], c_buf[int'(idx_i)*int'(len_n)+int'(idx_j)])
            ),
            fp_mul(
              pi_buf[int'(idx_i)*3+2], f_buf[int'(idx_i)*int'(len_n)+int'(idx_j)])
          );
          if (idx_j == 0) begin
            w_out_i_enable <= 1'b1;
          end
          w_out_j_enable <= 1'b1;
          if (idx_j + 1 == len_n) begin
            idx_j <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= 1'b1;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_read_weighting
