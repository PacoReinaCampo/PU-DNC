-- Compile the DUT, procedures/vhdl/library/dnc_accelerator_vectors.vhd,
-- procedures/vhdl/application/intelligence/dnc_accelerator_intelligence_design.vhd,
-- osvvm/library/dnc_accelerator_coverage_pkg.vhd
-- and osvvm/application/intelligence/dnc_accelerator_intelligence_osvvm_design.vhd first.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.dnc_accelerator_vectors_pkg.all;
  use work.dnc_accelerator_intelligence_data_pkg.all;

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.dnc_accelerator_coverage_pkg.all;

-- Drive test vectors and check the returned data and status before issuing the next request.

entity dnc_accelerator_intelligence_osvvm_testbench is
  generic (
    -- Select the controller variant for this test.
    USE_LSTM : boolean := false
  );
end entity dnc_accelerator_intelligence_osvvm_testbench;

-- Connect the test fixture and check the observed responses.

architecture sim of dnc_accelerator_intelligence_osvvm_testbench is

  -- Requests and expected responses in execution order.
  constant VECTORS : vector_array_t := test_vectors(USE_LSTM);

  -- Clock, reset and control signals for the transaction driver.
  signal clk      : std_logic := '0';
  signal rst_n    : std_logic := '0';
  signal start    : std_logic := '0';
  signal ready    : std_logic;
  signal request  : request_t := IDLE;
  signal actual   : sample_t;
  signal finished : boolean   := false;

begin

  clk <= not clk after 5 ns when not finished else '0';

  -- Route typed transactions to the implementation under test.
  u_binding : entity work.dnc_accelerator_intelligence_osvvm_design
    generic map (USE_LSTM => USE_LSTM)
    port map (clk, rst_n, start, request, ready, actual);

  -- Apply the test sequence and check completed transactions.
  p_stimulus : process

    -- Coverage identifiers for this test run.
    variable coverage   : CoverageIDType;
    variable functional : CoverageIDType;

  begin

    for cycle in 1 to 3 loop

      wait until falling_edge(clk);

    end loop;

    -- Reject spurious completions during reset.
    a_ready_during_reset : assert ready = '0' report "READY during reset" severity failure;
    rst_n      <= '1';
    wait until falling_edge(clk);
    coverage   := create_coverage("dnc_accelerator_intelligence", VECTORS'length);
    functional := create_cross("intelligence_input_signs");

    for i in VECTORS'range loop

      transact(clk, start, ready, request, VECTORS(i).request);
      check_sample(i, VECTORS(i).expected, actual, TOLERANCE);
      ICover(coverage, i);
      sample_cross(functional, request.a(63), request.b(63));
      retire(clk, ready);

    end loop;

    -- Require all enabled combinations to have been sampled.
    a_incomplete_functional_cross : assert IsCovered(functional) report "Incomplete functional cross" severity failure;
    -- Require coverage of every intelligence vector.
    a_incomplete_intelligence_coverage : assert IsCovered(coverage) report "Incomplete intelligence coverage" severity failure;
    report "PASS dnc_accelerator_intelligence_osvvm " & integer'image(VECTORS'length) & " vectors";
    finished <= true;
    wait;

  end process p_stimulus;

end architecture sim;
