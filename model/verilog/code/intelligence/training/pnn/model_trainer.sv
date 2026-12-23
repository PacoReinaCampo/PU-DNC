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
//              Peripheral-NTM for MPSoC                                      //
//              Neural Turing Machine for MPSoC                               //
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

// Accumulate PNN parameter gradients across the requested time samples.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module model_trainer #(
  // Data and control widths in bits.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // Clock and reset inputs.
  input clk,
  input rst,

  // Request and completion handshake.
  input        start,
  output logic ready,

  // Input transfer strobes for X.
  input x_in_t_enable,
  input x_in_x_enable,

  // Result transfer strobes for X.
  output logic x_out_t_enable,
  output logic x_out_x_enable,

  // Input transfer strobes for H.
  input h_in_t_enable,
  input h_in_l_enable,

  // Result transfer strobes for H.
  output logic h_out_t_enable,
  output logic h_out_l_enable,

  // Result transfer strobes for W.
  output logic w_out_l_enable,
  output logic w_out_x_enable,

  // Result transfer strobes for B.
  output logic b_out_l_enable,

  // Active dimension limits for the streamed operands.
  input [CONTROL_SIZE-1:0] size_t_in,
  input [CONTROL_SIZE-1:0] size_x_in,
  input [CONTROL_SIZE-1:0] size_l_in,

  // Input streams starting with X.
  input [DATA_SIZE-1:0] x_in,
  input [DATA_SIZE-1:0] h_in,

  // Weight and bias results from the controller update.
  output logic [DATA_SIZE-1:0] w_out,
  output logic [DATA_SIZE-1:0] b_out
);

  import model_arithmetic_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  // Functionality

  // dW = sum over t of dh[t,l]*x[t,x]. db = sum over t of dh[t,l].
  // Use unit time steps and a zero initial derivative.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [3:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_DIFFERENCE,
    STATE_WEIGHT_START,
    STATE_WEIGHT_SUM,
    STATE_WEIGHT_STORE,
    STATE_BIAS_START,
    STATE_BIAS_SUM,
    STATE_BIAS_STORE
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                 current_state;
  // Active dimension bounds for local loops.
  logic            [        $clog2(MAX_DIM+1)-1:0] len_t;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_x;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_l;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_t;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_x;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_x;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_x_1;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_h;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_h_1;

  // Accumulate the weight terms.
  dnc_word acc_weight;
  dnc_word acc_bias;
  dnc_word x_buf      [0:MAX_DIM*MAX_DIM-1];
  dnc_word h_buf      [0:MAX_DIM*MAX_DIM-1];
  dnc_word delta_buf  [0:MAX_DIM*MAX_DIM-1];


  // Sequence the trainer datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      x_out_t_enable <= 1'b0;
      x_out_x_enable <= 1'b0;
      w_out_l_enable <= 1'b0;
      w_out_x_enable <= 1'b0;
      b_out_l_enable <= 1'b0;
      w_out          <= ZERO_DATA;
      b_out          <= ZERO_DATA;
      h_out_t_enable <= 1'b0;
      h_out_l_enable <= 1'b0;
      idx_l          <= 0;
      idx_t          <= 0;
      idx_x          <= 0;
      len_t          <= 0;
      len_x          <= 0;
      len_l          <= 0;
      count_x        <= 0;
      pos_x_1        <= 0;
      count_h        <= 0;
      pos_h_1        <= 0;
    end else begin
      ready          <= 1'b0;
      x_out_t_enable <= 1'b0;
      x_out_x_enable <= 1'b0;
      w_out_l_enable <= 1'b0;
      w_out_x_enable <= 1'b0;
      b_out_l_enable <= 1'b0;
      h_out_t_enable <= 1'b0;
      h_out_l_enable <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_t <= size_t_in;
            len_x <= size_x_in;
            len_l <= size_l_in;
            idx_l <= 0;
            idx_t <= 0;
            idx_x <= 0;
            if (size_t_in == 0 || size_x_in == 0 || size_l_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_x        <= 0;
              pos_x_1        <= 0;
              x_out_t_enable <= 1'b1;
              x_out_x_enable <= 1'b1;
              count_h        <= 0;
              pos_h_1        <= 0;
              h_out_t_enable <= 1'b1;
              h_out_l_enable <= 1'b1;
              current_state  <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_x < len_t * len_x && x_in_x_enable == 1'b1 && (x_in_t_enable == 1'b1 || pos_x_1 != 0)) begin
            x_buf[count_x] <= x_in;
            count_x        <= count_x + 1;
            if (count_x + 1 < len_t * len_x) begin
              if (pos_x_1 + 1 == len_x) begin
                x_out_t_enable <= 1'b1;
              end
              x_out_x_enable <= 1'b1;
            end
            if (pos_x_1 + 1 == len_x) begin
              pos_x_1 <= 0;
            end else begin
              pos_x_1 <= pos_x_1 + 1;
            end
          end
          if (count_h < len_t * len_l && h_in_l_enable == 1'b1 && (h_in_t_enable == 1'b1 || pos_h_1 != 0)) begin
            h_buf[count_h] <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_t * len_l) begin
              if (pos_h_1 + 1 == len_l) begin
                h_out_t_enable <= 1'b1;
              end
              h_out_l_enable <= 1'b1;
            end
            if (pos_h_1 + 1 == len_l) begin
              pos_h_1 <= 0;
            end else begin
              pos_h_1 <= pos_h_1 + 1;
            end
          end
          if (count_x == len_t * len_x && count_h == len_t * len_l) begin
            current_state <= STATE_DIFFERENCE;
          end
        end

        STATE_DIFFERENCE: begin
          if (idx_t == 0) begin
            delta_buf[int'(idx_t)*int'(len_l)+int'(idx_l)] <= ZERO_DATA;
          end else begin
            delta_buf[int'(idx_t)*int'(len_l)+int'(idx_l)] <=
              fp_sub(h_buf[int'(idx_t)*int'(len_l)+int'(idx_l)], h_buf[(int'(idx_t)-1)*int'(len_l)+int'(idx_l)]);
          end
          if (idx_l + 1 == len_l) begin
            idx_l <= 0;
            if (idx_t + 1 == len_t) begin
              idx_t         <= 0;
              current_state <= STATE_WEIGHT_START;
            end else begin
              idx_t <= idx_t + 1;
            end
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        STATE_WEIGHT_START: begin
          acc_weight    <= ZERO_DATA;
          current_state <= STATE_WEIGHT_SUM;
        end

        STATE_WEIGHT_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(total, fp_mul(delta_buf[int'(sample)*int'(len_l)+int'(idx_l)],
                                       x_buf[int'(sample)*int'(len_x)+int'(idx_x)]));
          acc_weight    <= total;
          current_state <= STATE_WEIGHT_STORE;
        end

        STATE_WEIGHT_STORE: begin
          w_out <= acc_weight;
          if (idx_x == 0) begin
            w_out_l_enable <= 1'b1;
          end
          w_out_x_enable <= 1'b1;
          if (idx_x + 1 == len_x) begin
            idx_x <= 0;
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_BIAS_START;
            end else begin
              idx_l         <= idx_l + 1;
              current_state <= STATE_WEIGHT_START;
            end
          end else begin
            idx_x         <= idx_x + 1;
            current_state <= STATE_WEIGHT_START;
          end
        end

        STATE_BIAS_START: begin
          acc_bias      <= ZERO_DATA;
          current_state <= STATE_BIAS_SUM;
        end

        STATE_BIAS_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(total, delta_buf[int'(sample)*int'(len_l)+int'(idx_l)]);
          acc_bias      <= total;
          current_state <= STATE_BIAS_STORE;
        end

        STATE_BIAS_STORE: begin
          b_out          <= acc_bias;
          b_out_l_enable <= 1'b1;
          if (idx_l + 1 == len_l) begin
            idx_l         <= 0;
            current_state <= STATE_STARTER;
            ready         <= 1'b1;
          end else begin
            idx_l         <= idx_l + 1;
            current_state <= STATE_BIAS_START;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : model_trainer
