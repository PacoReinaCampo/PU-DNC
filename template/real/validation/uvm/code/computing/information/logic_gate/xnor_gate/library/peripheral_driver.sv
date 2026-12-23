// Drive one serial input bit through the clocking block for each sequence item.
class peripheral_driver extends uvm_driver #(peripheral_sequence_item);
  // Utility declaration
  `uvm_component_utils(peripheral_driver)

  // Virtual Interface
  virtual design_if vif;

  // Constructor
  function new(input string name = "peripheral_driver",  // Instance name in the UVM hierarchy.
               input uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(  /* Acquire the detector interface. */ uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual design_if)::get(this, "", "design_if", vif)) begin
      `uvm_fatal("DRIVER", "Could not get vif")
    end
  endfunction

  // Run phase
  virtual task run_phase(uvm_phase phase);
    super.run_phase(phase);

    forever begin
      // Sequence Item method instantiation
      peripheral_sequence_item request;

      `uvm_info("DRIVER", $sformatf("Wait for item from sequencer"), UVM_HIGH)
      seq_item_port.get_next_item(request);
      drive_item(request);
      seq_item_port.item_done();
    end
  endtask

  virtual task drive_item(peripheral_sequence_item request);
    @(vif.cb);
    vif.cb.in <= request.in;
  endtask
endclass : peripheral_driver
