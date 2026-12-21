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

package model_fnn_controller_verilog_pkg;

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

  function automatic vector_buffer function_model_fnn_convolutional_controller(
    input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
    input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input, input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
    input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer matrix_operation_int;
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    // K(i;l;k)*r(t;i;k)
    matrix_operation_int     = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_one_operation_int = function_vector_summation(SIZE_L_IN, SIZE_R_IN, matrix_operation_int);

    // W(l;x)*x(t;x)
    vector_two_operation_int = function_matrix_vector_convolution(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_two_operation_int);

    // V(l;s)*xi(t;s)
    vector_two_operation_int = function_matrix_vector_convolution(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_two_operation_int);

    // D(i;l;m)*rho(t;i;m)
    matrix_operation_int     = function_tensor_matrix_convolution(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_two_operation_int = function_vector_summation(SIZE_L_IN, SIZE_R_IN, matrix_operation_int);

    // b(l)
    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_b_input, vector_two_operation_int);

    // U(l;l)*h(t-1;l)
    vector_two_operation_int = function_matrix_vector_convolution(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_two_operation_int);

    // logistic(h(t;l))
    vector_h_output          = function_vector_logistic(SIZE_L_IN, vector_one_operation_int);

    return vector_h_output;

  endfunction

  function automatic vector_buffer function_model_fnn_standard_controller(input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                          input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer matrix_w_input, input tensor_buffer tensor_k_input,
                                                                          input matrix_buffer matrix_u_input, input matrix_buffer matrix_v_input, input tensor_buffer tensor_d_input, input vector_buffer vector_b_input, input vector_buffer vector_x_input,
                                                                          input matrix_buffer matrix_r_input, input vector_buffer vector_xi_input, input matrix_buffer matrix_rho_input, input vector_buffer vector_h_input);
    matrix_buffer matrix_operation_int;
    vector_buffer vector_one_operation_int;
    vector_buffer vector_two_operation_int;
    vector_buffer vector_h_output;

    // h(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    // K(i;l;k)·r(t;i;k)
    matrix_operation_int     = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, SIZE_W_IN, tensor_k_input, matrix_r_input);

    vector_one_operation_int = function_vector_summation(SIZE_L_IN, SIZE_R_IN, matrix_operation_int);

    // W(l;x)·x(t;x)
    vector_two_operation_int = function_matrix_vector_product(SIZE_L_IN, SIZE_X_IN, SIZE_X_IN, matrix_w_input, vector_x_input);

    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_two_operation_int);

    // V(l;s)·xi(t;s)
    vector_two_operation_int = function_matrix_vector_product(SIZE_L_IN, SIZE_S_IN, SIZE_S_IN, matrix_v_input, vector_xi_input);

    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_two_operation_int);

    // D(i;l;m)·rho(t;i;m)
    matrix_operation_int     = function_tensor_matrix_product(SIZE_R_IN, SIZE_L_IN, SIZE_M_IN, SIZE_R_IN, SIZE_M_IN, tensor_d_input, matrix_rho_input);

    vector_two_operation_int = function_vector_summation(SIZE_L_IN, SIZE_R_IN, matrix_operation_int);

    // b(l)
    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_b_input, vector_two_operation_int);

    // U(l;l)·h(t-1;l)
    vector_two_operation_int = function_matrix_vector_product(SIZE_L_IN, SIZE_L_IN, SIZE_L_IN, matrix_u_input, vector_h_input);

    vector_one_operation_int = function_vector_float_adder(1'b0, SIZE_L_IN, vector_one_operation_int, vector_two_operation_int);

    // logistic(h(t;l))
    vector_h_output          = function_vector_logistic(SIZE_L_IN, vector_one_operation_int);

    return vector_h_output;

  endfunction

  function automatic matrix_buffer function_model_fnn_w_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_x_input,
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

  function automatic tensor_buffer function_model_fnn_k_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN,
                                                                input tensor_buffer matrix_r_input, input matrix_buffer vector_h_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_W_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int k = 0; k < int'(SIZE_W_IN); k++) begin
            result[tensor_index(l, i, k)] = fp_add(result[tensor_index(l, i, k)], fp_mul(delta_t, matrix_r_input[tensor_index(t, i, k)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_fnn_u_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int p = 0; p < int'(SIZE_L_IN); p++) begin
          result[matrix_index(l, p)] = fp_add(result[matrix_index(l, p)], fp_mul(delta_t, vector_h_input[matrix_index(t-1, p)]));
        end
      end
    end
    return result;
  endfunction

  function automatic matrix_buffer function_model_fnn_v_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input matrix_buffer vector_xi_input,
                                                                input matrix_buffer vector_h_input);
    matrix_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_S_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int s = 0; s < int'(SIZE_S_IN); s++) begin
          result[matrix_index(l, s)] = fp_add(result[matrix_index(l, s)], fp_mul(delta_t, vector_xi_input[matrix_index(t, s)]));
        end
      end
    end
    return result;
  endfunction

  function automatic tensor_buffer function_model_fnn_d_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN,
                                                                input tensor_buffer matrix_rho_input, input matrix_buffer vector_h_input);
    tensor_buffer result;
    dnc_word delta_t;
    result = '0;
    if (SIZE_T_IN > CONTROL_SIZE || SIZE_L_IN > CONTROL_SIZE || SIZE_R_IN > CONTROL_SIZE || SIZE_M_IN > CONTROL_SIZE) $fatal(1, "Trainer buffer dimension exceeded");
    for (int t = 1; t < int'(SIZE_T_IN); t++) begin
      for (int l = 0; l < int'(SIZE_L_IN); l++) begin
        delta_t = fp_sub(vector_h_input[matrix_index(t, l)], vector_h_input[matrix_index(t-1, l)]);
        for (int i = 0; i < int'(SIZE_R_IN); i++) begin
          for (int m = 0; m < int'(SIZE_M_IN); m++) begin
            result[tensor_index(l, i, m)] = fp_add(result[tensor_index(l, i, m)], fp_mul(delta_t, matrix_rho_input[tensor_index(t, i, m)]));
          end
        end
      end
    end
    return result;
  endfunction

  function automatic vector_buffer function_model_fnn_b_trainer(input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN, input matrix_buffer vector_h_input);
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

  function automatic trainer_output function_model_fnn_trainer(
    input logic [CONTROL_SIZE-1:0] SIZE_T_IN, input logic [CONTROL_SIZE-1:0] SIZE_X_IN, input logic [CONTROL_SIZE-1:0] SIZE_Y_IN, input logic [CONTROL_SIZE-1:0] SIZE_N_IN, input logic [CONTROL_SIZE-1:0] SIZE_W_IN, input logic [CONTROL_SIZE-1:0] SIZE_L_IN,
    input logic [CONTROL_SIZE-1:0] SIZE_R_IN, input logic [CONTROL_SIZE-1:0] SIZE_S_IN, input logic [CONTROL_SIZE-1:0] SIZE_M_IN, input matrix_buffer vector_w_x_input, input tensor_buffer matrix_w_r_input, input matrix_buffer vector_w_xi_input,
    input tensor_buffer matrix_w_rho_input, input matrix_buffer vector_w_h_input, input matrix_buffer vector_k_x_input, input tensor_buffer matrix_k_r_input, input matrix_buffer vector_k_xi_input, input tensor_buffer matrix_k_rho_input,
    input matrix_buffer vector_k_h_input, input matrix_buffer vector_v_x_input, input tensor_buffer matrix_v_r_input, input matrix_buffer vector_v_xi_input, input tensor_buffer matrix_v_rho_input, input matrix_buffer vector_v_h_input,
    input matrix_buffer vector_d_x_input, input tensor_buffer matrix_d_r_input, input matrix_buffer vector_d_xi_input, input tensor_buffer matrix_d_rho_input, input matrix_buffer vector_d_h_input, input matrix_buffer vector_u_x_input,
    input tensor_buffer matrix_u_r_input, input matrix_buffer vector_u_xi_input, input tensor_buffer matrix_u_rho_input, input matrix_buffer vector_u_h_input, input matrix_buffer vector_b_x_input, input tensor_buffer matrix_b_r_input,
    input matrix_buffer vector_b_xi_input, input tensor_buffer matrix_b_rho_input, input matrix_buffer vector_b_h_input);
    matrix_buffer  matrix_w_output;
    tensor_buffer  tensor_k_output;
    matrix_buffer  matrix_v_output;
    tensor_buffer  tensor_d_output;
    matrix_buffer  matrix_u_output;
    vector_buffer  vector_b_output;
    trainer_output trainer_fnn_output;

    // TRAINER_STATE

    matrix_w_output                    = function_model_fnn_w_trainer(SIZE_T_IN, SIZE_X_IN, SIZE_L_IN, vector_w_x_input, vector_w_h_input);

    tensor_k_output                    = function_model_fnn_k_trainer(SIZE_T_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN, matrix_k_r_input, vector_k_h_input);

    matrix_u_output                    = function_model_fnn_u_trainer(SIZE_T_IN, SIZE_L_IN, vector_u_h_input);

    tensor_d_output                    = function_model_fnn_d_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_R_IN, SIZE_M_IN, matrix_d_rho_input, vector_d_h_input);

    matrix_v_output                    = function_model_fnn_v_trainer(SIZE_T_IN, SIZE_L_IN, SIZE_S_IN, vector_v_xi_input, vector_v_h_input);

    vector_b_output                    = function_model_fnn_b_trainer(SIZE_T_IN, SIZE_L_IN, vector_b_h_input);

    trainer_fnn_output.matrix_w_output = matrix_w_output;
    trainer_fnn_output.tensor_k_output = tensor_k_output;
    trainer_fnn_output.matrix_v_output = matrix_v_output;
    trainer_fnn_output.tensor_d_output = tensor_d_output;
    trainer_fnn_output.matrix_u_output = matrix_u_output;
    trainer_fnn_output.vector_b_output = vector_b_output;

    return trainer_fnn_output;

  endfunction

endpackage
