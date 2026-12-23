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

-- Check trainer fnn data and completion counts on falling edges after each input transfer.

entity accelerator_trainer_fnn_testbench is
end entity accelerator_trainer_fnn_testbench;

-- Connect the test fixture and check the observed responses.

architecture test of accelerator_trainer_fnn_testbench is

  -- Unit dimensions. H and S ramp from 1 to 3, gate inputs are 0.5. dU uses H(t-1).
  signal clk                 : std_logic := '0';
  signal rst                 : std_logic := '0';
  signal start               : std_logic := '0';
  signal valid               : std_logic := '0';
  signal sample_in           : dnc_word  := (others => '0');
  signal dut0_ready          : std_logic;
  signal dut0_w_out_x_enable : std_logic;
  signal dut0_k_out_k_enable : std_logic;
  signal dut0_d_out_m_enable : std_logic;
  signal dut0_u_out_p_enable : std_logic;
  signal dut0_v_out_s_enable : std_logic;
  signal dut0_b_out_l_enable : std_logic;
  signal dut0_w_out          : dnc_word;
  signal dut0_d_out          : dnc_word;
  signal dut0_k_out          : dnc_word;
  signal dut0_u_out          : dnc_word;
  signal dut0_v_out          : dnc_word;
  signal dut0_b_out          : dnc_word;

begin

  clk <= not clk after 5 ns;

  -- Connect the trainer to the test signals.
  u_trainer : entity work.accelerator_trainer port map (
      clk              => clk,
      rst              => rst,
      start            => start,
      READY            => dut0_ready,
      X_IN_T_ENABLE    => valid,
      X_IN_X_ENABLE    => valid,
      X_OUT_T_ENABLE   => open,
      X_OUT_X_ENABLE   => open,
      R_IN_T_ENABLE    => valid,
      R_IN_I_ENABLE    => valid,
      R_IN_K_ENABLE    => valid,
      R_OUT_T_ENABLE   => open,
      R_OUT_I_ENABLE   => open,
      R_OUT_K_ENABLE   => open,
      RHO_IN_T_ENABLE  => valid,
      RHO_IN_I_ENABLE  => valid,
      RHO_IN_M_ENABLE  => valid,
      RHO_OUT_T_ENABLE => open,
      RHO_OUT_I_ENABLE => open,
      RHO_OUT_M_ENABLE => open,
      XI_IN_T_ENABLE   => valid,
      XI_IN_S_ENABLE   => valid,
      XI_OUT_T_ENABLE  => open,
      XI_OUT_S_ENABLE  => open,
      H_IN_T_ENABLE    => valid,
      H_IN_L_ENABLE    => valid,
      H_OUT_T_ENABLE   => open,
      H_OUT_L_ENABLE   => open,
      W_OUT_L_ENABLE   => open,
      W_OUT_X_ENABLE   => dut0_w_out_x_enable,
      K_OUT_L_ENABLE   => open,
      K_OUT_I_ENABLE   => open,
      K_OUT_K_ENABLE   => dut0_k_out_k_enable,
      D_OUT_L_ENABLE   => open,
      D_OUT_I_ENABLE   => open,
      D_OUT_M_ENABLE   => dut0_d_out_m_enable,
      U_OUT_L_ENABLE   => open,
      U_OUT_P_ENABLE   => dut0_u_out_p_enable,
      V_OUT_L_ENABLE   => open,
      V_OUT_S_ENABLE   => dut0_v_out_s_enable,
      B_OUT_L_ENABLE   => dut0_b_out_l_enable,
      SIZE_T_IN        => x"3",
      SIZE_X_IN        => x"1",
      SIZE_W_IN        => x"1",
      SIZE_L_IN        => x"1",
      SIZE_R_IN        => x"1",
      SIZE_S_IN        => x"1",
      SIZE_M_IN        => x"1",
      X_IN             => x"4000000000000000",
      R_IN             => x"4008000000000000",
      RHO_IN           => x"4010000000000000",
      XI_IN            => x"4014000000000000",
      H_IN             => sample_in,
      W_OUT            => dut0_w_out,
      D_OUT            => dut0_d_out,
      K_OUT            => dut0_k_out,
      U_OUT            => dut0_u_out,
      V_OUT            => dut0_v_out,
      B_OUT            => dut0_b_out
    );

  -- Apply the test sequence and check completed transactions.
  p_stimulus : process

    -- Count observed events for DUT0.
    variable dut0_w_count     : natural := 0;
    variable dut0_k_count     : natural := 0;
    variable dut0_d_count     : natural := 0;
    variable dut0_v_count     : natural := 0;
    variable dut0_b_count     : natural := 0;
    variable dut0_u_count     : natural := 0;
    variable dut0_ready_count : natural := 0;

  begin

    wait until falling_edge(clk);
    wait until falling_edge(clk);
    rst   <= '1';
    start <= '1';
    wait until falling_edge(clk);
    start <= '0';

    for cycle in 0 to 127 loop

      valid <= '1' when cycle /= 1 and cycle <= 3 else '0';

      case cycle is

        when 0 => sample_in <= x"3ff0000000000000";

        when 2 => sample_in <= x"4000000000000000";

        when 3 => sample_in <= x"4008000000000000";

        when others => sample_in <= (others => '0');

      end case;

      wait until falling_edge(clk);

      if dut0_w_out_x_enable = '1' then
        -- Check W at output index 0 of DUT0.
        a_accelerator_trainer_w_0 : assert dut0_w_count /= 0 or dut0_w_out = x"4010000000000000" report "accelerator_trainer W[0] " & to_hstring(dut0_w_out) severity failure;
        dut0_w_count := dut0_w_count + 1;
      end if;

      if dut0_k_out_k_enable = '1' then
        -- Check K at output index 0 of DUT0.
        a_accelerator_trainer_k_0 : assert dut0_k_count /= 0 or dut0_k_out = x"4018000000000000" report "accelerator_trainer K[0] " & to_hstring(dut0_k_out) severity failure;
        dut0_k_count := dut0_k_count + 1;
      end if;

      if dut0_d_out_m_enable = '1' then
        -- Check D at output index 0 of DUT0.
        a_accelerator_trainer_d_0 : assert dut0_d_count /= 0 or dut0_d_out = x"4020000000000000" report "accelerator_trainer D[0] " & to_hstring(dut0_d_out) severity failure;
        dut0_d_count := dut0_d_count + 1;
      end if;

      if dut0_v_out_s_enable = '1' then
        -- Check V at output index 0 of DUT0.
        a_accelerator_trainer_v_0 : assert dut0_v_count /= 0 or dut0_v_out = x"4024000000000000" report "accelerator_trainer V[0] " & to_hstring(dut0_v_out) severity failure;
        dut0_v_count := dut0_v_count + 1;
      end if;

      if dut0_b_out_l_enable = '1' then
        -- Check B at output index 0 of DUT0.
        a_accelerator_trainer_b_0 : assert dut0_b_count /= 0 or dut0_b_out = x"4000000000000000" report "accelerator_trainer B[0] " & to_hstring(dut0_b_out) severity failure;
        dut0_b_count := dut0_b_count + 1;
      end if;

      if dut0_u_out_p_enable = '1' then
        -- Check U at output index 0 of DUT0.
        a_accelerator_trainer_u_0 : assert dut0_u_count /= 0 or dut0_u_out = x"4008000000000000" report "accelerator_trainer U[0] " & to_hstring(dut0_u_out) severity failure;
        dut0_u_count := dut0_u_count + 1;
      end if;

      if dut0_ready = '1' then
        dut0_ready_count := dut0_ready_count + 1;
      end if;

    end loop;

    -- Verify the W event count for DUT0.
    a_accelerator_trainer_w_count : assert dut0_w_count = 1 report "accelerator_trainer W count " & integer'image(dut0_w_count) severity failure;
    -- Verify the K event count for DUT0.
    a_accelerator_trainer_k_count : assert dut0_k_count = 1 report "accelerator_trainer K count " & integer'image(dut0_k_count) severity failure;
    -- Verify the D event count for DUT0.
    a_accelerator_trainer_d_count : assert dut0_d_count = 1 report "accelerator_trainer D count " & integer'image(dut0_d_count) severity failure;
    -- Verify the V event count for DUT0.
    a_accelerator_trainer_v_count : assert dut0_v_count = 1 report "accelerator_trainer V count " & integer'image(dut0_v_count) severity failure;
    -- Verify the B event count for DUT0.
    a_accelerator_trainer_b_count : assert dut0_b_count = 1 report "accelerator_trainer B count " & integer'image(dut0_b_count) severity failure;
    -- Verify the U event count for DUT0.
    a_accelerator_trainer_u_count : assert dut0_u_count = 1 report "accelerator_trainer U count " & integer'image(dut0_u_count) severity failure;
    -- Verify the READY event count for DUT0.
    a_accelerator_trainer_ready_count : assert dut0_ready_count = 1 report "accelerator_trainer READY count " & integer'image(dut0_ready_count) severity failure;
    report "PASS accelerator_trainer_fnn_testbench";
    std.env.finish;
    wait;

  end process p_stimulus;

end architecture test;
