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

// Sequence function inputs under the selected test controls.
module accelerator_function_stimulus #(
  // SYSTEM-SIZE
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4,

  // Operand dimensions used by the selected tests.
  parameter X = 64,
  parameter Y = 64,
  parameter N = 64,
  parameter W = 64,
  parameter L = 64,
  parameter R = 64,

  // SCALAR-FUNCTIONALITY
  parameter STIMULUS_ACCELERATOR_SCALAR_COSH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_SINH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_TANH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_EXPONENTIATOR_TEST   = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_LOGARITHM_TEST       = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_COSH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_SINH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_TANH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_EXPONENTIATOR_CASE_0 = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_LOGARITHM_CASE_0     = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_COSH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_SINH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_TANH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_EXPONENTIATOR_CASE_1 = 0,
  parameter STIMULUS_ACCELERATOR_SCALAR_LOGARITHM_CASE_1     = 0,

  // VECTOR-FUNCTIONALITY
  parameter STIMULUS_ACCELERATOR_VECTOR_COSH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_SINH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_TANH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_EXPONENTIATOR_TEST   = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_LOGARITHM_TEST       = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_COSH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_SINH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_TANH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_EXPONENTIATOR_CASE_0 = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_LOGARITHM_CASE_0     = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_COSH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_SINH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_TANH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_EXPONENTIATOR_CASE_1 = 0,
  parameter STIMULUS_ACCELERATOR_VECTOR_LOGARITHM_CASE_1     = 0,

  // MATRIX-FUNCTIONALITY
  parameter STIMULUS_ACCELERATOR_MATRIX_COSH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_SINH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_TANH_TEST            = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_EXPONENTIATOR_TEST   = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_LOGARITHM_TEST       = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_COSH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_SINH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_TANH_CASE_0          = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_EXPONENTIATOR_CASE_0 = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_LOGARITHM_CASE_0     = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_COSH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_SINH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_TANH_CASE_1          = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_EXPONENTIATOR_CASE_1 = 0,
  parameter STIMULUS_ACCELERATOR_MATRIX_LOGARITHM_CASE_1     = 0
) (
  // GLOBAL
  // Clock and controls for the test interface.
  output clk,
  output rst,

  //////////////////////////////////////////////////////////////////////////////
  // STIMULUS SCALAR
  //////////////////////////////////////////////////////////////////////////////

  // SCALAR COSH
  // CONTROL
  // Start and completion handshake for scalar cosh.
  output scalar_cosh_start,
  input  scalar_cosh_ready,

  // DATA
  // Input samples on the DATA stream for scalar cosh.
  output [DATA_SIZE-1:0] scalar_cosh_data_in,
  input  [DATA_SIZE-1:0] scalar_cosh_data_out,

  // SCALAR SINH
  // CONTROL
  // Start and completion handshake for scalar sinh.
  output scalar_sinh_start,
  input  scalar_sinh_ready,

  // DATA
  // Input samples on the DATA stream for scalar sinh.
  output [DATA_SIZE-1:0] scalar_sinh_data_in,
  input  [DATA_SIZE-1:0] scalar_sinh_data_out,

  // SCALAR TANH
  // CONTROL
  // Start and completion handshake for scalar tanh.
  output scalar_tanh_start,
  input  scalar_tanh_ready,

  // DATA
  // Input samples on the DATA stream for scalar tanh.
  output [DATA_SIZE-1:0] scalar_tanh_data_in,
  input  [DATA_SIZE-1:0] scalar_tanh_data_out,

  // CONTROL
  // Start and completion handshake for scalar exponentiator.
  output scalar_exponentiator_start,
  input  scalar_exponentiator_ready,

  // DATA
  // Input samples on the DATA stream for scalar exponentiator.
  output [DATA_SIZE-1:0] scalar_exponentiator_data_in,
  input  [DATA_SIZE-1:0] scalar_exponentiator_data_out,

  // SCALAR LOGARITHM
  // CONTROL
  // Start and completion handshake for scalar logarithm.
  output scalar_logarithm_start,
  input  scalar_logarithm_ready,

  // DATA
  // Input samples on the DATA stream for scalar logarithm.
  output [DATA_SIZE-1:0] scalar_logarithm_data_in,
  input  [DATA_SIZE-1:0] scalar_logarithm_data_out,

  //////////////////////////////////////////////////////////////////////////////
  // STIMULUS VECTOR
  //////////////////////////////////////////////////////////////////////////////

  // VECTOR COSH
  // CONTROL
  // Start and completion handshake for vector cosh.
  output vector_cosh_start,
  input  vector_cosh_ready,

  // Qualify input samples on the COSH stream for vector.
  output vector_cosh_data_in_enable,
  input  vector_cosh_data_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] vector_cosh_size_in,
  output [DATA_SIZE-1:0] vector_cosh_data_in,
  input  [DATA_SIZE-1:0] vector_cosh_data_out,

  // VECTOR SINH
  // CONTROL
  // Start and completion handshake for vector sinh.
  output vector_sinh_start,
  input  vector_sinh_ready,

  // Qualify input samples on the SINH stream for vector.
  output vector_sinh_data_in_enable,
  input  vector_sinh_data_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] vector_sinh_size_in,
  output [DATA_SIZE-1:0] vector_sinh_data_in,
  input  [DATA_SIZE-1:0] vector_sinh_data_out,

  // VECTOR TANH
  // CONTROL
  // Start and completion handshake for vector tanh.
  output vector_tanh_start,
  input  vector_tanh_ready,

  // Qualify input samples on the TANH stream for vector.
  output vector_tanh_data_in_enable,
  input  vector_tanh_data_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] vector_tanh_size_in,
  output [DATA_SIZE-1:0] vector_tanh_data_in,
  input  [DATA_SIZE-1:0] vector_tanh_data_out,

  // VECTOR EXPONENTIATOR
  // CONTROL
  // Start and completion handshake for vector exponentiator.
  output vector_exponentiator_start,
  input  vector_exponentiator_ready,

  // Qualify input samples for vector exponentiator.
  output vector_exponentiator_data_in_enable,
  input  vector_exponentiator_data_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] vector_exponentiator_size_in,
  output [DATA_SIZE-1:0] vector_exponentiator_data_in,
  input  [DATA_SIZE-1:0] vector_exponentiator_data_out,

  // VECTOR LOGARITHM
  // CONTROL
  // Start and completion handshake for vector logarithm.
  output vector_logarithm_start,
  input  vector_logarithm_ready,

  // Qualify input samples for vector logarithm.
  output vector_logarithm_data_in_enable,
  input  vector_logarithm_data_out_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] vector_logarithm_size_in,
  output [DATA_SIZE-1:0] vector_logarithm_data_in,
  input  [DATA_SIZE-1:0] vector_logarithm_data_out,

  //////////////////////////////////////////////////////////////////////////////
  // STIMULUS MATRIX
  //////////////////////////////////////////////////////////////////////////////

  // MATRIX COSH
  // CONTROL
  // Start and completion handshake for matrix cosh.
  output matrix_cosh_start,
  input  matrix_cosh_ready,

  // Qualify input samples on the COSH stream for matrix.
  output matrix_cosh_data_in_i_enable,
  output matrix_cosh_data_in_j_enable,
  input  matrix_cosh_data_out_i_enable,
  input  matrix_cosh_data_out_j_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] matrix_cosh_size_i_in,
  output [DATA_SIZE-1:0] matrix_cosh_size_j_in,
  output [DATA_SIZE-1:0] matrix_cosh_data_in,
  input  [DATA_SIZE-1:0] matrix_cosh_data_out,

  // MATRIX SINH
  // CONTROL
  // Start and completion handshake for matrix sinh.
  output matrix_sinh_start,
  input  matrix_sinh_ready,

  // Qualify input samples on the SINH stream for matrix.
  output matrix_sinh_data_in_i_enable,
  output matrix_sinh_data_in_j_enable,
  input  matrix_sinh_data_out_i_enable,
  input  matrix_sinh_data_out_j_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] matrix_sinh_size_i_in,
  output [DATA_SIZE-1:0] matrix_sinh_size_j_in,
  output [DATA_SIZE-1:0] matrix_sinh_data_in,
  input  [DATA_SIZE-1:0] matrix_sinh_data_out,

  // MATRIX TANH
  // CONTROL
  // Start and completion handshake for matrix tanh.
  output matrix_tanh_start,
  input  matrix_tanh_ready,

  // Qualify input samples on the TANH stream for matrix.
  output matrix_tanh_data_in_i_enable,
  output matrix_tanh_data_in_j_enable,
  input  matrix_tanh_data_out_i_enable,
  input  matrix_tanh_data_out_j_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] matrix_tanh_size_i_in,
  output [DATA_SIZE-1:0] matrix_tanh_size_j_in,
  output [DATA_SIZE-1:0] matrix_tanh_data_in,
  input  [DATA_SIZE-1:0] matrix_tanh_data_out,

  // MATRIX EXPONENTIATOR
  // CONTROL
  // Start and completion handshake for matrix exponentiator.
  output matrix_exponentiator_start,
  input  matrix_exponentiator_ready,

  // Qualify input samples for matrix exponentiator.
  output matrix_exponentiator_data_in_i_enable,
  output matrix_exponentiator_data_in_j_enable,
  input  matrix_exponentiator_data_out_i_enable,
  input  matrix_exponentiator_data_out_j_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] matrix_exponentiator_size_i_in,
  output [DATA_SIZE-1:0] matrix_exponentiator_size_j_in,
  output [DATA_SIZE-1:0] matrix_exponentiator_data_in,
  input  [DATA_SIZE-1:0] matrix_exponentiator_data_out,

  // MATRIX LOGARITHM
  // CONTROL
  // Start and completion handshake for matrix logarithm.
  output matrix_logarithm_start,
  input  matrix_logarithm_ready,

  // Qualify input samples for matrix logarithm.
  output matrix_logarithm_data_in_i_enable,
  output matrix_logarithm_data_in_j_enable,
  input  matrix_logarithm_data_out_i_enable,
  input  matrix_logarithm_data_out_j_enable,

  // DATA
  // Operand dimensions and data for the current operation.
  output [DATA_SIZE-1:0] matrix_logarithm_size_i_in,
  output [DATA_SIZE-1:0] matrix_logarithm_size_j_in,
  output [DATA_SIZE-1:0] matrix_logarithm_data_in,
  input  [DATA_SIZE-1:0] matrix_logarithm_data_out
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

endmodule : accelerator_function_stimulus
