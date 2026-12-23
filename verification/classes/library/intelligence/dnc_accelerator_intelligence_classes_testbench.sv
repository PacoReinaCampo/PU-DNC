`timescale 1ns / 1ps

// Compile the DUT, tasks/verilog/library/dnc_accelerator_vectors.sv, tasks/verilog/application/intelligence/dnc_accelerator_intelligence_design.sv,
// classes/library/dnc_accelerator_classes_pkg.sv and classes/application/intelligence/dnc_accelerator_intelligence_classes_design.sv first.
module dnc_accelerator_intelligence_classes_testbench;
  import dnc_accelerator_vectors_pkg::*;
  import dnc_accelerator_intelligence_data_pkg::*;
  import dnc_accelerator_classes_pkg::*;

  // Clock for the driver and monitor.
  bit clk = 0;
  bit finished = 0;
  // Clock the fixture until the test completes.
  initial begin : p_clock
    while (!finished) #5 clk = ~clk;
  end

  // Access the physical bus signals through the virtual interface.
  dnc_accelerator_if u_vif (clk);
  // Route typed transactions to the implementation under test.
  dnc_accelerator_intelligence_classes_design u_binding (u_vif);

  initial begin : p_check_vectors
    // Agents responsible for driving and checking test transactions.
    dnc_driver     driver;
    dnc_monitor    monitor;
    dnc_scoreboard scoreboard;
    vector_t       v;
    driver     = new(u_vif);
    monitor    = new(u_vif);
    scoreboard = new();
    u_vif.reset_dut();
    for (int i = 0; i < COUNT; i++) begin
      v = get_vector(i);
      driver.drive(v);
      scoreboard.compare(v, monitor.observe(v), TOLERANCE);
      u_vif.retire();
    end
    if (scoreboard.checked != COUNT) $fatal(1, "Incomplete scoreboard");
    $display("PASS dnc_accelerator_intelligence_classes %0d vectors", COUNT);
    finished = 1;
  end
endmodule : dnc_accelerator_intelligence_classes_testbench
