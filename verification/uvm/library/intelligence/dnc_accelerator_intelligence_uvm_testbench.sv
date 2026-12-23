`timescale 1ns / 1ps

// Compile the DUT, tasks/verilog/library/dnc_accelerator_vectors.sv, tasks/verilog/application/intelligence/dnc_accelerator_intelligence_design.sv,
// uvm/library/dnc_accelerator_uvm_pkg.sv and uvm/application/intelligence/dnc_accelerator_intelligence_uvm_design.sv first.
module dnc_accelerator_intelligence_uvm_testbench;
  import dnc_accelerator_vectors_pkg::*;
  import dnc_accelerator_intelligence_data_pkg::*;
  import uvm_pkg::*;
  import dnc_accelerator_uvm_pkg::*;

  // Clock for the driver and monitor.
  bit clk = 0;
  // Clock the fixture until the test completes.
  always begin : p_clock
    #5 clk = ~clk;
  end
  // Access the physical bus signals through the virtual interface.
  dnc_accelerator_if u_vif (clk);
  // Route typed transactions to the implementation under test.
  dnc_accelerator_intelligence_uvm_design u_binding (u_vif);

  initial begin : p_run_test
    // Sequence controlling the order of generated items.
    dnc_sequence seq;
    seq           = new("seq");
    seq.tolerance = TOLERANCE;
    for (int i = 0; i < COUNT; i++) seq.vectors.push_back(get_vector(i));
    uvm_config_db#(virtual dnc_accelerator_if)::set(null, "uvm_test_top", "vif", u_vif);
    uvm_config_db#(dnc_sequence)::set(null, "uvm_test_top", "seq", seq);
    run_test("dnc_accelerator_test");
  end
endmodule : dnc_accelerator_intelligence_uvm_testbench
