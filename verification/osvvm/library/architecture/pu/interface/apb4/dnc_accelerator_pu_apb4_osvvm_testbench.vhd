library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.dnc_accelerator_vectors_pkg.all;
  use work.dnc_accelerator_pu_apb4_data_pkg.all;

-- Drive APB4 test vectors and check the returned data and status before issuing the next request.

entity dnc_accelerator_pu_apb4_osvvm_testbench is
  generic (
    -- Select native coverage collection for the test.
    NATIVE_BINS : boolean := true;
    USE_LSTM    : boolean := false
  );
end entity dnc_accelerator_pu_apb4_osvvm_testbench;

-- Connect the test fixture and check the observed responses.

architecture sim of dnc_accelerator_pu_apb4_osvvm_testbench is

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
  signal covered  : boolean   := false;

begin

  -- Generate clock edges until the test finishes.
  u_clock : entity work.dnc_accelerator_pu_osvvm_clock port map (finished, clk);

  -- Route typed transactions to the implementation under test.
  u_binding : entity work.dnc_accelerator_pu_apb4_osvvm_design
    generic map (USE_LSTM => USE_LSTM)
    port map (clk, rst_n, start, request, ready, actual);

  -- Record coverage for completed requests.
  u_coverage : entity work.dnc_accelerator_pu_coverage
    generic map ("apb4", VECTORS'length, NATIVE_BINS)
    port map (clk, ready, request.op, actual.flag, covered);

  -- Apply the test sequence and check completed transactions.
  p_stimulus : process
  begin

    for cycle in 1 to 3 loop

      wait until falling_edge(clk);

    end loop;

    -- Reject spurious completions during reset.
    a_ready_during_reset : assert ready = '0' report "READY during reset" severity failure;
    rst_n <= '1';
    wait until falling_edge(clk);

    for i in VECTORS'range loop

      transact(clk, start, ready, request, VECTORS(i).request);
      check_sample(i, VECTORS(i).expected, actual, TOLERANCE);
      retire(clk, ready);

    end loop;

    -- Require coverage of every APB4 vector.
    a_incomplete_apb4_coverage : assert covered report "Incomplete apb4 coverage" severity failure;
    report "PASS dnc_accelerator_pu_apb4_osvvm " & integer'image(VECTORS'length) & " vectors";
    finished <= true;
    wait;

  end process p_stimulus;

end architecture sim;
