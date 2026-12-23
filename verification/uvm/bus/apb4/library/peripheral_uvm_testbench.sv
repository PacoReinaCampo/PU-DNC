`define PERIPHERAL_UVM_ADDR_WIDTH 16

`include "peripheral_uvm_pkg.sv"
`include "peripheral_uvm_if.sv"

// Connect the peripheral uvm stimulus source and selected test instances.
module peripheral_uvm_testbench;
  import uvm_pkg::*;
  import peripheral_uvm_pkg::*;
  `include "peripheral_uvm_test_library.sv"

  // SystemVerilog Interface
  peripheral_uvm_if u_vif ();

  // Connect the selected device to the test driver.
  peripheral_design u_dut (
    u_vif.pclk,
    u_vif.presetn,

    u_vif.paddr,
    u_vif.pstrb,
    u_vif.pwrite,
    u_vif.pready,
    u_vif.psel,
    u_vif.pwdata,
    u_vif.prdata,
    u_vif.penable,
    u_vif.pslverr
  );

  // Publish the virtual interface handle to UVM components.
  initial begin : p_configure_interface
    // Passing the interface handle to lower heirarchy using set method
    uvm_config_db#(virtual peripheral_uvm_if)::set(uvm_root::get(), "*", "vif", u_vif);

    // Enable wave dump
    $dumpfile("dump.vcd");
    $dumpvars(0);
  end

  // Calling TestCase
  initial begin : p_run_test
    // Run the test selected by the UVM factory.
    run_test();
  end

  // Generate Reset
  initial begin : p_reset
    u_vif.presetn <= 1'b1;
    #50;
    u_vif.presetn <= 1'b0;
  end

  // Generate Clock
  always begin : p_clock
    #5 u_vif.pclk = ~u_vif.pclk;
  end

  // Set the initial interface values before bus activity.
  initial begin : p_initialize_interface
    u_vif.pclk <= 1'b1;
  end

endmodule : peripheral_uvm_testbench
