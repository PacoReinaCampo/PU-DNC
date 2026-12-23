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

// Compute the LSTM hidden vector from the enabled input streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_hidden_gate_vector #(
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
  input  wire  s_in_enable,
  input  wire  o_in_enable,
  output logic s_out_enable,
  output logic o_out_enable,
  output logic h_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_l_in,
  input  wire  [   DATA_SIZE-1:0] s_in,
  input  wire  [   DATA_SIZE-1:0] o_in,
  output logic [   DATA_SIZE-1:0] h_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // h[t] = o[t]*tanh(s[t]).
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [1:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_HIDDEN
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                         current_state;
  // Active dimension bounds for local loops.
  logic            [$clog2(MAX_DIM+1)-1:0] len_l;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [$clog2(MAX_DIM+1)-1:0] count_s;
  logic            [$clog2(MAX_DIM+1)-1:0] count_o;

  // Buffered s values.
  dnc_word s_buf[0:MAX_DIM-1];
  dnc_word o_buf[0:MAX_DIM-1];


  // Sequence the hidden gate vector datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state <= STATE_STARTER;
      ready         <= 1'b0;
      s_out_enable  <= 1'b0;
      o_out_enable  <= 1'b0;
      h_out_enable  <= 1'b0;
      h_out         <= ZERO_DATA;
      idx_l         <= 0;
      len_l         <= 0;
      count_s       <= 0;
      count_o       <= 0;
    end else begin
      ready        <= 1'b0;
      s_out_enable <= 1'b0;
      o_out_enable <= 1'b0;
      h_out_enable <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_l <= size_l_in;
            idx_l <= 0;
            if (size_l_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_s       <= 0;
              s_out_enable  <= 1'b1;
              count_o       <= 0;
              o_out_enable  <= 1'b1;
              current_state <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_s < len_l && s_in_enable == 1'b1) begin
            s_buf[count_s] <= s_in;
            count_s        <= count_s + 1;
            if (count_s + 1 < len_l) begin
              s_out_enable <= 1'b1;
            end
          end
          if (count_o < len_l && o_in_enable == 1'b1) begin
            o_buf[count_o] <= o_in;
            count_o        <= count_o + 1;
            if (count_o + 1 < len_l) begin
              o_out_enable <= 1'b1;
            end
          end
          if (count_s == len_l && count_o == len_l) begin
            current_state <= STATE_HIDDEN;
          end
        end

        STATE_HIDDEN: begin
          h_out        <= fp_mul(o_buf[idx_l], fp_tanh(s_buf[idx_l]));
          h_out_enable <= 1'b1;
          if (idx_l + 1 == len_l) begin
            idx_l         <= 0;
            current_state <= STATE_STARTER;
            ready         <= 1'b1;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_hidden_gate_vector
