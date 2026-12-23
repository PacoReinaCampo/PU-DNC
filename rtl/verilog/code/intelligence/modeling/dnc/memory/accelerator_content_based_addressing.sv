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

// Compute the content based addressing from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_content_based_addressing #(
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
  input  wire  k_in_enable,
  output logic k_out_enable,
  input  wire  m_in_i_enable,
  input  wire  m_in_j_enable,
  output logic m_out_i_enable,
  output logic m_out_j_enable,
  output logic c_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_i_in,
  input  wire  [CONTROL_SIZE-1:0] size_j_in,
  input  wire  [   DATA_SIZE-1:0] k_in,
  input  wire  [   DATA_SIZE-1:0] beta_in,
  input  wire  [   DATA_SIZE-1:0] m_in,
  output logic [   DATA_SIZE-1:0] c_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // C = softmax(beta*cosine(k, M)).
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [3:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_CONTENT_START,
    STATE_CONTENT_COSINE,
    STATE_CONTENT_STORE,
    STATE_CONTENT_FIRST,
    STATE_CONTENT_MAXIMUM,
    STATE_CONTENT_EXPONENT,
    STATE_CONTENT_SUM,
    STATE_CONTENT_DIVIDE,
    STATE_OUTPUT
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                 current_state;
  // Active dimension bounds for local loops.
  logic            [        $clog2(MAX_DIM+1)-1:0] len_i;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_j;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_j;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_k;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_m;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_m_1;

  // Buffered beta values.
  dnc_word beta_buf;
  dnc_word content_dot;
  dnc_word content_square;
  dnc_word content_norm;
  dnc_word content_max;
  dnc_word content_total;
  dnc_word k_buf          [        0:MAX_DIM-1];
  dnc_word m_buf          [0:MAX_DIM*MAX_DIM-1];
  dnc_word result_buf     [        0:MAX_DIM-1];
  dnc_word content_score  [        0:MAX_DIM-1];


  // Sequence the content based addressing datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      k_out_enable   <= 1'b0;
      m_out_i_enable <= 1'b0;
      m_out_j_enable <= 1'b0;
      c_out_enable   <= 1'b0;
      c_out          <= ZERO_DATA;
      idx_j          <= 0;
      idx_k          <= 0;
      len_i          <= 0;
      len_j          <= 0;
      count_k        <= 0;
      count_m        <= 0;
      pos_m_1        <= 0;
    end else begin
      ready          <= 1'b0;
      k_out_enable   <= 1'b0;
      m_out_i_enable <= 1'b0;
      m_out_j_enable <= 1'b0;
      c_out_enable   <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_i <= size_i_in;
            len_j <= size_j_in;
            idx_j <= 0;
            idx_k <= 0;
            if (size_i_in == 0 || size_j_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_k        <= 0;
              k_out_enable   <= 1'b1;
              count_m        <= 0;
              pos_m_1        <= 0;
              m_out_i_enable <= 1'b1;
              m_out_j_enable <= 1'b1;
              beta_buf       <= beta_in;
              current_state  <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_k < len_j && k_in_enable == 1'b1) begin
            k_buf[count_k] <= k_in;
            count_k        <= count_k + 1;
            if (count_k + 1 < len_j) begin
              k_out_enable <= 1'b1;
            end
          end
          if (count_m < len_i * len_j && m_in_j_enable == 1'b1 && (m_in_i_enable == 1'b1 || pos_m_1 != 0)) begin
            m_buf[count_m] <= m_in;
            count_m        <= count_m + 1;
            if (count_m + 1 < len_i * len_j) begin
              if (pos_m_1 + 1 == len_j) begin
                m_out_i_enable <= 1'b1;
              end
              m_out_j_enable <= 1'b1;
            end
            if (pos_m_1 + 1 == len_j) begin
              pos_m_1 <= 0;
            end else begin
              pos_m_1 <= pos_m_1 + 1;
            end
          end
          if (count_k == len_j && count_m == len_i * len_j) begin
            current_state <= STATE_CONTENT_START;
          end
        end

        STATE_CONTENT_START: begin
          // Content score = strength times cosine similarity.
          content_dot    <= ZERO_DATA;
          content_square <= ZERO_DATA;
          content_norm   <= ZERO_DATA;
          current_state  <= STATE_CONTENT_COSINE;
        end

        STATE_CONTENT_COSINE: begin
          content_dot <= fp_add(content_dot, fp_mul(k_buf[idx_k], m_buf[int'(idx_j)*int'(len_j)+int'(idx_k)]));
          content_square <= fp_add(content_square, fp_mul(k_buf[idx_k], k_buf[idx_k]));
          content_norm <= fp_add(
            content_norm, fp_mul(m_buf[int'(idx_j)*int'(len_j)+int'(idx_k)], m_buf[int'(idx_j)*int'(len_j)+int'(idx_k)])
          );
          if (idx_k + 1 == len_j) begin
            idx_k         <= 0;
            current_state <= STATE_CONTENT_STORE;
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        STATE_CONTENT_STORE: begin
          content_score[idx_j] <= fp_mul(beta_buf, fp_div(content_dot, fp_sqrt(fp_mul(content_square, content_norm))));
          if (idx_j + 1 == len_i) begin
            idx_j         <= 0;
            current_state <= STATE_CONTENT_FIRST;
          end else begin
            idx_j         <= idx_j + 1;
            current_state <= STATE_CONTENT_START;
          end
        end

        STATE_CONTENT_FIRST: begin
          content_max   <= content_score[0];
          content_total <= ZERO_DATA;
          current_state <= STATE_CONTENT_MAXIMUM;
        end

        STATE_CONTENT_MAXIMUM: begin
          if (fp_less(content_max, content_score[idx_j])) begin
            content_max <= content_score[idx_j];
          end
          if (idx_j + 1 == len_i) begin
            idx_j         <= 0;
            current_state <= STATE_CONTENT_EXPONENT;
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        STATE_CONTENT_EXPONENT: begin
          content_score[idx_j] <= exp_negative(fp_sub(content_max, content_score[idx_j]));
          if (idx_j + 1 == len_i) begin
            idx_j         <= 0;
            current_state <= STATE_CONTENT_SUM;
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        STATE_CONTENT_SUM: begin
          content_total <= fp_add(content_total, content_score[idx_j]);
          if (idx_j + 1 == len_i) begin
            idx_j         <= 0;
            current_state <= STATE_CONTENT_DIVIDE;
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        STATE_CONTENT_DIVIDE: begin
          result_buf[idx_j] <= fp_div(content_score[idx_j], content_total);
          if (idx_j + 1 == len_i) begin
            idx_j         <= 0;
            current_state <= STATE_OUTPUT;
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        STATE_OUTPUT: begin
          c_out        <= result_buf[idx_j];
          c_out_enable <= 1'b1;
          if (idx_j + 1 == len_i) begin
            idx_j         <= 0;
            current_state <= STATE_STARTER;
            ready         <= 1'b1;
          end else begin
            idx_j <= idx_j + 1;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_content_based_addressing
