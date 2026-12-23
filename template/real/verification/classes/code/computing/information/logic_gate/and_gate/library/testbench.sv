// Clock the switch and run randomized transactions after releasing the synchronous active-low reset.
`include "switch_if.sv"
`include "test.sv"

// Connect the switch interface, test object and device under test.
module switch_tb;
  // Simulation clock and test object used during startup.
  reg  clk;
  test switch_test;  // Test environment handle.

  // Keep the clock as a single delayed assignment to preserve seeded XSim transactions.
  always #10 clk = ~clk;
  // Share the same clock with driver and monitor.
  switch_if u_switch_if (.clk(clk));

  // Connect both output channels to the sampling interface.
  switch u_switch (
    .clk   (clk),
    .rst_n (u_switch_if.rst_n),
    .addr  (u_switch_if.addr),
    .data  (u_switch_if.data),
    .vld   (u_switch_if.vld),
    .addr_a(u_switch_if.addr_a),
    .data_a(u_switch_if.data_a),
    .addr_b(u_switch_if.addr_b),
    .data_b(u_switch_if.data_b)
  );

  // Release reset after one period and run the test until the drain delay expires.
  initial begin : p_run_switch_test
    {clk, u_switch_if.rst_n} <= 0;

    // Apply reset and start stimulus
    #20 u_switch_if.rst_n <= 1;
    switch_test                = new;
    switch_test.switch_env.vif = u_switch_if;
    switch_test.run();

    // Because multiple components and clock are running
    // in the background, we need to call $finish explicitly
    #50 $finish;
  end

  // System tasks to dump VCD waveform file
  initial begin : p_dump_waveforms
    $dumpvars;
    $dumpfile("dump.vcd");
  end
endmodule : switch_tb
