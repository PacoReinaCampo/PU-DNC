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
use work.model_dnc_core_vhdl_pkg.all;
use work.model_arithmetic_vhdl_pkg.all;
use work.model_ntm_core_vhdl_pkg.all;

entity model_read_heads_testbench is
end entity;

architecture test of model_read_heads_testbench is
  -- Modes, free gate, strength and keys in RHO order.
  signal CLK, RST, START, valid : std_logic := '0';
  signal sample_in : dnc_word := (others => '0');
  signal dut0_ready : std_logic;
  signal dut0_k_out_k_enable : std_logic;
  signal dut0_beta_out_enable : std_logic;
  signal dut0_f_out_enable : std_logic;
  signal dut0_pi_out_p_enable : std_logic;
  signal dut0_k_out : dnc_word;
  signal dut0_beta_out : dnc_word;
  signal dut0_f_out : dnc_word;
  signal dut0_pi_out : dnc_word;
begin
  CLK <= not CLK after 5 ns;

  dut0 : entity work.model_read_heads port map (
    CLK => CLK,
    RST => RST,
    START => START,
    READY => dut0_ready,
    RHO_IN_I_ENABLE => valid,
    RHO_IN_M_ENABLE => valid,
    RHO_OUT_I_ENABLE => open,
    RHO_OUT_M_ENABLE => open,
    K_OUT_I_ENABLE => open,
    K_OUT_K_ENABLE => dut0_k_out_k_enable,
    BETA_OUT_ENABLE => dut0_beta_out_enable,
    F_OUT_ENABLE => dut0_f_out_enable,
    PI_OUT_I_ENABLE => open,
    PI_OUT_P_ENABLE => dut0_pi_out_p_enable,
    SIZE_M_IN => x"7",
    SIZE_R_IN => x"1",
    SIZE_W_IN => x"2",
    RHO_IN => sample_in,
    K_OUT => dut0_k_out,
    BETA_OUT => dut0_beta_out,
    F_OUT => dut0_f_out,
    PI_OUT => dut0_pi_out
  );

  stimulus : process
    -- Check legacy NTM projections, memory updates and circular addressing.
    procedure check_ntm is
      constant zeros : vector_buffer := (others => ZERO_DATA);
      constant empty_matrix : matrix_buffer := (others => (others => ZERO_DATA));
      constant empty_tensor : tensor_buffer := (others => (others => (others => ZERO_DATA)));
      variable mem, weights, shifts, result : matrix_buffer := empty_matrix;
      variable coeff : tensor_buffer := empty_tensor;
      variable vec, output_vec : vector_buffer := zeros;
      variable full_d : ntm_d_buffer := (others => (others => (others => ZERO_DATA)));
      variable full_v : ntm_v_buffer := (others => (others => ZERO_DATA));
    begin
      mem(0, 0) := TWO_DATA;
      weights(0, 0) := ONE_DATA;
      vec(0) := x"3fe0000000000000";
      result := function_model_erasing(x"1", x"2", x"1", mem, vec, weights);
      assert result(0, 0) = ONE_DATA report "NTM erase" severity failure;
      result := function_model_writing(x"1", x"2", x"1", result, vec, weights);
      result := function_model_reading(x"1", x"2", x"1", weights, result);
      assert result(0, 0) = x"3ff8000000000000" report "NTM read after write" severity failure;
      shifts(0, 1) := ONE_DATA;
      result := function_model_addressing(x"1", x"2", x"1", empty_matrix, vec, zeros, shifts, vec, mem, weights);
      assert result(0, 0) = ZERO_DATA and result(0, 1) = ONE_DATA report "NTM circular shift" severity failure;
      output_vec := function_model_interface_vector(x"1", x"1", mem, vec);
      assert output_vec(0) = ONE_DATA report "NTM vector projection" severity failure;
      coeff(0, 0, 0) := TWO_DATA;
      result := function_model_interface_matrix(x"1", x"1", x"1", coeff, vec);
      assert result(0, 0) = ONE_DATA report "NTM matrix projection" severity failure;
      output_vec := function_model_top(x"2", x"1", x"1", x"2", x"1", x"1", x"1", empty_matrix, empty_tensor,
                                      empty_matrix, empty_matrix, empty_tensor, zeros, zeros, coeff, mem);
      assert output_vec(0) = ONE_DATA report "NTM top" severity failure;
      full_d(0, 0, 10) := ONE_DATA;
      output_vec := function_model_top_extended(x"2", x"1", x"1", x"4", x"4", x"1", x"1", empty_matrix, empty_tensor,
                                               empty_matrix, full_v, full_d, zeros, zeros, coeff, weights);
      assert output_vec(0) = logistic(vec(0)) report "NTM extended projection" severity failure;
    end procedure;

    variable dut0_k_count : natural := 0;
    variable dut0_beta_count : natural := 0;
    variable dut0_f_count : natural := 0;
    variable dut0_pi_count : natural := 0;
    variable dut0_ready_count : natural := 0;
  begin
    check_ntm;
    assert fp_add(x"3ff0000000000000", x"3ca0000000000000") = x"3ff0000000000000" report "fp_add boundary" severity failure;
    assert fp_add(x"3ff0000000000001", x"3ca0000000000000") = x"3ff0000000000002" report "fp_add boundary" severity failure;
    assert fp_mul(x"0000000000000001", x"3ff0000000000000") = x"0000000000000000" report "fp_mul boundary" severity failure;
    assert fp_div(x"3ff0000000000000", x"0000000000000000") = x"0000000000000000" report "fp_div boundary" severity failure;
    assert fp_add(x"7fefffffffffffff", x"7fefffffffffffff") = x"7fefffffffffffff" report "fp_add boundary" severity failure;
    wait until falling_edge(CLK);
    wait until falling_edge(CLK);
    RST <= '1';
    START <= '1';
    wait until falling_edge(CLK);
    START <= '0';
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
      wait until falling_edge(CLK);
      if dut0_k_out_k_enable = '1' then
        assert dut0_k_count /= 0 or dut0_k_out = x"3ff0000000000000" report "model_read_heads K[0] " & to_hstring(dut0_k_out) severity failure;
        assert dut0_k_count /= 1 or dut0_k_out = x"bff0000000000000" report "model_read_heads K[1] " & to_hstring(dut0_k_out) severity failure;
        dut0_k_count := dut0_k_count+1;
      end if;
      if dut0_beta_out_enable = '1' then
        assert dut0_beta_count /= 0 or dut0_beta_out = x"3ffb17217f7d1cf8" report "model_read_heads BETA[0] " & to_hstring(dut0_beta_out) severity failure;
        dut0_beta_count := dut0_beta_count+1;
      end if;
      if dut0_f_out_enable = '1' then
        assert dut0_f_count /= 0 or dut0_f_out = x"3fe764d4f5d5a2bb" report "model_read_heads F[0] " & to_hstring(dut0_f_out) severity failure;
        dut0_f_count := dut0_f_count+1;
      end if;
      if dut0_pi_out_p_enable = '1' then
        assert dut0_pi_count /= 0 or dut0_pi_out = x"3fe549a766a0678d" report "model_read_heads PI[0] " & to_hstring(dut0_pi_out) severity failure;
        assert dut0_pi_count /= 1 or dut0_pi_out = x"3fcf534335ca4bd3" report "model_read_heads PI[1] " & to_hstring(dut0_pi_out) severity failure;
        assert dut0_pi_count /= 2 or dut0_pi_out = x"3fb70c3e5f682bf0" report "model_read_heads PI[2] " & to_hstring(dut0_pi_out) severity failure;
        dut0_pi_count := dut0_pi_count+1;
      end if;
      if dut0_ready = '1' then
        dut0_ready_count := dut0_ready_count+1;
      end if;
    end loop;
    assert dut0_k_count = 2 report "model_read_heads K count " & integer'image(dut0_k_count) severity failure;
    assert dut0_beta_count = 1 report "model_read_heads BETA count " & integer'image(dut0_beta_count) severity failure;
    assert dut0_f_count = 1 report "model_read_heads F count " & integer'image(dut0_f_count) severity failure;
    assert dut0_pi_count = 3 report "model_read_heads PI count " & integer'image(dut0_pi_count) severity failure;
    assert dut0_ready_count = 1 report "model_read_heads READY count " & integer'image(dut0_ready_count) severity failure;
    report "PASS model_read_heads_testbench";
    std.env.finish;
    wait;
  end process;
end architecture;
