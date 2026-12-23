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

-- Sample a single bit on the rising clock edge. A low reset clears the output asynchronously.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.state_pkg.all;

-- Single-bit storage with an asynchronous clear.

entity bit_gate is
  generic (
    -- Retain the template width generic for compatibility with the vector examples.
    DATA_SIZE : integer := 64
  );
  port (
    -- Rising-edge clock and asynchronous active-low reset.
    clk   : in    std_logic;
    rst_n : in    std_logic;

    -- Single input bit sampled at the active edge.
    data_in : in    std_logic;

    -- Most recently captured bit.
    data_out : out   std_logic
  );
end entity bit_gate;

-- Implement a single flip-flop with reset priority.

architecture bit_gate_architecture of bit_gate is

begin

  -- Clear immediately or capture the input on a rising edge.
  p_register_bit : process (clk, rst_n)
  begin

    if (rst_n = '0') then
      data_out <= '0';
    elsif (rising_edge(clk)) then
      data_out <= data_in;
    end if;

  end process p_register_bit;

end architecture bit_gate_architecture;
