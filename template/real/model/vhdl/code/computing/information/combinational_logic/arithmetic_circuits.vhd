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

-- Copyright (c) 2023-2024 by the author(s)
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

-- Select signed addition, subtraction, multiplication or division with the two operation bits.
-- Register the result on the rising clock edge. A low reset clears the output asynchronously.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.computing_pkg.all;

-- Registered signed arithmetic unit with an encoded operation selector.

entity arithmetic_circuits is
  generic (
    -- Operand width and the control width reserved by the template.
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 64
  );
  port (
    -- Rising-edge clock and asynchronous active-low reset.
    clk   : in    std_logic;
    rst_n : in    std_logic;

    -- Select the signed arithmetic operation sampled with the operands.
    operation : in    std_logic_vector(1 downto 0);

    -- Parallel input words for the selected operation.
    data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Registered output at the operand width.
    data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity arithmetic_circuits;

-- Decode the operation inside the clocked datapath.

architecture arithmetic_circuits_architecture of arithmetic_circuits is

begin

  -- Clear on reset or evaluate one selected function at the rising edge.
  p_arithmetic : process (clk, rst_n)
  begin

    if (rst_n = '0') then
      data_out <= ZERO_DATA;
    elsif (rising_edge(clk)) then

      case operation is

        when "00" =>

          data_out <= std_logic_vector(signed(data_a_in) + signed(data_b_in));

        when "01" =>

          data_out <= std_logic_vector(signed(data_a_in) - signed(data_b_in));

        when "10" =>

          data_out <= std_logic_vector(signed(data_a_in) * signed(data_b_in));

        when "11" =>

          data_out <= std_logic_vector(signed(data_a_in) / signed(data_b_in));

        when others =>

          data_out <= ZERO_DATA;

      end case;

    end if;

  end process p_arithmetic;

end architecture arithmetic_circuits_architecture;
