// Check the routed address and payload against the observed input for each valid transfer.
class scoreboard;
  // Completed observations received from the monitor.
  mailbox scb_mbx;

  // Check the routed address and payload of each observation.
  task run();
    forever begin
      // Current request and both sampled output pairs.
      switch_item item;
      // Block until the monitor has observed the response.
      scb_mbx.get(  /* Observed response */ item);

      if (item.addr inside {[0 : 'h3f]}) begin
        if (item.addr_a != item.addr | item.data_a != item.data) begin
          $display("T=%0t [Scoreboard] ERROR! Mismatch addr=0x%0h data=0x%0h addr_a=0x%0h data_a=0x%0h", $time,
                   item.addr, item.data, item.addr_a, item.data_a);
        end else begin
          $display("T=%0t [Scoreboard] PASS! Mismatch addr=0x%0h data=0x%0h addr_a=0x%0h data_a=0x%0h", $time,
                   item.addr, item.data, item.addr_a, item.data_a);
        end

      end else begin
        if (item.addr_b != item.addr | item.data_b != item.data) begin
          $display("T=%0t [Scoreboard] ERROR! Mismatch addr=0x%0h data=0x%0h addr_b=0x%0h data_b=0x%0h", $time,
                   item.addr, item.data, item.addr_b, item.data_b);
        end else begin
          $display("T=%0t [Scoreboard] PASS! Mismatch addr=0x%0h data=0x%0h addr_b=0x%0h data_b=0x%0h", $time,
                   item.addr, item.data, item.addr_b, item.data_b);
        end
      end
    end
  endtask
endclass : scoreboard
