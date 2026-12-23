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

-- Compute the transpose vector product from the supplied data streams.

entity accelerator_transpose_vector_product is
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

    -- Input transfer strobes for A.
    data_a_in_enable : in    std_logic;
    data_b_in_enable : in    std_logic;

    -- Element request strobes.
    data_enable : out   std_logic;

    -- Result transfer strobes.
    data_out_i_enable : out   std_logic;
    data_out_j_enable : out   std_logic;

    -- Active dimension limits for the streamed operands.
    size_a_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Operand and result words.
    data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_transpose_vector_product;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_transpose_vector_product_architecture of accelerator_transpose_vector_product is

  -- Functionality

  -- Outer product of two independently stalled vectors. DATA_ENABLE requests the next pair.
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
  signal len_a         : natural range 0 to MAX_DIM;
  signal len_b         : natural range 0 to MAX_DIM;
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_j         : natural range 0 to MAX_DIM;

  -- Track operand arrival before starting the product.
  signal got_a      : std_logic;
  signal got_b      : std_logic;
  signal data_a_buf : dnc_buffer_t(0 to MAX_DIM - 1);
  signal data_b_buf : dnc_buffer_t(0 to MAX_DIM - 1);

begin

  -- Sequence the transpose vector product datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      current_state     <= STATE_STARTER;
      ready             <= '0';
      data_enable       <= '0';
      data_out_i_enable <= '0';
      data_out_j_enable <= '0';
      data_out          <= ZERO_DATA;
      idx_i             <= 0;
      idx_j             <= 0;
      got_a             <= '0';
      got_b             <= '0';
      len_a             <= 0;
      len_b             <= 0;
    elsif rising_edge(clk) then
      ready             <= '0';
      data_enable       <= '0';
      data_out_i_enable <= '0';
      data_out_j_enable <= '0';

      case current_state is

        when STATE_STARTER =>

          if (start = '1') then
            len_a <= to_integer(unsigned(size_a_in));
            len_b <= to_integer(unsigned(size_b_in));
            idx_i <= 0;
            idx_j <= 0;
            if (to_integer(unsigned(size_a_in)) = 0 or to_integer(unsigned(size_b_in)) = 0) then
              ready <= '1';
            else
              data_enable   <= '1';
              current_state <= STATE_INPUT;
            end if;
          end if;

        when STATE_INPUT =>

          if got_a = '0' and idx_i < len_a and data_a_in_enable = '1' then
            data_a_buf(idx_i) <= data_a_in;
            got_a             <= '1';
          end if;
          if got_b = '0' and idx_i < len_b and data_b_in_enable = '1' then
            data_b_buf(idx_i) <= data_b_in;
            got_b             <= '1';
          end if;
          if (got_a = '1' or idx_i >= len_a) and (got_b = '1' or idx_i >= len_b) then
            got_a <= '0';
            got_b <= '0';
            if idx_i + 1 >= len_a and idx_i + 1 >= len_b then
              idx_i         <= 0;
              current_state <= STATE_OUTPUT;
            else
              idx_i       <= idx_i + 1;
              data_enable <= '1';
            end if;
          end if;

        when STATE_OUTPUT =>

          data_out <= fp_mul(data_a_buf(idx_i), data_b_buf(idx_j));
          if (idx_j = 0) then
            data_out_i_enable <= '1';
          end if;
          data_out_j_enable <= '1';
          if (idx_j + 1 = len_b) then
            idx_j <= 0;
            if (idx_i + 1 = len_a) then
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

end architecture accelerator_transpose_vector_product_architecture;
