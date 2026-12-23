// Generate randomized addresses and payloads, waiting for driver completion after each transfer.
`include "switch_item.sv"

// Supply a bounded stream of switch requests.
class generator;
  // Request channel, acknowledgment event and transfer count.
  mailbox drv_mbx;
  event   drv_done;
  int     item_count = 20;

  // Fresh transaction allocated for each loop iteration.
  switch_item item;

  // Wait for acknowledgment before randomizing the next item.
  task run();
    for (int i = 0; i < item_count; i++) begin
      item = new();
      item.randomize();
      $display("T=%0t [Generator] Loop:%0d/%0d create next item", $time, i + 1, item_count);
      drv_mbx.put(item);
      @(drv_done);
    end
    $display("T=%0t [Generator] Done generation of %0d items", $time, item_count);
  endtask
endclass : generator
