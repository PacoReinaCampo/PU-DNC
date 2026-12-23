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
  use work.accelerator_math_pkg.all;
  use work.accelerator_top_pkg.all;

-- Sequence top inputs and observe completion under the selected test controls.

entity accelerator_top_stimulus is
  generic (
    -- SYSTEM-SIZE
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 64;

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

    -- Launch and completion handshake for accelerator top.
    accelerator_top_start : out   std_logic;
    accelerator_top_ready : in    std_logic;

    -- Qualify input samples on the W stream for accelerator top.
    accelerator_top_w_in_l_enable : out   std_logic;
    accelerator_top_w_in_x_enable : out   std_logic;

    -- Qualify output samples on the W stream for accelerator top.
    accelerator_top_w_out_l_enable : in    std_logic;
    accelerator_top_w_out_x_enable : in    std_logic;

    -- Qualify input transfers for the accelerator top path.
    accelerator_top_k_in_i_enable : out   std_logic;
    accelerator_top_k_in_l_enable : out   std_logic;
    accelerator_top_k_in_k_enable : out   std_logic;

    -- Qualify output transfers for the accelerator top path.
    accelerator_top_k_out_i_enable : in    std_logic;
    accelerator_top_k_out_l_enable : in    std_logic;
    accelerator_top_k_out_k_enable : in    std_logic;

    -- Qualify input samples on the U stream for accelerator top.
    accelerator_top_u_in_l_enable : out   std_logic;
    accelerator_top_u_in_p_enable : out   std_logic;

    -- Qualify output samples on the U stream for accelerator top.
    accelerator_top_u_out_l_enable : in    std_logic;
    accelerator_top_u_out_p_enable : in    std_logic;

    -- Qualify input samples on the V stream for accelerator top.
    accelerator_top_v_in_l_enable : out   std_logic;
    accelerator_top_v_in_s_enable : out   std_logic;

    -- Qualify output samples on the V stream for accelerator top.
    accelerator_top_v_out_l_enable : in    std_logic;
    accelerator_top_v_out_s_enable : in    std_logic;

    -- Qualify input samples on the D stream for accelerator top.
    accelerator_top_d_in_i_enable : out   std_logic;
    accelerator_top_d_in_l_enable : out   std_logic;
    accelerator_top_d_in_m_enable : out   std_logic;

    -- Qualify output samples on the D stream for accelerator top.
    accelerator_top_d_out_i_enable : in    std_logic;
    accelerator_top_d_out_l_enable : in    std_logic;
    accelerator_top_d_out_m_enable : in    std_logic;

    -- Qualify input transfers for the accelerator top path.
    accelerator_top_b_in_enable : out   std_logic;

    -- Qualify output transfers for the accelerator top path.
    accelerator_top_b_out_enable : in    std_logic;

    -- Qualify input samples on the X stream for accelerator top.
    accelerator_top_x_in_enable : out   std_logic;

    -- Qualify output samples on the X stream for accelerator top.
    accelerator_top_x_out_enable : in    std_logic;

    -- Qualify input samples on the P stream for accelerator top.
    accelerator_top_p_in_i_enable : out   std_logic;
    accelerator_top_p_in_y_enable : out   std_logic;
    accelerator_top_p_in_k_enable : out   std_logic;

    -- Qualify output samples on the P stream for accelerator top.
    accelerator_top_p_out_i_enable : in    std_logic;
    accelerator_top_p_out_y_enable : in    std_logic;
    accelerator_top_p_out_k_enable : in    std_logic;

    -- Qualify input samples on the Y stream for accelerator top q.
    accelerator_top_q_in_y_enable : out   std_logic;
    accelerator_top_q_in_l_enable : out   std_logic;

    -- Qualify output samples on the Y stream for accelerator top q.
    accelerator_top_q_out_y_enable : in    std_logic;
    accelerator_top_q_out_l_enable : in    std_logic;

    -- Qualify output samples on the Y stream for accelerator top.
    accelerator_top_y_out_enable : in    std_logic;

    -- Operand dimensions and sample words for accelerator top x.
    accelerator_top_size_x_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    accelerator_top_size_y_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    accelerator_top_size_n_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    accelerator_top_size_w_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    accelerator_top_size_l_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    accelerator_top_size_r_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input samples on the W stream for accelerator top.
    accelerator_top_w_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_top_k_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_top_u_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_top_v_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_top_d_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_top_b_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input samples on the X stream for accelerator top.
    accelerator_top_x_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input samples on the P stream for accelerator top.
    accelerator_top_p_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_top_q_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Output samples on the Y stream for accelerator top.
    accelerator_top_y_out : in    std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_top_stimulus;

-- Drive the configured cases and sequence the input streams.

architecture accelerator_top_stimulus_architecture of accelerator_top_stimulus is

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

  -- Zero word at the configured field width.
  constant ZERO_CONTROL  : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(0, CONTROL_SIZE));
  constant ONE_CONTROL   : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(1, CONTROL_SIZE));
  constant TWO_CONTROL   : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(2, CONTROL_SIZE));
  constant THREE_CONTROL : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(3, CONTROL_SIZE));

  -- Zero word at the configured field width.
  constant ZERO_DATA  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(0, DATA_SIZE));
  constant ONE_DATA   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(1, DATA_SIZE));
  constant TWO_DATA   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(2, DATA_SIZE));
  constant THREE_DATA : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(3, DATA_SIZE));

  -- Full-width stimulus pattern.
  constant FULL  : std_logic_vector(DATA_SIZE - 1 downto 0) := (others => '1');
  constant EMPTY : std_logic_vector(DATA_SIZE - 1 downto 0) := (others => '0');

  -- Bit pattern for the base of natural logarithms.
  constant EULER : std_logic_vector(DATA_SIZE - 1 downto 0) := (others => '0');

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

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

  -- rst generation
  p_reset : process
  begin

    rst_int <= '0';
    wait for WAITING;

    rst_int <= '1';
    wait for WORKING;

  end process p_reset;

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

  -- FUNCTIONALITY
  accelerator_top_start <= start_int;

  ------------------------------------------------------------------------------
  -- STIMULUS
  ------------------------------------------------------------------------------

  -- Run the enabled cases and advance the operand streams.
  p_main_test : process
  begin

    if (STIMULUS_ACCELERATOR_TOP_TEST) then
      -------------------------------------------------------------------
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_TOP_TEST                   ";
      -------------------------------------------------------------------

      -------------------------------------------------------------------
      MONITOR_CASE <= "STIMULUS_ACCELERATOR_TOP_CASE_0                 ";
      -------------------------------------------------------------------

      if (STIMULUS_ACCELERATOR_TOP_CASE_0) then
        accelerator_top_size_x_in <= EMPTY;
        accelerator_top_size_y_in <= EMPTY;
        accelerator_top_size_n_in <= EMPTY;
        accelerator_top_size_w_in <= EMPTY;
        accelerator_top_size_l_in <= EMPTY;
        accelerator_top_size_r_in <= EMPTY;

        accelerator_top_w_in <= EMPTY;
        accelerator_top_k_in <= EMPTY;
        accelerator_top_u_in <= EMPTY;
        accelerator_top_v_in <= EMPTY;
        accelerator_top_d_in <= EMPTY;
        accelerator_top_b_in <= EMPTY;

        accelerator_top_x_in <= EMPTY;
      end if;

      -------------------------------------------------------------------
      MONITOR_CASE <= "STIMULUS_ACCELERATOR_TOP_CASE_1                 ";
      -------------------------------------------------------------------

      if (STIMULUS_ACCELERATOR_TOP_CASE_1) then
        accelerator_top_size_x_in <= FULL;
        accelerator_top_size_y_in <= FULL;
        accelerator_top_size_n_in <= FULL;
        accelerator_top_size_w_in <= FULL;
        accelerator_top_size_l_in <= FULL;
        accelerator_top_size_r_in <= FULL;

        accelerator_top_w_in <= FULL;
        accelerator_top_k_in <= FULL;
        accelerator_top_u_in <= FULL;
        accelerator_top_v_in <= FULL;
        accelerator_top_d_in <= FULL;
        accelerator_top_b_in <= FULL;

        accelerator_top_x_in <= FULL;
      end if;

      wait for WORKING;
    end if;

    -- Use the final assertion to stop the stimulus sequence.
    a_end_of_test : assert false
      report "END OF TEST"
      severity failure;

  end process p_main_test;

end architecture accelerator_top_stimulus_architecture;
