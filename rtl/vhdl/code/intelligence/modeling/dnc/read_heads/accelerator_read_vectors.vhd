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

-- Compute the read vectors from the supplied data streams.

entity accelerator_read_vectors is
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

    m_in_j_enable : in    std_logic; -- for j in 0 to N-1
    m_in_k_enable : in    std_logic; -- for k in 0 to W-1

    m_out_j_enable : out   std_logic; -- for j in 0 to N-1
    m_out_k_enable : out   std_logic; -- for k in 0 to W-1

    w_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
    w_in_j_enable : in    std_logic; -- for j in 0 to N-1

    w_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    w_out_j_enable : out   std_logic; -- for j in 0 to N-1

    r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    r_out_k_enable : out   std_logic; -- for k in 0 to W-1

    -- Active dimension limits for the streamed operands.
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with M.
    m_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- R result stream.
    r_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_read_vectors;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_read_vectors_architecture of accelerator_read_vectors is

  -- Functionality

  -- r[i,k] = sum over j of w[i,j]*M[j,k].
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_READ_START,
    STATE_READ_SUM,
    STATE_READ_STORE
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_r         : natural range 0 to MAX_DIM;
  signal len_n         : natural range 0 to MAX_DIM;
  signal len_w         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_j         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal count_m       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_m_1       : natural range 0 to MAX_DIM;
  signal count_w       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_w_1       : natural range 0 to MAX_DIM;

  -- Accumulate the read terms.
  signal acc_read : dnc_word;
  signal m_buf    : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal w_buf    : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

begin

  -- Sequence the read vectors datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state  <= STATE_STARTER;
      ready          <= '0';
      m_out_j_enable <= '0';
      m_out_k_enable <= '0';
      w_out_i_enable <= '0';
      w_out_j_enable <= '0';
      r_out_i_enable <= '0';
      r_out_k_enable <= '0';
      r_out          <= ZERO_DATA;
      idx_i          <= 0;
      idx_j          <= 0;
      idx_k          <= 0;
      len_r          <= 0;
      len_n          <= 0;
      len_w          <= 0;
      count_m        <= 0;
      pos_m_1        <= 0;
      count_w        <= 0;
      pos_w_1        <= 0;
    elsif rising_edge(clk) then
      ready          <= '0';
      m_out_j_enable <= '0';
      m_out_k_enable <= '0';
      w_out_i_enable <= '0';
      w_out_j_enable <= '0';
      r_out_i_enable <= '0';
      r_out_k_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_r <= to_integer(unsigned(size_r_in));
            len_n <= to_integer(unsigned(size_n_in));
            len_w <= to_integer(unsigned(size_w_in));
            idx_i <= 0;
            idx_j <= 0;
            idx_k <= 0;
            if (to_integer(unsigned(size_r_in)) = 0 or to_integer(unsigned(size_n_in)) = 0 or to_integer(unsigned(size_w_in)) = 0) then
              ready <= '1';
            else
              count_m        <= 0;
              pos_m_1        <= 0;
              m_out_j_enable <= '1';
              m_out_k_enable <= '1';
              count_w        <= 0;
              pos_w_1        <= 0;
              w_out_i_enable <= '1';
              w_out_j_enable <= '1';
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_m < len_n * len_w and m_in_k_enable = '1' and (m_in_j_enable = '1' or pos_m_1 /= 0)) then
            m_buf(count_m) <= m_in;
            count_m        <= count_m + 1;
            if (count_m + 1 < len_n * len_w) then
              if (pos_m_1 + 1 = len_w) then
                m_out_j_enable <= '1';
              end if;
              m_out_k_enable <= '1';
            end if;
            if (pos_m_1 + 1 = len_w) then
              pos_m_1 <= 0;
            else
              pos_m_1 <= pos_m_1 + 1;
            end if;
          end if;
          if (count_w < len_r * len_n and w_in_j_enable = '1' and (w_in_i_enable = '1' or pos_w_1 /= 0)) then
            w_buf(count_w) <= w_in;
            count_w        <= count_w + 1;
            if (count_w + 1 < len_r * len_n) then
              if (pos_w_1 + 1 = len_n) then
                w_out_i_enable <= '1';
              end if;
              w_out_j_enable <= '1';
            end if;
            if (pos_w_1 + 1 = len_n) then
              pos_w_1 <= 0;
            else
              pos_w_1 <= pos_w_1 + 1;
            end if;
          end if;
          if (count_m = len_n * len_w and count_w = len_r * len_n) then
            current_state <= STATE_READ_START;
          end if;

        when STATE_READ_START =>

          acc_read      <= ZERO_DATA;
          current_state <= STATE_READ_SUM;

        when STATE_READ_SUM =>

          acc_read <= fp_add(acc_read, fp_mul(w_buf((idx_i * len_n + idx_j)), m_buf((idx_j * len_w + idx_k))));
          if (idx_j + 1 = len_n) then
            idx_j         <= 0;
            current_state <= STATE_READ_STORE;
          else
            idx_j <= idx_j + 1;
          end if;

        when STATE_READ_STORE =>

          r_out <= acc_read;
          if (idx_k = 0) then
            r_out_i_enable <= '1';
          end if;
          r_out_k_enable <= '1';
          if (idx_k + 1 = len_w) then
            idx_k <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= '1';
            else
              idx_i         <= idx_i + 1;
              current_state <= STATE_READ_START;
            end if;
          else
            idx_k         <= idx_k + 1;
            current_state <= STATE_READ_START;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_read_vectors_architecture;
