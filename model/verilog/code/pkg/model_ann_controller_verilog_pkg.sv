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

// Define shared ANN controller declarations for the behavioral model.
package model_ann_controller_verilog_pkg;

  import model_arithmetic_verilog_pkg::DATA_SIZE;
  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;

  // Functions

  // Evaluate the masked multi head attention operation.
  function automatic matrix_buffer function_model_masked_multi_head_attention(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_h_in,  // Extent for H.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input tensor_buffer tensor_q_input,  // Q tensor operand.
    input tensor_buffer tensor_v_input,  // V tensor operand.
    input matrix_buffer matrix_m_input,  // M matrix operand.
    input matrix_buffer matrix_w_oh_input,  // W OH matrix operand.
    input matrix_buffer matrix_x_input);
    // Buffer the matrix results.
    matrix_buffer matrix_y_output;

    // The VHDL reference leaves this result undefined.

    return matrix_y_output;

  endfunction

  // Evaluate the masked scaled dot product attention operation.
  function automatic matrix_buffer function_model_masked_scaled_dot_product_attention(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input matrix_buffer matrix_k_input,  // K matrix operand.
    input matrix_buffer matrix_q_input,  // Q matrix operand.
    input matrix_buffer matrix_v_input,  // V matrix operand.
    input matrix_buffer matrix_m_input,  // M matrix operand.
    input matrix_buffer matrix_x_input);
    // Local matrix storage for the input operands.
    matrix_buffer matrix_k_int;
    matrix_buffer matrix_q_int;
    matrix_buffer matrix_v_int;
    matrix_buffer matrix_operation_int;
    matrix_buffer matrix_dimension_int;
    matrix_buffer matrix_u_output;

    matrix_k_int = function_model_keys_vector(size_n_in, size_d_in, size_k_in, matrix_k_input, matrix_x_input);

    matrix_q_int = function_model_keys_vector(size_n_in, size_d_in, size_k_in, matrix_q_input, matrix_x_input);

    matrix_operation_int = function_matrix_transpose(size_n_in, size_n_in, matrix_k_int);

    matrix_operation_int =
      function_matrix_product(size_n_in, size_n_in, size_n_in, size_n_in, matrix_q_int, matrix_operation_int);

    matrix_operation_int =
      function_matrix_float_adder(1'b0, size_n_in, size_n_in, matrix_operation_int, matrix_m_input);

    for (int i = 0; i < size_n_in; i++) begin
      for (int j = 0; j < size_n_in; j++) begin
        matrix_dimension_int[matrix_index(i, j)] = $realtobits($sqrt(real'(size_d_in)));
      end
    end

    matrix_operation_int =
      function_matrix_float_divider(size_n_in, size_n_in, matrix_operation_int, matrix_dimension_int);

    matrix_operation_int = function_matrix_softmax(size_n_in, size_n_in, matrix_operation_int);

    matrix_v_int = function_model_keys_vector(size_n_in, size_d_in, size_k_in, matrix_v_input, matrix_x_input);

    matrix_u_output =
      function_matrix_product(size_n_in, size_n_in, size_n_in, size_n_in, matrix_operation_int, matrix_v_int);

    return matrix_u_output;

  endfunction

  // Evaluate the multi head attention operation.
  function automatic matrix_buffer function_model_multi_head_attention(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_h_in,  // Extent for H.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input tensor_buffer tensor_q_input,  // Q tensor operand.
    input tensor_buffer tensor_v_input,  // V tensor operand.
    input matrix_buffer matrix_w_oh_input,  // W OH matrix operand.
    input matrix_buffer matrix_x_input);
    // Buffer the matrix results.
    matrix_buffer matrix_y_output;

    // The VHDL reference leaves this result undefined.

    return matrix_y_output;

  endfunction

  // Evaluate the scaled dot product attention operation.
  function automatic matrix_buffer function_model_scaled_dot_product_attention(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_h_in,  // Extent for H.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input tensor_buffer tensor_q_input,  // Q tensor operand.
    input tensor_buffer tensor_v_input,  // V tensor operand.
    input matrix_buffer matrix_x_input);
    // Buffer the matrix results.
    matrix_buffer matrix_u_output;

    // The VHDL reference leaves this result undefined.

    return matrix_u_output;

  endfunction

  // Evaluate the inputs vector operation.
  function automatic tensor_buffer function_model_inputs_vector(
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_p_in,  // Extent for P.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input matrix_buffer matrix_w_input,  // W matrix operand.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input matrix_buffer matrix_v_input,  // V matrix operand.
    input tensor_buffer tensor_d_input,  // D tensor operand.
    input tensor_buffer tensor_x_input,  // X tensor operand.
    input array4_buffer_t array4_r_input,  // R four-dimensional operand.
    input tensor_buffer tensor_xi_input,  // XI tensor operand.
    input array4_buffer_t array4_rho_input);
    // Local matrix storage for the input operands.
    matrix_buffer matrix_x_int;
    matrix_buffer matrix_xi_int;
    tensor_buffer tensor_r_int;
    tensor_buffer tensor_rho_int;
    tensor_buffer tensor_x_output;

    // X(l;n;d) = W(d;x)·x(l;n;x) + K(i;d;k)·r(l;n;i;k) + D(i;d;p)·rho(l;n;i;p) + V(d;s)·xi(l;n;s)

    for (int l = 0; l < size_l_in; l++) begin
      for (int n = 0; n < size_n_in; n++) begin
        for (int x = 0; x < size_x_in; x++) begin
          matrix_x_int[matrix_index(n, x)] = tensor_x_input[tensor_index(l, n, x)];
        end

        for (int i = 0; i < size_r_in; i++) begin
          for (int k = 0; k < size_w_in; k++) begin
            tensor_r_int[tensor_index(n, i, k)] = array4_r_input[array4_index(l, n, i, k)];
          end

          for (int p = 0; p < size_p_in; p++) begin
            tensor_rho_int[tensor_index(n, i, p)] = array4_rho_input[array4_index(l, n, i, p)];
          end
        end

        for (int s = 0; s < size_s_in; s++) begin
          matrix_xi_int[matrix_index(n, s)] = tensor_xi_input[tensor_index(l, n, s)];
        end

        // W(d;x)·x(l;n;x)

        // K(i;d;k)·r(l;n;i;k)
        for (int d = 0; d < size_d_in; d++) begin
          for (int i = 0; i < size_r_in; i++) begin

          end
        end

        // D(i;d;p)·rho(l;n;i;p)

        // V(d;s)·xi(l;n;s)
      end
    end

    return tensor_x_output;

  endfunction

  // Evaluate the keys vector operation.
  function automatic matrix_buffer function_model_keys_vector(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input matrix_buffer matrix_k_input,  // K matrix operand.
    input matrix_buffer matrix_x_input);
    // Buffer the matrix results.
    matrix_buffer matrix_k_output;

    // K(n;k) = X(n;d)·K(d;k)
    matrix_k_output =
      function_matrix_product(size_n_in, size_d_in, size_d_in, size_k_in, matrix_x_input, matrix_k_input);

    return matrix_k_output;

  endfunction

  // Evaluate the queries vector operation.
  function automatic matrix_buffer function_model_queries_vector(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input matrix_buffer matrix_x_input,  // X matrix operand.
    input matrix_buffer matrix_q_input);
    // Buffer the matrix results.
    matrix_buffer matrix_q_output;

    // Q(n;k) = X(n;d)·Q(d;k)
    matrix_q_output =
      function_matrix_product(size_n_in, size_d_in, size_d_in, size_k_in, matrix_x_input, matrix_q_input);

    return matrix_q_output;

  endfunction

  // Evaluate the values vector operation.
  function automatic matrix_buffer function_model_values_vector(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input matrix_buffer matrix_x_input,  // X matrix operand.
    input matrix_buffer matrix_v_input);
    // Buffer the matrix results.
    matrix_buffer matrix_v_output;

    // V(n;v) = X(n;d)·V(d;v)
    matrix_v_output =
      function_matrix_product(size_n_in, size_d_in, size_d_in, size_v_in, matrix_x_input, matrix_v_input);

    return matrix_v_output;

  endfunction

  // Evaluate the layer norm operation.
  function automatic matrix_buffer function_model_layer_norm(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input matrix_buffer matrix_z_input,  // Z matrix operand.
    input matrix_buffer matrix_gamma_input,  // GAMMA matrix operand.
    input matrix_buffer matrix_beta_input);
    // Buffer the matrix results.
    matrix_buffer matrix_n_output;

    // The VHDL reference leaves this result undefined.

    return matrix_n_output;

  endfunction

  // Evaluate the positional encoding operation.
  function automatic tensor_buffer function_model_positional_encoding(
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input tensor_buffer tensor_x_input,  // X tensor operand.
    input tensor_buffer tensor_pe_input);
    // Intermediate scalar arithmetic result.
    real          scalar_operation_one_int;
    real          scalar_operation_two_int;
    real          scalar_operation_three_int;
    tensor_buffer tensor_y_output;

    scalar_operation_three_int = real'(size_d_in);

    // Data Outputs
    for (int l = 0; l < size_l_in; l++) begin
      for (int n = 0; n < size_n_in; n++) begin
        for (int d = 0; d < size_d_in; d++) begin
          scalar_operation_one_int = float_to_real(tensor_pe_input[tensor_index(l, n, d)]);
          scalar_operation_two_int = float_to_real(tensor_x_input[tensor_index(l, n, d)]);

          if ((tensor_x_input[tensor_index(l, n, d)] & 1) == 0) begin
            tensor_y_output[tensor_index(l, n, d)] =
              $realtobits($sin(scalar_operation_one_int /
                               10000.0 ** (2.0 * scalar_operation_two_int / scalar_operation_three_int)));
          end else begin
            tensor_y_output[tensor_index(l, n, d)] =
              $realtobits($cos(scalar_operation_one_int /
                               10000.0 ** (2.0 * scalar_operation_two_int / scalar_operation_three_int)));
          end
        end
      end
    end

    return tensor_y_output;

  endfunction

  // Evaluate the FNN convolutional controller operation.
  function automatic vector_buffer function_model_fnn_convolutional_controller(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input vector_buffer vector_x_input);
    // Intermediate vector arithmetic result.
    vector_buffer vector_operation_int;
    vector_buffer vector_y_output;

    // y(n;d) = W2(d;m)*(sigmoid(W1(m;d)*x(n;d) + b1(m))) + b2(d)

    // W1(m;d)*x(n;d)
    vector_operation_int =
      function_matrix_vector_convolution(size_m_in, size_d_in, size_d_in, matrix_w1_input, vector_x_input);

    // b1(m)
    vector_operation_int = function_vector_float_adder(1'b0, size_m_in, vector_operation_int, vector_b1_input);

    // sigmoid(.)
    vector_operation_int = function_vector_logistic(size_m_in, vector_operation_int);

    // W2(d;m)*sigmoid(.)
    vector_operation_int =
      function_matrix_vector_convolution(size_d_in, size_m_in, size_m_in, matrix_w2_input, vector_operation_int);

    // b2(d)
    vector_y_output = function_vector_float_adder(1'b0, size_d_in, vector_operation_int, vector_b2_input);

    return vector_y_output;

  endfunction

  // Evaluate the FNN standard controller operation.
  function automatic vector_buffer function_model_fnn_standard_controller(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input vector_buffer vector_x_input);
    // Intermediate vector arithmetic result.
    vector_buffer vector_operation_int;
    vector_buffer vector_y_output;

    // y(n;d) = W2(d;m)·(sigmoid(W1(m;d)·x(n;d) + b1(m))) + b2(d)

    // W1(m;d)·x(n;d)
    vector_operation_int =
      function_matrix_vector_product(size_m_in, size_d_in, size_d_in, matrix_w1_input, vector_x_input);

    // b1(m)
    vector_operation_int = function_vector_float_adder(1'b0, size_m_in, vector_operation_int, vector_b1_input);

    // sigmoid(.)
    vector_operation_int = function_vector_logistic(size_m_in, vector_operation_int);

    // W2(d;m)·sigmoid(.)
    vector_operation_int =
      function_matrix_vector_product(size_d_in, size_m_in, size_m_in, matrix_w2_input, vector_operation_int);

    // b2(d)
    vector_y_output = function_vector_float_adder(1'b0, size_d_in, vector_operation_int, vector_b2_input);

    return vector_y_output;

  endfunction

  // Evaluate the LSTM convolutional controller operation.
  function automatic vector_buffer function_model_lstm_convolutional_controller(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input vector_buffer vector_x_input);
    // Intermediate vector arithmetic result.
    vector_buffer vector_operation_int;
    vector_buffer vector_y_output;

    // y(n;d) = W2(d;m)*(sigmoid(W1(m;d)*x(n;d) + b1(m))) + b2(d)

    // W1(m;d)*x(n;d)
    vector_operation_int =
      function_matrix_vector_convolution(size_m_in, size_d_in, size_d_in, matrix_w1_input, vector_x_input);

    // b1(m)
    vector_operation_int = function_vector_float_adder(1'b0, size_m_in, vector_operation_int, vector_b1_input);

    // sigmoid(.)
    vector_operation_int = function_vector_logistic(size_m_in, vector_operation_int);

    // W2(d;m)*sigmoid(.)
    vector_operation_int =
      function_matrix_vector_convolution(size_d_in, size_m_in, size_m_in, matrix_w2_input, vector_operation_int);

    // b2(d)
    vector_y_output = function_vector_float_adder(1'b0, size_d_in, vector_operation_int, vector_b2_input);

    return vector_y_output;

  endfunction

  // Evaluate the LSTM standard controller operation.
  function automatic vector_buffer function_model_lstm_standard_controller(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input vector_buffer vector_x_input);
    // Intermediate vector arithmetic result.
    vector_buffer vector_operation_int;
    vector_buffer vector_y_output;

    // y(n;d) = W2(d;m)·(sigmoid(W1(m;d)·x(n;d) + b1(m))) + b2(d)

    // W1(m;d)·x(n;d)
    vector_operation_int =
      function_matrix_vector_product(size_m_in, size_d_in, size_d_in, matrix_w1_input, vector_x_input);

    // b1(m)
    vector_operation_int = function_vector_float_adder(1'b0, size_m_in, vector_operation_int, vector_b1_input);

    // sigmoid(.)
    vector_operation_int = function_vector_logistic(size_m_in, vector_operation_int);

    // W2(d;m)·sigmoid(.)
    vector_operation_int =
      function_matrix_vector_product(size_d_in, size_m_in, size_m_in, matrix_w2_input, vector_operation_int);

    // b2(d)
    vector_y_output = function_vector_float_adder(1'b0, size_d_in, vector_operation_int, vector_b2_input);

    return vector_y_output;

  endfunction

  // Evaluate the decoder operation.
  function automatic tensor_buffer function_model_decoder(
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_h_in,  // Extent for H.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input tensor_buffer tensor_q_input,  // Q tensor operand.
    input tensor_buffer tensor_v_input,  // V tensor operand.
    input matrix_buffer matrix_w_oh_input,  // W OH matrix operand.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input tensor_buffer tensor_x_input,  // X tensor operand.
    input tensor_buffer tensor_z_input);
    // Local matrix storage for the input operands.
    matrix_buffer matrix_gamma_input;
    matrix_buffer matrix_beta_input;
    matrix_buffer matrix_m_input;
    vector_buffer vector_x_int;
    vector_buffer vector_y_int;
    matrix_buffer matrix_x_int;
    matrix_buffer matrix_y_int;
    matrix_buffer matrix_z_int;
    tensor_buffer tensor_z_output;

    for (int l = 0; l < size_l_in; l++) begin
      for (int n = 0; n < size_n_in; n++) begin
        for (int d = 0; d < size_d_in; d++) begin
          matrix_x_int[matrix_index(n, d)] = tensor_x_input[tensor_index(l, n, d)];
        end
      end

      matrix_y_int = function_model_masked_multi_head_attention(
        size_n_in,
        size_d_in,
        size_k_in,
        size_v_in,
        size_h_in,
        tensor_k_input,
        tensor_q_input,
        tensor_v_input,
        matrix_m_input,
        matrix_w_oh_input,
        matrix_x_int
      );

      matrix_z_int = function_matrix_float_adder(1'b0, size_n_in, size_d_in, matrix_x_int, matrix_y_int);

      matrix_x_int =
        function_model_layer_norm(size_n_in, size_d_in, matrix_z_int, matrix_gamma_input, matrix_beta_input);

      for (int n = 0; n < size_n_in; n++) begin
        for (int d = 0; d < size_d_in; d++) begin
          matrix_z_int[matrix_index(n, d)] = tensor_z_input[tensor_index(l, n, d)];
        end
      end

      matrix_y_int = function_model_multi_head_attention(
        size_n_in,
        size_d_in,
        size_k_in,
        size_v_in,
        size_h_in,
        tensor_k_input,
        tensor_q_input,
        tensor_v_input,
        matrix_w_oh_input,
        matrix_x_int
      );

      matrix_z_int = function_matrix_float_adder(1'b0, size_n_in, size_d_in, matrix_x_int, matrix_y_int);

      matrix_x_int =
        function_model_layer_norm(size_n_in, size_d_in, matrix_z_int, matrix_gamma_input, matrix_beta_input);

      vector_y_int = function_model_fnn_standard_controller(
        size_n_in,
        size_d_in,
        size_m_in,
        matrix_w1_input,
        vector_b1_input,
        matrix_w2_input,
        vector_b2_input,
        vector_x_int
      );

      matrix_z_int = function_matrix_float_adder(1'b0, size_n_in, size_d_in, matrix_x_int, matrix_y_int);

      matrix_x_int =
        function_model_layer_norm(size_n_in, size_d_in, matrix_z_int, matrix_gamma_input, matrix_beta_input);
    end

    return tensor_z_output;

  endfunction

  // Evaluate the encoder operation.
  function automatic tensor_buffer function_model_encoder(
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_h_in,  // Extent for H.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input tensor_buffer tensor_q_input,  // Q tensor operand.
    input tensor_buffer tensor_v_input,  // V tensor operand.
    input matrix_buffer matrix_w_oh_input,  // W OH matrix operand.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input tensor_buffer tensor_x_input);
    // Local matrix storage for the input operands.
    matrix_buffer matrix_gamma_input;
    matrix_buffer matrix_beta_input;
    vector_buffer vector_x_int;
    vector_buffer vector_y_int;
    matrix_buffer matrix_x_int;
    matrix_buffer matrix_y_int;
    matrix_buffer matrix_z_int;
    tensor_buffer tensor_z_output;

    for (int l = 0; l < size_l_in; l++) begin
      for (int n = 0; n < size_n_in; n++) begin
        for (int d = 0; d < size_d_in; d++) begin
          matrix_z_int[matrix_index(n, d)] = tensor_x_input[tensor_index(l, n, d)];
        end
      end

      matrix_y_int = function_model_multi_head_attention(
        size_n_in,
        size_d_in,
        size_k_in,
        size_v_in,
        size_h_in,
        tensor_k_input,
        tensor_q_input,
        tensor_v_input,
        matrix_w_oh_input,
        matrix_x_int
      );

      matrix_z_int = function_matrix_float_adder(1'b0, size_n_in, size_d_in, matrix_x_int, matrix_y_int);

      matrix_x_int =
        function_model_layer_norm(size_n_in, size_d_in, matrix_z_int, matrix_gamma_input, matrix_beta_input);

      vector_y_int = function_model_fnn_standard_controller(
        size_n_in,
        size_d_in,
        size_m_in,
        matrix_w1_input,
        vector_b1_input,
        matrix_w2_input,
        vector_b2_input,
        vector_x_int
      );

      matrix_z_int = function_matrix_float_adder(1'b0, size_n_in, size_d_in, matrix_x_int, matrix_y_int);

      matrix_x_int =
        function_model_layer_norm(size_n_in, size_d_in, matrix_z_int, matrix_gamma_input, matrix_beta_input);
    end

    return tensor_z_output;

  endfunction

  // Evaluate the controller operation.
  function automatic tensor_buffer function_model_controller(
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_d_in,  // Extent for D.
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [CONTROL_SIZE-1:0] size_v_in,  // Extent for V.
    input logic [CONTROL_SIZE-1:0] size_h_in,  // Extent for H.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_p_in,  // Extent for P.
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input tensor_buffer tensor_q_input,  // Q tensor operand.
    input tensor_buffer tensor_v_input,  // V tensor operand.
    input matrix_buffer matrix_w_oh_input,  // W OH matrix operand.
    input matrix_buffer matrix_w1_input,  // W1 matrix operand.
    input vector_buffer vector_b1_input,  // B1 vector operand.
    input matrix_buffer matrix_w2_input,  // W2 matrix operand.
    input vector_buffer vector_b2_input,  // B2 vector operand.
    input matrix_buffer matrix_w_i_input,  // W I matrix operand.
    input tensor_buffer tensor_k_i_input,  // K I tensor operand.
    input matrix_buffer matrix_v_i_input,  // V I matrix operand.
    input tensor_buffer tensor_d_i_input,  // D I tensor operand.
    input tensor_buffer tensor_x_i_input,  // X I tensor operand.
    input array4_buffer_t array4_r_i_input,  // R I four-dimensional operand.
    input tensor_buffer tensor_xi_i_input,  // XI I tensor operand.
    input array4_buffer_t array4_rho_i_input,  // RHO I four-dimensional operand.
    input matrix_buffer matrix_w_o_input,  // W O matrix operand.
    input tensor_buffer tensor_k_o_input,  // K O tensor operand.
    input matrix_buffer matrix_v_o_input,  // V O matrix operand.
    input tensor_buffer tensor_d_o_input,  // D O tensor operand.
    input tensor_buffer tensor_x_o_input,  // X O tensor operand.
    input array4_buffer_t array4_r_o_input,  // R O four-dimensional operand.
    input tensor_buffer tensor_xi_o_input,  // XI O tensor operand.
    input array4_buffer_t array4_rho_o_input,  // RHO O four-dimensional operand.
    input tensor_buffer tensor_pe_input);
    // Local tensor storage for the input operands.
    tensor_buffer tensor_x_in_int;
    tensor_buffer tensor_x_out_int;
    tensor_buffer tensor_x_int;
    tensor_buffer tensor_y_int;
    tensor_buffer tensor_z_int;
    tensor_buffer tensor_z_output;

    // Input Embedding
    tensor_x_in_int = function_model_inputs_vector(
      size_l_in,
      size_n_in,
      size_d_in,
      size_k_in,
      size_v_in,
      size_x_in,
      size_w_in,
      size_r_in,
      size_p_in,
      size_s_in,
      matrix_w_i_input,
      tensor_k_i_input,
      matrix_v_i_input,
      tensor_d_i_input,
      tensor_x_i_input,
      array4_r_i_input,
      tensor_xi_i_input,
      array4_rho_i_input
    );

    tensor_x_in_int =
      function_model_positional_encoding(size_l_in, size_n_in, size_d_in, tensor_x_in_int, tensor_pe_input);

    tensor_x_in_int = function_tensor_float_adder(1'b0, size_l_in, size_n_in, size_d_in, tensor_x_in_int, tensor_y_int);

    // Output Embedding
    tensor_x_out_int = function_model_inputs_vector(
      size_l_in,
      size_n_in,
      size_d_in,
      size_k_in,
      size_v_in,
      size_x_in,
      size_w_in,
      size_r_in,
      size_p_in,
      size_s_in,
      matrix_w_o_input,
      tensor_k_o_input,
      matrix_v_o_input,
      tensor_d_o_input,
      tensor_x_o_input,
      array4_r_o_input,
      tensor_xi_o_input,
      array4_rho_o_input
    );

    tensor_x_out_int =
      function_model_positional_encoding(size_l_in, size_n_in, size_d_in, tensor_x_out_int, tensor_pe_input);

    tensor_x_out_int =
      function_tensor_float_adder(1'b0, size_l_in, size_n_in, size_d_in, tensor_x_out_int, tensor_y_int);

    // Encoder
    tensor_z_output = function_model_encoder(
      size_l_in,
      size_n_in,
      size_d_in,
      size_m_in,
      size_k_in,
      size_v_in,
      size_h_in,
      tensor_k_input,
      tensor_q_input,
      tensor_v_input,
      matrix_w_oh_input,
      matrix_w1_input,
      vector_b1_input,
      matrix_w2_input,
      vector_b2_input,
      tensor_x_int
    );

    // Decoder
    tensor_z_output = function_model_decoder(
      size_l_in,
      size_n_in,
      size_d_in,
      size_m_in,
      size_k_in,
      size_v_in,
      size_h_in,
      tensor_k_input,
      tensor_q_input,
      tensor_v_input,
      matrix_w_oh_input,
      matrix_w1_input,
      vector_b1_input,
      matrix_w2_input,
      vector_b2_input,
      tensor_x_out_int,
      tensor_z_int
    );

    return tensor_z_output;

  endfunction

endpackage : model_ann_controller_verilog_pkg
