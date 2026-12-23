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

-- Compute the output vector from the supplied data streams.

entity accelerator_output_vector is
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

    p_in_i_enable : in    std_logic; -- for i in 0 to R-1
    p_in_y_enable : in    std_logic; -- for y in 0 to Y-1
    p_in_k_enable : in    std_logic; -- for k in 0 to W-1

    p_out_i_enable : out   std_logic; -- for i in 0 to R-1
    p_out_y_enable : out   std_logic; -- for y in 0 to Y-1
    p_out_k_enable : out   std_logic; -- for k in 0 to W-1

    r_in_i_enable : in    std_logic; -- for i in 0 to R-1
    r_in_k_enable : in    std_logic; -- for j in 0 to W-1

    r_out_i_enable : out   std_logic; -- for i in 0 to R-1
    r_out_k_enable : out   std_logic; -- for j in 0 to W-1

    q_in_y_enable : in    std_logic; -- for y in 0 to Y-1
    q_in_l_enable : in    std_logic; -- for l in 0 to L-1

    q_out_y_enable : out   std_logic; -- for y in 0 to Y-1
    q_out_l_enable : out   std_logic; -- for l in 0 to L-1

    h_in_enable : in    std_logic; -- for l in 0 to L-1

    h_out_enable : out   std_logic; -- for l in 0 to L-1

    y_out_enable : out   std_logic; -- for y in 0 to Y-1

    -- Active dimension limits for the streamed operands.
    size_y_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with P.
    p_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    r_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input streams starting with Q.
    q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    h_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Y result stream.
    y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_output_vector;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_output_vector_architecture of accelerator_output_vector is

  -- Functionality

  -- y = P*r + Q*h.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_OUTPUT_START,
    STATE_OUTPUT_READ,
    STATE_OUTPUT_HIDDEN,
    STATE_OUTPUT_VALID
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_y         : natural range 0 to MAX_DIM;
  signal len_l         : natural range 0 to MAX_DIM;
  signal len_w         : natural range 0 to MAX_DIM;
  signal len_r         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal idx_l         : natural range 0 to MAX_DIM;
  signal idx_y         : natural range 0 to MAX_DIM;
  signal count_p       : natural range 0 to MAX_DIM * MAX_DIM * MAX_DIM;
  signal pos_p_1       : natural range 0 to MAX_DIM;
  signal pos_p_2       : natural range 0 to MAX_DIM;
  signal count_r       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_r_1       : natural range 0 to MAX_DIM;
  signal count_q       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_q_1       : natural range 0 to MAX_DIM;
  signal count_h       : natural range 0 to MAX_DIM;

  -- Output projection and source buffers.
  signal projection : dnc_word;
  signal p_buf      : dnc_buffer_t(0 to MAX_DIM * MAX_DIM * MAX_DIM - 1);
  signal r_buf      : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal q_buf      : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal h_buf      : dnc_buffer_t(0 to MAX_DIM - 1);

begin

  -- Sequence the output vector datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state  <= STATE_STARTER;
      ready          <= '0';
      p_out_i_enable <= '0';
      p_out_y_enable <= '0';
      p_out_k_enable <= '0';
      r_out_i_enable <= '0';
      r_out_k_enable <= '0';
      q_out_y_enable <= '0';
      q_out_l_enable <= '0';
      h_out_enable   <= '0';
      y_out_enable   <= '0';
      y_out          <= ZERO_DATA;
      idx_i          <= 0;
      idx_k          <= 0;
      idx_l          <= 0;
      idx_y          <= 0;
      len_y          <= 0;
      len_l          <= 0;
      len_w          <= 0;
      len_r          <= 0;
      count_p        <= 0;
      pos_p_1        <= 0;
      pos_p_2        <= 0;
      count_r        <= 0;
      pos_r_1        <= 0;
      count_q        <= 0;
      pos_q_1        <= 0;
      count_h        <= 0;
    elsif rising_edge(clk) then
      ready          <= '0';
      p_out_i_enable <= '0';
      p_out_y_enable <= '0';
      p_out_k_enable <= '0';
      r_out_i_enable <= '0';
      r_out_k_enable <= '0';
      q_out_y_enable <= '0';
      q_out_l_enable <= '0';
      h_out_enable   <= '0';
      y_out_enable   <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_y <= to_integer(unsigned(size_y_in));
            len_l <= to_integer(unsigned(size_l_in));
            len_w <= to_integer(unsigned(size_w_in));
            len_r <= to_integer(unsigned(size_r_in));
            idx_i <= 0;
            idx_k <= 0;
            idx_l <= 0;
            idx_y <= 0;
            if (to_integer(unsigned(size_y_in)) = 0 or to_integer(unsigned(size_l_in)) = 0 or to_integer(unsigned(size_w_in)) = 0 or to_integer(unsigned(size_r_in)) = 0) then
              ready <= '1';
            else
              count_p        <= 0;
              pos_p_1        <= 0;
              pos_p_2        <= 0;
              p_out_i_enable <= '1';
              p_out_y_enable <= '1';
              p_out_k_enable <= '1';
              count_r        <= 0;
              pos_r_1        <= 0;
              r_out_i_enable <= '1';
              r_out_k_enable <= '1';
              count_q        <= 0;
              pos_q_1        <= 0;
              q_out_y_enable <= '1';
              q_out_l_enable <= '1';
              count_h        <= 0;
              h_out_enable   <= '1';
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_p < len_r * len_y * len_w and p_in_k_enable = '1' and (p_in_i_enable = '1' or pos_p_1 /= 0 or pos_p_2 /= 0) and (p_in_y_enable = '1' or pos_p_2 /= 0)) then
            p_buf(count_p) <= p_in;
            count_p        <= count_p + 1;
            if (count_p + 1 < len_r * len_y * len_w) then
              if (pos_p_1 + 1 = len_y and pos_p_2 + 1 = len_w) then
                p_out_i_enable <= '1';
              end if;
              if (pos_p_2 + 1 = len_w) then
                p_out_y_enable <= '1';
              end if;
              p_out_k_enable <= '1';
            end if;
            if (pos_p_2 + 1 = len_w) then
              pos_p_2 <= 0;
              if (pos_p_1 + 1 = len_y) then
                pos_p_1 <= 0;
              else
                pos_p_1 <= pos_p_1 + 1;
              end if;
            else
              pos_p_2 <= pos_p_2 + 1;
            end if;
          end if;
          if (count_r < len_r * len_w and r_in_k_enable = '1' and (r_in_i_enable = '1' or pos_r_1 /= 0)) then
            r_buf(count_r) <= r_in;
            count_r        <= count_r + 1;
            if (count_r + 1 < len_r * len_w) then
              if (pos_r_1 + 1 = len_w) then
                r_out_i_enable <= '1';
              end if;
              r_out_k_enable <= '1';
            end if;
            if (pos_r_1 + 1 = len_w) then
              pos_r_1 <= 0;
            else
              pos_r_1 <= pos_r_1 + 1;
            end if;
          end if;
          if (count_q < len_y * len_l and q_in_l_enable = '1' and (q_in_y_enable = '1' or pos_q_1 /= 0)) then
            q_buf(count_q) <= q_in;
            count_q        <= count_q + 1;
            if (count_q + 1 < len_y * len_l) then
              if (pos_q_1 + 1 = len_l) then
                q_out_y_enable <= '1';
              end if;
              q_out_l_enable <= '1';
            end if;
            if (pos_q_1 + 1 = len_l) then
              pos_q_1 <= 0;
            else
              pos_q_1 <= pos_q_1 + 1;
            end if;
          end if;
          if (count_h < len_l and h_in_enable = '1') then
            h_buf(count_h) <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_l) then
              h_out_enable <= '1';
            end if;
          end if;
          if (count_p = len_r * len_y * len_w and count_r = len_r * len_w and count_q = len_y * len_l and count_h = len_l) then
            current_state <= STATE_OUTPUT_START;
          end if;

        when STATE_OUTPUT_START =>

          -- Project the read vectors and hidden state.
          projection    <= ZERO_DATA;
          current_state <= STATE_OUTPUT_READ;

        when STATE_OUTPUT_READ =>

          projection <= fp_add(projection, fp_mul(p_buf(((idx_i * len_y + idx_y) * len_w + idx_k)), r_buf((idx_i * len_w + idx_k))));
          if (idx_k + 1 = len_w) then
            idx_k <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_OUTPUT_HIDDEN;
            else
              idx_i <= idx_i + 1;
            end if;
          else
            idx_k <= idx_k + 1;
          end if;

        when STATE_OUTPUT_HIDDEN =>

          projection <= fp_add(projection, fp_mul(q_buf((idx_y * len_l + idx_l)), h_buf(idx_l)));
          if (idx_l + 1 = len_l) then
            idx_l         <= 0;
            current_state <= STATE_OUTPUT_VALID;
          else
            idx_l <= idx_l + 1;
          end if;

        when STATE_OUTPUT_VALID =>

          y_out        <= projection;
          y_out_enable <= '1';
          if (idx_y + 1 = len_y) then
            idx_y         <= 0;
            current_state <= STATE_STARTER;
            ready         <= '1';
          else
            idx_y         <= idx_y + 1;
            current_state <= STATE_OUTPUT_START;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_output_vector_architecture;
