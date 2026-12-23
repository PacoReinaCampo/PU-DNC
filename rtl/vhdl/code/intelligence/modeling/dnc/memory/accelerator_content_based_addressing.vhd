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

-- Compute the content based addressing from the supplied data streams.

entity accelerator_content_based_addressing is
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

    k_in_enable : in    std_logic; -- for j in 0 to J-1

    k_out_enable : out   std_logic; -- for j in 0 to J-1

    m_in_i_enable : in    std_logic; -- for i in 0 to I-1
    m_in_j_enable : in    std_logic; -- for j in 0 to J-1

    m_out_i_enable : out   std_logic; -- for i in 0 to I-1
    m_out_j_enable : out   std_logic; -- for j in 0 to J-1

    c_out_enable : out   std_logic; -- for i in 0 to I-1

    -- Active dimension limits for the streamed operands.
    size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with K.
    k_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    beta_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    m_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- C result stream.
    c_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_content_based_addressing;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_content_based_addressing_architecture of accelerator_content_based_addressing is

  -- Functionality

  -- C = softmax(beta*cosine(k, M)).
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_CONTENT_START,
    STATE_CONTENT_COSINE,
    STATE_CONTENT_STORE,
    STATE_CONTENT_FIRST,
    STATE_CONTENT_MAXIMUM,
    STATE_CONTENT_EXPONENT,
    STATE_CONTENT_SUM,
    STATE_CONTENT_DIVIDE,
    STATE_OUTPUT
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_i         : natural range 0 to MAX_DIM;
  signal len_j         : natural range 0 to MAX_DIM;
  signal idx_j         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal count_k       : natural range 0 to MAX_DIM;
  signal count_m       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_m_1       : natural range 0 to MAX_DIM;

  -- Buffered beta values.
  signal beta_buf       : dnc_word;
  signal content_dot    : dnc_word;
  signal content_square : dnc_word;
  signal content_norm   : dnc_word;
  signal content_max    : dnc_word;
  signal content_total  : dnc_word;
  signal k_buf          : dnc_buffer_t(0 to MAX_DIM - 1);
  signal m_buf          : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal result_buf     : dnc_buffer_t(0 to MAX_DIM - 1);
  signal content_score  : dnc_buffer_t(0 to MAX_DIM - 1);

begin

  -- Sequence the content based addressing datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state  <= STATE_STARTER;
      ready          <= '0';
      k_out_enable   <= '0';
      m_out_i_enable <= '0';
      m_out_j_enable <= '0';
      c_out_enable   <= '0';
      c_out          <= ZERO_DATA;
      idx_j          <= 0;
      idx_k          <= 0;
      len_i          <= 0;
      len_j          <= 0;
      count_k        <= 0;
      count_m        <= 0;
      pos_m_1        <= 0;
    elsif rising_edge(clk) then
      ready          <= '0';
      k_out_enable   <= '0';
      m_out_i_enable <= '0';
      m_out_j_enable <= '0';
      c_out_enable   <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_i <= to_integer(unsigned(size_i_in));
            len_j <= to_integer(unsigned(size_j_in));
            idx_j <= 0;
            idx_k <= 0;
            if (to_integer(unsigned(size_i_in)) = 0 or to_integer(unsigned(size_j_in)) = 0) then
              ready <= '1';
            else
              count_k        <= 0;
              k_out_enable   <= '1';
              count_m        <= 0;
              pos_m_1        <= 0;
              m_out_i_enable <= '1';
              m_out_j_enable <= '1';
              beta_buf       <= beta_in;
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_k < len_j and k_in_enable = '1') then
            k_buf(count_k) <= k_in;
            count_k        <= count_k + 1;
            if (count_k + 1 < len_j) then
              k_out_enable <= '1';
            end if;
          end if;
          if (count_m < len_i * len_j and m_in_j_enable = '1' and (m_in_i_enable = '1' or pos_m_1 /= 0)) then
            m_buf(count_m) <= m_in;
            count_m        <= count_m + 1;
            if (count_m + 1 < len_i * len_j) then
              if (pos_m_1 + 1 = len_j) then
                m_out_i_enable <= '1';
              end if;
              m_out_j_enable <= '1';
            end if;
            if (pos_m_1 + 1 = len_j) then
              pos_m_1 <= 0;
            else
              pos_m_1 <= pos_m_1 + 1;
            end if;
          end if;
          if (count_k = len_j and count_m = len_i * len_j) then
            current_state <= STATE_CONTENT_START;
          end if;

        when STATE_CONTENT_START =>

          -- Content score = strength times cosine similarity.
          content_dot    <= ZERO_DATA;
          content_square <= ZERO_DATA;
          content_norm   <= ZERO_DATA;
          current_state  <= STATE_CONTENT_COSINE;

        when STATE_CONTENT_COSINE =>

          content_dot    <= fp_add(content_dot, fp_mul(k_buf(idx_k), m_buf((idx_j * len_j + idx_k))));
          content_square <= fp_add(content_square, fp_mul(k_buf(idx_k), k_buf(idx_k)));
          content_norm   <= fp_add(content_norm, fp_mul(m_buf((idx_j * len_j + idx_k)), m_buf((idx_j * len_j + idx_k))));
          if (idx_k + 1 = len_j) then
            idx_k         <= 0;
            current_state <= STATE_CONTENT_STORE;
          else
            idx_k <= idx_k + 1;
          end if;

        when STATE_CONTENT_STORE =>

          content_score(idx_j) <= fp_mul(beta_buf, fp_div(content_dot, fp_sqrt(fp_mul(content_square, content_norm))));
          if (idx_j + 1 = len_i) then
            idx_j         <= 0;
            current_state <= STATE_CONTENT_FIRST;
          else
            idx_j         <= idx_j + 1;
            current_state <= STATE_CONTENT_START;
          end if;

        when STATE_CONTENT_FIRST =>

          content_max   <= content_score(0);
          content_total <= ZERO_DATA;
          current_state <= STATE_CONTENT_MAXIMUM;

        when STATE_CONTENT_MAXIMUM =>

          if (fp_less(content_max, content_score(idx_j))) then
            content_max <= content_score(idx_j);
          end if;
          if (idx_j + 1 = len_i) then
            idx_j         <= 0;
            current_state <= STATE_CONTENT_EXPONENT;
          else
            idx_j <= idx_j + 1;
          end if;

        when STATE_CONTENT_EXPONENT =>

          content_score(idx_j) <= exp_negative(fp_sub(content_max, content_score(idx_j)));
          if (idx_j + 1 = len_i) then
            idx_j         <= 0;
            current_state <= STATE_CONTENT_SUM;
          else
            idx_j <= idx_j + 1;
          end if;

        when STATE_CONTENT_SUM =>

          content_total <= fp_add(content_total, content_score(idx_j));
          if (idx_j + 1 = len_i) then
            idx_j         <= 0;
            current_state <= STATE_CONTENT_DIVIDE;
          else
            idx_j <= idx_j + 1;
          end if;

        when STATE_CONTENT_DIVIDE =>

          result_buf(idx_j) <= fp_div(content_score(idx_j), content_total);
          if (idx_j + 1 = len_i) then
            idx_j         <= 0;
            current_state <= STATE_OUTPUT;
          else
            idx_j <= idx_j + 1;
          end if;

        when STATE_OUTPUT =>

          c_out        <= result_buf(idx_j);
          c_out_enable <= '1';
          if (idx_j + 1 = len_i) then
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

end architecture accelerator_content_based_addressing_architecture;
