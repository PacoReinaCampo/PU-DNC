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

-- SIMD: both lanes accept commands, dimensions and sample strobes together.
-- A rejected broadcast must not commit on either lane. IRQ means both are done.
-- Byte address bit 8 selects the bank (0x000 or 0x100). Keep upper bits for range checks.
-- Distribute shared commands to the SIMD processing lanes.

entity accelerator_soc is
  generic (
    -- Core enable and controller selection.
    ENABLE_ACCELERATOR_TOP : boolean := true;
    USE_LSTM               : boolean := false
  );
  port (
    -- Clock and active-low reset with byte-enabled register access.
    clk       : in    std_logic;
    rst_n     : in    std_logic;
    access_en : in    std_logic;
    wr        : in    std_logic;
    addr      : in    std_logic_vector(31 downto 0);
    wdata     : in    std_logic_vector(31 downto 0);
    strb      : in    std_logic_vector(3 downto 0);
    rdata     : out   std_logic_vector(31 downto 0);
    error     : out   std_logic;
    irq       : out   std_logic
  );
end entity accelerator_soc;

-- Implement the SOC register and control logic.

architecture accelerator_soc_architecture of accelerator_soc is

  -- Array of register words.

  type words_t is array(0 to 1) of std_logic_vector(31 downto 0);

  -- Register data, address offset and error state.
  signal data      : words_t;
  signal offset    : std_logic_vector(31 downto 0);
  signal fault     : std_logic_vector(1 downto 0);
  signal done      : std_logic_vector(1 downto 0);
  signal enable    : std_logic_vector(1 downto 0);
  signal bank      : natural range 0 to 1;
  signal broadcast : std_logic;

begin

  offset    <= addr and x"FFFFFEFF";
  bank      <= 1 when addr(8) = '1' else 0;
  rdata     <= data(bank);
  broadcast <= wr when offset = x"00000008" or offset = x"00000014" or offset = x"00000018" else '0';
  error     <= fault(0) or fault(1) when broadcast = '1' else fault(bank);
  irq       <= done(0) and done(1);

  -- Replicate processing lanes across the register bank.

  gen_lanes : for i in 0 to 1 generate
    enable(i) <= access_en and not error when broadcast = '1' or bank = i else '0';

    -- Route accepted accesses to the register bank.
    u_registers : entity work.accelerator_pu
      generic map (
        ENABLE_ACCELERATOR_TOP => ENABLE_ACCELERATOR_TOP,
        USE_LSTM               => USE_LSTM
      )
      port map (
        clk   => clk, rst_n => rst_n, access_en => enable(i), wr => wr,
        addr  => offset, wdata => wdata, strb => strb,
        rdata => data(i), error => fault(i), irq => done(i)
      );

  end generate gen_lanes;

end architecture accelerator_soc_architecture;
