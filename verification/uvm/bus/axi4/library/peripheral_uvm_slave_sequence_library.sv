////////////////////////////////////////////////////////////////////////////////
// SEQUENCE: simple_response_seq
////////////////////////////////////////////////////////////////////////////////

// Define the simple response seq transaction behavior for the bus test.
class simple_response_seq extends uvm_sequence #(peripheral_uvm_transfer);
  // Sequencer providing requests to the slave.
  peripheral_uvm_slave_sequencer p_sequencer;

  function new(
  // UVM instance name and component context.
               string name = "simple_response_seq");
    super.new(name);
  endfunction

  // `uvm_sequence_utils(simple_response_seq, peripheral_uvm_slave_sequencer)

  `uvm_object_utils(simple_response_seq)

  // Temporary transfer used to update the slave memory.
  peripheral_uvm_transfer util_transfer;

  virtual task body();  // Generate the sequence items for this transaction pattern.
    $cast(p_sequencer, m_sequencer);

    `uvm_info(get_type_name(), $sformatf("%s starting...", get_sequence_path()), UVM_MEDIUM);
    // Keep servicing transfers throughout the simulation.
    forever begin
      p_sequencer.addr_ph_port.peek(util_transfer);

      // Need to raise/drop objection before each item because we don't want
      // to be stopped in the middle of a transfer.
      uvm_test_done.raise_objection(this);
      `uvm_do_with(
        req, { req.read_write == util_transfer.read_write; req.size == util_transfer.size;  req.error_pos == 1000; })
      // Allow the current UVM test to finish.
      uvm_test_done.drop_objection(this);
    end
  endtask : body

endclass : simple_response_seq

////////////////////////////////////////////////////////////////////////////////
// SEQUENCE: slave_memory_seq
////////////////////////////////////////////////////////////////////////////////

// Define the slave memory seq transaction behavior for the bus test.
class slave_memory_seq extends uvm_sequence #(peripheral_uvm_transfer);

  function new(
  // UVM instance name and component context.
               string name = "slave_memory_seq");
    super.new(name);
  endfunction

  // `uvm_sequence_utils(slave_memory_seq, peripheral_uvm_slave_sequencer)

  `uvm_object_utils(slave_memory_seq)
  `uvm_declare_p_sequencer(peripheral_uvm_slave_sequencer)

  // Temporary transfer used to update the slave memory.
  peripheral_uvm_transfer util_transfer;

  // Reference memory indexed by transfer address.
  int unsigned m_mem[int unsigned];

  virtual task pre_do(  // Prepare the transfer before it is sent to the driver.
    // Distinguish sequence items from nested sequences.
    bit is_item);
    // Update the properties that are relevant to both read and write
    req.size           = util_transfer.size;
    req.addr           = util_transfer.addr;
    req.read_write     = util_transfer.read_write;
    req.error_pos      = 1000;
    req.transmit_delay = 0;
    req.data           = new[util_transfer.size];
    req.wait_state     = new[util_transfer.size];
    for (int unsigned i = 0; i < util_transfer.size; i++) begin
      req.wait_state[i] = 2;
      // For reads, populate req with the random "readback" data of the size
      // requested in util_transfer
      if (req.read_write == READ) begin : blk_read_data
        if (!m_mem.exists(util_transfer.addr + i)) begin
          m_mem[util_transfer.addr+i] = $urandom;
        end
        req.data[i] = m_mem[util_transfer.addr+i];
      end
    end
  endtask

  // Update sequence state after an item completes.
  function void post_do(
  // Transaction just completed by the driver.
                        uvm_sequence_item this_item);
    // For writes, update the m_mem associative array
    if (util_transfer.read_write == WRITE) begin : blk_write_data
      for (int unsigned i = 0; i < req.size; i++) begin : blk_store_byte
        m_mem[req.addr+i] = req.data[i];
      end : blk_store_byte
    end
  endfunction

  virtual task body();  // Generate the sequence items for this transaction pattern.
    `uvm_info(get_type_name(), $sformatf("%s starting...", get_sequence_path()), UVM_MEDIUM);

    // Allocate the transfer item once for the lifetime of the sequence.
    $cast(req, create_item(peripheral_uvm_transfer::get_type(), p_sequencer, "req"));

    // Keep servicing transfers throughout the simulation.
    forever begin
      p_sequencer.addr_ph_port.peek(util_transfer);

      // Need to raise/drop objection before each item because we don't want
      // to be stopped in the middle of a transfer.
      starting_phase.raise_objection(this);

      // Submit the transfer to the sequencer before releasing the objection.
      start_item(req);
      finish_item(req);

      // Allow the current UVM test to finish.
      starting_phase.drop_objection(this);
    end
  endtask : body

endclass : slave_memory_seq
