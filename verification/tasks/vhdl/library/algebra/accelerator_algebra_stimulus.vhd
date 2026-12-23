--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2020-2021 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------
-- Author(s):
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_math_vhdl_pkg.all;
  use work.accelerator_algebra_pkg.all;

-- Sequence algebra inputs and observe completion under the selected test controls.

entity accelerator_algebra_stimulus is
  generic (
    -- SYSTEM-SIZE
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 4;

    X : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- x in 0 to X-1
    Y : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- y in 0 to Y-1
    N : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- j in 0 to N-1
    W : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- k in 0 to W-1
    L : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- l in 0 to L-1
    R : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE))  -- i in 0 to R-1
  );
  port (
    -- Clock and reset for the test fixture.
    clk : out   std_logic;
    rst : out   std_logic;

    -- DOT PRODUCT
    -- Launch and completion handshake for dot product.
    dot_product_start : out   std_logic;
    dot_product_ready : in    std_logic;

    -- Qualify input transfers for the dot product path.
    dot_product_data_a_in_enable : out   std_logic;
    dot_product_data_b_in_enable : out   std_logic;

    -- Qualify output transfers for the dot product path.
    dot_product_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for dot product.
    dot_product_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    dot_product_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    dot_product_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    dot_product_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- VECTOR CONVOLUTION
    -- Launch and completion handshake for vector convolution.
    vector_convolution_start : out   std_logic;
    vector_convolution_ready : in    std_logic;

    -- Qualify input transfers for the vector convolution path.
    vector_convolution_data_a_in_enable : out   std_logic;
    vector_convolution_data_b_in_enable : out   std_logic;

    -- Qualify stream transfers for the vector convolution path.
    vector_convolution_data_enable : in    std_logic;

    -- Qualify output transfers for the vector convolution path.
    vector_convolution_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for vector convolution.
    vector_convolution_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_convolution_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_convolution_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_convolution_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- VECTOR COSINE_SIMILARITY
    -- Launch and completion handshake for vector cosine similarity.
    vector_cosine_similarity_start : out   std_logic;
    vector_cosine_similarity_ready : in    std_logic;

    -- Qualify input transfers for the vector cosine similarity path.
    vector_cosine_similarity_data_a_in_enable : out   std_logic;
    vector_cosine_similarity_data_b_in_enable : out   std_logic;

    -- Qualify output transfers for the vector cosine similarity path.
    vector_cosine_similarity_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for vector cosine similarity.
    vector_cosine_similarity_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_cosine_similarity_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_cosine_similarity_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_cosine_similarity_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- VECTOR MULTIPLICATION
    -- Launch and completion handshake for vector multiplication.
    vector_multiplication_start : out   std_logic;
    vector_multiplication_ready : in    std_logic;

    -- Qualify input transfers for the vector multiplication path.
    vector_multiplication_data_in_length_enable : out   std_logic;
    vector_multiplication_data_in_enable        : out   std_logic;

    -- Qualify stream transfers for the vector multiplication path.
    vector_multiplication_data_length_enable : in    std_logic;
    vector_multiplication_data_enable        : in    std_logic;

    -- Qualify output transfers for the vector multiplication path.
    vector_multiplication_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for vector multiplication.
    vector_multiplication_size_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_multiplication_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_multiplication_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_multiplication_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- VECTOR SUMMATION
    -- Launch and completion handshake for vector summation.
    vector_summation_start : out   std_logic;
    vector_summation_ready : in    std_logic;

    -- Qualify input transfers for the vector summation path.
    vector_summation_data_in_length_enable : out   std_logic;
    vector_summation_data_in_enable        : out   std_logic;

    -- Qualify stream transfers for the vector summation path.
    vector_summation_data_length_enable : in    std_logic;
    vector_summation_data_enable        : in    std_logic;

    -- Qualify output transfers for the vector summation path.
    vector_summation_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for vector summation.
    vector_summation_size_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_summation_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_summation_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_summation_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- VECTOR MODULE
    -- Launch and completion handshake for vector module.
    vector_module_start : out   std_logic;
    vector_module_ready : in    std_logic;

    -- Qualify input transfers for the vector module path.
    vector_module_data_in_enable : out   std_logic;

    -- Qualify stream transfers for the vector module path.
    vector_module_data_enable : in    std_logic;

    -- Qualify output transfers for the vector module path.
    vector_module_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for vector module.
    vector_module_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    vector_module_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    vector_module_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX CONVOLUTION
    -- Launch and completion handshake for matrix convolution.
    matrix_convolution_start : out   std_logic;
    matrix_convolution_ready : in    std_logic;

    -- Qualify input transfers for the matrix convolution path.
    matrix_convolution_data_a_in_i_enable : out   std_logic;
    matrix_convolution_data_a_in_j_enable : out   std_logic;
    matrix_convolution_data_b_in_i_enable : out   std_logic;
    matrix_convolution_data_b_in_j_enable : out   std_logic;

    -- Qualify stream transfers for the matrix convolution path.
    matrix_convolution_data_i_enable : in    std_logic;
    matrix_convolution_data_j_enable : in    std_logic;

    -- Qualify output transfers for the matrix convolution path.
    matrix_convolution_data_out_i_enable : in    std_logic;
    matrix_convolution_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix convolution.
    matrix_convolution_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_convolution_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_convolution_size_b_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_convolution_size_b_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_convolution_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_convolution_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_convolution_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX VECTOR CONVOLUTION
    -- Launch and completion handshake for matrix vector convolution.
    matrix_vector_convolution_start : out   std_logic;
    matrix_vector_convolution_ready : in    std_logic;

    -- Qualify input transfers for the matrix vector convolution path.
    matrix_vector_convolution_data_a_in_i_enable : out   std_logic;
    matrix_vector_convolution_data_a_in_j_enable : out   std_logic;
    matrix_vector_convolution_data_b_in_enable   : out   std_logic;

    -- Qualify stream transfers for the matrix vector convolution path.
    matrix_vector_convolution_data_i_enable : in    std_logic;
    matrix_vector_convolution_data_j_enable : in    std_logic;

    -- Qualify output transfers for the matrix vector convolution path.
    matrix_vector_convolution_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix vector convolution.
    matrix_vector_convolution_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_vector_convolution_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_vector_convolution_size_b_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_vector_convolution_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_vector_convolution_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_vector_convolution_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX INVERSE
    -- Launch and completion handshake for matrix inverse.
    matrix_inverse_start : out   std_logic;
    matrix_inverse_ready : in    std_logic;

    -- Qualify input transfers for the matrix inverse path.
    matrix_inverse_data_in_i_enable : out   std_logic;
    matrix_inverse_data_in_j_enable : out   std_logic;

    -- Qualify stream transfers for the matrix inverse path.
    matrix_inverse_data_i_enable : in    std_logic;
    matrix_inverse_data_j_enable : in    std_logic;

    -- Qualify output transfers for the matrix inverse path.
    matrix_inverse_data_out_i_enable : in    std_logic;
    matrix_inverse_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix inverse.
    matrix_inverse_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_inverse_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_inverse_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_inverse_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX MULTIPLICATION
    -- Launch and completion handshake for matrix multiplication.
    matrix_multiplication_start : out   std_logic;
    matrix_multiplication_ready : in    std_logic;

    -- Qualify input transfers for the matrix multiplication path.
    matrix_multiplication_data_in_length_enable : out   std_logic;
    matrix_multiplication_data_in_i_enable      : out   std_logic;
    matrix_multiplication_data_in_j_enable      : out   std_logic;

    -- Qualify stream transfers for the matrix multiplication path.
    matrix_multiplication_data_length_enable : in    std_logic;
    matrix_multiplication_data_i_enable      : in    std_logic;
    matrix_multiplication_data_j_enable      : in    std_logic;

    -- Qualify output transfers for the matrix multiplication path.
    matrix_multiplication_data_out_i_enable : in    std_logic;
    matrix_multiplication_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix multiplication.
    matrix_multiplication_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_multiplication_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_multiplication_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_multiplication_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_multiplication_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX PRODUCT
    -- Launch and completion handshake for matrix product.
    matrix_product_start : out   std_logic;
    matrix_product_ready : in    std_logic;

    -- Qualify input transfers for the matrix product path.
    matrix_product_data_a_in_i_enable : out   std_logic;
    matrix_product_data_a_in_j_enable : out   std_logic;
    matrix_product_data_b_in_i_enable : out   std_logic;
    matrix_product_data_b_in_j_enable : out   std_logic;

    -- Qualify stream transfers for the matrix product path.
    matrix_product_data_i_enable : in    std_logic;
    matrix_product_data_j_enable : in    std_logic;

    -- Qualify output transfers for the matrix product path.
    matrix_product_data_out_i_enable : in    std_logic;
    matrix_product_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix product.
    matrix_product_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_product_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_product_size_b_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_product_size_b_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_product_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_product_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_product_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX VECTOR PRODUCT
    -- Launch and completion handshake for matrix vector product.
    matrix_vector_product_start : out   std_logic;
    matrix_vector_product_ready : in    std_logic;

    -- Qualify input transfers for the matrix vector product path.
    matrix_vector_product_data_a_in_i_enable : out   std_logic;
    matrix_vector_product_data_a_in_j_enable : out   std_logic;
    matrix_vector_product_data_b_in_enable   : out   std_logic;

    -- Qualify stream transfers for the matrix vector product path.
    matrix_vector_product_data_i_enable : in    std_logic;
    matrix_vector_product_data_j_enable : in    std_logic;

    -- Qualify output transfers for the matrix vector product path.
    matrix_vector_product_data_out_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix vector product.
    matrix_vector_product_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_vector_product_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_vector_product_size_b_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_vector_product_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_vector_product_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_vector_product_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX SUMMATION
    -- Launch and completion handshake for matrix summation.
    matrix_summation_start : out   std_logic;
    matrix_summation_ready : in    std_logic;

    -- Qualify input transfers for the matrix summation path.
    matrix_summation_data_in_length_enable : out   std_logic;
    matrix_summation_data_in_i_enable      : out   std_logic;
    matrix_summation_data_in_j_enable      : out   std_logic;

    -- Qualify stream transfers for the matrix summation path.
    matrix_summation_data_length_enable : in    std_logic;
    matrix_summation_data_i_enable      : in    std_logic;
    matrix_summation_data_j_enable      : in    std_logic;

    -- Qualify output transfers for the matrix summation path.
    matrix_summation_data_out_i_enable : in    std_logic;
    matrix_summation_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix summation.
    matrix_summation_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_summation_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_summation_length_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_summation_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_summation_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- MATRIX TRANSPOSE
    -- Launch and completion handshake for matrix transpose.
    matrix_transpose_start : out   std_logic;
    matrix_transpose_ready : in    std_logic;

    -- Qualify input transfers for the matrix transpose path.
    matrix_transpose_data_in_i_enable : out   std_logic;
    matrix_transpose_data_in_j_enable : out   std_logic;

    -- Qualify stream transfers for the matrix transpose path.
    matrix_transpose_data_i_enable : in    std_logic;
    matrix_transpose_data_j_enable : in    std_logic;

    -- Qualify output transfers for the matrix transpose path.
    matrix_transpose_data_out_i_enable : in    std_logic;
    matrix_transpose_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for matrix transpose.
    matrix_transpose_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_transpose_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    matrix_transpose_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_transpose_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- TENSOR CONVOLUTION
    -- Launch and completion handshake for tensor convolution.
    tensor_convolution_start : out   std_logic;
    tensor_convolution_ready : in    std_logic;

    -- Qualify input transfers for the tensor convolution path.
    tensor_convolution_data_a_in_i_enable : out   std_logic;
    tensor_convolution_data_a_in_j_enable : out   std_logic;
    tensor_convolution_data_a_in_k_enable : out   std_logic;
    tensor_convolution_data_b_in_i_enable : out   std_logic;
    tensor_convolution_data_b_in_j_enable : out   std_logic;
    tensor_convolution_data_b_in_k_enable : out   std_logic;

    -- Qualify stream transfers for the tensor convolution path.
    tensor_convolution_data_i_enable : in    std_logic;
    tensor_convolution_data_j_enable : in    std_logic;
    tensor_convolution_data_k_enable : in    std_logic;

    -- Qualify output transfers for the tensor convolution path.
    tensor_convolution_data_out_i_enable : in    std_logic;
    tensor_convolution_data_out_j_enable : in    std_logic;
    tensor_convolution_data_out_k_enable : in    std_logic;

    -- Operand dimensions and sample words for tensor convolution.
    tensor_convolution_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_convolution_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_convolution_size_a_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_convolution_size_b_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_convolution_size_b_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_convolution_size_b_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_convolution_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_convolution_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_convolution_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- TENSOR MATRIX CONVOLUTION
    -- Launch and completion handshake for tensor matrix convolution.
    tensor_matrix_convolution_start : out   std_logic;
    tensor_matrix_convolution_ready : in    std_logic;

    -- Qualify input transfers for the tensor matrix convolution path.
    tensor_matrix_convolution_data_a_in_i_enable : out   std_logic;
    tensor_matrix_convolution_data_a_in_j_enable : out   std_logic;
    tensor_matrix_convolution_data_a_in_k_enable : out   std_logic;
    tensor_matrix_convolution_data_b_in_i_enable : out   std_logic;
    tensor_matrix_convolution_data_b_in_j_enable : out   std_logic;

    -- Qualify stream transfers for the tensor matrix convolution path.
    tensor_matrix_convolution_data_i_enable : in    std_logic;
    tensor_matrix_convolution_data_j_enable : in    std_logic;
    tensor_matrix_convolution_data_k_enable : in    std_logic;

    -- Qualify output transfers for the tensor matrix convolution path.
    tensor_matrix_convolution_data_out_i_enable : in    std_logic;
    tensor_matrix_convolution_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for tensor matrix convolution.
    tensor_matrix_convolution_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_convolution_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_convolution_size_a_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_convolution_size_b_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_convolution_size_b_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_convolution_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_matrix_convolution_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_matrix_convolution_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- TENSOR INVERSE
    -- Launch and completion handshake for tensor inverse.
    tensor_inverse_start : out   std_logic;
    tensor_inverse_ready : in    std_logic;

    -- Qualify input transfers for the tensor inverse path.
    tensor_inverse_data_in_i_enable : out   std_logic;
    tensor_inverse_data_in_j_enable : out   std_logic;
    tensor_inverse_data_in_k_enable : out   std_logic;

    -- Qualify stream transfers for the tensor inverse path.
    tensor_inverse_data_i_enable : in    std_logic;
    tensor_inverse_data_j_enable : in    std_logic;
    tensor_inverse_data_k_enable : in    std_logic;

    -- Qualify output transfers for the tensor inverse path.
    tensor_inverse_data_out_i_enable : in    std_logic;
    tensor_inverse_data_out_j_enable : in    std_logic;
    tensor_inverse_data_out_k_enable : in    std_logic;

    -- Operand dimensions and sample words for tensor inverse.
    tensor_inverse_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_inverse_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_inverse_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_inverse_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_inverse_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- TENSOR PRODUCT
    -- Launch and completion handshake for tensor product.
    tensor_product_start : out   std_logic;
    tensor_product_ready : in    std_logic;

    -- Qualify input transfers for the tensor product path.
    tensor_product_data_a_in_i_enable : out   std_logic;
    tensor_product_data_a_in_j_enable : out   std_logic;
    tensor_product_data_a_in_k_enable : out   std_logic;
    tensor_product_data_b_in_i_enable : out   std_logic;
    tensor_product_data_b_in_j_enable : out   std_logic;
    tensor_product_data_b_in_k_enable : out   std_logic;

    -- Qualify stream transfers for the tensor product path.
    tensor_product_data_i_enable : in    std_logic;
    tensor_product_data_j_enable : in    std_logic;
    tensor_product_data_k_enable : in    std_logic;

    -- Qualify output transfers for the tensor product path.
    tensor_product_data_out_i_enable : in    std_logic;
    tensor_product_data_out_j_enable : in    std_logic;
    tensor_product_data_out_k_enable : in    std_logic;

    -- Operand dimensions and sample words for tensor product.
    tensor_product_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_product_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_product_size_a_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_product_size_b_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_product_size_b_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_product_size_b_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_product_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_product_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_product_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- TENSOR MATRIX PRODUCT
    -- Launch and completion handshake for tensor matrix product.
    tensor_matrix_product_start : out   std_logic;
    tensor_matrix_product_ready : in    std_logic;

    -- Qualify input transfers for the tensor matrix product path.
    tensor_matrix_product_data_a_in_i_enable : out   std_logic;
    tensor_matrix_product_data_a_in_j_enable : out   std_logic;
    tensor_matrix_product_data_a_in_k_enable : out   std_logic;
    tensor_matrix_product_data_b_in_i_enable : out   std_logic;
    tensor_matrix_product_data_b_in_j_enable : out   std_logic;

    -- Qualify stream transfers for the tensor matrix product path.
    tensor_matrix_product_data_i_enable : in    std_logic;
    tensor_matrix_product_data_j_enable : in    std_logic;
    tensor_matrix_product_data_k_enable : in    std_logic;

    -- Qualify output transfers for the tensor matrix product path.
    tensor_matrix_product_data_out_i_enable : in    std_logic;
    tensor_matrix_product_data_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for tensor matrix product.
    tensor_matrix_product_size_a_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_product_size_a_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_product_size_a_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_product_size_b_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_product_size_b_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_matrix_product_data_a_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_matrix_product_data_b_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_matrix_product_data_out    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- TENSOR TRANSPOSE
    -- Launch and completion handshake for tensor transpose.
    tensor_transpose_start : out   std_logic;
    tensor_transpose_ready : in    std_logic;

    -- Qualify input transfers for the tensor transpose path.
    tensor_transpose_data_in_i_enable : out   std_logic;
    tensor_transpose_data_in_j_enable : out   std_logic;
    tensor_transpose_data_in_k_enable : out   std_logic;

    -- Qualify stream transfers for the tensor transpose path.
    tensor_transpose_data_i_enable : in    std_logic;
    tensor_transpose_data_j_enable : in    std_logic;
    tensor_transpose_data_k_enable : in    std_logic;

    -- Qualify output transfers for the tensor transpose path.
    tensor_transpose_data_out_i_enable : in    std_logic;
    tensor_transpose_data_out_j_enable : in    std_logic;
    tensor_transpose_data_out_k_enable : in    std_logic;

    -- Operand dimensions and sample words for tensor transpose.
    tensor_transpose_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_transpose_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_transpose_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    tensor_transpose_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    tensor_transpose_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_algebra_stimulus;

-- Drive the configured cases and sequence the input streams.

architecture accelerator_algebra_stimulus_architecture of accelerator_algebra_stimulus is

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Clock cycle duration for the stimulus generator.
  constant PERIOD : time := 10 ns;

  -- Timing intervals for reset and stimulus generation.
  constant WAITING : time := 50 ns;
  constant WORKING : time := 1 ms;

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

  -- Track stream positions across operand dimensions.
  signal index_i_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal index_j_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal index_k_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal index_l_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);

  -- Clock and reset for the test fixture.
  signal clk_int : std_logic;
  signal rst_int : std_logic;

  -- Internal launch pulse shared by the enabled tests.
  signal start_int : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Body
  ------------------------------------------------------------------------------

  -- clk generation
  p_clock : process
  begin

    clk_int <= '1';
    wait for PERIOD / 2;

    clk_int <= '0';
    wait for PERIOD / 2;

  end process p_clock;

  clk <= clk_int;

  -- rst generation
  p_reset : process
  begin

    rst_int <= '0';
    wait for WAITING;

    rst_int <= '1';
    wait for WORKING;

  end process p_reset;

  rst <= rst_int;

  -- start generation
  p_start : process
  begin

    start_int <= '0';
    wait for WAITING;

    start_int <= '1';
    wait for PERIOD;

    start_int <= '0';
    wait for WORKING;

  end process p_start;

  -- VECTOR-FUNCTIONALITY
  dot_product_start              <= start_int;
  vector_convolution_start       <= start_int;
  vector_cosine_similarity_start <= start_int;
  vector_multiplication_start    <= start_int;
  vector_summation_start         <= start_int;
  vector_module_start            <= start_int;

  -- MATRIX-FUNCTIONALITY
  matrix_convolution_start        <= start_int;
  matrix_vector_convolution_start <= start_int;
  matrix_inverse_start            <= start_int;
  matrix_multiplication_start     <= start_int;
  matrix_product_start            <= start_int;
  matrix_vector_product_start     <= start_int;
  matrix_summation_start          <= start_int;
  matrix_transpose_start          <= start_int;

  -- TENSOR-FUNCTIONALITY
  tensor_convolution_start        <= start_int;
  tensor_matrix_convolution_start <= start_int;
  tensor_inverse_start            <= start_int;
  tensor_product_start            <= start_int;
  tensor_matrix_product_start     <= start_int;
  tensor_transpose_start          <= start_int;

  ------------------------------------------------------------------------------
  -- STIMULUS
  ------------------------------------------------------------------------------

  -- Run the enabled cases and advance the operand streams.
  -- Each case resets its indices and samples ready on the rising edge of clk_int.
  p_main_test : process
  begin

    if (STIMULUS_ACCELERATOR_DOT_PRODUCT_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_DOT_PRODUCT_TEST                                 ";

      dot_product_length_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_DOT_PRODUCT_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_DOT_PRODUCT_CASE 0                               ";

        -- Initialize the operand streams and indices for this case.
        dot_product_data_a_in <= ZERO_DATA;
        dot_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        DOT_PRODUCT_FIRST_RUN : loop

          if (dot_product_data_out_enable = '1' and (unsigned(index_i_loop) = unsigned(dot_product_length_in) - unsigned(ONE_CONTROL))) then
            dot_product_data_a_in_enable <= '1';
            dot_product_data_b_in_enable <= '1';

            dot_product_data_a_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));
            dot_product_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((dot_product_data_out_enable = '1' or dot_product_start = '1') and (unsigned(index_i_loop) < unsigned(dot_product_length_in) - unsigned(ONE_CONTROL))) then
            dot_product_data_a_in_enable <= '1';
            dot_product_data_b_in_enable <= '1';

            dot_product_data_a_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));
            dot_product_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            dot_product_data_a_in_enable <= '0';
            dot_product_data_b_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit DOT_PRODUCT_FIRST_RUN when dot_product_ready = '1';

        end loop DOT_PRODUCT_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_DOT_PRODUCT_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_DOT_PRODUCT_CASE 1                               ";

        -- Initialize the operand streams and indices for this case.
        dot_product_data_a_in <= ZERO_DATA;
        dot_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        DOT_PRODUCT_SECOND_RUN : loop

          if (dot_product_data_out_enable = '1' and (unsigned(index_i_loop) = unsigned(dot_product_length_in) - unsigned(ONE_CONTROL))) then
            dot_product_data_a_in_enable <= '1';
            dot_product_data_b_in_enable <= '1';

            dot_product_data_a_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));
            dot_product_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((dot_product_data_out_enable = '1' or dot_product_start = '1') and (unsigned(index_i_loop) < unsigned(dot_product_length_in) - unsigned(ONE_CONTROL))) then
            dot_product_data_a_in_enable <= '1';
            dot_product_data_b_in_enable <= '1';

            dot_product_data_a_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));
            dot_product_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            dot_product_data_a_in_enable <= '0';
            dot_product_data_b_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit DOT_PRODUCT_SECOND_RUN when dot_product_ready = '1';

        end loop DOT_PRODUCT_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_VECTOR_CONVOLUTION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_VECTOR_CONVOLUTION_TEST                          ";

      vector_convolution_length_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_VECTOR_CONVOLUTION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_CONVOLUTION_CASE 0                        ";

        -- Initialize the operand streams and indices for this case.
        vector_convolution_data_a_in <= ZERO_DATA;
        vector_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        VECTOR_CONVOLUTION_FIRST_RUN : loop

          if (vector_convolution_data_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_convolution_length_in) - unsigned(ONE_CONTROL))) then
            vector_convolution_data_a_in_enable <= '1';
            vector_convolution_data_b_in_enable <= '1';

            vector_convolution_data_a_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));
            vector_convolution_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((vector_convolution_data_enable = '1' or vector_convolution_start = '1') and (unsigned(index_i_loop) < unsigned(vector_convolution_length_in) - unsigned(ONE_CONTROL))) then
            vector_convolution_data_a_in_enable <= '1';
            vector_convolution_data_b_in_enable <= '1';

            vector_convolution_data_a_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));
            vector_convolution_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            vector_convolution_data_a_in_enable <= '0';
            vector_convolution_data_b_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_CONVOLUTION_FIRST_RUN when vector_convolution_ready = '1';

        end loop VECTOR_CONVOLUTION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_VECTOR_CONVOLUTION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_CONVOLUTION_CASE 1                        ";

        -- Initialize the operand streams and indices for this case.
        vector_convolution_data_a_in <= ZERO_DATA;
        vector_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        VECTOR_CONVOLUTION_SECOND_RUN : loop

          if (vector_convolution_data_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_convolution_length_in) - unsigned(ONE_CONTROL))) then
            vector_convolution_data_a_in_enable <= '1';
            vector_convolution_data_b_in_enable <= '1';

            vector_convolution_data_a_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));
            vector_convolution_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((vector_convolution_data_enable = '1' or vector_convolution_start = '1') and (unsigned(index_i_loop) < unsigned(vector_convolution_length_in) - unsigned(ONE_CONTROL))) then
            vector_convolution_data_a_in_enable <= '1';
            vector_convolution_data_b_in_enable <= '1';

            vector_convolution_data_a_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));
            vector_convolution_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            vector_convolution_data_a_in_enable <= '0';
            vector_convolution_data_b_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_CONVOLUTION_SECOND_RUN when vector_convolution_ready = '1';

        end loop VECTOR_CONVOLUTION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_VECTOR_COSINE_SIMILARITY_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_VECTOR_COSINE_TEST                               ";

      vector_cosine_similarity_length_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_VECTOR_COSINE_SIMILARITY_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_COSINE_CASE 0                             ";

        -- Initialize the operand streams and indices for this case.
        vector_cosine_similarity_data_a_in <= ZERO_DATA;
        vector_cosine_similarity_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        VECTOR_COSINE_SIMILARITY_FIRST_RUN : loop

          if (vector_cosine_similarity_data_out_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_cosine_similarity_length_in) - unsigned(ONE_CONTROL))) then
            vector_cosine_similarity_data_a_in_enable <= '1';
            vector_cosine_similarity_data_b_in_enable <= '1';

            vector_cosine_similarity_data_a_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));
            vector_cosine_similarity_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((vector_cosine_similarity_data_out_enable = '1' or vector_cosine_similarity_start = '1') and (unsigned(index_i_loop) < unsigned(vector_cosine_similarity_length_in) - unsigned(ONE_CONTROL))) then
            vector_cosine_similarity_data_a_in_enable <= '1';
            vector_cosine_similarity_data_b_in_enable <= '1';

            vector_cosine_similarity_data_a_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));
            vector_cosine_similarity_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            vector_cosine_similarity_data_a_in_enable <= '0';
            vector_cosine_similarity_data_b_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_COSINE_SIMILARITY_FIRST_RUN when vector_cosine_similarity_ready = '1';

        end loop VECTOR_COSINE_SIMILARITY_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_VECTOR_COSINE_SIMILARITY_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_COSINE_CASE 1                             ";

        -- Initialize the operand streams and indices for this case.
        vector_cosine_similarity_data_a_in <= ZERO_DATA;
        vector_cosine_similarity_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        VECTOR_COSINE_SIMILARITY_SECOND_RUN : loop

          if (vector_cosine_similarity_data_out_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_cosine_similarity_length_in) - unsigned(ONE_CONTROL))) then
            vector_cosine_similarity_data_a_in_enable <= '1';
            vector_cosine_similarity_data_b_in_enable <= '1';

            vector_cosine_similarity_data_a_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));
            vector_cosine_similarity_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((vector_cosine_similarity_data_out_enable = '1' or vector_cosine_similarity_start = '1') and (unsigned(index_i_loop) < unsigned(vector_cosine_similarity_length_in) - unsigned(ONE_CONTROL))) then
            vector_cosine_similarity_data_a_in_enable <= '1';
            vector_cosine_similarity_data_b_in_enable <= '1';

            vector_cosine_similarity_data_a_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));
            vector_cosine_similarity_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            vector_cosine_similarity_data_a_in_enable <= '0';
            vector_cosine_similarity_data_b_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_COSINE_SIMILARITY_SECOND_RUN when vector_cosine_similarity_ready = '1';

        end loop VECTOR_COSINE_SIMILARITY_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_VECTOR_MULTIPLICATION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_VECTOR_MULTIPLICATION_TEST                       ";

      vector_multiplication_length_in <= FOUR_CONTROL;

      vector_multiplication_size_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_VECTOR_MULTIPLICATION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_MULTIPLICATIO_CASE 0                      ";

        -- Initialize the operand streams and indices for this case.
        vector_multiplication_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        VECTOR_MULTIPLICATION_FIRST_RUN : loop

          if (vector_multiplication_data_enable = '1' and vector_multiplication_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_multiplication_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_multiplication_data_in_enable        <= '1';
            vector_multiplication_data_in_length_enable <= '1';
          elsif (vector_multiplication_data_enable = '1' and vector_multiplication_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_multiplication_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_multiplication_data_in_enable        <= '1';
            vector_multiplication_data_in_length_enable <= '1';
          elsif (vector_multiplication_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            vector_multiplication_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_multiplication_data_in_length_enable <= '1';
          else
            vector_multiplication_data_in_enable        <= '0';
            vector_multiplication_data_in_length_enable <= '0';
          end if;

          if (vector_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_multiplication_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (vector_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(vector_multiplication_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((vector_multiplication_data_length_enable = '1' or vector_multiplication_start = '1') and (unsigned(index_l_loop) < unsigned(vector_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_MULTIPLICATION_FIRST_RUN when vector_multiplication_ready = '1';

        end loop VECTOR_MULTIPLICATION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_VECTOR_MULTIPLICATION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_MULTIPLICATION_CASE 1                     ";

        -- Initialize the operand streams and indices for this case.
        vector_multiplication_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        VECTOR_MULTIPLICATION_SECOND_RUN : loop

          if (vector_multiplication_data_enable = '1' and vector_multiplication_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_multiplication_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_multiplication_data_in_enable        <= '1';
            vector_multiplication_data_in_length_enable <= '1';
          elsif (vector_multiplication_data_enable = '1' and vector_multiplication_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_multiplication_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_multiplication_data_in_enable        <= '1';
            vector_multiplication_data_in_length_enable <= '1';
          elsif (vector_multiplication_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            vector_multiplication_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_multiplication_data_in_length_enable <= '1';
          else
            vector_multiplication_data_in_enable        <= '0';
            vector_multiplication_data_in_length_enable <= '0';
          end if;

          if (vector_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_multiplication_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (vector_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(vector_multiplication_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((vector_multiplication_data_length_enable = '1' or vector_multiplication_start = '1') and (unsigned(index_l_loop) < unsigned(vector_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_MULTIPLICATION_SECOND_RUN when vector_multiplication_ready = '1';

        end loop VECTOR_MULTIPLICATION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_VECTOR_SUMMATION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_VECTOR_SUMMATION_TEST                            ";

      vector_summation_length_in <= FOUR_CONTROL;

      vector_summation_size_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_VECTOR_SUMMATION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_SUMMATION_CASE 0                          ";

        -- Initialize the operand streams and indices for this case.
        vector_summation_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        VECTOR_SUMMATION_FIRST_RUN : loop

          if (vector_summation_data_enable = '1' and vector_summation_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_summation_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_summation_data_in_enable        <= '1';
            vector_summation_data_in_length_enable <= '1';
          elsif (vector_summation_data_enable = '1' and vector_summation_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_summation_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_summation_data_in_enable        <= '1';
            vector_summation_data_in_length_enable <= '1';
          elsif (vector_summation_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            vector_summation_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_summation_data_in_length_enable <= '1';
          else
            vector_summation_data_in_enable        <= '0';
            vector_summation_data_in_length_enable <= '0';
          end if;

          if (vector_summation_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_summation_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (vector_summation_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(vector_summation_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((vector_summation_data_length_enable = '1' or vector_summation_start = '1') and (unsigned(index_l_loop) < unsigned(vector_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_SUMMATION_FIRST_RUN when vector_summation_ready = '1';

        end loop VECTOR_SUMMATION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_VECTOR_SUMMATION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_SUMMATION_CASE 1                          ";

        -- Initialize the operand streams and indices for this case.
        vector_summation_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        VECTOR_SUMMATION_SECOND_RUN : loop

          if (vector_summation_data_enable = '1' and vector_summation_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_summation_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_summation_data_in_enable        <= '1';
            vector_summation_data_in_length_enable <= '1';
          elsif (vector_summation_data_enable = '1' and vector_summation_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            vector_summation_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_summation_data_in_enable        <= '1';
            vector_summation_data_in_length_enable <= '1';
          elsif (vector_summation_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            vector_summation_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_l_loop)));

            vector_summation_data_in_length_enable <= '1';
          else
            vector_summation_data_in_enable        <= '0';
            vector_summation_data_in_length_enable <= '0';
          end if;

          if (vector_summation_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_summation_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (vector_summation_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(vector_summation_size_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(vector_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((vector_summation_data_length_enable = '1' or vector_summation_start = '1') and (unsigned(index_l_loop) < unsigned(vector_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_SUMMATION_SECOND_RUN when vector_summation_ready = '1';

        end loop VECTOR_SUMMATION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_VECTOR_MODULE_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_VECTOR_MODULE_TEST                               ";

      vector_module_length_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_VECTOR_MODULE_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_MODULE_CASE 0                             ";

        -- Initialize the operand streams and indices for this case.
        vector_module_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        VECTOR_MODULE_FIRST_RUN : loop

          if (vector_module_data_enable = '1' and (unsigned(index_i_loop) = unsigned(vector_module_length_in) - unsigned(ONE_CONTROL))) then
            vector_module_data_in_enable <= '1';

            vector_module_data_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif ((vector_module_data_enable = '1' or vector_module_start = '1') and (unsigned(index_i_loop) < unsigned(vector_module_length_in) - unsigned(ONE_CONTROL))) then
            vector_module_data_in_enable <= '1';

            vector_module_data_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            vector_module_data_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_MODULE_FIRST_RUN when vector_module_ready = '1';

        end loop VECTOR_MODULE_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_VECTOR_MODULE_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_VECTOR_MODULE_CASE 1                             ";

        -- Initialize the operand streams and indices for this case.
        vector_module_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;

        VECTOR_MODULE_SECOND_RUN : loop

          if ((vector_module_data_enable = '1') and (unsigned(index_i_loop) = unsigned(vector_module_length_in) - unsigned(ONE_CONTROL))) then
            vector_module_data_in_enable <= '1';

            vector_module_data_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= ZERO_CONTROL;
          elsif (((vector_module_data_enable = '1') or (vector_module_start = '1')) and (unsigned(index_i_loop) < unsigned(vector_module_length_in) - unsigned(ONE_CONTROL))) then
            vector_module_data_in_enable <= '1';

            vector_module_data_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            vector_module_data_in_enable <= '0';
          end if;

          wait until rising_edge(clk_int);

          exit VECTOR_MODULE_SECOND_RUN when vector_module_ready = '1';

        end loop VECTOR_MODULE_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_CONVOLUTION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_CONVOLUTION_TEST                          ";

      matrix_convolution_size_a_i_in <= FOUR_CONTROL;
      matrix_convolution_size_a_j_in <= FOUR_CONTROL;
      matrix_convolution_size_b_i_in <= FOUR_CONTROL;
      matrix_convolution_size_b_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_CONVOLUTION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_CONVOLUTION_CASE 0                        ";

        -- Initialize the operand streams and indices for this case.
        matrix_convolution_data_a_in <= ZERO_DATA;
        matrix_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_CONVOLUTION_FIRST_RUN : loop

          if (matrix_convolution_data_i_enable = '1' and matrix_convolution_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_convolution_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_convolution_data_a_in_i_enable <= '1';
            matrix_convolution_data_a_in_j_enable <= '1';
            matrix_convolution_data_b_in_i_enable <= '1';
            matrix_convolution_data_b_in_j_enable <= '1';
          elsif (matrix_convolution_data_i_enable = '1' and matrix_convolution_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_convolution_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_convolution_data_a_in_i_enable <= '1';
            matrix_convolution_data_a_in_j_enable <= '1';
            matrix_convolution_data_b_in_i_enable <= '1';
            matrix_convolution_data_b_in_j_enable <= '1';
          elsif (matrix_convolution_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_convolution_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_convolution_data_a_in_j_enable <= '1';
            matrix_convolution_data_b_in_j_enable <= '1';
          else
            matrix_convolution_data_a_in_i_enable <= '0';
            matrix_convolution_data_a_in_j_enable <= '0';
            matrix_convolution_data_b_in_i_enable <= '0';
            matrix_convolution_data_b_in_j_enable <= '0';
          end if;

          if (matrix_convolution_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_convolution_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_convolution_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_convolution_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_convolution_data_j_enable = '1' or matrix_convolution_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_convolution_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_CONVOLUTION_FIRST_RUN when matrix_convolution_ready = '1';

        end loop MATRIX_CONVOLUTION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_CONVOLUTION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_CONVOLUTION_CASE 1                        ";

        -- Initialize the operand streams and indices for this case.
        matrix_convolution_data_a_in <= ZERO_DATA;
        matrix_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_CONVOLUTION_SECOND_RUN : loop

          if (matrix_convolution_data_i_enable = '1' and matrix_convolution_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_convolution_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_convolution_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_convolution_data_a_in_i_enable <= '1';
            matrix_convolution_data_a_in_j_enable <= '1';
            matrix_convolution_data_b_in_i_enable <= '1';
            matrix_convolution_data_b_in_j_enable <= '1';
          elsif (matrix_convolution_data_i_enable = '1' and matrix_convolution_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_convolution_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_convolution_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_convolution_data_a_in_i_enable <= '1';
            matrix_convolution_data_a_in_j_enable <= '1';
            matrix_convolution_data_b_in_i_enable <= '1';
            matrix_convolution_data_b_in_j_enable <= '1';
          elsif (matrix_convolution_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_convolution_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_convolution_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_convolution_data_a_in_j_enable <= '1';
            matrix_convolution_data_b_in_j_enable <= '1';
          else
            matrix_convolution_data_a_in_i_enable <= '0';
            matrix_convolution_data_a_in_j_enable <= '0';
            matrix_convolution_data_b_in_i_enable <= '0';
            matrix_convolution_data_b_in_j_enable <= '0';
          end if;

          if (matrix_convolution_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_convolution_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_convolution_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_convolution_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_convolution_data_j_enable = '1' or matrix_convolution_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_convolution_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_CONVOLUTION_SECOND_RUN when matrix_convolution_ready = '1';

        end loop MATRIX_CONVOLUTION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_VECTOR_CONVOLUTION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_VECTOR_CONVOLUT_TEST                      ";

      matrix_vector_convolution_size_a_i_in <= FOUR_CONTROL;
      matrix_vector_convolution_size_a_j_in <= FOUR_CONTROL;
      matrix_vector_convolution_size_b_in   <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_VECTOR_CONVOLUTION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_VECTOR_CONVOLUTION_CASE 0                 ";

        -- Initialize the operand streams and indices for this case.
        matrix_vector_convolution_data_a_in <= ZERO_DATA;
        matrix_vector_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_VECTOR_CONVOLUTION_FIRST_RUN : loop

          if (matrix_vector_convolution_data_i_enable = '1' and matrix_vector_convolution_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_convolution_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_convolution_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            matrix_vector_convolution_data_a_in_i_enable <= '1';
            matrix_vector_convolution_data_a_in_j_enable <= '1';
            matrix_vector_convolution_data_b_in_enable   <= '1';
          elsif (matrix_vector_convolution_data_i_enable = '1' and matrix_vector_convolution_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_convolution_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_convolution_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            matrix_vector_convolution_data_a_in_i_enable <= '1';
            matrix_vector_convolution_data_a_in_j_enable <= '1';
            matrix_vector_convolution_data_b_in_enable   <= '1';
          elsif (matrix_vector_convolution_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_vector_convolution_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_convolution_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            matrix_vector_convolution_data_a_in_j_enable <= '1';
          else
            matrix_vector_convolution_data_a_in_i_enable <= '0';
            matrix_vector_convolution_data_a_in_j_enable <= '0';
            matrix_vector_convolution_data_b_in_enable   <= '0';
          end if;

          if (matrix_vector_convolution_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_vector_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_convolution_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_vector_convolution_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_vector_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_convolution_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_vector_convolution_data_j_enable = '1' or matrix_vector_convolution_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_vector_convolution_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_VECTOR_CONVOLUTION_FIRST_RUN when matrix_vector_convolution_ready = '1';

        end loop MATRIX_VECTOR_CONVOLUTION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_VECTOR_CONVOLUTION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_VECTOR_CONVOLUTION_CASE 1                 ";

        -- Initialize the operand streams and indices for this case.
        matrix_vector_convolution_data_a_in <= ZERO_DATA;
        matrix_vector_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_VECTOR_CONVOLUTION_SECOND_RUN : loop

          if (matrix_vector_convolution_data_i_enable = '1' and matrix_vector_convolution_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_convolution_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_convolution_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            matrix_vector_convolution_data_a_in_i_enable <= '1';
            matrix_vector_convolution_data_a_in_j_enable <= '1';
            matrix_vector_convolution_data_b_in_enable   <= '1';
          elsif (matrix_vector_convolution_data_i_enable = '1' and matrix_vector_convolution_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_convolution_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_convolution_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            matrix_vector_convolution_data_a_in_i_enable <= '1';
            matrix_vector_convolution_data_a_in_j_enable <= '1';
            matrix_vector_convolution_data_b_in_enable   <= '1';
          elsif (matrix_vector_convolution_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_vector_convolution_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_convolution_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            matrix_vector_convolution_data_a_in_j_enable <= '1';
          else
            matrix_vector_convolution_data_a_in_i_enable <= '0';
            matrix_vector_convolution_data_a_in_j_enable <= '0';
            matrix_vector_convolution_data_b_in_enable   <= '0';
          end if;

          if (matrix_vector_convolution_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_vector_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_convolution_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_vector_convolution_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_vector_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_convolution_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_vector_convolution_data_j_enable = '1' or matrix_vector_convolution_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_vector_convolution_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_VECTOR_CONVOLUTION_SECOND_RUN when matrix_vector_convolution_ready = '1';

        end loop MATRIX_VECTOR_CONVOLUTION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_INVERSE_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_INVERSE_TEST                              ";

      matrix_inverse_size_i_in <= FOUR_CONTROL;
      matrix_inverse_size_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_INVERSE_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_INVERSE_CASE 0                            ";

        -- Initialize the operand streams and indices for this case.
        matrix_inverse_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_INVERSE_FIRST_RUN : loop

          if (matrix_inverse_data_i_enable = '1' and matrix_inverse_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_inverse_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_inverse_data_in_i_enable <= '1';
            matrix_inverse_data_in_j_enable <= '1';
          elsif (matrix_inverse_data_i_enable = '1' and matrix_inverse_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_inverse_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_inverse_data_in_i_enable <= '1';
            matrix_inverse_data_in_j_enable <= '1';
          elsif (matrix_inverse_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_inverse_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_inverse_data_in_j_enable <= '1';
          else
            matrix_inverse_data_in_i_enable <= '0';
            matrix_inverse_data_in_j_enable <= '0';
          end if;

          if (matrix_inverse_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_inverse_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_inverse_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_inverse_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_inverse_data_j_enable = '1' or matrix_inverse_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_inverse_size_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_INVERSE_FIRST_RUN when matrix_inverse_ready = '1';

        end loop MATRIX_INVERSE_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_INVERSE_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_INVERSE_CASE 1                            ";

        -- Initialize the operand streams and indices for this case.
        matrix_inverse_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_INVERSE_SECOND_RUN : loop

          if (matrix_inverse_data_i_enable = '1' and matrix_inverse_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_inverse_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_inverse_data_in_i_enable <= '1';
            matrix_inverse_data_in_j_enable <= '1';
          elsif (matrix_inverse_data_i_enable = '1' and matrix_inverse_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_inverse_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_inverse_data_in_i_enable <= '1';
            matrix_inverse_data_in_j_enable <= '1';
          elsif (matrix_inverse_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_inverse_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_inverse_data_in_j_enable <= '1';
          else
            matrix_inverse_data_in_i_enable <= '0';
            matrix_inverse_data_in_j_enable <= '0';
          end if;

          if (matrix_inverse_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_inverse_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_inverse_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_inverse_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_inverse_data_j_enable = '1' or matrix_inverse_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_inverse_size_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_INVERSE_SECOND_RUN when matrix_inverse_ready = '1';

        end loop MATRIX_INVERSE_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_MULTIPLICATION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_MULTIPLICATION_TEST                       ";

      matrix_multiplication_length_in <= FOUR_CONTROL;

      matrix_multiplication_size_i_in <= FOUR_CONTROL;
      matrix_multiplication_size_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_MULTIPLICATION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_MULTIPLICATIO_CASE 0                      ";

        -- Initialize the operand streams and indices for this case.
        matrix_multiplication_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        MATRIX_MULTIPLICATION_FIRST_RUN : loop

          if (matrix_multiplication_data_i_enable = '1' and matrix_multiplication_data_j_enable = '1' and matrix_multiplication_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_i_enable      <= '1';
            matrix_multiplication_data_in_j_enable      <= '1';
            matrix_multiplication_data_in_length_enable <= '1';
          elsif (matrix_multiplication_data_i_enable = '1' and matrix_multiplication_data_j_enable = '1' and matrix_multiplication_data_length_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_i_enable      <= '1';
            matrix_multiplication_data_in_j_enable      <= '1';
            matrix_multiplication_data_in_length_enable <= '1';
          elsif (matrix_multiplication_data_j_enable = '1' and matrix_multiplication_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_j_enable      <= '1';
            matrix_multiplication_data_in_length_enable <= '1';
          elsif (matrix_multiplication_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_length_enable <= '1';
          else
            matrix_multiplication_data_in_i_enable      <= '0';
            matrix_multiplication_data_in_j_enable      <= '0';
            matrix_multiplication_data_in_length_enable <= '0';
          end if;

          if (matrix_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_multiplication_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_multiplication_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_multiplication_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_multiplication_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_multiplication_data_length_enable = '1' and (unsigned(index_j_loop) < unsigned(matrix_multiplication_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((matrix_multiplication_data_length_enable = '1' or matrix_multiplication_start = '1') and (unsigned(index_l_loop) < unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_MULTIPLICATION_FIRST_RUN when matrix_multiplication_ready = '1';

        end loop MATRIX_MULTIPLICATION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_MULTIPLICATION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_MULTIPLICATION_CASE 1                     ";

        -- Initialize the operand streams and indices for this case.
        matrix_multiplication_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        MATRIX_MULTIPLICATION_SECOND_RUN : loop

          if (matrix_multiplication_data_i_enable = '1' and matrix_multiplication_data_j_enable = '1' and matrix_multiplication_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_i_enable      <= '1';
            matrix_multiplication_data_in_j_enable      <= '1';
            matrix_multiplication_data_in_length_enable <= '1';
          elsif (matrix_multiplication_data_i_enable = '1' and matrix_multiplication_data_j_enable = '1' and matrix_multiplication_data_length_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_i_enable      <= '1';
            matrix_multiplication_data_in_j_enable      <= '1';
            matrix_multiplication_data_in_length_enable <= '1';
          elsif (matrix_multiplication_data_j_enable = '1' and matrix_multiplication_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_j_enable      <= '1';
            matrix_multiplication_data_in_length_enable <= '1';
          elsif (matrix_multiplication_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            matrix_multiplication_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_multiplication_data_in_length_enable <= '1';
          else
            matrix_multiplication_data_in_i_enable      <= '0';
            matrix_multiplication_data_in_j_enable      <= '0';
            matrix_multiplication_data_in_length_enable <= '0';
          end if;

          if (matrix_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_multiplication_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_multiplication_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_multiplication_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_multiplication_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_multiplication_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_multiplication_data_length_enable = '1' and (unsigned(index_j_loop) < unsigned(matrix_multiplication_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((matrix_multiplication_data_length_enable = '1' or matrix_multiplication_start = '1') and (unsigned(index_l_loop) < unsigned(matrix_multiplication_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_MULTIPLICATION_SECOND_RUN when matrix_multiplication_ready = '1';

        end loop MATRIX_MULTIPLICATION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_PRODUCT_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_PRODUCT_TEST                              ";

      matrix_product_size_a_i_in <= FOUR_CONTROL;
      matrix_product_size_a_j_in <= FOUR_CONTROL;
      matrix_product_size_b_i_in <= FOUR_CONTROL;
      matrix_product_size_b_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_PRODUCT_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_PRODUCT_CASE 0                            ";

        -- Initialize the operand streams and indices for this case.
        matrix_product_data_a_in <= ZERO_DATA;
        matrix_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_PRODUCT_FIRST_RUN : loop

          if (matrix_product_data_i_enable = '1' and matrix_product_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_product_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_product_data_a_in_i_enable <= '1';
            matrix_product_data_a_in_j_enable <= '1';
            matrix_product_data_b_in_i_enable <= '1';
            matrix_product_data_b_in_j_enable <= '1';
          elsif (matrix_product_data_i_enable = '1' and matrix_product_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_product_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_product_data_a_in_i_enable <= '1';
            matrix_product_data_a_in_j_enable <= '1';
            matrix_product_data_b_in_i_enable <= '1';
            matrix_product_data_b_in_j_enable <= '1';
          elsif (matrix_product_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_product_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_product_data_a_in_j_enable <= '1';
            matrix_product_data_b_in_j_enable <= '1';
          else
            matrix_product_data_a_in_i_enable <= '0';
            matrix_product_data_a_in_j_enable <= '0';
            matrix_product_data_b_in_i_enable <= '0';
            matrix_product_data_b_in_j_enable <= '0';
          end if;

          if (matrix_product_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_product_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_product_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_product_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_product_data_j_enable = '1' or matrix_product_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_product_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_PRODUCT_FIRST_RUN when matrix_product_ready = '1';

        end loop MATRIX_PRODUCT_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_PRODUCT_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_PRODUCT_CASE 1                            ";

        -- Initialize the operand streams and indices for this case.
        matrix_product_data_a_in <= ZERO_DATA;
        matrix_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_PRODUCT_SECOND_RUN : loop

          if (matrix_product_data_i_enable = '1' and matrix_product_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_product_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_product_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_product_data_a_in_i_enable <= '1';
            matrix_product_data_a_in_j_enable <= '1';
            matrix_product_data_b_in_i_enable <= '1';
            matrix_product_data_b_in_j_enable <= '1';
          elsif (matrix_product_data_i_enable = '1' and matrix_product_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_product_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_product_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_product_data_a_in_i_enable <= '1';
            matrix_product_data_a_in_j_enable <= '1';
            matrix_product_data_b_in_i_enable <= '1';
            matrix_product_data_b_in_j_enable <= '1';
          elsif (matrix_product_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_product_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_product_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_product_data_a_in_j_enable <= '1';
            matrix_product_data_b_in_j_enable <= '1';
          else
            matrix_product_data_a_in_i_enable <= '0';
            matrix_product_data_a_in_j_enable <= '0';
            matrix_product_data_b_in_i_enable <= '0';
            matrix_product_data_b_in_j_enable <= '0';
          end if;

          if (matrix_product_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_product_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_product_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_product_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_product_data_j_enable = '1' or matrix_product_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_product_size_b_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_PRODUCT_SECOND_RUN when matrix_product_ready = '1';

        end loop MATRIX_PRODUCT_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_VECTOR_PRODUCT_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_VECTOR_PRODUCT_TEST                       ";

      matrix_vector_product_size_a_i_in <= FOUR_CONTROL;
      matrix_vector_product_size_a_j_in <= FOUR_CONTROL;
      matrix_vector_product_size_b_in   <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_VECTOR_PRODUCT_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_VECTOR_PRODUCT_CASE 0                     ";

        -- Initialize the operand streams and indices for this case.
        matrix_vector_product_data_a_in <= ZERO_DATA;
        matrix_vector_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_VECTOR_PRODUCT_FIRST_RUN : loop

          if (matrix_vector_product_data_i_enable = '1' and matrix_vector_product_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_product_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_product_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            matrix_vector_product_data_a_in_i_enable <= '1';
            matrix_vector_product_data_a_in_j_enable <= '1';
            matrix_vector_product_data_b_in_enable   <= '1';
          elsif (matrix_vector_product_data_i_enable = '1' and matrix_vector_product_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_product_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_product_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            matrix_vector_product_data_a_in_i_enable <= '1';
            matrix_vector_product_data_a_in_j_enable <= '1';
            matrix_vector_product_data_b_in_enable   <= '1';
          elsif (matrix_vector_product_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_vector_product_data_a_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_product_data_b_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            matrix_vector_product_data_a_in_j_enable <= '1';
          else
            matrix_vector_product_data_a_in_i_enable <= '0';
            matrix_vector_product_data_a_in_j_enable <= '0';
            matrix_vector_product_data_b_in_enable   <= '0';
          end if;

          if (matrix_vector_product_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_vector_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_product_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_vector_product_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_vector_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_product_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_vector_product_data_j_enable = '1' or matrix_vector_product_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_vector_product_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_VECTOR_PRODUCT_FIRST_RUN when matrix_vector_product_ready = '1';

        end loop MATRIX_VECTOR_PRODUCT_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_VECTOR_PRODUCT_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_VECTOR_PRODUCT_CASE 1                     ";

        -- Initialize the operand streams and indices for this case.
        matrix_vector_product_data_a_in <= ZERO_DATA;
        matrix_vector_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_VECTOR_PRODUCT_SECOND_RUN : loop

          if (matrix_vector_product_data_i_enable = '1' and matrix_vector_product_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_product_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_product_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            matrix_vector_product_data_a_in_i_enable <= '1';
            matrix_vector_product_data_a_in_j_enable <= '1';
            matrix_vector_product_data_b_in_enable   <= '1';
          elsif (matrix_vector_product_data_i_enable = '1' and matrix_vector_product_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_vector_product_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_product_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            matrix_vector_product_data_a_in_i_enable <= '1';
            matrix_vector_product_data_a_in_j_enable <= '1';
            matrix_vector_product_data_b_in_enable   <= '1';
          elsif (matrix_vector_product_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_vector_product_data_a_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));
            matrix_vector_product_data_b_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            matrix_vector_product_data_a_in_j_enable <= '1';
          else
            matrix_vector_product_data_a_in_i_enable <= '0';
            matrix_vector_product_data_a_in_j_enable <= '0';
            matrix_vector_product_data_b_in_enable   <= '0';
          end if;

          if (matrix_vector_product_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_vector_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_product_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_vector_product_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_vector_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_vector_product_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_vector_product_data_j_enable = '1' or matrix_vector_product_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_vector_product_size_a_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_VECTOR_PRODUCT_SECOND_RUN when matrix_vector_product_ready = '1';

        end loop MATRIX_VECTOR_PRODUCT_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_SUMMATION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_SUMMATION_TEST                            ";

      matrix_summation_length_in <= FOUR_CONTROL;

      matrix_summation_size_i_in <= FOUR_CONTROL;
      matrix_summation_size_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_SUMMATION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_SUMMATION_CASE 0                          ";

        -- Initialize the operand streams and indices for this case.
        matrix_summation_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        MATRIX_SUMMATION_FIRST_RUN : loop

          if (matrix_summation_data_i_enable = '1' and matrix_summation_data_j_enable = '1' and matrix_summation_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_i_enable      <= '1';
            matrix_summation_data_in_j_enable      <= '1';
            matrix_summation_data_in_length_enable <= '1';
          elsif (matrix_summation_data_i_enable = '1' and matrix_summation_data_j_enable = '1' and matrix_summation_data_length_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_i_enable      <= '1';
            matrix_summation_data_in_j_enable      <= '1';
            matrix_summation_data_in_length_enable <= '1';
          elsif (matrix_summation_data_j_enable = '1' and matrix_summation_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_j_enable      <= '1';
            matrix_summation_data_in_length_enable <= '1';
          elsif (matrix_summation_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_length_enable <= '1';
          else
            matrix_summation_data_in_i_enable      <= '0';
            matrix_summation_data_in_j_enable      <= '0';
            matrix_summation_data_in_length_enable <= '0';
          end if;

          if (matrix_summation_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_summation_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_summation_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_summation_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_summation_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_summation_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_summation_data_length_enable = '1' and (unsigned(index_j_loop) < unsigned(matrix_summation_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((matrix_summation_data_length_enable = '1' or matrix_summation_start = '1') and (unsigned(index_l_loop) < unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_SUMMATION_FIRST_RUN when matrix_summation_ready = '1';

        end loop MATRIX_SUMMATION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_SUMMATION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_SUMMATION_CASE 1                          ";

        -- Initialize the operand streams and indices for this case.
        matrix_summation_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_l_loop <= ZERO_CONTROL;

        MATRIX_SUMMATION_SECOND_RUN : loop

          if (matrix_summation_data_i_enable = '1' and matrix_summation_data_j_enable = '1' and matrix_summation_data_length_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_i_enable      <= '1';
            matrix_summation_data_in_j_enable      <= '1';
            matrix_summation_data_in_length_enable <= '1';
          elsif (matrix_summation_data_i_enable = '1' and matrix_summation_data_j_enable = '1' and matrix_summation_data_length_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_i_enable      <= '1';
            matrix_summation_data_in_j_enable      <= '1';
            matrix_summation_data_in_length_enable <= '1';
          elsif (matrix_summation_data_j_enable = '1' and matrix_summation_data_length_enable = '1' and unsigned(index_l_loop) = unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_j_enable      <= '1';
            matrix_summation_data_in_length_enable <= '1';
          elsif (matrix_summation_data_length_enable = '1' and unsigned(index_l_loop) > unsigned(ZERO_CONTROL)) then
            matrix_summation_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_l_loop)));

            matrix_summation_data_in_length_enable <= '1';
          else
            matrix_summation_data_in_i_enable      <= '0';
            matrix_summation_data_in_j_enable      <= '0';
            matrix_summation_data_in_length_enable <= '0';
          end if;

          if (matrix_summation_data_length_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_summation_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_summation_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_summation_data_length_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_summation_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_summation_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_l_loop <= ZERO_CONTROL;
          elsif (matrix_summation_data_length_enable = '1' and (unsigned(index_j_loop) < unsigned(matrix_summation_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_l_loop) = unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_l_loop <= ZERO_CONTROL;
          elsif ((matrix_summation_data_length_enable = '1' or matrix_summation_start = '1') and (unsigned(index_l_loop) < unsigned(matrix_summation_length_in) - unsigned(ONE_CONTROL))) then
            index_l_loop <= std_logic_vector(unsigned(index_l_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_SUMMATION_SECOND_RUN when matrix_summation_ready = '1';

        end loop MATRIX_SUMMATION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_MATRIX_TRANSPOSE_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MATRIX_TRANSPOSE_TEST                            ";

      matrix_transpose_size_i_in <= FOUR_CONTROL;
      matrix_transpose_size_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_MATRIX_TRANSPOSE_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_TRANSPOSE_CASE 0                          ";

        -- Initialize the operand streams and indices for this case.
        matrix_transpose_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_TRANSPOSE_FIRST_RUN : loop

          if (matrix_transpose_data_i_enable = '1' and matrix_transpose_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_transpose_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_transpose_data_in_i_enable <= '1';
            matrix_transpose_data_in_j_enable <= '1';
          elsif (matrix_transpose_data_i_enable = '1' and matrix_transpose_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_transpose_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_transpose_data_in_i_enable <= '1';
            matrix_transpose_data_in_j_enable <= '1';
          elsif (matrix_transpose_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_transpose_data_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_transpose_data_in_j_enable <= '1';
          else
            matrix_transpose_data_in_i_enable <= '0';
            matrix_transpose_data_in_j_enable <= '0';
          end if;

          if (matrix_transpose_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_transpose_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_transpose_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_transpose_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_transpose_data_j_enable = '1' or matrix_transpose_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_transpose_size_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_TRANSPOSE_FIRST_RUN when matrix_transpose_ready = '1';

        end loop MATRIX_TRANSPOSE_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MATRIX_TRANSPOSE_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MATRIX_TRANSPOSE_CASE 1                          ";

        -- Initialize the operand streams and indices for this case.
        matrix_transpose_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;

        MATRIX_TRANSPOSE_SECOND_RUN : loop

          if (matrix_transpose_data_i_enable = '1' and matrix_transpose_data_j_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_transpose_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_transpose_data_in_i_enable <= '1';
            matrix_transpose_data_in_j_enable <= '1';
          elsif (matrix_transpose_data_i_enable = '1' and matrix_transpose_data_j_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL)) then
            matrix_transpose_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_transpose_data_in_i_enable <= '1';
            matrix_transpose_data_in_j_enable <= '1';
          elsif (matrix_transpose_data_j_enable = '1' and unsigned(index_j_loop) > unsigned(ZERO_CONTROL)) then
            matrix_transpose_data_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            matrix_transpose_data_in_j_enable <= '1';
          else
            matrix_transpose_data_in_i_enable <= '0';
            matrix_transpose_data_in_j_enable <= '0';
          end if;

          if (matrix_transpose_data_j_enable = '1' and (unsigned(index_i_loop) = unsigned(matrix_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_transpose_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
          elsif (matrix_transpose_data_j_enable = '1' and (unsigned(index_i_loop) < unsigned(matrix_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(matrix_transpose_size_j_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
          elsif ((matrix_transpose_data_j_enable = '1' or matrix_transpose_start = '1') and (unsigned(index_j_loop) < unsigned(matrix_transpose_size_j_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit MATRIX_TRANSPOSE_SECOND_RUN when matrix_transpose_ready = '1';

        end loop MATRIX_TRANSPOSE_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_TENSOR_CONVOLUTION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TENSOR_CONVOLUTION_TEST                          ";

      tensor_convolution_size_a_i_in <= FOUR_CONTROL;
      tensor_convolution_size_a_j_in <= FOUR_CONTROL;
      tensor_convolution_size_a_k_in <= FOUR_CONTROL;
      tensor_convolution_size_b_i_in <= FOUR_CONTROL;
      tensor_convolution_size_b_j_in <= FOUR_CONTROL;
      tensor_convolution_size_b_k_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_TENSOR_CONVOLUTION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_CONVOLUTION_CASE 0                        ";

        -- Initialize the operand streams and indices for this case.
        tensor_convolution_data_a_in <= ZERO_DATA;
        tensor_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_CONVOLUTION_FIRST_RUN : loop

          if (tensor_convolution_data_i_enable = '1' and tensor_convolution_data_j_enable = '1' and tensor_convolution_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_i_enable <= '1';
            tensor_convolution_data_a_in_j_enable <= '1';
            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_i_enable <= '1';
            tensor_convolution_data_b_in_j_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          elsif (tensor_convolution_data_i_enable = '1' and tensor_convolution_data_j_enable = '1' and tensor_convolution_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_i_enable <= '1';
            tensor_convolution_data_a_in_j_enable <= '1';
            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_i_enable <= '1';
            tensor_convolution_data_b_in_j_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          elsif (tensor_convolution_data_j_enable = '1' and tensor_convolution_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_j_enable <= '1';
            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_j_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          elsif (tensor_convolution_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          else
            tensor_convolution_data_a_in_i_enable <= '0';
            tensor_convolution_data_a_in_j_enable <= '0';
            tensor_convolution_data_a_in_k_enable <= '0';
            tensor_convolution_data_b_in_i_enable <= '0';
            tensor_convolution_data_b_in_j_enable <= '0';
            tensor_convolution_data_b_in_k_enable <= '0';
          end if;

          if (tensor_convolution_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_convolution_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_convolution_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_convolution_data_k_enable = '1' or tensor_convolution_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_CONVOLUTION_FIRST_RUN when tensor_convolution_ready = '1';

        end loop TENSOR_CONVOLUTION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_TENSOR_CONVOLUTION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_CONVOLUTION_CASE 1                        ";

        -- Initialize the operand streams and indices for this case.
        tensor_convolution_data_a_in <= ZERO_DATA;
        tensor_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_CONVOLUTION_SECOND_RUN : loop

          if (tensor_convolution_data_i_enable = '1' and tensor_convolution_data_j_enable = '1' and tensor_convolution_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_i_enable <= '1';
            tensor_convolution_data_a_in_j_enable <= '1';
            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_i_enable <= '1';
            tensor_convolution_data_b_in_j_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          elsif (tensor_convolution_data_i_enable = '1' and tensor_convolution_data_j_enable = '1' and tensor_convolution_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_i_enable <= '1';
            tensor_convolution_data_a_in_j_enable <= '1';
            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_i_enable <= '1';
            tensor_convolution_data_b_in_j_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          elsif (tensor_convolution_data_j_enable = '1' and tensor_convolution_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_j_enable <= '1';
            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_j_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          elsif (tensor_convolution_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_convolution_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_convolution_data_b_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_convolution_data_a_in_k_enable <= '1';
            tensor_convolution_data_b_in_k_enable <= '1';
          else
            tensor_convolution_data_a_in_i_enable <= '0';
            tensor_convolution_data_a_in_j_enable <= '0';
            tensor_convolution_data_a_in_k_enable <= '0';
            tensor_convolution_data_b_in_i_enable <= '0';
            tensor_convolution_data_b_in_j_enable <= '0';
            tensor_convolution_data_b_in_k_enable <= '0';
          end if;

          if (tensor_convolution_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_convolution_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_convolution_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_convolution_data_k_enable = '1' or tensor_convolution_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_convolution_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_CONVOLUTION_SECOND_RUN when tensor_convolution_ready = '1';

        end loop TENSOR_CONVOLUTION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_TENSOR_MATRIX_CONVOLUTION_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TENSOR_MATRIX_CONVOLUT_TEST                      ";

      tensor_matrix_convolution_size_a_i_in <= FOUR_CONTROL;
      tensor_matrix_convolution_size_a_j_in <= FOUR_CONTROL;
      tensor_matrix_convolution_size_a_k_in <= FOUR_CONTROL;
      tensor_matrix_convolution_size_b_i_in <= FOUR_CONTROL;
      tensor_matrix_convolution_size_b_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_TENSOR_MATRIX_CONVOLUTION_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_MATRIX_CONVOLUTION_CASE 0                 ";

        -- Initialize the operand streams and indices for this case.
        tensor_matrix_convolution_data_a_in <= ZERO_DATA;
        tensor_matrix_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_MATRIX_CONVOLUTION_FIRST_RUN : loop

          if (tensor_matrix_convolution_data_i_enable = '1' and tensor_matrix_convolution_data_j_enable = '1' and tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_i_enable <= '1';
            tensor_matrix_convolution_data_a_in_j_enable <= '1';
            tensor_matrix_convolution_data_a_in_k_enable <= '1';
            tensor_matrix_convolution_data_b_in_i_enable <= '1';
            tensor_matrix_convolution_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_convolution_data_i_enable = '1' and tensor_matrix_convolution_data_j_enable = '1' and tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_i_enable <= '1';
            tensor_matrix_convolution_data_a_in_j_enable <= '1';
            tensor_matrix_convolution_data_a_in_k_enable <= '1';
            tensor_matrix_convolution_data_b_in_i_enable <= '1';
            tensor_matrix_convolution_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_convolution_data_j_enable = '1' and tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_j_enable <= '1';
            tensor_matrix_convolution_data_a_in_k_enable <= '1';
            tensor_matrix_convolution_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_k_enable <= '1';
          else
            tensor_matrix_convolution_data_a_in_i_enable <= '0';
            tensor_matrix_convolution_data_a_in_j_enable <= '0';
            tensor_matrix_convolution_data_a_in_k_enable <= '0';
            tensor_matrix_convolution_data_b_in_i_enable <= '0';
            tensor_matrix_convolution_data_b_in_j_enable <= '0';
          end if;

          if (tensor_matrix_convolution_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_convolution_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_convolution_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_matrix_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_matrix_convolution_data_k_enable = '1' or tensor_matrix_convolution_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_MATRIX_CONVOLUTION_FIRST_RUN when tensor_matrix_convolution_ready = '1';

        end loop TENSOR_MATRIX_CONVOLUTION_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_TENSOR_MATRIX_CONVOLUTION_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_MATRIX_CONVOLUTION_CASE 1                 ";

        -- Initialize the operand streams and indices for this case.
        tensor_matrix_convolution_data_a_in <= ZERO_DATA;
        tensor_matrix_convolution_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_MATRIX_CONVOLUTION_SECOND_RUN : loop

          if (tensor_matrix_convolution_data_i_enable = '1' and tensor_matrix_convolution_data_j_enable = '1' and tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_i_enable <= '1';
            tensor_matrix_convolution_data_a_in_j_enable <= '1';
            tensor_matrix_convolution_data_a_in_k_enable <= '1';
            tensor_matrix_convolution_data_b_in_i_enable <= '1';
            tensor_matrix_convolution_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_convolution_data_i_enable = '1' and tensor_matrix_convolution_data_j_enable = '1' and tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_i_enable <= '1';
            tensor_matrix_convolution_data_a_in_j_enable <= '1';
            tensor_matrix_convolution_data_a_in_k_enable <= '1';
            tensor_matrix_convolution_data_b_in_i_enable <= '1';
            tensor_matrix_convolution_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_convolution_data_j_enable = '1' and tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_j_enable <= '1';
            tensor_matrix_convolution_data_a_in_k_enable <= '1';
            tensor_matrix_convolution_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_convolution_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_matrix_convolution_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_convolution_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_convolution_data_a_in_k_enable <= '1';
          else
            tensor_matrix_convolution_data_a_in_i_enable <= '0';
            tensor_matrix_convolution_data_a_in_j_enable <= '0';
            tensor_matrix_convolution_data_a_in_k_enable <= '0';
            tensor_matrix_convolution_data_b_in_i_enable <= '0';
            tensor_matrix_convolution_data_b_in_j_enable <= '0';
          end if;

          if (tensor_matrix_convolution_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_convolution_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_matrix_convolution_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_convolution_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_matrix_convolution_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_matrix_convolution_data_k_enable = '1' or tensor_matrix_convolution_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_matrix_convolution_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_MATRIX_CONVOLUTION_SECOND_RUN when tensor_matrix_convolution_ready = '1';

        end loop TENSOR_MATRIX_CONVOLUTION_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_TENSOR_INVERSE_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TENSOR_INVERSE_TEST                              ";

      tensor_inverse_size_i_in <= FOUR_CONTROL;
      tensor_inverse_size_j_in <= FOUR_CONTROL;
      tensor_inverse_size_k_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_TENSOR_INVERSE_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_INVERSE_CASE 0                            ";

        -- Initialize the operand streams and indices for this case.
        tensor_inverse_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_INVERSE_FIRST_RUN : loop

          if (tensor_inverse_data_i_enable = '1' and tensor_inverse_data_j_enable = '1' and tensor_inverse_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_i_enable <= '1';
            tensor_inverse_data_in_j_enable <= '1';
            tensor_inverse_data_in_k_enable <= '1';
          elsif (tensor_inverse_data_i_enable = '1' and tensor_inverse_data_j_enable = '1' and tensor_inverse_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_i_enable <= '1';
            tensor_inverse_data_in_j_enable <= '1';
            tensor_inverse_data_in_k_enable <= '1';
          elsif (tensor_inverse_data_j_enable = '1' and tensor_inverse_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_j_enable <= '1';
            tensor_inverse_data_in_k_enable <= '1';
          elsif (tensor_inverse_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_k_enable <= '1';
          else
            tensor_inverse_data_in_i_enable <= '0';
            tensor_inverse_data_in_j_enable <= '0';
            tensor_inverse_data_in_k_enable <= '0';
          end if;

          if (tensor_inverse_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_inverse_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_inverse_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_inverse_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_inverse_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_inverse_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_inverse_data_k_enable = '1' or tensor_inverse_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_INVERSE_FIRST_RUN when tensor_inverse_ready = '1';

        end loop TENSOR_INVERSE_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_TENSOR_INVERSE_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_INVERSE_CASE 1                            ";

        -- Initialize the operand streams and indices for this case.
        tensor_inverse_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_INVERSE_SECOND_RUN : loop

          if (tensor_inverse_data_i_enable = '1' and tensor_inverse_data_j_enable = '1' and tensor_inverse_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_i_enable <= '1';
            tensor_inverse_data_in_j_enable <= '1';
            tensor_inverse_data_in_k_enable <= '1';
          elsif (tensor_inverse_data_i_enable = '1' and tensor_inverse_data_j_enable = '1' and tensor_inverse_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_i_enable <= '1';
            tensor_inverse_data_in_j_enable <= '1';
            tensor_inverse_data_in_k_enable <= '1';
          elsif (tensor_inverse_data_j_enable = '1' and tensor_inverse_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_j_enable <= '1';
            tensor_inverse_data_in_k_enable <= '1';
          elsif (tensor_inverse_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_inverse_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_inverse_data_in_k_enable <= '1';
          else
            tensor_inverse_data_in_i_enable <= '0';
            tensor_inverse_data_in_j_enable <= '0';
            tensor_inverse_data_in_k_enable <= '0';
          end if;

          if (tensor_inverse_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_inverse_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_inverse_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_inverse_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_inverse_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_inverse_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_inverse_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_inverse_data_k_enable = '1' or tensor_inverse_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_inverse_size_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_INVERSE_SECOND_RUN when tensor_inverse_ready = '1';

        end loop TENSOR_INVERSE_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_TENSOR_PRODUCT_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TENSOR_PRODUCT_TEST                              ";

      tensor_product_size_a_i_in <= FOUR_CONTROL;
      tensor_product_size_a_j_in <= FOUR_CONTROL;
      tensor_product_size_a_k_in <= FOUR_CONTROL;
      tensor_product_size_b_i_in <= FOUR_CONTROL;
      tensor_product_size_b_j_in <= FOUR_CONTROL;
      tensor_product_size_b_k_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_TENSOR_PRODUCT_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_PRODUCT_CASE 0                            ";

        -- Initialize the operand streams and indices for this case.
        tensor_product_data_a_in <= ZERO_DATA;
        tensor_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_PRODUCT_FIRST_RUN : loop

          if (tensor_product_data_i_enable = '1' and tensor_product_data_j_enable = '1' and tensor_product_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_i_enable <= '1';
            tensor_product_data_a_in_j_enable <= '1';
            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_i_enable <= '1';
            tensor_product_data_b_in_j_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          elsif (tensor_product_data_i_enable = '1' and tensor_product_data_j_enable = '1' and tensor_product_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_i_enable <= '1';
            tensor_product_data_a_in_j_enable <= '1';
            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_i_enable <= '1';
            tensor_product_data_b_in_j_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          elsif (tensor_product_data_j_enable = '1' and tensor_product_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_j_enable <= '1';
            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_j_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          elsif (tensor_product_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          else
            tensor_product_data_a_in_i_enable <= '0';
            tensor_product_data_a_in_j_enable <= '0';
            tensor_product_data_a_in_k_enable <= '0';
            tensor_product_data_b_in_i_enable <= '0';
            tensor_product_data_b_in_j_enable <= '0';
            tensor_product_data_b_in_k_enable <= '0';
          end if;

          if (tensor_product_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_product_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_product_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_product_data_k_enable = '1' or tensor_product_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_PRODUCT_FIRST_RUN when tensor_product_ready = '1';

        end loop TENSOR_PRODUCT_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_TENSOR_PRODUCT_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_PRODUCT_CASE 1                            ";

        -- Initialize the operand streams and indices for this case.
        tensor_product_data_a_in <= ZERO_DATA;
        tensor_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_PRODUCT_SECOND_RUN : loop

          if (tensor_product_data_i_enable = '1' and tensor_product_data_j_enable = '1' and tensor_product_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_i_enable <= '1';
            tensor_product_data_a_in_j_enable <= '1';
            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_i_enable <= '1';
            tensor_product_data_b_in_j_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          elsif (tensor_product_data_i_enable = '1' and tensor_product_data_j_enable = '1' and tensor_product_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_i_enable <= '1';
            tensor_product_data_a_in_j_enable <= '1';
            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_i_enable <= '1';
            tensor_product_data_b_in_j_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          elsif (tensor_product_data_j_enable = '1' and tensor_product_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_j_enable <= '1';
            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_j_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          elsif (tensor_product_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_product_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_product_data_b_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_product_data_a_in_k_enable <= '1';
            tensor_product_data_b_in_k_enable <= '1';
          else
            tensor_product_data_a_in_i_enable <= '0';
            tensor_product_data_a_in_j_enable <= '0';
            tensor_product_data_a_in_k_enable <= '0';
            tensor_product_data_b_in_i_enable <= '0';
            tensor_product_data_b_in_j_enable <= '0';
            tensor_product_data_b_in_k_enable <= '0';
          end if;

          if (tensor_product_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_product_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_product_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_product_data_k_enable = '1' or tensor_product_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_product_size_b_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_PRODUCT_SECOND_RUN when tensor_product_ready = '1';

        end loop TENSOR_PRODUCT_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_TENSOR_MATRIX_PRODUCT_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TENSOR_MATRIX_PRODUCT_TEST                       ";

      tensor_matrix_product_size_a_i_in <= FOUR_CONTROL;
      tensor_matrix_product_size_a_j_in <= FOUR_CONTROL;
      tensor_matrix_product_size_a_k_in <= FOUR_CONTROL;
      tensor_matrix_product_size_b_i_in <= FOUR_CONTROL;
      tensor_matrix_product_size_b_j_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_TENSOR_MATRIX_PRODUCT_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_MATRIX_PRODUCT_CASE 0                     ";

        -- Initialize the operand streams and indices for this case.
        tensor_matrix_product_data_a_in <= ZERO_DATA;
        tensor_matrix_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_MATRIX_PRODUCT_FIRST_RUN : loop

          if (tensor_matrix_product_data_i_enable = '1' and tensor_matrix_product_data_j_enable = '1' and tensor_matrix_product_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_i_enable <= '1';
            tensor_matrix_product_data_a_in_j_enable <= '1';
            tensor_matrix_product_data_a_in_k_enable <= '1';
            tensor_matrix_product_data_b_in_i_enable <= '1';
            tensor_matrix_product_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_product_data_i_enable = '1' and tensor_matrix_product_data_j_enable = '1' and tensor_matrix_product_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_i_enable <= '1';
            tensor_matrix_product_data_a_in_j_enable <= '1';
            tensor_matrix_product_data_a_in_k_enable <= '1';
            tensor_matrix_product_data_b_in_i_enable <= '1';
            tensor_matrix_product_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_product_data_j_enable = '1' and tensor_matrix_product_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_j_enable <= '1';
            tensor_matrix_product_data_a_in_k_enable <= '1';
            tensor_matrix_product_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_product_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_k_enable <= '1';
          else
            tensor_matrix_product_data_a_in_i_enable <= '0';
            tensor_matrix_product_data_a_in_j_enable <= '0';
            tensor_matrix_product_data_a_in_k_enable <= '0';
            tensor_matrix_product_data_b_in_i_enable <= '0';
            tensor_matrix_product_data_b_in_j_enable <= '0';
          end if;

          if (tensor_matrix_product_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_product_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_product_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_matrix_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_matrix_product_data_k_enable = '1' or tensor_matrix_product_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_MATRIX_PRODUCT_FIRST_RUN when tensor_matrix_product_ready = '1';

        end loop TENSOR_MATRIX_PRODUCT_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_TENSOR_MATRIX_PRODUCT_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_MATRIX_PRODUCT_CASE 1                     ";

        -- Initialize the operand streams and indices for this case.
        tensor_matrix_product_data_a_in <= ZERO_DATA;
        tensor_matrix_product_data_b_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_MATRIX_PRODUCT_SECOND_RUN : loop

          if (tensor_matrix_product_data_i_enable = '1' and tensor_matrix_product_data_j_enable = '1' and tensor_matrix_product_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_i_enable <= '1';
            tensor_matrix_product_data_a_in_j_enable <= '1';
            tensor_matrix_product_data_a_in_k_enable <= '1';
            tensor_matrix_product_data_b_in_i_enable <= '1';
            tensor_matrix_product_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_product_data_i_enable = '1' and tensor_matrix_product_data_j_enable = '1' and tensor_matrix_product_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_i_enable <= '1';
            tensor_matrix_product_data_a_in_j_enable <= '1';
            tensor_matrix_product_data_a_in_k_enable <= '1';
            tensor_matrix_product_data_b_in_i_enable <= '1';
            tensor_matrix_product_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_product_data_j_enable = '1' and tensor_matrix_product_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_j_enable <= '1';
            tensor_matrix_product_data_a_in_k_enable <= '1';
            tensor_matrix_product_data_b_in_j_enable <= '1';
          elsif (tensor_matrix_product_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_matrix_product_data_a_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));
            tensor_matrix_product_data_b_in <= MATRIX_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)));

            tensor_matrix_product_data_a_in_k_enable <= '1';
          else
            tensor_matrix_product_data_a_in_i_enable <= '0';
            tensor_matrix_product_data_a_in_j_enable <= '0';
            tensor_matrix_product_data_a_in_k_enable <= '0';
            tensor_matrix_product_data_b_in_i_enable <= '0';
            tensor_matrix_product_data_b_in_j_enable <= '0';
          end if;

          if (tensor_matrix_product_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_product_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_matrix_product_size_a_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_matrix_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_matrix_product_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_matrix_product_size_a_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_matrix_product_data_k_enable = '1' or tensor_matrix_product_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_matrix_product_size_a_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_MATRIX_PRODUCT_SECOND_RUN when tensor_matrix_product_ready = '1';

        end loop TENSOR_MATRIX_PRODUCT_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    if (STIMULUS_ACCELERATOR_TENSOR_TRANSPOSE_TEST) then
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TENSOR_TRANSPOSE_TEST                            ";

      tensor_transpose_size_i_in <= FOUR_CONTROL;
      tensor_transpose_size_j_in <= FOUR_CONTROL;
      tensor_transpose_size_k_in <= FOUR_CONTROL;

      if (STIMULUS_ACCELERATOR_TENSOR_TRANSPOSE_CASE_0) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_TRANSPOSE_CASE 0                          ";

        -- Initialize the operand streams and indices for this case.
        tensor_transpose_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_TRANSPOSE_FIRST_RUN : loop

          if (tensor_transpose_data_i_enable = '1' and tensor_transpose_data_j_enable = '1' and tensor_transpose_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_i_enable <= '1';
            tensor_transpose_data_in_j_enable <= '1';
            tensor_transpose_data_in_k_enable <= '1';
          elsif (tensor_transpose_data_i_enable = '1' and tensor_transpose_data_j_enable = '1' and tensor_transpose_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_i_enable <= '1';
            tensor_transpose_data_in_j_enable <= '1';
            tensor_transpose_data_in_k_enable <= '1';
          elsif (tensor_transpose_data_j_enable = '1' and tensor_transpose_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_j_enable <= '1';
            tensor_transpose_data_in_k_enable <= '1';
          elsif (tensor_transpose_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_A(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_k_enable <= '1';
          else
            tensor_transpose_data_in_i_enable <= '0';
            tensor_transpose_data_in_j_enable <= '0';
            tensor_transpose_data_in_k_enable <= '0';
          end if;

          if (tensor_transpose_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_transpose_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_transpose_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_transpose_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_transpose_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_transpose_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_transpose_data_k_enable = '1' or tensor_transpose_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_TRANSPOSE_FIRST_RUN when tensor_transpose_ready = '1';

        end loop TENSOR_TRANSPOSE_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_TENSOR_TRANSPOSE_CASE_1) then
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_TENSOR_TRANSPOSE_CASE 1                          ";

        -- Initialize the operand streams and indices for this case.
        tensor_transpose_data_in <= ZERO_DATA;

        index_i_loop <= ZERO_CONTROL;
        index_j_loop <= ZERO_CONTROL;
        index_k_loop <= ZERO_CONTROL;

        TENSOR_TRANSPOSE_SECOND_RUN : loop

          if (tensor_transpose_data_i_enable = '1' and tensor_transpose_data_j_enable = '1' and tensor_transpose_data_k_enable = '1' and unsigned(index_i_loop) = unsigned(ZERO_CONTROL) and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_i_enable <= '1';
            tensor_transpose_data_in_j_enable <= '1';
            tensor_transpose_data_in_k_enable <= '1';
          elsif (tensor_transpose_data_i_enable = '1' and tensor_transpose_data_j_enable = '1' and tensor_transpose_data_k_enable = '1' and unsigned(index_j_loop) = unsigned(ZERO_CONTROL) and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_i_enable <= '1';
            tensor_transpose_data_in_j_enable <= '1';
            tensor_transpose_data_in_k_enable <= '1';
          elsif (tensor_transpose_data_j_enable = '1' and tensor_transpose_data_k_enable = '1' and unsigned(index_k_loop) = unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_j_enable <= '1';
            tensor_transpose_data_in_k_enable <= '1';
          elsif (tensor_transpose_data_k_enable = '1' and unsigned(index_k_loop) > unsigned(ZERO_CONTROL)) then
            tensor_transpose_data_in <= TENSOR_SAMPLE_B(to_integer(unsigned(index_i_loop)), to_integer(unsigned(index_j_loop)), to_integer(unsigned(index_k_loop)));

            tensor_transpose_data_in_k_enable <= '1';
          else
            tensor_transpose_data_in_i_enable <= '0';
            tensor_transpose_data_in_j_enable <= '0';
            tensor_transpose_data_in_k_enable <= '0';
          end if;

          if (tensor_transpose_data_k_enable = '1' and (unsigned(index_i_loop) = unsigned(tensor_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_transpose_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= ZERO_CONTROL;
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_transpose_data_k_enable = '1' and (unsigned(index_i_loop) < unsigned(tensor_transpose_size_i_in) - unsigned(ONE_CONTROL)) and (unsigned(index_j_loop) = unsigned(tensor_transpose_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
            index_j_loop <= ZERO_CONTROL;
            index_k_loop <= ZERO_CONTROL;
          elsif (tensor_transpose_data_k_enable = '1' and (unsigned(index_j_loop) < unsigned(tensor_transpose_size_j_in) - unsigned(ONE_CONTROL)) and (unsigned(index_k_loop) = unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_j_loop <= std_logic_vector(unsigned(index_j_loop) + unsigned(ONE_CONTROL));
            index_k_loop <= ZERO_CONTROL;
          elsif ((tensor_transpose_data_k_enable = '1' or tensor_transpose_start = '1') and (unsigned(index_k_loop) < unsigned(tensor_transpose_size_k_in) - unsigned(ONE_CONTROL))) then
            index_k_loop <= std_logic_vector(unsigned(index_k_loop) + unsigned(ONE_CONTROL));
          end if;

          wait until rising_edge(clk_int);

          exit TENSOR_TRANSPOSE_SECOND_RUN when tensor_transpose_ready = '1';

        end loop TENSOR_TRANSPOSE_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    -- Use the final assertion to stop the stimulus sequence.
    a_end_of_test : assert false
      report "END OF TEST"
      severity failure;

  end process p_main_test;

end architecture accelerator_algebra_stimulus_architecture;
