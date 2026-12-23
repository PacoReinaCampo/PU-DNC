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

// Compute the vector multiplication from the supplied data streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_vector_multiplication #(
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

  // Input transfer strobes.
  input data_in_length_enable,
  input data_in_enable,

  // Element request strobes.
  output reg data_length_enable,
  output reg data_enable,

  // Result transfer strobes.
  output reg data_out_enable,

  // Active dimensions and data words for the transfer.
  input      [CONTROL_SIZE-1:0] size_in,
  input      [CONTROL_SIZE-1:0] length_in,
  input      [   DATA_SIZE-1:0] data_in,
  output reg [   DATA_SIZE-1:0] data_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_math_verilog_pkg::*;

  // Types

  // Finite State Machine
  typedef enum logic [2:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_INPUT_LENGTH,
    STATE_ENDER,
    STATE_ENDER_LENGTH,
    STATE_CLEAN,
    STATE_SCALAR_MULTIPLIER
  } multiplication_ctrl_fsm_t;

  // Buffer


  // Signals

  // Finite State Machine
  multiplication_ctrl_fsm_t multiplication_ctrl_fsm_int;

  // Local vector storage for the input operands.
  vector_buffer vector_int;

  // Control Internal
  reg [CONTROL_SIZE-1:0] index_loop;
  reg [CONTROL_SIZE-1:0] index_l_loop;

  // SCALAR MULTIPLIER
  // Launch and completion handshake for the scalar float multiplier.
  reg  start_scalar_float_multiplier;
  // Completion flag from the scalar float multiplier.
  wire ready_scalar_float_multiplier;

  // Operands for the scalar float multiplier.
  reg [DATA_SIZE-1:0] data_a_in_scalar_float_multiplier;
  reg [DATA_SIZE-1:0] data_b_in_scalar_float_multiplier;

  // Result and status from the arithmetic stage.
  wire [DATA_SIZE-1:0] data_out_scalar_float_multiplier;
  wire                 overflow_out_scalar_float_multiplier;


  // DATA_OUT = multiplication(DATA_IN)

  // Sequence the vector multiplication datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      multiplication_ctrl_fsm_int <= STATE_STARTER;

      // Data Outputs
      data_out <= ZERO_DATA;

      // Control Outputs
      ready <= 1'b0;

      data_enable        <= 1'b0;
      data_length_enable <= 1'b0;

      data_out_enable <= 1'b0;

      // Control Internal
      start_scalar_float_multiplier <= 1'b0;

      index_loop   <= ZERO_CONTROL;
      index_l_loop <= ZERO_CONTROL;

      // Data Internal
      data_a_in_scalar_float_multiplier <= ZERO_DATA;
      data_b_in_scalar_float_multiplier <= ZERO_DATA;

    end else begin
      case (multiplication_ctrl_fsm_int)
        STATE_STARTER: begin  // STEP 0
          // Control Outputs
          ready <= 1'b0;

          data_out_enable <= 1'b0;

          if (start == 1'b1) begin
            // Control Outputs
            data_enable        <= 1'b1;
            data_length_enable <= 1'b1;

            // Control Internal
            index_loop   <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;

            // FSM Control
            multiplication_ctrl_fsm_int <= STATE_INPUT;
          end else begin
            // Control Outputs
            data_enable        <= 1'b0;
            data_length_enable <= 1'b0;
          end

        end
        STATE_INPUT: begin  // STEP 1

          if ((data_in_enable == 1'b1) && (data_in_length_enable == 1'b1)) begin
            // Data Inputs
            vector_int[index_loop] <= data_in;

            // FSM Control
            multiplication_ctrl_fsm_int <= STATE_ENDER_LENGTH;
          end

          // Control Outputs
          data_enable        <= 1'b0;
          data_length_enable <= 1'b0;

        end
        STATE_INPUT_LENGTH: begin  // STEP 2

          if (data_in_length_enable == 1'b1) begin
            // Data Inputs
            vector_int[index_loop] <= data_in;

            // FSM Control
            if (index_l_loop == length_in - ONE_CONTROL) begin
              multiplication_ctrl_fsm_int <= STATE_ENDER;
            end else begin
              multiplication_ctrl_fsm_int <= STATE_ENDER_LENGTH;
            end
          end

          // Control Outputs
          data_enable        <= 1'b0;
          data_length_enable <= 1'b0;

        end
        STATE_ENDER: begin  // STEP 3

          if ((index_loop == size_in - ONE_CONTROL) && (index_l_loop == length_in - ONE_CONTROL)) begin
            // Control Internal
            index_loop   <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;

            // FSM Control
            multiplication_ctrl_fsm_int <= STATE_CLEAN;
          end else if ((index_loop < size_in - ONE_CONTROL) && (index_l_loop == length_in - ONE_CONTROL)) begin
            // Control Outputs
            data_enable        <= 1'b1;
            data_length_enable <= 1'b1;

            // Control Internal
            index_loop   <= index_loop + ONE_CONTROL;
            index_l_loop <= ZERO_CONTROL;

            // FSM Control
            multiplication_ctrl_fsm_int <= STATE_INPUT;
          end

        end
        STATE_ENDER_LENGTH: begin  // STEP 4

          if (index_l_loop < length_in - ONE_CONTROL) begin
            // Control Outputs
            data_length_enable <= 1'b1;

            // Control Internal
            index_l_loop <= index_l_loop + ONE_CONTROL;

            // FSM Control
            multiplication_ctrl_fsm_int <= STATE_INPUT_LENGTH;
          end

        end
        STATE_CLEAN: begin  // STEP 5

          // Data Inputs
          data_a_in_scalar_float_multiplier <= vector_int[index_loop];

          if (index_loop == ZERO_CONTROL && index_l_loop == ZERO_CONTROL) begin
            data_b_in_scalar_float_multiplier <= ONE_DATA;
          end else begin
            data_b_in_scalar_float_multiplier <= data_out_scalar_float_multiplier;
          end

          // Control Outputs
          data_enable        <= 1'b0;
          data_length_enable <= 1'b0;

          data_out_enable <= 1'b0;

          // Control Internal
          start_scalar_float_multiplier <= 1'b1;

          // FSM Control
          multiplication_ctrl_fsm_int <= STATE_SCALAR_MULTIPLIER;

        end
        STATE_SCALAR_MULTIPLIER: begin  // STEP 7

          if (ready_scalar_float_multiplier == 1'b1) begin
            if ((index_loop == size_in - ONE_CONTROL)) begin
              // Control Outputs
              ready <= 1'b1;

              // Control Internal
              index_loop <= ZERO_CONTROL;

              // FSM Control
              multiplication_ctrl_fsm_int <= STATE_STARTER;
            end else if ((index_loop < size_in - ONE_CONTROL)) begin
              // Control Internal
              index_loop <= index_loop + ONE_CONTROL;

              // FSM Control
              multiplication_ctrl_fsm_int <= STATE_CLEAN;
            end

            // Data Outputs
            data_out <= data_out_scalar_float_multiplier;

            // Control Outputs
            data_out_enable <= 1'b1;
          end else begin
            // Control Internal
            start_scalar_float_multiplier <= 1'b0;
          end

        end
        default: begin
          // FSM Control
          multiplication_ctrl_fsm_int <= STATE_STARTER;
        end
      endcase
    end
  end

  // SCALAR MULTIPLIER
  accelerator_scalar_float_multiplier #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_scalar_float_multiplier (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_scalar_float_multiplier),
    .ready(ready_scalar_float_multiplier),

    // DATA
    .data_a_in(data_a_in_scalar_float_multiplier),
    .data_b_in(data_b_in_scalar_float_multiplier),

    .data_out    (data_out_scalar_float_multiplier),
    .overflow_out(overflow_out_scalar_float_multiplier)
  );

endmodule : accelerator_vector_multiplication
