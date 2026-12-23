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

// Decode the write key, strength, erase and write vectors, allocation gate and write gate.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_write_heads #(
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
  input  wire  xi_in_enable,
  output logic xi_out_enable,
  output logic k_out_enable,
  output logic e_out_enable,
  output logic v_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_s_in,
  input  wire  [CONTROL_SIZE-1:0] size_w_in,
  input  wire  [   DATA_SIZE-1:0] xi_in,
  output logic [   DATA_SIZE-1:0] k_out,
  output logic [   DATA_SIZE-1:0] beta_out,
  output logic [   DATA_SIZE-1:0] e_out,
  output logic [   DATA_SIZE-1:0] v_out,
  output logic [   DATA_SIZE-1:0] ga_out,
  output logic [   DATA_SIZE-1:0] gw_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Decode 3*W+3 interface values. Scalar gates remain stable during vector output.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [1:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_WRITE_GATE,
    STATE_WRITE_KEY
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                         current_state;
  // Active dimension bounds for local loops.
  logic            [$clog2(MAX_DIM+1)-1:0] len_s;
  logic            [$clog2(MAX_DIM+1)-1:0] len_w;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [$clog2(MAX_DIM+1)-1:0] count_xi;

  // Buffered xi values.
  dnc_word xi_buf[0:MAX_DIM-1];


  // Sequence the write heads datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state <= STATE_STARTER;
      ready         <= 1'b0;
      xi_out_enable <= 1'b0;
      k_out_enable  <= 1'b0;
      e_out_enable  <= 1'b0;
      v_out_enable  <= 1'b0;
      k_out         <= ZERO_DATA;
      beta_out      <= ZERO_DATA;
      e_out         <= ZERO_DATA;
      v_out         <= ZERO_DATA;
      ga_out        <= ZERO_DATA;
      gw_out        <= ZERO_DATA;
      idx_k         <= 0;
      len_s         <= 0;
      len_w         <= 0;
      count_xi      <= 0;
    end else begin
      ready         <= 1'b0;
      xi_out_enable <= 1'b0;
      k_out_enable  <= 1'b0;
      e_out_enable  <= 1'b0;
      v_out_enable  <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_s <= size_s_in;
            len_w <= size_w_in;
            idx_k <= 0;
            if (size_s_in == 0 || size_w_in == 0 || size_s_in < 3 * size_w_in + 3) begin
              ready <= 1'b1;
            end else begin
              count_xi      <= 0;
              xi_out_enable <= 1'b1;
              current_state <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_xi < len_s && xi_in_enable == 1'b1) begin
            xi_buf[count_xi] <= xi_in;
            count_xi         <= count_xi + 1;
            if (count_xi + 1 < len_s) begin
              xi_out_enable <= 1'b1;
            end
          end
          if (count_xi == len_s) begin
            current_state <= STATE_WRITE_GATE;
          end
        end

        STATE_WRITE_GATE: begin
          // Xi layout: write gate, allocation gate, value, erase, strength, key.
          gw_out        <= logistic(xi_buf[0]);
          ga_out        <= logistic(xi_buf[1]);
          beta_out      <= oneplus(xi_buf[2*int'(len_w)+2]);
          current_state <= STATE_WRITE_KEY;
        end

        STATE_WRITE_KEY: begin
          v_out        <= xi_buf[int'(idx_k)+2];
          e_out        <= logistic(xi_buf[int'(len_w)+int'(idx_k)+2]);
          k_out        <= xi_buf[2*int'(len_w)+int'(idx_k)+3];
          v_out_enable <= 1'b1;
          e_out_enable <= 1'b1;
          k_out_enable <= 1'b1;
          if (idx_k + 1 == len_w) begin
            idx_k         <= 0;
            current_state <= STATE_STARTER;
            ready         <= 1'b1;
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_write_heads
