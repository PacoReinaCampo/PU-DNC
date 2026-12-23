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

// Define shared PNN controller declarations for the behavioral model.
package model_pnn_controller_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  // Types

  // Bundle the updated weights and biases.
  typedef struct packed {
    // Weight and bias arrays returned by the trainer.
    matrix_buffer matrix_w_output;
    vector_buffer vector_b_output;
  } trainer_output_t;

  // Functions

  // Evaluate the trainer vector differentiation operation.
  function automatic matrix_buffer function_trainer_vector_differentiation(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input matrix_buffer vector_input);
    // Local result storage.
    matrix_buffer result;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        result[matrix_index(t, l)] = fp_mul(fp_sub(vector_input[matrix_index(t, l)], vector_input[matrix_index(t-1, l)])
                                            , length_in);  // Scale the time difference.
      end
    end
    return result;
  endfunction

  // Evaluate the trainer matrix differentiation operation.
  function automatic tensor_buffer function_trainer_matrix_differentiation(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input tensor_buffer matrix_input);
    // Local result storage.
    tensor_buffer result;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int i = 0; i < int'(size_r_in); i++) begin
        for (int l = 0; l < int'(size_l_in); l++) begin
          result[tensor_index(t, i, l)] =
            fp_mul(fp_sub(matrix_input[tensor_index(t, i, l)], matrix_input[tensor_index(t-1, i, l)]),
                   length_in);  // Scale the time difference.
        end
      end
    end
    return result;
  endfunction

  // Evaluate the pnn convolutional controller operation.
  function automatic vector_buffer function_model_pnn_convolutional_controller(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer matrix_w_input,  // W matrix operand.
    input vector_buffer vector_b_input,  // B vector operand.
    input vector_buffer vector_x_input);
    // Intermediate matrix arithmetic result.
    matrix_buffer matrix_operation_int;
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)*x(t;x) + b(l))

    // W(l;x)*x(t;x)
    vector_one_operation_int =
      function_matrix_vector_convolution(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    // b(l)
    vector_two_operation_int = function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_b_input);

    // logistic(h(t;l))
    vector_h_output = function_vector_logistic(size_l_in, vector_two_operation_int);

    return vector_h_output;

  endfunction

  // Evaluate the pnn standard controller operation.
  function automatic vector_buffer function_model_pnn_standard_controller(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer matrix_w_input,  // W matrix operand.
    input vector_buffer vector_b_input,  // B vector operand.
    input vector_buffer vector_x_input);
    // Intermediate vector arithmetic result.
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)·x(t;x) + b(l))

    // W(l;x)·x(t;x)
    vector_one_operation_int =
      function_matrix_vector_product(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    // b(l)
    vector_two_operation_int = function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_b_input);

    // logistic(h(t;l))
    vector_h_output = function_vector_logistic(size_l_in, vector_two_operation_int);

    return vector_h_output;

  endfunction

  // Compute training updates for the pnn w path.
  function automatic matrix_buffer function_model_pnn_w_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_x_input,  // X vector operand.
    input matrix_buffer vector_h_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_x_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int x = 0; x < int'(size_x_in); x++) begin
          result[matrix_index(l, x)] =
            fp_add(result[matrix_index(l, x)],
                   fp_mul(time_delta, vector_x_input[matrix_index(t, x)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the pnn b path.
  function automatic vector_buffer function_model_pnn_b_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input);
    // Local result storage.
    vector_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        result[l]  = fp_add(result[l], time_delta);
      end
    end
    return result;
  endfunction

  // Compute training updates for the pnn path.
  function automatic trainer_output_t function_model_pnn_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_w_x_input,  // W X vector operand.
    input matrix_buffer vector_w_h_input,  // W H vector operand.
    input matrix_buffer vector_b_h_input);
    // Buffer the matrix results.
    matrix_buffer    matrix_w_output;
    vector_buffer    vector_b_output;
    trainer_output_t trainer_pnn_output;

    // TRAINER_STATE

    matrix_w_output = function_model_pnn_w_trainer(size_t_in, size_x_in, size_l_in, vector_w_x_input, vector_w_h_input);

    vector_b_output = function_model_pnn_b_trainer(size_t_in, size_l_in, vector_b_h_input);

    trainer_pnn_output.matrix_w_output = matrix_w_output;
    trainer_pnn_output.vector_b_output = vector_b_output;

    return trainer_pnn_output;

  endfunction

endpackage : model_pnn_controller_verilog_pkg
