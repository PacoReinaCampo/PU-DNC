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

// Compute the transpose vector product from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_transpose_vector_product #(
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
  input  wire  data_a_in_enable,
  input  wire  data_b_in_enable,
  output logic data_enable,
  output logic data_out_i_enable,
  output logic data_out_j_enable,

  // Active dimensions and data words for the transfer.
  input  wire  [CONTROL_SIZE-1:0] size_a_in,
  input  wire  [CONTROL_SIZE-1:0] size_b_in,
  input  wire  [   DATA_SIZE-1:0] data_a_in,
  input  wire  [   DATA_SIZE-1:0] data_b_in,
  output logic [   DATA_SIZE-1:0] data_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Outer product of two independently stalled vectors. DATA_ENABLE requests the next pair.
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
  controller_fsm_t                         current_state;
  // Active dimension bounds for local loops.
  logic            [$clog2(MAX_DIM+1)-1:0] len_a;
  logic            [$clog2(MAX_DIM+1)-1:0] len_b;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [$clog2(MAX_DIM+1)-1:0] idx_j;

  // Track operand arrival before starting the product.
  logic    got_a;
  logic    got_b;
  // Buffered data a values.
  dnc_word data_a_buf[0:MAX_DIM-1];
  dnc_word data_b_buf[0:MAX_DIM-1];


  // Sequence the transpose vector product datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state     <= STATE_STARTER;
      ready             <= 1'b0;
      data_enable       <= 1'b0;
      data_out_i_enable <= 1'b0;
      data_out_j_enable <= 1'b0;
      data_out          <= ZERO_DATA;
      idx_i             <= 0;
      idx_j             <= 0;
      got_a             <= 1'b0;
      got_b             <= 1'b0;
      len_a             <= 0;
      len_b             <= 0;
    end else begin
      ready             <= 1'b0;
      data_enable       <= 1'b0;
      data_out_i_enable <= 1'b0;
      data_out_j_enable <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_a <= size_a_in;
            len_b <= size_b_in;
            idx_i <= 0;
            idx_j <= 0;
            if (size_a_in == 0 || size_b_in == 0) begin
              ready <= 1'b1;
            end else begin
              data_enable   <= 1'b1;
              current_state <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (!got_a && idx_i < len_a && data_a_in_enable) begin
            data_a_buf[idx_i] <= data_a_in;
            got_a             <= 1'b1;
          end
          if (!got_b && idx_i < len_b && data_b_in_enable) begin
            data_b_buf[idx_i] <= data_b_in;
            got_b             <= 1'b1;
          end
          if ((got_a || idx_i >= len_a) && (got_b || idx_i >= len_b)) begin
            got_a <= 1'b0;
            got_b <= 1'b0;
            if (idx_i + 1 >= len_a && idx_i + 1 >= len_b) begin
              idx_i         <= 0;
              current_state <= STATE_OUTPUT;
            end else begin
              idx_i       <= idx_i + 1;
              data_enable <= 1'b1;
            end
          end
        end

        STATE_OUTPUT: begin
          data_out <= fp_mul(data_a_buf[idx_i], data_b_buf[idx_j]);
          if (idx_j == 0) begin
            data_out_i_enable <= 1'b1;
          end
          data_out_j_enable <= 1'b1;
          if (idx_j + 1 == len_b) begin
            idx_j <= 0;
            if (idx_i + 1 == len_a) begin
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

endmodule : accelerator_transpose_vector_product
