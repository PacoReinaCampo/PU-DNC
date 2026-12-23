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

// Compute the output vector from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_output_vector #(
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
  input  wire  p_in_i_enable,
  input  wire  p_in_y_enable,
  input  wire  p_in_k_enable,
  output logic p_out_i_enable,
  output logic p_out_y_enable,
  output logic p_out_k_enable,
  input  wire  r_in_i_enable,
  input  wire  r_in_k_enable,
  output logic r_out_i_enable,
  output logic r_out_k_enable,
  input  wire  q_in_y_enable,
  input  wire  q_in_l_enable,
  output logic q_out_y_enable,
  output logic q_out_l_enable,
  input  wire  h_in_enable,
  output logic h_out_enable,
  output logic y_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_y_in,
  input  wire  [CONTROL_SIZE-1:0] size_l_in,
  input  wire  [CONTROL_SIZE-1:0] size_w_in,
  input  wire  [CONTROL_SIZE-1:0] size_r_in,
  input  wire  [   DATA_SIZE-1:0] p_in,
  input  wire  [   DATA_SIZE-1:0] r_in,
  input  wire  [   DATA_SIZE-1:0] q_in,
  input  wire  [   DATA_SIZE-1:0] h_in,
  output logic [   DATA_SIZE-1:0] y_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // y = P*r + Q*h.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [2:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_OUTPUT_START,
    STATE_OUTPUT_READ,
    STATE_OUTPUT_HIDDEN,
    STATE_OUTPUT_VALID
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                         current_state;
  // Active dimension bounds for local loops.
  logic            [                $clog2(MAX_DIM+1)-1:0] len_y;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_l;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_w;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_y;
  logic            [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_p;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_p_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_p_2;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_r;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_r_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_q;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_q_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] count_h;

  // Output projection and source buffers.
  dnc_word projection;
  dnc_word p_buf      [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word r_buf      [        0:MAX_DIM*MAX_DIM-1];
  dnc_word q_buf      [        0:MAX_DIM*MAX_DIM-1];
  dnc_word h_buf      [                0:MAX_DIM-1];


  // Sequence the output vector datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      p_out_i_enable <= 1'b0;
      p_out_y_enable <= 1'b0;
      p_out_k_enable <= 1'b0;
      r_out_i_enable <= 1'b0;
      r_out_k_enable <= 1'b0;
      q_out_y_enable <= 1'b0;
      q_out_l_enable <= 1'b0;
      h_out_enable   <= 1'b0;
      y_out_enable   <= 1'b0;
      y_out          <= ZERO_DATA;
      idx_i          <= 0;
      idx_k          <= 0;
      idx_l          <= 0;
      idx_y          <= 0;
      len_y          <= 0;
      len_l          <= 0;
      len_w          <= 0;
      len_r          <= 0;
      count_p        <= 0;
      pos_p_1        <= 0;
      pos_p_2        <= 0;
      count_r        <= 0;
      pos_r_1        <= 0;
      count_q        <= 0;
      pos_q_1        <= 0;
      count_h        <= 0;
    end else begin
      ready          <= 1'b0;
      p_out_i_enable <= 1'b0;
      p_out_y_enable <= 1'b0;
      p_out_k_enable <= 1'b0;
      r_out_i_enable <= 1'b0;
      r_out_k_enable <= 1'b0;
      q_out_y_enable <= 1'b0;
      q_out_l_enable <= 1'b0;
      h_out_enable   <= 1'b0;
      y_out_enable   <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_y <= size_y_in;
            len_l <= size_l_in;
            len_w <= size_w_in;
            len_r <= size_r_in;
            idx_i <= 0;
            idx_k <= 0;
            idx_l <= 0;
            idx_y <= 0;
            if (size_y_in == 0 || size_l_in == 0 || size_w_in == 0 || size_r_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_p        <= 0;
              pos_p_1        <= 0;
              pos_p_2        <= 0;
              p_out_i_enable <= 1'b1;
              p_out_y_enable <= 1'b1;
              p_out_k_enable <= 1'b1;
              count_r        <= 0;
              pos_r_1        <= 0;
              r_out_i_enable <= 1'b1;
              r_out_k_enable <= 1'b1;
              count_q        <= 0;
              pos_q_1        <= 0;
              q_out_y_enable <= 1'b1;
              q_out_l_enable <= 1'b1;
              count_h        <= 0;
              h_out_enable   <= 1'b1;
              current_state  <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_p < len_r * len_y * len_w && p_in_k_enable == 1'b1 &&
              (p_in_i_enable == 1'b1 || pos_p_1 != 0 || pos_p_2 != 0) && (p_in_y_enable == 1'b1 || pos_p_2 != 0)) begin
            p_buf[count_p] <= p_in;
            count_p        <= count_p + 1;
            if (count_p + 1 < len_r * len_y * len_w) begin
              if (pos_p_1 + 1 == len_y && pos_p_2 + 1 == len_w) begin
                p_out_i_enable <= 1'b1;
              end
              if (pos_p_2 + 1 == len_w) begin
                p_out_y_enable <= 1'b1;
              end
              p_out_k_enable <= 1'b1;
            end
            if (pos_p_2 + 1 == len_w) begin
              pos_p_2 <= 0;
              if (pos_p_1 + 1 == len_y) begin
                pos_p_1 <= 0;
              end else begin
                pos_p_1 <= pos_p_1 + 1;
              end
            end else begin
              pos_p_2 <= pos_p_2 + 1;
            end
          end
          if (count_r < len_r * len_w && r_in_k_enable == 1'b1 && (r_in_i_enable == 1'b1 || pos_r_1 != 0)) begin
            r_buf[count_r] <= r_in;
            count_r        <= count_r + 1;
            if (count_r + 1 < len_r * len_w) begin
              if (pos_r_1 + 1 == len_w) begin
                r_out_i_enable <= 1'b1;
              end
              r_out_k_enable <= 1'b1;
            end
            if (pos_r_1 + 1 == len_w) begin
              pos_r_1 <= 0;
            end else begin
              pos_r_1 <= pos_r_1 + 1;
            end
          end
          if (count_q < len_y * len_l && q_in_l_enable == 1'b1 && (q_in_y_enable == 1'b1 || pos_q_1 != 0)) begin
            q_buf[count_q] <= q_in;
            count_q        <= count_q + 1;
            if (count_q + 1 < len_y * len_l) begin
              if (pos_q_1 + 1 == len_l) begin
                q_out_y_enable <= 1'b1;
              end
              q_out_l_enable <= 1'b1;
            end
            if (pos_q_1 + 1 == len_l) begin
              pos_q_1 <= 0;
            end else begin
              pos_q_1 <= pos_q_1 + 1;
            end
          end
          if (count_h < len_l && h_in_enable == 1'b1) begin
            h_buf[count_h] <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_l) begin
              h_out_enable <= 1'b1;
            end
          end
          if (count_p == len_r * len_y * len_w && count_r == len_r * len_w && count_q == len_y * len_l &&
              count_h == len_l) begin
            current_state <= STATE_OUTPUT_START;
          end
        end

        STATE_OUTPUT_START: begin
          // Project the read vectors and hidden state.
          projection    <= ZERO_DATA;
          current_state <= STATE_OUTPUT_READ;
        end

        STATE_OUTPUT_READ: begin
          projection <= fp_add(
            projection,
            fp_mul(
              p_buf[(int'(idx_i)*int'(len_y)+int'(idx_y))*int'(len_w)+int'(idx_k)],
              r_buf[int'(idx_i)*int'(len_w)+int'(idx_k)])
          );
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_OUTPUT_HIDDEN;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        STATE_OUTPUT_HIDDEN: begin
          projection <= fp_add(projection, fp_mul(q_buf[int'(idx_y)*int'(len_l)+int'(idx_l)], h_buf[idx_l]));
          if (idx_l + 1 == len_l) begin
            idx_l         <= 0;
            current_state <= STATE_OUTPUT_VALID;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        STATE_OUTPUT_VALID: begin
          y_out        <= projection;
          y_out_enable <= 1'b1;
          if (idx_y + 1 == len_y) begin
            idx_y         <= 0;
            current_state <= STATE_STARTER;
            ready         <= 1'b1;
          end else begin
            idx_y         <= idx_y + 1;
            current_state <= STATE_OUTPUT_START;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_output_vector
