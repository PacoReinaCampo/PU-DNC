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

// Latch the operands on start and reduce the accumulated sum against data_x_in.
// The compare state retains both operands. Completion requires the multiplier to equal ONE_CONTROL.
// The low reset level clears the datapath on a clock edge. A rising reset edge also executes the logic.
module accelerator_template #(
  // Operand width and control width retained by the template.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 64
) (
  // Clock and active-low reset. The rising edge of either signal triggers evaluation.
  input clk,
  input rst_n,

  // Request capture in idle and indicate when a result becomes available.
  input      start,
  output reg ready,

  // Input operands latched at the start of the operation.
  input      [DATA_SIZE-1:0] data_a_in,
  input      [DATA_SIZE-1:0] data_b_in,
  // Live reduction modulus and registered result.
  input      [DATA_SIZE-1:0] data_x_in,
  output reg [DATA_SIZE-1:0] data_out
);

  // Controller encodings for capture, comparison, reduction and accumulation.
  parameter [2:0] STATE_IDLE = 0;
  parameter [2:0] STATE_COMPARE = 1;
  parameter [2:0] STATE_REDUCE = 2;
  parameter [2:0] STATE_ACCUMULATE = 3;
  parameter [2:0] STATE_CHECK_RESULT = 4;

  // Control values including the multiplier termination threshold.
  parameter ZERO_CONTROL = 0;
  parameter ONE_CONTROL = 1;
  parameter TWO_CONTROL = 2;
  parameter THREE_CONTROL = 3;

  // Data encodings with zero used to clear the datapath.
  parameter ZERO_DATA = 0;
  parameter ONE_DATA = 1;
  parameter TWO_DATA = 2;
  parameter THREE_DATA = 3;

  // Finite State Machine
  reg [2:0] current_state;

  // One extra bit accommodates carry during reduction.
  reg [DATA_SIZE:0] multiplier;
  reg [DATA_SIZE:0] multiplicand;

  // Partial product with one extra carry bit.
  reg [DATA_SIZE:0] accumulator;

  // Update on the clock edge and also on reset release. Reset retains the controller state.
  always @(posedge clk or posedge rst_n) begin : p_modular_product
    if (rst_n == 1'b0) begin
      data_out <= ZERO_DATA;

      ready <= 1'b0;

      multiplier   <= ZERO_DATA;
      multiplicand <= ZERO_DATA;

      accumulator <= ZERO_DATA;
    end else begin
      case (current_state)
        STATE_IDLE: begin
          ready <= 1'b0;

          if (start == 1'b1) begin
            multiplier   <= {1'b0, data_a_in};
            multiplicand <= {1'b0, data_b_in};

            if (data_a_in[0] == 1'b1) begin
              accumulator <= {1'b0, data_b_in};
            end else begin
              accumulator <= ZERO_DATA;
            end

            current_state <= STATE_COMPARE;
          end
        end
        STATE_COMPARE: begin
          multiplier   <= multiplier;
          multiplicand <= multiplicand;

          if (multiplicand < {1'b0, data_x_in}) begin
            current_state <= STATE_ACCUMULATE;
          end else begin
            current_state <= STATE_REDUCE;
          end
        end
        STATE_REDUCE: begin
          if (multiplicand < {1'b0, data_x_in}) begin
            current_state <= STATE_ACCUMULATE;
          end else begin
            multiplicand <= (multiplicand - {1'b0, data_x_in});
          end
        end
        STATE_ACCUMULATE: begin
          if (multiplier[0] == 1'b1) begin
            if ((accumulator + multiplicand) < {1'b0, data_x_in}) begin
              accumulator <= (accumulator + multiplicand);
            end else begin
              accumulator <= (accumulator + multiplicand - {1'b0, data_x_in});
            end
          end else begin
            if (accumulator >= {1'b0, data_x_in}) begin
              accumulator <= (accumulator - data_x_in);
            end
          end
          current_state <= STATE_CHECK_RESULT;
        end
        STATE_CHECK_RESULT: begin
          if (multiplier == {1'b0, ONE_CONTROL}) begin
            data_out <= accumulator[DATA_SIZE-1:0];

            ready <= 1'b1;

            current_state <= STATE_IDLE;
          end else begin
            current_state <= STATE_COMPARE;
          end
        end
        default: begin
          current_state <= STATE_IDLE;
        end
      endcase
    end
  end

endmodule : accelerator_template
