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

-- Share series stimulus declarations with the test driver.
package accelerator_series_pkg is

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

  -- SCALAR-FUNCTIONALITY
  signal stimulus_accelerator_scalar_cosh_test          : boolean := false;
  signal stimulus_accelerator_scalar_exponentiator_test : boolean := false;
  signal stimulus_accelerator_scalar_logarithm_test     : boolean := false;
  signal stimulus_accelerator_scalar_sinh_test          : boolean := false;
  signal stimulus_accelerator_scalar_tanh_test          : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_scalar_cosh_case_0          : boolean := false;
  signal stimulus_accelerator_scalar_exponentiator_case_0 : boolean := false;
  signal stimulus_accelerator_scalar_logarithm_case_0     : boolean := false;
  signal stimulus_accelerator_scalar_sinh_case_0          : boolean := false;
  signal stimulus_accelerator_scalar_tanh_case_0          : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_scalar_cosh_case_1          : boolean := false;
  signal stimulus_accelerator_scalar_exponentiator_case_1 : boolean := false;
  signal stimulus_accelerator_scalar_logarithm_case_1     : boolean := false;
  signal stimulus_accelerator_scalar_sinh_case_1          : boolean := false;
  signal stimulus_accelerator_scalar_tanh_case_1          : boolean := false;

  -- VECTOR-FUNCTIONALITY
  signal stimulus_accelerator_vector_cosh_test          : boolean := false;
  signal stimulus_accelerator_vector_exponentiator_test : boolean := false;
  signal stimulus_accelerator_vector_logarithm_test     : boolean := false;
  signal stimulus_accelerator_vector_sinh_test          : boolean := false;
  signal stimulus_accelerator_vector_tanh_test          : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_vector_cosh_case_0          : boolean := false;
  signal stimulus_accelerator_vector_exponentiator_case_0 : boolean := false;
  signal stimulus_accelerator_vector_logarithm_case_0     : boolean := false;
  signal stimulus_accelerator_vector_sinh_case_0          : boolean := false;
  signal stimulus_accelerator_vector_tanh_case_0          : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_vector_cosh_case_1          : boolean := false;
  signal stimulus_accelerator_vector_exponentiator_case_1 : boolean := false;
  signal stimulus_accelerator_vector_logarithm_case_1     : boolean := false;
  signal stimulus_accelerator_vector_sinh_case_1          : boolean := false;
  signal stimulus_accelerator_vector_tanh_case_1          : boolean := false;

  -- MATRIX-FUNCTIONALITY
  signal stimulus_accelerator_matrix_cosh_test          : boolean := false;
  signal stimulus_accelerator_matrix_exponentiator_test : boolean := false;
  signal stimulus_accelerator_matrix_logarithm_test     : boolean := false;
  signal stimulus_accelerator_matrix_sinh_test          : boolean := false;
  signal stimulus_accelerator_matrix_tanh_test          : boolean := false;

  -- Selection flags for the case 0 stimulus group.
  signal stimulus_accelerator_matrix_cosh_case_0          : boolean := false;
  signal stimulus_accelerator_matrix_exponentiator_case_0 : boolean := false;
  signal stimulus_accelerator_matrix_logarithm_case_0     : boolean := false;
  signal stimulus_accelerator_matrix_sinh_case_0          : boolean := false;
  signal stimulus_accelerator_matrix_tanh_case_0          : boolean := false;

  -- Selection flags for the case 1 stimulus group.
  signal stimulus_accelerator_matrix_cosh_case_1          : boolean := false;
  signal stimulus_accelerator_matrix_exponentiator_case_1 : boolean := false;
  signal stimulus_accelerator_matrix_logarithm_case_1     : boolean := false;
  signal stimulus_accelerator_matrix_sinh_case_1          : boolean := false;
  signal stimulus_accelerator_matrix_tanh_case_1          : boolean := false;

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component accelerator_series_stimulus is
    generic (
      -- SYSTEM-SIZE
      DATA_SIZE    : integer := 128;
      CONTROL_SIZE : integer := 4;

      X : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- x out 0 to X-1
      Y : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- y out 0 to Y-1
      N : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- j out 0 to N-1
      W : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- k out 0 to W-1
      L : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE)); -- l out 0 to L-1
      R : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(64, DATA_SIZE))  -- i out 0 to R-1
    );
    port (
      -- Clock the fixture and synchronize request and response sampling.
      clk : out   std_logic;
      rst : out   std_logic;

      ------------------------------------------------------------------------------
      -- STIMULUS SCALAR
      ------------------------------------------------------------------------------

      -- SCALAR COSH
      -- Launch and completion handshake for scalar cosh.
      scalar_cosh_start : out   std_logic;
      scalar_cosh_ready : in    std_logic;

      -- Sample words for the scalar cosh datapath.
      scalar_cosh_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_cosh_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- SCALAR EXPONENTIATOR
      -- Launch and completion handshake for scalar exponentiator.
      scalar_exponentiator_start : out   std_logic;
      scalar_exponentiator_ready : in    std_logic;

      -- Sample words for the scalar exponentiator datapath.
      scalar_exponentiator_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_exponentiator_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- SCALAR LOGARITHM
      -- Launch and completion handshake for scalar logarithm.
      scalar_logarithm_start : out   std_logic;
      scalar_logarithm_ready : in    std_logic;

      -- Sample words for the scalar logarithm datapath.
      scalar_logarithm_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_logarithm_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- SCALAR SINH
      -- Launch and completion handshake for scalar sinh.
      scalar_sinh_start : out   std_logic;
      scalar_sinh_ready : in    std_logic;

      -- Sample words for the scalar sinh datapath.
      scalar_sinh_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_sinh_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- SCALAR TANH
      -- Launch and completion handshake for scalar tanh.
      scalar_tanh_start : out   std_logic;
      scalar_tanh_ready : in    std_logic;

      -- Sample words for the scalar tanh datapath.
      scalar_tanh_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      scalar_tanh_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      ------------------------------------------------------------------------------
      -- STIMULUS VECTOR
      ------------------------------------------------------------------------------

      -- VECTOR COSH
      -- Launch and completion handshake for vector cosh.
      vector_cosh_start : out   std_logic;
      vector_cosh_ready : in    std_logic;

      -- Qualify input transfers for the vector cosh path.
      vector_cosh_data_in_enable : out   std_logic;

      -- Qualify output transfers for the vector cosh path.
      vector_cosh_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector cosh.
      vector_cosh_size_in  : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_cosh_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_cosh_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- VECTOR EXPONENTIATOR
      -- Launch and completion handshake for vector exponentiator.
      vector_exponentiator_start : out   std_logic;
      vector_exponentiator_ready : in    std_logic;

      -- Qualify input transfers for the vector exponentiator path.
      vector_exponentiator_data_in_enable : out   std_logic;

      -- Qualify output transfers for the vector exponentiator path.
      vector_exponentiator_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector exponentiator.
      vector_exponentiator_size_in  : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_exponentiator_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_exponentiator_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- VECTOR LOGARITHM
      -- Launch and completion handshake for vector logarithm.
      vector_logarithm_start : out   std_logic;
      vector_logarithm_ready : in    std_logic;

      -- Qualify input transfers for the vector logarithm path.
      vector_logarithm_data_in_enable : out   std_logic;

      -- Qualify output transfers for the vector logarithm path.
      vector_logarithm_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector logarithm.
      vector_logarithm_size_in  : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_logarithm_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_logarithm_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- VECTOR SINH
      -- Launch and completion handshake for vector sinh.
      vector_sinh_start : out   std_logic;
      vector_sinh_ready : in    std_logic;

      -- Qualify input transfers for the vector sinh path.
      vector_sinh_data_in_enable : out   std_logic;

      -- Qualify output transfers for the vector sinh path.
      vector_sinh_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector sinh.
      vector_sinh_size_in  : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_sinh_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_sinh_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- VECTOR TANH
      -- Launch and completion handshake for vector tanh.
      vector_tanh_start : out   std_logic;
      vector_tanh_ready : in    std_logic;

      -- Qualify input transfers for the vector tanh path.
      vector_tanh_data_in_enable : out   std_logic;

      -- Qualify output transfers for the vector tanh path.
      vector_tanh_data_out_enable : in    std_logic;

      -- Operand dimensions and sample words for vector tanh.
      vector_tanh_size_in  : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      vector_tanh_data_in  : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      vector_tanh_data_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      ------------------------------------------------------------------------------
      -- STIMULUS MATRIX
      ------------------------------------------------------------------------------

      -- MATRIX COSH
      -- Launch and completion handshake for matrix cosh.
      matrix_cosh_start : out   std_logic;
      matrix_cosh_ready : in    std_logic;

      -- Qualify input transfers for the matrix cosh path.
      matrix_cosh_data_in_i_enable : out   std_logic;
      matrix_cosh_data_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix cosh path.
      matrix_cosh_data_out_i_enable : in    std_logic;
      matrix_cosh_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix cosh.
      matrix_cosh_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_cosh_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_cosh_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_cosh_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- MATRIX EXPONENTIATOR
      -- Launch and completion handshake for matrix exponentiator.
      matrix_exponentiator_start : out   std_logic;
      matrix_exponentiator_ready : in    std_logic;

      -- Qualify input transfers for the matrix exponentiator path.
      matrix_exponentiator_data_in_i_enable : out   std_logic;
      matrix_exponentiator_data_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix exponentiator path.
      matrix_exponentiator_data_out_i_enable : in    std_logic;
      matrix_exponentiator_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix exponentiator.
      matrix_exponentiator_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_exponentiator_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_exponentiator_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_exponentiator_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- MATRIX LOGARITHM
      -- Launch and completion handshake for matrix logarithm.
      matrix_logarithm_start : out   std_logic;
      matrix_logarithm_ready : in    std_logic;

      -- Qualify input transfers for the matrix logarithm path.
      matrix_logarithm_data_in_i_enable : out   std_logic;
      matrix_logarithm_data_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix logarithm path.
      matrix_logarithm_data_out_i_enable : in    std_logic;
      matrix_logarithm_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix logarithm.
      matrix_logarithm_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_logarithm_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_logarithm_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_logarithm_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- MATRIX SINH
      -- Launch and completion handshake for matrix sinh.
      matrix_sinh_start : out   std_logic;
      matrix_sinh_ready : in    std_logic;

      -- Qualify input transfers for the matrix sinh path.
      matrix_sinh_data_in_i_enable : out   std_logic;
      matrix_sinh_data_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix sinh path.
      matrix_sinh_data_out_i_enable : in    std_logic;
      matrix_sinh_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix sinh.
      matrix_sinh_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_sinh_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_sinh_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_sinh_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- MATRIX TANH
      -- Launch and completion handshake for matrix tanh.
      matrix_tanh_start : out   std_logic;
      matrix_tanh_ready : in    std_logic;

      -- Qualify input transfers for the matrix tanh path.
      matrix_tanh_data_in_i_enable : out   std_logic;
      matrix_tanh_data_in_j_enable : out   std_logic;

      -- Qualify output transfers for the matrix tanh path.
      matrix_tanh_data_out_i_enable : in    std_logic;
      matrix_tanh_data_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for matrix tanh.
      matrix_tanh_size_i_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_tanh_size_j_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      matrix_tanh_data_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      matrix_tanh_data_out  : in    std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component;

------------------------------------------------------------------------------
-- Functions
------------------------------------------------------------------------------

end accelerator_series_pkg;
