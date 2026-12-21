library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.dnc_accelerator_vectors.all;
use work.dnc_accelerator_pu_ahb4_data.all;

entity dnc_accelerator_pu_ahb4_osvvm_testbench is
  generic (native_bins : boolean := true; USE_LSTM : boolean := false);
end entity;

architecture sim of dnc_accelerator_pu_ahb4_osvvm_testbench is
  constant vectors : vector_array_t := test_vectors(USE_LSTM);
  signal clk, rst_n, start : std_logic := '0';
  signal ready : std_logic;
  signal request : request_t := idle;
  signal actual : sample_t;
  signal finished, covered : boolean := false;
begin
  clock_i : entity work.dnc_accelerator_pu_osvvm_clock port map (finished, clk);
  binding_i : entity work.dnc_accelerator_pu_ahb4_osvvm_design
    generic map (USE_LSTM => USE_LSTM)
    port map (clk, rst_n, start, request, ready, actual);

  coverage_i : entity work.dnc_accelerator_pu_coverage
    generic map ("ahb4", vectors'length, native_bins)
    port map (clk, ready, request.op, actual.flag, covered);

  stimulus : process
  begin
    for cycle in 1 to 3 loop
      wait until falling_edge(clk);
    end loop;
    assert ready = '0' report "READY during reset" severity failure;
    rst_n <= '1';
    wait until falling_edge(clk);
    for i in vectors'range loop
      transact(clk, start, ready, request, vectors(i).request);
      check_sample(i, vectors(i).expected, actual, tolerance);
      retire(clk, ready);
    end loop;
    assert covered report "Incomplete ahb4 coverage" severity failure;
    report "PASS dnc_accelerator_pu_ahb4_osvvm " & integer'image(vectors'length) & " vectors";
    finished <= true;
    wait;
  end process;
end architecture;
