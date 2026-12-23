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

// Define shared math declarations for the behavioral model.
package model_math_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;

  // Types

  // Storage layout for augmented vector elements.
  typedef logic [2*CONTROL_SIZE-1:0][DATA_SIZE-1:0] augmented_vector_buffer_t;
  // Storage layout for augmented matrix elements.
  typedef logic [2*CONTROL_SIZE*CONTROL_SIZE-1:0][DATA_SIZE-1:0] augmented_matrix_buffer_t;

  // Reserve two row widths for the matrix and its identity augmentation.
  function automatic int augmented_index(input int i,  // First coordinate.
                                         input int j);
    return 2 * CONTROL_SIZE * i + j;
  endfunction

  // Functions

  // Evaluate the scalar summation operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_summation(
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input vector_buffer scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = ZERO_DATA;

    for (int t = 0; t < length_in; t++) begin
      scalar_output = function_scalar_float_adder(1'b0, scalar_output, scalar_input[t]);
    end

    return scalar_output;

  endfunction

  // Return the individual pairwise products without reducing across lanes.
  function automatic vector_buffer function_dot_product(input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
                                                        input vector_buffer vector_a_input,  // A vector operand.
                                                        input vector_buffer vector_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    vector_output = '0;

    for (int i = 0; i < length_in; i++) begin
      scalar_operation_int = function_scalar_float_multiplier(vector_a_input[i], vector_b_input[i]);

      vector_output[i] = function_scalar_float_adder(1'b0, scalar_operation_int, vector_output[i]);
    end

    return vector_output;

  endfunction

  // Evaluate the vector convolution operation.
  function automatic vector_buffer function_vector_convolution(
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input vector_buffer vector_a_input,  // A vector operand.
    input vector_buffer vector_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    for (int i = 0; i < length_in; i++) begin
      vector_output[i] = ZERO_DATA;  // Clear the current element.

      for (int m = 0; m <= i; m++) begin
        scalar_operation_int = function_scalar_float_multiplier(vector_a_input[m], vector_b_input[i-m]);

        vector_output[i] = function_scalar_float_adder(1'b0, scalar_operation_int, vector_output[i]);
      end
    end

    return vector_output;

  endfunction

  // Evaluate the vector cosine similarity operation.
  function automatic vector_buffer function_vector_cosine_similarity(
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input vector_buffer vector_a_input,  // A vector operand.
    input vector_buffer vector_b_input);
    // Accumulators for the input reduction.
    logic         [DATA_SIZE-1:0] dot;
    logic         [DATA_SIZE-1:0] norm_a;
    logic         [DATA_SIZE-1:0] norm_b;
    logic         [DATA_SIZE-1:0] denominator;
    vector_buffer                 vector_output;

    // Prefix results support streaming. Empty memory rows have zero similarity.
    dot           = ZERO_DATA;
    norm_a        = ZERO_DATA;
    norm_b        = ZERO_DATA;
    vector_output = '0;
    for (int i = 0; i < length_in; i++) begin
      dot =
        function_scalar_float_adder(1'b0, dot, function_scalar_float_multiplier(vector_a_input[i], vector_b_input[i]));
      norm_a = function_scalar_float_adder(1'b0, norm_a,
                                           function_scalar_float_multiplier(vector_a_input[i], vector_a_input[i]));
      norm_b = function_scalar_float_adder(1'b0, norm_b,
                                           function_scalar_float_multiplier(vector_b_input[i], vector_b_input[i]));
      if (norm_a == norm_b) begin
        denominator = norm_a;
      end else begin
        denominator = function_scalar_float_multiplier(function_scalar_sqrt(norm_a), function_scalar_sqrt(norm_b));
      end
      if (denominator != ZERO_DATA) begin
        vector_output[i] = function_scalar_float_divider(dot, denominator);  // Scale by the product of the norms.
      end
    end

    return vector_output;
  endfunction

  // Take the square root of each squared input independently.
  function automatic vector_buffer function_vector_module(input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
                                                          input vector_buffer vector_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    vector_output = '0;

    for (int i = 0; i < length_in; i++) begin
      scalar_operation_int = function_scalar_float_multiplier(vector_input[i], vector_input[i]);

      vector_output[i] = function_scalar_float_adder(1'b0, scalar_operation_int, vector_output[i]);
    end

    for (int i = 0; i < length_in; i++) begin
      vector_output[i] =
        function_scalar_sqrt(  /* Squared component. */ vector_output[i]);  // Apply the scalar sqrt operation.
    end

    return vector_output;

  endfunction

  // Evaluate the vector multiplication operation.
  function automatic vector_buffer function_vector_multiplication(
    input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input matrix_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = ONE_DATA;  // Use multiplicative identity.
    end

    for (int i = 0; i < size_in; i++) begin
      for (int t = 0; t < length_in; t++) begin
        vector_output[i] = function_scalar_float_multiplier(
          vector_output[i], vector_input[matrix_index(i, t)]);  // Multiply the running product.
      end
    end

    return vector_output;

  endfunction

  // Evaluate the vector summation operation.
  function automatic vector_buffer function_vector_summation(
    input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input matrix_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    vector_output = '0;

    for (int i = 0; i < size_in; i++) begin
      for (int t = 0; t < length_in; t++) begin
        vector_output[i] = function_scalar_float_adder(1'b0, vector_output[i],
                                                       vector_input[matrix_index(i, t)]);  // Accumulate the next term.
      end
    end

    return vector_output;
  endfunction

  // Evaluate the matrix convolution operation.
  function automatic matrix_buffer function_matrix_convolution(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input matrix_buffer matrix_a_input,  // A matrix operand.
    input matrix_buffer matrix_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      for (int j = 0; j < size_b_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.

        for (int m = 0; m <= i; m++) begin
          for (int n = 0; n <= j; n++) begin
            scalar_operation_int = function_scalar_float_multiplier(matrix_a_input[matrix_index(m, n)],
                                                                    matrix_b_input[matrix_index(i-m, j-n)]);

            matrix_output[matrix_index(i, j)] =
              function_scalar_float_adder(1'b0, scalar_operation_int, matrix_output[matrix_index(i, j)]);
          end
        end
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix vector convolution operation.
  function automatic vector_buffer function_matrix_vector_convolution(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_in,  // Extent for B.
    input matrix_buffer matrix_a_input,  // A matrix operand.
    input vector_buffer vector_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      vector_output[i] = ZERO_DATA;  // Clear the current element.

      for (int j = 0; j < size_a_j_in; j++) begin
        for (int m = 0; m <= i; m++) begin
          for (int n = 0; n <= j; n++) begin
            scalar_operation_int =
              function_scalar_float_multiplier(matrix_a_input[matrix_index(m, n)], vector_b_input[j-n]);

            vector_output[i] = function_scalar_float_adder(1'b0, scalar_operation_int, vector_output[i]);
          end
        end
      end
    end

    return vector_output;

  endfunction

  // Use row pivoting on the augmented matrix and return X if no pivot exists.
  function automatic matrix_buffer function_matrix_inverse(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                           input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                           input matrix_buffer matrix_input);
    // Active iteration bound.
    integer                                   n;
    matrix_buffer                             matrix_output;
    augmented_vector_buffer_t                 vector_in_int;
    augmented_matrix_buffer_t                 matrix_in_int;
    logic                     [DATA_SIZE-1:0] scalar_ratio_int;
    logic                     [DATA_SIZE-1:0] scalar_sum_int;

    if (size_i_in != size_j_in) return 'x;

    // Augmenting Identity Matrix of Order SIZE_IN
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_in_int[augmented_index(i, j)] = matrix_input[matrix_index(i, j)];

        if (i == j) begin
          matrix_in_int[augmented_index(i, j+int'(size_j_in))] = ONE_DATA;  // Use multiplicative identity.
        end else begin
          matrix_in_int[augmented_index(i, j+int'(size_j_in))] = ZERO_DATA;  // Clear the current element.
        end
      end
    end

    for (int i = 0; i < size_i_in; i++) begin
      // Search the reduced matrix. A singular matrix has no inverse.
      n = i;
      while (n < size_i_in && (matrix_in_int[augmented_index(
        n, i
      )] << 1) == ZERO_DATA) begin
        n = n + 1;
      end
      if (n == int'(size_i_in)) return 'x;
      if (n != i) begin
        for (int j = 0; j < 2 * size_j_in; j++) begin
          vector_in_int[j]                     = matrix_in_int[augmented_index(i, j)];
          matrix_in_int[augmented_index(i, j)] = matrix_in_int[augmented_index(n, j)];
          matrix_in_int[augmented_index(n, j)] = vector_in_int[j];
        end
      end

      // Applying Gauss Jordan Elimination
      for (int j = 0; j < size_j_in; j++) begin
        if (i != j) begin
          scalar_ratio_int =
            function_scalar_float_divider(matrix_in_int[augmented_index(j, i)], matrix_in_int[augmented_index(i, i)]);

          for (int m = 0; m < 2 * size_j_in; m++) begin
            scalar_sum_int = function_scalar_float_multiplier(scalar_ratio_int, matrix_in_int[augmented_index(i, m)]);

            matrix_in_int[augmented_index(j, m)] =
              function_scalar_float_adder(1'b1, matrix_in_int[augmented_index(j, m)], scalar_sum_int);
          end
        end
      end
    end

    // Row Operation to Make Principal Diagonal to 1
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = int'(size_j_in); j < 2 * size_j_in; j++) begin
        matrix_in_int[augmented_index(i, j)] = function_scalar_float_divider(
          matrix_in_int[augmented_index(i, j)], matrix_in_int[augmented_index(i, i)]);  // Normalize the pivot row.
      end
    end

    // Output
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = matrix_in_int[augmented_index(i, j+int'(size_j_in))];
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix multiplication operation.
  function automatic matrix_buffer function_matrix_multiplication(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input tensor_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = ONE_DATA;  // Use multiplicative identity.
      end
    end

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int t = 0; t < length_in; t++) begin
          matrix_output[matrix_index(i, j)] = function_scalar_float_multiplier(
            matrix_output[matrix_index(i, j)], matrix_input[tensor_index(i, j, t)]);  // Multiply the running product.
        end
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix product operation.
  function automatic matrix_buffer function_matrix_product(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input matrix_buffer matrix_a_input,  // A matrix operand.
    input matrix_buffer matrix_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      for (int j = 0; j < size_b_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.

        for (int m = 0; m < size_a_j_in; m++) begin
          scalar_operation_int =
            function_scalar_float_multiplier(matrix_a_input[matrix_index(i, m)], matrix_b_input[matrix_index(m, j)]);

          matrix_output[matrix_index(i, j)] =
            function_scalar_float_adder(1'b0, scalar_operation_int, matrix_output[matrix_index(i, j)]);
        end
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix vector product operation.
  function automatic vector_buffer function_matrix_vector_product(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_b_in,  // Extent for B.
    input matrix_buffer matrix_a_input,  // A matrix operand.
    input vector_buffer vector_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      vector_output[i] = ZERO_DATA;  // Clear the current element.

      for (int m = 0; m < size_a_j_in; m++) begin
        scalar_operation_int = function_scalar_float_multiplier(matrix_a_input[matrix_index(i, m)], vector_b_input[m]);

        vector_output[i] = function_scalar_float_adder(1'b0, scalar_operation_int, vector_output[i]);
      end
    end

    return vector_output;

  endfunction

  // Evaluate the transpose vector product operation.
  function automatic matrix_buffer function_transpose_vector_product(
    input logic [CONTROL_SIZE-1:0] size_a_in,  // Extent for A.
    input logic [CONTROL_SIZE-1:0] size_b_in,  // Extent for B.
    input vector_buffer vector_a_input,  // A vector operand.
    input vector_buffer vector_b_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Outer product, one multiplication per output element.
    for (int i = 0; i < size_a_in; i++) begin
      for (int j = 0; j < size_b_in; j++) begin
        matrix_output[matrix_index(i, j)] = function_scalar_float_multiplier(vector_a_input[i], vector_b_input[j]);
      end
    end

    return matrix_output;
  endfunction

  // Evaluate the matrix summation operation.
  function automatic matrix_buffer function_matrix_summation(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [CONTROL_SIZE-1:0] length_in,  // Active length.
    input tensor_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    matrix_output = '0;

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int t = 0; t < length_in; t++) begin
          matrix_output[matrix_index(i, j)] =  // Add the next element to the partial sum.
            function_scalar_float_adder(1'b0, matrix_output[matrix_index(i, j)], matrix_input[tensor_index(i, j, t)]);
        end
      end
    end

    return matrix_output;

  endfunction

  // Read each element with its row and column coordinates exchanged.
  function automatic matrix_buffer function_matrix_transpose(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                             input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                             input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = matrix_input[matrix_index(j, i)];
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the tensor convolution operation.
  function automatic tensor_buffer function_tensor_convolution(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_a_k_in,  // Extent for A K.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_b_k_in,  // Extent for B K.
    input tensor_buffer tensor_a_input,  // A tensor operand.
    input tensor_buffer tensor_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    tensor_buffer                 tensor_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      for (int j = 0; j < size_b_j_in; j++) begin
        for (int k = 0; k < size_b_k_in; k++) begin
          tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.

          for (int m = 0; m <= i; m++) begin
            for (int n = 0; n <= j; n++) begin
              for (int p = 0; p <= k; p++) begin
                scalar_operation_int = function_scalar_float_multiplier(tensor_a_input[tensor_index(m, n, p)],
                                                                        tensor_b_input[tensor_index(i-m, j-n, k-p)]);

                tensor_output[tensor_index(i, j, k)] =
                  function_scalar_float_adder(1'b0, scalar_operation_int, tensor_output[tensor_index(i, j, k)]);
              end
            end
          end
        end
      end
    end

    return tensor_output;

  endfunction

  // Evaluate the tensor matrix convolution operation.
  function automatic matrix_buffer function_tensor_matrix_convolution(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_a_k_in,  // Extent for A K.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input tensor_buffer tensor_a_input,  // A tensor operand.
    input matrix_buffer matrix_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      for (int j = 0; j < size_b_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.

        for (int k = 0; k < size_a_k_in; k++) begin
          for (int m = 0; m <= i; m++) begin
            for (int n = 0; n <= j; n++) begin
              for (int p = 0; p <= k; p++) begin
                scalar_operation_int = function_scalar_float_multiplier(tensor_a_input[tensor_index(m, n, p)],
                                                                        matrix_b_input[matrix_index(i-m, j-n)]);

                matrix_output[matrix_index(i, j)] =
                  function_scalar_float_adder(1'b0, scalar_operation_int, matrix_output[matrix_index(i, j)]);
              end
            end
          end
        end
      end
    end

    return matrix_output;

  endfunction

  // Initialize the diagonal before eliminating off-diagonal entries.
  function automatic tensor_buffer function_tensor_inverse(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                           input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                           input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
                                                           input tensor_buffer tensor_input);
    // Buffer the tensor results.
    tensor_buffer                 tensor_output;
    tensor_buffer                 tensor_in_int;
    vector_buffer                 data_interchange_in_int;
    vector_buffer                 data_interchange_out_int;
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    logic         [DATA_SIZE-1:0] data_quotient_int;

    // Data Inputs
    tensor_in_int = tensor_input;

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int k = 0; k < size_k_in; k++) begin
          if (i == j && j == k) begin
            tensor_output[tensor_index(i, j, k)] = ONE_DATA;  // Use multiplicative identity.
          end else begin
            tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.
          end
        end
      end
    end

    for (int m = 0; m < size_i_in; m++) begin
      if (tensor_in_int[tensor_index(m, m, m)] == ZERO_DATA) begin
        for (int i = 0; i < size_i_in; i++) begin
          if (tensor_in_int[tensor_index(i, m, m)] != ZERO_DATA) begin
            for (int j = 0; j < size_j_in; j++) begin
              if (tensor_in_int[tensor_index(i, j, m)] != ZERO_DATA) begin
                for (int k = 0; k < size_k_in; k++) begin
                  data_interchange_in_int[k]  = tensor_in_int[tensor_index(m, m, k)];
                  data_interchange_out_int[k] = tensor_output[tensor_index(m, m, k)];

                  tensor_in_int[tensor_index(m, m, k)] = tensor_in_int[tensor_index(i, j, k)];
                  tensor_output[tensor_index(m, m, k)] = tensor_output[tensor_index(i, j, k)];

                  tensor_in_int[tensor_index(i, j, k)] = data_interchange_in_int[k];
                  tensor_output[tensor_index(i, j, k)] = data_interchange_out_int[k];
                end
              end
            end
          end
        end
      end

      for (int i = m + 1; i < size_i_in; i++) begin
        data_quotient_int =
          function_scalar_float_divider(tensor_in_int[tensor_index(i, m, m)], tensor_in_int[tensor_index(m, m, m)]);

        for (int j = 0; j < size_j_in; j++) begin
          for (int k = 0; k < size_k_in; k++) begin
            scalar_operation_int =
              function_scalar_float_multiplier(data_quotient_int, tensor_in_int[tensor_index(m, j, k)]);

            tensor_in_int[tensor_index(i, j, k)] =
              function_scalar_float_adder(1'b1, tensor_in_int[tensor_index(i, j, k)], scalar_operation_int);

            scalar_operation_int =
              function_scalar_float_multiplier(data_quotient_int, tensor_output[tensor_index(m, j, k)]);

            tensor_output[tensor_index(i, j, k)] =
              function_scalar_float_adder(1'b1, tensor_output[tensor_index(i, j, k)], scalar_operation_int);
          end
        end
      end
    end

    return tensor_output;

  endfunction

  // Evaluate the tensor product operation.
  function automatic tensor_buffer function_tensor_product(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_a_k_in,  // Extent for A K.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input logic [CONTROL_SIZE-1:0] size_b_k_in,  // Extent for B K.
    input tensor_buffer tensor_a_input,  // A tensor operand.
    input tensor_buffer tensor_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    tensor_buffer                 tensor_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      for (int j = 0; j < size_b_j_in; j++) begin
        for (int k = 0; k < size_b_k_in; k++) begin
          tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.

          for (int m = 0; m < size_a_j_in; m++) begin
            scalar_operation_int = function_scalar_float_multiplier(tensor_a_input[tensor_index(i, j, m)],
                                                                    tensor_b_input[tensor_index(i, m, k)]);

            tensor_output[tensor_index(i, j, k)] =
              function_scalar_float_adder(1'b0, scalar_operation_int, tensor_output[tensor_index(i, j, k)]);
          end
        end
      end
    end

    return tensor_output;

  endfunction

  // Evaluate the tensor matrix product operation.
  function automatic matrix_buffer function_tensor_matrix_product(
    input logic [CONTROL_SIZE-1:0] size_a_i_in,  // Extent for A I.
    input logic [CONTROL_SIZE-1:0] size_a_j_in,  // Extent for A J.
    input logic [CONTROL_SIZE-1:0] size_a_k_in,  // Extent for A K.
    input logic [CONTROL_SIZE-1:0] size_b_i_in,  // Extent for B I.
    input logic [CONTROL_SIZE-1:0] size_b_j_in,  // Extent for B J.
    input tensor_buffer tensor_a_input,  // A tensor operand.
    input matrix_buffer matrix_b_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    for (int i = 0; i < size_a_i_in; i++) begin
      for (int j = 0; j < size_a_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.

        for (int m = 0; m < size_a_k_in; m++) begin
          scalar_operation_int =
            function_scalar_float_multiplier(tensor_a_input[tensor_index(i, j, m)], matrix_b_input[matrix_index(i, m)]);

          matrix_output[matrix_index(i, j)] =
            function_scalar_float_adder(1'b0, scalar_operation_int, matrix_output[matrix_index(i, j)]);
        end
      end
    end

    return matrix_output;
  endfunction

  // Copy the active tensor entries with the original coordinate order.
  function automatic tensor_buffer function_tensor_transpose(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                             input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                             input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
                                                             input tensor_buffer tensor_input);
    // Buffer the tensor results.
    tensor_buffer tensor_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int k = 0; k < size_k_in; k++) begin
          tensor_output[tensor_index(i, j, k)] = tensor_input[tensor_index(i, j, k)];
        end
      end
    end

    return tensor_output;

  endfunction

  // Evaluate the scalar logistic operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_logistic(
  // Scalar operand.
                                                                    input logic [DATA_SIZE-1:0] scalar_input);
    // Input and intermediate values for the activation.
    real x;
    real decay;
    // Keep the exponent nonpositive for either sign of the input.
    x     = float_to_real(scalar_input);
    decay = $exp(x > 0.0 ? -x : x);
    if (x < 0.0) return $realtobits(decay / (1.0 + decay));
    return $realtobits(1.0 / (1.0 + decay));
  endfunction

  // Evaluate the scalar oneplus operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_oneplus(
  // Scalar operand.
                                                                   input logic [DATA_SIZE-1:0] scalar_input);
    // Input and intermediate values for the activation.
    real x;
    real base;
    x    = float_to_real(scalar_input);
    base = 1.0;
    if (x > 0.0) base = base + x;
    return $realtobits(base + $ln(1.0 + $exp(x > 0.0 ? -x : x)));
  endfunction

  // Apply the scalar logistic function to each active vector element.
  function automatic vector_buffer function_vector_logistic(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                            input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = function_scalar_logistic(
        /* Current activation input. */ vector_input[i]);  // Apply the scalar logistic operation.
    end
    return vector_output;
  endfunction

  // Apply the scalar oneplus function to each active vector element.
  function automatic vector_buffer function_vector_oneplus(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                           input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = function_scalar_oneplus(
        /* Current activation input. */ vector_input[i]);  // Apply the scalar oneplus operation.
    end
    return vector_output;
  endfunction

  // Apply the scalar logistic function to each active matrix element.
  function automatic matrix_buffer function_matrix_logistic(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                            input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                            input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = function_scalar_logistic(matrix_input[matrix_index(i, j)]);
      end
    end
    return matrix_output;
  endfunction

  // Apply the scalar oneplus function to each active matrix element.
  function automatic matrix_buffer function_matrix_oneplus(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                           input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                           input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = function_scalar_oneplus(matrix_input[matrix_index(i, j)]);
      end
    end
    return matrix_output;
  endfunction

  // Evaluate the vector differentiation operation.
  function automatic vector_buffer function_vector_differentiation(
    input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input vector_buffer vector_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      if (i == 0) begin
        vector_output[i] = ZERO_DATA;  // Clear the current element.
      end else begin
        scalar_operation_int = function_scalar_float_adder(1'b1, vector_input[i], vector_input[i-1]);

        vector_output[i] = function_scalar_float_divider(scalar_operation_int, length_in);
      end
    end

    return vector_output;

  endfunction

  // Scale each sample by the integration interval before accumulation.
  function automatic vector_buffer function_vector_integration(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                               input logic [DATA_SIZE-1:0] length_in,  // Active length.
                                                               input vector_buffer vector_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = ZERO_DATA;  // Clear the current element.

      scalar_operation_int = function_scalar_float_multiplier(vector_input[i], length_in);

      vector_output[i] = function_scalar_float_adder(1'b0, scalar_operation_int, vector_output[i]);
    end

    return vector_output;

  endfunction

  // Subtract the largest input before exponentiation and normalize the sum.
  function automatic vector_buffer function_vector_softmax(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                           input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;
    real          values        [0:CONTROL_SIZE-1];
    real          maximum;
    real          total;

    // Subtract the maximum before exponentiation. Normalize the complete vector.
    vector_output = '0;
    maximum       = 0.0;
    total         = 0.0;
    for (int i = 0; i < size_in; i++) begin
      values[i] =
        float_to_real(  /* Current activation input. */ vector_input[i]);  // Convert to real for normalization.
      if (i == 0 || values[i] > maximum) maximum = values[i];
    end
    for (int i = 0; i < size_in; i++) begin
      values[i] = $exp(values[i] - maximum);
      total += values[i];
    end
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits(values[i] / total);
    end
    return vector_output;
  endfunction

  // Evaluate the matrix differentiation operation.
  function automatic matrix_buffer function_matrix_differentiation(
    input logic control,  // Control selector.
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [DATA_SIZE-1:0] length_i_in,  // Length for I.
    input logic [DATA_SIZE-1:0] length_j_in,  // Length for J.
    input matrix_buffer matrix_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        if (control == 1'b0) begin
          if (i == 0) begin
            matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.
          end else begin
            scalar_operation_int =
              function_scalar_float_adder(1'b1, matrix_input[matrix_index(i, j)], matrix_input[matrix_index(i-1, j)]);

            matrix_output[matrix_index(i, j)] = function_scalar_float_divider(scalar_operation_int, length_i_in);
          end
        end else if (control == 1'b1) begin
          if (j == 0) begin
            matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.
          end else begin
            scalar_operation_int =
              function_scalar_float_adder(1'b1, matrix_input[matrix_index(i, j)], matrix_input[matrix_index(i, j-1)]);

            matrix_output[matrix_index(i, j)] = function_scalar_float_divider(scalar_operation_int, length_j_in);
          end
        end
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix integration operation.
  function automatic matrix_buffer function_matrix_integration(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input matrix_buffer matrix_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = ZERO_DATA;  // Clear the current element.

        scalar_operation_int = function_scalar_float_multiplier(matrix_input[matrix_index(i, j)], length_in);

        matrix_output[matrix_index(i, j)] =
          function_scalar_float_adder(1'b0, scalar_operation_int, matrix_output[matrix_index(i, j)]);
      end
    end

    return matrix_output;

  endfunction

  // Normalize each matrix row independently over the column dimension.
  function automatic matrix_buffer function_matrix_softmax(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                           input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                           input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;
    vector_buffer row;

    // Normalize each slice along the last axis.
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        row[j] = matrix_input[matrix_index(i, j)];
      end
      row = function_vector_softmax(size_j_in, row);
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = row[j];
      end
    end
    return matrix_output;
  endfunction

  // Evaluate the tensor differentiation operation.
  function automatic tensor_buffer function_tensor_differentiation(
    input logic [1:0] control,  // Control selector.
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [DATA_SIZE-1:0] length_i_in,  // Length for I.
    input logic [DATA_SIZE-1:0] length_j_in,  // Length for J.
    input logic [DATA_SIZE-1:0] length_k_in,  // Length for K.
    input tensor_buffer tensor_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    tensor_buffer                 tensor_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int k = 0; k < size_k_in; k++) begin
          if (control == 2'b01) begin
            if (i == 0) begin
              tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.
            end else begin
              scalar_operation_int = function_scalar_float_adder(1'b1, tensor_input[tensor_index(i, j, k)],
                                                                 tensor_input[tensor_index(i-1, j, k)]);

              tensor_output[tensor_index(i, j, k)] = function_scalar_float_divider(scalar_operation_int, length_i_in);
            end
          end else if (control == 2'b10) begin
            if (j == 0) begin
              tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.
            end else begin
              scalar_operation_int = function_scalar_float_adder(1'b1, tensor_input[tensor_index(i, j, k)],
                                                                 tensor_input[tensor_index(i, j-1, k)]);

              tensor_output[tensor_index(i, j, k)] = function_scalar_float_divider(scalar_operation_int, length_j_in);
            end
          end else if (control == 2'b11) begin
            if (k == 0) begin
              tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.
            end else begin
              scalar_operation_int = function_scalar_float_adder(1'b1, tensor_input[tensor_index(i, j, k)],
                                                                 tensor_input[tensor_index(i, j, k-1)]);

              tensor_output[tensor_index(i, j, k)] = function_scalar_float_divider(scalar_operation_int, length_k_in);
            end
          end
        end
      end
    end

    return tensor_output;

  endfunction

  // Evaluate the tensor integration operation.
  function automatic tensor_buffer function_tensor_integration(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input tensor_buffer tensor_input);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    tensor_buffer                 tensor_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int k = 0; k < size_k_in; k++) begin
          tensor_output[tensor_index(i, j, k)] = ZERO_DATA;  // Clear the current element.

          scalar_operation_int = function_scalar_float_multiplier(tensor_input[tensor_index(i, j, k)], length_in);

          tensor_output[tensor_index(i, j, k)] =
            function_scalar_float_adder(1'b0, scalar_operation_int, tensor_output[tensor_index(i, j, k)]);
        end
      end
    end

    return tensor_output;

  endfunction

  // Apply softmax along the last dimension of each tensor slice.
  function automatic tensor_buffer function_tensor_softmax(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                           input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                           input logic [CONTROL_SIZE-1:0] size_k_in,  // Extent for K.
                                                           input tensor_buffer tensor_input);
    // Buffer the tensor results.
    tensor_buffer tensor_output;
    vector_buffer row;

    // Normalize each slice along the last axis.
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int k = 0; k < size_k_in; k++) begin
          row[k] = tensor_input[tensor_index(i, j, k)];
        end
        row = function_vector_softmax(size_k_in, row);
        for (int k = 0; k < size_k_in; k++) begin
          tensor_output[tensor_index(i, j, k)] = row[k];
        end
      end
    end
    return tensor_output;
  endfunction

  // Evaluate the scalar cosh operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_cosh(
  // Scalar operand.
                                                                input logic [DATA_SIZE-1:0] scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits($cosh(float_to_real(scalar_input)));

    return scalar_output;

  endfunction

  // Evaluate the scalar exponentiator operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_exponentiator(
  // Scalar operand.
                                                                         input logic [DATA_SIZE-1:0] scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits($exp(float_to_real(scalar_input)));

    return scalar_output;

  endfunction

  // Evaluate the scalar sqrt operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_sqrt(
  // Scalar operand.
                                                                input logic [DATA_SIZE-1:0] scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits($sqrt(float_to_real(scalar_input)));

    return scalar_output;

  endfunction

  // Evaluate the scalar power operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_power(
    input logic [DATA_SIZE-1:0] scalar_a_input,  // A scalar operand.
    input logic [DATA_SIZE-1:0] scalar_b_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits(float_to_real(scalar_a_input) ** float_to_real(scalar_b_input));

    return scalar_output;

  endfunction

  // Evaluate the scalar logarithm operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_logarithm(
  // Scalar operand.
                                                                     input logic [DATA_SIZE-1:0] scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits($ln(float_to_real(scalar_input)));

    return scalar_output;

  endfunction

  // Evaluate the scalar sinh operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_sinh(
  // Scalar operand.
                                                                input logic [DATA_SIZE-1:0] scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits($sinh(float_to_real(scalar_input)));

    return scalar_output;

  endfunction

  // Evaluate the scalar tanh operation.
  function automatic logic [DATA_SIZE-1:0] function_scalar_tanh(
  // Scalar operand.
                                                                input logic [DATA_SIZE-1:0] scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = $realtobits($tanh(float_to_real(scalar_input)));

    return scalar_output;

  endfunction

  // Apply the scalar hyperbolic cosine function to each active vector element.
  function automatic vector_buffer function_vector_cosh(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                        input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits($cosh(float_to_real(vector_input[i])));
    end

    return vector_output;

  endfunction

  // Evaluate the vector exponentiator operation.
  function automatic vector_buffer function_vector_exponentiator(
    input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
    input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits($exp(float_to_real(vector_input[i])));
    end

    return vector_output;

  endfunction

  // Apply the scalar square root function to each active vector element.
  function automatic vector_buffer function_vector_sqrt(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                        input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits($sqrt(float_to_real(vector_input[i])));
    end

    return vector_output;

  endfunction

  // Apply the scalar power function to each active vector element.
  function automatic vector_buffer function_vector_power(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                         input vector_buffer vector_a_input,  // A vector operand.
                                                         input vector_buffer vector_b_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits(float_to_real(vector_a_input[i]) ** float_to_real(vector_b_input[i]));
    end

    return vector_output;

  endfunction

  // Apply the scalar logarithm function to each active vector element.
  function automatic vector_buffer function_vector_logarithm(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                             input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits($ln(float_to_real(vector_input[i])));
    end

    return vector_output;

  endfunction

  // Apply the scalar hyperbolic sine function to each active vector element.
  function automatic vector_buffer function_vector_sinh(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                        input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits($sinh(float_to_real(vector_input[i])));
    end

    return vector_output;

  endfunction

  // Apply the scalar hyperbolic tangent function to each active vector element.
  function automatic vector_buffer function_vector_tanh(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                        input vector_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = $realtobits($tanh(float_to_real(vector_input[i])));
    end

    return vector_output;

  endfunction

  // Apply the scalar hyperbolic cosine function to each active matrix element.
  function automatic matrix_buffer function_matrix_cosh(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                        input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                        input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits($cosh(float_to_real(matrix_input[matrix_index(i, j)])));
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix exponentiator operation.
  function automatic matrix_buffer function_matrix_exponentiator(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits($exp(float_to_real(matrix_input[matrix_index(i, j)])));
      end
    end

    return matrix_output;

  endfunction

  // Apply the scalar square root function to each active matrix element.
  function automatic matrix_buffer function_matrix_sqrt(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                        input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                        input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits($sqrt(float_to_real(matrix_input[matrix_index(i, j)])));
      end
    end

    return matrix_output;

  endfunction

  // Apply the scalar power function to each active matrix element.
  function automatic matrix_buffer function_matrix_power(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                         input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                         input matrix_buffer matrix_a_input,  // A matrix operand.
                                                         input matrix_buffer matrix_b_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits(
          float_to_real(matrix_a_input[matrix_index(i, j)]) ** float_to_real(matrix_b_input[matrix_index(i, j)]));
      end
    end

    return matrix_output;

  endfunction

  // Apply the scalar logarithm function to each active matrix element.
  function automatic matrix_buffer function_matrix_logarithm(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                             input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                             input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits($ln(float_to_real(matrix_input[matrix_index(i, j)])));
      end
    end

    return matrix_output;

  endfunction

  // Apply the scalar hyperbolic sine function to each active matrix element.
  function automatic matrix_buffer function_matrix_sinh(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                        input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                        input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits($sinh(float_to_real(matrix_input[matrix_index(i, j)])));
      end
    end

    return matrix_output;

  endfunction

  // Apply the scalar hyperbolic tangent function to each active matrix element.
  function automatic matrix_buffer function_matrix_tanh(input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
                                                        input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
                                                        input matrix_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] = $realtobits($tanh(float_to_real(matrix_input[matrix_index(i, j)])));
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the scalar mean operation.
  function automatic logic [DATA_SIZE-1:0] function_model_scalar_mean(
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input vector_buffer scalar_input);
    // Buffer the scalar results.
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = ZERO_DATA;

    for (int m = 0; m < int'(length_in); m++) begin
      scalar_output = function_scalar_float_adder(1'b0, scalar_output, scalar_input[m]);
    end

    scalar_output = function_scalar_float_divider(scalar_output, length_in);

    return scalar_output;

  endfunction

  // Evaluate the scalar deviation operation.
  function automatic logic [DATA_SIZE-1:0] function_model_scalar_deviation(
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input vector_buffer scalar_input,  // scalar operand.
    input logic [DATA_SIZE-1:0] scalar_mean);
    // Intermediate scalar arithmetic result.
    logic [DATA_SIZE-1:0] scalar_operation_int;
    logic [DATA_SIZE-1:0] scalar_output;

    // Data Inputs
    scalar_output = ZERO_DATA;

    for (int m = 0; m < int'(length_in); m++) begin
      scalar_output = function_scalar_float_adder(1'b0, scalar_output, scalar_input[m]);

      scalar_operation_int = function_scalar_power(scalar_mean, TWO_DATA);

      scalar_output = function_scalar_float_adder(1'b1, scalar_output, scalar_operation_int);
    end

    scalar_output = function_scalar_float_divider(scalar_output, length_in);

    scalar_output = function_scalar_sqrt(scalar_output);

    return scalar_output;

  endfunction

  // Reduce the samples in each row and divide by the sample count.
  function automatic vector_buffer function_model_vector_mean(input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
                                                              input logic [DATA_SIZE-1:0] length_in,  // Active length.
                                                              input matrix_buffer vector_input);
    // Buffer the vector results.
    vector_buffer vector_output;

    // Data Inputs
    vector_output = '0;

    for (int i = 0; i < size_in; i++) begin
      for (int m = 0; m < int'(length_in); m++) begin
        vector_output[i] = function_scalar_float_adder(1'b0, vector_output[i],
                                                       vector_input[matrix_index(i, m)]);  // Accumulate the next term.
      end
    end

    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = function_scalar_float_divider(vector_output[i], length_in);  // Divide by the sample count.
    end

    return vector_output;

  endfunction

  // Evaluate the vector deviation operation.
  function automatic vector_buffer function_model_vector_deviation(
    input logic [CONTROL_SIZE-1:0] size_in,  // Active size.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input matrix_buffer vector_input,  // vector operand.
    input vector_buffer vector_mean);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    vector_buffer                 vector_output;

    // Data Inputs
    vector_output = '0;

    for (int i = 0; i < size_in; i++) begin
      for (int m = 0; m < int'(length_in); m++) begin
        vector_output[i] = function_scalar_float_adder(1'b0, vector_output[i],
                                                       vector_input[matrix_index(i, m)]);  // Accumulate the next term.

        scalar_operation_int = function_scalar_power(vector_mean[i], TWO_DATA);

        vector_output[i] = function_scalar_float_adder(1'b1, vector_output[i], scalar_operation_int);
      end
    end

    for (int i = 0; i < size_in; i++) begin
      vector_output[i] = function_scalar_float_divider(vector_output[i], length_in);  // Divide by the sample count.
    end

    vector_output = function_vector_sqrt(size_in, vector_output);

    return vector_output;

  endfunction

  // Evaluate the matrix mean operation.
  function automatic matrix_buffer function_model_matrix_mean(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input tensor_buffer matrix_input);
    // Buffer the matrix results.
    matrix_buffer matrix_output;

    // Data Inputs
    matrix_output = '0;

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int m = 0; m < int'(length_in); m++) begin
          matrix_output[matrix_index(i, j)] =  // Add the next element to the partial sum.
            function_scalar_float_adder(1'b0, matrix_output[matrix_index(i, j)], matrix_input[tensor_index(i, j, m)]);
        end
      end
    end

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] =
          function_scalar_float_divider(matrix_output[matrix_index(i, j)], length_in);  // Divide by the sample count.
      end
    end

    return matrix_output;

  endfunction

  // Evaluate the matrix deviation operation.
  function automatic matrix_buffer function_model_matrix_deviation(
    input logic [CONTROL_SIZE-1:0] size_i_in,  // Extent for I.
    input logic [CONTROL_SIZE-1:0] size_j_in,  // Extent for J.
    input logic [DATA_SIZE-1:0] length_in,  // Active length.
    input tensor_buffer matrix_input,  // matrix operand.
    input matrix_buffer matrix_mean);
    // Intermediate scalar arithmetic result.
    logic         [DATA_SIZE-1:0] scalar_operation_int;
    matrix_buffer                 matrix_output;

    // Data Inputs
    matrix_output = '0;

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        for (int m = 0; m < int'(length_in); m++) begin
          matrix_output[matrix_index(i, j)] =  // Add the next element to the partial sum.
            function_scalar_float_adder(1'b0, matrix_output[matrix_index(i, j)], matrix_input[tensor_index(i, j, m)]);

          scalar_operation_int = function_scalar_power(matrix_mean[matrix_index(i, j)], TWO_DATA);

          matrix_output[matrix_index(i, j)] =
            function_scalar_float_adder(1'b1, matrix_output[matrix_index(i, j)], scalar_operation_int);
        end
      end
    end

    for (int i = 0; i < size_i_in; i++) begin
      for (int j = 0; j < size_j_in; j++) begin
        matrix_output[matrix_index(i, j)] =
          function_scalar_float_divider(matrix_output[matrix_index(i, j)], length_in);  // Divide by the sample count.
      end
    end

    matrix_output = function_matrix_sqrt(size_i_in, size_j_in, matrix_output);

    return matrix_output;

  endfunction

endpackage : model_math_verilog_pkg
