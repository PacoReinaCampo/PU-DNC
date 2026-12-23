// Wire the stimulus and observation mailboxes and launch the four switch verification components concurrently.
class environment;
  driver     request_driver;  // Driver handle
  monitor    response_monitor;  // Monitor handle
  generator  request_generator;  // Generator Handle
  scoreboard response_checker;  // Scoreboard handle

  mailbox drv_mbx;  // Connect GEN -> DRV
  mailbox scb_mbx;  // Connect MON -> SCB
  event   drv_done;  // Indicates when driver is done

  virtual switch_if vif;  // Virtual interface handle

  // Construct the components and share their communication channels.
  function new();
    request_driver    = new;
    response_monitor  = new;
    request_generator = new;
    response_checker  = new;
    drv_mbx           = new();
    scb_mbx           = new();

    request_driver.drv_mbx    = drv_mbx;
    request_generator.drv_mbx = drv_mbx;
    response_monitor.scb_mbx  = scb_mbx;
    response_checker.scb_mbx  = scb_mbx;

    request_driver.drv_done    = drv_done;
    request_generator.drv_done = drv_done;
  endfunction

  virtual task run();  // Return when the first worker finishes and leave the other threads running.
    request_driver.vif   = vif;
    response_monitor.vif = vif;

    fork : blk_run_components
      request_driver.run();
      response_monitor.run();
      request_generator.run();
      response_checker.run();
    join_any
  endtask
endclass : environment
