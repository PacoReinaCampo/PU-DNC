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

// Compute the LSTM state vector from the enabled input streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_state_gate_vector #(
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
  input  wire  i_in_enable,
  input  wire  f_in_enable,
  input  wire  a_in_enable,
  output logic i_out_enable,
  output logic f_out_enable,
  output logic a_out_enable,
  input  wire  s_in_enable,
  output logic s_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_l_in,
  input  wire  [   DATA_SIZE-1:0] s_in,
  input  wire  [   DATA_SIZE-1:0] i_in,
  input  wire  [   DATA_SIZE-1:0] f_in,
  input  wire  [   DATA_SIZE-1:0] a_in,
  output logic [   DATA_SIZE-1:0] s_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // s[t] = f[t]*s[t-1] + i[t]*a[t]. S_OUT_ENABLE qualifies results.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [1:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_STATE
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                         current_state;
  // Active dimension bounds for local loops.
  logic            [$clog2(MAX_DIM+1)-1:0] len_l;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [$clog2(MAX_DIM+1)-1:0] count_i;
  logic            [$clog2(MAX_DIM+1)-1:0] count_f;
  logic            [$clog2(MAX_DIM+1)-1:0] count_a;
  logic            [$clog2(MAX_DIM+1)-1:0] count_s;

  // Buffered i values.
  dnc_word i_buf[0:MAX_DIM-1];
  dnc_word f_buf[0:MAX_DIM-1];
  dnc_word a_buf[0:MAX_DIM-1];
  dnc_word s_buf[0:MAX_DIM-1];


  // Sequence the state gate vector datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state <= STATE_STARTER;
      ready         <= 1'b0;
      i_out_enable  <= 1'b0;
      f_out_enable  <= 1'b0;
      a_out_enable  <= 1'b0;
      s_out_enable  <= 1'b0;
      s_out         <= ZERO_DATA;
      idx_l         <= 0;
      len_l         <= 0;
      count_i       <= 0;
      count_f       <= 0;
      count_a       <= 0;
      count_s       <= 0;
    end else begin
      ready        <= 1'b0;
      i_out_enable <= 1'b0;
      f_out_enable <= 1'b0;
      a_out_enable <= 1'b0;
      s_out_enable <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_l <= size_l_in;
            idx_l <= 0;
            if (size_l_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_i       <= 0;
              i_out_enable  <= 1'b1;
              count_f       <= 0;
              f_out_enable  <= 1'b1;
              count_a       <= 0;
              a_out_enable  <= 1'b1;
              count_s       <= 0;
              current_state <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_i < len_l && i_in_enable == 1'b1) begin
            i_buf[count_i] <= i_in;
            count_i        <= count_i + 1;
            if (count_i + 1 < len_l) begin
              i_out_enable <= 1'b1;
            end
          end
          if (count_f < len_l && f_in_enable == 1'b1) begin
            f_buf[count_f] <= f_in;
            count_f        <= count_f + 1;
            if (count_f + 1 < len_l) begin
              f_out_enable <= 1'b1;
            end
          end
          if (count_a < len_l && a_in_enable == 1'b1) begin
            a_buf[count_a] <= a_in;
            count_a        <= count_a + 1;
            if (count_a + 1 < len_l) begin
              a_out_enable <= 1'b1;
            end
          end
          if (count_s < len_l && s_in_enable == 1'b1) begin
            s_buf[count_s] <= s_in;
            count_s        <= count_s + 1;
          end
          if (count_i == len_l && count_f == len_l && count_a == len_l && count_s == len_l) begin
            current_state <= STATE_STATE;
          end
        end

        STATE_STATE: begin
          s_out        <= fp_add(fp_mul(f_buf[idx_l], s_buf[idx_l]), fp_mul(i_buf[idx_l], a_buf[idx_l]));
          s_out_enable <= 1'b1;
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

endmodule : accelerator_state_gate_vector
