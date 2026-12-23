// Drive each mailbox item for one rising edge, then notify the generator that the transfer has completed.
class driver;
  // Bus access and the request mailbox with its completion event.
  virtual switch_if vif;
  event             drv_done;
  mailbox           drv_mbx;

  // Serialize requests across rising clock edges.
  task run();
    $display("T=%0t [Driver] starting ...", $time);
    @(posedge vif.clk);

    forever begin
      // Transaction held until the next driver completion.
      switch_item item;

      $display("T=%0t [Driver] waiting for item ...", $time);
      drv_mbx.get(item);
      item.print("Driver");

      vif.vld  <= 1;
      vif.addr <= item.addr;
      vif.data <= item.data;

      // When transfer is over, raise the done event
      @(posedge vif.clk);
      vif.vld <= 0;
      ->drv_done;
    end
  endtask
endclass : driver
