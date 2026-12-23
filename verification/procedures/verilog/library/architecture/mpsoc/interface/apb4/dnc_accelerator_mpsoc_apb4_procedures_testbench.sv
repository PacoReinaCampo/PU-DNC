`timescale 1ns / 1ps

// Run the APB4 test sequence and check completed transfers against the reference vectors.
module dnc_accelerator_mpsoc_apb4_procedures_testbench;
`ifdef DNC_DUMP
  // Record the test hierarchy for waveform inspection.
  initial begin : p_dump_waveforms
    $dumpfile("system.vcd");
    $dumpvars(0, dnc_accelerator_mpsoc_apb4_procedures_testbench);
  end
`endif
  import dnc_accelerator_vectors_pkg::*;
  import dnc_accelerator_mpsoc_apb4_data_pkg::*;

  // Clock for the driver and monitor.
  wire clk;
  // Stop the clock once all responses have been checked.
  bit  finished = 0;
  // Generate clock edges until the test finishes.
  dnc_accelerator_mpsoc_procedures_clock u_clock (
    finished,
    clk
  );

  // Access the physical bus signals through the virtual interface.
  dnc_accelerator_if u_vif (clk);
  // Connect the transaction driver to the shared test fixture.
  dnc_accelerator_mpsoc_apb4_design u_fixture (
    .clk   (clk),
    .rst_n (u_vif.rst_n),
    .start (u_vif.start),
    .op    (u_vif.op),
    .a     (u_vif.a),
    .b     (u_vif.b),
    .ready (u_vif.ready),
    .result(u_vif.result),
    .flag  (u_vif.flag)
  );

  // Reset the interface and check the response to each request.
  task automatic run_vectors();
    // Current vector or sample used by this test.
    vector_t v;
    u_vif.reset_dut();
    for (int i = 0; i < COUNT; i++) begin
      v = get_vector(i);
      u_vif.present(v);
      check_sample(i, v, u_vif.snapshot(), TOLERANCE);
      u_vif.retire();
    end
  endtask

  // Reset the interface and check the response to each request.
  initial begin : p_check_vectors
    // Reset the interface and check the response to each request.
    run_vectors();
    $display("PASS dnc_accelerator_mpsoc_apb4_procedures %0d vectors", COUNT);
    finished = 1;
  end
endmodule : dnc_accelerator_mpsoc_apb4_procedures_testbench
