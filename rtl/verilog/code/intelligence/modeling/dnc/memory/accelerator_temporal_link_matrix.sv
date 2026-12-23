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

// Compute the temporal link matrix from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_temporal_link_matrix #(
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
  input  wire  l_in_g_enable,
  input  wire  l_in_j_enable,
  input  wire  w_in_enable,
  input  wire  p_in_enable,
  output logic w_out_enable,
  output logic p_out_enable,
  output logic l_out_g_enable,
  output logic l_out_j_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_n_in,
  input  wire  [   DATA_SIZE-1:0] l_in,
  input  wire  [   DATA_SIZE-1:0] w_in,
  input  wire  [   DATA_SIZE-1:0] p_in,
  output logic [   DATA_SIZE-1:0] l_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Update temporal links with zero diagonal. L_OUT enables qualify results.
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
  logic            [        $clog2(MAX_DIM+1)-1:0] len_n;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_g;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_j;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_l;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_l_1;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_w;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_p;

  // Buffered l values.
  dnc_word l_buf[0:MAX_DIM*MAX_DIM-1];
  dnc_word w_buf[        0:MAX_DIM-1];
  dnc_word p_buf[        0:MAX_DIM-1];


  // Sequence the temporal link matrix datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      w_out_enable   <= 1'b0;
      p_out_enable   <= 1'b0;
      l_out_g_enable <= 1'b0;
      l_out_j_enable <= 1'b0;
      l_out          <= ZERO_DATA;
      idx_g          <= 0;
      idx_j          <= 0;
      len_n          <= 0;
      count_l        <= 0;
      pos_l_1        <= 0;
      count_w        <= 0;
      count_p        <= 0;
    end else begin
      ready          <= 1'b0;
      w_out_enable   <= 1'b0;
      p_out_enable   <= 1'b0;
      l_out_g_enable <= 1'b0;
      l_out_j_enable <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_n <= size_n_in;
            idx_g <= 0;
            idx_j <= 0;
            if (size_n_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_l       <= 0;
              pos_l_1       <= 0;
              count_w       <= 0;
              w_out_enable  <= 1'b1;
              count_p       <= 0;
              p_out_enable  <= 1'b1;
              current_state <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_l < len_n * len_n && l_in_j_enable == 1'b1 && (l_in_g_enable == 1'b1 || pos_l_1 != 0)) begin
            l_buf[count_l] <= l_in;
            count_l        <= count_l + 1;
            if (pos_l_1 + 1 == len_n) begin
              pos_l_1 <= 0;
            end else begin
              pos_l_1 <= pos_l_1 + 1;
            end
          end
          if (count_w < len_n && w_in_enable == 1'b1) begin
            w_buf[count_w] <= w_in;
            count_w        <= count_w + 1;
            if (count_w + 1 < len_n) begin
              w_out_enable <= 1'b1;
            end
          end
          if (count_p < len_n && p_in_enable == 1'b1) begin
            p_buf[count_p] <= p_in;
            count_p        <= count_p + 1;
            if (count_p + 1 < len_n) begin
              p_out_enable <= 1'b1;
            end
          end
          if (count_l == len_n * len_n && count_w == len_n && count_p == len_n) begin
            current_state <= STATE_OUTPUT;
          end
        end

        STATE_OUTPUT: begin
          if (idx_g == idx_j) begin
            l_out <= ZERO_DATA;
          end else begin
            l_out <= fp_add(
              fp_mul(
                fp_sub(fp_sub(ONE_DATA, w_buf[idx_g]), w_buf[idx_j]), l_buf[int'(idx_g)*int'(len_n)+int'(idx_j)]
              ),
              fp_mul(
                w_buf[idx_g], p_buf[idx_j])
            );
          end
          if (idx_j == 0) begin
            l_out_g_enable <= 1'b1;
          end
          l_out_j_enable <= 1'b1;
          if (idx_j + 1 == len_n) begin
            idx_j <= 0;
            if (idx_g + 1 == len_n) begin
              idx_g         <= 0;
              current_state <= STATE_STARTER;
              ready         <= 1'b1;
            end else begin
              idx_g <= idx_g + 1;
            end
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_temporal_link_matrix
