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

// Process scalar operands through the floating-point divider.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_scalar_float_divider #(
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

  // Result word and overflow indication.
  output wire [DATA_SIZE-1:0] data_out,
  output reg                  overflow_out
);

  import accelerator_arithmetic_verilog_pkg::*;

  // Constants

  // Mantissa and exponent widths in bits.
  localparam integer MANTISSA_SIZE = 52;
  localparam integer EXPONENT_SIZE = 11;

  // Mantissa encodings for zero and one.
  localparam logic [MANTISSA_SIZE+1:0] ZERO_MANTISSA = '0;
  localparam logic [MANTISSA_SIZE+1:0] ONE_MANTISSA = (MANTISSA_SIZE + 2)'(1);

  // Exponent encodings for zero and one.
  localparam logic [EXPONENT_SIZE+1:0] ZERO_EXPONENT = '0;
  localparam logic [EXPONENT_SIZE+1:0] ONE_EXPONENT = (EXPONENT_SIZE + 2)'(1);

  // All-one and all-zero mantissa masks.
  localparam logic [MANTISSA_SIZE:0] MANTISSA_FULL = '1;
  localparam logic [MANTISSA_SIZE:0] MANTISSA_EMPTY = '0;

  // All-one and all-zero exponent masks.
  localparam logic [EXPONENT_SIZE-1:0] EXPONENT_FULL = '1;
  localparam logic [EXPONENT_SIZE-1:0] EXPONENT_EMPTY = '0;

  // Limit used to normalize the mantissa.
  localparam logic [MANTISSA_SIZE:0] LIMIT_MANTISSA = 53'b10000000000000000000000000000000000000000000000000000;

  // Floating-point exponent bias.
  localparam logic [EXPONENT_SIZE+1:0] BIAS_EXPONENT = 13'b0001111111111;

  // Types

  // State encoding for the divider sequence.
  typedef enum logic [2:0] {
    STATE_STARTER,
    STATE_OPERATION,
    STATE_NORMALIZATION,
    STATE_ROUND,
    STATE_ENDER
  } divider_ctrl_fsm_t;

  // Signals

  // Finite State Machine
  divider_ctrl_fsm_t divider_ctrl_fsm_int;

  // Data Internal
  wire [MANTISSA_SIZE:0] data_a_in_mantissa_int;
  wire [MANTISSA_SIZE:0] data_b_in_mantissa_int;

  // Operand exponent fields.
  wire [EXPONENT_SIZE-1:0] data_a_in_exponent_int;
  wire [EXPONENT_SIZE-1:0] data_b_in_exponent_int;

  // Operand sign fields.
  wire data_a_in_sign_int;
  wire data_b_in_sign_int;

  // Hold the mantissa field during arithmetic.
  reg [MANTISSA_SIZE:0] data_out_mantissa_int;

  // Hold the exponent field during arithmetic.
  reg [EXPONENT_SIZE-1:0] data_out_exponent_int;

  // Hold the sign field during arithmetic.
  reg data_out_sign_int;

  // Hold the mantissa field during arithmetic.
  reg [MANTISSA_SIZE+1:0] data_mantissa_int;

  // Hold the exponent field during arithmetic.
  reg [EXPONENT_SIZE+1:0] data_exponent_int;
  reg [MANTISSA_SIZE+1:0] data_quotient_int;

  // Hold the sign field during arithmetic.
  reg data_sign_int;

  // Control Internal
  integer index_loop;

  // Data Internal
  assign data_a_in_mantissa_int = {1'b1, data_a_in[MANTISSA_SIZE-1:0]};
  assign data_b_in_mantissa_int = {1'b1, data_b_in[MANTISSA_SIZE-1:0]};

  assign data_a_in_exponent_int = data_a_in[DATA_SIZE-2:MANTISSA_SIZE];
  assign data_b_in_exponent_int = data_b_in[DATA_SIZE-2:MANTISSA_SIZE];

  assign data_a_in_sign_int = data_a_in[DATA_SIZE-1];
  assign data_b_in_sign_int = data_b_in[DATA_SIZE-1];

  // Sequence the scalar float divider datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      divider_ctrl_fsm_int <= STATE_STARTER;

      // Data Outputs
      overflow_out <= 1'b0;

      // Control Outputs
      ready <= 1'b0;

      // Data Internal
      data_out_mantissa_int <= MANTISSA_EMPTY;

      data_out_exponent_int <= EXPONENT_EMPTY;

      data_out_sign_int <= 1'b0;

      data_mantissa_int <= ZERO_MANTISSA;
      data_quotient_int <= ZERO_MANTISSA;

      data_exponent_int <= ZERO_EXPONENT;

      data_sign_int <= 1'b0;

    end else begin
      case (divider_ctrl_fsm_int)
        STATE_STARTER: begin
          // Control Outputs
          ready <= 1'b0;

          if (start == 1'b1) begin
            // Data Internal
            data_mantissa_int <= {1'b0, data_a_in_mantissa_int};
            data_quotient_int <= ZERO_MANTISSA;

            data_exponent_int <= ({2'b00, data_a_in_exponent_int}) - ({2'b00, data_b_in_exponent_int}) + BIAS_EXPONENT;

            data_sign_int <= data_a_in_sign_int ^ data_b_in_sign_int;

            // Control Internal
            index_loop <= MANTISSA_SIZE + 1;

            // FSM Control
            divider_ctrl_fsm_int <= STATE_OPERATION;
          end

        end
        STATE_OPERATION: begin

          if (data_b_in_mantissa_int == LIMIT_MANTISSA && data_b_in_exponent_int == EXPONENT_EMPTY) begin
            // Data Outputs
            overflow_out <= 1'b1;

            // Control Outputs
            ready <= 1'b1;

            // Data Internal
            data_out_mantissa_int <= MANTISSA_EMPTY;
            data_out_exponent_int <= EXPONENT_FULL;
            data_out_sign_int     <= data_sign_int;

            // FSM Control
            divider_ctrl_fsm_int <= STATE_STARTER;
          end else
            if (data_exponent_int[EXPONENT_SIZE+1] == 1'b1 || data_exponent_int[EXPONENT_SIZE-1:0] == EXPONENT_EMPTY ||
                (data_a_in_exponent_int == EXPONENT_EMPTY && data_a_in_mantissa_int == MANTISSA_EMPTY) ||
                (data_b_in_exponent_int == EXPONENT_FULL && data_b_in_mantissa_int == MANTISSA_EMPTY)) begin
            // Control Outputs
            ready <= 1'b1;

            // Data Internal
            data_out_mantissa_int <= MANTISSA_EMPTY;
            data_out_exponent_int <= EXPONENT_EMPTY;
            data_out_sign_int     <= data_sign_int;

            // FSM Control
            divider_ctrl_fsm_int <= STATE_STARTER;
          end else begin
            // Data Internal
            data_mantissa_int <= data_mantissa_int - ({1'b1, data_b_in_mantissa_int});

            // FSM Control
            divider_ctrl_fsm_int <= STATE_NORMALIZATION;
          end

        end
        STATE_NORMALIZATION: begin

          // Data Internal
          if (data_mantissa_int[MANTISSA_SIZE+1] == 1'b1) begin
            data_quotient_int[0] <= 1'b1;
          end else begin
            data_mantissa_int    <= data_mantissa_int + ({1'b0, data_b_in_mantissa_int});
            data_quotient_int[0] <= 1'b0;
          end

          // FSM Control
          divider_ctrl_fsm_int <= STATE_ROUND;

        end
        STATE_ROUND: begin

          if (index_loop == 0) begin
            // Data Internal
            if (data_quotient_int[MANTISSA_SIZE+1] == 1'b0) begin
              data_exponent_int <= data_exponent_int - ONE_EXPONENT;
              data_quotient_int <= {data_quotient_int[MANTISSA_SIZE:0], 1'b0};
            end

            // FSM Control
            divider_ctrl_fsm_int <= STATE_ENDER;
          end else begin
            // Data Internal
            data_mantissa_int <= {data_mantissa_int[MANTISSA_SIZE:0], data_quotient_int[MANTISSA_SIZE+1]};
            data_quotient_int <= {data_quotient_int[MANTISSA_SIZE:0], 1'b0};

            // Control Internal
            index_loop <= index_loop - 1;

            // FSM Control
            divider_ctrl_fsm_int <= STATE_OPERATION;
          end

        end
        STATE_ENDER: begin

          // Data Internal
          if (data_exponent_int == ZERO_EXPONENT) begin
            // Underflow
            data_out_mantissa_int <= MANTISSA_EMPTY;
            data_out_exponent_int <= EXPONENT_EMPTY;
            data_out_sign_int     <= data_sign_int;
          end else if (data_exponent_int[EXPONENT_SIZE+1:EXPONENT_SIZE] == 2'b01) begin
            // Overflow
            data_out_mantissa_int <= MANTISSA_EMPTY;
            data_out_exponent_int <= EXPONENT_FULL;
            data_out_sign_int     <= data_sign_int;
          end else begin
            // Normal
            data_out_mantissa_int <= data_quotient_int[MANTISSA_SIZE+1:1];
            data_out_exponent_int <= data_exponent_int[EXPONENT_SIZE-1:0];
            data_out_sign_int     <= data_sign_int;
          end

          // Control Outputs
          ready <= 1'b1;

          // FSM Control
          divider_ctrl_fsm_int <= STATE_STARTER;

        end
        default: begin
          // FSM Control
          divider_ctrl_fsm_int <= STATE_STARTER;
        end
      endcase
    end
  end

  // Data Outputs
  assign data_out = {data_out_sign_int, data_out_exponent_int, data_out_mantissa_int[MANTISSA_SIZE-1:0]};

endmodule : accelerator_scalar_float_divider
