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

package model_lstm_controller_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  //////////////////////////////////////////////////////////////////////////////
  // Types
  //////////////////////////////////////////////////////////////////////////////

  typedef struct packed {
    matrix_buffer matrix_w_output;
    tensor_buffer tensor_k_output;
    matrix_buffer matrix_v_output;
    tensor_buffer tensor_d_output;
    matrix_buffer matrix_u_output;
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

  function automatic vector_buffer function_model_activation_convolutional_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_a_output;

    // a(t;l) = tanh(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // tanh(i(t;l))
    vector_a_output    = function_vector_tanh(SIZE_L_IN, vector_adder);

    return vector_a_output;

  endfunction

  function automatic vector_buffer function_model_input_convolutional_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_i_output;

    // i(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // logistic(i(t;l))
    vector_i_output    = function_vector_logistic(SIZE_L_IN, vector_adder);

    return vector_i_output;

  endfunction

  function automatic vector_buffer function_model_output_convolutional_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_o_output;

    // o(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // logistic(o(t;l))
    vector_o_output    = function_vector_logistic(SIZE_L_IN, vector_adder);

    return vector_o_output;

  endfunction

  function automatic vector_buffer function_model_forget_convolutional_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_convolution;
    vector_buffer matrix_convolution;
    vector_buffer vector_adder;
    vector_buffer vector_f_output;

    // f(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // W(l;x)*x(t;x)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // V(l;s)*xi(t;s)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // D(i;l;m)*rho(t;i;m)
    tensor_convolution = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder       = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_convolution);

    // U(l;l)*h(t-1;l)
    matrix_convolution = function_matrix_vector_convolution(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder       = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_convolution);

    // logistic(f(t;l))
    vector_f_output    = function_vector_logistic(SIZE_L_IN, vector_adder);

    return vector_f_output;

  endfunction

  function automatic vector_buffer function_model_state_convolutional_gate_vector(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                                  input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input vector_buffer vector_s_input, input vector_buffer vector_i_input,
                                                                                  input vector_buffer vector_f_input, input vector_buffer vector_a_input);
    logic         [DATA_SIZE-1:0] scalar_first_operation_int;
    logic         [DATA_SIZE-1:0] scalar_second_operation_int;
    vector_buffer                 vector_s_output;

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)

    // s(t=0;l) = 0

    for (int l = 0; l < SIZE_L_IN; l++) begin
      scalar_first_operation_int  = function_scalar_float_multiplier(vector_f_input[l], vector_s_input[l]);

      scalar_second_operation_int = function_scalar_float_multiplier(vector_i_input[l], vector_a_input[l]);

      vector_s_output[l]          = function_scalar_float_adder(1'b1, scalar_first_operation_int, scalar_second_operation_int);
    end

    return vector_s_output;

  endfunction

  function automatic vector_buffer function_model_hidden_convolutional_gate_vector(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                                   input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input vector_buffer vector_s_input, input vector_buffer vector_o_input);
    vector_buffer vector_h_output;

    // h(t;l) = o(t;l) o tanh(s(t;l))

    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_vector_tanh(SIZE_L_IN, vector_s_input);

    vector_h_output = function_vector_float_multiplier(SIZE_L_IN, vector_o_input, vector_h_output);

    return vector_h_output;

  endfunction

  function automatic vector_buffer function_model_lstm_convolutional_controller(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    vector_buffer vector_a_int;
    vector_buffer vector_f_int;
    vector_buffer vector_i_int;
    vector_buffer vector_o_int;
    vector_buffer vector_s_in_int;
    vector_buffer vector_s_out_int;
    vector_buffer vector_h_output;

    // VECTOR_ACTIVATION_STATE

    // a(t;l) = tanh(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_a_int = function_model_activation_convolutional_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input,
                                                                       matrix_r_input, vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_FORGET_STATE

    // f(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_f_int = function_model_forget_convolutional_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input,
                                                                   matrix_r_input, vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_INPUT_STATE

    // i(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_i_int = function_model_input_convolutional_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input,
                                                                  matrix_r_input, vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_STATE_STATE

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)
    // s(t=0;l) = 0
    vector_s_out_int = function_model_state_convolutional_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, vector_s_in_int, vector_i_int, vector_f_int, vector_a_int);

    // VECTOR_OUTPUT_GATE

    // o(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_o_int = function_model_output_convolutional_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input,
                                                                   matrix_r_input, vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_HIDDEN_GATE

    // h(t;l) = o(t;l) o tanh(s(t;l))
    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_model_hidden_convolutional_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, vector_s_out_int, vector_o_int);

    return vector_h_output;

  endfunction

  function automatic vector_buffer function_model_activation_standard_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_a_output;

    // a(t;l) = tanh(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // tanh(i(t;l))
    vector_a_output = function_vector_tanh(SIZE_L_IN, vector_adder);

    return vector_a_output;

  endfunction

  function automatic vector_buffer function_model_input_standard_gate_vector(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                             input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input,
                                                                             input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
                                                                             input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_i_output;

    // i(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // logistic(i(t;l))
    vector_i_output = function_vector_logistic(SIZE_L_IN, vector_adder);

    return vector_i_output;

  endfunction

  function automatic vector_buffer function_model_output_standard_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_o_output;

    // o(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // logistic(o(t;l))
    vector_o_output = function_vector_logistic(SIZE_L_IN, vector_adder);

    return vector_o_output;

  endfunction

  function automatic vector_buffer function_model_forget_standard_gate_vector(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer tensor_product;
    vector_buffer matrix_product;
    vector_buffer vector_adder;
    vector_buffer vector_f_output;

    // f(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // W(l;x)·x(t;x)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // V(l;s)·xi(t;s)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // D(i;l;m)·rho(t;i;m)
    tensor_product  = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_adder    = function_vector_summation(SIZE_L_IN, SIZE_R_IN, tensor_product);

    // U(l;l)·h(t-1;l)
    matrix_product  = function_matrix_vector_product(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_adder    = function_vector_float_adder(1'b0, SIZE_L_IN, vector_adder, matrix_product);

    // logistic(f(t;l))
    vector_f_output = function_vector_logistic(SIZE_L_IN, vector_adder);

    return vector_f_output;

  endfunction

  function automatic vector_buffer function_model_state_standard_gate_vector(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                             input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input vector_buffer vector_s_input, input vector_buffer vector_i_input,
                                                                             input vector_buffer vector_f_input, input vector_buffer vector_a_input);
    logic         [DATA_SIZE-1:0] scalar_first_operation_int;
    logic         [DATA_SIZE-1:0] scalar_second_operation_int;
    vector_buffer                 vector_s_output;

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)

    // s(t=0;l) = 0

    for (int l = 0; l < SIZE_L_IN; l++) begin
      scalar_first_operation_int  = function_scalar_float_multiplier(vector_f_input[l], vector_s_input[l]);

      scalar_second_operation_int = function_scalar_float_multiplier(vector_i_input[l], vector_a_input[l]);

      vector_s_output[l]          = function_scalar_float_adder(1'b1, scalar_first_operation_int, scalar_second_operation_int);
    end

    return vector_s_output;

  endfunction

  function automatic vector_buffer function_model_hidden_standard_gate_vector(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                              input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input vector_buffer vector_s_input, input vector_buffer vector_o_input);
    vector_buffer vector_h_output;

    // h(t;l) = o(t;l) o tanh(s(t;l))

    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_vector_tanh(SIZE_L_IN, vector_s_input);

    vector_h_output = function_vector_float_multiplier(SIZE_L_IN, vector_o_input, vector_h_output);

    return vector_h_output;

  endfunction

  function automatic vector_buffer function_model_lstm_standard_controller(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                           input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input,
                                                                           input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
                                                                           input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    vector_buffer vector_a_int;
    vector_buffer vector_f_int;
    vector_buffer vector_i_int;
    vector_buffer vector_o_int;
    vector_buffer vector_s_in_int;
    vector_buffer vector_s_out_int;
    vector_buffer vector_h_output;

    // VECTOR_ACTIVATION_STATE

    // a(t;l) = tanh(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_a_int = function_model_activation_standard_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input,
                                                                  matrix_r_input, vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_FORGET_STATE

    // f(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_f_int = function_model_forget_standard_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input, matrix_r_input,
                                                              vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_INPUT_STATE

    // i(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_i_int = function_model_input_standard_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input, matrix_r_input,
                                                             vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_STATE_STATE

    // s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)
    // s(t=0;l) = 0
    vector_s_out_int = function_model_state_standard_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, vector_s_in_int, vector_i_int, vector_f_int, vector_a_int);

    // VECTOR_OUTPUT_GATE

    // o(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_o_int = function_model_output_standard_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, matrix_w_input, tensor_k_input, matrix_u_input, matrix_v_input, tensor_d_input, vector_b_input, vector_x_input, matrix_r_input,
                                                              vector_xi_input, matrix_rho_input, vector_h_input);

    // VECTOR_HIDDEN_GATE

    // h(t;l) = o(t;l) o tanh(s(t;l))
    // h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output = function_model_hidden_standard_gate_vector(SIZE_X_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, SIZE_S_IN, SIZE_M_IN, vector_s_out_int, vector_o_int);

    return vector_h_output;

  endfunction

  function automatic matrix_buffer function_model_lstm_activation_w_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_x_input,
                                                                            input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_X_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(delta_t, vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)])));
        for (int x = 0; x < int'(SIZE_X_IN); x++) begin
          result[matrix_index(l, x)] = fp_add(result[matrix_index(l, x)], fp_mul(delta_t, vector_x_input[matrix_index(t, x)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_activation_k_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                            input tensor_buffer matrix_r_input, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_W_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(delta_t, vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)])));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int k = 0; k < int'(SIZE_W_IN); k++) begin
            result[tensor_index(l, i, k)] = fp_add(result[tensor_index(l, i, k)], fp_mul(delta_t, matrix_r_input[tensor_index(t, i, k)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_activation_u_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input,
                                                                            input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(delta_t, vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)])));
        for (int p = 0; p < int'(SIZE_L_IN); p++) begin
          result[matrix_index(l, p)] = fp_add(result[matrix_index(l, p)], fp_mul(delta_t, vector_h_input[matrix_index(t-1, p)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_activation_d_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
                                                                            input tensor_buffer matrix_rho_input, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_M_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(delta_t, vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)])));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int m = 0; m < int'(SIZE_M_IN); m++) begin
            result[tensor_index(l, i, m)] = fp_add(result[tensor_index(l, i, m)], fp_mul(delta_t, matrix_rho_input[tensor_index(t, i, m)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_activation_v_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input matrix_buffer vector_xi_input,
                                                                            input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_S_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(delta_t, vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)])));
        for (int s = 0; s < int'(SIZE_S_IN); s++) begin
          result[matrix_index(l, s)] = fp_add(result[matrix_index(l, s)], fp_mul(delta_t, vector_xi_input[matrix_index(t, s)]));
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_lstm_activation_b_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input,
                                                                            input matrix_buffer vector_s_input);
    vector_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(delta_t, vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, fp_mul(vector_a_input[matrix_index(t, l)], vector_a_input[matrix_index(t, l)])));
        result[l] = fp_add(result[l], delta_t);
      end
    end
    return result;
  endfunction

  function automatic trainer_output function_model_lstm_activation_trainer(
    input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_Y_IN, input logic [CONTROL_SIZE-1:0] SIZE_N_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN,
    input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer vector_x_input, input tensor_buffer matrix_r_input, input matrix_buffer vector_xi_input,
    input tensor_buffer matrix_rho_input, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer  matrix_w_output;
    tensor_buffer  tensor_k_output;
    matrix_buffer  matrix_u_output;
    matrix_buffer  matrix_v_output;
    tensor_buffer  tensor_d_output;
    vector_buffer  vector_b_output;
    trainer_output trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output                     = function_model_lstm_activation_w_trainer(SIZE_T_IN, SIZE_X_IN, SIZE_L_IN, vector_x_input, vector_a_input, vector_i_input, vector_s_input);

    tensor_k_output                     = function_model_lstm_activation_k_trainer(SIZE_T_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, matrix_r_input, vector_a_input, vector_i_input, vector_s_input);

    tensor_d_output                     = function_model_lstm_activation_d_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_R_IN, SIZE_M_IN, matrix_rho_input, vector_a_input, vector_i_input, vector_s_input);

    matrix_v_output                     = function_model_lstm_activation_v_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_S_IN, vector_xi_input, vector_a_input, vector_i_input, vector_s_input);

    matrix_u_output                     = function_model_lstm_activation_u_trainer(SIZE_T_IN, SIZE_L_IN, vector_h_input, vector_a_input, vector_i_input, vector_s_input);

    vector_b_output                     = function_model_lstm_activation_b_trainer(SIZE_T_IN, SIZE_L_IN, vector_a_input, vector_i_input, vector_s_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

  function automatic matrix_buffer function_model_lstm_forget_w_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_x_input,
                                                                        input matrix_buffer vector_f_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_X_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_f_input[matrix_index(t, l)]));
        for (int x = 0; x < int'(SIZE_X_IN); x++) begin
          result[matrix_index(l, x)] = fp_add(result[matrix_index(l, x)], fp_mul(delta_t, vector_x_input[matrix_index(t, x)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_forget_k_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                        input tensor_buffer matrix_r_input, input matrix_buffer vector_f_input, input matrix_buffer vector_s_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_W_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_f_input[matrix_index(t, l)]));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int k = 0; k < int'(SIZE_W_IN); k++) begin
            result[tensor_index(l, i, k)] = fp_add(result[tensor_index(l, i, k)], fp_mul(delta_t, matrix_r_input[tensor_index(t, i, k)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_forget_u_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input, input matrix_buffer vector_f_input,
                                                                        input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_f_input[matrix_index(t, l)]));
        for (int p = 0; p < int'(SIZE_L_IN); p++) begin
          result[matrix_index(l, p)] = fp_add(result[matrix_index(l, p)], fp_mul(delta_t, vector_h_input[matrix_index(t-1, p)]));
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_forget_v_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input matrix_buffer vector_xi_input,
                                                                        input matrix_buffer vector_f_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_S_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_f_input[matrix_index(t, l)]));
        for (int s = 0; s < int'(SIZE_S_IN); s++) begin
          result[matrix_index(l, s)] = fp_add(result[matrix_index(l, s)], fp_mul(delta_t, vector_xi_input[matrix_index(t, s)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_forget_d_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
                                                                        input tensor_buffer matrix_rho_input, input matrix_buffer vector_f_input, input matrix_buffer vector_s_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_M_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_f_input[matrix_index(t, l)]));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int m = 0; m < int'(SIZE_M_IN); m++) begin
            result[tensor_index(l, i, m)] = fp_add(result[tensor_index(l, i, m)], fp_mul(delta_t, matrix_rho_input[tensor_index(t, i, m)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_lstm_forget_b_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_f_input, input matrix_buffer vector_s_input);
    vector_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_s_input[matrix_index(t-1, l)]), vector_f_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_f_input[matrix_index(t, l)]));
        result[l] = fp_add(result[l], delta_t);
      end
    end
    return result;
  endfunction

  function automatic trainer_output function_model_lstm_forget_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_Y_IN, input logic [CONTROL_SIZE-1:0] SIZE_N_IN,
                                                                       input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN,
                                                                       input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer vector_x_input, input tensor_buffer matrix_r_input, input matrix_buffer vector_xi_input,
                                                                       input tensor_buffer matrix_rho_input, input matrix_buffer vector_h_input, input matrix_buffer vector_f_input, input matrix_buffer vector_s_input);
    matrix_buffer  matrix_w_output;
    tensor_buffer  tensor_k_output;
    matrix_buffer  matrix_u_output;
    matrix_buffer  matrix_v_output;
    tensor_buffer  tensor_d_output;
    vector_buffer  vector_b_output;
    trainer_output trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output                     = function_model_lstm_forget_w_trainer(SIZE_T_IN, SIZE_X_IN, SIZE_L_IN, vector_x_input, vector_f_input, vector_s_input);

    tensor_k_output                     = function_model_lstm_forget_k_trainer(SIZE_T_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, matrix_r_input, vector_f_input, vector_s_input);

    tensor_d_output                     = function_model_lstm_forget_d_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_R_IN, SIZE_M_IN, matrix_rho_input, vector_f_input, vector_s_input);

    matrix_v_output                     = function_model_lstm_forget_v_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_S_IN, vector_xi_input, vector_f_input, vector_s_input);

    matrix_u_output                     = function_model_lstm_forget_u_trainer(SIZE_T_IN, SIZE_L_IN, vector_h_input, vector_f_input, vector_s_input);

    vector_b_output                     = function_model_lstm_forget_b_trainer(SIZE_T_IN, SIZE_L_IN, vector_f_input, vector_s_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

  function automatic matrix_buffer function_model_lstm_input_w_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_x_input,
                                                                       input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_X_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_i_input[matrix_index(t, l)]));
        for (int x = 0; x < int'(SIZE_X_IN); x++) begin
          result[matrix_index(l, x)] = fp_add(result[matrix_index(l, x)], fp_mul(delta_t, vector_x_input[matrix_index(t, x)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_input_k_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                       input tensor_buffer matrix_r_input, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_W_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_i_input[matrix_index(t, l)]));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int k = 0; k < int'(SIZE_W_IN); k++) begin
            result[tensor_index(l, i, k)] = fp_add(result[tensor_index(l, i, k)], fp_mul(delta_t, matrix_r_input[tensor_index(t, i, k)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_input_u_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input,
                                                                       input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_i_input[matrix_index(t, l)]));
        for (int p = 0; p < int'(SIZE_L_IN); p++) begin
          result[matrix_index(l, p)] = fp_add(result[matrix_index(l, p)], fp_mul(delta_t, vector_h_input[matrix_index(t-1, p)]));
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_input_v_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input matrix_buffer vector_xi_input,
                                                                       input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_S_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_i_input[matrix_index(t, l)]));
        for (int s = 0; s < int'(SIZE_S_IN); s++) begin
          result[matrix_index(l, s)] = fp_add(result[matrix_index(l, s)], fp_mul(delta_t, vector_xi_input[matrix_index(t, s)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_input_d_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
                                                                       input tensor_buffer matrix_rho_input, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_M_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_i_input[matrix_index(t, l)]));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int m = 0; m < int'(SIZE_M_IN); m++) begin
            result[tensor_index(l, i, m)] = fp_add(result[tensor_index(l, i, m)], fp_mul(delta_t, matrix_rho_input[tensor_index(t, i, m)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_lstm_input_b_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input,
                                                                       input matrix_buffer vector_s_input);
    vector_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_s_input[matrix_index(t, l)], vector_s_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, vector_a_input[matrix_index(t, l)]), vector_i_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_i_input[matrix_index(t, l)]));
        result[l] = fp_add(result[l], delta_t);
      end
    end
    return result;
  endfunction

  function automatic trainer_output function_model_lstm_input_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_Y_IN, input logic [CONTROL_SIZE-1:0] SIZE_N_IN,
                                                                      input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN,
                                                                      input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer vector_x_input, input tensor_buffer matrix_r_input, input matrix_buffer vector_xi_input,
                                                                      input tensor_buffer matrix_rho_input, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input, input matrix_buffer vector_i_input, input matrix_buffer vector_s_input);
    matrix_buffer  matrix_w_output;
    tensor_buffer  tensor_k_output;
    matrix_buffer  matrix_u_output;
    matrix_buffer  matrix_v_output;
    tensor_buffer  tensor_d_output;
    vector_buffer  vector_b_output;
    trainer_output trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output                     = function_model_lstm_input_w_trainer(SIZE_T_IN, SIZE_X_IN, SIZE_L_IN, vector_x_input, vector_a_input, vector_i_input, vector_s_input);

    tensor_k_output                     = function_model_lstm_input_k_trainer(SIZE_T_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, matrix_r_input, vector_a_input, vector_i_input, vector_s_input);

    tensor_d_output                     = function_model_lstm_input_d_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_R_IN, SIZE_M_IN, matrix_rho_input, vector_a_input, vector_i_input, vector_s_input);

    matrix_v_output                     = function_model_lstm_input_v_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_S_IN, vector_xi_input, vector_a_input, vector_i_input, vector_s_input);

    matrix_u_output                     = function_model_lstm_input_u_trainer(SIZE_T_IN, SIZE_L_IN, vector_h_input, vector_a_input, vector_i_input, vector_s_input);

    vector_b_output                     = function_model_lstm_input_b_trainer(SIZE_T_IN, SIZE_L_IN, vector_a_input, vector_i_input, vector_s_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

  function automatic matrix_buffer function_model_lstm_output_w_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_x_input,
                                                                        input matrix_buffer vector_h_input, input matrix_buffer vector_a_input, input matrix_buffer vector_o_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_X_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_o_input[matrix_index(t, l)]));
        for (int x = 0; x < int'(SIZE_X_IN); x++) begin
          result[matrix_index(l, x)] = fp_add(result[matrix_index(l, x)], fp_mul(delta_t, vector_x_input[matrix_index(t, x)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_output_k_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                        input tensor_buffer matrix_r_input, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input, input matrix_buffer vector_o_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_W_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_o_input[matrix_index(t, l)]));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int k = 0; k < int'(SIZE_W_IN); k++) begin
            result[tensor_index(l, i, k)] = fp_add(result[tensor_index(l, i, k)], fp_mul(delta_t, matrix_r_input[tensor_index(t, i, k)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_output_u_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input,
                                                                        input matrix_buffer vector_o_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_o_input[matrix_index(t, l)]));
        for (int p = 0; p < int'(SIZE_L_IN); p++) begin
          result[matrix_index(l, p)] = fp_add(result[matrix_index(l, p)], fp_mul(delta_t, vector_h_input[matrix_index(t-1, p)]));
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_lstm_output_v_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input matrix_buffer vector_xi_input,
                                                                        input matrix_buffer vector_h_input, input matrix_buffer vector_a_input, input matrix_buffer vector_o_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_S_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_o_input[matrix_index(t, l)]));
        for (int s = 0; s < int'(SIZE_S_IN); s++) begin
          result[matrix_index(l, s)] = fp_add(result[matrix_index(l, s)], fp_mul(delta_t, vector_xi_input[matrix_index(t, s)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_lstm_output_d_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
                                                                        input tensor_buffer matrix_rho_input, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input, input matrix_buffer vector_o_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_M_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_o_input[matrix_index(t, l)]));
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int m = 0; m < int'(SIZE_M_IN); m++) begin
            result[tensor_index(l, i, m)] = fp_add(result[tensor_index(l, i, m)], fp_mul(delta_t, matrix_rho_input[tensor_index(t, i, m)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_lstm_output_b_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input,
                                                                        input matrix_buffer vector_o_input);
    vector_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        delta_t = fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input[matrix_index(t, l)])), vector_o_input[matrix_index(t, l)]), fp_sub(ONE_DATA, vector_o_input[matrix_index(t, l)]));
        result[l] = fp_add(result[l], delta_t);
      end
    end
    return result;
  endfunction

  function automatic trainer_output function_model_lstm_output_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN,
                                                                       input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer vector_x_input,
                                                                       input tensor_buffer matrix_r_input, input matrix_buffer vector_xi_input, input tensor_buffer matrix_rho_input, input matrix_buffer vector_h_input, input matrix_buffer vector_a_input,
                                                                       input matrix_buffer vector_o_input);
    matrix_buffer  matrix_w_output;
    tensor_buffer  tensor_k_output;
    matrix_buffer  matrix_u_output;
    matrix_buffer  matrix_v_output;
    tensor_buffer  tensor_d_output;
    vector_buffer  vector_b_output;
    trainer_output trainer_lstm_output;

    // TRAINER_STATE

    matrix_w_output                     = function_model_lstm_output_w_trainer(SIZE_T_IN, SIZE_X_IN, SIZE_L_IN, vector_x_input, vector_h_input, vector_a_input, vector_o_input);

    tensor_k_output                     = function_model_lstm_output_k_trainer(SIZE_T_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, matrix_r_input, vector_h_input, vector_a_input, vector_o_input);

    tensor_d_output                     = function_model_lstm_output_d_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_R_IN, SIZE_M_IN, matrix_rho_input, vector_h_input, vector_a_input, vector_o_input);

    matrix_v_output                     = function_model_lstm_output_v_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_S_IN, vector_xi_input, vector_h_input, vector_a_input, vector_o_input);

    matrix_u_output                     = function_model_lstm_output_u_trainer(SIZE_T_IN, SIZE_L_IN, vector_h_input, vector_a_input, vector_o_input);

    vector_b_output                     = function_model_lstm_output_b_trainer(SIZE_T_IN, SIZE_L_IN, vector_h_input, vector_a_input, vector_o_input);

    trainer_lstm_output.matrix_w_output = matrix_w_output;
    trainer_lstm_output.tensor_k_output = tensor_k_output;
    trainer_lstm_output.matrix_v_output = matrix_v_output;
    trainer_lstm_output.tensor_d_output = tensor_d_output;
    trainer_lstm_output.matrix_u_output = matrix_u_output;
    trainer_lstm_output.vector_b_output = vector_b_output;

    return trainer_lstm_output;

  endfunction

endpackage
