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

library ieee;
  use ieee.std_logic_1164.all;
  use work.accelerator_core_vhdl_pkg.all;

-- Check write heads data and completion counts on falling edges after each input transfer.

entity accelerator_write_heads_testbench is
end entity accelerator_write_heads_testbench;

-- Connect the test fixture and check the observed responses.

architecture test of accelerator_write_heads_testbench is

  -- Write and allocation gates, data, erase, strength and keys in XI order.
  signal clk               : std_logic := '0';
  signal rst               : std_logic := '0';
  signal start             : std_logic := '0';
  signal valid             : std_logic := '0';
  signal sample_in         : dnc_word  := (others => '0');
  signal dut0_ready        : std_logic;
  signal dut0_k_out_enable : std_logic;
  signal dut0_e_out_enable : std_logic;
  signal dut0_v_out_enable : std_logic;
  signal dut0_k_out        : dnc_word;
  signal dut0_beta_out     : dnc_word;
  signal dut0_e_out        : dnc_word;
  signal dut0_v_out        : dnc_word;
  signal dut0_ga_out       : dnc_word;
  signal dut0_gw_out       : dnc_word;

begin

  clk <= not clk after 5 ns;

  -- Connect the write heads to the test signals.
  u_write_heads : entity work.accelerator_write_heads port map (
      clk           => clk,
      rst           => rst,
      start         => start,
      READY         => dut0_ready,
      XI_IN_ENABLE  => valid,
      XI_OUT_ENABLE => open,
      K_OUT_ENABLE  => dut0_k_out_enable,
      E_OUT_ENABLE  => dut0_e_out_enable,
      V_OUT_ENABLE  => dut0_v_out_enable,
      SIZE_S_IN     => x"9",
      SIZE_W_IN     => x"2",
      XI_IN         => sample_in,
      K_OUT         => dut0_k_out,
      BETA_OUT      => dut0_beta_out,
      E_OUT         => dut0_e_out,
      V_OUT         => dut0_v_out,
      GA_OUT        => dut0_ga_out,
      GW_OUT        => dut0_gw_out
    );

  -- Apply the test sequence and check completed transactions.
  p_stimulus : process

    -- Count observed events for DUT0.
    variable dut0_k_count     : natural := 0;
    variable dut0_e_count     : natural := 0;
    variable dut0_v_count     : natural := 0;
    variable dut0_ga_count    : natural := 0;
    variable dut0_gw_count    : natural := 0;
    variable dut0_beta_count  : natural := 0;
    variable dut0_ready_count : natural := 0;

  begin

    wait until falling_edge(clk);
    wait until falling_edge(clk);
    rst   <= '1';
    start <= '1';
    wait until falling_edge(clk);
    start <= '0';

    for cycle in 0 to 127 loop

      valid <= '1' when cycle /= 1 and cycle <= 9 else '0';

      case cycle is

        when 0 => sample_in <= x"3ff0000000000000";

        when 2 => sample_in <= x"bff0000000000000";

        when 3 => sample_in <= x"4000000000000000";

        when 4 => sample_in <= x"c000000000000000";

        when 5 => sample_in <= x"bff0000000000000";

        when 6 => sample_in <= x"3ff0000000000000";

        when 7 => sample_in <= x"0000000000000000";

        when 8 => sample_in <= x"bff0000000000000";

        when 9 => sample_in <= x"3ff0000000000000";

        when others => sample_in <= (others => '0');

      end case;

      wait until falling_edge(clk);

      if dut0_k_out_enable = '1' then
        -- Check K at output index 0 of DUT0.
        a_accelerator_write_heads_k_0 : assert dut0_k_count /= 0 or dut0_k_out = x"bff0000000000000" report "accelerator_write_heads K[0] " & to_hstring(dut0_k_out) severity failure;
        -- Check K at output index 1 of DUT0.
        a_accelerator_write_heads_k_1 : assert dut0_k_count /= 1 or dut0_k_out = x"3ff0000000000000" report "accelerator_write_heads K[1] " & to_hstring(dut0_k_out) severity failure;
        dut0_k_count := dut0_k_count + 1;
      end if;

      if dut0_e_out_enable = '1' then
        -- Check E at output index 0 of DUT0.
        a_accelerator_write_heads_e_0 : assert dut0_e_count /= 0 or dut0_e_out = x"3fd136561454ba8a" report "accelerator_write_heads E[0] " & to_hstring(dut0_e_out) severity failure;
        -- Check E at output index 1 of DUT0.
        a_accelerator_write_heads_e_1 : assert dut0_e_count /= 1 or dut0_e_out = x"3fe764d4f5d5a2bb" report "accelerator_write_heads E[1] " & to_hstring(dut0_e_out) severity failure;
        dut0_e_count := dut0_e_count + 1;
      end if;

      if dut0_v_out_enable = '1' then
        -- Check V at output index 0 of DUT0.
        a_accelerator_write_heads_v_0 : assert dut0_v_count /= 0 or dut0_v_out = x"4000000000000000" report "accelerator_write_heads V[0] " & to_hstring(dut0_v_out) severity failure;
        -- Check V at output index 1 of DUT0.
        a_accelerator_write_heads_v_1 : assert dut0_v_count /= 1 or dut0_v_out = x"c000000000000000" report "accelerator_write_heads V[1] " & to_hstring(dut0_v_out) severity failure;
        dut0_v_count := dut0_v_count + 1;
      end if;

      if dut0_ready = '1' then
        -- Check GA at output index 0 of DUT0.
        a_accelerator_write_heads_ga_0 : assert dut0_ga_count /= 0 or dut0_ga_out = x"3fd136561454ba8a" report "accelerator_write_heads GA[0] " & to_hstring(dut0_ga_out) severity failure;
        dut0_ga_count := dut0_ga_count + 1;
      end if;

      if dut0_ready = '1' then
        -- Check GW at output index 0 of DUT0.
        a_accelerator_write_heads_gw_0 : assert dut0_gw_count /= 0 or dut0_gw_out = x"3fe764d4f5d5a2bb" report "accelerator_write_heads GW[0] " & to_hstring(dut0_gw_out) severity failure;
        dut0_gw_count := dut0_gw_count + 1;
      end if;

      if dut0_ready = '1' then
        -- Check BETA at output index 0 of DUT0.
        a_accelerator_write_heads_beta_0 : assert dut0_beta_count /= 0 or dut0_beta_out = x"3ffb17217f7d1cf8" report "accelerator_write_heads BETA[0] " & to_hstring(dut0_beta_out) severity failure;
        dut0_beta_count := dut0_beta_count + 1;
      end if;

      if dut0_ready = '1' then
        dut0_ready_count := dut0_ready_count + 1;
      end if;

    end loop;

    -- Verify the K event count for DUT0.
    a_accelerator_write_heads_k_count : assert dut0_k_count = 2 report "accelerator_write_heads K count " & integer'image(dut0_k_count) severity failure;
    -- Verify the E event count for DUT0.
    a_accelerator_write_heads_e_count : assert dut0_e_count = 2 report "accelerator_write_heads E count " & integer'image(dut0_e_count) severity failure;
    -- Verify the V event count for DUT0.
    a_accelerator_write_heads_v_count : assert dut0_v_count = 2 report "accelerator_write_heads V count " & integer'image(dut0_v_count) severity failure;
    -- Verify the GA event count for DUT0.
    a_accelerator_write_heads_ga_count : assert dut0_ga_count = 1 report "accelerator_write_heads GA count " & integer'image(dut0_ga_count) severity failure;
    -- Verify the GW event count for DUT0.
    a_accelerator_write_heads_gw_count : assert dut0_gw_count = 1 report "accelerator_write_heads GW count " & integer'image(dut0_gw_count) severity failure;
    -- Verify the BETA event count for DUT0.
    a_accelerator_write_heads_beta_count : assert dut0_beta_count = 1 report "accelerator_write_heads BETA count " & integer'image(dut0_beta_count) severity failure;
    -- Verify the READY event count for DUT0.
    a_accelerator_write_heads_ready_count : assert dut0_ready_count = 1 report "accelerator_write_heads READY count " & integer'image(dut0_ready_count) severity failure;
    report "PASS accelerator_write_heads_testbench";
    std.env.finish;
    wait;

  end process p_stimulus;

end architecture test;
