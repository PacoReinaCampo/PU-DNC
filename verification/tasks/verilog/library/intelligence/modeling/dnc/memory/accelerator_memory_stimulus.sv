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

// Sequence memory inputs under the selected test controls.
module accelerator_memory_stimulus #(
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

  // CONTROL
  // Start and completion handshake for accelerator memory.
  output accelerator_memory_start,
  input  accelerator_memory_ready,

  // Qualify input samples on the K READ stream for accelerator memory.
  output accelerator_memory_k_read_in_i_enable,
  output accelerator_memory_k_read_in_k_enable,

  // Qualify output samples on the K READ stream for accelerator memory.
  input accelerator_memory_k_read_out_i_enable,
  input accelerator_memory_k_read_out_k_enable,

  // Qualify input samples on the BETA READ stream for accelerator memory.
  output accelerator_memory_beta_read_in_enable,

  // Qualify output samples on the BETA READ stream for accelerator memory.
  input accelerator_memory_beta_read_out_enable,

  // Qualify input samples on the F READ stream for accelerator memory.
  output accelerator_memory_f_read_in_enable,

  // Qualify output samples on the F READ stream for accelerator memory.
  input accelerator_memory_f_read_out_enable,

  // Qualify input samples on the PI READ stream for accelerator memory.
  output accelerator_memory_pi_read_in_enable,

  // Qualify output samples on the PI READ stream for accelerator memory.
  input accelerator_memory_pi_read_out_enable,

  // Qualify input samples on the K WRITE stream for accelerator memory.
  output accelerator_memory_k_write_in_k_enable,

  // Qualify output samples on the K WRITE stream for accelerator memory.
  input accelerator_memory_k_write_out_k_enable,

  // Qualify input samples on the E WRITE stream for accelerator memory.
  output accelerator_memory_e_write_in_k_enable,

  // Qualify output samples on the E WRITE stream for accelerator memory.
  input accelerator_memory_e_write_out_k_enable,

  // Qualify input samples on the V WRITE stream for accelerator memory.
  output accelerator_memory_v_write_in_k_enable,

  // Qualify output samples on the V WRITE stream for accelerator memory.
  input accelerator_memory_v_write_out_k_enable,

  // Qualify output samples on the R stream for accelerator memory.
  input accelerator_memory_r_out_i_enable,
  input accelerator_memory_r_out_k_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_memory_size_r_in,
  output [DATA_SIZE-1:0] accelerator_memory_size_w_in,

  // Input samples on the K READ stream for accelerator memory.
  output [DATA_SIZE-1:0] accelerator_memory_k_read_in,
  output [DATA_SIZE-1:0] accelerator_memory_beta_read_in,
  output [DATA_SIZE-1:0] accelerator_memory_f_read_in,
  output [DATA_SIZE-1:0] accelerator_memory_pi_read_in,

  // Input samples on the K WRITE stream for accelerator memory.
  output [DATA_SIZE-1:0] accelerator_memory_k_write_in,
  output [DATA_SIZE-1:0] accelerator_memory_beta_write_in,
  output [DATA_SIZE-1:0] accelerator_memory_e_write_in,
  output [DATA_SIZE-1:0] accelerator_memory_v_write_in,
  output [DATA_SIZE-1:0] accelerator_memory_ga_write_in,
  output [DATA_SIZE-1:0] accelerator_memory_gw_write_in,

  // Output samples on the R stream for accelerator memory.
  input [DATA_SIZE-1:0] accelerator_memory_r_out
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

endmodule : accelerator_memory_stimulus
