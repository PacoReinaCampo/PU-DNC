// Pair each valid input with its registered outputs and forward the completed observation to the scoreboard.
class monitor;
  // Sampling interface, scoreboard mailbox and mutual exclusion token.
  virtual switch_if vif;
  mailbox           scb_mbx;
  semaphore         sample_lock;

  // Permit one worker at a time to start a sample.
  function new();
    sample_lock = new(1);
  endfunction

  // Launch concurrent observers for overlapping requests.
  task run();
    $display("T=%0t [Monitor] starting ...", $time);

    // To get a pipeline effect of transfers, fork two threads
    // where each thread uses a semaphore for the address phase
    fork : blk_sample_channels
      // Start two workers that share a single sampling lock.
      sample_port("Thread0");
      sample_port("Thread1");
    join
  endtask

  // Wait for a valid transfer and sample its response on the following edge.
  task sample_port(  /* Transaction source */ string tag = "");
    // This task monitors the interface for a complete
    // transaction and pushes into the mailbox when the
    // transaction is complete
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n & vif.vld) begin
        // Keep each captured response paired with its own address and data.
        switch_item item = new;
        sample_lock.get();
        item.addr = vif.addr;
        item.data = vif.data;
        $display("T=%0t [Monitor] %s First part over", $time, tag);
        @(posedge vif.clk);
        sample_lock.put();
        item.addr_a = vif.addr_a;
        item.data_a = vif.data_a;
        item.addr_b = vif.addr_b;
        item.data_b = vif.data_b;
        $display("T=%0t [Monitor] %s Second part over", $time, tag);
        scb_mbx.put(item);
        item.print({"Monitor_", tag});
      end
    end
  endtask
endclass : monitor
