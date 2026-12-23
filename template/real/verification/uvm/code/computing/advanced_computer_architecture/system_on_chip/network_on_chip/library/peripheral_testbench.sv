// Clock the serial sequence detector and pass its interface to the UVM test.
`include "uvm_macros.svh"
import uvm_pkg::*;

`include "design_if.sv"
`include "peripheral_test.sv"

// Top-level binding for the sequence detector and UVM environment.
module peripheral_tb;
  // Clock declaration
  reg clk;

  // Clock Generation
  always begin : p_generate_clock
    #10 clk = ~clk;
  end

  // Virtual interface
  design_if u_design_if (.clk(clk));

  // DUT instantiation
  fsm u_detector (
    .clk  (clk),
    .rst_n(u_design_if.rst_n),

    .in (u_design_if.in),
    .out(u_design_if.out)
  );

  // Publish the interface before starting the selected UVM test.
  initial begin : p_run_uvm_test
    clk <= 0;

    // Passing the interface handle to lower hierarchy using set method
    uvm_config_db#(virtual design_if)::set(null, "uvm_test_top", "design_if", u_design_if);

    // Calling TestCase
    run_test("peripheral_sample");
  end
endmodule : peripheral_tb
