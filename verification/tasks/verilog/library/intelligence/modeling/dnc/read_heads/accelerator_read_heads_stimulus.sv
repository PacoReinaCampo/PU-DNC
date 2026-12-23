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

// Sequence read heads memory inputs under the selected test controls.
module accelerator_read_heads_memory_stimulus #(
  // SYSTEM-SIZE
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 64,

  // Operand dimensions used by the selected tests.
  parameter X = 64,
  parameter Y = 64,
  parameter N = 64,
  parameter W = 64,
  parameter L = 64,
  parameter R = 64
) (
  // GLOBAL
  // Clock and controls for the test interface.
  output clk,
  output rst,

  // FREE GATES
  // CONTROL
  // Start and completion handshake for accelerator free gates.
  output accelerator_free_gates_start,
  input  accelerator_free_gates_ready,

  // Qualify input samples on the F stream for accelerator free gates.
  output accelerator_free_gates_f_in_enable,
  input  accelerator_free_gates_f_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_free_gates_size_r_in,
  output [DATA_SIZE-1:0] accelerator_free_gates_f_in,
  output                 accelerator_free_gates_f_out,

  // READ KEYS
  // CONTROL
  // Start and completion handshake for accelerator read keys.
  output accelerator_read_keys_start,
  output accelerator_read_keys_ready,

  // Qualify input samples on the K stream for accelerator read keys.
  output accelerator_read_keys_k_in_i_enable,
  output accelerator_read_keys_k_in_k_enable,
  output accelerator_read_keys_k_out_i_enable,
  output accelerator_read_keys_k_out_k_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_read_keys_size_r_in,
  output [DATA_SIZE-1:0] accelerator_read_keys_size_w_in,
  output [DATA_SIZE-1:0] accelerator_read_keys_k_in,
  output [DATA_SIZE-1:0] accelerator_read_keys_k_out,

  // READ MODES
  // CONTROL
  // Start and completion handshake for accelerator read modes.
  output accelerator_read_modes_start,
  output accelerator_read_modes_ready,

  // Qualify input samples on the PI stream for accelerator read modes.
  output accelerator_read_modes_pi_in_i_enable,
  output accelerator_read_modes_pi_in_p_enable,
  output accelerator_read_modes_pi_out_i_enable,
  output accelerator_read_modes_pi_out_p_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_read_modes_size_r_in,
  output [DATA_SIZE-1:0] accelerator_read_modes_pi_in,
  output [DATA_SIZE-1:0] accelerator_read_modes_pi_out,

  // READ STRENGTHS
  // CONTROL
  // Start and completion handshake for accelerator read strengths.
  output accelerator_read_strengths_start,
  output accelerator_read_strengths_ready,

  // Qualify input samples on the BETA stream for accelerator read strengths.
  output accelerator_read_strengths_beta_in_enable,
  output accelerator_read_strengths_beta_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_read_strengths_size_r_in,
  output [DATA_SIZE-1:0] accelerator_read_strengths_beta_in,
  output [DATA_SIZE-1:0] accelerator_read_strengths_beta_out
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

endmodule : accelerator_read_heads_memory_stimulus
