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

-- Share memory stimulus declarations with the test driver.
package accelerator_memory_pkg is

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------

  -- SYSTEM-SIZE
  constant DATA_SIZE : integer := 64;

  -- Bounds for the test buffer dimensions.
  constant CONTROL_X_SIZE : integer := 3;
  constant CONTROL_Y_SIZE : integer := 3;
  constant CONTROL_Z_SIZE : integer := 3;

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

  -- INTEGERS
  -- Signed integer samples resized to the configured data width.
  constant INT_P_ZERO  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(0, DATA_SIZE));
  constant INT_P_ONE   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(1, DATA_SIZE));
  constant INT_P_TWO   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(2, DATA_SIZE));
  constant INT_P_THREE : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(3, DATA_SIZE));
  constant INT_P_FOUR  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(4, DATA_SIZE));
  constant INT_P_FIVE  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(5, DATA_SIZE));
  constant INT_P_SIX   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(6, DATA_SIZE));
  constant INT_P_SEVEN : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(7, DATA_SIZE));
  constant INT_P_EIGHT : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(8, DATA_SIZE));
  constant INT_P_NINE  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(9, DATA_SIZE));

  -- Signed integer samples resized to the configured data width.
  constant INT_N_ONE   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-1, DATA_SIZE));
  constant INT_N_TWO   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-2, DATA_SIZE));
  constant INT_N_THREE : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-3, DATA_SIZE));
  constant INT_N_FOUR  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-4, DATA_SIZE));
  constant INT_N_FIVE  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-5, DATA_SIZE));
  constant INT_N_SIX   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-6, DATA_SIZE));
  constant INT_N_SEVEN : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-7, DATA_SIZE));
  constant INT_N_EIGHT : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-8, DATA_SIZE));
  constant INT_N_NINE  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_signed(-9, DATA_SIZE));

  -- FLOATS
  -- Floating-point sample words encoded as bit patterns.
  constant FLOAT_P_ZERO  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"0000000000000000";
  constant FLOAT_P_ONE   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"3FF199999999999A";
  constant FLOAT_P_TWO   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"400199999999999A";
  constant FLOAT_P_THREE : std_logic_vector(DATA_SIZE - 1 downto 0) := X"400A666666666666";
  constant FLOAT_P_FOUR  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"401199999999999A";
  constant FLOAT_P_FIVE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"4016000000000000";
  constant FLOAT_P_SIX   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"401A666666666666";
  constant FLOAT_P_SEVEN : std_logic_vector(DATA_SIZE - 1 downto 0) := X"401ECCCCCCCCCCCD";
  constant FLOAT_P_EIGHT : std_logic_vector(DATA_SIZE - 1 downto 0) := X"402199999999999A";
  constant FLOAT_P_NINE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"4023CCCCCCCCCCCD";
  constant FLOAT_P_INF   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"7FF0000000000000";

  -- Floating-point sample words encoded as bit patterns.
  constant FLOAT_N_ZERO  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"8000000000000000";
  constant FLOAT_N_ONE   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"BFF199999999999A";
  constant FLOAT_N_TWO   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C00199999999999A";
  constant FLOAT_N_THREE : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C00A666666666666";
  constant FLOAT_N_FOUR  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C01199999999999A";
  constant FLOAT_N_FIVE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C016000000000000";
  constant FLOAT_N_SIX   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C01A666666666666";
  constant FLOAT_N_SEVEN : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C01ECCCCCCCCCCCD";
  constant FLOAT_N_EIGHT : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C02199999999999A";
  constant FLOAT_N_NINE  : std_logic_vector(DATA_SIZE - 1 downto 0) := X"C023CCCCCCCCCCCD";
  constant FLOAT_N_INF   : std_logic_vector(DATA_SIZE - 1 downto 0) := X"FFF0000000000000";

  -- Buffer
  -- Test operands for scalar operations.
  constant SCALAR_SAMPLE_A : std_logic_vector(DATA_SIZE - 1 downto 0) := FLOAT_P_NINE;
  constant SCALAR_SAMPLE_B : std_logic_vector(DATA_SIZE - 1 downto 0) := FLOAT_N_FOUR;

  -- Storage layout for tensor buffer samples.

  type tensor_buffer_t is array(0 to CONTROL_X_SIZE - 1, 0 to CONTROL_Y_SIZE - 1, 0 to CONTROL_Z_SIZE - 1) of std_logic_vector(DATA_SIZE - 1 downto 0);

  -- Storage layout for matrix buffer samples.

  type matrix_buffer_t is array(0 to CONTROL_X_SIZE - 1, 0 to CONTROL_Y_SIZE - 1) of std_logic_vector(DATA_SIZE - 1 downto 0);

  -- Storage layout for vector buffer samples.

  type vector_buffer_t is array(0 to CONTROL_X_SIZE - 1) of std_logic_vector(DATA_SIZE - 1 downto 0);

  -- Test operands for tensor operations.
  constant TENSOR_SAMPLE_A : tensor_buffer_t := (((FLOAT_P_TWO, FLOAT_P_ONE, FLOAT_P_FOUR), (FLOAT_P_NINE, FLOAT_P_FOUR, FLOAT_P_TWO), (FLOAT_P_ONE, FLOAT_P_ONE, FLOAT_P_TWO)), ((FLOAT_P_EIGHT, FLOAT_P_SIX, FLOAT_P_TWO), (FLOAT_P_EIGHT, FLOAT_P_FIVE, FLOAT_P_TWO), (FLOAT_P_ONE, FLOAT_P_FOUR, FLOAT_P_ONE)), ((FLOAT_P_THREE, FLOAT_P_ONE, FLOAT_P_SIX), (FLOAT_P_FIVE, FLOAT_P_ZERO, FLOAT_P_FOUR), (FLOAT_P_FIVE, FLOAT_P_EIGHT, FLOAT_P_FIVE)));
  constant TENSOR_SAMPLE_B : tensor_buffer_t := (((FLOAT_P_ONE, FLOAT_P_THREE, FLOAT_P_ONE), (FLOAT_P_TWO, FLOAT_P_FOUR, FLOAT_P_EIGHT), (FLOAT_P_FOUR, FLOAT_P_ONE, FLOAT_P_TWO)), ((FLOAT_P_NINE, FLOAT_P_ONE, FLOAT_P_FIVE), (FLOAT_P_NINE, FLOAT_P_EIGHT, FLOAT_P_ONE), (FLOAT_P_FIVE, FLOAT_P_EIGHT, FLOAT_P_FOUR)), ((FLOAT_P_FIVE, FLOAT_P_FOUR, FLOAT_P_ONE), (FLOAT_P_THREE, FLOAT_P_FOUR, FLOAT_P_SIX), (FLOAT_P_ONE, FLOAT_P_EIGHT, FLOAT_P_EIGHT)));

  -- Test operands for matrix operations.
  constant MATRIX_SAMPLE_A : matrix_buffer_t := ((FLOAT_P_ONE, FLOAT_P_FOUR, FLOAT_P_ONE), (FLOAT_P_ZERO, FLOAT_P_EIGHT, FLOAT_P_FOUR), (FLOAT_P_FIVE, FLOAT_P_THREE, FLOAT_P_NINE));
  constant MATRIX_SAMPLE_B : matrix_buffer_t := ((FLOAT_P_ONE, FLOAT_P_TWO, FLOAT_P_SIX), (FLOAT_P_ONE, FLOAT_P_THREE, FLOAT_P_SIX), (FLOAT_P_EIGHT, FLOAT_P_FOUR, FLOAT_P_FOUR));

  -- Test operands for vector operations.
  constant VECTOR_SAMPLE_A : vector_buffer_t := (FLOAT_P_FOUR, FLOAT_P_SEVEN, FLOAT_N_THREE);
  constant VECTOR_SAMPLE_B : vector_buffer_t := (FLOAT_P_THREE, FLOAT_N_NINE, FLOAT_N_ONE);

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

  -- Expose the current test and case names in waveforms.
  signal monitor_test : string(40 downto 1) := "                                        ";
  signal monitor_case : string(40 downto 1) := "                                        ";

  -- FUNCTIONALITY
  -- Selection flags for the test stimulus group.
  signal stimulus_accelerator_memory_forward_weighting_test   : boolean := false;
  signal stimulus_accelerator_memory_forward_weighting_case_0 : boolean := false;
  signal stimulus_accelerator_memory_forward_weighting_case_1 : boolean := false;

  -- Selection flags for the test stimulus group.
  signal stimulus_accelerator_memory_sort_vector_test   : boolean := false;
  signal stimulus_accelerator_memory_sort_vector_case_0 : boolean := false;
  signal stimulus_accelerator_memory_sort_vector_case_1 : boolean := false;

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component accelerator_memory_stimulus is
    generic (
      -- SYSTEM-SIZE
      DATA_SIZE    : integer := 128;
      CONTROL_SIZE : integer := 64;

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

      -- FORWARD WEIGHTING
      -- Launch and completion handshake for accelerator memory forward weighting.
      accelerator_memory_forward_weighting_start : out   std_logic;
      accelerator_memory_forward_weighting_ready : in    std_logic;

      -- Qualify input transfers for the accelerator memory forward weighting g path.
      accelerator_memory_forward_weighting_l_in_g_enable : out   std_logic;
      accelerator_memory_forward_weighting_l_in_j_enable : out   std_logic;

      -- Qualify output transfers for the accelerator memory forward weighting g path.
      accelerator_memory_forward_weighting_l_out_g_enable : in    std_logic;
      accelerator_memory_forward_weighting_l_out_j_enable : in    std_logic;

      -- Qualify input transfers for the accelerator memory forward weighting w path.
      accelerator_memory_forward_weighting_w_in_i_enable : out   std_logic;
      accelerator_memory_forward_weighting_w_in_j_enable : out   std_logic;

      -- Qualify output transfers for the accelerator memory forward weighting w path.
      accelerator_memory_forward_weighting_w_out_i_enable : in    std_logic;
      accelerator_memory_forward_weighting_w_out_j_enable : in    std_logic;

      -- Qualify output transfers for the accelerator memory forward weighting f path.
      accelerator_memory_forward_weighting_f_out_i_enable : in    std_logic;
      accelerator_memory_forward_weighting_f_out_j_enable : in    std_logic;

      -- Operand dimensions and sample words for accelerator memory forward weighting r.
      accelerator_memory_forward_weighting_size_r_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      accelerator_memory_forward_weighting_size_n_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input words for accelerator memory forward weighting l transfers.
      accelerator_memory_forward_weighting_l_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input words for accelerator memory forward weighting w transfers.
      accelerator_memory_forward_weighting_w_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Output words for accelerator memory forward weighting f transfers.
      accelerator_memory_forward_weighting_f_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- SORT VECTOR
      -- Launch and completion handshake for accelerator memory sort vector.
      accelerator_memory_sort_vector_start : out   std_logic;
      accelerator_memory_sort_vector_ready : in    std_logic;

      accelerator_memory_sort_vector_u_in_enable : out   std_logic; -- for j in 0 to N-1

      accelerator_memory_sort_vector_u_out_enable : in    std_logic; -- for j in 0 to N-1

      accelerator_memory_sort_vector_phi_out_enable : in    std_logic; -- for j in 0 to N-1

      -- Operand dimensions and sample words for accelerator memory sort vector n.
      accelerator_memory_sort_vector_size_n_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input words for accelerator memory sort vector u transfers.
      accelerator_memory_sort_vector_u_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Output words for accelerator memory sort vector phi transfers.
      accelerator_memory_sort_vector_phi_out : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- ADDRESSING
      -- Launch and completion handshake for accelerator memory.
      accelerator_memory_start : out   std_logic;
      accelerator_memory_ready : in    std_logic;

      accelerator_memory_k_read_in_i_enable : out   std_logic; -- for i out 0 to R-1
      accelerator_memory_k_read_in_k_enable : out   std_logic; -- for k out 0 to W-1

      accelerator_memory_k_read_out_i_enable : in    std_logic; -- for i out 0 to R-1
      accelerator_memory_k_read_out_k_enable : in    std_logic; -- for k out 0 to W-1

      accelerator_memory_beta_read_in_enable : out   std_logic; -- for i out 0 to R-1

      accelerator_memory_beta_read_out_enable : in    std_logic; -- for i out 0 to R-1

      accelerator_memory_f_read_in_enable : out   std_logic; -- for i out 0 to R-1

      accelerator_memory_f_read_out_enable : in    std_logic; -- for i out 0 to R-1

      accelerator_memory_pi_read_in_i_enable : out   std_logic; -- for i out 0 to R-1
      accelerator_memory_pi_read_in_p_enable : out   std_logic; -- for p out 0 to 2

      accelerator_memory_pi_read_out_i_enable : in    std_logic; -- for i out 0 to R-1
      accelerator_memory_pi_read_out_p_enable : in    std_logic; -- for p out 0 to 2

      accelerator_memory_k_write_in_k_enable : out   std_logic; -- for k out 0 to W-1
      accelerator_memory_e_write_in_k_enable : out   std_logic; -- for k out 0 to W-1
      accelerator_memory_v_write_in_k_enable : out   std_logic; -- for k out 0 to W-1

      accelerator_memory_k_write_out_k_enable : in    std_logic; -- for k out 0 to W-1
      accelerator_memory_e_write_out_k_enable : in    std_logic; -- for k out 0 to W-1
      accelerator_memory_v_write_out_k_enable : in    std_logic; -- for k out 0 to W-1

      accelerator_memory_r_out_i_enable : in    std_logic; -- for i out 0 to R-1
      accelerator_memory_r_out_k_enable : in    std_logic; -- for k out 0 to W-1

      -- Operand dimensions and sample words for accelerator memory r.
      accelerator_memory_size_r_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      accelerator_memory_size_n_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
      accelerator_memory_size_w_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input words for accelerator memory k read transfers.
      accelerator_memory_k_read_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_beta_read_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_f_read_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_pi_read_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input words for accelerator memory k write transfers.
      accelerator_memory_k_write_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_beta_write_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_e_write_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_v_write_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_ga_write_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      accelerator_memory_gw_write_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Output words for accelerator memory r transfers.
      accelerator_memory_r_out : in    std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component;

------------------------------------------------------------------------------
-- Functions
------------------------------------------------------------------------------

end accelerator_memory_pkg;
