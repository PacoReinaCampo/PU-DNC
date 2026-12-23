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

-- Check read heads data and completion counts on falling edges after each input transfer.

entity model_read_heads_testbench is
end entity model_read_heads_testbench;

-- Connect the test fixture and check the observed responses.

architecture test of model_read_heads_testbench is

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

  -- Exercise the read head outputs and their enable signals.
  u_read_heads : entity work.model_read_heads port map (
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

    -- Check legacy NTM projections, memory updates and circular addressing.

    variable dut0_k_count     : natural := 0;
    variable dut0_beta_count  : natural := 0;
    variable dut0_f_count     : natural := 0;
    variable dut0_pi_count    : natural := 0;
    variable dut0_ready_count : natural := 0;

    -- Implement the check NTM step of the test.

    procedure check_ntm is

      -- Zero-filled operands for the memory checks.
      constant ZEROS        : vector_buffer := (others => ZERO_DATA);
      constant EMPTY_MATRIX : matrix_buffer := (others => (others => ZERO_DATA));
      constant EMPTY_TENSOR : tensor_buffer := (others => (others => (others => ZERO_DATA)));

      -- Working buffers for the memory and projection checks.
      variable mem        : matrix_buffer := EMPTY_MATRIX;
      variable weights    : matrix_buffer := EMPTY_MATRIX;
      variable shifts     : matrix_buffer := EMPTY_MATRIX;
      variable result     : matrix_buffer := EMPTY_MATRIX;
      variable coeff      : tensor_buffer := EMPTY_TENSOR;
      variable vec        : vector_buffer := ZEROS;
      variable output_vec : vector_buffer := ZEROS;
      variable full_d     : ntm_d_buffer  := (others => (others => (others => ZERO_DATA)));
      variable full_v     : ntm_v_buffer  := (others => (others => ZERO_DATA));

    begin

      mem(0, 0)     := TWO_DATA;
      weights(0, 0) := ONE_DATA;
      vec(0)        := x"3fe0000000000000";
      result        := function_model_erasing(x"1", x"2", x"1", mem, vec, weights);
      -- Check the reference value for erase.
      a_ntm_erase : assert result(0, 0) = ONE_DATA report "NTM erase" severity failure;
      result := function_model_writing(x"1", x"2", x"1", result, vec, weights);
      result := function_model_reading(x"1", x"2", x"1", weights, result);
      -- Check the reference value for read after write.
      a_ntm_read_after_write : assert result(0, 0) = x"3ff8000000000000" report "NTM read after write" severity failure;
      shifts(0, 1) := ONE_DATA;
      result       := function_model_addressing(x"1", x"2", x"1", EMPTY_MATRIX, vec, ZEROS, shifts, vec, mem, weights);
      -- Check the reference value for circular shift.
      a_ntm_circular_shift : assert result(0, 0) = ZERO_DATA and result(0, 1) = ONE_DATA report "NTM circular shift" severity failure;
      output_vec := function_model_interface_vector(x"1", x"1", mem, vec);
      -- Check the reference value for vector projection.
      a_ntm_vector_projection : assert output_vec(0) = ONE_DATA report "NTM vector projection" severity failure;
      coeff(0, 0, 0) := TWO_DATA;
      result         := function_model_interface_matrix(x"1", x"1", x"1", coeff, vec);
      -- Check the reference value for matrix projection.
      a_ntm_matrix_projection : assert result(0, 0) = ONE_DATA report "NTM matrix projection" severity failure;
      output_vec := function_model_top(x"2", x"1", x"1", x"2", x"1", x"1", x"1", EMPTY_MATRIX, EMPTY_TENSOR,
                                       EMPTY_MATRIX, EMPTY_MATRIX, EMPTY_TENSOR, ZEROS, ZEROS, coeff, mem);
      -- Check the reference value for top.
      a_ntm_top : assert output_vec(0) = ONE_DATA report "NTM top" severity failure;
      full_d(0, 0, 10) := ONE_DATA;
      output_vec       := function_model_top_extended(x"2", x"1", x"1", x"4", x"4", x"1", x"1", EMPTY_MATRIX, EMPTY_TENSOR,
                                                      EMPTY_MATRIX, full_v, full_d, ZEROS, ZEROS, coeff, weights);
      -- Check the reference value for extended projection.
      a_ntm_extended_projection : assert output_vec(0) = logistic(vec(0)) report "NTM extended projection" severity failure;

    end procedure;

  begin

    check_ntm;
    -- Exercise a boundary case in floating-point addition.
    a_fp_add_boundary : assert fp_add(x"3ff0000000000000", x"3ca0000000000000") = x"3ff0000000000000" report "fp_add boundary" severity failure;
    -- Exercise a boundary case in floating-point addition.
    a_fp_add_boundary_case_2 : assert fp_add(x"3ff0000000000001", x"3ca0000000000000") = x"3ff0000000000002" report "fp_add boundary" severity failure;
    -- Exercise a boundary case in floating-point multiplication.
    a_fp_mul_boundary : assert fp_mul(x"0000000000000001", x"3ff0000000000000") = x"0000000000000000" report "fp_mul boundary" severity failure;
    -- Exercise a boundary case in floating-point division.
    a_fp_div_boundary : assert fp_div(x"3ff0000000000000", x"0000000000000000") = x"0000000000000000" report "fp_div boundary" severity failure;
    -- Exercise a boundary case in floating-point addition.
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
        -- Check K at output position 0.
        a_model_read_heads_k_0 : assert dut0_k_count /= 0 or dut0_k_out = x"3ff0000000000000" report "model_read_heads K[0] " & to_hstring(dut0_k_out) severity failure;
        -- Check K at output position 1.
        a_model_read_heads_k_1 : assert dut0_k_count /= 1 or dut0_k_out = x"bff0000000000000" report "model_read_heads K[1] " & to_hstring(dut0_k_out) severity failure;
        dut0_k_count := dut0_k_count + 1;
      end if;

      if dut0_beta_out_enable = '1' then
        -- Check BETA at output position 0.
        a_model_read_heads_beta_0 : assert dut0_beta_count /= 0 or dut0_beta_out = x"3ffb17217f7d1cf8" report "model_read_heads BETA[0] " & to_hstring(dut0_beta_out) severity failure;
        dut0_beta_count := dut0_beta_count + 1;
      end if;

      if dut0_f_out_enable = '1' then
        -- Check F at output position 0.
        a_model_read_heads_f_0 : assert dut0_f_count /= 0 or dut0_f_out = x"3fe764d4f5d5a2bb" report "model_read_heads F[0] " & to_hstring(dut0_f_out) severity failure;
        dut0_f_count := dut0_f_count + 1;
      end if;

      if dut0_pi_out_p_enable = '1' then
        -- Check PI at output position 0.
        a_model_read_heads_pi_0 : assert dut0_pi_count /= 0 or dut0_pi_out = x"3fe549a766a0678d" report "model_read_heads PI[0] " & to_hstring(dut0_pi_out) severity failure;
        -- Check PI at output position 1.
        a_model_read_heads_pi_1 : assert dut0_pi_count /= 1 or dut0_pi_out = x"3fcf534335ca4bd3" report "model_read_heads PI[1] " & to_hstring(dut0_pi_out) severity failure;
        -- Check PI at output position 2.
        a_model_read_heads_pi_2 : assert dut0_pi_count /= 2 or dut0_pi_out = x"3fb70c3e5f682bf0" report "model_read_heads PI[2] " & to_hstring(dut0_pi_out) severity failure;
        dut0_pi_count := dut0_pi_count + 1;
      end if;

      if dut0_ready = '1' then
        dut0_ready_count := dut0_ready_count + 1;
      end if;

    end loop;

    -- Count returned K elements.
    a_model_read_heads_k_count : assert dut0_k_count = 2 report "model_read_heads K count " & integer'image(dut0_k_count) severity failure;
    -- Count returned BETA elements.
    a_model_read_heads_beta_count : assert dut0_beta_count = 1 report "model_read_heads BETA count " & integer'image(dut0_beta_count) severity failure;
    -- Count returned F elements.
    a_model_read_heads_f_count : assert dut0_f_count = 1 report "model_read_heads F count " & integer'image(dut0_f_count) severity failure;
    -- Count returned PI elements.
    a_model_read_heads_pi_count : assert dut0_pi_count = 3 report "model_read_heads PI count " & integer'image(dut0_pi_count) severity failure;
    -- Count returned READY elements.
    a_model_read_heads_ready_count : assert dut0_ready_count = 1 report "model_read_heads READY count " & integer'image(dut0_ready_count) severity failure;
    report "PASS model_read_heads_testbench";
    std.env.finish;
    wait;

  end process p_stimulus;

end architecture test;
