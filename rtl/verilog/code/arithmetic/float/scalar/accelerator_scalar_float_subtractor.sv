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

// Process scalar operands through the floating-point subtractor.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_scalar_float_subtractor #(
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

  // Arithmetic operation selector.
  input operation,

  // Data words for the input stream.
  input [DATA_SIZE-1:0] data_a_in,
  input [DATA_SIZE-1:0] data_b_in,

  // Result word and overflow indication.
  output reg [DATA_SIZE-1:0] data_out,
  output reg                 overflow_out
);

  import accelerator_arithmetic_verilog_pkg::*;

  // Types

  // State encoding for the adder sequence.
  typedef enum logic [0:0] {
    STATE_STARTER,
    STATE_ENDER
  } adder_ctrl_fsm_t;


  // Signals

  // Finite State Machine
  adder_ctrl_fsm_t adder_ctrl_fsm_int;

  // Data Internal
  real data_a_int;
  real data_b_int;

  // Sequence the scalar float subtractor datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      adder_ctrl_fsm_int <= STATE_STARTER;

      // Data Outputs
      data_out <= ZERO_DATA;

      overflow_out <= 1'b0;

      // Control Outputs
      ready <= 1'b0;

      // Data Internal
      data_a_int <= ZERO_REAL;
      data_b_int <= ZERO_REAL;

    end else begin
      case (adder_ctrl_fsm_int)
        STATE_STARTER: begin
          // Control Outputs
          ready <= 1'b0;

          if (start == 1'b1) begin
            // Data Internal
            data_a_int <= float_to_real(data_a_in);
            data_b_int <= float_to_real(data_b_in);

            // FSM Control
            adder_ctrl_fsm_int <= STATE_ENDER;
          end

        end
        STATE_ENDER: begin

          // Data Outputs
          if (operation == 1'b1) begin
            data_out <= $realtobits(data_a_int - data_b_int);
          end else begin
            data_out <= $realtobits(data_a_int + data_b_int);
          end

          overflow_out <= 1'b0;

          // Control Outputs
          ready <= 1'b1;

          // FSM Control
          adder_ctrl_fsm_int <= STATE_STARTER;

        end
        default: begin
          // FSM Control
          adder_ctrl_fsm_int <= STATE_STARTER;
        end
      endcase
    end
  end

endmodule : accelerator_scalar_float_subtractor
