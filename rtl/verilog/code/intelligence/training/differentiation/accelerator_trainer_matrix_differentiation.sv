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

module accelerator_trainer_matrix_differentiation #(
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // GLOBAL
  input CLK,
  input RST,

  // CONTROL
  input      START,
  output reg READY,

  input X_IN_T_ENABLE,
  input X_IN_I_ENABLE,
  input X_IN_L_ENABLE,

  output reg X_OUT_T_ENABLE,
  output reg X_OUT_I_ENABLE,
  output reg X_OUT_L_ENABLE,

  output reg Y_OUT_T_ENABLE,
  output reg Y_OUT_I_ENABLE,
  output reg Y_OUT_L_ENABLE,

  // DATA
  input [CONTROL_SIZE-1:0] SIZE_T_IN,
  input [CONTROL_SIZE-1:0] SIZE_R_IN,
  input [CONTROL_SIZE-1:0] SIZE_L_IN,

  input [DATA_SIZE-1:0] LENGTH_IN,

  input [DATA_SIZE-1:0] X_IN,

  output reg [DATA_SIZE-1:0] Y_OUT
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Backward difference scaled by LENGTH_IN. Only the previous plane is needed.
  localparam integer MAX_DIM = 2**CONTROL_SIZE-1;
  dnc_word history [0:MAX_DIM*MAX_DIM-1];
  dnc_word scale;
  logic active;
  logic [CONTROL_SIZE-1:0] len_t, len_l, step, col;
  logic [CONTROL_SIZE-1:0] len_r, row;
  wire first = row == 0 && col == 0;
  wire [2*CONTROL_SIZE-1:0] addr = row*len_l + col;
  always @(posedge CLK or negedge RST) begin
    if (!RST) begin
      active <= 1'b0;
      READY <= 1'b0;
      X_OUT_T_ENABLE <= 1'b0;
      Y_OUT_T_ENABLE <= 1'b0;
      X_OUT_I_ENABLE <= 1'b0;
      Y_OUT_I_ENABLE <= 1'b0;
      X_OUT_L_ENABLE <= 1'b0;
      Y_OUT_L_ENABLE <= 1'b0;
      Y_OUT <= ZERO_DATA;
    end else begin
      READY <= 1'b0;
      X_OUT_T_ENABLE <= 1'b0;
      Y_OUT_T_ENABLE <= 1'b0;
      X_OUT_I_ENABLE <= 1'b0;
      Y_OUT_I_ENABLE <= 1'b0;
      X_OUT_L_ENABLE <= 1'b0;
      Y_OUT_L_ENABLE <= 1'b0;
      if (!active && START) begin
        len_t <= SIZE_T_IN;
        len_l <= SIZE_L_IN;
        scale <= LENGTH_IN;
        step <= 0;
        col <= 0;
        len_r <= SIZE_R_IN;
        row <= 0;
        if (SIZE_T_IN == 0 || SIZE_L_IN == 0 || SIZE_R_IN == 0)
          READY <= 1'b1;
        else begin
          active <= 1'b1;
          X_OUT_T_ENABLE <= 1'b1;
          X_OUT_I_ENABLE <= 1'b1;
          X_OUT_L_ENABLE <= 1'b1;
        end
      end else if (active && X_IN_L_ENABLE && (col != 0 || X_IN_I_ENABLE) && (!first || X_IN_T_ENABLE)) begin
        Y_OUT <= (step == 0) ? ZERO_DATA : fp_mul(fp_sub(X_IN, history[addr]), scale);
        Y_OUT_T_ENABLE <= first;
        Y_OUT_I_ENABLE <= col == 0;
        Y_OUT_L_ENABLE <= 1'b1;
        if (!(col + 1 == len_l && row + 1 == len_r && step + 1 == len_t)) begin
          X_OUT_T_ENABLE <= col + 1 == len_l && row + 1 == len_r;
          X_OUT_I_ENABLE <= col + 1 == len_l;
          X_OUT_L_ENABLE <= 1'b1;
        end
        history[addr] <= X_IN;
        if (col + 1 == len_l) begin
          col <= 0;
          if (row + 1 == len_r) begin
            row <= 0;
            if (step + 1 == len_t) begin
              READY <= 1'b1;
              active <= 1'b0;
            end else step <= step + 1;
          end else row <= row + 1;
        end else col <= col + 1;
      end
    end
  end
endmodule
