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

// Define shared FNN controller declarations for the behavioral model.
package model_fnn_controller_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  // Types

  // Bundle the updated weights and biases.
  typedef struct packed {
    // Weight and bias arrays returned by the trainer.
    matrix_buffer matrix_w_output;
    tensor_buffer tensor_k_output;
    matrix_buffer matrix_v_output;
    tensor_buffer tensor_d_output;
    matrix_buffer matrix_u_output;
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

  // Evaluate the FNN convolutional controller operation.
  function automatic vector_buffer function_model_fnn_convolutional_controller(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer matrix_w_input,  // W matrix operand.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input matrix_buffer matrix_u_input,  // U matrix operand.
    input matrix_buffer matrix_v_input,  // V matrix operand.
    input tensor_buffer tensor_d_input,  // D tensor operand.
    input vector_buffer vector_b_input,  // B vector operand.
    input vector_buffer vector_x_input,  // X vector operand.
    input matrix_buffer matrix_r_input,  // R matrix operand.
    input vector_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer matrix_rho_input,  // RHO matrix operand.
    input vector_buffer vector_h_input);
    // Intermediate matrix arithmetic result.
    matrix_buffer matrix_operation_int;
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    matrix_operation_int = function_tensor_matrix_convolution(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                              tensor_k_input, matrix_r_input);

    vector_one_operation_int = function_vector_summation(size_l_in, size_r_in, matrix_operation_int);

    // W(l;x)*x(t;x)
    vector_two_operation_int =
      function_matrix_vector_convolution(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_one_operation_int =
      function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_two_operation_int);

    // V(l;s)*xi(t;s)
    vector_two_operation_int =
      function_matrix_vector_convolution(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_one_operation_int =
      function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_two_operation_int);

    // D(i;l;m)*rho(t;i;m)
    matrix_operation_int = function_tensor_matrix_convolution(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                              tensor_d_input, matrix_rho_input);

    vector_two_operation_int = function_vector_summation(size_l_in, size_r_in, matrix_operation_int);

    // b(l)
    vector_one_operation_int = function_vector_float_adder(1'b0, size_l_in, vector_b_input, vector_two_operation_int);

    // U(l;l)*h(t-1;l)
    vector_two_operation_int =
      function_matrix_vector_convolution(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_one_operation_int =
      function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_two_operation_int);

    // logistic(h(t;l))
    vector_h_output = function_vector_logistic(size_l_in, vector_one_operation_int);

    return vector_h_output;

  endfunction

  // Evaluate the FNN standard controller operation.
  function automatic vector_buffer function_model_fnn_standard_controller(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer matrix_w_input,  // W matrix operand.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input matrix_buffer matrix_u_input,  // U matrix operand.
    input matrix_buffer matrix_v_input,  // V matrix operand.
    input tensor_buffer tensor_d_input,  // D tensor operand.
    input vector_buffer vector_b_input,  // B vector operand.
    input vector_buffer vector_x_input,  // X vector operand.
    input matrix_buffer matrix_r_input,  // R matrix operand.
    input vector_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer matrix_rho_input,  // RHO matrix operand.
    input vector_buffer vector_h_input);
    // Intermediate matrix arithmetic result.
    matrix_buffer matrix_operation_int;
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    matrix_operation_int = function_tensor_matrix_product(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                          tensor_k_input, matrix_r_input);

    vector_one_operation_int = function_vector_summation(size_l_in, size_r_in, matrix_operation_int);

    // W(l;x)·x(t;x)
    vector_two_operation_int =
      function_matrix_vector_product(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_one_operation_int =
      function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_two_operation_int);

    // V(l;s)·xi(t;s)
    vector_two_operation_int =
      function_matrix_vector_product(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_one_operation_int =
      function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_two_operation_int);

    // D(i;l;m)·rho(t;i;m)
    matrix_operation_int = function_tensor_matrix_product(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                          tensor_d_input, matrix_rho_input);

    vector_two_operation_int = function_vector_summation(size_l_in, size_r_in, matrix_operation_int);

    // b(l)
    vector_one_operation_int = function_vector_float_adder(1'b0, size_l_in, vector_b_input, vector_two_operation_int);

    // U(l;l)·h(t-1;l)
    vector_two_operation_int =
      function_matrix_vector_product(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_one_operation_int =
      function_vector_float_adder(1'b0, size_l_in, vector_one_operation_int, vector_two_operation_int);

    // logistic(h(t;l))
    vector_h_output = function_vector_logistic(size_l_in, vector_one_operation_int);

    return vector_h_output;

  endfunction

  // Compute training updates for the FNN w path.
  function automatic matrix_buffer function_model_fnn_w_trainer(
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

  // Compute training updates for the FNN k path.
  function automatic tensor_buffer function_model_fnn_k_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_h_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_w_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int i = 0; i < int'(size_r_in); i++) begin
          for (int k = 0; k < int'(size_w_in); k++) begin
            result[tensor_index(l, i, k)] =
              fp_add(result[tensor_index(l, i, k)],
                     fp_mul(time_delta, matrix_r_input[tensor_index(t, i, k)]));  // Accumulate the weighted update.
          end
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the FNN u path.
  function automatic matrix_buffer function_model_fnn_u_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int p = 0; p < int'(size_l_in); p++) begin
          result[matrix_index(l, p)] =
            fp_add(result[matrix_index(l, p)],
                   fp_mul(time_delta, vector_h_input[matrix_index(t-1, p)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the FNN v path.
  function automatic matrix_buffer function_model_fnn_v_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer vector_h_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_s_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int s = 0; s < int'(size_s_in); s++) begin
          result[matrix_index(l, s)] =
            fp_add(result[matrix_index(l, s)],
                   fp_mul(time_delta, vector_xi_input[matrix_index(t, s)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the FNN d path.
  function automatic tensor_buffer function_model_fnn_d_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_h_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_m_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int i = 0; i < int'(size_r_in); i++) begin
          for (int m = 0; m < int'(size_m_in); m++) begin
            result[tensor_index(l, i, m)] =
              fp_add(result[tensor_index(l, i, m)],
                     fp_mul(time_delta, matrix_rho_input[tensor_index(t, i, m)]));  // Accumulate the weighted update.
          end
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the FNN b path.
  function automatic vector_buffer function_model_fnn_b_trainer(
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

  // Compute training updates for the FNN path.
  function automatic trainer_output_t function_model_fnn_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer vector_w_x_input,  // W X vector operand.
    input tensor_buffer matrix_w_r_input,  // W R matrix operand.
    input matrix_buffer vector_w_xi_input,  // W XI vector operand.
    input tensor_buffer matrix_w_rho_input,  // W RHO matrix operand.
    input matrix_buffer vector_w_h_input,  // W H vector operand.
    input matrix_buffer vector_k_x_input,  // K X vector operand.
    input tensor_buffer matrix_k_r_input,  // K R matrix operand.
    input matrix_buffer vector_k_xi_input,  // K XI vector operand.
    input tensor_buffer matrix_k_rho_input,  // K RHO matrix operand.
    input matrix_buffer vector_k_h_input,  // K H vector operand.
    input matrix_buffer vector_v_x_input,  // V X vector operand.
    input tensor_buffer matrix_v_r_input,  // V R matrix operand.
    input matrix_buffer vector_v_xi_input,  // V XI vector operand.
    input tensor_buffer matrix_v_rho_input,  // V RHO matrix operand.
    input matrix_buffer vector_v_h_input,  // V H vector operand.
    input matrix_buffer vector_d_x_input,  // D X vector operand.
    input tensor_buffer matrix_d_r_input,  // D R matrix operand.
    input matrix_buffer vector_d_xi_input,  // D XI vector operand.
    input tensor_buffer matrix_d_rho_input,  // D RHO matrix operand.
    input matrix_buffer vector_d_h_input,  // D H vector operand.
    input matrix_buffer vector_u_x_input,  // U X vector operand.
    input tensor_buffer matrix_u_r_input,  // U R matrix operand.
    input matrix_buffer vector_u_xi_input,  // U XI vector operand.
    input tensor_buffer matrix_u_rho_input,  // U RHO matrix operand.
    input matrix_buffer vector_u_h_input,  // U H vector operand.
    input matrix_buffer vector_b_x_input,  // B X vector operand.
    input tensor_buffer matrix_b_r_input,  // B R matrix operand.
    input matrix_buffer vector_b_xi_input,  // B XI vector operand.
    input tensor_buffer matrix_b_rho_input,  // B RHO matrix operand.
    input matrix_buffer vector_b_h_input);
    // Buffer the matrix results.
    matrix_buffer    matrix_w_output;
    tensor_buffer    tensor_k_output;
    matrix_buffer    matrix_v_output;
    tensor_buffer    tensor_d_output;
    matrix_buffer    matrix_u_output;
    vector_buffer    vector_b_output;
    trainer_output_t trainer_fnn_output;

    // TRAINER_STATE

    matrix_w_output = function_model_fnn_w_trainer(size_t_in, size_x_in, size_l_in, vector_w_x_input, vector_w_h_input);

    tensor_k_output =
      function_model_fnn_k_trainer(size_t_in, size_w_in, size_l_in, size_r_in, matrix_k_r_input, vector_k_h_input);

    matrix_u_output = function_model_fnn_u_trainer(size_t_in, size_l_in, vector_u_h_input);

    tensor_d_output =
      function_model_fnn_d_trainer(size_t_in, size_l_in, size_r_in, size_m_in, matrix_d_rho_input, vector_d_h_input);

    matrix_v_output =
      function_model_fnn_v_trainer(size_t_in, size_l_in, size_s_in, vector_v_xi_input, vector_v_h_input);

    vector_b_output = function_model_fnn_b_trainer(size_t_in, size_l_in, vector_b_h_input);

    trainer_fnn_output.matrix_w_output = matrix_w_output;
    trainer_fnn_output.tensor_k_output = tensor_k_output;
    trainer_fnn_output.matrix_v_output = matrix_v_output;
    trainer_fnn_output.tensor_d_output = tensor_d_output;
    trainer_fnn_output.matrix_u_output = matrix_u_output;
    trainer_fnn_output.vector_b_output = vector_b_output;

    return trainer_fnn_output;

  endfunction

endpackage : model_fnn_controller_verilog_pkg
