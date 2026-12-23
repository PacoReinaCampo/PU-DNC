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

// Compute the interface vector from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_interface_vector #(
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
  input  wire  u_in_s_enable,
  input  wire  u_in_l_enable,
  output logic u_out_s_enable,
  output logic u_out_l_enable,
  input  wire  h_in_enable,
  output logic h_out_enable,
  output logic xi_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_s_in,
  input  wire  [CONTROL_SIZE-1:0] size_l_in,
  input  wire  [   DATA_SIZE-1:0] u_in,
  input  wire  [   DATA_SIZE-1:0] h_in,
  output logic [   DATA_SIZE-1:0] xi_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // xi[s] = sum over l of U[s,l]*h[l].
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [2:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_INTERFACE_START,
    STATE_INTERFACE_SUM,
    STATE_INTERFACE_STORE
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                 current_state;
  // Active dimension bounds for local loops.
  logic            [        $clog2(MAX_DIM+1)-1:0] len_s;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_l;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_s;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_u;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_u_1;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_h;

  // Accumulate the interface terms.
  dnc_word acc_interface;
  dnc_word u_buf         [0:MAX_DIM*MAX_DIM-1];
  dnc_word h_buf         [        0:MAX_DIM-1];


  // Sequence the interface vector datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      u_out_s_enable <= 1'b0;
      u_out_l_enable <= 1'b0;
      h_out_enable   <= 1'b0;
      xi_out_enable  <= 1'b0;
      xi_out         <= ZERO_DATA;
      idx_l          <= 0;
      idx_s          <= 0;
      len_s          <= 0;
      len_l          <= 0;
      count_u        <= 0;
      pos_u_1        <= 0;
      count_h        <= 0;
    end else begin
      ready          <= 1'b0;
      u_out_s_enable <= 1'b0;
      u_out_l_enable <= 1'b0;
      h_out_enable   <= 1'b0;
      xi_out_enable  <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_s <= size_s_in;
            len_l <= size_l_in;
            idx_l <= 0;
            idx_s <= 0;
            if (size_s_in == 0 || size_l_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_u        <= 0;
              pos_u_1        <= 0;
              u_out_s_enable <= 1'b1;
              u_out_l_enable <= 1'b1;
              count_h        <= 0;
              h_out_enable   <= 1'b1;
              current_state  <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_u < len_s * len_l && u_in_l_enable == 1'b1 && (u_in_s_enable == 1'b1 || pos_u_1 != 0)) begin
            u_buf[count_u] <= u_in;
            count_u        <= count_u + 1;
            if (count_u + 1 < len_s * len_l) begin
              if (pos_u_1 + 1 == len_l) begin
                u_out_s_enable <= 1'b1;
              end
              u_out_l_enable <= 1'b1;
            end
            if (pos_u_1 + 1 == len_l) begin
              pos_u_1 <= 0;
            end else begin
              pos_u_1 <= pos_u_1 + 1;
            end
          end
          if (count_h < len_l && h_in_enable == 1'b1) begin
            h_buf[count_h] <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_l) begin
              h_out_enable <= 1'b1;
            end
          end
          if (count_u == len_s * len_l && count_h == len_l) begin
            current_state <= STATE_INTERFACE_START;
          end
        end

        STATE_INTERFACE_START: begin
          acc_interface <= ZERO_DATA;
          current_state <= STATE_INTERFACE_SUM;
        end

        STATE_INTERFACE_SUM: begin
          acc_interface <= fp_add(acc_interface, fp_mul(u_buf[int'(idx_s)*int'(len_l)+int'(idx_l)], h_buf[idx_l]));
          if (idx_l + 1 == len_l) begin
            idx_l         <= 0;
            current_state <= STATE_INTERFACE_STORE;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        STATE_INTERFACE_STORE: begin
          xi_out        <= acc_interface;
          xi_out_enable <= 1'b1;
          if (idx_s + 1 == len_s) begin
            idx_s         <= 0;
            current_state <= STATE_STARTER;
            ready         <= 1'b1;
          end else begin
            idx_s         <= idx_s + 1;
            current_state <= STATE_INTERFACE_START;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_interface_vector
