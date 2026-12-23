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

-- Decode the write key, strength, erase and write vectors, allocation gate and write gate.

entity accelerator_write_heads is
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

    xi_in_enable : in    std_logic; -- for s in 0 to S-1

    xi_out_enable : out   std_logic; -- for s in 0 to S-1

    k_out_enable : out   std_logic; -- for i in 0 to W-1
    e_out_enable : out   std_logic; -- for i in 0 to W-1
    v_out_enable : out   std_logic; -- for i in 0 to W-1

    -- Active dimension limits for the streamed operands.
    size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- XI input stream.
    xi_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Output streams starting with K.
    k_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    beta_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    e_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    v_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    ga_out   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    gw_out   : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_write_heads;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_write_heads_architecture of accelerator_write_heads is

  -- Functionality

  -- Decode 3*W+3 interface values. Scalar gates remain stable during vector output.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_WRITE_GATE,
    STATE_WRITE_KEY
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_s         : natural range 0 to MAX_DIM;
  signal len_w         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal count_xi      : natural range 0 to MAX_DIM;

  -- Buffered xi values.
  signal xi_buf : dnc_buffer_t(0 to MAX_DIM - 1);

begin

  -- Sequence the write heads datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state <= STATE_STARTER;
      ready         <= '0';
      xi_out_enable <= '0';
      k_out_enable  <= '0';
      e_out_enable  <= '0';
      v_out_enable  <= '0';
      k_out         <= ZERO_DATA;
      beta_out      <= ZERO_DATA;
      e_out         <= ZERO_DATA;
      v_out         <= ZERO_DATA;
      ga_out        <= ZERO_DATA;
      gw_out        <= ZERO_DATA;
      idx_k         <= 0;
      len_s         <= 0;
      len_w         <= 0;
      count_xi      <= 0;
    elsif rising_edge(clk) then
      ready         <= '0';
      xi_out_enable <= '0';
      k_out_enable  <= '0';
      e_out_enable  <= '0';
      v_out_enable  <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_s <= to_integer(unsigned(size_s_in));
            len_w <= to_integer(unsigned(size_w_in));
            idx_k <= 0;
            if (to_integer(unsigned(size_s_in)) = 0 or to_integer(unsigned(size_w_in)) = 0 or to_integer(unsigned(size_s_in)) < 3 * to_integer(unsigned(size_w_in)) + 3) then
              ready <= '1';
            else
              count_xi      <= 0;
              xi_out_enable <= '1';
              current_state <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_xi < len_s and xi_in_enable = '1') then
            xi_buf(count_xi) <= xi_in;
            count_xi         <= count_xi + 1;
            if (count_xi + 1 < len_s) then
              xi_out_enable <= '1';
            end if;
          end if;
          if (count_xi = len_s) then
            current_state <= STATE_WRITE_GATE;
          end if;

        when STATE_WRITE_GATE =>

          -- Xi layout: write gate, allocation gate, value, erase, strength, key.
          gw_out        <= logistic(xi_buf(0));
          ga_out        <= logistic(xi_buf(1));
          beta_out      <= oneplus(xi_buf(2 * len_w + 2));
          current_state <= STATE_WRITE_KEY;

        when STATE_WRITE_KEY =>

          v_out        <= xi_buf(idx_k + 2);
          e_out        <= logistic(xi_buf(len_w + idx_k + 2));
          k_out        <= xi_buf(2 * len_w + idx_k + 3);
          v_out_enable <= '1';
          e_out_enable <= '1';
          k_out_enable <= '1';
          if (idx_k + 1 = len_w) then
            idx_k         <= 0;
            current_state <= STATE_STARTER;
            ready         <= '1';
          else
            idx_k <= idx_k + 1;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_write_heads_architecture;
