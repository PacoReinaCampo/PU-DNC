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

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_math_vhdl_pkg.all;

-- Share algebra stimulus declarations with the test driver.
package accelerator_algebra_pkg is

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------

  -- SYSTEM-SIZE

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- SYSTEM-SIZE
  constant X : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- x in 0 to X-1
  constant Y : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- y in 0 to Y-1
  constant N : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- j in 0 to N-1
  constant W : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- k in 0 to W-1
  constant L : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- l in 0 to L-1
  constant R : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- i in 0 to R-1

  -- Seeds for the tensor sample a sequence.
  constant TENSOR_SAMPLE_A_SEED1 : integer := 1;
  constant TENSOR_SAMPLE_A_SEED2 : integer := 2;

  -- Seeds for the tensor sample b sequence.
  constant TENSOR_SAMPLE_B_SEED1 : integer := 3;
  constant TENSOR_SAMPLE_B_SEED2 : integer := 4;

  -- Seeds for the matrix sample a sequence.
  constant MATRIX_SAMPLE_A_SEED1 : integer := 5;
  constant MATRIX_SAMPLE_A_SEED2 : integer := 6;

  -- Seeds for the matrix sample b sequence.
  constant MATRIX_SAMPLE_B_SEED1 : integer := 7;
  constant MATRIX_SAMPLE_B_SEED2 : integer := 8;

  -- Seeds for the vector sample a sequence.
  constant VECTOR_SAMPLE_A_SEED1 : integer := 9;
  constant VECTOR_SAMPLE_A_SEED2 : integer := 10;

  -- Seeds for the vector sample b sequence.
  constant VECTOR_SAMPLE_B_SEED1 : integer := 11;
  constant VECTOR_SAMPLE_B_SEED2 : integer := 12;

  -- Seeds for the scalar sample a sequence.
  constant SCALAR_SAMPLE_A_SEED1 : integer := 13;
  constant SCALAR_SAMPLE_A_SEED2 : integer := 14;

  -- Seeds for the scalar sample b sequence.
  constant SCALAR_SAMPLE_B_SEED1 : integer := 15;
  constant SCALAR_SAMPLE_B_SEED2 : integer := 16;

  -- Float Buffer
  constant TENSOR_SAMPLE_A : tensor_buffer := tensor_randomness_generation(CONTROL_SIZE, CONTROL_SIZE, CONTROL_SIZE, TENSOR_SAMPLE_A_SEED1, TENSOR_SAMPLE_A_SEED2);
  constant TENSOR_SAMPLE_B : tensor_buffer := tensor_randomness_generation(CONTROL_SIZE, CONTROL_SIZE, CONTROL_SIZE, TENSOR_SAMPLE_A_SEED1, TENSOR_SAMPLE_A_SEED2);

  -- Test operands for matrix operations.
  constant MATRIX_SAMPLE_A : matrix_buffer := matrix_randomness_generation(CONTROL_SIZE, CONTROL_SIZE, MATRIX_SAMPLE_A_SEED1, MATRIX_SAMPLE_A_SEED2);
  constant MATRIX_SAMPLE_B : matrix_buffer := matrix_randomness_generation(CONTROL_SIZE, CONTROL_SIZE, MATRIX_SAMPLE_A_SEED1, MATRIX_SAMPLE_A_SEED2);

  -- Test operands for vector operations.
  constant VECTOR_SAMPLE_A : vector_buffer := vector_randomness_generation(CONTROL_SIZE, VECTOR_SAMPLE_A_SEED1, VECTOR_SAMPLE_A_SEED2);
  constant VECTOR_SAMPLE_B : vector_buffer := vector_randomness_generation(CONTROL_SIZE, VECTOR_SAMPLE_B_SEED1, VECTOR_SAMPLE_B_SEED2);

  -- Test operands for scalar operations.
  constant SCALAR_SAMPLE_A : std_logic_vector(DATA_SIZE - 1 downto 0) := scalar_randomness_generation(SCALAR_SAMPLE_A_SEED1, SCALAR_SAMPLE_A_SEED2);
  constant SCALAR_SAMPLE_B : std_logic_vector(DATA_SIZE - 1 downto 0) := scalar_randomness_generation(SCALAR_SAMPLE_B_SEED1, SCALAR_SAMPLE_B_SEED2);

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

  -- Expose the current test and case names in waveforms.
  signal monitor_test : string(70 downto 1) := "                                                                      ";
  signal monitor_case : string(70 downto 1) := "                                                                      ";

  -- VECTOR-FUNCTIONALITY
  signal stimulus_accelerator_dot_product_test              : boolean := false;
  signal stimulus_accelerator_vector_convolution_test       : boolean := false;
  signal stimulus_accelerator_vector_cosine_similarity_test : boolean := false;
  signal stimulus_accelerator_vector_multiplication_test    : boolean := false;
  signal stimulus_accelerator_vector_summation_test         : boolean := false;
  signal stimulus_accelerator_vector_module_test            : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_dot_product_case_0              : boolean := false;
  signal stimulus_accelerator_vector_convolution_case_0       : boolean := false;
  signal stimulus_accelerator_vector_cosine_similarity_case_0 : boolean := false;
  signal stimulus_accelerator_vector_multiplication_case_0    : boolean := false;
  signal stimulus_accelerator_vector_summation_case_0         : boolean := false;
  signal stimulus_accelerator_vector_module_case_0            : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_dot_product_case_1              : boolean := false;
  signal stimulus_accelerator_vector_convolution_case_1       : boolean := false;
  signal stimulus_accelerator_vector_cosine_similarity_case_1 : boolean := false;
  signal stimulus_accelerator_vector_multiplication_case_1    : boolean := false;
  signal stimulus_accelerator_vector_summation_case_1         : boolean := false;
  signal stimulus_accelerator_vector_module_case_1            : boolean := false;

  -- MATRIX-FUNCTIONALITY
  signal stimulus_accelerator_matrix_convolution_test        : boolean := false;
  signal stimulus_accelerator_matrix_vector_convolution_test : boolean := false;
  signal stimulus_accelerator_matrix_inverse_test            : boolean := false;
  signal stimulus_accelerator_matrix_multiplication_test     : boolean := false;
  signal stimulus_accelerator_matrix_product_test            : boolean := false;
  signal stimulus_accelerator_matrix_vector_product_test     : boolean := false;
  signal stimulus_accelerator_matrix_summation_test          : boolean := false;
  signal stimulus_accelerator_matrix_transpose_test          : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_matrix_convolution_case_0        : boolean := false;
  signal stimulus_accelerator_matrix_vector_convolution_case_0 : boolean := false;
  signal stimulus_accelerator_matrix_inverse_case_0            : boolean := false;
  signal stimulus_accelerator_matrix_multiplication_case_0     : boolean := false;
  signal stimulus_accelerator_matrix_product_case_0            : boolean := false;
  signal stimulus_accelerator_matrix_vector_product_case_0     : boolean := false;
  signal stimulus_accelerator_matrix_summation_case_0          : boolean := false;
  signal stimulus_accelerator_matrix_transpose_case_0          : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_matrix_convolution_case_1        : boolean := false;
  signal stimulus_accelerator_matrix_vector_convolution_case_1 : boolean := false;
  signal stimulus_accelerator_matrix_inverse_case_1            : boolean := false;
  signal stimulus_accelerator_matrix_multiplication_case_1     : boolean := false;
  signal stimulus_accelerator_matrix_product_case_1            : boolean := false;
  signal stimulus_accelerator_matrix_vector_product_case_1     : boolean := false;
  signal stimulus_accelerator_matrix_summation_case_1          : boolean := false;
  signal stimulus_accelerator_matrix_transpose_case_1          : boolean := false;

  -- TENSOR-FUNCTIONALITY
  signal stimulus_accelerator_tensor_convolution_test        : boolean := false;
  signal stimulus_accelerator_tensor_matrix_convolution_test : boolean := false;
  signal stimulus_accelerator_tensor_inverse_test            : boolean := false;
  signal stimulus_accelerator_tensor_product_test            : boolean := false;
  signal stimulus_accelerator_tensor_matrix_product_test     : boolean := false;
  signal stimulus_accelerator_tensor_transpose_test          : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_tensor_convolution_case_0        : boolean := false;
  signal stimulus_accelerator_tensor_matrix_convolution_case_0 : boolean := false;
  signal stimulus_accelerator_tensor_inverse_case_0            : boolean := false;
  signal stimulus_accelerator_tensor_product_case_0            : boolean := false;
  signal stimulus_accelerator_tensor_matrix_product_case_0     : boolean := false;
  signal stimulus_accelerator_tensor_transpose_case_0          : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_tensor_convolution_case_1        : boolean := false;
  signal stimulus_accelerator_tensor_matrix_convolution_case_1 : boolean := false;
  signal stimulus_accelerator_tensor_inverse_case_1            : boolean := false;
  signal stimulus_accelerator_tensor_product_case_1            : boolean := false;
  signal stimulus_accelerator_tensor_matrix_product_case_1     : boolean := false;
  signal stimulus_accelerator_tensor_transpose_case_1          : boolean := false;

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component accelerator_algebra_stimulus is
    generic (
      -- SYSTEM-SIZE
      DATA_SIZE    : integer := 128;
      CONTROL_SIZE : integer := 4;

      X : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- x in 0 to X-1
      Y : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- y in 0 to Y-1
      N : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- j in 0 to N-1
      W : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- k in 0 to W-1
      L : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- l in 0 to L-1
      R : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE))  -- i in 0 to R-1
    );
    port (
      -- Clock the fixture and synchronize request and response sampling.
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

      -- Qualify input transfers for the matrix inverse path.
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

      -- Qualify input transfers for the tensor inverse path.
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
  end component;

------------------------------------------------------------------------------
-- Functions
------------------------------------------------------------------------------

end accelerator_algebra_pkg;
