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

package model_pnn_controller_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  //////////////////////////////////////////////////////////////////////////////
  // Types
  //////////////////////////////////////////////////////////////////////////////

  typedef struct packed {
    matrix_buffer matrix_w_output;
    vector_buffer vector_b_output;
  } trainer_output;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function automatic matrix_buffer function_trainer_vector_differentiation(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [DATA_SIZE-1:0] LENGTH_IN, input matrix_buffer vector_input);
    matrix_buffer result;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        result[matrix_index(t, l)] = fp_mul(fp_sub(vector_input[matrix_index(t, l)], vector_input[matrix_index(t-1, l)]), LENGTH_IN);
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_trainer_matrix_differentiation(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [DATA_SIZE-1:0] LENGTH_IN,
                                                                           input tensor_buffer matrix_input);
    tensor_buffer result;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int i = 0; i < int'(SIZE_R_IN); i++) begin
        for (int l = 0; l < int'(SIZE_L_IN); l++) begin
          result[tensor_index(t, i, l)] = fp_mul(fp_sub(matrix_input[tensor_index(t, i, l)], matrix_input[tensor_index(t-1, i, l)]), LENGTH_IN);
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_pnn_convolutional_controller(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer matrix_w_input, input vector_buffer vector_b_input,
                                                                               input vector_buffer vector_x_input);
    matrix_buffer matrix_operation_int;
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)*x(t;x) + b(l))

    // W(l;x)*x(t;x)
    vector_one_operation_int = function_matrix_vector_convolution(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    // b(l)
    vector_two_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_b_input);

    // logistic(h(t;l))
    vector_h_output          = function_vector_logistic(SIZE_L_IN, vector_two_operation_int);

    return vector_h_output;

  endfunction

  function automatic vector_buffer function_model_pnn_standard_controller(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer matrix_w_input, input vector_buffer vector_b_input,
                                                                          input vector_buffer vector_x_input);
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)·x(t;x) + b(l))

    // W(l;x)·x(t;x)
    vector_one_operation_int = function_matrix_vector_product(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    // b(l)
    vector_two_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_b_input);

    // logistic(h(t;l))
    vector_h_output          = function_vector_logistic(SIZE_L_IN, vector_two_operation_int);

    return vector_h_output;

  endfunction

  function automatic matrix_buffer function_model_pnn_w_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_x_input,
                                                                input matrix_buffer vector_h_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_X_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int x = 0; x < int'(SIZE_X_IN); x++) begin
          result[matrix_index(l, x)] = fp_add(result[matrix_index(l, x)], fp_mul(delta_t, vector_x_input[matrix_index(t, x)]));
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_pnn_b_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input);
    vector_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        result[l] = fp_add(result[l], delta_t);
      end
    end
    return result;
  endfunction

  function automatic trainer_output function_model_pnn_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_w_x_input,
                                                               input matrix_buffer vector_w_h_input, input matrix_buffer vector_b_h_input);
    matrix_buffer  matrix_w_output;
    vector_buffer  vector_b_output;
    trainer_output trainer_pnn_output;

    // TRAINER_STATE

    matrix_w_output                    = function_model_pnn_w_trainer(SIZE_T_IN, SIZE_X_IN, SIZE_L_IN, vector_w_x_input, vector_w_h_input);

    vector_b_output                    = function_model_pnn_b_trainer(SIZE_T_IN, SIZE_L_IN, vector_b_h_input);

    trainer_pnn_output.matrix_w_output = matrix_w_output;
    trainer_pnn_output.vector_b_output = vector_b_output;

    return trainer_pnn_output;

  endfunction

endpackage
