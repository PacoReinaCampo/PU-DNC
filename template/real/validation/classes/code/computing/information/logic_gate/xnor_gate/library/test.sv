// Construct and run the switch verification environment through a single test handle.
`include "generator.sv"
`include "driver.sv"
`include "monitor.sv"
`include "scoreboard.sv"
`include "environment.sv"

// Create and launch the randomized switch test.
class test;
  // Environment shared by the test and top-level interface binding.
  environment switch_env;

  // Allocate the environment before binding its virtual interface.
  function new();
    switch_env = new;
  endfunction

  // Delegate transaction generation and checking to the environment.
  task run();
    switch_env.run();
  endtask
endclass : test
