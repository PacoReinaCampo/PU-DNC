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
  use work.model_math_vhdl_pkg.all;
  use work.model_calculus_pkg.all;

-- Connect the calculus stimulus source to the selected test configurations.

entity model_calculus_testbench is
  generic (
    -- SYSTEM-SIZE
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 4;

    X : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- x in 0 to X-1
    Y : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- y in 0 to Y-1
    N : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- j in 0 to N-1
    W : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- k in 0 to W-1
    L : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- l in 0 to L-1
    R : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- i in 0 to R-1

    -- VECTOR-FUNCTIONALITY
    ENABLE_ACCELERATOR_VECTOR_DIFFERENTIATION_TEST : boolean := false;
    ENABLE_ACCELERATOR_VECTOR_INTEGRATION_TEST     : boolean := false;
    ENABLE_ACCELERATOR_VECTOR_SOFTMAX_TEST         : boolean := false;

    -- Select case 0 for the enabled operations.
    ENABLE_ACCELERATOR_VECTOR_DIFFERENTIATION_CASE_0 : boolean := false;
    ENABLE_ACCELERATOR_VECTOR_INTEGRATION_CASE_0     : boolean := false;
    ENABLE_ACCELERATOR_VECTOR_SOFTMAX_CASE_0         : boolean := false;

    -- Select case 1 for the enabled operations.
    ENABLE_ACCELERATOR_VECTOR_DIFFERENTIATION_CASE_1 : boolean := false;
    ENABLE_ACCELERATOR_VECTOR_INTEGRATION_CASE_1     : boolean := false;
    ENABLE_ACCELERATOR_VECTOR_SOFTMAX_CASE_1         : boolean := false;

    -- MATRIX-FUNCTIONALITY
    ENABLE_ACCELERATOR_MATRIX_DIFFERENTIATION_TEST : boolean := false;
    ENABLE_ACCELERATOR_MATRIX_INTEGRATION_TEST     : boolean := false;
    ENABLE_ACCELERATOR_MATRIX_SOFTMAX_TEST         : boolean := false;

    -- Select case 0 for the enabled operations.
    ENABLE_ACCELERATOR_MATRIX_DIFFERENTIATION_CASE_0 : boolean := false;
    ENABLE_ACCELERATOR_MATRIX_INTEGRATION_CASE_0     : boolean := false;
    ENABLE_ACCELERATOR_MATRIX_SOFTMAX_CASE_0         : boolean := false;

    -- Select case 1 for the enabled operations.
    ENABLE_ACCELERATOR_MATRIX_DIFFERENTIATION_CASE_1 : boolean := false;
    ENABLE_ACCELERATOR_MATRIX_INTEGRATION_CASE_1     : boolean := false;
    ENABLE_ACCELERATOR_MATRIX_SOFTMAX_CASE_1         : boolean := false;

    -- TENSOR-FUNCTIONALITY
    ENABLE_ACCELERATOR_TENSOR_DIFFERENTIATION_TEST : boolean := false;
    ENABLE_ACCELERATOR_TENSOR_INTEGRATION_TEST     : boolean := false;
    ENABLE_ACCELERATOR_TENSOR_SOFTMAX_TEST         : boolean := false;

    -- Select case 0 for the enabled operations.
    ENABLE_ACCELERATOR_TENSOR_DIFFERENTIATION_CASE_0 : boolean := false;
    ENABLE_ACCELERATOR_TENSOR_INTEGRATION_CASE_0     : boolean := false;
    ENABLE_ACCELERATOR_TENSOR_SOFTMAX_CASE_0         : boolean := false;

    -- Select case 1 for the enabled operations.
    ENABLE_ACCELERATOR_TENSOR_DIFFERENTIATION_CASE_1 : boolean := false;
    ENABLE_ACCELERATOR_TENSOR_INTEGRATION_CASE_1     : boolean := false;
    ENABLE_ACCELERATOR_TENSOR_SOFTMAX_CASE_1         : boolean := false
  );
end model_calculus_testbench;

-- Connect the test fixture and check the observed responses.

architecture model_calculus_testbench_architecture of model_calculus_testbench is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Fill pattern for unused entries.
  constant EMPTY : std_logic_vector(DATA_SIZE - 1 downto 0) := (others => '0');

  -- Bounds for the test buffer dimensions.
  constant CONTROL_X : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(CONTROL_SIZE, CONTROL_SIZE));
  constant CONTROL_Y : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(CONTROL_SIZE, CONTROL_SIZE));
  constant CONTROL_Z : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(CONTROL_SIZE, CONTROL_SIZE));
  constant CONTROL_L : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(CONTROL_SIZE, CONTROL_SIZE));

  -- VECTOR
  -- Expected vector differentiation results for the test cases.
  constant VECTOR_DIFFERENTIATION_OUTPUT_0 : vector_buffer := function_vector_differentiation(CONTROL_X, CONTROL_L, VECTOR_SAMPLE_A);
  constant VECTOR_DIFFERENTIATION_OUTPUT_1 : vector_buffer := function_vector_differentiation(CONTROL_X, CONTROL_L, VECTOR_SAMPLE_B);

  -- Expected vector integration results for the test cases.
  constant VECTOR_INTEGRATION_OUTPUT_0 : vector_buffer := function_vector_integration(CONTROL_X, CONTROL_L, VECTOR_SAMPLE_A);
  constant VECTOR_INTEGRATION_OUTPUT_1 : vector_buffer := function_vector_integration(CONTROL_X, CONTROL_L, VECTOR_SAMPLE_B);

  -- Expected vector softmax results for the test cases.
  constant VECTOR_SOFTMAX_OUTPUT_0 : vector_buffer := function_vector_softmax(CONTROL_X, VECTOR_SAMPLE_A);
  constant VECTOR_SOFTMAX_OUTPUT_1 : vector_buffer := function_vector_softmax(CONTROL_X, VECTOR_SAMPLE_B);

  -- MATRIX
  -- Expected matrix differentiation results for the test cases.
  constant MATRIX_DIFFERENTIATION_OUTPUT_0 : matrix_buffer := function_matrix_differentiation('0', CONTROL_X, CONTROL_Y, CONTROL_L, CONTROL_L, MATRIX_SAMPLE_A);
  constant MATRIX_DIFFERENTIATION_OUTPUT_1 : matrix_buffer := function_matrix_differentiation('0', CONTROL_X, CONTROL_Y, CONTROL_L, CONTROL_L, MATRIX_SAMPLE_B);

  -- Expected matrix integration results for the test cases.
  constant MATRIX_INTEGRATION_OUTPUT_0 : matrix_buffer := function_matrix_integration(CONTROL_X, CONTROL_Y, CONTROL_L, MATRIX_SAMPLE_A);
  constant MATRIX_INTEGRATION_OUTPUT_1 : matrix_buffer := function_matrix_integration(CONTROL_X, CONTROL_Y, CONTROL_L, MATRIX_SAMPLE_B);

  -- Expected matrix softmax results for the test cases.
  constant MATRIX_SOFTMAX_OUTPUT_0 : matrix_buffer := function_matrix_softmax(CONTROL_X, CONTROL_Y, MATRIX_SAMPLE_A);
  constant MATRIX_SOFTMAX_OUTPUT_1 : matrix_buffer := function_matrix_softmax(CONTROL_X, CONTROL_Y, MATRIX_SAMPLE_B);

  -- TENSOR
  -- Expected tensor differentiation results for the test cases.
  constant TENSOR_DIFFERENTIATION_OUTPUT_0 : tensor_buffer := function_tensor_differentiation("00", CONTROL_X, CONTROL_Y, CONTROL_Z, CONTROL_L, CONTROL_L, CONTROL_L, TENSOR_SAMPLE_A);
  constant TENSOR_DIFFERENTIATION_OUTPUT_1 : tensor_buffer := function_tensor_differentiation("00", CONTROL_X, CONTROL_Y, CONTROL_Z, CONTROL_L, CONTROL_L, CONTROL_L, TENSOR_SAMPLE_B);

  -- Expected tensor integration results for the test cases.
  constant TENSOR_INTEGRATION_OUTPUT_0 : tensor_buffer := function_tensor_integration(CONTROL_X, CONTROL_Y, CONTROL_Z, CONTROL_L, TENSOR_SAMPLE_A);
  constant TENSOR_INTEGRATION_OUTPUT_1 : tensor_buffer := function_tensor_integration(CONTROL_X, CONTROL_Y, CONTROL_Z, CONTROL_L, TENSOR_SAMPLE_B);

  -- Expected tensor softmax results for the test cases.
  constant TENSOR_SOFTMAX_OUTPUT_0 : tensor_buffer := function_tensor_softmax(CONTROL_X, CONTROL_Y, CONTROL_Z, TENSOR_SAMPLE_A);
  constant TENSOR_SOFTMAX_OUTPUT_1 : tensor_buffer := function_tensor_softmax(CONTROL_X, CONTROL_Y, CONTROL_Z, TENSOR_SAMPLE_B);

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

  -- Clock and reset for the test fixture.
  signal clk : std_logic;
  signal rst : std_logic;

  -- VECTOR DIFFERENTIATION
  -- Launch and completion handshake for vector differentiation.
  signal start_vector_differentiation : std_logic;
  signal ready_vector_differentiation : std_logic;

  -- Qualify input transfers for the vector differentiation path.
  signal data_in_enable_vector_differentiation : std_logic;

  -- Qualify stream transfers for the vector differentiation path.
  signal data_enable_vector_differentiation : std_logic;

  -- Qualify output transfers for the vector differentiation path.
  signal data_out_enable_vector_differentiation : std_logic;

  -- Operand dimensions and sample words for vector differentiation.
  signal size_in_vector_differentiation   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal length_in_vector_differentiation : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_in_vector_differentiation   : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_vector_differentiation  : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- VECTOR INTEGRATION
  -- Launch and completion handshake for vector integration.
  signal start_vector_integration : std_logic;
  signal ready_vector_integration : std_logic;

  -- Qualify input transfers for the vector integration path.
  signal data_in_enable_vector_integration : std_logic;

  -- Qualify input transfers for the vector integration path.
  signal data_enable_vector_integration : std_logic;

  -- Qualify output transfers for the vector integration path.
  signal data_out_enable_vector_integration : std_logic;

  -- Operand dimensions and sample words for vector integration.
  signal size_in_vector_integration   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal length_in_vector_integration : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_in_vector_integration   : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_vector_integration  : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- VECTOR SOFTMAX
  -- Launch and completion handshake for vector softmax.
  signal start_vector_softmax : std_logic;
  signal ready_vector_softmax : std_logic;

  -- Qualify input transfers for the vector softmax path.
  signal data_in_enable_vector_softmax : std_logic;

  -- Qualify stream transfers for the vector softmax path.
  signal data_enable_vector_softmax : std_logic;

  -- Qualify output transfers for the vector softmax path.
  signal data_out_enable_vector_softmax : std_logic;

  -- Operand dimensions and sample words for vector softmax.
  signal size_in_vector_softmax  : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal data_in_vector_softmax  : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_vector_softmax : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- MATRIX DIFFERENTIATION
  -- Launch and completion handshake for matrix differentiation.
  signal start_matrix_differentiation : std_logic;
  signal ready_matrix_differentiation : std_logic;

  -- Select the dimension along which to differentiate.
  signal control_matrix_differentiation : std_logic;

  -- Qualify input transfers for the matrix differentiation path.
  signal data_in_i_enable_matrix_differentiation : std_logic;
  signal data_in_j_enable_matrix_differentiation : std_logic;

  -- Qualify stream transfers for the matrix differentiation path.
  signal data_i_enable_matrix_differentiation : std_logic;
  signal data_j_enable_matrix_differentiation : std_logic;

  -- Qualify output transfers for the matrix differentiation path.
  signal data_out_i_enable_matrix_differentiation : std_logic;
  signal data_out_j_enable_matrix_differentiation : std_logic;

  -- Operand dimensions and sample words for matrix differentiation.
  signal size_i_in_matrix_differentiation   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_j_in_matrix_differentiation   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal length_i_in_matrix_differentiation : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal length_j_in_matrix_differentiation : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_in_matrix_differentiation     : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_matrix_differentiation    : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- MATRIX INTEGRATION
  -- Launch and completion handshake for matrix integration.
  signal start_matrix_integration : std_logic;
  signal ready_matrix_integration : std_logic;

  -- Qualify input transfers for the matrix integration path.
  signal data_in_i_enable_matrix_integration : std_logic;
  signal data_in_j_enable_matrix_integration : std_logic;

  -- Qualify input transfers for the matrix integration path.
  signal data_i_enable_matrix_integration : std_logic;
  signal data_j_enable_matrix_integration : std_logic;

  -- Qualify output transfers for the matrix integration path.
  signal data_out_i_enable_matrix_integration : std_logic;
  signal data_out_j_enable_matrix_integration : std_logic;

  -- Operand dimensions and sample words for matrix integration.
  signal size_i_in_matrix_integration : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_j_in_matrix_integration : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal length_in_matrix_integration : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_in_matrix_integration   : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_matrix_integration  : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- MATRIX SOFTMAX
  -- Launch and completion handshake for matrix softmax.
  signal start_matrix_softmax : std_logic;
  signal ready_matrix_softmax : std_logic;

  -- Qualify input transfers for the matrix softmax path.
  signal data_in_i_enable_matrix_softmax : std_logic;
  signal data_in_j_enable_matrix_softmax : std_logic;

  -- Qualify stream transfers for the matrix softmax path.
  signal data_i_enable_matrix_softmax : std_logic;
  signal data_j_enable_matrix_softmax : std_logic;

  -- Qualify output transfers for the matrix softmax path.
  signal data_out_i_enable_matrix_softmax : std_logic;
  signal data_out_j_enable_matrix_softmax : std_logic;

  -- Operand dimensions and sample words for matrix softmax.
  signal size_i_in_matrix_softmax : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_j_in_matrix_softmax : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal data_in_matrix_softmax   : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_matrix_softmax  : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- TENSOR DIFFERENTIATION
  -- Launch and completion handshake for tensor differentiation.
  signal start_tensor_differentiation : std_logic;
  signal ready_tensor_differentiation : std_logic;

  -- Select the dimension along which to differentiate.
  signal control_tensor_differentiation : std_logic_vector(1 downto 0);

  -- Qualify input transfers for the tensor differentiation path.
  signal data_in_i_enable_tensor_differentiation : std_logic;
  signal data_in_j_enable_tensor_differentiation : std_logic;
  signal data_in_k_enable_tensor_differentiation : std_logic;

  -- Qualify stream transfers for the tensor differentiation path.
  signal data_i_enable_tensor_differentiation : std_logic;
  signal data_j_enable_tensor_differentiation : std_logic;
  signal data_k_enable_tensor_differentiation : std_logic;

  -- Qualify output transfers for the tensor differentiation path.
  signal data_out_i_enable_tensor_differentiation : std_logic;
  signal data_out_j_enable_tensor_differentiation : std_logic;
  signal data_out_k_enable_tensor_differentiation : std_logic;

  -- Operand dimensions and sample words for tensor differentiation.
  signal size_i_in_tensor_differentiation   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_j_in_tensor_differentiation   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_k_in_tensor_differentiation   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal length_i_in_tensor_differentiation : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal length_j_in_tensor_differentiation : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal length_k_in_tensor_differentiation : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_in_tensor_differentiation     : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_tensor_differentiation    : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- TENSOR INTEGRATION
  -- Launch and completion handshake for tensor integration.
  signal start_tensor_integration : std_logic;
  signal ready_tensor_integration : std_logic;

  -- Qualify input transfers for the tensor integration path.
  signal data_in_i_enable_tensor_integration : std_logic;
  signal data_in_j_enable_tensor_integration : std_logic;
  signal data_in_k_enable_tensor_integration : std_logic;

  -- Qualify input transfers for the tensor integration path.
  signal data_i_enable_tensor_integration : std_logic;
  signal data_j_enable_tensor_integration : std_logic;
  signal data_k_enable_tensor_integration : std_logic;

  -- Qualify output transfers for the tensor integration path.
  signal data_out_i_enable_tensor_integration : std_logic;
  signal data_out_j_enable_tensor_integration : std_logic;
  signal data_out_k_enable_tensor_integration : std_logic;

  -- Operand dimensions and sample words for tensor integration.
  signal size_i_in_tensor_integration : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_j_in_tensor_integration : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_k_in_tensor_integration : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal length_in_tensor_integration : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_in_tensor_integration   : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_tensor_integration  : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- TENSOR SOFTMAX
  -- Launch and completion handshake for tensor softmax.
  signal start_tensor_softmax : std_logic;
  signal ready_tensor_softmax : std_logic;

  -- Qualify input transfers for the tensor softmax path.
  signal data_in_i_enable_tensor_softmax : std_logic;
  signal data_in_j_enable_tensor_softmax : std_logic;
  signal data_in_k_enable_tensor_softmax : std_logic;

  -- Qualify stream transfers for the tensor softmax path.
  signal data_i_enable_tensor_softmax : std_logic;
  signal data_j_enable_tensor_softmax : std_logic;
  signal data_k_enable_tensor_softmax : std_logic;

  -- Qualify output transfers for the tensor softmax path.
  signal data_out_i_enable_tensor_softmax : std_logic;
  signal data_out_j_enable_tensor_softmax : std_logic;
  signal data_out_k_enable_tensor_softmax : std_logic;

  -- Operand dimensions and sample words for tensor softmax.
  signal size_i_in_tensor_softmax : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_j_in_tensor_softmax : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal size_k_in_tensor_softmax : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal data_in_tensor_softmax   : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_tensor_softmax  : std_logic_vector(DATA_SIZE - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Body
  ------------------------------------------------------------------------------

  -- Drive the calculus stimulus and observe completion.
  u_calculus_stimulus : model_calculus_stimulus
    generic map (
      -- SYSTEM-SIZE
      DATA_SIZE    => DATA_SIZE,
      CONTROL_SIZE => CONTROL_SIZE,

      X => X,
      Y => Y,
      N => N,
      W => W,
      L => L,
      R => R
    )
    port map (
      -- GLOBAL
      clk => clk,
      rst => rst,

      -- VECTOR DIFFERENTIATION
      -- CONTROL
      VECTOR_DIFFERENTIATION_START => start_vector_differentiation,
      VECTOR_DIFFERENTIATION_READY => ready_vector_differentiation,

      VECTOR_DIFFERENTIATION_DATA_IN_ENABLE => data_in_enable_vector_differentiation,

      VECTOR_DIFFERENTIATION_DATA_ENABLE => data_enable_vector_differentiation,

      VECTOR_DIFFERENTIATION_DATA_OUT_ENABLE => data_out_enable_vector_differentiation,

      -- DATA
      VECTOR_DIFFERENTIATION_SIZE_IN   => size_in_vector_differentiation,
      VECTOR_DIFFERENTIATION_LENGTH_IN => length_in_vector_differentiation,
      VECTOR_DIFFERENTIATION_DATA_IN   => data_in_vector_differentiation,
      VECTOR_DIFFERENTIATION_DATA_OUT  => data_out_vector_differentiation,

      -- VECTOR INTEGRATION
      -- CONTROL
      VECTOR_INTEGRATION_START => start_vector_integration,
      VECTOR_INTEGRATION_READY => ready_vector_integration,

      VECTOR_INTEGRATION_DATA_IN_ENABLE => data_in_enable_vector_integration,

      VECTOR_INTEGRATION_DATA_ENABLE => data_enable_vector_integration,

      VECTOR_INTEGRATION_DATA_OUT_ENABLE => data_out_enable_vector_integration,

      -- DATA
      VECTOR_INTEGRATION_SIZE_IN   => size_in_vector_integration,
      VECTOR_INTEGRATION_LENGTH_IN => length_in_vector_integration,
      VECTOR_INTEGRATION_DATA_IN   => data_in_vector_integration,
      VECTOR_INTEGRATION_DATA_OUT  => data_out_vector_integration,

      -- VECTOR SOFTMAX
      -- CONTROL
      VECTOR_SOFTMAX_START => start_vector_softmax,
      VECTOR_SOFTMAX_READY => ready_vector_softmax,

      VECTOR_SOFTMAX_DATA_IN_ENABLE => data_in_enable_vector_softmax,

      VECTOR_SOFTMAX_DATA_ENABLE => data_enable_vector_softmax,

      VECTOR_SOFTMAX_DATA_OUT_ENABLE => data_out_enable_vector_softmax,

      -- DATA
      VECTOR_SOFTMAX_SIZE_IN  => size_in_vector_softmax,
      VECTOR_SOFTMAX_DATA_IN  => data_in_vector_softmax,
      VECTOR_SOFTMAX_DATA_OUT => data_out_vector_softmax,

      -- MATRIX DIFFERENTIATION
      -- CONTROL
      MATRIX_DIFFERENTIATION_START => start_matrix_differentiation,
      MATRIX_DIFFERENTIATION_READY => ready_matrix_differentiation,

      MATRIX_DIFFERENTIATION_CONTROL => control_matrix_differentiation,

      MATRIX_DIFFERENTIATION_DATA_IN_I_ENABLE => data_in_i_enable_matrix_differentiation,
      MATRIX_DIFFERENTIATION_DATA_IN_J_ENABLE => data_in_j_enable_matrix_differentiation,

      MATRIX_DIFFERENTIATION_DATA_I_ENABLE => data_i_enable_matrix_differentiation,
      MATRIX_DIFFERENTIATION_DATA_J_ENABLE => data_j_enable_matrix_differentiation,

      MATRIX_DIFFERENTIATION_DATA_OUT_I_ENABLE => data_out_i_enable_matrix_differentiation,
      MATRIX_DIFFERENTIATION_DATA_OUT_J_ENABLE => data_out_j_enable_matrix_differentiation,

      -- DATA
      MATRIX_DIFFERENTIATION_SIZE_I_IN   => size_i_in_matrix_differentiation,
      MATRIX_DIFFERENTIATION_SIZE_J_IN   => size_j_in_matrix_differentiation,
      MATRIX_DIFFERENTIATION_LENGTH_I_IN => length_i_in_matrix_differentiation,
      MATRIX_DIFFERENTIATION_LENGTH_J_IN => length_j_in_matrix_differentiation,
      MATRIX_DIFFERENTIATION_DATA_IN     => data_in_matrix_differentiation,
      MATRIX_DIFFERENTIATION_DATA_OUT    => data_out_matrix_differentiation,

      -- MATRIX INTEGRATION
      -- CONTROL
      MATRIX_INTEGRATION_START => start_matrix_integration,
      MATRIX_INTEGRATION_READY => ready_matrix_integration,

      MATRIX_INTEGRATION_DATA_IN_I_ENABLE => data_in_i_enable_matrix_integration,
      MATRIX_INTEGRATION_DATA_IN_J_ENABLE => data_in_j_enable_matrix_integration,

      MATRIX_INTEGRATION_DATA_I_ENABLE => data_i_enable_matrix_integration,
      MATRIX_INTEGRATION_DATA_J_ENABLE => data_j_enable_matrix_integration,

      MATRIX_INTEGRATION_DATA_OUT_I_ENABLE => data_out_i_enable_matrix_integration,
      MATRIX_INTEGRATION_DATA_OUT_J_ENABLE => data_out_j_enable_matrix_integration,

      -- DATA
      MATRIX_INTEGRATION_SIZE_I_IN => size_i_in_matrix_integration,
      MATRIX_INTEGRATION_SIZE_J_IN => size_j_in_matrix_integration,
      MATRIX_INTEGRATION_LENGTH_IN => length_in_matrix_integration,
      MATRIX_INTEGRATION_DATA_IN   => data_in_matrix_integration,
      MATRIX_INTEGRATION_DATA_OUT  => data_out_matrix_integration,

      -- MATRIX SOFTMAX
      -- CONTROL
      MATRIX_SOFTMAX_START => start_matrix_softmax,
      MATRIX_SOFTMAX_READY => ready_matrix_softmax,

      MATRIX_SOFTMAX_DATA_IN_I_ENABLE => data_in_i_enable_matrix_softmax,
      MATRIX_SOFTMAX_DATA_IN_J_ENABLE => data_in_j_enable_matrix_softmax,

      MATRIX_SOFTMAX_DATA_I_ENABLE => data_i_enable_matrix_softmax,
      MATRIX_SOFTMAX_DATA_J_ENABLE => data_j_enable_matrix_softmax,

      MATRIX_SOFTMAX_DATA_OUT_I_ENABLE => data_out_i_enable_matrix_softmax,
      MATRIX_SOFTMAX_DATA_OUT_J_ENABLE => data_out_j_enable_matrix_softmax,

      -- DATA
      MATRIX_SOFTMAX_SIZE_I_IN => size_i_in_matrix_softmax,
      MATRIX_SOFTMAX_SIZE_J_IN => size_j_in_matrix_softmax,
      MATRIX_SOFTMAX_DATA_IN   => data_in_matrix_softmax,
      MATRIX_SOFTMAX_DATA_OUT  => data_out_matrix_softmax,

      -- TENSOR DIFFERENTIATION
      -- CONTROL
      TENSOR_DIFFERENTIATION_START => start_tensor_differentiation,
      TENSOR_DIFFERENTIATION_READY => ready_tensor_differentiation,

      TENSOR_DIFFERENTIATION_CONTROL => control_tensor_differentiation,

      TENSOR_DIFFERENTIATION_DATA_IN_I_ENABLE => data_in_i_enable_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_IN_J_ENABLE => data_in_j_enable_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_IN_K_ENABLE => data_in_k_enable_tensor_differentiation,

      TENSOR_DIFFERENTIATION_DATA_I_ENABLE => data_i_enable_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_J_ENABLE => data_j_enable_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_K_ENABLE => data_k_enable_tensor_differentiation,

      TENSOR_DIFFERENTIATION_DATA_OUT_I_ENABLE => data_out_i_enable_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_OUT_J_ENABLE => data_out_j_enable_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_OUT_K_ENABLE => data_out_k_enable_tensor_differentiation,

      -- DATA
      TENSOR_DIFFERENTIATION_SIZE_I_IN   => size_i_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_SIZE_J_IN   => size_j_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_SIZE_K_IN   => size_k_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_LENGTH_I_IN => length_i_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_LENGTH_J_IN => length_j_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_LENGTH_K_IN => length_k_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_IN     => data_in_tensor_differentiation,
      TENSOR_DIFFERENTIATION_DATA_OUT    => data_out_tensor_differentiation,

      -- TENSOR INTEGRATION
      -- CONTROL
      TENSOR_INTEGRATION_START => start_tensor_integration,
      TENSOR_INTEGRATION_READY => ready_tensor_integration,

      TENSOR_INTEGRATION_DATA_IN_I_ENABLE => data_in_i_enable_tensor_integration,
      TENSOR_INTEGRATION_DATA_IN_J_ENABLE => data_in_j_enable_tensor_integration,
      TENSOR_INTEGRATION_DATA_IN_K_ENABLE => data_in_k_enable_tensor_integration,

      TENSOR_INTEGRATION_DATA_I_ENABLE => data_i_enable_tensor_integration,
      TENSOR_INTEGRATION_DATA_J_ENABLE => data_j_enable_tensor_integration,
      TENSOR_INTEGRATION_DATA_K_ENABLE => data_k_enable_tensor_integration,

      TENSOR_INTEGRATION_DATA_OUT_I_ENABLE => data_out_i_enable_tensor_integration,
      TENSOR_INTEGRATION_DATA_OUT_J_ENABLE => data_out_j_enable_tensor_integration,
      TENSOR_INTEGRATION_DATA_OUT_K_ENABLE => data_out_k_enable_tensor_integration,

      -- DATA
      TENSOR_INTEGRATION_SIZE_I_IN => size_i_in_tensor_integration,
      TENSOR_INTEGRATION_SIZE_J_IN => size_j_in_tensor_integration,
      TENSOR_INTEGRATION_SIZE_K_IN => size_k_in_tensor_integration,
      TENSOR_INTEGRATION_LENGTH_IN => length_in_tensor_integration,
      TENSOR_INTEGRATION_DATA_IN   => data_in_tensor_integration,
      TENSOR_INTEGRATION_DATA_OUT  => data_out_tensor_integration,

      -- TENSOR SOFTMAX
      -- CONTROL
      TENSOR_SOFTMAX_START => start_tensor_softmax,
      TENSOR_SOFTMAX_READY => ready_tensor_softmax,

      TENSOR_SOFTMAX_DATA_IN_I_ENABLE => data_in_i_enable_tensor_softmax,
      TENSOR_SOFTMAX_DATA_IN_J_ENABLE => data_in_j_enable_tensor_softmax,
      TENSOR_SOFTMAX_DATA_IN_K_ENABLE => data_in_k_enable_tensor_softmax,

      TENSOR_SOFTMAX_DATA_I_ENABLE => data_i_enable_tensor_softmax,
      TENSOR_SOFTMAX_DATA_J_ENABLE => data_j_enable_tensor_softmax,
      TENSOR_SOFTMAX_DATA_K_ENABLE => data_k_enable_tensor_softmax,

      TENSOR_SOFTMAX_DATA_OUT_I_ENABLE => data_out_i_enable_tensor_softmax,
      TENSOR_SOFTMAX_DATA_OUT_J_ENABLE => data_out_j_enable_tensor_softmax,
      TENSOR_SOFTMAX_DATA_OUT_K_ENABLE => data_out_k_enable_tensor_softmax,

      -- DATA
      TENSOR_SOFTMAX_SIZE_I_IN => size_i_in_tensor_softmax,
      TENSOR_SOFTMAX_SIZE_J_IN => size_j_in_tensor_softmax,
      TENSOR_SOFTMAX_SIZE_K_IN => size_k_in_tensor_softmax,
      TENSOR_SOFTMAX_DATA_IN   => data_in_tensor_softmax,
      TENSOR_SOFTMAX_DATA_OUT  => data_out_tensor_softmax
    );

  -- VECTOR DIFFERENTIATION

  gen_model_vector_differentiation_test : if (ENABLE_ACCELERATOR_VECTOR_DIFFERENTIATION_TEST) generate

    -- Connect the vector differentiation to the test signals.
    u_vector_differentiation : model_vector_differentiation
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_vector_differentiation,
        READY => ready_vector_differentiation,

        DATA_IN_ENABLE => data_in_enable_vector_differentiation,

        DATA_ENABLE => data_enable_vector_differentiation,

        DATA_OUT_ENABLE => data_out_enable_vector_differentiation,

        -- DATA
        SIZE_IN   => size_in_vector_differentiation,
        LENGTH_IN => length_in_vector_differentiation,
        DATA_IN   => data_in_vector_differentiation,
        DATA_OUT  => data_out_vector_differentiation
      );

  end generate gen_model_vector_differentiation_test;

  -- VECTOR INTEGRATION

  gen_model_vector_integration_test : if (ENABLE_ACCELERATOR_VECTOR_INTEGRATION_TEST) generate

    -- Connect the vector integration to the test signals.
    u_vector_integration : model_vector_integration
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_vector_integration,
        READY => ready_vector_integration,

        DATA_IN_ENABLE => data_in_enable_vector_integration,

        DATA_ENABLE => data_enable_vector_integration,

        DATA_OUT_ENABLE => data_out_enable_vector_integration,

        -- DATA
        SIZE_IN   => size_in_vector_integration,
        LENGTH_IN => length_in_vector_integration,
        DATA_IN   => data_in_vector_integration,
        DATA_OUT  => data_out_vector_integration
      );

  end generate gen_model_vector_integration_test;

  -- VECTOR SOFTMAX

  gen_model_vector_softmax_test : if (ENABLE_ACCELERATOR_VECTOR_SOFTMAX_TEST) generate

    -- Connect the vector softmax to the test signals.
    u_vector_softmax : model_vector_softmax
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_vector_softmax,
        READY => ready_vector_softmax,

        DATA_IN_ENABLE => data_in_enable_vector_softmax,

        DATA_ENABLE => data_enable_vector_softmax,

        DATA_OUT_ENABLE => data_out_enable_vector_softmax,

        -- DATA
        SIZE_IN  => size_in_vector_softmax,
        DATA_IN  => data_in_vector_softmax,
        DATA_OUT => data_out_vector_softmax
      );

  end generate gen_model_vector_softmax_test;

  -- Check vector outputs against the reference data.
  p_vector_assertion : process (clk, rst)

    -- Local indices used to traverse the sample data.
    variable i : integer := 0;

  begin

    if rising_edge(clk) then
      if (ready_vector_differentiation = '1' and data_out_enable_vector_differentiation = '1') then
        -- Compare the vector differentiation result against the reference.
        a_vector_differentiation_calculated : assert data_out_vector_differentiation = VECTOR_DIFFERENTIATION_OUTPUT_0(i)
          report "VECTOR DIFFERENTIATION: CALCULATED = " & to_string(data_out_vector_differentiation) & "; CORRECT = " & to_string(VECTOR_DIFFERENTIATION_OUTPUT_0(i))
          severity error;

        i := 0;
      elsif (data_out_enable_vector_differentiation = '1' and not data_out_vector_differentiation = EMPTY) then
        -- Compare the vector differentiation result against the reference.
        a_vector_differentiation_calculated_case_2 : assert data_out_vector_differentiation = VECTOR_DIFFERENTIATION_OUTPUT_0(i)
          report "VECTOR DIFFERENTIATION: CALCULATED = " & to_string(data_out_vector_differentiation) & "; CORRECT = " & to_string(VECTOR_DIFFERENTIATION_OUTPUT_0(i))
          severity error;

        i := i + 1;
      end if;

      if (ready_vector_integration = '1' and data_out_enable_vector_integration = '1') then
        -- Compare the vector integration result against the reference.
        a_vector_integration_calculated : assert data_out_vector_integration = VECTOR_INTEGRATION_OUTPUT_0(i)
          report "VECTOR INTEGRATION: CALCULATED = " & to_string(data_out_vector_integration) & "; CORRECT = " & to_string(VECTOR_INTEGRATION_OUTPUT_0(i))
          severity error;

        i := 0;
      elsif (data_out_enable_vector_integration = '1' and not data_out_vector_integration = EMPTY) then
        -- Compare the vector integration result against the reference.
        a_vector_integration_calculated_case_2 : assert data_out_vector_integration = VECTOR_INTEGRATION_OUTPUT_0(i)
          report "VECTOR INTEGRATION: CALCULATED = " & to_string(data_out_vector_integration) & "; CORRECT = " & to_string(VECTOR_INTEGRATION_OUTPUT_0(i))
          severity error;

        i := i + 1;
      end if;

      if (ready_vector_softmax = '1' and data_out_enable_vector_softmax = '1') then
        -- Compare the vector softmax result against the reference.
        a_vector_softmax_calculated : assert data_out_vector_softmax = VECTOR_SOFTMAX_OUTPUT_0(i)
          report "VECTOR SOFTMAX: CALCULATED = " & to_string(data_out_vector_softmax) & "; CORRECT = " & to_string(VECTOR_SOFTMAX_OUTPUT_0(i))
          severity error;

        i := 0;
      elsif (data_out_enable_vector_softmax = '1' and not data_out_vector_softmax = EMPTY) then
        -- Compare the vector softmax result against the reference.
        a_vector_softmax_calculated_case_2 : assert data_out_vector_softmax = VECTOR_SOFTMAX_OUTPUT_0(i)
          report "VECTOR SOFTMAX: CALCULATED = " & to_string(data_out_vector_softmax) & "; CORRECT = " & to_string(VECTOR_SOFTMAX_OUTPUT_0(i))
          severity error;

        i := i + 1;
      end if;
    end if;

  end process p_vector_assertion;

  -- MATRIX DIFFERENTIATION

  gen_model_matrix_differentiation_test : if (ENABLE_ACCELERATOR_MATRIX_DIFFERENTIATION_TEST) generate

    -- Connect the matrix differentiation to the test signals.
    u_matrix_differentiation : model_matrix_differentiation
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_matrix_differentiation,
        READY => ready_matrix_differentiation,

        CONTROL => control_matrix_differentiation,

        DATA_IN_I_ENABLE => data_in_i_enable_matrix_differentiation,
        DATA_IN_J_ENABLE => data_in_j_enable_matrix_differentiation,

        DATA_I_ENABLE => data_i_enable_matrix_differentiation,
        DATA_J_ENABLE => data_j_enable_matrix_differentiation,

        DATA_OUT_I_ENABLE => data_out_i_enable_matrix_differentiation,
        DATA_OUT_J_ENABLE => data_out_j_enable_matrix_differentiation,

        -- DATA
        SIZE_I_IN   => size_i_in_matrix_differentiation,
        SIZE_J_IN   => size_j_in_matrix_differentiation,
        LENGTH_I_IN => length_i_in_matrix_differentiation,
        LENGTH_J_IN => length_j_in_matrix_differentiation,
        DATA_IN     => data_in_matrix_differentiation,
        DATA_OUT    => data_out_matrix_differentiation
      );

  end generate gen_model_matrix_differentiation_test;

  -- MATRIX INTEGRATION

  gen_model_matrix_integration_test : if (ENABLE_ACCELERATOR_MATRIX_INTEGRATION_TEST) generate

    -- Connect the matrix integration to the test signals.
    u_matrix_integration : model_matrix_integration
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_matrix_integration,
        READY => ready_matrix_integration,

        DATA_IN_I_ENABLE => data_in_i_enable_matrix_integration,
        DATA_IN_J_ENABLE => data_in_j_enable_matrix_integration,

        DATA_I_ENABLE => data_i_enable_matrix_integration,
        DATA_J_ENABLE => data_j_enable_matrix_integration,

        DATA_OUT_I_ENABLE => data_out_i_enable_matrix_integration,
        DATA_OUT_J_ENABLE => data_out_j_enable_matrix_integration,

        -- DATA
        SIZE_I_IN => size_i_in_matrix_integration,
        SIZE_J_IN => size_j_in_matrix_integration,
        LENGTH_IN => length_in_matrix_integration,
        DATA_IN   => data_in_matrix_integration,
        DATA_OUT  => data_out_matrix_integration
      );

  end generate gen_model_matrix_integration_test;

  -- Check matrix outputs against the reference data.
  p_matrix_assertion : process (clk, rst)

    -- Local indices used to traverse the sample data.
    variable i : integer := 0;
    variable j : integer := 0;

  begin

    if rising_edge(clk) then
      if (ready_matrix_differentiation = '1' and data_out_i_enable_matrix_differentiation = '1' and data_out_j_enable_matrix_differentiation = '1') then
        -- Compare the matrix differentiation result against the reference.
        a_matrix_differentiation_calculated : assert data_out_matrix_differentiation = MATRIX_DIFFERENTIATION_OUTPUT_0(i, j)
          report "MATRIX DIFFERENTIATION: CALCULATED = " & to_string(data_out_matrix_differentiation) & "; CORRECT = " & to_string(MATRIX_DIFFERENTIATION_OUTPUT_0(i, j))
          severity error;

        i := 0;
        j := 0;
      elsif (data_out_i_enable_matrix_differentiation = '1' and data_out_j_enable_matrix_differentiation = '1' and not data_out_matrix_differentiation = EMPTY) then
        -- Compare the matrix differentiation result against the reference.
        a_matrix_differentiation_calculated_case_2 : assert data_out_matrix_differentiation = MATRIX_DIFFERENTIATION_OUTPUT_0(i, j)
          report "MATRIX DIFFERENTIATION: CALCULATED = " & to_string(data_out_matrix_differentiation) & "; CORRECT = " & to_string(MATRIX_DIFFERENTIATION_OUTPUT_0(i, j))
          severity error;

        i := i + 1;
        j := 0;
      elsif (data_out_j_enable_matrix_differentiation = '1' and not data_out_matrix_differentiation = EMPTY) then
        -- Compare the matrix differentiation result against the reference.
        a_matrix_differentiation_calculated_case_3 : assert data_out_matrix_differentiation = MATRIX_DIFFERENTIATION_OUTPUT_0(i, j)
          report "MATRIX DIFFERENTIATION: CALCULATED = " & to_string(data_out_matrix_differentiation) & "; CORRECT = " & to_string(MATRIX_DIFFERENTIATION_OUTPUT_0(i, j))
          severity error;

        j := j + 1;
      end if;

      if (ready_matrix_integration = '1' and data_out_i_enable_matrix_integration = '1' and data_out_j_enable_matrix_integration = '1') then
        -- Compare the matrix integration result against the reference.
        a_matrix_integration_calculated : assert data_out_matrix_integration = MATRIX_INTEGRATION_OUTPUT_0(i, j)
          report "MATRIX INTEGRATION: CALCULATED = " & to_string(data_out_matrix_integration) & "; CORRECT = " & to_string(MATRIX_INTEGRATION_OUTPUT_0(i, j))
          severity error;

        i := 0;
        j := 0;
      elsif (data_out_i_enable_matrix_integration = '1' and data_out_j_enable_matrix_integration = '1' and not data_out_matrix_integration = EMPTY) then
        -- Compare the matrix integration result against the reference.
        a_matrix_integration_calculated_case_2 : assert data_out_matrix_integration = MATRIX_INTEGRATION_OUTPUT_0(i, j)
          report "MATRIX INTEGRATION: CALCULATED = " & to_string(data_out_matrix_integration) & "; CORRECT = " & to_string(MATRIX_INTEGRATION_OUTPUT_0(i, j))
          severity error;

        i := i + 1;
        j := 0;
      elsif (data_out_j_enable_matrix_integration = '1' and not data_out_matrix_integration = EMPTY) then
        -- Compare the matrix integration result against the reference.
        a_matrix_integration_calculated_case_3 : assert data_out_matrix_integration = MATRIX_INTEGRATION_OUTPUT_0(i, j)
          report "MATRIX INTEGRATION: CALCULATED = " & to_string(data_out_matrix_integration) & "; CORRECT = " & to_string(MATRIX_INTEGRATION_OUTPUT_0(i, j))
          severity error;

        j := j + 1;
      end if;

      if (ready_matrix_softmax = '1' and data_out_i_enable_matrix_softmax = '1' and data_out_j_enable_matrix_softmax = '1') then
        -- Compare the matrix softmax result against the reference.
        a_matrix_softmax_calculated : assert data_out_matrix_softmax = MATRIX_SOFTMAX_OUTPUT_0(i, j)
          report "MATRIX SOFTMAX: CALCULATED = " & to_string(data_out_matrix_softmax) & "; CORRECT = " & to_string(MATRIX_SOFTMAX_OUTPUT_0(i, j))
          severity error;

        i := 0;
        j := 0;
      elsif (data_out_i_enable_matrix_softmax = '1' and data_out_j_enable_matrix_softmax = '1' and not data_out_matrix_softmax = EMPTY) then
        -- Compare the matrix softmax result against the reference.
        a_matrix_softmax_calculated_case_2 : assert data_out_matrix_softmax = MATRIX_SOFTMAX_OUTPUT_0(i, j)
          report "MATRIX SOFTMAX: CALCULATED = " & to_string(data_out_matrix_softmax) & "; CORRECT = " & to_string(MATRIX_SOFTMAX_OUTPUT_0(i, j))
          severity error;

        i := i + 1;
        j := 0;
      elsif (data_out_j_enable_matrix_softmax = '1' and not data_out_matrix_softmax = EMPTY) then
        -- Compare the matrix softmax result against the reference.
        a_matrix_softmax_calculated_case_3 : assert data_out_matrix_softmax = MATRIX_SOFTMAX_OUTPUT_0(i, j)
          report "MATRIX SOFTMAX: CALCULATED = " & to_string(data_out_matrix_softmax) & "; CORRECT = " & to_string(MATRIX_SOFTMAX_OUTPUT_0(i, j))
          severity error;

        j := j + 1;
      end if;
    end if;

  end process p_matrix_assertion;

  -- MATRIX SOFTMAX

  gen_model_matrix_softmax_test : if (ENABLE_ACCELERATOR_MATRIX_SOFTMAX_TEST) generate

    -- Connect the matrix softmax to the test signals.
    u_matrix_softmax : model_matrix_softmax
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_matrix_softmax,
        READY => ready_matrix_softmax,

        DATA_IN_I_ENABLE => data_in_i_enable_matrix_softmax,
        DATA_IN_J_ENABLE => data_in_j_enable_matrix_softmax,

        DATA_I_ENABLE => data_i_enable_matrix_softmax,
        DATA_J_ENABLE => data_j_enable_matrix_softmax,

        DATA_OUT_I_ENABLE => data_out_i_enable_matrix_softmax,
        DATA_OUT_J_ENABLE => data_out_j_enable_matrix_softmax,

        -- DATA
        SIZE_I_IN => size_i_in_matrix_softmax,
        SIZE_J_IN => size_j_in_matrix_softmax,
        DATA_IN   => data_in_matrix_softmax,
        DATA_OUT  => data_out_matrix_softmax
      );

  end generate gen_model_matrix_softmax_test;

  -- TENSOR DIFFERENTIATION

  gen_model_tensor_differentiation_test : if (ENABLE_ACCELERATOR_TENSOR_DIFFERENTIATION_TEST) generate

    -- Connect the tensor differentiation to the test signals.
    u_tensor_differentiation : model_tensor_differentiation
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_tensor_differentiation,
        READY => ready_tensor_differentiation,

        CONTROL => control_tensor_differentiation,

        DATA_IN_I_ENABLE => data_in_i_enable_tensor_differentiation,
        DATA_IN_J_ENABLE => data_in_j_enable_tensor_differentiation,
        DATA_IN_K_ENABLE => data_in_k_enable_tensor_differentiation,

        DATA_I_ENABLE => data_i_enable_tensor_differentiation,
        DATA_J_ENABLE => data_j_enable_tensor_differentiation,
        DATA_K_ENABLE => data_k_enable_tensor_differentiation,

        DATA_OUT_I_ENABLE => data_out_i_enable_tensor_differentiation,
        DATA_OUT_J_ENABLE => data_out_j_enable_tensor_differentiation,
        DATA_OUT_K_ENABLE => data_out_k_enable_tensor_differentiation,

        -- DATA
        SIZE_I_IN   => size_i_in_tensor_differentiation,
        SIZE_J_IN   => size_j_in_tensor_differentiation,
        SIZE_K_IN   => size_k_in_tensor_differentiation,
        LENGTH_I_IN => length_i_in_tensor_differentiation,
        LENGTH_J_IN => length_j_in_tensor_differentiation,
        LENGTH_K_IN => length_k_in_tensor_differentiation,
        DATA_IN     => data_in_tensor_differentiation,
        DATA_OUT    => data_out_tensor_differentiation
      );

  end generate gen_model_tensor_differentiation_test;

  -- TENSOR INTEGRATION

  gen_model_tensor_integration_test : if (ENABLE_ACCELERATOR_TENSOR_INTEGRATION_TEST) generate

    -- Connect the tensor integration to the test signals.
    u_tensor_integration : model_tensor_integration
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_tensor_integration,
        READY => ready_tensor_integration,

        DATA_IN_I_ENABLE => data_in_i_enable_tensor_integration,
        DATA_IN_J_ENABLE => data_in_j_enable_tensor_integration,
        DATA_IN_K_ENABLE => data_in_k_enable_tensor_integration,

        DATA_I_ENABLE => data_i_enable_tensor_integration,
        DATA_J_ENABLE => data_j_enable_tensor_integration,
        DATA_K_ENABLE => data_k_enable_tensor_integration,

        DATA_OUT_I_ENABLE => data_out_i_enable_tensor_integration,
        DATA_OUT_J_ENABLE => data_out_j_enable_tensor_integration,
        DATA_OUT_K_ENABLE => data_out_k_enable_tensor_integration,

        -- DATA
        SIZE_I_IN => size_i_in_tensor_integration,
        SIZE_J_IN => size_j_in_tensor_integration,
        SIZE_K_IN => size_k_in_tensor_integration,
        LENGTH_IN => length_in_tensor_integration,
        DATA_IN   => data_in_tensor_integration,
        DATA_OUT  => data_out_tensor_integration
      );

  end generate gen_model_tensor_integration_test;

  -- TENSOR SOFTMAX

  gen_model_tensor_softmax_test : if (ENABLE_ACCELERATOR_TENSOR_SOFTMAX_TEST) generate

    -- Connect the tensor softmax to the test signals.
    u_tensor_softmax : model_tensor_softmax
      generic map (
        DATA_SIZE    => DATA_SIZE,
        CONTROL_SIZE => CONTROL_SIZE
      )
      port map (
        -- GLOBAL
        clk => clk,
        rst => rst,

        -- CONTROL
        START => start_tensor_softmax,
        READY => ready_tensor_softmax,

        DATA_IN_I_ENABLE => data_in_i_enable_tensor_softmax,
        DATA_IN_J_ENABLE => data_in_j_enable_tensor_softmax,
        DATA_IN_K_ENABLE => data_in_k_enable_tensor_softmax,

        DATA_I_ENABLE => data_i_enable_tensor_softmax,
        DATA_J_ENABLE => data_j_enable_tensor_softmax,
        DATA_K_ENABLE => data_k_enable_tensor_softmax,

        DATA_OUT_I_ENABLE => data_out_i_enable_tensor_softmax,
        DATA_OUT_J_ENABLE => data_out_j_enable_tensor_softmax,
        DATA_OUT_K_ENABLE => data_out_k_enable_tensor_softmax,

        -- DATA
        SIZE_I_IN => size_i_in_tensor_softmax,
        SIZE_J_IN => size_j_in_tensor_softmax,
        SIZE_K_IN => size_k_in_tensor_softmax,
        DATA_IN   => data_in_tensor_softmax,
        DATA_OUT  => data_out_tensor_softmax
      );

  end generate gen_model_tensor_softmax_test;

  -- Check tensor outputs against the reference data.
  p_tensor_assertion : process (clk, rst)

    -- Local indices used to traverse the sample data.
    variable i : integer := 0;
    variable j : integer := 0;
    variable k : integer := 0;

  begin

    if rising_edge(clk) then
      if (ready_tensor_differentiation = '1' and data_out_i_enable_tensor_differentiation = '1' and data_out_j_enable_tensor_differentiation = '1' and data_out_k_enable_tensor_differentiation = '1') then
        -- Compare the tensor differentiation result against the reference.
        a_tensor_differentiation_calculated : assert data_out_tensor_differentiation = TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k)
          report "TENSOR DIFFERENTIATION: CALCULATED = " & to_string(data_out_tensor_differentiation) & "; CORRECT = " & to_string(TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k))
          severity error;

        i := 0;
        j := 0;
        k := 0;
      elsif (data_out_i_enable_tensor_differentiation = '1' and data_out_j_enable_tensor_differentiation = '1' and data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_differentiation = EMPTY) then
        -- Compare the tensor differentiation result against the reference.
        a_tensor_differentiation_calculated_case_2 : assert data_out_tensor_differentiation = TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k)
          report "TENSOR DIFFERENTIATION: CALCULATED = " & to_string(data_out_tensor_differentiation) & "; CORRECT = " & to_string(TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k))
          severity error;

        i := i + 1;
        j := 0;
        k := 0;
      elsif (data_out_j_enable_tensor_differentiation = '1' and data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_differentiation = EMPTY) then
        -- Compare the tensor differentiation result against the reference.
        a_tensor_differentiation_calculated_case_3 : assert data_out_tensor_differentiation = TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k)
          report "TENSOR DIFFERENTIATION: CALCULATED = " & to_string(data_out_tensor_differentiation) & "; CORRECT = " & to_string(TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k))
          severity error;

        j := j + 1;
        k := 0;
      elsif (data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_differentiation = EMPTY) then
        -- Compare the tensor differentiation result against the reference.
        a_tensor_differentiation_calculated_case_4 : assert data_out_tensor_differentiation = TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k)
          report "TENSOR DIFFERENTIATION: CALCULATED = " & to_string(data_out_tensor_differentiation) & "; CORRECT = " & to_string(TENSOR_DIFFERENTIATION_OUTPUT_0(i, j, k))
          severity error;

        k := k + 1;
      end if;

      if (ready_tensor_integration = '1' and data_out_i_enable_tensor_integration = '1' and data_out_j_enable_tensor_integration = '1' and data_out_k_enable_tensor_integration = '1') then
        -- Compare the tensor integration result against the reference.
        a_tensor_integration_calculated : assert data_out_tensor_integration = TENSOR_INTEGRATION_OUTPUT_0(i, j, k)
          report "TENSOR INTEGRATION: CALCULATED = " & to_string(data_out_tensor_integration) & "; CORRECT = " & to_string(TENSOR_INTEGRATION_OUTPUT_0(i, j, k))
          severity error;

        i := 0;
        j := 0;
        k := 0;
      elsif (data_out_i_enable_tensor_integration = '1' and data_out_j_enable_tensor_integration = '1' and data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_integration = EMPTY) then
        -- Compare the tensor integration result against the reference.
        a_tensor_integration_calculated_case_2 : assert data_out_tensor_integration = TENSOR_INTEGRATION_OUTPUT_0(i, j, k)
          report "TENSOR INTEGRATION: CALCULATED = " & to_string(data_out_tensor_integration) & "; CORRECT = " & to_string(TENSOR_INTEGRATION_OUTPUT_0(i, j, k))
          severity error;

        i := i + 1;
        j := 0;
        k := 0;
      elsif (data_out_j_enable_tensor_integration = '1' and data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_integration = EMPTY) then
        -- Compare the tensor integration result against the reference.
        a_tensor_integration_calculated_case_3 : assert data_out_tensor_integration = TENSOR_INTEGRATION_OUTPUT_0(i, j, k)
          report "TENSOR INTEGRATION: CALCULATED = " & to_string(data_out_tensor_integration) & "; CORRECT = " & to_string(TENSOR_INTEGRATION_OUTPUT_0(i, j, k))
          severity error;

        j := j + 1;
        k := 0;
      elsif (data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_integration = EMPTY) then
        -- Compare the tensor integration result against the reference.
        a_tensor_integration_calculated_case_4 : assert data_out_tensor_integration = TENSOR_INTEGRATION_OUTPUT_0(i, j, k)
          report "TENSOR INTEGRATION: CALCULATED = " & to_string(data_out_tensor_integration) & "; CORRECT = " & to_string(TENSOR_INTEGRATION_OUTPUT_0(i, j, k))
          severity error;

        k := k + 1;
      end if;

      if (ready_tensor_softmax = '1' and data_out_i_enable_tensor_softmax = '1' and data_out_j_enable_tensor_softmax = '1' and data_out_k_enable_tensor_softmax = '1') then
        -- Compare the tensor softmax result against the reference.
        a_tensor_softmax_calculated : assert data_out_tensor_softmax = TENSOR_SOFTMAX_OUTPUT_0(i, j, k)
          report "TENSOR SOFTMAX: CALCULATED = " & to_string(data_out_tensor_softmax) & "; CORRECT = " & to_string(TENSOR_SOFTMAX_OUTPUT_0(i, j, k))
          severity error;

        i := 0;
        j := 0;
        k := 0;
      elsif (data_out_i_enable_tensor_softmax = '1' and data_out_j_enable_tensor_softmax = '1' and data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_softmax = EMPTY) then
        -- Compare the tensor softmax result against the reference.
        a_tensor_softmax_calculated_case_2 : assert data_out_tensor_softmax = TENSOR_SOFTMAX_OUTPUT_0(i, j, k)
          report "TENSOR SOFTMAX: CALCULATED = " & to_string(data_out_tensor_softmax) & "; CORRECT = " & to_string(TENSOR_SOFTMAX_OUTPUT_0(i, j, k))
          severity error;

        i := i + 1;
        j := 0;
        k := 0;
      elsif (data_out_j_enable_tensor_softmax = '1' and data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_softmax = EMPTY) then
        -- Compare the tensor softmax result against the reference.
        a_tensor_softmax_calculated_case_3 : assert data_out_tensor_softmax = TENSOR_SOFTMAX_OUTPUT_0(i, j, k)
          report "TENSOR SOFTMAX: CALCULATED = " & to_string(data_out_tensor_softmax) & "; CORRECT = " & to_string(TENSOR_SOFTMAX_OUTPUT_0(i, j, k))
          severity error;

        j := j + 1;
        k := 0;
      elsif (data_out_k_enable_tensor_softmax = '1' and not data_out_tensor_softmax = EMPTY) then
        -- Compare the tensor softmax result against the reference.
        a_tensor_softmax_calculated_case_4 : assert data_out_tensor_softmax = TENSOR_SOFTMAX_OUTPUT_0(i, j, k)
          report "TENSOR SOFTMAX: CALCULATED = " & to_string(data_out_tensor_softmax) & "; CORRECT = " & to_string(TENSOR_SOFTMAX_OUTPUT_0(i, j, k))
          severity error;

        k := k + 1;
      end if;
    end if;

  end process p_tensor_assertion;

end model_calculus_testbench_architecture;
