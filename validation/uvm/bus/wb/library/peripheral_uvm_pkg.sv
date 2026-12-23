// Group UVM sequence, driver, monitor and comparison types for the simulation.
package peripheral_uvm_pkg;

  import uvm_pkg::*;

  `include "uvm_macros.svh"

  // Configuration database for the virtual peripheral interface.
  typedef uvm_config_db#(virtual peripheral_uvm_if) ubus_vif_config_t;
  // Reference to the interface shared by the UVM components.
  typedef virtual peripheral_uvm_if ubus_vif_t;

  `include "peripheral_uvm_transfer.sv"

  `include "peripheral_uvm_master_monitor.sv"
  `include "peripheral_uvm_master_sequencer.sv"
  `include "peripheral_uvm_master_driver.sv"
  `include "peripheral_uvm_master_agent.sv"

  `include "peripheral_uvm_slave_monitor.sv"
  `include "peripheral_uvm_slave_sequencer.sv"
  `include "peripheral_uvm_slave_driver.sv"
  `include "peripheral_uvm_slave_agent.sv"

  `include "peripheral_uvm_bus_monitor.sv"

  `include "peripheral_uvm_environment.sv"

endpackage : peripheral_uvm_pkg
