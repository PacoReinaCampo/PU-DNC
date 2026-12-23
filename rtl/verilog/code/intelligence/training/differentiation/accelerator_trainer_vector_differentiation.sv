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

// Stream scaled temporal differences for each vector element, starting with a zero vector.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_trainer_vector_differentiation #(
  // Data and control widths in bits.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // Clock and reset inputs.
  input clk,
  input rst,

  // Request and completion handshake.
  input      start,
  output reg ready,

  // Input transfer strobes for X.
  input x_in_t_enable,
  input x_in_l_enable,

  // Result transfer strobes for X.
  output reg x_out_t_enable,
  output reg x_out_l_enable,

  // Result transfer strobes for Y.
  output reg y_out_t_enable,
  output reg y_out_l_enable,

  // Active dimension limits for the streamed operands.
  input [CONTROL_SIZE-1:0] size_t_in,
  input [CONTROL_SIZE-1:0] size_l_in,

  // Active dimension limits for the streamed operands.
  input [DATA_SIZE-1:0] length_in,

  // X input stream.
  input [DATA_SIZE-1:0] x_in,

  // Y result stream.
  output reg [DATA_SIZE-1:0] y_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Backward difference scaled by LENGTH_IN. Only the previous plane is needed.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // Prior samples and differentiation controls.
  dnc_word                    history          [0:MAX_DIM-1];
  dnc_word                    scale;
  // Track the active transfer and its dimensions.
  logic                       active;
  logic    [CONTROL_SIZE-1:0] len_t;
  logic    [CONTROL_SIZE-1:0] len_l;
  logic    [CONTROL_SIZE-1:0] step;
  logic    [CONTROL_SIZE-1:0] col;
  // Identify the first sample and its storage address.
  wire                        first = col == 0;
  wire     [CONTROL_SIZE-1:0] addr = col;
  // Sequence the trainer vector differentiation datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (!rst) begin
      active         <= 1'b0;
      ready          <= 1'b0;
      x_out_t_enable <= 1'b0;
      y_out_t_enable <= 1'b0;
      x_out_l_enable <= 1'b0;
      y_out_l_enable <= 1'b0;
      y_out          <= ZERO_DATA;
    end else begin
      ready          <= 1'b0;
      x_out_t_enable <= 1'b0;
      y_out_t_enable <= 1'b0;
      x_out_l_enable <= 1'b0;
      y_out_l_enable <= 1'b0;
      if (!active && start) begin
        len_t <= size_t_in;
        len_l <= size_l_in;
        scale <= length_in;
        step  <= 0;
        col   <= 0;
        if (size_t_in == 0 || size_l_in == 0) ready <= 1'b1;
        else begin
          active         <= 1'b1;
          x_out_t_enable <= 1'b1;
          x_out_l_enable <= 1'b1;
        end
      end else if (active && x_in_l_enable && (!first || x_in_t_enable)) begin
        y_out          <= (step == 0) ? ZERO_DATA : fp_mul(fp_sub(x_in, history[addr]), scale);
        y_out_t_enable <= first;
        y_out_l_enable <= 1'b1;
        if (!(col + 1 == len_l && step + 1 == len_t)) begin
          x_out_t_enable <= col + 1 == len_l;
          x_out_l_enable <= 1'b1;
        end
        history[addr] <= x_in;
        if (col + 1 == len_l) begin
          col <= 0;
          if (step + 1 == len_t) begin
            ready  <= 1'b1;
            active <= 1'b0;
          end else step <= step + 1;
        end else col <= col + 1;
      end
    end
  end
endmodule : accelerator_trainer_vector_differentiation
