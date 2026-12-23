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
  use work.model_arithmetic_vhdl_pkg.all;

-- Share fixed stimulus declarations with the test driver.
package model_fixed_pkg is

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

  -- FIXEDS
  -- Fixed-point operands encoded at the configured width.
  constant FIXED_P_ZERO  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"0000000000000000";
  constant FIXED_P_ONE   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"3FF199999999999A";
  constant FIXED_P_TWO   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"400199999999999A";
  constant FIXED_P_THREE : std_logic_vector(DATA_SIZE - 1 downto 0) := X"400A666666666666";
  constant FIXED_P_FOUR  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"401199999999999A";
  constant FIXED_P_FIVE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"4016000000000000";
  constant FIXED_P_SIX   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"401A666666666666";
  constant FIXED_P_SEVEN : std_logic_vector(DATA_SIZE - 1 downto 0) := X"401ECCCCCCCCCCCD";
  constant FIXED_P_EIGHT : std_logic_vector(DATA_SIZE - 1 downto 0) := X"402199999999999A";
  constant FIXED_P_NINE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"4023CCCCCCCCCCCD";
  constant FIXED_P_INF   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"7FF0000000000000";

  -- Fixed-point operands encoded at the configured width.
  constant FIXED_N_ZERO  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"8000000000000000";
  constant FIXED_N_ONE   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"BFF199999999999A";
  constant FIXED_N_TWO   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C00199999999999A";
  constant FIXED_N_THREE : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C00A666666666666";
  constant FIXED_N_FOUR  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C01199999999999A";
  constant FIXED_N_FIVE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C016000000000000";
  constant FIXED_N_SIX   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C01A666666666666";
  constant FIXED_N_SEVEN : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C01ECCCCCCCCCCCD";
  constant FIXED_N_EIGHT : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C02199999999999A";
  constant FIXED_N_NINE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C023CCCCCCCCCCCD";
  constant FIXED_N_INF   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"FFF0000000000000";

  -- Fixed Buffer
  constant TENSOR_SAMPLE_A : tensor_buffer := (((FIXED_P_TWO, FIXED_P_ONE, FIXED_P_THREE, FIXED_P_FOUR), (FIXED_P_TWO, FIXED_P_ONE, FIXED_P_ONE, FIXED_P_TWO), (FIXED_P_NINE, FIXED_P_ONE, FIXED_P_FOUR, FIXED_P_TWO), (FIXED_P_ONE, FIXED_P_SIX, FIXED_P_ONE, FIXED_P_TWO)), ((FIXED_P_FOUR, FIXED_P_NINE, FIXED_P_FOUR, FIXED_P_EIGHT), (FIXED_P_TWO, FIXED_P_TWO, FIXED_P_ONE, FIXED_P_ONE), (FIXED_P_THREE, FIXED_P_ONE, FIXED_P_SIX, FIXED_P_FIVE), (FIXED_P_FOUR, FIXED_P_FOUR, FIXED_P_FIVE, FIXED_P_EIGHT)), ((FIXED_P_EIGHT, FIXED_P_ONE, FIXED_P_SIX, FIXED_P_TWO), (FIXED_P_EIGHT, FIXED_P_FIVE, FIXED_P_SIX, FIXED_P_TWO), (FIXED_P_NINE, FIXED_P_ONE, FIXED_P_FIVE, FIXED_P_NINE), (FIXED_P_ONE, FIXED_P_FOUR, FIXED_P_ONE, FIXED_P_FOUR)), ((FIXED_P_ONE, FIXED_P_THREE, FIXED_P_ONE, FIXED_P_TWO), (FIXED_P_EIGHT, FIXED_P_FOUR, FIXED_P_ONE, FIXED_P_EIGHT), (FIXED_P_FIVE, FIXED_P_EIGHT, FIXED_P_THREE, FIXED_P_FOUR), (FIXED_P_ONE, FIXED_P_FOUR, FIXED_N_THREE, FIXED_P_EIGHT)));
  constant TENSOR_SAMPLE_B : tensor_buffer := (((FIXED_P_TWO, FIXED_P_FIVE, FIXED_P_THREE, FIXED_P_ONE), (FIXED_P_ONE, FIXED_P_FOUR, FIXED_P_ONE, FIXED_P_FOUR), (FIXED_P_TWO, FIXED_P_FOUR, FIXED_P_NINE, FIXED_P_EIGHT), (FIXED_P_FOUR, FIXED_P_TWO, FIXED_P_ONE, FIXED_P_TWO)), ((FIXED_P_THREE, FIXED_P_ONE, FIXED_P_FIVE, FIXED_P_SIX), (FIXED_P_FIVE, FIXED_P_FOUR, FIXED_P_EIGHT, FIXED_P_FOUR), (FIXED_P_FOUR, FIXED_P_FIVE, FIXED_P_FOUR, FIXED_P_ONE), (FIXED_P_FIVE, FIXED_P_SIX, FIXED_P_EIGHT, FIXED_P_FIVE)), ((FIXED_P_EIGHT, FIXED_P_NINE, FIXED_P_ONE, FIXED_P_FIVE), (FIXED_P_ONE, FIXED_P_TWO, FIXED_P_SIX, FIXED_P_ONE), (FIXED_P_NINE, FIXED_P_FOUR, FIXED_P_EIGHT, FIXED_P_ONE), (FIXED_P_FIVE, FIXED_P_FOUR, FIXED_P_EIGHT, FIXED_P_FOUR)), ((FIXED_P_FIVE, FIXED_P_FOUR, FIXED_N_NINE, FIXED_P_ONE), (FIXED_P_THREE, FIXED_P_EIGHT, FIXED_P_FOUR, FIXED_P_FOUR), (FIXED_P_THREE, FIXED_P_SIX, FIXED_P_FOUR, FIXED_P_SIX), (FIXED_P_ONE, FIXED_P_EIGHT, FIXED_N_ONE, FIXED_P_EIGHT)));

  -- Test operands for matrix operations.
  constant MATRIX_SAMPLE_A : matrix_buffer := ((FIXED_P_ONE, FIXED_N_ONE, FIXED_P_FOUR, FIXED_P_ONE), (FIXED_P_THREE, FIXED_P_SIX, FIXED_N_ONE, FIXED_N_NINE), (FIXED_P_SEVEN, FIXED_P_FOUR, FIXED_P_EIGHT, FIXED_P_FOUR), (FIXED_P_FIVE, FIXED_P_SIX, FIXED_P_THREE, FIXED_P_NINE));
  constant MATRIX_SAMPLE_B : matrix_buffer := ((FIXED_P_ONE, FIXED_P_TWO, FIXED_P_SEVEN, FIXED_P_SIX), (FIXED_P_FOUR, FIXED_P_NINE, FIXED_P_TWO, FIXED_P_ONE), (FIXED_P_ONE, FIXED_P_FIVE, FIXED_P_THREE, FIXED_P_SIX), (FIXED_P_EIGHT, FIXED_P_FOUR, FIXED_N_ONE, FIXED_P_FOUR));

  -- Test operands for vector operations.
  constant VECTOR_SAMPLE_A : vector_buffer := (FIXED_P_FOUR, FIXED_N_ONE, FIXED_P_SEVEN, FIXED_N_THREE);
  constant VECTOR_SAMPLE_B : vector_buffer := (FIXED_P_THREE, FIXED_P_SIX, FIXED_N_NINE, FIXED_N_ONE);

  -- Test operands for scalar operations.
  constant SCALAR_SAMPLE_A : std_logic_vector(DATA_SIZE - 1 downto 0) := FIXED_P_NINE;
  constant SCALAR_SAMPLE_B : std_logic_vector(DATA_SIZE - 1 downto 0) := FIXED_N_FOUR;

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

  -- Expose the current test and case names in waveforms.
  signal monitor_test : string(70 downto 1) := "                                                                      ";
  signal monitor_case : string(70 downto 1) := "                                                                      ";

  -- SCALAR-FUNCTIONALITY
  signal stimulus_accelerator_scalar_adder_test      : boolean := false;
  signal stimulus_accelerator_scalar_multiplier_test : boolean := false;
  signal stimulus_accelerator_scalar_divider_test    : boolean := false;

  -- Selection flags for the test stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_test      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_test : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_0      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_1      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_1    : boolean := false;

  -- Selection flags for the case 2 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_2      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_2 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_2    : boolean := false;

  -- Selection flags for the case 3 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_3      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_3 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_3    : boolean := false;

  -- Selection flags for the case 4 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_4      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_4 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_4    : boolean := false;

  -- Selection flags for the case 5 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_5      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_5 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_5    : boolean := false;

  -- Selection flags for the case 6 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_6      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_6 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_6    : boolean := false;

  -- Selection flags for the case 7 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_7      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_7 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_7    : boolean := false;

  -- Selection flags for the case 8 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_8      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_8 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_8    : boolean := false;

  -- Selection flags for the case 9 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_9      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_9 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_9    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_10      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_10 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_10    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_11      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_11 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_11    : boolean := false;

  -- Selection flags for the case 2 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_12      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_12 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_12    : boolean := false;

  -- Selection flags for the case 3 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_13      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_13 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_13    : boolean := false;

  -- Selection flags for the case 4 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_14      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_14 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_14    : boolean := false;

  -- Selection flags for the case 5 stimulus group.
  signal stimulus_accelerator_scalar_fixed_adder_case_15      : boolean := false;
  signal stimulus_accelerator_scalar_fixed_multiplier_case_15 : boolean := false;
  signal stimulus_accelerator_scalar_fixed_divider_case_15    : boolean := false;

  -- VECTOR-FUNCTIONALITY
  signal stimulus_accelerator_vector_fixed_adder_test      : boolean := false;
  signal stimulus_accelerator_vector_fixed_multiplier_test : boolean := false;
  signal stimulus_accelerator_vector_fixed_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_vector_fixed_adder_case_0      : boolean := false;
  signal stimulus_accelerator_vector_fixed_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_vector_fixed_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_vector_fixed_adder_case_1      : boolean := false;
  signal stimulus_accelerator_vector_fixed_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_vector_fixed_divider_case_1    : boolean := false;

  -- MATRIX-FUNCTIONALITY
  signal stimulus_accelerator_matrix_fixed_adder_test      : boolean := false;
  signal stimulus_accelerator_matrix_fixed_multiplier_test : boolean := false;
  signal stimulus_accelerator_matrix_fixed_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_matrix_fixed_adder_case_0      : boolean := false;
  signal stimulus_accelerator_matrix_fixed_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_matrix_fixed_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_matrix_fixed_adder_case_1      : boolean := false;
  signal stimulus_accelerator_matrix_fixed_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_matrix_fixed_divider_case_1    : boolean := false;

  -- TENSOR-FUNCTIONALITY
  signal stimulus_accelerator_tensor_fixed_adder_test      : boolean := false;
  signal stimulus_accelerator_tensor_fixed_multiplier_test : boolean := false;
  signal stimulus_accelerator_tensor_fixed_divider_test    : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_tensor_fixed_adder_case_0      : boolean := false;
  signal stimulus_accelerator_tensor_fixed_multiplier_case_0 : boolean := false;
  signal stimulus_accelerator_tensor_fixed_divider_case_0    : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_tensor_fixed_adder_case_1      : boolean := false;
  signal stimulus_accelerator_tensor_fixed_multiplier_case_1 : boolean := false;
  signal stimulus_accelerator_tensor_fixed_divider_case_1    : boolean := false;

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component model_fixed_stimulus is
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
      -- Clock the fixture and synchronize request and response sampling.
      clk : out   std_logic;
      rst : out   std_logic;

      ------------------------------------------------------------------------------
      -- STIMULUS SCALAR FIXED
      ------------------------------------------------------------------------------

      -- SCALAR FIXED ADDER
      -- Launch and completion handshake for scalar fixed adder.
      scalar_fixed_adder_start : out   std_logic;
      scalar_fixed_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      scalar_fixed_adder_operation : out   std_logic;

      -- Sample words for the scalar fixed adder datapath.
      scalar_fixed_adder_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_adder_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_adder_overflow_out : in    std_logic;

      -- SCALAR FIXED MULTIPLIER
      -- Launch and completion handshake for scalar fixed multiplier.
      scalar_fixed_multiplier_start : out   std_logic;
      scalar_fixed_multiplier_ready : in    std_logic;

      -- Sample words for the scalar fixed multiplier datapath.
      scalar_fixed_multiplier_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_multiplier_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_multiplier_overflow_out : in    std_logic;

      -- SCALAR FIXED DIVIDER
      -- Launch and completion handshake for scalar fixed divider.
      scalar_fixed_divider_start : out   std_logic;
      scalar_fixed_divider_ready : in    std_logic;

      -- Sample words for the scalar fixed divider datapath.
      scalar_fixed_divider_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_divider_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_divider_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_fixed_divider_overflow_out : in    std_logic;

      ------------------------------------------------------------------------------
      -- STIMULUS VECTOR FIXED
      ------------------------------------------------------------------------------

      -- VECTOR FIXED ADDER
      -- Launch and completion handshake for vector fixed adder.
      vector_fixed_adder_start : out   std_logic;
      vector_fixed_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      vector_fixed_adder_operation : out   std_logic;

      -- Qualify input transfers for the vector fixed adder path.
      vector_fixed_adder_data_a_in_enable : out   std_logic;
      vector_fixed_adder_data_b_in_enable : out   std_logic;

      -- Qualify output transfers for the vector fixed adder path.
      vector_fixed_adder_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector fixed adder.
      vector_fixed_adder_size_in      : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_fixed_adder_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_adder_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_adder_overflow_out : in    std_logic;

      -- VECTOR FIXED MULTIPLIER
      -- Launch and completion handshake for vector fixed multiplier.
      vector_fixed_multiplier_start : out   std_logic;
      vector_fixed_multiplier_ready : in    std_logic;

      -- Qualify input transfers for the vector fixed multiplier path.
      vector_fixed_multiplier_data_a_in_enable : out   std_logic;
      vector_fixed_multiplier_data_b_in_enable : out   std_logic;

      -- Qualify output transfers for the vector fixed multiplier path.
      vector_fixed_multiplier_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector fixed multiplier.
      vector_fixed_multiplier_size_in      : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_fixed_multiplier_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_multiplier_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_multiplier_overflow_out : in    std_logic;

      -- VECTOR FIXED DIVIDER
      -- Launch and completion handshake for vector fixed divider.
      vector_fixed_divider_start : out   std_logic;
      vector_fixed_divider_ready : in    std_logic;

      -- Qualify input transfers for the vector fixed divider path.
      vector_fixed_divider_data_a_in_enable : out   std_logic;
      vector_fixed_divider_data_b_in_enable : out   std_logic;

      -- Qualify output transfers for the vector fixed divider path.
      vector_fixed_divider_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector fixed divider.
      vector_fixed_divider_size_in      : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_fixed_divider_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_divider_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_divider_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_fixed_divider_overflow_out : in    std_logic;

      ------------------------------------------------------------------------------
      -- STIMULUS MATRIX FIXED
      ------------------------------------------------------------------------------

      -- MATRIX FIXED ADDER
      -- Launch and completion handshake for matrix fixed adder.
      matrix_fixed_adder_start : out   std_logic;
      matrix_fixed_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      matrix_fixed_adder_operation : out   std_logic;

      -- Qualify input transfers for the matrix fixed adder path.
      matrix_fixed_adder_data_a_in_i_enable : out   std_logic;
      matrix_fixed_adder_data_a_in_j_enable : out   std_logic;
      matrix_fixed_adder_data_b_in_i_enable : out   std_logic;
      matrix_fixed_adder_data_b_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix fixed adder path.
      matrix_fixed_adder_data_out_i_enable : in    std_logic;
      matrix_fixed_adder_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix fixed adder.
      matrix_fixed_adder_size_i_in    : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_fixed_adder_size_j_in    : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_fixed_adder_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_adder_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_adder_overflow_out : in    std_logic;

      -- MATRIX FIXED MULTIPLIER
      -- Launch and completion handshake for matrix fixed multiplier.
      matrix_fixed_multiplier_start : out   std_logic;
      matrix_fixed_multiplier_ready : in    std_logic;

      -- Qualify input transfers for the matrix fixed multiplier path.
      matrix_fixed_multiplier_data_a_in_i_enable : out   std_logic;
      matrix_fixed_multiplier_data_a_in_j_enable : out   std_logic;
      matrix_fixed_multiplier_data_b_in_i_enable : out   std_logic;
      matrix_fixed_multiplier_data_b_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix fixed multiplier path.
      matrix_fixed_multiplier_data_out_i_enable : in    std_logic;
      matrix_fixed_multiplier_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix fixed multiplier.
      matrix_fixed_multiplier_size_i_in    : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_fixed_multiplier_size_j_in    : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_fixed_multiplier_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_multiplier_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_multiplier_overflow_out : in    std_logic;

      -- MATRIX FIXED DIVIDER
      -- Launch and completion handshake for matrix fixed divider.
      matrix_fixed_divider_start : out   std_logic;
      matrix_fixed_divider_ready : in    std_logic;

      -- Qualify input transfers for the matrix fixed divider path.
      matrix_fixed_divider_data_a_in_i_enable : out   std_logic;
      matrix_fixed_divider_data_a_in_j_enable : out   std_logic;
      matrix_fixed_divider_data_b_in_i_enable : out   std_logic;
      matrix_fixed_divider_data_b_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix fixed divider path.
      matrix_fixed_divider_data_out_i_enable : in    std_logic;
      matrix_fixed_divider_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix fixed divider.
      matrix_fixed_divider_size_i_in    : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_fixed_divider_size_j_in    : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_fixed_divider_data_a_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_divider_data_b_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_divider_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_fixed_divider_overflow_out : in    std_logic;

      ------------------------------------------------------------------------------
      -- STIMULUS TENSOR FIXED
      ------------------------------------------------------------------------------

      -- TENSOR ADDER
      -- Launch and completion handshake for tensor fixed adder.
      tensor_fixed_adder_start : out   std_logic;
      tensor_fixed_adder_ready : in    std_logic;

      -- Select the operation applied to the operands.
      tensor_fixed_adder_operation : out   std_logic;

      -- Qualify input transfers for the tensor fixed adder path.
      tensor_fixed_adder_data_a_in_i_enable : out   std_logic;
      tensor_fixed_adder_data_a_in_j_enable : out   std_logic;
      tensor_fixed_adder_data_a_in_k_enable : out   std_logic;
      tensor_fixed_adder_data_b_in_i_enable : out   std_logic;
      tensor_fixed_adder_data_b_in_j_enable : out   std_logic;
      tensor_fixed_adder_data_b_in_k_enable : out   std_logic;

      -- Qualify output transfers for the tensor fixed adder path.
      tensor_fixed_adder_data_out_i_enable : in    std_logic;
      tensor_fixed_adder_data_out_j_enable : in    std_logic;
      tensor_fixed_adder_data_out_k_enable : in    std_logic;

      -- Operand dimensions and sample words for tensor fixed adder.
      tensor_fixed_adder_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_adder_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_adder_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_adder_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_fixed_adder_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the tensor fixed adder datapath.
      tensor_fixed_adder_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_fixed_adder_overflow_out : in    std_logic;

      -- TENSOR MULTIPLIER
      -- Launch and completion handshake for tensor fixed multiplier.
      tensor_fixed_multiplier_start : out   std_logic;
      tensor_fixed_multiplier_ready : in    std_logic;

      -- Qualify input transfers for the tensor fixed multiplier path.
      tensor_fixed_multiplier_data_a_in_i_enable : out   std_logic;
      tensor_fixed_multiplier_data_a_in_j_enable : out   std_logic;
      tensor_fixed_multiplier_data_a_in_k_enable : out   std_logic;
      tensor_fixed_multiplier_data_b_in_i_enable : out   std_logic;
      tensor_fixed_multiplier_data_b_in_j_enable : out   std_logic;
      tensor_fixed_multiplier_data_b_in_k_enable : out   std_logic;

      -- Qualify output transfers for the tensor fixed multiplier path.
      tensor_fixed_multiplier_data_out_i_enable : in    std_logic;
      tensor_fixed_multiplier_data_out_j_enable : in    std_logic;
      tensor_fixed_multiplier_data_out_k_enable : in    std_logic;

      -- Operand dimensions and sample words for tensor fixed multiplier.
      tensor_fixed_multiplier_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_multiplier_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_multiplier_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_multiplier_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_fixed_multiplier_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the tensor fixed multiplier datapath.
      tensor_fixed_multiplier_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_fixed_multiplier_overflow_out : in    std_logic;

      -- TENSOR DIVIDER
      -- Launch and completion handshake for tensor fixed divider.
      tensor_fixed_divider_start : out   std_logic;
      tensor_fixed_divider_ready : in    std_logic;

      -- Qualify input transfers for the tensor fixed divider path.
      tensor_fixed_divider_data_a_in_i_enable : out   std_logic;
      tensor_fixed_divider_data_a_in_j_enable : out   std_logic;
      tensor_fixed_divider_data_a_in_k_enable : out   std_logic;
      tensor_fixed_divider_data_b_in_i_enable : out   std_logic;
      tensor_fixed_divider_data_b_in_j_enable : out   std_logic;
      tensor_fixed_divider_data_b_in_k_enable : out   std_logic;

      -- Qualify output transfers for the tensor fixed divider path.
      tensor_fixed_divider_data_out_i_enable : in    std_logic;
      tensor_fixed_divider_data_out_j_enable : in    std_logic;
      tensor_fixed_divider_data_out_k_enable : in    std_logic;

      -- Operand dimensions and sample words for tensor fixed divider.
      tensor_fixed_divider_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_divider_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_divider_size_k_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      tensor_fixed_divider_data_a_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_fixed_divider_data_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Sample words for the tensor fixed divider datapath.
      tensor_fixed_divider_data_out     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      tensor_fixed_divider_overflow_out : in    std_logic
    );
  end component;

------------------------------------------------------------------------------
-- Functions
------------------------------------------------------------------------------

end model_fixed_pkg;
