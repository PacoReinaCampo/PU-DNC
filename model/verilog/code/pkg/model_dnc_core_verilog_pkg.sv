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
//              Peripheral-DNC for MPSoC                                      //
//              Differentiable Neural Computer for MPSoC                      //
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

// Define shared DNC core declarations for the behavioral model.
package model_dnc_core_verilog_pkg;

  import model_arithmetic_verilog_pkg::*;
  import model_math_verilog_pkg::*;

  // Behavioral arithmetic for the memory and interface streams

  // Binary64 datapath for finite, normal operands. Flush subnormals to zero
  // and saturate overflow. Gate functions use 54 fractional guard bits.
  typedef logic [63:0] dnc_word;
  // Fixed-point representation of unity.
  localparam dnc_word UNIT_Q = 64'h0040000000000000;


  // Use the sign bit of the first word to select a result.
  function automatic dnc_word select_sign(input dnc_word a,  // First operand.
                                          input dnc_word negative,  // Negative branch.
                                          input dnc_word positive_value);
    return a[63] ? negative : positive_value;
  endfunction

  // Compare signs first and reverse the magnitude ordering for negative words.
  function automatic logic fp_less(input dnc_word a,  // First operand.
                                   input dnc_word b);
    if (a[63] != b[63]) return a[63];
    return a[63] ? a > b : a < b;
  endfunction

  // Extract the exponent field.
  function automatic int exponent(
  // Input word to evaluate.
                                  input dnc_word a);
    return {21'b0, a[62:52]};
  endfunction

  // Normalize bit 55 and round to nearest, ties to even.
  function automatic dnc_word pack_word(input logic sign_bit,  // Result sign.
                                        input int power,  // Biased exponent.
                                        input dnc_word value);
    // Significand and exponent for normalization.
    dnc_word mantissa;
    int      e;
    mantissa = value;
    e        = power;
    if (value == 0) return ZERO_DATA;
    if (mantissa[56]) begin
      mantissa[1] |= mantissa[0];
      mantissa >>= 1;
      e++;
    end
    // Six normalization stages instead of a chain of 55 shifts.
    for (int i = 5; i >= 0; i--) begin
      if ((mantissa >> (56 - (1 << i))) == 0) begin
        mantissa <<= (1 << i);
        e -= (1 << i);
      end
    end
    if (mantissa[2] && (mantissa[3] || |mantissa[1:0])) begin
      mantissa += 8;
      if (mantissa[56]) e++;
    end
    if (e < 1) return ZERO_DATA;
    if (e > 2046) return {sign_bit, 63'h7fefffffffffffff};
    return {sign_bit, e[10:0], mantissa[54:3]};
  endfunction

  // Recover the significand bits.
  function automatic logic [52:0] fraction(
  // Input word to evaluate.
                                           input dnc_word a);
    return {1'b1, a[51:0]};
  endfunction

  // Align the significands before combining the signed operands.
  function automatic dnc_word fp_add(input dnc_word a,  // First operand.
                                     input dnc_word b);
    // High and low words for the arithmetic operation.
    dnc_word hi;
    dnc_word lo;
    dnc_word x;
    dnc_word y;
    int      distance;
    hi = a[62:0] >= b[62:0] ? a : b;
    lo = a[62:0] >= b[62:0] ? b : a;
    if (exponent(hi) == 0) return ZERO_DATA;
    distance = exponent(hi) - exponent(lo);
    if (exponent(lo) == 0 || distance > 55) return hi;
    x = {8'b0, fraction(hi), 3'b0};
    y = {8'b0, fraction(lo), 3'b0};
    if (((y >> distance) << distance) != y) y = (y >> distance) | 1;
    else y >>= distance;
    return pack_word(hi[63], exponent(hi), hi[63] == lo[63] ? x + y : x - y);
  endfunction

  // Reverse the sign of the second operand before addition.
  function automatic dnc_word fp_sub(input dnc_word a,  // First operand.
                                     input dnc_word b);
    return fp_add(a, {~b[63], b[62:0]});
  endfunction

  // Multiply the significands and combine their exponents.
  function automatic dnc_word fp_mul(input dnc_word a,  // First operand.
                                     input dnc_word b);
    // Product and normalization workspace.
    logic    [105:0] product;
    dnc_word         m;
    if (exponent(a) == 0 || exponent(b) == 0) return ZERO_DATA;
    product = fraction(a) * fraction(b);
    m       = {7'b0, product[105:49]};
    if (|product[48:0]) m[0] = 1;
    return pack_word(a[63] ^ b[63], exponent(a) + exponent(b) - 1023, m);
  endfunction

  // A zero norm contributes zero similarity.
  function automatic dnc_word fp_div(input dnc_word a,  // First operand.
                                     input dnc_word b);
    // Remainder, divisor and quotient for iterative division.
    dnc_word rem_q;
    dnc_word divisor;
    dnc_word quotient;
    if (exponent(a) == 0 || exponent(b) == 0) return ZERO_DATA;
    rem_q    = {11'b0, fraction(a)};
    divisor  = {11'b0, fraction(b)};
    quotient = 0;
    for (int i = 55; i >= 0; i--) begin
      if (rem_q >= divisor) begin
        quotient[i] = 1;
        rem_q -= divisor;
      end
      rem_q <<= 1;
    end
    if (rem_q != 0) quotient[0] = 1;
    return pack_word(a[63] ^ b[63], exponent(a) - exponent(b) + 1023, quotient);
  endfunction

  // Evaluate the floating-point square root.
  function automatic dnc_word fp_sqrt(
  // Input word to evaluate.
                                      input dnc_word a);
    // Radicand and partial square root.
    logic    [111:0] radicand;
    dnc_word         rem_q;
    dnc_word         root;
    dnc_word         trial;
    if (exponent(a) == 0 || a[63]) return ZERO_DATA;
    radicand = {1'b0, fraction(a), 58'b0};
    if (!a[52]) radicand <<= 1;
    root  = 0;
    rem_q = 0;
    for (int i = 55; i >= 0; i--) begin
      rem_q = {rem_q[61:0], radicand[2*i+:2]};
      trial = (root << 2) + 1;
      root <<= 1;
      if (rem_q >= trial) begin
        rem_q -= trial;
        root[0] = 1;
      end
    end
    if (rem_q != 0) root[0] = 1;
    return pack_word(0, (exponent(a) + 1023) / 2, root);
  endfunction

  // -ln(1 - 2**(-i)) in Q10.54. Each rotation uses one shift and subtraction.
  function automatic dnc_word step_q(
  // Table entry index.
                                     input int i);
    case (i)
      1:       return 64'h002c5c85fdf473de;
      2:       return 64'h001269621134db92;
      3:       return 64'h00088bc74113f23e;
      4:       return 64'h000421662d678e82;
      5:       return 64'h0002082bb13ce888;
      6:       return 64'h0001020565893584;
      7:       return 64'h00008080abac46f4;
      8:       return 64'h000040201565622d;
      9:       return 64'h0000200802abab11;
      10:      return 64'h0000100200556559;
      11:      return 64'h00000800800aabab;
      12:      return 64'h0000040020015565;
      13:      return 64'h0000020008002aac;
      14:      return 64'h0000010002000555;
      15:      return 64'h00000080008000ab;
      16:      return 64'h0000004000200015;
      17:      return 64'h0000002000080003;
      18:      return 64'h0000001000020000;
      19:      return 64'h0000000800008000;
      20:      return 64'h0000000400002000;
      21:      return 64'h0000000200000800;
      22:      return 64'h0000000100000200;
      23:      return 64'h0000000080000080;
      24:      return 64'h0000000040000020;
      25:      return 64'h0000000020000008;
      26:      return 64'h0000000010000002;
      27:      return 64'h0000000008000000;
      28:      return 64'h0000000004000000;
      29:      return 64'h0000000002000000;
      30:      return 64'h0000000001000000;
      31:      return 64'h0000000000800000;
      32:      return 64'h0000000000400000;
      33:      return 64'h0000000000200000;
      34:      return 64'h0000000000100000;
      35:      return 64'h0000000000080000;
      36:      return 64'h0000000000040000;
      37:      return 64'h0000000000020000;
      38:      return 64'h0000000000010000;
      39:      return 64'h0000000000008000;
      40:      return 64'h0000000000004000;
      41:      return 64'h0000000000002000;
      42:      return 64'h0000000000001000;
      43:      return 64'h0000000000000800;
      44:      return 64'h0000000000000400;
      45:      return 64'h0000000000000200;
      46:      return 64'h0000000000000100;
      47:      return 64'h0000000000000080;
      48:      return 64'h0000000000000040;
      49:      return 64'h0000000000000020;
      50:      return 64'h0000000000000010;
      51:      return 64'h0000000000000008;
      52:      return 64'h0000000000000004;
      53:      return 64'h0000000000000002;
      54:      return 64'h0000000000000001;
      default: return 0;
    endcase
  endfunction

  // Compute the fixed-point decay factor.
  function automatic dnc_word decay_q(
  // Input word to evaluate.
                                      input dnc_word a);
    // Residual and accumulated approximation.
    dnc_word residual;
    dnc_word result;
    if (exponent(a) >= 1029) begin
      residual = 0;
      result   = 0;
    end else begin
      residual = {4'b0, fraction(a), 7'b0} >> (1028 - exponent(a));
      result   = UNIT_Q;
    end
    for (int i = 6; i >= 0; i--) begin
      if (residual >= (step_q(1) << i)) begin
        residual -= step_q(1) << i;
        result >>= (1 << i);
      end
    end
    for (int i = 2; i <= 54; i++) begin
      for (int j = 0; j < 2; j++) begin
        if (residual >= step_q(i)) begin
          residual -= step_q(i);
          result -= result >> i;
        end
      end
    end
    return result;
  endfunction

  // Evaluate the exponential decay factor.
  function automatic dnc_word exp_negative(
  // Input word to evaluate.
                                           input dnc_word a);
    return pack_word(0, 1024, decay_q(a));
  endfunction

  // Evaluate the logistic activation.
  function automatic dnc_word logistic(
  // Input word to evaluate.
                                       input dnc_word a);
    // Decay factor used in the activation.
    dnc_word decay;
    decay = exp_negative(a);
    return fp_div(a[63] ? decay : ONE_DATA, fp_add(ONE_DATA, decay));
  endfunction

  // Evaluate the hyperbolic tangent activation.
  function automatic dnc_word fp_tanh(
  // Input word to evaluate.
                                      input dnc_word a);
    return fp_sub(fp_mul(TWO_DATA, logistic(fp_add(a, a))), ONE_DATA);
  endfunction

  // Compute the oneplus activation.
  function automatic dnc_word oneplus(
  // Input word to evaluate.
                                      input dnc_word a);
    // Residual and accumulated approximation.
    dnc_word residual;
    dnc_word result;
    dnc_word trial;
    dnc_word base;
    base     = a[63] ? ONE_DATA : fp_add(ONE_DATA, a);
    residual = UNIT_Q + decay_q(a);
    result   = 0;
    for (int i = 1; i <= 54; i++) begin
      for (int j = 0; j < 2; j++) begin
        trial = residual - (residual >> i);
        if (trial >= UNIT_Q) begin
          residual = trial;
          result += step_q(i);
        end
      end
    end
    return fp_add(base, pack_word(0, 1024, result));
  endfunction

endpackage : model_dnc_core_verilog_pkg

// NTM compatibility API. Packed indices follow the arithmetic package.
// Define shared ntm core declarations for the behavioral model.
package model_ntm_core_verilog_pkg;

  // Types

  import model_arithmetic_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  // Constants

  // Data and control widths in bits.
  parameter DATA_SIZE = 64;
  parameter CONTROL_SIZE = 4;

  // Zero control configuration.
  parameter ZERO_CONTROL = 0;
  parameter ONE_CONTROL = 1;
  parameter TWO_CONTROL = 2;
  parameter THREE_CONTROL = 3;

  // Zero data configuration.
  parameter ZERO_DATA = 0.0;
  parameter ONE_DATA = 1.0;
  parameter TWO_DATA = 2.0;
  parameter THREE_DATA = 3.0;

  // Length in configuration.
  parameter LENGTH_IN = 0.001;

  // Functions


  // Storage layout for NTM v elements.
  typedef logic [2*CONTROL_SIZE*CONTROL_SIZE-1:0][63:0] ntm_v_buffer;
  // Storage layout for NTM d elements.
  typedef logic [CONTROL_SIZE*CONTROL_SIZE*(2*CONTROL_SIZE+3)-1:0][63:0] ntm_d_buffer;

  // Convert the dimension to an array bound.
  function automatic int dimension(
  // Encoded input value.
                                   input logic [CONTROL_SIZE-1:0] value);
    if (value > CONTROL_SIZE) $fatal(1, "NTM buffer dimension exceeded");
    return int'(value);
  endfunction

  // Raise positive weights to gamma only when gamma exceeds one.
  function automatic dnc_word sharpen(input dnc_word value,  // Base value.
                                      input dnc_word gamma);
    if (!fp_less(64'b0, value)) return 64'b0;
    if (!fp_less(64'h3ff0000000000000, gamma)) return value;
    return $realtobits($bitstoreal(value) ** $bitstoreal(gamma));
  endfunction

  // Form one weighted sum over memory rows per head and word position.
  function automatic matrix_buffer function_model_reading(input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
                                                          input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
                                                          input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
                                                          input matrix_buffer matrix_w_input,  // W matrix operand.
                                                          input matrix_buffer matrix_m_input);
    // Local result storage.
    matrix_buffer result;
    result = '0;
    for (int i = 0; i < dimension(size_r_in); i++) begin
      for (int k = 0; k < dimension(size_w_in); k++) begin
        for (int j = 0; j < dimension(size_n_in); j++) begin
          result[matrix_index(i, k)] =
            fp_add(result[matrix_index(i, k)], fp_mul(matrix_w_input[matrix_index(i, j)],
                                                      matrix_m_input[matrix_index(j, k)]));  // Weight the memory value.
        end
      end
    end
    return result;
  endfunction

  // Accumulate each head's weighted contribution into the memory matrix.
  function automatic matrix_buffer function_model_writing(input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
                                                          input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
                                                          input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
                                                          input matrix_buffer matrix_m_input,  // M matrix operand.
                                                          input vector_buffer vector_a_input,  // A vector operand.
                                                          input matrix_buffer matrix_w_input);
    // Local result storage.
    matrix_buffer result;
    result = '0;
    result = matrix_m_input;
    for (int j = 0; j < dimension(size_n_in); j++) begin
      for (int k = 0; k < dimension(size_w_in); k++) begin
        for (int i = 0; i < dimension(size_r_in); i++) begin
          result[matrix_index(j, k)] =
            fp_add(result[matrix_index(j, k)],
                   fp_mul(matrix_w_input[matrix_index(i, j)], vector_a_input[k]));  // Accumulate the weighted update.
        end
      end
    end
    return result;
  endfunction

  // Attenuate each memory element by the erase factors of all heads.
  function automatic matrix_buffer function_model_erasing(input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
                                                          input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
                                                          input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
                                                          input matrix_buffer matrix_m_input,  // M matrix operand.
                                                          input vector_buffer vector_e_input,  // E vector operand.
                                                          input matrix_buffer matrix_w_input);
    // Local result storage.
    matrix_buffer result;
    result = '0;
    result = matrix_m_input;
    for (int j = 0; j < dimension(size_n_in); j++) begin
      for (int k = 0; k < dimension(size_w_in); k++) begin
        for (int i = 0; i < dimension(size_r_in); i++) begin
          result[matrix_index(
            j, k
          )] = fp_mul(
            result[matrix_index(
              j, k
            )],
            fp_sub(
              64'h3ff0000000000000, fp_mul(matrix_w_input[matrix_index(i, j)], vector_e_input[k]))
          );
        end
      end
    end
    return result;
  endfunction

  // Evaluate the vector content based addressing operation.
  function automatic vector_buffer function_model_vector_content_based_addressing(
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input vector_buffer vector_k_input,  // K vector operand.
    input dnc_word scalar_beta_input,  // BETA scalar operand.
    input matrix_buffer matrix_m_input);
    // Local result storage.
    vector_buffer result;
    dnc_word      norm_key;
    dnc_word      norm_row;
    dnc_word      dot;
    dnc_word      peak;
    dnc_word      total;
    result   = '0;
    norm_key = '0;
    norm_row = '0;
    dot      = '0;
    peak     = '0;
    total    = '0;
    for (int k = 0; k < dimension(size_w_in); k++) begin
      norm_key = fp_add(norm_key, fp_mul(vector_k_input[k], vector_k_input[k]));
    end
    for (int j = 0; j < dimension(size_n_in); j++) begin
      norm_row = 64'b0;
      dot      = 64'b0;
      for (int k = 0; k < dimension(size_w_in); k++) begin
        norm_row = fp_add(norm_row, fp_mul(matrix_m_input[matrix_index(j, k)], matrix_m_input[matrix_index(j, k)]));
        dot      = fp_add(dot, fp_mul(vector_k_input[k], matrix_m_input[matrix_index(j, k)]));
      end
      result[j] = fp_mul(scalar_beta_input, fp_div(dot, fp_mul(fp_sqrt(norm_key), fp_sqrt(norm_row))))
        ;  // Scale the normalized dot product.
      if (j == 0 || fp_less(peak, result[j])) begin
        peak = result[j];
      end
    end
    for (int j = 0; j < dimension(size_n_in); j++) begin
      result[j] = exp_negative(fp_sub(peak, result[j]));  // Subtract the peak before exponentiation.
      total     = fp_add(total, result[j]);
    end
    for (int j = 0; j < dimension(size_n_in); j++) begin
      result[j] = fp_div(result[j], total);  // Normalize by the sum of weights.
    end
    return result;
  endfunction

  // Evaluate the matrix content based addressing operation.
  function automatic matrix_buffer function_model_matrix_content_based_addressing(
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input matrix_buffer matrix_k_input,  // K matrix operand.
    input vector_buffer vector_beta_input,  // BETA vector operand.
    input matrix_buffer matrix_m_input);
    // Local result storage.
    matrix_buffer result;
    vector_buffer query;
    vector_buffer weights;
    result  = '0;
    query   = '0;
    weights = '0;
    for (int i = 0; i < dimension(size_r_in); i++) begin
      for (int k = 0; k < dimension(size_w_in); k++) begin
        query[k] = matrix_k_input[matrix_index(i, k)];
      end
      weights = function_model_vector_content_based_addressing(size_n_in, size_w_in, query, vector_beta_input[i],
                                                               matrix_m_input);
      for (int j = 0; j < dimension(size_n_in); j++) begin
        result[matrix_index(i, j)] = weights[j];
      end
    end
    return result;
  endfunction

  // Evaluate the addressing operation.
  function automatic matrix_buffer function_model_addressing(
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input matrix_buffer matrix_k_input,  // K matrix operand.
    input vector_buffer vector_beta_input,  // BETA vector operand.
    input vector_buffer vector_g_input,  // G vector operand.
    input matrix_buffer matrix_s_input,  // S matrix operand.
    input vector_buffer vector_gamma_input,  // GAMMA vector operand.
    input matrix_buffer matrix_m_input,  // M matrix operand.
    input matrix_buffer matrix_w_input);
    // Local result storage.
    matrix_buffer result;
    matrix_buffer content;
    vector_buffer mixed;
    dnc_word      total;
    result = '0;
    content = '0;
    mixed = '0;
    total = '0;
    content = function_model_matrix_content_based_addressing(size_r_in, size_n_in, size_w_in, matrix_k_input,
                                                             vector_beta_input, matrix_m_input);
    for (int i = 0; i < dimension(size_r_in); i++) begin
      for (int j = 0; j < dimension(size_n_in); j++) begin
        mixed[j] = fp_add(
          fp_mul(
            vector_g_input[i], content[matrix_index(i, j)]
          ),
          fp_mul(
            fp_sub(64'h3ff0000000000000, vector_g_input[i]), matrix_w_input[matrix_index(i, j)])
        );
      end
      total = 64'b0;
      for (int j = 0; j < dimension(size_n_in); j++) begin
        for (int p = 0; p < dimension(size_n_in); p++) begin
          result[matrix_index(
            i, j
          )] = fp_add(
            result[matrix_index(
              i, j
            )],
            fp_mul(
              mixed[p], matrix_s_input[matrix_index(i, (j+dimension(size_n_in)-p)%dimension(size_n_in))])
          );
        end
        result[matrix_index(i, j)] = sharpen(result[matrix_index(i, j)], vector_gamma_input[i]);
        total                      = fp_add(total, result[matrix_index(i, j)]);
      end
      for (int j = 0; j < dimension(size_n_in); j++) begin
        result[matrix_index(i, j)] = fp_div(result[matrix_index(i, j)], total);
      end
    end
    return result;
  endfunction

  // Project the controller state onto the interface vector.
  function automatic vector_buffer function_model_interface_vector(
    input logic [CONTROL_SIZE-1:0] size_s_in,  // Extent for S.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input matrix_buffer matrix_u_input,  // U matrix operand.
    input vector_buffer vector_h_input);
    vector_buffer result;
    result = '0;
    for (int j = 0; j < dimension(size_s_in); j++) begin
      for (int l = 0; l < dimension(size_l_in); l++) begin
        result[j] = fp_add(result[j], fp_mul(matrix_u_input[matrix_index(j, l)], vector_h_input[l]));
      end
    end
    return result;
  endfunction

  // Project the controller state onto each head's interface fields.
  function automatic matrix_buffer function_model_interface_matrix(
    input logic [CONTROL_SIZE-1:0] size_m_in,  // Extent for M.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input tensor_buffer tensor_u_input,  // U tensor operand.
    input vector_buffer vector_h_input);
    matrix_buffer result;
    result = '0;
    for (int i = 0; i < dimension(size_r_in); i++) begin
      for (int j = 0; j < dimension(size_m_in); j++) begin
        for (int l = 0; l < dimension(size_l_in); l++) begin
          result[matrix_index(i, j)] =
            fp_add(result[matrix_index(i, j)], fp_mul(tensor_u_input[tensor_index(i, j, l)], vector_h_input[l]));
        end
      end
    end
    return result;
  endfunction

  // Combine read-head projections with the controller state contribution.
  function automatic vector_buffer function_model_output_vector(
    input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input tensor_buffer tensor_p_input,  // P tensor operand.
    input matrix_buffer matrix_r_input,  // R matrix operand.
    input matrix_buffer matrix_q_input,  // Q matrix operand.
    input vector_buffer vector_h_input);
    vector_buffer result;
    result = '0;
    for (int y = 0; y < dimension(size_y_in); y++) begin
      for (int i = 0; i < dimension(size_r_in); i++) begin
        for (int k = 0; k < dimension(size_w_in); k++) begin
          result[y] =
            fp_add(result[y], fp_mul(tensor_p_input[tensor_index(i, y, k)], matrix_r_input[matrix_index(i, k)]));
        end
      end
      for (int l = 0; l < dimension(size_l_in); l++) begin
        result[y] = fp_add(result[y],
                           fp_mul(matrix_q_input[matrix_index(y, l)], vector_h_input[l]));  // Project the hidden state.
      end
    end
    return result;
  endfunction

  // Evaluate the top extended operation.
  function automatic vector_buffer function_model_top_extended(
    input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
    input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
    input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
    input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
    input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
    input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
    input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
    input matrix_buffer matrix_w_input,  // W matrix operand.
    input tensor_buffer tensor_k_input,  // K tensor operand.
    input matrix_buffer matrix_u_input,  // U matrix operand.
    input ntm_v_buffer matrix_v_input,  // V matrix operand.
    input ntm_d_buffer tensor_d_input,  // D tensor operand.
    input vector_buffer vector_b_input,  // B vector operand.
    input vector_buffer vector_x_input,  // X vector operand.
    input tensor_buffer tensor_p_input,  // P tensor operand.
    input matrix_buffer matrix_q_input);
    // Interface, control and memory buffers.
    logic         [CONTROL_SIZE*(2*CONTROL_SIZE+3)-1:0][63:0] rho;
    ntm_v_buffer                                              xi;
    matrix_buffer                                             mem;
    matrix_buffer                                             weights;
    matrix_buffer                                             reads;
    matrix_buffer                                             keys;
    matrix_buffer                                             shifts;
    vector_buffer                                             hidden;
    vector_buffer                                             previous;
    vector_buffer                                             erase_vec;
    vector_buffer                                             add_vec;
    vector_buffer                                             beta;
    vector_buffer                                             gate;
    vector_buffer                                             gamma;
    dnc_word                                                  acc;
    dnc_word                                                  peak;
    dnc_word                                                  total;
    rho       = '0;
    xi        = '0;
    mem       = '0;
    weights   = '0;
    reads     = '0;
    keys      = '0;
    shifts    = '0;
    hidden    = '0;
    previous  = '0;
    erase_vec = '0;
    add_vec   = '0;
    beta      = '0;
    gate      = '0;
    gamma     = '0;
    acc       = '0;
    peak      = '0;
    total     = '0;
    // Each step uses the previous hidden vector and the same external input.
    for (int t = 0; t < int'(size_t_in); t++) begin
      previous = hidden;
      for (int j = 0; j < 2 * dimension(size_w_in); j++) begin
        acc = 64'b0;
        for (int l = 0; l < dimension(size_l_in); l++) begin
          acc = fp_add(acc, fp_mul(matrix_v_input[l*(2*CONTROL_SIZE)+j], previous[l]));
        end
        xi[0*(2*CONTROL_SIZE)+j] = acc;
      end
      for (int k = 0; k < dimension(size_w_in); k++) begin
        add_vec[k]   = xi[0*(2*CONTROL_SIZE)+k];
        erase_vec[k] = logistic(xi[0*(2*CONTROL_SIZE)+dimension(size_w_in)+k]);
      end
      for (int i = 0; i < dimension(size_r_in); i++) begin
        // Gamma, shift logits, interpolation, strength and key.
        for (int j = 0; j < dimension(size_n_in) + dimension(size_w_in) + 3; j++) begin
          acc = 64'b0;
          for (int l = 0; l < dimension(size_l_in); l++) begin
            acc = fp_add(acc, fp_mul(tensor_d_input[matrix_index(i, l)*(2*CONTROL_SIZE+3)+j], previous[l]));
          end
          rho[i*(2*CONTROL_SIZE+3)+j] = acc;
        end
        gamma[i] = oneplus(rho[i*(2*CONTROL_SIZE+3)+0]);
        gate[i]  = logistic(rho[i*(2*CONTROL_SIZE+3)+dimension(size_n_in)+1]);
        beta[i]  = oneplus(rho[i*(2*CONTROL_SIZE+3)+dimension(size_n_in)+2]);
        for (int k = 0; k < dimension(size_w_in); k++) begin
          keys[matrix_index(i, k)] = rho[i*(2*CONTROL_SIZE+3)+dimension(size_n_in)+3+k];
        end
        peak  = rho[i*(2*CONTROL_SIZE+3)+1];
        total = 64'b0;
        for (int j = 0; j < dimension(size_n_in); j++) begin
          if (fp_less(peak, rho[i*(2*CONTROL_SIZE+3)+j+1])) begin
            peak = rho[i*(2*CONTROL_SIZE+3)+j+1];
          end
        end
        for (int j = 0; j < dimension(size_n_in); j++) begin
          shifts[matrix_index(i, j)] =
            exp_negative(fp_sub(peak, rho[i*(2*CONTROL_SIZE+3)+j+1]));  // Compute the stabilized exponential.
          total = fp_add(total, shifts[matrix_index(i, j)]);
        end
        for (int j = 0; j < dimension(size_n_in); j++) begin
          shifts[matrix_index(i, j)] = fp_div(shifts[matrix_index(i, j)], total);  // Normalize by the sum of weights.
        end
      end
      mem = function_model_erasing(size_r_in, size_n_in, size_w_in, mem, erase_vec, weights);
      mem = function_model_writing(size_r_in, size_n_in, size_w_in, mem, add_vec, weights);
      reads = function_model_reading(size_r_in, size_n_in, size_w_in, weights, mem);
      weights =
        function_model_addressing(size_r_in, size_n_in, size_w_in, keys, beta, gate, shifts, gamma, mem, weights);
      for (int l = 0; l < dimension(size_l_in); l++) begin
        acc = vector_b_input[l];
        for (int x = 0; x < dimension(size_x_in); x++) begin
          acc = fp_add(acc, fp_mul(matrix_w_input[matrix_index(l, x)], vector_x_input[x]));
        end
        for (int i = 0; i < dimension(size_r_in); i++) begin
          for (int k = 0; k < dimension(size_w_in); k++) begin
            acc = fp_add(acc, fp_mul(tensor_k_input[tensor_index(i, l, k)], reads[matrix_index(i, k)]));
          end
          for (int j = 0; j < dimension(size_n_in) + dimension(size_w_in) + 3; j++) begin
            acc =
              fp_add(acc, fp_mul(tensor_d_input[matrix_index(i, l)*(2*CONTROL_SIZE+3)+j], rho[i*(2*CONTROL_SIZE+3)+j]));
          end
        end
        for (int j = 0; j < 2 * dimension(size_w_in); j++) begin
          acc = fp_add(acc, fp_mul(matrix_v_input[l*(2*CONTROL_SIZE)+j], xi[0*(2*CONTROL_SIZE)+j]));
        end
        for (int p = 0; p < dimension(size_l_in); p++) begin
          acc = fp_add(acc, fp_mul(matrix_u_input[matrix_index(l, p)], previous[p]));
        end
        hidden[l] = logistic(acc);
      end
    end
    return function_model_output_vector(
      size_y_in, size_l_in, size_w_in, size_r_in, tensor_p_input, reads, matrix_q_input, hidden
    );
  endfunction

  // Expand the coefficient buffers with zero padding for the extended controller.
  function automatic vector_buffer function_model_top(input logic [CONTROL_SIZE-1:0] size_t_in,  // Extent for T.
                                                      input logic [CONTROL_SIZE-1:0] size_x_in,  // Extent for X.
                                                      input logic [CONTROL_SIZE-1:0] size_y_in,  // Extent for Y.
                                                      input logic [CONTROL_SIZE-1:0] size_n_in,  // Extent for N.
                                                      input logic [CONTROL_SIZE-1:0] size_w_in,  // Extent for W.
                                                      input logic [CONTROL_SIZE-1:0] size_l_in,  // Extent for L.
                                                      input logic [CONTROL_SIZE-1:0] size_r_in,  // Extent for R.
                                                      input matrix_buffer matrix_w_input,  // W matrix operand.
                                                      input tensor_buffer tensor_k_input,  // K tensor operand.
                                                      input matrix_buffer matrix_u_input,  // U matrix operand.
                                                      input matrix_buffer matrix_v_input,  // V matrix operand.
                                                      input tensor_buffer tensor_d_input,  // D tensor operand.
                                                      input vector_buffer vector_b_input,  // B vector operand.
                                                      input vector_buffer vector_x_input,  // X vector operand.
                                                      input tensor_buffer tensor_p_input,  // P tensor operand.
                                                      input matrix_buffer matrix_q_input);
    // Coefficients for the projection terms.
    ntm_v_buffer coeff_v;
    ntm_d_buffer coeff_d;
    coeff_v = '0;
    coeff_d = '0;
    // Legacy arrays have only four columns. Unspecified coefficients are zero.
    for (int l = 0; l < dimension(size_l_in); l++) begin
      for (int j = 0; j < CONTROL_SIZE; j++) begin
        coeff_v[l*(2*CONTROL_SIZE)+j] = matrix_v_input[matrix_index(l, j)];
        for (int i = 0; i < dimension(size_r_in); i++) begin
          coeff_d[matrix_index(i, l)*(2*CONTROL_SIZE+3)+j] = tensor_d_input[tensor_index(i, l, j)];
        end
      end
    end
    return function_model_top_extended(
      size_t_in,
      size_x_in,
      size_y_in,
      size_n_in,
      size_w_in,
      size_l_in,
      size_r_in,
      matrix_w_input,
      tensor_k_input,
      matrix_u_input,
      coeff_v,
      coeff_d,
      vector_b_input,
      vector_x_input,
      tensor_p_input,
      matrix_q_input
    );
  endfunction

endpackage : model_ntm_core_verilog_pkg
