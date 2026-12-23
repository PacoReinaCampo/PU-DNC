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

// Sequence top inputs under the selected test controls.
module accelerator_top_stimulus #(
  // SYSTEM-SIZE
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 64,

  // Operand dimensions used by the selected tests.
  parameter X = 64,
  parameter Y = 64,
  parameter N = 64,
  parameter W = 64,
  parameter L = 64,
  parameter R = 64,

  // Select the operations to exercise in this test.
  parameter STIMULUS_ACCELERATOR_TOP_TEST   = 0,
  parameter STIMULUS_ACCELERATOR_TOP_CASE_0 = 0,
  parameter STIMULUS_ACCELERATOR_TOP_CASE_1 = 0
) (
  // GLOBAL
  // Clock and controls for the test interface.
  output clk,
  output rst,

  // CONTROL
  // Start and completion handshake for accelerator top.
  output accelerator_top_start,
  input  accelerator_top_ready,

  // Qualify input samples on the W stream for accelerator top.
  output accelerator_top_w_in_l_enable,
  output accelerator_top_w_in_x_enable,

  // Qualify output samples on the W stream for accelerator top.
  input accelerator_top_w_out_l_enable,
  input accelerator_top_w_out_x_enable,

  // Qualify input samples on the K stream for accelerator top.
  output accelerator_top_k_in_i_enable,
  output accelerator_top_k_in_l_enable,
  output accelerator_top_k_in_k_enable,

  // Qualify output samples on the K stream for accelerator top.
  input accelerator_top_k_out_i_enable,
  input accelerator_top_k_out_l_enable,
  input accelerator_top_k_out_k_enable,

  // Qualify input samples on the U stream for accelerator top.
  output accelerator_top_u_in_l_enable,
  output accelerator_top_u_in_p_enable,

  // Qualify output samples on the U stream for accelerator top.
  input accelerator_top_u_out_l_enable,
  input accelerator_top_u_out_p_enable,

  // Qualify input samples on the B stream for accelerator top.
  output accelerator_top_b_in_enable,

  // Qualify output samples on the B stream for accelerator top.
  input accelerator_top_b_out_enable,

  // Qualify input samples on the X stream for accelerator top.
  output accelerator_top_x_in_enable,
  input  accelerator_top_y_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_top_size_x_in,
  output [DATA_SIZE-1:0] accelerator_top_size_y_in,
  output [DATA_SIZE-1:0] accelerator_top_size_n_in,
  output [DATA_SIZE-1:0] accelerator_top_size_w_in,
  output [DATA_SIZE-1:0] accelerator_top_size_l_in,
  output [DATA_SIZE-1:0] accelerator_top_size_r_in,

  // Input samples on the W stream for accelerator top.
  output [DATA_SIZE-1:0] accelerator_top_w_in,
  output [DATA_SIZE-1:0] accelerator_top_k_in,
  output [DATA_SIZE-1:0] accelerator_top_u_in,
  output [DATA_SIZE-1:0] accelerator_top_b_in,

  // Input samples on the X stream for accelerator top.
  output [DATA_SIZE-1:0] accelerator_top_x_in,
  input  [DATA_SIZE-1:0] accelerator_top_y_out
);

  //////////////////////////////////////////////////////////////////////////////
  // Types
  //////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////
  // Signals
  //////////////////////////////////////////////////////////////////////////////

endmodule : accelerator_top_stimulus
