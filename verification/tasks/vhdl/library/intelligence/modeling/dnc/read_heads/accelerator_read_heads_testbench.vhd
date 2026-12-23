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

-- Check read heads data and completion counts on falling edges after each input transfer.

entity accelerator_read_heads_testbench is
end entity accelerator_read_heads_testbench;

-- Connect the test fixture and check the observed responses.

architecture test of accelerator_read_heads_testbench is

  -- Modes, free gate, strength and keys in RHO order.
  signal clk                  : std_logic := '0';
  signal rst                  : std_logic := '0';
  signal start                : std_logic := '0';
  signal valid                : std_logic := '0';
  signal sample_in            : dnc_word  := (others => '0');
  signal dut0_ready           : std_logic;
  signal dut0_k_out_k_enable  : std_logic;
  signal dut0_beta_out_enable : std_logic;
  signal dut0_f_out_enable    : std_logic;
  signal dut0_pi_out_p_enable : std_logic;
  signal dut0_k_out           : dnc_word;
  signal dut0_beta_out        : dnc_word;
  signal dut0_f_out           : dnc_word;
  signal dut0_pi_out          : dnc_word;

begin

  clk <= not clk after 5 ns;

  -- Connect the read heads to the test signals.
  u_read_heads : entity work.accelerator_read_heads port map (
      clk              => clk,
      rst              => rst,
      start            => start,
      READY            => dut0_ready,
      RHO_IN_I_ENABLE  => valid,
      RHO_IN_M_ENABLE  => valid,
      RHO_OUT_I_ENABLE => open,
      RHO_OUT_M_ENABLE => open,
      K_OUT_I_ENABLE   => open,
      K_OUT_K_ENABLE   => dut0_k_out_k_enable,
      BETA_OUT_ENABLE  => dut0_beta_out_enable,
      F_OUT_ENABLE     => dut0_f_out_enable,
      PI_OUT_I_ENABLE  => open,
      PI_OUT_P_ENABLE  => dut0_pi_out_p_enable,
      SIZE_M_IN        => x"7",
      SIZE_R_IN        => x"1",
      SIZE_W_IN        => x"2",
      RHO_IN           => sample_in,
      K_OUT            => dut0_k_out,
      BETA_OUT         => dut0_beta_out,
      F_OUT            => dut0_f_out,
      PI_OUT           => dut0_pi_out
    );

  -- Apply the test sequence and check completed transactions.
  p_stimulus : process

    -- Count observed events for DUT0.
    variable dut0_k_count     : natural := 0;
    variable dut0_beta_count  : natural := 0;
    variable dut0_f_count     : natural := 0;
    variable dut0_pi_count    : natural := 0;
    variable dut0_ready_count : natural := 0;

  begin

    -- Check floating-point addition at the encoded boundary.
    a_fp_add_boundary : assert fp_add(x"3ff0000000000000", x"3ca0000000000000") = x"3ff0000000000000" report "fp_add boundary" severity failure;
    -- Check floating-point addition at the encoded boundary.
    a_fp_add_boundary_case_2 : assert fp_add(x"3ff0000000000001", x"3ca0000000000000") = x"3ff0000000000002" report "fp_add boundary" severity failure;
    -- Check floating-point multiplication at the encoded boundary.
    a_fp_mul_boundary : assert fp_mul(x"0000000000000001", x"3ff0000000000000") = x"0000000000000000" report "fp_mul boundary" severity failure;
    -- Check floating-point division at the encoded boundary.
    a_fp_div_boundary : assert fp_div(x"3ff0000000000000", x"0000000000000000") = x"0000000000000000" report "fp_div boundary" severity failure;
    -- Check floating-point addition at the encoded boundary.
    a_fp_add_boundary_case_3 : assert fp_add(x"7fefffffffffffff", x"7fefffffffffffff") = x"7fefffffffffffff" report "fp_add boundary" severity failure;
    wait until falling_edge(clk);
    wait until falling_edge(clk);
    rst   <= '1';
    start <= '1';
    wait until falling_edge(clk);
    start <= '0';

    for cycle in 0 to 127 loop

      valid <= '1' when cycle /= 1 and cycle <= 7 else '0';

      case cycle is

        when 0 => sample_in <= x"3ff0000000000000";

        when 2 => sample_in <= x"0000000000000000";

        when 3 => sample_in <= x"bff0000000000000";

        when 4 => sample_in <= x"3ff0000000000000";

        when 5 => sample_in <= x"0000000000000000";

        when 6 => sample_in <= x"3ff0000000000000";

        when 7 => sample_in <= x"bff0000000000000";

        when others => sample_in <= (others => '0');

      end case;

      wait until falling_edge(clk);

      if dut0_k_out_k_enable = '1' then
        -- Check K at output index 0 of DUT0.
        a_accelerator_read_heads_k_0 : assert dut0_k_count /= 0 or dut0_k_out = x"3ff0000000000000" report "accelerator_read_heads K[0] " & to_hstring(dut0_k_out) severity failure;
        -- Check K at output index 1 of DUT0.
        a_accelerator_read_heads_k_1 : assert dut0_k_count /= 1 or dut0_k_out = x"bff0000000000000" report "accelerator_read_heads K[1] " & to_hstring(dut0_k_out) severity failure;
        dut0_k_count := dut0_k_count + 1;
      end if;

      if dut0_beta_out_enable = '1' then
        -- Check BETA at output index 0 of DUT0.
        a_accelerator_read_heads_beta_0 : assert dut0_beta_count /= 0 or dut0_beta_out = x"3ffb17217f7d1cf8" report "accelerator_read_heads BETA[0] " & to_hstring(dut0_beta_out) severity failure;
        dut0_beta_count := dut0_beta_count + 1;
      end if;

      if dut0_f_out_enable = '1' then
        -- Check F at output index 0 of DUT0.
        a_accelerator_read_heads_f_0 : assert dut0_f_count /= 0 or dut0_f_out = x"3fe764d4f5d5a2bb" report "accelerator_read_heads F[0] " & to_hstring(dut0_f_out) severity failure;
        dut0_f_count := dut0_f_count + 1;
      end if;

      if dut0_pi_out_p_enable = '1' then
        -- Check PI at output index 0 of DUT0.
        a_accelerator_read_heads_pi_0 : assert dut0_pi_count /= 0 or dut0_pi_out = x"3fe549a766a0678d" report "accelerator_read_heads PI[0] " & to_hstring(dut0_pi_out) severity failure;
        -- Check PI at output index 1 of DUT0.
        a_accelerator_read_heads_pi_1 : assert dut0_pi_count /= 1 or dut0_pi_out = x"3fcf534335ca4bd3" report "accelerator_read_heads PI[1] " & to_hstring(dut0_pi_out) severity failure;
        -- Check PI at output index 2 of DUT0.
        a_accelerator_read_heads_pi_2 : assert dut0_pi_count /= 2 or dut0_pi_out = x"3fb70c3e5f682bf0" report "accelerator_read_heads PI[2] " & to_hstring(dut0_pi_out) severity failure;
        dut0_pi_count := dut0_pi_count + 1;
      end if;

      if dut0_ready = '1' then
        dut0_ready_count := dut0_ready_count + 1;
      end if;

    end loop;

    -- Verify the K event count for DUT0.
    a_accelerator_read_heads_k_count : assert dut0_k_count = 2 report "accelerator_read_heads K count " & integer'image(dut0_k_count) severity failure;
    -- Verify the BETA event count for DUT0.
    a_accelerator_read_heads_beta_count : assert dut0_beta_count = 1 report "accelerator_read_heads BETA count " & integer'image(dut0_beta_count) severity failure;
    -- Verify the F event count for DUT0.
    a_accelerator_read_heads_f_count : assert dut0_f_count = 1 report "accelerator_read_heads F count " & integer'image(dut0_f_count) severity failure;
    -- Verify the PI event count for DUT0.
    a_accelerator_read_heads_pi_count : assert dut0_pi_count = 3 report "accelerator_read_heads PI count " & integer'image(dut0_pi_count) severity failure;
    -- Verify the READY event count for DUT0.
    a_accelerator_read_heads_ready_count : assert dut0_ready_count = 1 report "accelerator_read_heads READY count " & integer'image(dut0_ready_count) severity failure;
    report "PASS accelerator_read_heads_testbench";
    std.env.finish;
    wait;

  end process p_stimulus;

end architecture test;
