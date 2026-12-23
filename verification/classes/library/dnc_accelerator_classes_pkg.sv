// Share the driver, monitor and scoreboard classes across simulation fixtures.
package dnc_accelerator_classes_pkg;
  import dnc_accelerator_vectors_pkg::*;

  // Apply sequence items to the interface using its transaction timing.
  class dnc_driver;
    virtual dnc_accelerator_if vif;  // Access the physical bus signals through the virtual interface.

    function new(
    // Access the physical bus signals through the virtual interface.
                 virtual dnc_accelerator_if vif);
      this.vif = vif;
    endfunction

    // Drive one sequence item through the interface.
    task drive(
    // Reference vector and expected response for this transfer.
               vector_t v);
      vif.present(v);
    endtask
  endclass : dnc_driver

  // Sample the interface and publish completed transactions for checking.
  class dnc_monitor;
    virtual dnc_accelerator_if vif;  // Access the physical bus signals through the virtual interface.

    function new(
    // Access the physical bus signals through the virtual interface.
                 virtual dnc_accelerator_if vif);
      this.vif = vif;
    endfunction

    // Capture the completed response once the request is no longer asserted.
    function sample_t observe(
    // Reference vector and expected response for this transfer.
                              vector_t v);
      if (vif.ready !== 1 || vif.start !== 0) $fatal(1, "Sample outside completion");
      if ({vif.op, vif.a, vif.b} !== {v.op, v.a, v.b}) $fatal(1, "Request changed before completion");
      return vif.sampled;
    endfunction
  endclass : dnc_monitor

  // Check observed responses against the expected result for each transaction.
  class dnc_scoreboard;
    // Number of transactions checked by the scoreboard.
    int checked = 0;

    function void compare(vector_t v,  // Reference transaction and expected response.
                          sample_t actual,  // Response observed at the DUT interface.
                          int tolerance);
      // Number of transactions checked by the scoreboard.
      check_sample(checked, v, actual, tolerance);
      checked++;
    endfunction
  endclass : dnc_scoreboard
endpackage : dnc_accelerator_classes_pkg
