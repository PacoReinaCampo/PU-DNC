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

entity accelerator_trainer_differentiation_testbench is
end entity;

architecture test of accelerator_trainer_differentiation_testbench is
  -- Two frames, two columns and a scale of 0.5. Stall after the first sample.
  signal CLK, RST, START, valid : std_logic := '0';
  signal sample_in : dnc_word := (others => '0');
  signal dut0_ready : std_logic;
  signal dut0_y_out_l_enable : std_logic;
  signal dut0_y_out : dnc_word;
  signal dut1_ready : std_logic;
  signal dut1_y_out_l_enable : std_logic;
  signal dut1_y_out : dnc_word;
begin
  CLK <= not CLK after 5 ns;

  dut0 : entity work.accelerator_trainer_matrix_differentiation port map (
    CLK => CLK,
    RST => RST,
    START => START,
    READY => dut0_ready,
    X_IN_T_ENABLE => valid,
    X_IN_I_ENABLE => valid,
    X_IN_L_ENABLE => valid,
    X_OUT_T_ENABLE => open,
    X_OUT_I_ENABLE => open,
    X_OUT_L_ENABLE => open,
    Y_OUT_T_ENABLE => open,
    Y_OUT_I_ENABLE => open,
    Y_OUT_L_ENABLE => dut0_y_out_l_enable,
    SIZE_T_IN => x"2",
    SIZE_R_IN => x"2",
    SIZE_L_IN => x"2",
    LENGTH_IN => x"3fe0000000000000",
    X_IN => sample_in,
    Y_OUT => dut0_y_out
  );

  dut1 : entity work.accelerator_trainer_vector_differentiation port map (
    CLK => CLK,
    RST => RST,
    START => START,
    READY => dut1_ready,
    X_IN_T_ENABLE => valid,
    X_IN_L_ENABLE => valid,
    X_OUT_T_ENABLE => open,
    X_OUT_L_ENABLE => open,
    Y_OUT_T_ENABLE => open,
    Y_OUT_L_ENABLE => dut1_y_out_l_enable,
    SIZE_T_IN => x"2",
    SIZE_L_IN => x"2",
    LENGTH_IN => x"3fe0000000000000",
    X_IN => sample_in,
    Y_OUT => dut1_y_out
  );

  stimulus : process
    variable dut0_y_count : natural := 0;
    variable dut0_ready_count : natural := 0;
    variable dut1_y_count : natural := 0;
    variable dut1_ready_count : natural := 0;
  begin
    wait until falling_edge(CLK);
    wait until falling_edge(CLK);
    RST <= '1';
    START <= '1';
    wait until falling_edge(CLK);
    START <= '0';
    for cycle in 0 to 127 loop
      valid <= '1' when cycle /= 1 and cycle <= 8 else '0';
      case cycle is
        when 0 => sample_in <= x"3ff0000000000000";
        when 2 => sample_in <= x"4000000000000000";
        when 3 => sample_in <= x"4008000000000000";
        when 4 => sample_in <= x"4010000000000000";
        when 5 => sample_in <= x"4014000000000000";
        when 6 => sample_in <= x"4018000000000000";
        when 7 => sample_in <= x"401c000000000000";
        when 8 => sample_in <= x"4020000000000000";
        when others => sample_in <= (others => '0');
      end case;
      wait until falling_edge(CLK);
      if dut0_y_out_l_enable = '1' then
        assert dut0_y_count /= 0 or dut0_y_out = x"0000000000000000" report "accelerator_trainer_matrix_differentiation Y[0] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 1 or dut0_y_out = x"0000000000000000" report "accelerator_trainer_matrix_differentiation Y[1] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 2 or dut0_y_out = x"0000000000000000" report "accelerator_trainer_matrix_differentiation Y[2] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 3 or dut0_y_out = x"0000000000000000" report "accelerator_trainer_matrix_differentiation Y[3] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 4 or dut0_y_out = x"4000000000000000" report "accelerator_trainer_matrix_differentiation Y[4] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 5 or dut0_y_out = x"4000000000000000" report "accelerator_trainer_matrix_differentiation Y[5] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 6 or dut0_y_out = x"4000000000000000" report "accelerator_trainer_matrix_differentiation Y[6] " & to_hstring(dut0_y_out) severity failure;
        assert dut0_y_count /= 7 or dut0_y_out = x"4000000000000000" report "accelerator_trainer_matrix_differentiation Y[7] " & to_hstring(dut0_y_out) severity failure;
        dut0_y_count := dut0_y_count+1;
      end if;
      if dut0_ready = '1' then
        dut0_ready_count := dut0_ready_count+1;
      end if;
      if dut1_y_out_l_enable = '1' then
        assert dut1_y_count /= 0 or dut1_y_out = x"0000000000000000" report "accelerator_trainer_vector_differentiation Y[0] " & to_hstring(dut1_y_out) severity failure;
        assert dut1_y_count /= 1 or dut1_y_out = x"0000000000000000" report "accelerator_trainer_vector_differentiation Y[1] " & to_hstring(dut1_y_out) severity failure;
        assert dut1_y_count /= 2 or dut1_y_out = x"3ff0000000000000" report "accelerator_trainer_vector_differentiation Y[2] " & to_hstring(dut1_y_out) severity failure;
        assert dut1_y_count /= 3 or dut1_y_out = x"3ff0000000000000" report "accelerator_trainer_vector_differentiation Y[3] " & to_hstring(dut1_y_out) severity failure;
        dut1_y_count := dut1_y_count+1;
      end if;
      if dut1_ready = '1' then
        dut1_ready_count := dut1_ready_count+1;
      end if;
    end loop;
    assert dut0_y_count = 8 report "accelerator_trainer_matrix_differentiation Y count " & integer'image(dut0_y_count) severity failure;
    assert dut0_ready_count = 1 report "accelerator_trainer_matrix_differentiation READY count " & integer'image(dut0_ready_count) severity failure;
    assert dut1_y_count = 4 report "accelerator_trainer_vector_differentiation Y count " & integer'image(dut1_y_count) severity failure;
    assert dut1_ready_count = 1 report "accelerator_trainer_vector_differentiation READY count " & integer'image(dut1_ready_count) severity failure;
    report "PASS accelerator_trainer_differentiation_testbench";
    std.env.finish;
    wait;
  end process;
end architecture;
