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

-- Decode read keys, strengths, free gates and normalized read modes from the interface matrix.

entity accelerator_read_heads is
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

    rho_in_i_enable : in    std_logic; -- for i in 0 to R-1
    rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

    rho_out_i_enable : out   std_logic; -- for i in 0 to R-1
    rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

    k_out_i_enable : out   std_logic; -- for i in 0 to R-1
    k_out_k_enable : out   std_logic; -- for k in 0 to W-1

    beta_out_enable : out   std_logic; -- for i in 0 to R-1

    f_out_enable : out   std_logic; -- for i in 0 to R-1

    pi_out_i_enable : out   std_logic; -- for i in 0 to R-1
    pi_out_p_enable : out   std_logic; -- for p in 0 to 2

    -- Active dimension limits for the streamed operands.
    size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- RHO input stream.
    rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Output streams starting with K.
    k_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    beta_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    f_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    pi_out   : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_read_heads;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_read_heads_architecture of accelerator_read_heads is

  -- Functionality

  -- Decode R rows of W+5 interface values. Softmax is normalized per row.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_MODES_START,
    STATE_MODES_MAXIMUM,
    STATE_MODES_EXPONENT,
    STATE_MODES_SUM,
    STATE_MODES_NORMALIZE,
    STATE_MODES_NEXT,
    STATE_READ_KEY,
    STATE_GATES,
    STATE_MODES,
    STATE_KEYS
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_m         : natural range 0 to MAX_DIM;
  signal len_r         : natural range 0 to MAX_DIM;
  signal len_w         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal idx_p         : natural range 0 to MAX_DIM;
  signal count_rho     : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_rho_1     : natural range 0 to MAX_DIM;

  -- Mode normalization and read interface buffers.
  signal mode_max      : dnc_word;
  signal mode_total    : dnc_word;
  signal rho_buf       : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal pi_buf        : dnc_buffer_t(0 to MAX_DIM * 3 - 1);
  signal f_buf         : dnc_buffer_t(0 to MAX_DIM - 1);
  signal beta_read_buf : dnc_buffer_t(0 to MAX_DIM - 1);
  signal k_read_buf    : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

begin

  -- Sequence the read heads datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state    <= STATE_STARTER;
      ready            <= '0';
      rho_out_i_enable <= '0';
      rho_out_m_enable <= '0';
      k_out_i_enable   <= '0';
      k_out_k_enable   <= '0';
      beta_out_enable  <= '0';
      f_out_enable     <= '0';
      pi_out_i_enable  <= '0';
      pi_out_p_enable  <= '0';
      k_out            <= ZERO_DATA;
      beta_out         <= ZERO_DATA;
      f_out            <= ZERO_DATA;
      pi_out           <= ZERO_DATA;
      idx_i            <= 0;
      idx_k            <= 0;
      idx_p            <= 0;
      len_m            <= 0;
      len_r            <= 0;
      len_w            <= 0;
      count_rho        <= 0;
      pos_rho_1        <= 0;
    elsif rising_edge(clk) then
      ready            <= '0';
      rho_out_i_enable <= '0';
      rho_out_m_enable <= '0';
      k_out_i_enable   <= '0';
      k_out_k_enable   <= '0';
      beta_out_enable  <= '0';
      f_out_enable     <= '0';
      pi_out_i_enable  <= '0';
      pi_out_p_enable  <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_m <= to_integer(unsigned(size_m_in));
            len_r <= to_integer(unsigned(size_r_in));
            len_w <= to_integer(unsigned(size_w_in));
            idx_i <= 0;
            idx_k <= 0;
            idx_p <= 0;
            if (to_integer(unsigned(size_m_in)) = 0 or to_integer(unsigned(size_r_in)) = 0 or to_integer(unsigned(size_w_in)) = 0 or to_integer(unsigned(size_m_in)) < to_integer(unsigned(size_w_in)) + 5) then
              ready <= '1';
            else
              count_rho        <= 0;
              pos_rho_1        <= 0;
              rho_out_i_enable <= '1';
              rho_out_m_enable <= '1';
              current_state    <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_rho < len_r * len_m and rho_in_m_enable = '1' and (rho_in_i_enable = '1' or pos_rho_1 /= 0)) then
            rho_buf(count_rho) <= rho_in;
            count_rho          <= count_rho + 1;
            if (count_rho + 1 < len_r * len_m) then
              if (pos_rho_1 + 1 = len_m) then
                rho_out_i_enable <= '1';
              end if;
              rho_out_m_enable <= '1';
            end if;
            if (pos_rho_1 + 1 = len_m) then
              pos_rho_1 <= 0;
            else
              pos_rho_1 <= pos_rho_1 + 1;
            end if;
          end if;
          if (count_rho = len_r * len_m) then
            current_state <= STATE_MODES_START;
          end if;

        when STATE_MODES_START =>

          -- Rho layout per head: three modes, free gate, strength, then key.
          mode_max             <= rho_buf((idx_i * len_m + 0));
          mode_total           <= ZERO_DATA;
          f_buf(idx_i)         <= logistic(rho_buf((idx_i * len_m + 3)));
          beta_read_buf(idx_i) <= oneplus(rho_buf((idx_i * len_m + 4)));
          current_state        <= STATE_MODES_MAXIMUM;

        when STATE_MODES_MAXIMUM =>

          if (fp_less(mode_max, rho_buf((idx_i * len_m + idx_p)))) then
            mode_max <= rho_buf((idx_i * len_m + idx_p));
          end if;
          if (idx_p + 1 = 3) then
            idx_p         <= 0;
            current_state <= STATE_MODES_EXPONENT;
          else
            idx_p <= idx_p + 1;
          end if;

        when STATE_MODES_EXPONENT =>

          pi_buf((idx_i * 3 + idx_p)) <= exp_negative(fp_sub(mode_max, rho_buf((idx_i * len_m + idx_p))));
          if (idx_p + 1 = 3) then
            idx_p         <= 0;
            current_state <= STATE_MODES_SUM;
          else
            idx_p <= idx_p + 1;
          end if;

        when STATE_MODES_SUM =>

          mode_total <= fp_add(mode_total, pi_buf((idx_i * 3 + idx_p)));
          if (idx_p + 1 = 3) then
            idx_p         <= 0;
            current_state <= STATE_MODES_NORMALIZE;
          else
            idx_p <= idx_p + 1;
          end if;

        when STATE_MODES_NORMALIZE =>

          pi_buf((idx_i * 3 + idx_p)) <= fp_div(pi_buf((idx_i * 3 + idx_p)), mode_total);
          if (idx_p + 1 = 3) then
            idx_p         <= 0;
            current_state <= STATE_MODES_NEXT;
          else
            idx_p <= idx_p + 1;
          end if;

        when STATE_MODES_NEXT =>

          if (idx_i + 1 = len_r) then
            idx_i         <= 0;
            current_state <= STATE_READ_KEY;
          else
            idx_i         <= idx_i + 1;
            current_state <= STATE_MODES_START;
          end if;

        when STATE_READ_KEY =>

          k_read_buf((idx_i * len_w + idx_k)) <= rho_buf((idx_i * len_m + idx_k + 5));
          if (idx_k + 1 = len_w) then
            idx_k <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_GATES;
            else
              idx_i <= idx_i + 1;
            end if;
          else
            idx_k <= idx_k + 1;
          end if;

        when STATE_GATES =>

          beta_out        <= beta_read_buf(idx_i);
          f_out           <= f_buf(idx_i);
          beta_out_enable <= '1';
          f_out_enable    <= '1';
          if (idx_i + 1 = len_r) then
            idx_i         <= 0;
            current_state <= STATE_MODES;
          else
            idx_i <= idx_i + 1;
          end if;

        when STATE_MODES =>

          pi_out <= pi_buf((idx_i * 3 + idx_p));
          if (idx_p = 0) then
            pi_out_i_enable <= '1';
          end if;
          pi_out_p_enable <= '1';
          if (idx_p + 1 = 3) then
            idx_p <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_KEYS;
            else
              idx_i <= idx_i + 1;
            end if;
          else
            idx_p <= idx_p + 1;
          end if;

        when STATE_KEYS =>

          k_out <= k_read_buf((idx_i * len_w + idx_k));
          if (idx_k = 0) then
            k_out_i_enable <= '1';
          end if;
          k_out_k_enable <= '1';
          if (idx_k + 1 = len_w) then
            idx_k <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= '1';
            else
              idx_i <= idx_i + 1;
            end if;
          else
            idx_k <= idx_k + 1;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_read_heads_architecture;
