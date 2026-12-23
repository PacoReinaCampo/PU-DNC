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

-- Accumulate PNN parameter gradients across the requested time samples.

entity accelerator_trainer is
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

    x_in_t_enable : in    std_logic; -- for t in 0 to T-1
    x_in_x_enable : in    std_logic; -- for x in 0 to X-1

    x_out_t_enable : out   std_logic; -- for t in 0 to T-1
    x_out_x_enable : out   std_logic; -- for x in 0 to X-1

    w_out_l_enable : out   std_logic; -- for l in 0 to L-1
    w_out_x_enable : out   std_logic; -- for x in 0 to X-1

    b_out_l_enable : out   std_logic; -- for l in 0 to L-1

    -- Active dimension limits for the streamed operands.
    size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- X input stream.
    x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Weight and bias results from the controller update.
    w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
    b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Hidden history for the unit-step derivative
    h_in_t_enable  : in    std_logic;
    h_in_l_enable  : in    std_logic;
    h_out_t_enable : out   std_logic;
    h_out_l_enable : out   std_logic;
    h_in           : in    std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_trainer;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_trainer_architecture of accelerator_trainer is

  -- Functionality

  -- dW = sum over t of dh[t,l]*x[t,x]. db = sum over t of dh[t,l].
  -- Use unit time steps and a zero initial derivative.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_DIFFERENCE,
    STATE_WEIGHT_START,
    STATE_WEIGHT_SUM,
    STATE_WEIGHT_STORE,
    STATE_BIAS_START,
    STATE_BIAS_SUM,
    STATE_BIAS_STORE
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_t         : natural range 0 to MAX_DIM;
  signal len_x         : natural range 0 to MAX_DIM;
  signal len_l         : natural range 0 to MAX_DIM;
  signal idx_l         : natural range 0 to MAX_DIM;
  signal idx_t         : natural range 0 to MAX_DIM;
  signal idx_x         : natural range 0 to MAX_DIM;
  signal count_x       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_x_1       : natural range 0 to MAX_DIM;
  signal count_h       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_h_1       : natural range 0 to MAX_DIM;

  -- Accumulate the weight terms.
  signal acc_weight : dnc_word;
  signal acc_bias   : dnc_word;
  signal x_buf      : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal h_buf      : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal delta_buf  : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

begin

  -- Sequence the trainer datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state  <= STATE_STARTER;
      ready          <= '0';
      x_out_t_enable <= '0';
      x_out_x_enable <= '0';
      w_out_l_enable <= '0';
      w_out_x_enable <= '0';
      b_out_l_enable <= '0';
      w_out          <= ZERO_DATA;
      b_out          <= ZERO_DATA;
      h_out_t_enable <= '0';
      h_out_l_enable <= '0';
      idx_l          <= 0;
      idx_t          <= 0;
      idx_x          <= 0;
      len_t          <= 0;
      len_x          <= 0;
      len_l          <= 0;
      count_x        <= 0;
      pos_x_1        <= 0;
      count_h        <= 0;
      pos_h_1        <= 0;
    elsif rising_edge(clk) then
      ready          <= '0';
      x_out_t_enable <= '0';
      x_out_x_enable <= '0';
      w_out_l_enable <= '0';
      w_out_x_enable <= '0';
      b_out_l_enable <= '0';
      h_out_t_enable <= '0';
      h_out_l_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_t <= to_integer(unsigned(size_t_in));
            len_x <= to_integer(unsigned(size_x_in));
            len_l <= to_integer(unsigned(size_l_in));
            idx_l <= 0;
            idx_t <= 0;
            idx_x <= 0;
            if (to_integer(unsigned(size_t_in)) = 0 or to_integer(unsigned(size_x_in)) = 0 or to_integer(unsigned(size_l_in)) = 0) then
              ready <= '1';
            else
              count_x        <= 0;
              pos_x_1        <= 0;
              x_out_t_enable <= '1';
              x_out_x_enable <= '1';
              count_h        <= 0;
              pos_h_1        <= 0;
              h_out_t_enable <= '1';
              h_out_l_enable <= '1';
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_x < len_t * len_x and x_in_x_enable = '1' and (x_in_t_enable = '1' or pos_x_1 /= 0)) then
            x_buf(count_x) <= x_in;
            count_x        <= count_x + 1;
            if (count_x + 1 < len_t * len_x) then
              if (pos_x_1 + 1 = len_x) then
                x_out_t_enable <= '1';
              end if;
              x_out_x_enable <= '1';
            end if;
            if (pos_x_1 + 1 = len_x) then
              pos_x_1 <= 0;
            else
              pos_x_1 <= pos_x_1 + 1;
            end if;
          end if;
          if (count_h < len_t * len_l and h_in_l_enable = '1' and (h_in_t_enable = '1' or pos_h_1 /= 0)) then
            h_buf(count_h) <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_t * len_l) then
              if (pos_h_1 + 1 = len_l) then
                h_out_t_enable <= '1';
              end if;
              h_out_l_enable <= '1';
            end if;
            if (pos_h_1 + 1 = len_l) then
              pos_h_1 <= 0;
            else
              pos_h_1 <= pos_h_1 + 1;
            end if;
          end if;
          if (count_x = len_t * len_x and count_h = len_t * len_l) then
            current_state <= STATE_DIFFERENCE;
          end if;

        when STATE_DIFFERENCE =>

          if (idx_t = 0) then
            delta_buf((idx_t * len_l + idx_l)) <= ZERO_DATA;
          else
            delta_buf((idx_t * len_l + idx_l)) <= fp_sub(h_buf((idx_t * len_l + idx_l)), h_buf(((idx_t - 1) * len_l + idx_l)));
          end if;
          if (idx_l + 1 = len_l) then
            idx_l <= 0;
            if (idx_t + 1 = len_t) then
              idx_t         <= 0;
              current_state <= STATE_WEIGHT_START;
            else
              idx_t <= idx_t + 1;
            end if;
          else
            idx_l <= idx_l + 1;
          end if;

        when STATE_WEIGHT_START =>

          acc_weight    <= ZERO_DATA;
          current_state <= STATE_WEIGHT_SUM;

        when STATE_WEIGHT_SUM =>

          acc_weight <= fp_add(acc_weight, fp_mul(delta_buf((idx_t * len_l + idx_l)), x_buf((idx_t * len_x + idx_x))));
          if (idx_t + 1 = len_t) then
            idx_t         <= 0;
            current_state <= STATE_WEIGHT_STORE;
          else
            idx_t <= idx_t + 1;
          end if;

        when STATE_WEIGHT_STORE =>

          w_out <= acc_weight;
          if (idx_x = 0) then
            w_out_l_enable <= '1';
          end if;
          w_out_x_enable <= '1';
          if (idx_x + 1 = len_x) then
            idx_x <= 0;
            if (idx_l + 1 = len_l) then
              idx_l         <= 0;
              current_state <= STATE_BIAS_START;
            else
              idx_l         <= idx_l + 1;
              current_state <= STATE_WEIGHT_START;
            end if;
          else
            idx_x         <= idx_x + 1;
            current_state <= STATE_WEIGHT_START;
          end if;

        when STATE_BIAS_START =>

          acc_bias      <= ZERO_DATA;
          current_state <= STATE_BIAS_SUM;

        when STATE_BIAS_SUM =>

          acc_bias <= fp_add(acc_bias, delta_buf((idx_t * len_l + idx_l)));
          if (idx_t + 1 = len_t) then
            idx_t         <= 0;
            current_state <= STATE_BIAS_STORE;
          else
            idx_t <= idx_t + 1;
          end if;

        when STATE_BIAS_STORE =>

          b_out          <= acc_bias;
          b_out_l_enable <= '1';
          if (idx_l + 1 = len_l) then
            idx_l         <= 0;
            current_state <= STATE_STARTER;
            ready         <= '1';
          else
            idx_l         <= idx_l + 1;
            current_state <= STATE_BIAS_START;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_trainer_architecture;
