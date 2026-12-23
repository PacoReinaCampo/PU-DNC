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

-- Compute the forward weighting from the supplied data streams.

entity accelerator_forward_weighting is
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

    l_in_g_enable : in    std_logic; -- for g in 0 to N-1 (square tensor)
    l_in_j_enable : in    std_logic; -- for j in 0 to N-1 (square tensor)

    l_out_g_enable : out   std_logic; -- for g in 0 to N-1 (square tensor)
    l_out_j_enable : out   std_logic; -- for j in 0 to N-1 (square tensor)

    w_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
    w_in_j_enable : in    std_logic; -- for j in 0 to N-1

    w_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    w_out_j_enable : out   std_logic; -- for j in 0 to N-1

    f_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    f_out_j_enable : out   std_logic; -- for j in 0 to N-1

    -- Active dimension limits for the streamed operands.
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- L input stream.
    l_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Controller parameters presented to the datapath.
    w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- F result stream.
    f_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_forward_weighting;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_forward_weighting_architecture of accelerator_forward_weighting is

  -- Functionality

  -- Traverse the temporal link matrix in the forward direction.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_LINKS_START,
    STATE_LINKS_SUM,
    STATE_LINKS_STORE
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_r         : natural range 0 to MAX_DIM;
  signal len_x         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_j         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal count_l       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_l_1       : natural range 0 to MAX_DIM;
  signal count_w       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_w_1       : natural range 0 to MAX_DIM;

  -- Accumulate the links terms.
  signal acc_links : dnc_word;
  signal l_buf     : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal w_buf     : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

begin

  -- Sequence the forward weighting datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state  <= STATE_STARTER;
      ready          <= '0';
      l_out_g_enable <= '0';
      l_out_j_enable <= '0';
      w_out_i_enable <= '0';
      w_out_j_enable <= '0';
      f_out_i_enable <= '0';
      f_out_j_enable <= '0';
      f_out          <= ZERO_DATA;
      idx_i          <= 0;
      idx_j          <= 0;
      idx_k          <= 0;
      len_r          <= 0;
      len_x          <= 0;
      count_l        <= 0;
      pos_l_1        <= 0;
      count_w        <= 0;
      pos_w_1        <= 0;
    elsif rising_edge(clk) then
      ready          <= '0';
      l_out_g_enable <= '0';
      l_out_j_enable <= '0';
      w_out_i_enable <= '0';
      w_out_j_enable <= '0';
      f_out_i_enable <= '0';
      f_out_j_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_r <= to_integer(unsigned(size_r_in));
            len_x <= to_integer(unsigned(size_x_in));
            idx_i <= 0;
            idx_j <= 0;
            idx_k <= 0;
            if (to_integer(unsigned(size_r_in)) = 0 or to_integer(unsigned(size_x_in)) = 0) then
              ready <= '1';
            else
              count_l        <= 0;
              pos_l_1        <= 0;
              l_out_g_enable <= '1';
              l_out_j_enable <= '1';
              count_w        <= 0;
              pos_w_1        <= 0;
              w_out_i_enable <= '1';
              w_out_j_enable <= '1';
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_l < len_x * len_x and l_in_j_enable = '1' and (l_in_g_enable = '1' or pos_l_1 /= 0)) then
            l_buf(count_l) <= l_in;
            count_l        <= count_l + 1;
            if (count_l + 1 < len_x * len_x) then
              if (pos_l_1 + 1 = len_x) then
                l_out_g_enable <= '1';
              end if;
              l_out_j_enable <= '1';
            end if;
            if (pos_l_1 + 1 = len_x) then
              pos_l_1 <= 0;
            else
              pos_l_1 <= pos_l_1 + 1;
            end if;
          end if;
          if (count_w < len_r * len_x and w_in_j_enable = '1' and (w_in_i_enable = '1' or pos_w_1 /= 0)) then
            w_buf(count_w) <= w_in;
            count_w        <= count_w + 1;
            if (count_w + 1 < len_r * len_x) then
              if (pos_w_1 + 1 = len_x) then
                w_out_i_enable <= '1';
              end if;
              w_out_j_enable <= '1';
            end if;
            if (pos_w_1 + 1 = len_x) then
              pos_w_1 <= 0;
            else
              pos_w_1 <= pos_w_1 + 1;
            end if;
          end if;
          if (count_l = len_x * len_x and count_w = len_r * len_x) then
            current_state <= STATE_LINKS_START;
          end if;

        when STATE_LINKS_START =>

          acc_links     <= ZERO_DATA;
          current_state <= STATE_LINKS_SUM;

        when STATE_LINKS_SUM =>

          acc_links <= fp_add(acc_links, fp_mul(l_buf((idx_j * len_x + idx_k)), w_buf((idx_i * len_x + idx_k))));
          if (idx_k + 1 = len_x) then
            idx_k         <= 0;
            current_state <= STATE_LINKS_STORE;
          else
            idx_k <= idx_k + 1;
          end if;

        when STATE_LINKS_STORE =>

          f_out <= acc_links;
          if (idx_j = 0) then
            f_out_i_enable <= '1';
          end if;
          f_out_j_enable <= '1';
          if (idx_j + 1 = len_x) then
            idx_j <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= '1';
            else
              idx_i         <= idx_i + 1;
              current_state <= STATE_LINKS_START;
            end if;
          else
            idx_j         <= idx_j + 1;
            current_state <= STATE_LINKS_START;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_forward_weighting_architecture;
