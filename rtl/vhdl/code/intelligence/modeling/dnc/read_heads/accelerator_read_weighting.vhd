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

-- Compute the read weighting from the supplied data streams.

entity accelerator_read_weighting is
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

    pi_in_i_enable : in    std_logic; -- for i in 0 to R-1
    pi_in_p_enable : in    std_logic; -- for p in 0 to 2

    pi_out_i_enable : out   std_logic; -- for i in 0 to R-1
    pi_out_p_enable : out   std_logic; -- for p in 0 to 2

    b_in_i_enable : in    std_logic; -- for i in 0 to R-1
    b_in_j_enable : in    std_logic; -- for j in 0 to N-1

    b_out_i_enable : out   std_logic; -- for i in 0 to R-1
    b_out_j_enable : out   std_logic; -- for j in 0 to N-1

    c_in_i_enable : in    std_logic; -- for i in 0 to R-1
    c_in_j_enable : in    std_logic; -- for j in 0 to N-1

    c_out_i_enable : out   std_logic; -- for i in 0 to R-1
    c_out_j_enable : out   std_logic; -- for j in 0 to N-1

    f_in_i_enable : in    std_logic; -- for i in 0 to R-1
    f_in_j_enable : in    std_logic; -- for j in 0 to N-1

    f_out_i_enable : out   std_logic; -- for i in 0 to R-1
    f_out_j_enable : out   std_logic; -- for j in 0 to N-1

    w_out_i_enable : out   std_logic; -- for i in 0 to R-1
    w_out_j_enable : out   std_logic; -- for j in 0 to N-1

    -- Active dimension limits for the streamed operands.
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- PI input stream.
    pi_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input streams starting with B.
    b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    c_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    f_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Weight and bias results from the controller update.
    w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_read_weighting;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_read_weighting_architecture of accelerator_read_weighting is

  -- Functionality

  -- Read modes select backward, content and forward weights, respectively.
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
  signal len_r         : natural range 0 to MAX_DIM;
  signal len_n         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_j         : natural range 0 to MAX_DIM;
  signal count_pi      : natural range 0 to MAX_DIM * 3;
  signal pos_pi_1      : natural range 0 to 3;
  signal count_b       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_b_1       : natural range 0 to MAX_DIM;
  signal count_c       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_c_1       : natural range 0 to MAX_DIM;
  signal count_f       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_f_1       : natural range 0 to MAX_DIM;

  -- Buffered pi values.
  signal pi_buf : dnc_buffer_t(0 to MAX_DIM * 3 - 1);
  signal b_buf  : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal c_buf  : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal f_buf  : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

begin

  -- Sequence the read weighting datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state   <= STATE_STARTER;
      ready           <= '0';
      pi_out_i_enable <= '0';
      pi_out_p_enable <= '0';
      b_out_i_enable  <= '0';
      b_out_j_enable  <= '0';
      c_out_i_enable  <= '0';
      c_out_j_enable  <= '0';
      f_out_i_enable  <= '0';
      f_out_j_enable  <= '0';
      w_out_i_enable  <= '0';
      w_out_j_enable  <= '0';
      w_out           <= ZERO_DATA;
      idx_i           <= 0;
      idx_j           <= 0;
      len_r           <= 0;
      len_n           <= 0;
      count_pi        <= 0;
      pos_pi_1        <= 0;
      count_b         <= 0;
      pos_b_1         <= 0;
      count_c         <= 0;
      pos_c_1         <= 0;
      count_f         <= 0;
      pos_f_1         <= 0;
    elsif rising_edge(clk) then
      ready           <= '0';
      pi_out_i_enable <= '0';
      pi_out_p_enable <= '0';
      b_out_i_enable  <= '0';
      b_out_j_enable  <= '0';
      c_out_i_enable  <= '0';
      c_out_j_enable  <= '0';
      f_out_i_enable  <= '0';
      f_out_j_enable  <= '0';
      w_out_i_enable  <= '0';
      w_out_j_enable  <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_r <= to_integer(unsigned(size_r_in));
            len_n <= to_integer(unsigned(size_n_in));
            idx_i <= 0;
            idx_j <= 0;
            if (to_integer(unsigned(size_r_in)) = 0 or to_integer(unsigned(size_n_in)) = 0) then
              ready <= '1';
            else
              count_pi        <= 0;
              pos_pi_1        <= 0;
              pi_out_i_enable <= '1';
              pi_out_p_enable <= '1';
              count_b         <= 0;
              pos_b_1         <= 0;
              b_out_i_enable  <= '1';
              b_out_j_enable  <= '1';
              count_c         <= 0;
              pos_c_1         <= 0;
              c_out_i_enable  <= '1';
              c_out_j_enable  <= '1';
              count_f         <= 0;
              pos_f_1         <= 0;
              f_out_i_enable  <= '1';
              f_out_j_enable  <= '1';
              current_state   <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_pi < len_r * 3 and pi_in_p_enable = '1' and (pi_in_i_enable = '1' or pos_pi_1 /= 0)) then
            pi_buf(count_pi) <= pi_in;
            count_pi         <= count_pi + 1;
            if (count_pi + 1 < len_r * 3) then
              if (pos_pi_1 + 1 = 3) then
                pi_out_i_enable <= '1';
              end if;
              pi_out_p_enable <= '1';
            end if;
            if (pos_pi_1 + 1 = 3) then
              pos_pi_1 <= 0;
            else
              pos_pi_1 <= pos_pi_1 + 1;
            end if;
          end if;
          if (count_b < len_r * len_n and b_in_j_enable = '1' and (b_in_i_enable = '1' or pos_b_1 /= 0)) then
            b_buf(count_b) <= b_in;
            count_b        <= count_b + 1;
            if (count_b + 1 < len_r * len_n) then
              if (pos_b_1 + 1 = len_n) then
                b_out_i_enable <= '1';
              end if;
              b_out_j_enable <= '1';
            end if;
            if (pos_b_1 + 1 = len_n) then
              pos_b_1 <= 0;
            else
              pos_b_1 <= pos_b_1 + 1;
            end if;
          end if;
          if (count_c < len_r * len_n and c_in_j_enable = '1' and (c_in_i_enable = '1' or pos_c_1 /= 0)) then
            c_buf(count_c) <= c_in;
            count_c        <= count_c + 1;
            if (count_c + 1 < len_r * len_n) then
              if (pos_c_1 + 1 = len_n) then
                c_out_i_enable <= '1';
              end if;
              c_out_j_enable <= '1';
            end if;
            if (pos_c_1 + 1 = len_n) then
              pos_c_1 <= 0;
            else
              pos_c_1 <= pos_c_1 + 1;
            end if;
          end if;
          if (count_f < len_r * len_n and f_in_j_enable = '1' and (f_in_i_enable = '1' or pos_f_1 /= 0)) then
            f_buf(count_f) <= f_in;
            count_f        <= count_f + 1;
            if (count_f + 1 < len_r * len_n) then
              if (pos_f_1 + 1 = len_n) then
                f_out_i_enable <= '1';
              end if;
              f_out_j_enable <= '1';
            end if;
            if (pos_f_1 + 1 = len_n) then
              pos_f_1 <= 0;
            else
              pos_f_1 <= pos_f_1 + 1;
            end if;
          end if;
          if (count_pi = len_r * 3 and count_b = len_r * len_n and count_c = len_r * len_n and count_f = len_r * len_n) then
            current_state <= STATE_OUTPUT;
          end if;

        when STATE_OUTPUT =>

          w_out <= fp_add(fp_add(fp_mul(pi_buf((idx_i * 3 + 0)), b_buf((idx_i * len_n + idx_j))), fp_mul(pi_buf((idx_i * 3 + 1)), c_buf((idx_i * len_n + idx_j)))), fp_mul(pi_buf((idx_i * 3 + 2)), f_buf((idx_i * len_n + idx_j))));
          if (idx_j = 0) then
            w_out_i_enable <= '1';
          end if;
          w_out_j_enable <= '1';
          if (idx_j + 1 = len_n) then
            idx_j <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= '1';
            else
              idx_i <= idx_i + 1;
            end if;
          else
            idx_j <= idx_j + 1;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_read_weighting_architecture;
