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

// Define shared LSTM controller declarations for the behavioral model.
package model_lstm_controller_verilog_pkg;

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
        result[matrix_index(t, l)] =
          fp_mul(  // Scale the time difference.
                 fp_sub(vector_input[matrix_index(t, l)], vector_input[matrix_index(t-1, l)]), length_in);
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
            fp_mul(  // Scale the time difference.
                   fp_sub(matrix_input[tensor_index(t, i, l)], matrix_input[tensor_index(t-1, i, l)]), length_in);
        end
      end
    end
    return result;
  endfunction

  // Evaluate the activation convolutional gate vector operation.
  function automatic vector_buffer function_model_activation_convolutional_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_a_output;

    // a(t;l) = tanh(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                            tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                            tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // tanh(i(t;l))
    vector_a_output = function_vector_tanh(size_l_in, vector_adder);

    return vector_a_output;

  endfunction

  // Evaluate the input convolutional gate vector operation.
  function automatic vector_buffer function_model_input_convolutional_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_i_output;

    // i(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                            tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                            tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // logistic(i(t;l))
    vector_i_output = function_vector_logistic(size_l_in, vector_adder);

    return vector_i_output;

  endfunction

  // Evaluate the output convolutional gate vector operation.
  function automatic vector_buffer function_model_output_convolutional_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_o_output;

    // o(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                            tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                            tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // logistic(o(t;l))
    vector_o_output = function_vector_logistic(size_l_in, vector_adder);

    return vector_o_output;

  endfunction

  // Evaluate the forget convolutional gate vector operation.
  function automatic vector_buffer function_model_forget_convolutional_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_f_output;

    // f(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                            tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                            tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution =
      function_matrix_vector_convolution(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_convolution);

    // logistic(f(t;l))
    vector_f_output = function_vector_logistic(size_l_in, vector_adder);

    return vector_f_output;

  endfunction

  // Evaluate the state convolutional gate vector operation.
  function automatic vector_buffer function_model_state_convolutional_gate_vector(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input vector_buffer vector_s_input,  // S vector operand.
    input vector_buffer vector_i_input,  // I vector operand.
    input vector_buffer vector_f_input,  // F vector operand.
    input vector_buffer vector_a_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_first_operation_int;
    logic         [DATA_SIZE-1:0] scalar_second_operation_int;
    vector_buffer                 vector_s_output;

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)

    // s(t=0;l) = 0

    for (int l = 0; l < size_l_in; l++) begin
      scalar_first_operation_int = function_scalar_float_multiplier(vector_f_input[l], vector_s_input[l]);

      scalar_second_operation_int = function_scalar_float_multiplier(vector_i_input[l], vector_a_input[l]);

      vector_s_output[l] = function_scalar_float_adder(1'b1, scalar_first_operation_int, scalar_second_operation_int);
    end

    return vector_s_output;

  endfunction

  // Evaluate the hidden convolutional gate vector operation.
  function automatic vector_buffer function_model_hidden_convolutional_gate_vector(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input vector_buffer vector_s_input,  // S vector operand.
    input vector_buffer vector_o_input);
    // Buffer the vector results.
    vector_buffer vector_h_output;

    // h(t;l) = o(t;l) o tanh(s(t;l))

    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_vector_tanh(size_l_in, vector_s_input);

    vector_h_output = function_vector_float_multiplier(size_l_in, vector_o_input, vector_h_output);

    return vector_h_output;

  endfunction

  // Evaluate the LSTM convolutional controller operation.
  function automatic vector_buffer function_model_lstm_convolutional_controller(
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
    // Local vector storage for the input operands.
    vector_buffer vector_a_int;
    vector_buffer vector_f_int;
    vector_buffer vector_i_int;
    vector_buffer vector_o_int;
    vector_buffer vector_s_in_int;
    vector_buffer vector_s_out_int;
    vector_buffer vector_h_output;

    // VECTOR_ACTIVATION_STATE

    // a(t;l) = tanh(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_a_int = function_model_activation_convolutional_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_FORGET_STATE

    // f(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_f_int = function_model_forget_convolutional_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_INPUT_STATE

    // i(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_i_int = function_model_input_convolutional_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_STATE_STATE

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)
    // s(t=0;l) = 0
    vector_s_out_int = function_model_state_convolutional_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      vector_s_in_int,
      vector_i_int,
      vector_f_int,
      vector_a_int
    );

    // VECTOR_OUTPUT_GATE

    // o(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_o_int = function_model_output_convolutional_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_HIDDEN_GATE

    // h(t;l) = o(t;l) o tanh(s(t;l))
    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_model_hidden_convolutional_gate_vector(
      size_x_in, size_w_in, size_l_in, size_r_in, size_s_in, size_m_in, vector_s_out_int, vector_o_int);

    return vector_h_output;

  endfunction

  // Evaluate the activation standard gate vector operation.
  function automatic vector_buffer function_model_activation_standard_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_a_output;

    // a(t;l) = tanh(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                    tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product = function_matrix_vector_product(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product = function_matrix_vector_product(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                    tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product = function_matrix_vector_product(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // tanh(i(t;l))
    vector_a_output = function_vector_tanh(size_l_in, vector_adder);

    return vector_a_output;

  endfunction

  // Evaluate the input standard gate vector operation.
  function automatic vector_buffer function_model_input_standard_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_i_output;

    // i(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                    tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product = function_matrix_vector_product(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product = function_matrix_vector_product(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                    tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product = function_matrix_vector_product(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // logistic(i(t;l))
    vector_i_output = function_vector_logistic(size_l_in, vector_adder);

    return vector_i_output;

  endfunction

  // Evaluate the output standard gate vector operation.
  function automatic vector_buffer function_model_output_standard_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_o_output;

    // o(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                    tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product = function_matrix_vector_product(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product = function_matrix_vector_product(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                    tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product = function_matrix_vector_product(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // logistic(o(t;l))
    vector_o_output = function_vector_logistic(size_l_in, vector_adder);

    return vector_o_output;

  endfunction

  // Evaluate the forget standard gate vector operation.
  function automatic vector_buffer function_model_forget_standard_gate_vector(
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
    // Local tensor storage for the input operands.
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_f_output;

    // f(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_w_in, size_r_in, size_w_in,
                                                    tensor_k_input, matrix_r_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product = function_matrix_vector_product(size_l_in, size_x_in, size_x_in, matrix_w_input, vector_x_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product = function_matrix_vector_product(size_l_in, size_s_in, size_s_in, matrix_v_input, vector_xi_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product = function_tensor_matrix_product(size_r_in, size_l_in, size_m_in, size_r_in, size_m_in,
                                                    tensor_d_input, matrix_rho_input);

    vector_adder = function_vector_summation(size_l_in, size_r_in, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product = function_matrix_vector_product(size_l_in, size_l_in, size_l_in, matrix_u_input, vector_h_input);

    vector_adder = function_vector_float_adder(1'b0, size_l_in, vector_adder, matrix_product);

    // logistic(f(t;l))
    vector_f_output = function_vector_logistic(size_l_in, vector_adder);

    return vector_f_output;

  endfunction

  // Evaluate the state standard gate vector operation.
  function automatic vector_buffer function_model_state_standard_gate_vector(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input vector_buffer vector_s_input,  // S vector operand.
    input vector_buffer vector_i_input,  // I vector operand.
    input vector_buffer vector_f_input,  // F vector operand.
    input vector_buffer vector_a_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_first_operation_int;
    logic         [DATA_SIZE-1:0] scalar_second_operation_int;
    vector_buffer                 vector_s_output;

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)

    // s(t=0;l) = 0

    for (int l = 0; l < size_l_in; l++) begin
      scalar_first_operation_int = function_scalar_float_multiplier(vector_f_input[l], vector_s_input[l]);

      scalar_second_operation_int = function_scalar_float_multiplier(vector_i_input[l], vector_a_input[l]);

      vector_s_output[l] = function_scalar_float_adder(1'b1, scalar_first_operation_int, scalar_second_operation_int);
    end

    return vector_s_output;

  endfunction

  // Evaluate the hidden standard gate vector operation.
  function automatic vector_buffer function_model_hidden_standard_gate_vector(
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input vector_buffer vector_s_input,  // S vector operand.
    input vector_buffer vector_o_input);
    // Buffer the vector results.
    vector_buffer vector_h_output;

    // h(t;l) = o(t;l) o tanh(s(t;l))

    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_vector_tanh(size_l_in, vector_s_input);

    vector_h_output = function_vector_float_multiplier(size_l_in, vector_o_input, vector_h_output);

    return vector_h_output;

  endfunction

  // Evaluate the LSTM standard controller operation.
  function automatic vector_buffer function_model_lstm_standard_controller(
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
    // Local vector storage for the input operands.
    vector_buffer vector_a_int;
    vector_buffer vector_f_int;
    vector_buffer vector_i_int;
    vector_buffer vector_o_int;
    vector_buffer vector_s_in_int;
    vector_buffer vector_s_out_int;
    vector_buffer vector_h_output;

    // VECTOR_ACTIVATION_STATE

    // a(t;l) = tanh(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_a_int = function_model_activation_standard_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_FORGET_STATE

    // f(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_f_int = function_model_forget_standard_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_INPUT_STATE

    // i(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_i_int = function_model_input_standard_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_STATE_STATE

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)
    // s(t=0;l) = 0
    vector_s_out_int = function_model_state_standard_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      vector_s_in_int,
      vector_i_int,
      vector_f_int,
      vector_a_int
    );

    // VECTOR_OUTPUT_GATE

    // o(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_o_int = function_model_output_standard_gate_vector(
      size_x_in,
      size_w_in,
      size_l_in,
      size_r_in,
      size_s_in,
      size_m_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      matrix_v_input,
      tensor_d_input,
      vector_b_input,
      vector_x_input,
      matrix_r_input,
      vector_xi_input,
      matrix_rho_input,
      vector_h_input
    );

    // VECTOR_HIDDEN_GATE

    // h(t;l) = o(t;l) o tanh(s(t;l))
    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_model_hidden_standard_gate_vector(size_x_in, size_w_in, size_l_in, size_r_in, size_s_in,
                                                                 size_m_in, vector_s_out_int, vector_o_int);

    return vector_h_output;

  endfunction

  // Compute training updates for the LSTM activation w path.
  function automatic matrix_buffer function_model_lstm_activation_w_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_x_input,  // X vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_x_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            time_delta, vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)]))
        );
        for (int x = 0; x < int'(size_x_in); x++) begin
          result[matrix_index(l, x)] =
            fp_add(result[matrix_index(l, x)],
                   fp_mul(time_delta, vector_x_input[matrix_index(t, x)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM activation k path.
  function automatic tensor_buffer function_model_lstm_activation_k_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_w_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            time_delta, vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)]))
        );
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

  // Compute training updates for the LSTM activation u path.
  function automatic matrix_buffer function_model_lstm_activation_u_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            time_delta, vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)]))
        );
        for (int p = 0; p < int'(size_l_in); p++) begin
          result[matrix_index(l, p)] =
            fp_add(result[matrix_index(l, p)],
                   fp_mul(time_delta, vector_h_input[matrix_index(t-1, p)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM activation d path.
  function automatic tensor_buffer function_model_lstm_activation_d_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_m_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            time_delta, vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)]))
        );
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

  // Compute training updates for the LSTM activation v path.
  function automatic matrix_buffer function_model_lstm_activation_v_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_s_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            time_delta, vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)]))
        );
        for (int s = 0; s < int'(size_s_in); s++) begin
          result[matrix_index(l, s)] =
            fp_add(result[matrix_index(l, s)],
                   fp_mul(time_delta, vector_xi_input[matrix_index(t, s)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM activation b path.
  function automatic vector_buffer function_model_lstm_activation_b_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    vector_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            time_delta, vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)]))
        );
        result[l] = fp_add(result[l], time_delta);
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM activation path.
  function automatic trainer_output_t function_model_lstm_activation_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer vector_x_input,  // X vector operand.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Buffer the matrix results.
    matrix_buffer    matrix_w_output;
    tensor_buffer    tensor_k_output;
    matrix_buffer    matrix_u_output;
    matrix_buffer    matrix_v_output;
    tensor_buffer    tensor_d_output;
    vector_buffer    vector_b_output;
    trainer_output_t trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output = function_model_lstm_activation_w_trainer(size_t_in, size_x_in, size_l_in, vector_x_input,
                                                               vector_a_input, vector_i_input, vector_s_input);

    tensor_k_output = function_model_lstm_activation_k_trainer(
      size_t_in, size_w_in, size_l_in, size_r_in, matrix_r_input, vector_a_input, vector_i_input, vector_s_input);

    tensor_d_output = function_model_lstm_activation_d_trainer(
      size_t_in, size_l_in, size_r_in, size_m_in, matrix_rho_input, vector_a_input, vector_i_input, vector_s_input);

    matrix_v_output = function_model_lstm_activation_v_trainer(size_t_in, size_l_in, size_s_in, vector_xi_input,
                                                               vector_a_input, vector_i_input, vector_s_input);

    matrix_u_output = function_model_lstm_activation_u_trainer(size_t_in, size_l_in, vector_h_input, vector_a_input,
                                                               vector_i_input, vector_s_input);

    vector_b_output =
      function_model_lstm_activation_b_trainer(size_t_in, size_l_in, vector_a_input, vector_i_input, vector_s_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

  // Compute training updates for the LSTM forget w path.
  function automatic matrix_buffer function_model_lstm_forget_w_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_x_input,  // X vector operand.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_x_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_f_input[matrix_index(t, l)])
        );
        for (int x = 0; x < int'(size_x_in); x++) begin
          result[matrix_index(l, x)] =
            fp_add(result[matrix_index(l, x)],
                   fp_mul(time_delta, vector_x_input[matrix_index(t, x)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM forget k path.
  function automatic tensor_buffer function_model_lstm_forget_k_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_w_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_f_input[matrix_index(t, l)])
        );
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

  // Compute training updates for the LSTM forget u path.
  function automatic matrix_buffer function_model_lstm_forget_u_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_f_input[matrix_index(t, l)])
        );
        for (int p = 0; p < int'(size_l_in); p++) begin
          result[matrix_index(l, p)] =
            fp_add(result[matrix_index(l, p)],
                   fp_mul(time_delta, vector_h_input[matrix_index(t-1, p)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM forget v path.
  function automatic matrix_buffer function_model_lstm_forget_v_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_s_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_f_input[matrix_index(t, l)])
        );
        for (int s = 0; s < int'(size_s_in); s++) begin
          result[matrix_index(l, s)] =
            fp_add(result[matrix_index(l, s)],
                   fp_mul(time_delta, vector_xi_input[matrix_index(t, s)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM forget d path.
  function automatic tensor_buffer function_model_lstm_forget_d_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_m_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_f_input[matrix_index(t, l)])
        );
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

  // Compute training updates for the LSTM forget b path.
  function automatic vector_buffer function_model_lstm_forget_b_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    vector_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_f_input[matrix_index(t, l)])
        );
        result[l] = fp_add(result[l], time_delta);
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM forget path.
  function automatic trainer_output_t function_model_lstm_forget_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer vector_x_input,  // X vector operand.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_f_input,  // F vector operand.
    input matrix_buffer vector_s_input);
    // Buffer the matrix results.
    matrix_buffer    matrix_w_output;
    tensor_buffer    tensor_k_output;
    matrix_buffer    matrix_u_output;
    matrix_buffer    matrix_v_output;
    tensor_buffer    tensor_d_output;
    vector_buffer    vector_b_output;
    trainer_output_t trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output = function_model_lstm_forget_w_trainer(size_t_in, size_x_in, size_l_in, vector_x_input,
                                                           vector_f_input, vector_s_input);

    tensor_k_output = function_model_lstm_forget_k_trainer(size_t_in, size_w_in, size_l_in, size_r_in, matrix_r_input,
                                                           vector_f_input, vector_s_input);

    tensor_d_output = function_model_lstm_forget_d_trainer(size_t_in, size_l_in, size_r_in, size_m_in, matrix_rho_input,
                                                           vector_f_input, vector_s_input);

    matrix_v_output = function_model_lstm_forget_v_trainer(size_t_in, size_l_in, size_s_in, vector_xi_input,
                                                           vector_f_input, vector_s_input);

    matrix_u_output =
      function_model_lstm_forget_u_trainer(size_t_in, size_l_in, vector_h_input, vector_f_input, vector_s_input);

    vector_b_output = function_model_lstm_forget_b_trainer(size_t_in, size_l_in, vector_f_input, vector_s_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

  // Compute training updates for the LSTM input w path.
  function automatic matrix_buffer function_model_lstm_input_w_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_x_input,  // X vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_x_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_i_input[matrix_index(t, l)])
        );
        for (int x = 0; x < int'(size_x_in); x++) begin
          result[matrix_index(l, x)] =
            fp_add(result[matrix_index(l, x)],
                   fp_mul(time_delta, vector_x_input[matrix_index(t, x)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM input k path.
  function automatic tensor_buffer function_model_lstm_input_k_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_w_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_i_input[matrix_index(t, l)])
        );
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

  // Compute training updates for the LSTM input u path.
  function automatic matrix_buffer function_model_lstm_input_u_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_i_input[matrix_index(t, l)])
        );
        for (int p = 0; p < int'(size_l_in); p++) begin
          result[matrix_index(l, p)] =
            fp_add(result[matrix_index(l, p)],
                   fp_mul(time_delta, vector_h_input[matrix_index(t-1, p)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM input v path.
  function automatic matrix_buffer function_model_lstm_input_v_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_s_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_i_input[matrix_index(t, l)])
        );
        for (int s = 0; s < int'(size_s_in); s++) begin
          result[matrix_index(l, s)] =
            fp_add(result[matrix_index(l, s)],
                   fp_mul(time_delta, vector_xi_input[matrix_index(t, s)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM input d path.
  function automatic tensor_buffer function_model_lstm_input_d_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_m_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_i_input[matrix_index(t, l)])
        );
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

  // Compute training updates for the LSTM input b path.
  function automatic vector_buffer function_model_lstm_input_b_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Local result storage.
    vector_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_i_input[matrix_index(t, l)])
        );
        result[l] = fp_add(result[l], time_delta);
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM input path.
  function automatic trainer_output_t function_model_lstm_input_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer vector_x_input,  // X vector operand.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_i_input,  // I vector operand.
    input matrix_buffer vector_s_input);
    // Buffer the matrix results.
    matrix_buffer    matrix_w_output;
    tensor_buffer    tensor_k_output;
    matrix_buffer    matrix_u_output;
    matrix_buffer    matrix_v_output;
    tensor_buffer    tensor_d_output;
    vector_buffer    vector_b_output;
    trainer_output_t trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output = function_model_lstm_input_w_trainer(size_t_in, size_x_in, size_l_in, vector_x_input,
                                                          vector_a_input, vector_i_input, vector_s_input);

    tensor_k_output = function_model_lstm_input_k_trainer(size_t_in, size_w_in, size_l_in, size_r_in, matrix_r_input,
                                                          vector_a_input, vector_i_input, vector_s_input);

    tensor_d_output = function_model_lstm_input_d_trainer(size_t_in, size_l_in, size_r_in, size_m_in, matrix_rho_input,
                                                          vector_a_input, vector_i_input, vector_s_input);

    matrix_v_output = function_model_lstm_input_v_trainer(size_t_in, size_l_in, size_s_in, vector_xi_input,
                                                          vector_a_input, vector_i_input, vector_s_input);

    matrix_u_output = function_model_lstm_input_u_trainer(size_t_in, size_l_in, vector_h_input, vector_a_input,
                                                          vector_i_input, vector_s_input);

    vector_b_output =
      function_model_lstm_input_b_trainer(size_t_in, size_l_in, vector_a_input, vector_i_input, vector_s_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

  // Compute training updates for the LSTM output w path.
  function automatic matrix_buffer function_model_lstm_output_w_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_x_input,  // X vector operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_x_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_o_input[matrix_index(t, l)])
        );
        for (int x = 0; x < int'(size_x_in); x++) begin
          result[matrix_index(l, x)] =
            fp_add(result[matrix_index(l, x)],
                   fp_mul(time_delta, vector_x_input[matrix_index(t, x)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM output k path.
  function automatic tensor_buffer function_model_lstm_output_k_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_w_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_o_input[matrix_index(t, l)])
        );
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

  // Compute training updates for the LSTM output u path.
  function automatic matrix_buffer function_model_lstm_output_u_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_o_input[matrix_index(t, l)])
        );
        for (int p = 0; p < int'(size_l_in); p++) begin
          result[matrix_index(l, p)] =
            fp_add(result[matrix_index(l, p)],
                   fp_mul(time_delta, vector_h_input[matrix_index(t-1, p)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM output v path.
  function automatic matrix_buffer function_model_lstm_output_v_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Local result storage.
    matrix_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_s_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_o_input[matrix_index(t, l)])
        );
        for (int s = 0; s < int'(size_s_in); s++) begin
          result[matrix_index(l, s)] =
            fp_add(result[matrix_index(l, s)],
                   fp_mul(time_delta, vector_xi_input[matrix_index(t, s)]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM output d path.
  function automatic tensor_buffer function_model_lstm_output_d_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Local result storage.
    tensor_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE || size_r_in > CONTROL_SIZE || size_m_in > CONTROL_SIZE)
      $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_o_input[matrix_index(t, l)])
        );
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

  // Compute training updates for the LSTM output b path.
  function automatic vector_buffer function_model_lstm_output_b_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Local result storage.
    vector_buffer result;
    dnc_word      time_delta;
    result = '0;
    if (size_t_in > CONTROL_SIZE || size_l_in > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(size_t_in); t++) begin
      for (int l = 0; l < int'(size_l_in); l++) begin
        time_delta = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        time_delta = fp_mul(
          fp_mul(
            fp_mul(time_delta, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]
          ),
          fp_sub(
            ONE_DATA, vector_o_input[matrix_index(t, l)])
        );
        result[l] = fp_add(result[l], time_delta);
      end
    end
    return result;
  endfunction

  // Compute training updates for the LSTM output path.
  function automatic trainer_output_t function_model_lstm_output_trainer(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer vector_x_input,  // X vector operand.
    input tensor_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer vector_xi_input,  // XI vector operand.
    input tensor_buffer matrix_rho_input,  // RHO matrix operand.
    input matrix_buffer vector_h_input,  // H vector operand.
    input matrix_buffer vector_a_input,  // A vector operand.
    input matrix_buffer vector_o_input);
    // Buffer the matrix results.
    matrix_buffer    matrix_w_output;
    tensor_buffer    tensor_k_output;
    matrix_buffer    matrix_u_output;
    matrix_buffer    matrix_v_output;
    tensor_buffer    tensor_d_output;
    vector_buffer    vector_b_output;
    trainer_output_t trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output = function_model_lstm_output_w_trainer(size_t_in, size_x_in, size_l_in, vector_x_input,
                                                           vector_h_input, vector_a_input, vector_o_input);

    tensor_k_output = function_model_lstm_output_k_trainer(size_t_in, size_w_in, size_l_in, size_r_in, matrix_r_input,
                                                           vector_h_input, vector_a_input, vector_o_input);

    tensor_d_output = function_model_lstm_output_d_trainer(size_t_in, size_l_in, size_r_in, size_m_in, matrix_rho_input,
                                                           vector_h_input, vector_a_input, vector_o_input);

    matrix_v_output = function_model_lstm_output_v_trainer(size_t_in, size_l_in, size_s_in, vector_xi_input,
                                                           vector_h_input, vector_a_input, vector_o_input);

    matrix_u_output =
      function_model_lstm_output_u_trainer(size_t_in, size_l_in, vector_h_input, vector_a_input, vector_o_input);

    vector_b_output =
      function_model_lstm_output_b_trainer(size_t_in, size_l_in, vector_h_input, vector_a_input, vector_o_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

endpackage : model_lstm_controller_verilog_pkg
