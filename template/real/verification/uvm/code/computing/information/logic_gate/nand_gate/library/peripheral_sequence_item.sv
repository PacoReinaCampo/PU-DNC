// Pair a randomized input bit with the sampled output. The distribution favors ones.
class peripheral_sequence_item extends uvm_sequence_item;
  // Utility declaration
  `uvm_object_utils(peripheral_sequence_item)

  rand bit in;  // Input bit randomized by the stimulus sequence.
  bit      out;  // Sampled response bit.

  virtual function string convert2str();  // Format a sample for driver and monitor reports.
    return $sformatf("in=%0d, out=%0d", in, out);
  endfunction

  function new(  /* Factory instance name. */ string name = "peripheral_sequence_item");
    super.new(name);
  endfunction

  // Constraints
  constraint input_bias {
    in dist {
      0 :/ 20,
      1 :/ 80
    };
  }
endclass : peripheral_sequence_item
