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

// Process scalar operands through the integer divider.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_scalar_integer_divider #(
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

  // Data words for the input stream.
  input [DATA_SIZE-1:0] data_a_in,
  input [DATA_SIZE-1:0] data_b_in,

  // Quotient and remainder outputs.
  output reg [DATA_SIZE-1:0] data_out,
  output reg [DATA_SIZE-1:0] remainder_out
);

  import accelerator_arithmetic_verilog_pkg::*;

  // Types

  // State encoding for the divider sequence.
  typedef enum logic [0:0] {
    STATE_STARTER,
    STATE_ENDER
  } divider_ctrl_fsm_t;


  // Signals

  // Finite State Machine
  divider_ctrl_fsm_t divider_ctrl_fsm_int;

  // Data Internal
  reg [DATA_SIZE-1:0] divider_int;

  // Control Internal
  reg [DATA_SIZE-1:0] index_loop;


  // DATA_OUT = DATA_A_IN / DATA_B_IN

  // Sequence the scalar integer divider datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      divider_ctrl_fsm_int <= STATE_STARTER;

      // Data Outputs
      data_out      <= ZERO_SDATA;
      remainder_out <= ZERO_SDATA;

      // Control Outputs
      ready <= 1'b0;

      // Data Internal
      divider_int <= ZERO_SDATA;

      // Control Internal
      index_loop <= ZERO_SDATA;

    end else begin
      case (divider_ctrl_fsm_int)
        STATE_STARTER: begin  // STEP 0
          // Control Outputs
          ready <= 1'b0;

          if (start == 1'b1) begin
            // Data Internal
            divider_int <= ZERO_SDATA;

            // Control Internal
            index_loop <= data_a_in;

            // FSM Control
            divider_ctrl_fsm_int <= STATE_ENDER;
          end

        end
        STATE_ENDER: begin  // STEP 1

          if ($signed(data_b_in) == $signed(ZERO_SDATA)) begin
            // Data Outputs
            data_out      <= ONE_SDATA;
            remainder_out <= ZERO_SDATA;

            // Control Outputs
            ready <= 1'b1;

            // FSM Control
            divider_ctrl_fsm_int <= STATE_STARTER;
          end else if (data_a_in[DATA_SIZE-1] == 1'b0 && data_b_in[DATA_SIZE-1] == 1'b0) begin
            if ($signed(data_b_in) > $signed(index_loop)) begin
              // Data Outputs
              data_out      <= divider_int;
              remainder_out <= index_loop;

              // Control Outputs
              ready <= 1'b1;

              // FSM Control
              divider_ctrl_fsm_int <= STATE_STARTER;
            end else begin
              // Data Internal
              divider_int <= $signed(divider_int) + $signed(ONE_SDATA);

              // Control Internal
              index_loop <= $signed(index_loop) - $signed(data_b_in);
            end
          end else if (data_a_in[DATA_SIZE-1] == 1'b1 && data_b_in[DATA_SIZE-1] == 1'b0) begin
            if ($signed(index_loop) + $signed(data_b_in) > $signed(ZERO_SDATA)) begin
              // Data Outputs
              data_out      <= divider_int;
              remainder_out <= index_loop;

              // Control Outputs
              ready <= 1'b1;

              // FSM Control
              divider_ctrl_fsm_int <= STATE_STARTER;
            end else begin
              // Data Internal
              divider_int <= $signed(divider_int) - $signed(ONE_SDATA);

              // Control Internal
              index_loop <= $signed(index_loop) + $signed(data_b_in);
            end
          end else if (data_a_in[DATA_SIZE-1] == 1'b0 && data_b_in[DATA_SIZE-1] == 1'b1) begin
            if ($signed(index_loop) + $signed(data_b_in) < $signed(ZERO_SDATA)) begin
              // Data Outputs
              data_out      <= divider_int;
              remainder_out <= index_loop;

              // Control Outputs
              ready <= 1'b1;

              // FSM Control
              divider_ctrl_fsm_int <= STATE_STARTER;
            end else begin
              // Data Internal
              divider_int <= $signed(divider_int) - $signed(ONE_SDATA);

              // Control Internal
              index_loop <= $signed(index_loop) + $signed(data_b_in);
            end
          end else if (data_a_in[DATA_SIZE-1] == 1'b1 && data_b_in[DATA_SIZE-1] == 1'b1) begin
            if ($signed(data_b_in) < $signed(index_loop)) begin
              // Data Outputs
              data_out      <= divider_int;
              remainder_out <= index_loop;

              // Control Outputs
              ready <= 1'b1;

              // FSM Control
              divider_ctrl_fsm_int <= STATE_STARTER;
            end else begin
              // Data Internal
              divider_int <= $signed(divider_int) + $signed(ONE_SDATA);

              // Control Internal
              index_loop <= $signed(index_loop) - $signed(data_b_in);
            end
          end

        end
        default: begin
          // FSM Control
          divider_ctrl_fsm_int <= STATE_STARTER;
        end
      endcase
    end
  end

endmodule : accelerator_scalar_integer_divider
