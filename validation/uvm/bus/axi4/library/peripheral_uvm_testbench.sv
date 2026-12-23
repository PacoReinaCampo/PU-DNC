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
    // Global Signals
    .aclk   (u_vif.aclk),
    .aresetn(u_vif.aresetn),

    // Write Address Channel
    .awid   (u_vif.awid),
    .awadr  (u_vif.awadr),
    .awlen  (u_vif.awlen),
    .awsize (u_vif.awsize),
    .awburst(u_vif.awburst),
    .awlock (u_vif.awlock),
    .awcache(u_vif.awcache),
    .awprot (u_vif.awprot),
    .awvalid(u_vif.awvalid),
    .awready(u_vif.awready),

    // Write Data Channel
    .wid   (u_vif.wid),
    .wrdata(u_vif.wrdata),
    .wstrb (u_vif.wstrb),
    .wlast (u_vif.wlast),
    .wvalid(u_vif.wvalid),
    .wready(u_vif.wready),

    // Write Response Channel
    .bid   (u_vif.bid),
    .bresp (u_vif.bresp),
    .bvalid(u_vif.bvalid),
    .bready(u_vif.bready),

    // Read Address Channel
    .arid   (u_vif.arid),
    .araddr (u_vif.araddr),
    .arlen  (u_vif.arlen),
    .arsize (u_vif.arsize),
    .arlock (u_vif.arlock),
    .arcache(u_vif.arcache),
    .arprot (u_vif.arprot),
    .arvalid(u_vif.arvalid),
    .arready(u_vif.arready),

    // Read Data Channel
    .rid   (u_vif.rid),
    .rdata (u_vif.rdata),
    .rresp (u_vif.rresp),
    .rlast (u_vif.rlast),
    .rvalid(u_vif.rvalid),
    .rready(u_vif.rready)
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
    u_vif.aresetn <= 1'b0;
    #50;
    u_vif.aresetn <= 1'b1;
  end

  // Generate Clock
  always begin : p_clock
    #5 u_vif.aclk = ~u_vif.aclk;
  end

  // Set the initial interface values before bus activity.
  initial begin : p_initialize_interface
    u_vif.aclk <= 1'b0;
  end

endmodule : peripheral_uvm_testbench
