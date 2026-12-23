`timescale 1ns / 1ps

// Run the AXI4 test sequence and check completed transfers against the reference vectors.
module dnc_accelerator_mpsoc_axi4_classes_testbench;
  import dnc_accelerator_vectors_pkg::*;
  import dnc_accelerator_mpsoc_axi4_data_pkg::*;
  import dnc_accelerator_classes_pkg::*;

  // Clock for the driver and monitor.
  wire clk;
  // Stop the clock once all responses have been checked.
  bit  finished = 0;
  // Generate clock edges until the test finishes.
  dnc_accelerator_mpsoc_classes_clock u_clock (
    finished,
    clk
  );

  // Access the physical bus signals through the virtual interface.
  dnc_accelerator_if u_vif (clk);
  // Route typed transactions to the implementation under test.
  dnc_accelerator_mpsoc_axi4_classes_design u_binding (u_vif);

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
    $display("PASS dnc_accelerator_mpsoc_axi4_classes %0d vectors", COUNT);
    finished = 1;
  end
endmodule : dnc_accelerator_mpsoc_axi4_classes_testbench
