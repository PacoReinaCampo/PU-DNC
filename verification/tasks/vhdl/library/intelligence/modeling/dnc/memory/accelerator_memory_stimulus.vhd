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
-- out the Software without restriction, including without limitation the rights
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
  use work.accelerator_memory_pkg.all;

-- Sequence memory inputs and observe completion under the selected test controls.

entity accelerator_memory_stimulus is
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

    -- FORWARD WEIGHTING
    -- Launch and completion handshake for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_start : out   std_logic;
    accelerator_memory_forward_weighting_ready : in    std_logic;

    -- Qualify input samples on the G stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_l_in_g_enable : out   std_logic;
    accelerator_memory_forward_weighting_l_in_j_enable : out   std_logic;

    -- Qualify output samples on the G stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_l_out_g_enable : in    std_logic;
    accelerator_memory_forward_weighting_l_out_j_enable : in    std_logic;

    -- Qualify input samples on the W stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_w_in_i_enable : out   std_logic;
    accelerator_memory_forward_weighting_w_in_j_enable : out   std_logic;

    -- Qualify output samples on the W stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_w_out_i_enable : in    std_logic;
    accelerator_memory_forward_weighting_w_out_j_enable : in    std_logic;

    -- Qualify output samples on the F stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_f_out_i_enable : in    std_logic;
    accelerator_memory_forward_weighting_f_out_j_enable : in    std_logic;

    -- Operand dimensions and sample words for accelerator memory forward weighting r.
    accelerator_memory_forward_weighting_size_r_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);
    accelerator_memory_forward_weighting_size_n_in : out   std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input samples on the L stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_l_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input samples on the W stream for accelerator memory forward weighting.
    accelerator_memory_forward_weighting_w_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Output samples on the F stream for accelerator memory forward weighting.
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

    -- Input samples on the U stream for accelerator memory sort vector.
    accelerator_memory_sort_vector_u_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Output samples on the PHI stream for accelerator memory sort vector.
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
    accelerator_memory_pi_read_in_p_enable : out   std_logic; -- for i out 0 to 2

    accelerator_memory_pi_read_out_i_enable : in    std_logic; -- for i out 0 to R-1
    accelerator_memory_pi_read_out_p_enable : in    std_logic; -- for i out 0 to 2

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

    -- Input samples on the READ stream for accelerator memory k.
    accelerator_memory_k_read_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_beta_read_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_f_read_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_pi_read_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input samples on the WRITE stream for accelerator memory k.
    accelerator_memory_k_write_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_beta_write_in : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_e_write_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_v_write_in    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_ga_write_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    accelerator_memory_gw_write_in   : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Output samples on the R stream for accelerator memory.
    accelerator_memory_r_out : in    std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_memory_stimulus;

-- Drive the configured cases and sequence the input streams.

architecture accelerator_memory_stimulus_architecture of accelerator_memory_stimulus is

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

  -- Track stream positions across operand dimensions.
  signal index_i_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal index_j_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);
  signal index_k_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);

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

  -- FUNCTIONALITY
  accelerator_memory_sort_vector_start <= start_int;

  ------------------------------------------------------------------------------
  -- STIMULUS
  ------------------------------------------------------------------------------

  -- Run the enabled cases and advance the operand streams.
  p_main_test : process
  begin

    if (STIMULUS_ACCELERATOR_MEMORY_SORT_VECTOR_TEST) then
      -------------------------------------------------------------------
      MONITOR_TEST <= "STIMULUS_ACCELERATOR_MEMORY_SORT_VECTOR_TEST    ";
      -------------------------------------------------------------------

      -- DATA
      accelerator_memory_sort_vector_size_n_in <= THREE_CONTROL;

      if (STIMULUS_ACCELERATOR_MEMORY_SORT_VECTOR_CASE_0) then
        -------------------------------------------------------------------
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MEMORY_SORT_VECTOR_CASE 0  ";
        -------------------------------------------------------------------

        -- INITIAL CONDITIONS
        -- DATA
        accelerator_memory_sort_vector_u_in <= ZERO_DATA;

        -- LOOP
        index_i_loop <= ZERO_CONTROL;

        SORT_VECTOR_FIRST_RUN : loop

          if (accelerator_memory_sort_vector_u_out_enable = '1' and (unsigned(index_i_loop) = unsigned(accelerator_memory_sort_vector_size_n_in) - unsigned(ONE_CONTROL))) then
            -- CONTROL
            accelerator_memory_sort_vector_u_in_enable <= '1';

            -- DATA
            accelerator_memory_sort_vector_u_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            -- LOOP
            index_i_loop <= ZERO_CONTROL;
          elsif ((accelerator_memory_sort_vector_u_out_enable = '1' or accelerator_memory_sort_vector_start = '1') and (unsigned(index_i_loop) < unsigned(accelerator_memory_sort_vector_size_n_in) - unsigned(ONE_CONTROL))) then
            -- CONTROL
            accelerator_memory_sort_vector_u_in_enable <= '1';

            -- DATA
            accelerator_memory_sort_vector_u_in <= VECTOR_SAMPLE_A(to_integer(unsigned(index_i_loop)));

            -- LOOP
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            -- CONTROL
            accelerator_memory_sort_vector_u_in_enable <= '0';
          end if;

          -- GLOBAL
          wait until rising_edge(clk_int);

          -- CONTROL
          exit SORT_VECTOR_FIRST_RUN when accelerator_memory_sort_vector_ready = '1';

        end loop SORT_VECTOR_FIRST_RUN;

      end if;

      if (STIMULUS_ACCELERATOR_MEMORY_SORT_VECTOR_CASE_1) then
        -------------------------------------------------------------------
        MONITOR_CASE <= "STIMULUS_ACCELERATOR_MEMORY_SORT_VECTOR_CASE 1  ";
        -------------------------------------------------------------------

        -- INITIAL CONDITIONS
        -- DATA
        accelerator_memory_sort_vector_u_in <= ZERO_DATA;

        -- LOOP
        index_i_loop <= ZERO_CONTROL;

        SORT_VECTOR_SECOND_RUN : loop

          if (accelerator_memory_sort_vector_u_out_enable = '1' and (unsigned(index_i_loop) = unsigned(accelerator_memory_sort_vector_size_n_in) - unsigned(ONE_CONTROL))) then
            -- CONTROL
            accelerator_memory_sort_vector_u_in_enable <= '1';

            -- DATA
            accelerator_memory_sort_vector_u_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            -- LOOP
            index_i_loop <= ZERO_CONTROL;
          elsif ((accelerator_memory_sort_vector_u_out_enable = '1' or accelerator_memory_sort_vector_start = '1') and (unsigned(index_i_loop) < unsigned(accelerator_memory_sort_vector_size_n_in) - unsigned(ONE_CONTROL))) then
            -- CONTROL
            accelerator_memory_sort_vector_u_in_enable <= '1';

            -- DATA
            accelerator_memory_sort_vector_u_in <= VECTOR_SAMPLE_B(to_integer(unsigned(index_i_loop)));

            -- LOOP
            index_i_loop <= std_logic_vector(unsigned(index_i_loop) + unsigned(ONE_CONTROL));
          else
            -- CONTROL
            accelerator_memory_sort_vector_u_in_enable <= '0';
          end if;

          -- GLOBAL
          wait until rising_edge(clk_int);

          -- CONTROL
          exit SORT_VECTOR_SECOND_RUN when accelerator_memory_sort_vector_ready = '1';

        end loop SORT_VECTOR_SECOND_RUN;

      end if;

      wait for WORKING;
    end if;

    -- Use the final assertion to stop the stimulus sequence.
    a_end_of_test : assert false
      report "END OF TEST"
      severity failure;

  end process p_main_test;

end architecture accelerator_memory_stimulus_architecture;
