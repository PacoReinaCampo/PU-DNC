`timescale 1ns / 1ps

// Generate clock transitions until the driver signals completion.
module dnc_accelerator_mpsoc_procedures_clock (
  // Stop the clock once all responses have been checked.
  input  wire finished,
  output bit  clk
);
  // Reset the interface and check the response to each request.
  initial begin : p_check_vectors
    clk = 0;
    while (!finished) begin
      #5 clk = ~clk;
      if ($time > 5000000) $fatal(1, "Architecture test timed out");
    end
  end
endmodule : dnc_accelerator_mpsoc_procedures_clock
