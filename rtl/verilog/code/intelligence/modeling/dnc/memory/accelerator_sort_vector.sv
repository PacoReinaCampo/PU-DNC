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

// Compute the sort vector from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_sort_vector #(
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
  input  wire  u_in_enable,
  output logic u_out_enable,
  output logic phi_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_n_in,
  input  wire  [   DATA_SIZE-1:0] u_in,
  output logic [   DATA_SIZE-1:0] phi_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // PHI_OUT = argsort(U_IN). Indices are unsigned integers.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [2:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_SORT_START,
    STATE_SORT_RANK,
    STATE_SORT_STORE,
    STATE_OUTPUT
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                         current_state;
  // Active dimension bounds for local loops.
  logic            [$clog2(MAX_DIM+1)-1:0] len_n;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_j;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [$clog2(MAX_DIM+1)-1:0] count_u;

  // Element ranks and sorting workspace.
  logic    [$clog2(MAX_DIM+1)-1:0] rank_int;
  // Buffered u values.
  dnc_word                         u_buf    [0:MAX_DIM-1];
  dnc_word                         order_buf[0:MAX_DIM-1];


  // Sequence the sort vector datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      u_out_enable   <= 1'b0;
      phi_out_enable <= 1'b0;
      phi_out        <= ZERO_DATA;
      idx_j          <= 0;
      idx_k          <= 0;
      len_n          <= 0;
      count_u        <= 0;
    end else begin
      ready          <= 1'b0;
      u_out_enable   <= 1'b0;
      phi_out_enable <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_n <= size_n_in;
            idx_j <= 0;
            idx_k <= 0;
            if (size_n_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_u       <= 0;
              u_out_enable  <= 1'b1;
              current_state <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_u < len_n && u_in_enable == 1'b1) begin
            u_buf[count_u] <= u_in;
            count_u        <= count_u + 1;
            if (count_u + 1 < len_n) begin
              u_out_enable <= 1'b1;
            end
          end
          if (count_u == len_n) begin
            current_state <= STATE_SORT_START;
          end
        end

        STATE_SORT_START: begin
          // Stable ascending permutation. Equal usages retain input order.
          rank_int      <= 0;
          current_state <= STATE_SORT_RANK;
        end

        STATE_SORT_RANK: begin
          if (fp_less(u_buf[idx_k], u_buf[idx_j]) || (u_buf[idx_k] == u_buf[idx_j] && idx_k < idx_j)) begin
            rank_int <= rank_int + 1;
          end
          if (idx_k + 1 == len_n) begin
            idx_k         <= 0;
            current_state <= STATE_SORT_STORE;
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        STATE_SORT_STORE: begin
          order_buf[rank_int] <= 64'(idx_j);
          if (idx_j + 1 == len_n) begin
            idx_j         <= 0;
            current_state <= STATE_OUTPUT;
          end else begin
            idx_j         <= idx_j + 1;
            current_state <= STATE_SORT_START;
          end
        end

        STATE_OUTPUT: begin
          phi_out        <= order_buf[idx_j];
          phi_out_enable <= 1'b1;
          if (idx_j + 1 == len_n) begin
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

endmodule : accelerator_sort_vector
