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
--              Peripheral-DNC for MPSoC                                      --
--              Differentiable Neural Computer for MPSoC                      --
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
  use work.accelerator_core_vhdl_pkg.all;

-- Compute the write weighting from the supplied data streams.

entity accelerator_write_weighting is
  generic (
    -- Data and control widths in bits.
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 4
  );
  port (
    -- Clock and reset inputs.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Request and completion handshake.
    start : in    std_logic;
    ready : out   std_logic;

    a_in_enable : in    std_logic; -- for j in 0 to N-1
    c_in_enable : in    std_logic; -- for j in 0 to N-1

    a_out_enable : out   std_logic; -- for j in 0 to N-1
    c_out_enable : out   std_logic; -- for j in 0 to N-1

    w_out_enable : out   std_logic; -- for j in 0 to N-1

    -- Active dimension limits for the streamed operands.
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with A.
    a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    c_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input streams starting with GA.
    ga_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    gw_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Weight and bias results from the controller update.
    w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_write_weighting;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_write_weighting_architecture of accelerator_write_weighting is

  -- Functionality

  -- Interpolate allocation and content with the allocation and write gates.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_OUTPUT
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_n         : natural range 0 to MAX_DIM;
  signal idx_j         : natural range 0 to MAX_DIM;
  signal count_a       : natural range 0 to MAX_DIM;
  signal count_c       : natural range 0 to MAX_DIM;

  -- Buffered ga values.
  signal ga_buf : dnc_word;
  signal gw_buf : dnc_word;
  signal a_buf  : dnc_buffer_t(0 to MAX_DIM - 1);
  signal c_buf  : dnc_buffer_t(0 to MAX_DIM - 1);

begin

  -- Sequence the write weighting datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state <= STATE_STARTER;
      ready         <= '0';
      a_out_enable  <= '0';
      c_out_enable  <= '0';
      w_out_enable  <= '0';
      w_out         <= ZERO_DATA;
      idx_j         <= 0;
      len_n         <= 0;
      count_a       <= 0;
      count_c       <= 0;
    elsif rising_edge(clk) then
      ready        <= '0';
      a_out_enable <= '0';
      c_out_enable <= '0';
      w_out_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_n <= to_integer(unsigned(size_n_in));
            idx_j <= 0;
            if (to_integer(unsigned(size_n_in)) = 0) then
              ready <= '1';
            else
              count_a       <= 0;
              a_out_enable  <= '1';
              count_c       <= 0;
              c_out_enable  <= '1';
              ga_buf        <= ga_in;
              gw_buf        <= gw_in;
              current_state <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_a < len_n and a_in_enable = '1') then
            a_buf(count_a) <= a_in;
            count_a        <= count_a + 1;
            if (count_a + 1 < len_n) then
              a_out_enable <= '1';
            end if;
          end if;
          if (count_c < len_n and c_in_enable = '1') then
            c_buf(count_c) <= c_in;
            count_c        <= count_c + 1;
            if (count_c + 1 < len_n) then
              c_out_enable <= '1';
            end if;
          end if;
          if (count_a = len_n and count_c = len_n) then
            current_state <= STATE_OUTPUT;
          end if;

        when STATE_OUTPUT =>

          w_out        <= fp_mul(gw_buf, fp_add(fp_mul(ga_buf, a_buf(idx_j)), fp_mul(fp_sub(ONE_DATA, ga_buf), c_buf(idx_j))));
          w_out_enable <= '1';
          if (idx_j + 1 = len_n) then
            idx_j         <= 0;
            current_state <= STATE_STARTER;
            ready         <= '1';
          else
            idx_j <= idx_j + 1;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_write_weighting_architecture;
