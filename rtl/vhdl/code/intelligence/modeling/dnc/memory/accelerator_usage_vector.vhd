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

-- Compute the usage vector from the supplied data streams.

entity accelerator_usage_vector is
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

    u_in_enable   : in    std_logic; -- for j in 0 to N-1
    w_in_enable   : in    std_logic; -- for j in 0 to N-1
    psi_in_enable : in    std_logic; -- for j in 0 to N-1

    u_out_enable   : out   std_logic; -- for j in 0 to N-1
    w_out_enable   : out   std_logic; -- for j in 0 to N-1
    psi_out_enable : out   std_logic; -- for j in 0 to N-1

    -- Active dimension limits for the streamed operands.
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with U.
    u_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    w_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    psi_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- U result stream.
    u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_usage_vector;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_usage_vector_architecture of accelerator_usage_vector is

  -- Functionality

  -- u[j] = (u[j]+w[j]-u[j]*w[j])*psi[j]. U_OUT_ENABLE qualifies results.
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
  signal count_u       : natural range 0 to MAX_DIM;
  signal count_w       : natural range 0 to MAX_DIM;
  signal count_psi     : natural range 0 to MAX_DIM;

  -- Buffered u values.
  signal u_buf   : dnc_buffer_t(0 to MAX_DIM - 1);
  signal w_buf   : dnc_buffer_t(0 to MAX_DIM - 1);
  signal psi_buf : dnc_buffer_t(0 to MAX_DIM - 1);

begin

  -- Sequence the usage vector datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state  <= STATE_STARTER;
      ready          <= '0';
      u_out_enable   <= '0';
      w_out_enable   <= '0';
      psi_out_enable <= '0';
      u_out          <= ZERO_DATA;
      idx_j          <= 0;
      len_n          <= 0;
      count_u        <= 0;
      count_w        <= 0;
      count_psi      <= 0;
    elsif rising_edge(clk) then
      ready          <= '0';
      u_out_enable   <= '0';
      w_out_enable   <= '0';
      psi_out_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_n <= to_integer(unsigned(size_n_in));
            idx_j <= 0;
            if (to_integer(unsigned(size_n_in)) = 0) then
              ready <= '1';
            else
              count_u        <= 0;
              count_w        <= 0;
              w_out_enable   <= '1';
              count_psi      <= 0;
              psi_out_enable <= '1';
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_u < len_n and u_in_enable = '1') then
            u_buf(count_u) <= u_in;
            count_u        <= count_u + 1;
          end if;
          if (count_w < len_n and w_in_enable = '1') then
            w_buf(count_w) <= w_in;
            count_w        <= count_w + 1;
            if (count_w + 1 < len_n) then
              w_out_enable <= '1';
            end if;
          end if;
          if (count_psi < len_n and psi_in_enable = '1') then
            psi_buf(count_psi) <= psi_in;
            count_psi          <= count_psi + 1;
            if (count_psi + 1 < len_n) then
              psi_out_enable <= '1';
            end if;
          end if;
          if (count_u = len_n and count_w = len_n and count_psi = len_n) then
            current_state <= STATE_OUTPUT;
          end if;

        when STATE_OUTPUT =>

          u_out        <= fp_mul(fp_sub(fp_add(u_buf(idx_j), w_buf(idx_j)), fp_mul(u_buf(idx_j), w_buf(idx_j))), psi_buf(idx_j));
          u_out_enable <= '1';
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

end architecture accelerator_usage_vector_architecture;
