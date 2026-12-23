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
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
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

-- Latch operands on start and accumulate a modular product by shifting one bit per iteration.
-- Keep data_x_in stable during reduction. The ready pulse marks the registered result.
-- An asynchronous low reset clears the datapath and ready but leaves the controller state unchanged.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.math_real.all;
  use ieee.float_pkg.all;
  use work.accelerator_template_pkg.all;

-- Unsigned modular multiplication interface.

entity accelerator_template is
  generic (
    -- Data word width and width of the control comparison constants.
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 64
  );
  port (
    -- Rising-edge clock and asynchronous active-low reset.
    clk   : in    std_logic;
    rst_n : in    std_logic;

    -- Start accepts operands in idle. Ready marks the completed result.
    start : in    std_logic;
    ready : out   std_logic;

    -- Multiplier and multiplicand sampled when a request starts.
    data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    -- Live modulus used for comparison and subtraction until completion.
    data_x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    -- Low data word of the reduced accumulator.
    data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_template;

-- Shift the multiplier right while doubling and reducing the multiplicand.

architecture accelerator_template_architecture of accelerator_template is

  -- Encodings for the control and floating-point datapaths.
  constant ZERO_CONTROL  : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(0, CONTROL_SIZE));
  constant ONE_CONTROL   : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(1, CONTROL_SIZE));
  constant TWO_CONTROL   : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(2, CONTROL_SIZE));
  constant THREE_CONTROL : std_logic_vector(CONTROL_SIZE - 1 downto 0) := std_logic_vector(to_unsigned(3, CONTROL_SIZE));

  -- Binary64 data encodings require a 64-bit data word.
  constant ZERO_DATA  : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_float(0.0, float64'high, -float64'low));
  constant ONE_DATA   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_float(1.0, float64'high, -float64'low));
  constant TWO_DATA   : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_float(2.0, float64'high, -float64'low));
  constant THREE_DATA : std_logic_vector(DATA_SIZE - 1 downto 0) := std_logic_vector(to_float(3.0, float64'high, -float64'low));

  -- Advance through input capture, reduction, accumulation and termination.

  type controller_state_t is (
    STATE_IDLE,
    STATE_COMPARE,
    STATE_REDUCE,
    STATE_ACCUMULATE,
    STATE_CHECK_RESULT
  );

  -- Registered phase of the iterative multiplication.
  signal current_state : controller_state_t;

  -- The high bit holds carry during the unsigned shift and reduction.
  signal multiplier   : std_logic_vector(DATA_SIZE downto 0);
  signal multiplicand : std_logic_vector(DATA_SIZE downto 0);

  -- Running partial product with space for one carry bit.
  signal accumulator : std_logic_vector(DATA_SIZE downto 0);

begin

  -- Reset the datapath asynchronously and advance the controller on rising edges.
  p_modular_product : process (clk, rst_n)
  begin

    if (rst_n = '0') then
      data_out <= ZERO_DATA;

      ready <= '0';

      multiplier   <= (others => '0');
      multiplicand <= (others => '0');

      accumulator <= (others => '0');
    elsif (rising_edge(clk)) then

      case current_state is

        when STATE_IDLE =>

          ready <= '0';

          if (start = '1') then
            multiplier   <= '0' & data_a_in;
            multiplicand <= '0' & data_b_in;

            if (data_a_in(0) = '1') then
              accumulator <= '0' & data_b_in;
            else
              accumulator <= (others => '0');
            end if;

            current_state <= STATE_COMPARE;
          end if;

        when STATE_COMPARE =>

          multiplier   <= std_logic_vector(unsigned(multiplier) srl 1);
          multiplicand <= std_logic_vector(unsigned(multiplicand) sll 1);

          if ((unsigned(multiplicand) sll 1) < '0' & unsigned(data_x_in)) then
            current_state <= STATE_ACCUMULATE;
          else
            current_state <= STATE_REDUCE;
          end if;

        when STATE_REDUCE =>

          if (unsigned(multiplicand) < '0' & unsigned(data_x_in)) then
            current_state <= STATE_ACCUMULATE;
          else
            multiplicand <= std_logic_vector(unsigned(multiplicand) - ('0' & unsigned(data_x_in)));
          end if;

        when STATE_ACCUMULATE =>

          if (multiplier(0) = '1') then
            if (unsigned(accumulator) + unsigned(multiplicand) < '0' & unsigned(data_x_in)) then
              accumulator <= std_logic_vector(unsigned(accumulator) + unsigned(multiplicand));
            else
              accumulator <= std_logic_vector(unsigned(accumulator) + unsigned(multiplicand) - ('0' & unsigned(data_x_in)));
            end if;
          else
            if (unsigned(accumulator) >= '0' & unsigned(data_x_in)) then
              accumulator <= std_logic_vector(unsigned(accumulator) - unsigned(data_x_in));
            end if;
          end if;

          current_state <= STATE_CHECK_RESULT;

        when STATE_CHECK_RESULT =>

          if (unsigned(multiplier) = '0' & unsigned(ONE_CONTROL)) then
            data_out <= accumulator(DATA_SIZE - 1 downto 0);

            ready <= '1';

            current_state <= STATE_IDLE;
          else
            current_state <= STATE_COMPARE;
          end if;

        when others =>

          current_state <= STATE_IDLE;

      end case;

    end if;

  end process p_modular_product;

end architecture accelerator_template_architecture;
