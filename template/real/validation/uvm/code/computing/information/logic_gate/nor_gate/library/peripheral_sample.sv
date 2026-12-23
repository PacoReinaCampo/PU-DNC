// Select the 1011 pattern and constrain this test to 300 through 500 sequence items.
class peripheral_sample extends peripheral_test;
  // Utility declaration
  `uvm_component_utils(peripheral_sample)

  // Constructor
  function new(input string name = "peripheral_sample",  // Instance name in the UVM hierarchy.
               input uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(  /* Configure the sample sequence. */ uvm_phase phase);
    pattern = 4'b1011;
    super.build_phase(phase);
    seq.randomize() with {item_count inside {[300 : 500]};};
  endfunction
endclass : peripheral_sample
