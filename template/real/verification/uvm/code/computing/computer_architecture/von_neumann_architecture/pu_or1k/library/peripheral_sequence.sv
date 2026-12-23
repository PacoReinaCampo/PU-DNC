// Generate a configurable stream of randomized input bits for the sequence detector.
class peripheral_sequence extends uvm_sequence;
  // Utility declaration
  `uvm_object_utils(peripheral_sequence)

  // Configuration total number of items to be sent
  rand int item_count;  // Number of requested transfers.

  // Constraints
  constraint sequence_length {soft item_count inside {[10 : 50]};}

  function new(  /* Factory instance name. */ string name = "peripheral_sequence");
    super.new(name);
  endfunction

  virtual task body();  // Submit a fresh randomized item for every requested input bit.
    for (int i = 0; i < item_count; i++) begin
      // Sequence Item method instantiation
      peripheral_sequence_item request = peripheral_sequence_item::type_id::create("m_item");

      // Acquire the sequencer grant before randomizing the input.
      this.start_item(request);
      request.randomize();
      `uvm_info("SEQUENCE", $sformatf("Generate new item: %s", request.convert2str()), UVM_HIGH)
      // Send the completed item and wait for driver acknowledgment.
      this.finish_item(request);
    end
    `uvm_info("SEQUENCE", $sformatf("Done generation of %0d items", item_count), UVM_LOW)
  endtask
endclass : peripheral_sequence
