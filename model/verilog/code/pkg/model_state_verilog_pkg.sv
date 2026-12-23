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

// Define shared state declarations for the behavioral model.
package model_state_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;

  // Constants

  // Initial iteration value.
  localparam logic [CONTROL_SIZE*DATA_SIZE-1:0] INITIAL_X = '0;

  // Functions

  // Evaluate the matrix identity operation.
  function automatic matrix_buffer function_matrix_identity(
  // Active bounds for the operand loops.
                                                            input logic [CONTROL_SIZE-1:0] size_in);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    for (int i = 0; i < size_in; i++) begin
      for (int j = 0; j < size_in; j++) begin
        if (i == j) begin
          matrix_output[matrix_index(i, j)] = ONE_DATA;  // Use multiplicative identity.
        end else begin
          matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.
        end
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the state matrix state operation.
  function automatic matrix_buffer function_state_matrix_state(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_c_i_in,  // Extent for C I.
    input logic [CONTROL_SIZE-1:0] size_c_j_in,  // Extent for C J.
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_a_input,  // DATA A matrix operand.
    input matrix_buffer matrix_data_b_input,  // DATA B matrix operand.
    input matrix_buffer matrix_data_c_input,  // DATA C matrix operand.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input);
    // Identity matrix and workspace for the feedback term.
    matrix_buffer matrix_identity;
    matrix_buffer matrix_first_product;
    matrix_buffer matrix_second_product;
    matrix_buffer matrix_adder;
    matrix_buffer matrix_inverse;
    matrix_buffer matrix_a_output;

    // a = A-B·K·inv(I+D·K)·C

    matrix_identity = function_matrix_identity(size_d_i_in);

    matrix_first_product = function_matrix_product(size_d_i_in, size_d_j_in, size_k_i_in, size_k_j_in,
                                                   matrix_data_d_input, matrix_data_k_input);

    matrix_adder = function_matrix_float_adder(1'b0, size_d_i_in, size_k_j_in, matrix_identity, matrix_first_product);

    matrix_inverse = function_matrix_inverse(size_d_i_in, size_k_j_in, matrix_adder);

    matrix_first_product =
      function_matrix_product(size_k_i_in, size_k_j_in, size_k_j_in, size_d_i_in, matrix_data_k_input, matrix_inverse);

    matrix_second_product = function_matrix_product(size_b_i_in, size_b_j_in, size_k_i_in, size_k_j_in,
                                                    matrix_data_b_input, matrix_first_product);

    matrix_first_product = function_matrix_product(size_b_i_in, size_k_j_in, size_c_i_in, size_c_j_in,
                                                   matrix_second_product, matrix_data_c_input);

    matrix_a_output =
      function_matrix_float_adder(1'b1, size_b_i_in, size_c_j_in, matrix_data_a_input, matrix_first_product);

    return matrix_a_output;

  endfunction

  // Evaluate the state matrix input operation.
  function automatic matrix_buffer function_state_matrix_input(
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_b_input,  // DATA B matrix operand.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input);
    // Identity matrix and workspace for the feedback term.
    matrix_buffer matrix_identity;
    matrix_buffer matrix_first_product;
    matrix_buffer matrix_second_product;
    matrix_buffer matrix_adder;
    matrix_buffer matrix_inverse;
    matrix_buffer matrix_b_output;

    // b = B·(I-K·inv(I+D·K)·D)

    matrix_identity = function_matrix_identity(size_d_i_in);

    matrix_first_product = function_matrix_product(size_d_i_in, size_d_j_in, size_k_i_in, size_k_j_in,
                                                   matrix_data_d_input, matrix_data_k_input);

    matrix_adder = function_matrix_float_adder(1'b0, size_d_i_in, size_k_j_in, matrix_identity, matrix_first_product);

    matrix_inverse = function_matrix_inverse(size_d_i_in, size_k_j_in, matrix_adder);

    matrix_first_product =
      function_matrix_product(size_k_i_in, size_k_j_in, size_k_j_in, size_d_i_in, matrix_data_k_input, matrix_inverse);

    matrix_second_product = function_matrix_product(size_k_i_in, size_k_j_in, size_d_i_in, size_d_j_in,
                                                    matrix_first_product, matrix_data_d_input);

    matrix_adder = function_matrix_float_adder(1'b0, size_k_i_in, size_d_j_in, matrix_identity, matrix_second_product);

    matrix_b_output =
      function_matrix_product(size_b_i_in, size_b_j_in, size_k_i_in, size_b_j_in, matrix_data_b_input, matrix_adder);

    return matrix_b_output;

  endfunction

  // Evaluate the state matrix output operation.
  function automatic matrix_buffer function_state_matrix_output(
    input logic [CONTROL_SIZE-1:0] size_c_i_in,  // Extent for C I.
    input logic [CONTROL_SIZE-1:0] size_c_j_in,  // Extent for C J.
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_c_input,  // DATA C matrix operand.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input);
    // Identity matrix and workspace for the feedback term.
    matrix_buffer matrix_identity;
    matrix_buffer matrix_product;
    matrix_buffer matrix_adder;
    matrix_buffer matrix_inverse;
    matrix_buffer matrix_c_output;

    // c = inv(I+D·K)·C

    matrix_identity = function_matrix_identity(size_d_i_in);

    matrix_product = function_matrix_product(size_d_i_in, size_d_j_in, size_k_i_in, size_k_j_in, matrix_data_d_input,
                                             matrix_data_k_input);

    matrix_adder = function_matrix_float_adder(1'b0, size_d_i_in, size_k_j_in, matrix_identity, matrix_product);

    matrix_inverse = function_matrix_inverse(size_d_i_in, size_k_j_in, matrix_adder);

    matrix_c_output =
      function_matrix_product(size_k_j_in, size_d_i_in, size_c_i_in, size_c_j_in, matrix_inverse, matrix_data_c_input);

    return matrix_c_output;

  endfunction

  // Evaluate the state matrix feedforward operation.
  function automatic matrix_buffer function_state_matrix_feedforward(
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input);
    // Identity matrix and workspace for the feedback term.
    matrix_buffer matrix_identity;
    matrix_buffer matrix_product;
    matrix_buffer matrix_adder;
    matrix_buffer matrix_inverse;
    matrix_buffer matrix_d_output;

    // d = inv(I+D·K)·D

    matrix_identity = function_matrix_identity(size_d_i_in);

    matrix_product = function_matrix_product(size_d_i_in, size_d_j_in, size_k_i_in, size_k_j_in, matrix_data_d_input,
                                             matrix_data_k_input);

    matrix_adder = function_matrix_float_adder(1'b0, size_d_i_in, size_k_j_in, matrix_identity, matrix_product);

    matrix_inverse = function_matrix_inverse(size_d_i_in, size_k_j_in, matrix_adder);

    matrix_d_output =
      function_matrix_product(size_k_j_in, size_d_i_in, size_d_i_in, size_d_j_in, matrix_inverse, matrix_data_d_input);

    return matrix_d_output;

  endfunction

  // Evaluate the state vector output operation.
  function automatic vector_buffer function_state_vector_output(
    input logic [CONTROL_SIZE-1:0] length_k_in,  // Length for K.
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_c_i_in,  // Extent for C I.
    input logic [CONTROL_SIZE-1:0] size_c_j_in,  // Extent for C J.
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_a_input,  // DATA A matrix operand.
    input matrix_buffer matrix_data_b_input,  // DATA B matrix operand.
    input matrix_buffer matrix_data_c_input,  // DATA C matrix operand.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input,  // DATA K matrix operand.
    input vector_buffer vector_data_u_input);
    // Local matrix storage for the input operands.
    matrix_buffer matrix_data_a_int;
    matrix_buffer matrix_data_b_int;
    matrix_buffer matrix_data_c_int;
    matrix_buffer matrix_data_d_int;
    matrix_buffer matrix_exponent;
    matrix_buffer matrix_first_product;
    matrix_buffer matrix_second_product;
    vector_buffer vector_product;
    vector_buffer data_summation_int;
    vector_buffer vector_y_output;

    // x(k+1) = A·x(k) + B·u(k)
    // y(k) = C·x(k) + D·u(k)

    matrix_data_a_int = function_state_matrix_state(
      size_a_i_in,
      size_a_j_in,
      size_b_i_in,
      size_b_j_in,
      size_c_i_in,
      size_c_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_a_input,
      matrix_data_b_input,
      matrix_data_c_input,
      matrix_data_d_input,
      matrix_data_k_input
    );

    matrix_data_b_int = function_state_matrix_input(
      size_b_i_in,
      size_b_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_b_input,
      matrix_data_d_input,
      matrix_data_k_input
    );

    matrix_data_c_int = function_state_matrix_output(
      size_c_i_in,
      size_c_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_c_input,
      matrix_data_d_input,
      matrix_data_k_input
    );

    matrix_data_d_int = function_state_matrix_feedforward(size_d_i_in, size_d_j_in, size_k_i_in, size_k_j_in,
                                                          matrix_data_d_input, matrix_data_k_input);

    // y(k) = C·exp(A,k)·x(0) + summation(C·exp(A,k-j)·B·u(j))[j in 0 to k-1] + D·u(k)

    matrix_exponent = matrix_data_a_int;

    for (int i = 0; i < length_k_in; i++) begin
      matrix_exponent =
        function_matrix_product(size_a_i_in, size_a_j_in, size_a_i_in, size_a_j_in, matrix_data_a_int, matrix_exponent);
    end

    matrix_first_product =
      function_matrix_product(size_c_i_in, size_c_j_in, size_a_i_in, size_a_j_in, matrix_data_c_int, matrix_exponent);

    vector_product =
      function_matrix_vector_product(size_c_i_in, size_a_j_in, size_a_j_in, matrix_first_product, INITIAL_X);

    // Initial Summation
    data_summation_int = vector_product;

    // Summation
    for (int j = 0; j < length_k_in; j++) begin

      matrix_exponent = matrix_data_a_int;

      for (int i = 0; i <= length_k_in - j; i++) begin
        matrix_exponent = function_matrix_product(size_a_i_in, size_a_j_in, size_a_i_in, size_a_j_in, matrix_data_a_int,
                                                  matrix_exponent);
      end

      matrix_first_product =
        function_matrix_product(size_c_i_in, size_c_j_in, size_a_i_in, size_a_j_in, matrix_data_c_int, matrix_exponent);

      matrix_second_product = function_matrix_product(size_c_i_in, size_a_j_in, size_b_i_in, size_b_j_in,
                                                      matrix_first_product, matrix_data_b_int);

      vector_product = function_matrix_vector_product(size_c_i_in, size_a_j_in, size_a_j_in, matrix_second_product,
                                                      vector_data_u_input);

      data_summation_int = function_vector_float_adder(1'b0, size_a_j_in, data_summation_int, vector_product);

    end

    vector_product =
      function_matrix_vector_product(size_d_i_in, size_d_j_in, size_d_j_in, matrix_data_d_int, vector_data_u_input);

    vector_y_output = function_vector_float_adder(1'b0, size_a_j_in, data_summation_int, vector_product);

    return vector_y_output;

  endfunction

  // Evaluate the state vector state operation.
  function automatic vector_buffer function_state_vector_state(
    input logic [CONTROL_SIZE-1:0] length_k_in,  // Length for K.
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_c_i_in,  // Extent for C I.
    input logic [CONTROL_SIZE-1:0] size_c_j_in,  // Extent for C J.
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_a_input,  // DATA A matrix operand.
    input matrix_buffer matrix_data_b_input,  // DATA B matrix operand.
    input matrix_buffer matrix_data_c_input,  // DATA C matrix operand.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input,  // DATA K matrix operand.
    input vector_buffer vector_data_u_input);
    // Local matrix storage for the input operands.
    matrix_buffer matrix_data_a_int;
    matrix_buffer matrix_data_b_int;
    matrix_buffer matrix_data_c_int;
    matrix_buffer matrix_data_d_int;
    matrix_buffer matrix_exponent;
    matrix_buffer matrix_product;
    vector_buffer vector_product;
    vector_buffer vector_x_output;

    // x(k+1) = A·x(k) + B·u(k)
    // y(k) = C·x(k) + D·u(k)

    matrix_data_a_int = function_state_matrix_state(
      size_a_i_in,
      size_a_j_in,
      size_b_i_in,
      size_b_j_in,
      size_c_i_in,
      size_c_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_a_input,
      matrix_data_b_input,
      matrix_data_c_input,
      matrix_data_d_input,
      matrix_data_k_input
    );

    matrix_data_b_int = function_state_matrix_input(
      size_b_i_in,
      size_b_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_b_input,
      matrix_data_d_input,
      matrix_data_k_input
    );

    matrix_data_c_int = function_state_matrix_output(
      size_c_i_in,
      size_c_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_c_input,
      matrix_data_d_input,
      matrix_data_k_input
    );

    matrix_data_d_int = function_state_matrix_feedforward(size_d_i_in, size_d_j_in, size_k_i_in, size_k_j_in,
                                                          matrix_data_d_input, matrix_data_k_input);

    // x(k) = exp(A,k)·x(0) + summation(exp(A,k-j-1)·B·u(j))[j in 0 to k-1]

    matrix_exponent = matrix_data_a_int;

    for (int i = 0; i < length_k_in; i++) begin
      matrix_exponent =
        function_matrix_product(size_a_i_in, size_a_j_in, size_a_i_in, size_a_j_in, matrix_data_a_int, matrix_exponent);
    end

    vector_product = function_matrix_vector_product(size_c_i_in, size_a_j_in, size_a_j_in, matrix_exponent, INITIAL_X);

    // Initial Summation
    vector_x_output = vector_product;

    // Summation
    for (int j = 0; j < length_k_in; j++) begin

      matrix_exponent = matrix_data_a_int;

      for (int i = 0; i <= length_k_in - j; i++) begin
        matrix_exponent = function_matrix_product(size_a_i_in, size_a_j_in, size_a_i_in, size_a_j_in, matrix_data_a_int,
                                                  matrix_exponent);
      end

      matrix_product =
        function_matrix_product(size_a_i_in, size_a_j_in, size_b_i_in, size_b_j_in, matrix_exponent, matrix_data_b_int);

      vector_product =
        function_matrix_vector_product(size_a_i_in, size_b_j_in, size_b_j_in, matrix_product, vector_data_u_input);

      vector_x_output = function_vector_float_adder(1'b0, size_a_j_in, vector_x_output, vector_product);

    end

    return vector_x_output;

  endfunction

  // Evaluate the state top operation.
  function automatic vector_buffer function_state_top(
    input logic [CONTROL_SIZE-1:0] length_k_in,  // Length for K.
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_c_i_in,  // Extent for C I.
    input logic [CONTROL_SIZE-1:0] size_c_j_in,  // Extent for C J.
    input logic [CONTROL_SIZE-1:0] size_d_i_in,  // Extent for D I.
    input logic [CONTROL_SIZE-1:0] size_d_j_in,  // Extent for D J.
    input logic [CONTROL_SIZE-1:0] size_k_i_in,  // Extent for K I.
    input logic [CONTROL_SIZE-1:0] size_k_j_in,  // Extent for K J.
    input matrix_buffer matrix_data_a_input,  // DATA A matrix operand.
    input matrix_buffer matrix_data_b_input,  // DATA B matrix operand.
    input matrix_buffer matrix_data_c_input,  // DATA C matrix operand.
    input matrix_buffer matrix_data_d_input,  // DATA D matrix operand.
    input matrix_buffer matrix_data_k_input,  // DATA K matrix operand.
    input vector_buffer vector_data_u_input);
    // Buffer the vector results.
    vector_buffer vector_y_output;

    // x(k+1) = A·x(k) + B·u(k)
    // y(k) = C·x(k) + D·u(k)

    // x(k) = exp(A,k)·x(0) + summation(exp(A,k-j-1)·B·u(j))[j in 0 to k-1]
    // y(k) = C·exp(A,k)·x(0) + summation(C·exp(A,k-j)·B·u(j))[j in 0 to k-1] + D·u(k)

    // SIZE: A[N,N]; B[N,P]; C[Q,N]; D[Q,P]; K[P,P]; x[N,1]; y[Q,1]; u[P,1];

    vector_y_output = function_state_vector_output(
      length_k_in,
      size_a_i_in,
      size_a_j_in,
      size_b_i_in,
      size_b_j_in,
      size_c_i_in,
      size_c_j_in,
      size_d_i_in,
      size_d_j_in,
      size_k_i_in,
      size_k_j_in,
      matrix_data_a_input,
      matrix_data_b_input,
      matrix_data_c_input,
      matrix_data_d_input,
      matrix_data_k_input,
      vector_data_u_input
    );

    return vector_y_output;

  endfunction

endpackage : model_state_verilog_pkg
