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

-- Share integer stimulus declarations with the test driver.
package accelerator_integer_pkg is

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

  -- Integer Buffer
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

  -- SCALAR-FUNCTIONALITY
  signal stimulus_accelerator_scalar_integer_adder_test      : boolean := false;
  signal stimulus_accelerator_scalar_integer_multiplier_test : boolean := false;
  signal stimulus_accelerator_scalar_integer_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_scalar_integer_adder_case_0      : boolean := false;
  signal stimulus_accelerator_scalar_integer_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_scalar_integer_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_scalar_integer_adder_case_1      : boolean := false;
  signal stimulus_accelerator_scalar_integer_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_scalar_integer_divider_case_1    : boolean := false;

  -- VECTOR-FUNCTIONALITY
  signal stimulus_accelerator_vector_integer_adder_test      : boolean := false;
  signal stimulus_accelerator_vector_integer_multiplier_test : boolean := false;
  signal stimulus_accelerator_vector_integer_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_vector_integer_adder_case_0      : boolean := false;
  signal stimulus_accelerator_vector_integer_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_vector_integer_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_vector_integer_adder_case_1      : boolean := false;
  signal stimulus_accelerator_vector_integer_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_vector_integer_divider_case_1    : boolean := false;

  -- MATRIX-FUNCTIONALITY
  signal stimulus_accelerator_matrix_integer_adder_test      : boolean := false;
  signal stimulus_accelerator_matrix_integer_multiplier_test : boolean := false;
  signal stimulus_accelerator_matrix_integer_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_matrix_integer_adder_case_0      : boolean := false;
  signal stimulus_accelerator_matrix_integer_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_matrix_integer_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_matrix_integer_adder_case_1      : boolean := false;
  signal stimulus_accelerator_matrix_integer_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_matrix_integer_divider_case_1    : boolean := false;

  -- TENSOR-FUNCTIONALITY
  signal stimulus_accelerator_tensor_integer_adder_test      : boolean := false;
  signal stimulus_accelerator_tensor_integer_multiplier_test : boolean := false;
  signal stimulus_accelerator_tensor_integer_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_tensor_integer_adder_case_0      : boolean := false;
  signal stimulus_accelerator_tensor_integer_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_tensor_integer_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_tensor_integer_adder_case_1      : boolean := false;
  signal stimulus_accelerator_tensor_integer_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_tensor_integer_divider_case_1    : boolean := false;

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component accelerator_integer_stimulus is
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

      ------------------------------------------------------------------------------
      -- STIMULUS INTEGER SCALAR
      ------------------------------------------------------------------------------

      -- SCALAR ADDER
      -- Launch and completion handshake for scalar integer adder.
      scalar_integer_adder_start : out   std_logic;
      scalar_integer_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      scalar_integer_adder_operation : out   std_logic;

      -- Sample words for the scalar integer adder datapath.
      scalar_integer_adder_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_integer_adder_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the scalar integer adder datapath.
      scalar_integer_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_integer_adder_overflow_out : in    std_logic;

      -- SCALAR MULTIPLIER
      -- Launch and completion handshake for scalar integer multiplier.
      scalar_integer_multiplier_start : out   std_logic;
      scalar_integer_multiplier_ready : in    std_logic;

      -- Sample words for the scalar integer multiplier datapath.
      scalar_integer_multiplier_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_integer_multiplier_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the scalar integer multiplier datapath.
      scalar_integer_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_integer_multiplier_overflow_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- SCALAR DIVIDER
      -- Launch and completion handshake for scalar integer divider.
      scalar_integer_divider_start : out   std_logic;
      scalar_integer_divider_ready : in    std_logic;

      -- Sample words for the scalar integer divider datapath.
      scalar_integer_divider_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_integer_divider_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the scalar integer divider datapath.
      scalar_integer_divider_data_out      : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_integer_divider_remainder_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      ------------------------------------------------------------------------------
      -- STIMULUS INTEGER VECTOR
      ------------------------------------------------------------------------------

      -- VECTOR ADDER
      -- Launch and completion handshake for vector integer adder.
      vector_integer_adder_start : out   std_logic;
      vector_integer_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      vector_integer_adder_operation : out   std_logic;

      -- Qualify input transfers for the vector integer adder path.
      vector_integer_adder_data_a_in_enable : out   std_logic;
      vector_integer_adder_data_b_in_enable : out   std_logic;

      -- Qualify output transfers for the vector integer adder path.
      vector_integer_adder_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector integer adder.
      vector_integer_adder_size_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_integer_adder_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_integer_adder_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the vector integer adder datapath.
      vector_integer_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_integer_adder_overflow_out : in    std_logic;

      -- VECTOR MULTIPLIER
      -- Launch and completion handshake for vector integer multiplier.
      vector_integer_multiplier_start : out   std_logic;
      vector_integer_multiplier_ready : in    std_logic;

      -- Qualify input transfers for the vector integer multiplier path.
      vector_integer_multiplier_data_a_in_enable : out   std_logic;
      vector_integer_multiplier_data_b_in_enable : out   std_logic;

      -- Qualify output transfers for the vector integer multiplier path.
      vector_integer_multiplier_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector integer multiplier.
      vector_integer_multiplier_size_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_integer_multiplier_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_integer_multiplier_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the vector integer multiplier datapath.
      vector_integer_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_integer_multiplier_overflow_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- VECTOR DIVIDER
      -- Launch and completion handshake for vector integer divider.
      vector_integer_divider_start : out   std_logic;
      vector_integer_divider_ready : in    std_logic;

      -- Qualify input transfers for the vector integer divider path.
      vector_integer_divider_data_a_in_enable : out   std_logic;
      vector_integer_divider_data_b_in_enable : out   std_logic;

      -- Qualify output transfers for the vector integer divider path.
      vector_integer_divider_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector integer divider.
      vector_integer_divider_size_in   : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_integer_divider_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_integer_divider_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the vector integer divider datapath.
      vector_integer_divider_data_out      : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_integer_divider_remainder_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      ------------------------------------------------------------------------------
      -- STIMULUS INTEGER MATRIX
      ------------------------------------------------------------------------------

      -- MATRIX ADDER
      -- Launch and completion handshake for matrix integer adder.
      matrix_integer_adder_start : out   std_logic;
      matrix_integer_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      matrix_integer_adder_operation : out   std_logic;

      -- Qualify input transfers for the matrix integer adder path.
      matrix_integer_adder_data_a_in_i_enable : out   std_logic;
      matrix_integer_adder_data_a_in_j_enable : out   std_logic;
      matrix_integer_adder_data_b_in_i_enable : out   std_logic;
      matrix_integer_adder_data_b_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix integer adder path.
      matrix_integer_adder_data_out_i_enable : in    std_logic;
      matrix_integer_adder_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix integer adder.
      matrix_integer_adder_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_integer_adder_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_integer_adder_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_integer_adder_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the matrix integer adder datapath.
      matrix_integer_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_integer_adder_overflow_out : in    std_logic;

      -- MATRIX MULTIPLIER
      -- Launch and completion handshake for matrix integer multiplier.
      matrix_integer_multiplier_start : out   std_logic;
      matrix_integer_multiplier_ready : in    std_logic;

      -- Qualify input transfers for the matrix integer multiplier path.
      matrix_integer_multiplier_data_a_in_i_enable : out   std_logic;
      matrix_integer_multiplier_data_a_in_j_enable : out   std_logic;
      matrix_integer_multiplier_data_b_in_i_enable : out   std_logic;
      matrix_integer_multiplier_data_b_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix integer multiplier path.
      matrix_integer_multiplier_data_out_i_enable : in    std_logic;
      matrix_integer_multiplier_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix integer multiplier.
      matrix_integer_multiplier_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_integer_multiplier_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_integer_multiplier_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_integer_multiplier_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the matrix integer multiplier datapath.
      matrix_integer_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_integer_multiplier_overflow_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- MATRIX DIVIDER
      -- Launch and completion handshake for matrix integer divider.
      matrix_integer_divider_start : out   std_logic;
      matrix_integer_divider_ready : in    std_logic;

      -- Qualify input transfers for the matrix integer divider path.
      matrix_integer_divider_data_a_in_i_enable : out   std_logic;
      matrix_integer_divider_data_a_in_j_enable : out   std_logic;
      matrix_integer_divider_data_b_in_i_enable : out   std_logic;
      matrix_integer_divider_data_b_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix integer divider path.
      matrix_integer_divider_data_out_i_enable : in    std_logic;
      matrix_integer_divider_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix integer divider.
      matrix_integer_divider_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_integer_divider_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_integer_divider_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_integer_divider_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the matrix integer divider datapath.
      matrix_integer_divider_data_out      : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_integer_divider_remainder_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      ------------------------------------------------------------------------------
      -- STIMULUS INTEGER TENSOR
      ------------------------------------------------------------------------------

      -- TENSOR ADDER
      -- Launch and completion handshake for tensor integer adder.
      tensor_integer_adder_start : out   std_logic;
      tensor_integer_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      tensor_integer_adder_operation : out   std_logic;

      -- Qualify input transfers for the tensor integer adder path.
      tensor_integer_adder_data_a_in_i_enable : out   std_logic;
      tensor_integer_adder_data_a_in_j_enable : out   std_logic;
      tensor_integer_adder_data_a_in_k_enable : out   std_logic;
      tensor_integer_adder_data_b_in_i_enable : out   std_logic;
      tensor_integer_adder_data_b_in_j_enable : out   std_logic;
      tensor_integer_adder_data_b_in_k_enable : out   std_logic;

      -- Qualify output transfers for the tensor integer adder path.
      tensor_integer_adder_data_out_i_enable : in    std_logic;
      tensor_integer_adder_data_out_j_enable : in    std_logic;
      tensor_integer_adder_data_out_k_enable : in    std_logic;

      -- Operand dimensions and sample words for tensor integer adder.
      tensor_integer_adder_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_adder_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_adder_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_adder_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_integer_adder_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the tensor integer adder datapath.
      tensor_integer_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_integer_adder_overflow_out : in    std_logic;

      -- TENSOR MULTIPLIER
      -- Launch and completion handshake for tensor integer multiplier.
      tensor_integer_multiplier_start : out   std_logic;
      tensor_integer_multiplier_ready : in    std_logic;

      -- Qualify input transfers for the tensor integer multiplier path.
      tensor_integer_multiplier_data_a_in_i_enable : out   std_logic;
      tensor_integer_multiplier_data_a_in_j_enable : out   std_logic;
      tensor_integer_multiplier_data_a_in_k_enable : out   std_logic;
      tensor_integer_multiplier_data_b_in_i_enable : out   std_logic;
      tensor_integer_multiplier_data_b_in_j_enable : out   std_logic;
      tensor_integer_multiplier_data_b_in_k_enable : out   std_logic;

      -- Qualify output transfers for the tensor integer multiplier path.
      tensor_integer_multiplier_data_out_i_enable : in    std_logic;
      tensor_integer_multiplier_data_out_j_enable : in    std_logic;
      tensor_integer_multiplier_data_out_k_enable : in    std_logic;

      -- Operand dimensions and sample words for tensor integer multiplier.
      tensor_integer_multiplier_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_multiplier_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_multiplier_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_multiplier_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_integer_multiplier_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the tensor integer multiplier datapath.
      tensor_integer_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_integer_multiplier_overflow_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- TENSOR DIVIDER
      -- Launch and completion handshake for tensor integer divider.
      tensor_integer_divider_start : out   std_logic;
      tensor_integer_divider_ready : in    std_logic;

      -- Qualify input transfers for the tensor integer divider path.
      tensor_integer_divider_data_a_in_i_enable : out   std_logic;
      tensor_integer_divider_data_a_in_j_enable : out   std_logic;
      tensor_integer_divider_data_a_in_k_enable : out   std_logic;
      tensor_integer_divider_data_b_in_i_enable : out   std_logic;
      tensor_integer_divider_data_b_in_j_enable : out   std_logic;
      tensor_integer_divider_data_b_in_k_enable : out   std_logic;

      -- Qualify output transfers for the tensor integer divider path.
      tensor_integer_divider_data_out_i_enable : in    std_logic;
      tensor_integer_divider_data_out_j_enable : in    std_logic;
      tensor_integer_divider_data_out_k_enable : in    std_logic;

      -- Operand dimensions and sample words for tensor integer divider.
      tensor_integer_divider_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_divider_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_divider_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_integer_divider_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_integer_divider_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the tensor integer divider datapath.
      tensor_integer_divider_data_out      : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_integer_divider_remainder_out : in    std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component;

------------------------------------------------------------------------------
-- Functions
------------------------------------------------------------------------------

end accelerator_integer_pkg;
