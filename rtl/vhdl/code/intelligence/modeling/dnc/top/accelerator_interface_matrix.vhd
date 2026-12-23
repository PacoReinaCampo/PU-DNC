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

-- Copyright (c) 2020-2021 by the author(m)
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
-- Author(m):
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_core_vhdl_pkg.all;

-- Compute the interface matrix from the supplied data streams.

entity accelerator_interface_matrix is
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

    -- Weight
    u_in_i_enable : in    std_logic; -- for i in 0 to R-1
    u_in_m_enable : in    std_logic; -- for m in 0 to M-1
    u_in_l_enable : in    std_logic; -- for l in 0 to L-1

    u_out_i_enable : out   std_logic; -- for i in 0 to R-1
    u_out_m_enable : out   std_logic; -- for m in 0 to M-1
    u_out_l_enable : out   std_logic; -- for l in 0 to L-1

    -- Hidden State
    h_in_i_enable : in    std_logic; -- for i in 0 to R-1
    h_in_l_enable : in    std_logic; -- for l in 0 to L-1

    h_out_i_enable : out   std_logic; -- for i in 0 to R-1
    h_out_l_enable : out   std_logic; -- for l in 0 to L-1

    -- Interface
    rho_out_i_enable : out   std_logic; -- for i in 0 to R-1
    rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

    -- Active dimension limits for the streamed operands.
    size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- U input stream.
    u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- H input stream.
    h_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- RHO result stream.
    rho_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_interface_matrix;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_interface_matrix_architecture of accelerator_interface_matrix is

  -- Functionality

  -- rho[i,m] = sum over l of U[i,m,l]*h[i,l].
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
    STATE_STARTER,
    STATE_INPUT,
    STATE_INTERFACE_START,
    STATE_INTERFACE_SUM,
    STATE_INTERFACE_STORE
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_m         : natural range 0 to MAX_DIM;
  signal len_r         : natural range 0 to MAX_DIM;
  signal len_l         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_l         : natural range 0 to MAX_DIM;
  signal idx_m         : natural range 0 to MAX_DIM;
  signal count_u       : natural range 0 to MAX_DIM * MAX_DIM * MAX_DIM;
  signal pos_u_1       : natural range 0 to MAX_DIM;
  signal pos_u_2       : natural range 0 to MAX_DIM;
  signal count_h       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_h_1       : natural range 0 to MAX_DIM;

  -- Accumulate the interface terms.
  signal acc_interface : dnc_word;
  signal u_buf         : dnc_buffer_t(0 to MAX_DIM * MAX_DIM * MAX_DIM - 1);
  signal h_buf         : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

begin

  -- Sequence the interface matrix datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state    <= STATE_STARTER;
      ready            <= '0';
      u_out_i_enable   <= '0';
      u_out_m_enable   <= '0';
      u_out_l_enable   <= '0';
      h_out_i_enable   <= '0';
      h_out_l_enable   <= '0';
      rho_out_i_enable <= '0';
      rho_out_m_enable <= '0';
      rho_out          <= ZERO_DATA;
      idx_i            <= 0;
      idx_l            <= 0;
      idx_m            <= 0;
      len_m            <= 0;
      len_r            <= 0;
      len_l            <= 0;
      count_u          <= 0;
      pos_u_1          <= 0;
      pos_u_2          <= 0;
      count_h          <= 0;
      pos_h_1          <= 0;
    elsif rising_edge(clk) then
      ready            <= '0';
      u_out_i_enable   <= '0';
      u_out_m_enable   <= '0';
      u_out_l_enable   <= '0';
      h_out_i_enable   <= '0';
      h_out_l_enable   <= '0';
      rho_out_i_enable <= '0';
      rho_out_m_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_m <= to_integer(unsigned(size_m_in));
            len_r <= to_integer(unsigned(size_r_in));
            len_l <= to_integer(unsigned(size_l_in));
            idx_i <= 0;
            idx_l <= 0;
            idx_m <= 0;
            if (to_integer(unsigned(size_m_in)) = 0 or to_integer(unsigned(size_r_in)) = 0 or to_integer(unsigned(size_l_in)) = 0) then
              ready <= '1';
            else
              count_u        <= 0;
              pos_u_1        <= 0;
              pos_u_2        <= 0;
              u_out_i_enable <= '1';
              u_out_m_enable <= '1';
              u_out_l_enable <= '1';
              count_h        <= 0;
              pos_h_1        <= 0;
              h_out_i_enable <= '1';
              h_out_l_enable <= '1';
              current_state  <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if (count_u < len_r * len_m * len_l and u_in_l_enable = '1' and (u_in_i_enable = '1' or pos_u_1 /= 0 or pos_u_2 /= 0) and (u_in_m_enable = '1' or pos_u_2 /= 0)) then
            u_buf(count_u) <= u_in;
            count_u        <= count_u + 1;
            if (count_u + 1 < len_r * len_m * len_l) then
              if (pos_u_1 + 1 = len_m and pos_u_2 + 1 = len_l) then
                u_out_i_enable <= '1';
              end if;
              if (pos_u_2 + 1 = len_l) then
                u_out_m_enable <= '1';
              end if;
              u_out_l_enable <= '1';
            end if;
            if (pos_u_2 + 1 = len_l) then
              pos_u_2 <= 0;
              if (pos_u_1 + 1 = len_m) then
                pos_u_1 <= 0;
              else
                pos_u_1 <= pos_u_1 + 1;
              end if;
            else
              pos_u_2 <= pos_u_2 + 1;
            end if;
          end if;
          if (count_h < len_r * len_l and h_in_l_enable = '1' and (h_in_i_enable = '1' or pos_h_1 /= 0)) then
            h_buf(count_h) <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_r * len_l) then
              if (pos_h_1 + 1 = len_l) then
                h_out_i_enable <= '1';
              end if;
              h_out_l_enable <= '1';
            end if;
            if (pos_h_1 + 1 = len_l) then
              pos_h_1 <= 0;
            else
              pos_h_1 <= pos_h_1 + 1;
            end if;
          end if;
          if (count_u = len_r * len_m * len_l and count_h = len_r * len_l) then
            current_state <= STATE_INTERFACE_START;
          end if;

        when STATE_INTERFACE_START =>

          acc_interface <= ZERO_DATA;
          current_state <= STATE_INTERFACE_SUM;

        when STATE_INTERFACE_SUM =>

          acc_interface <= fp_add(acc_interface, fp_mul(u_buf(((idx_i * len_m + idx_m) * len_l + idx_l)), h_buf((idx_i * len_l + idx_l))));
          if (idx_l + 1 = len_l) then
            idx_l         <= 0;
            current_state <= STATE_INTERFACE_STORE;
          else
            idx_l <= idx_l + 1;
          end if;

        when STATE_INTERFACE_STORE =>

          rho_out <= acc_interface;
          if (idx_m = 0) then
            rho_out_i_enable <= '1';
          end if;
          rho_out_m_enable <= '1';
          if (idx_m + 1 = len_m) then
            idx_m <= 0;
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= '1';
            else
              idx_i         <= idx_i + 1;
              current_state <= STATE_INTERFACE_START;
            end if;
          else
            idx_m         <= idx_m + 1;
            current_state <= STATE_INTERFACE_START;
          end if;

        when others => current_state <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture accelerator_interface_matrix_architecture;
