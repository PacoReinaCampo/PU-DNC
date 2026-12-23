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

-- Exercise the adder with OSVVM cross coverage and compare its registered output to a reference sum.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use std.env.all;

library osvvm;
  use osvvm.RandomPkg.all;
  use osvvm.CoveragePkg.all;

-- Self-checking testbench for the registered adder.

entity accelerator_adder_tb is
end entity accelerator_adder_tb;

  -- Bind the reference and ripple-carry adders through their component packages.
  use work.accelerator_model_pkg.all;
  use work.accelerator_design_pkg.all;

-- Drive both implementations from the same coverage-directed operand stream.

architecture adder_sim of accelerator_adder_tb is

  -- width of adder inputs
  constant DATA_SIZE : positive := 8;

  -- clock period
  constant CLOCK_PERIOD : time := 20 ns;

  -- how many bins should be generated
  constant MAX_BINS : natural := 16;

  -- Shared clock and initially asserted active-low reset.
  signal clk   : std_logic := '0';
  signal rst_n : std_logic := '0';

  -- coverage object of (protected) type CovPType
  shared variable operand_coverage : CovPType;

  -- SCALAR ADDER
  signal data_a_in_int : unsigned(DATA_SIZE - 1 downto 0);
  signal data_b_in_int : unsigned(DATA_SIZE - 1 downto 0);

  -- Registered results including the outgoing carry.
  signal data_out_model_int  : unsigned(DATA_SIZE downto 0) := (others => '0');
  signal data_out_design_int : unsigned(DATA_SIZE downto 0) := (others => '0');

begin

  -- Clock and reset stimulus
  clk <= not clk after CLOCK_PERIOD / 2;

  rst_n <= '1' after 100 ns;

  -- Compute the expected value by adding extended operands.
  u_reference_adder : accelerator_model
    generic map (
      DATA_SIZE => DATA_SIZE
    )
    port map (
      clk   => clk,
      rst_n => rst_n,

      data_a_in => data_a_in_int,
      data_b_in => data_b_in_int,
      data_out  => data_out_model_int
    );

  -- Exercise the bit-by-bit carry chain with the same inputs.
  u_adder : accelerator_design
    generic map (
      DATA_SIZE => DATA_SIZE
    )
    port map (
      clk   => clk,
      rst_n => rst_n,

      data_a_in => data_a_in_int,
      data_b_in => data_b_in_int,
      data_out  => data_out_design_int
    );

  -- stimulus & coverage of adder inputs
  p_cover_operands : process is

    -- holds the two random values from operand_coverage object
    variable operands : integer_vector(0 to 1);

  begin

    data_a_in_int <= (others => '0');
    data_b_in_int <= (others => '0');

    -- cross bins for maximum of MAX_BINS slices with same width:
    operand_coverage.AddCross(GenBin(0, 2 ** DATA_SIZE - 1, MAX_BINS), GenBin(0, 2 ** DATA_SIZE - 1, MAX_BINS));

    -- cross bins for corner cases (min against max):
    operand_coverage.AddCross(GenBin(0), GenBin(2 ** DATA_SIZE - 1));
    operand_coverage.AddCross(GenBin(2 ** DATA_SIZE - 1), GenBin(0));

    -- loop until reaching coverage goal
    while not operand_coverage.IsCovered loop

      wait until rising_edge(clk);
      -- generate random values depending on coverage hole
      operands := operand_coverage.RandCovPoint;

      data_a_in_int <= to_unsigned(operands(0), DATA_SIZE);
      data_b_in_int <= to_unsigned(operands(1), DATA_SIZE);

      -- save generated random values in coverage object
      operand_coverage.ICover(operands);

    end loop;

    wait for 2 * CLOCK_PERIOD;
    -- print coverage report
    report ("CovBin Coverage details");
    operand_coverage.WriteBin;
    stop;

  end process p_cover_operands;

  -- check if outputs of both adders are equal
  -- Compare the previously registered sums at each rising edge.
  p_compare_sums : process is
  begin

    wait until rising_edge(clk);
    -- Stop simulation on the first discrepancy between the two sums.
    a_matching_sums : assert data_out_model_int = data_out_design_int
      report "FAILURE: data_out_model_int (0x" & to_hstring(data_out_model_int) & ") & data_out_design_int (0x" & to_hstring(data_out_design_int) & ") are not equal!"
      severity failure;

  end process p_compare_sums;

end architecture adder_sim;
