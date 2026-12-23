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

// Sequence write heads inputs under the selected test controls.
module accelerator_write_heads_stimulus #(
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

  // ALLOCATION GATE
  // CONTROL
  // Start and completion handshake for accelerator allocation gate.
  output accelerator_allocation_gate_start,
  input  accelerator_allocation_gate_ready,

  // DATA
  // Input samples on the GA stream for accelerator allocation gate.
  output [DATA_SIZE-1:0] accelerator_allocation_gate_ga_in,
  input                  accelerator_allocation_gate_ga_out,

  // ERASE VECTOR
  // CONTROL
  // Start and completion handshake for accelerator erase vector.
  output accelerator_erase_vector_start,
  input  accelerator_erase_vector_ready,

  // Qualify input samples on the E stream for accelerator erase vector.
  output accelerator_erase_vector_e_in_enable,
  input  accelerator_erase_vector_e_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_erase_vector_size_w_in,
  output [DATA_SIZE-1:0] accelerator_erase_vector_e_in,
  input                  accelerator_erase_vector_e_out,

  // WRITE GATE
  // CONTROL
  // Start and completion handshake for accelerator write gate.
  output accelerator_write_gate_start,
  input  accelerator_write_gate_ready,

  // DATA
  // Input samples on the GW stream for accelerator write gate.
  output [DATA_SIZE-1:0] accelerator_write_gate_gw_in,
  input                  accelerator_write_gate_gw_out,

  // WRITE KEY
  // CONTROL
  // Start and completion handshake for accelerator write key.
  output accelerator_write_key_start,
  input  accelerator_write_key_ready,

  // Qualify input samples on the K stream for accelerator write key.
  output accelerator_write_key_k_in_enable,
  input  accelerator_write_key_k_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_write_key_size_w_in,
  output [DATA_SIZE-1:0] accelerator_write_key_k_in,
  input  [DATA_SIZE-1:0] accelerator_write_key_k_out,

  // WRITE STRENGTH
  // CONTROL
  // Start and completion handshake for accelerator write strength.
  output accelerator_write_strength_start,
  input  accelerator_write_strength_ready,

  // DATA
  // Input samples on the BETA stream for accelerator write strength.
  output [DATA_SIZE-1:0] accelerator_write_strength_beta_in,
  input  [DATA_SIZE-1:0] accelerator_write_strength_beta_out,

  // WRITE VECTOR
  // CONTROL
  // Start and completion handshake for accelerator write vector.
  output accelerator_write_vector_start,
  input  accelerator_write_vector_ready,

  // Qualify input samples on the V stream for accelerator write vector.
  output accelerator_write_vector_v_in_enable,
  input  accelerator_write_vector_v_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] accelerator_write_vector_size_w_in,
  output [DATA_SIZE-1:0] accelerator_write_vector_v_in,
  input  [DATA_SIZE-1:0] accelerator_write_vector_v_out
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

endmodule : accelerator_write_heads_stimulus
