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
    u_vif.hclk,
    u_vif.hresetn,

    u_vif.hsel,
    u_vif.haddr,
    u_vif.hwdata,
    u_vif.hrdata,
    u_vif.hwrite,
    u_vif.hsize,
    u_vif.hburst,
    u_vif.hprot,
    u_vif.htrans,
    u_vif.hmastlock,
    u_vif.hreadyout,
    u_vif.hready,
    u_vif.hresp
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
    u_vif.hresetn <= 1'b1;
    #50;
    u_vif.hresetn <= 1'b0;
  end

  // Generate Clock
  always begin : p_clock
    #5 u_vif.hclk = ~u_vif.hclk;
  end

  // Set the initial interface values before bus activity.
  initial begin : p_initialize_interface
    u_vif.hclk <= 1'b1;
  end

endmodule : peripheral_uvm_testbench
