`timescale 1ns / 1ps

// One bus request must retire exactly once before the next request.
module dnc_accelerator_mpsoc_classes_monitor (
  // Clock and controls for the test interface.
  input wire clk,
  input wire rst_n,
  input wire start,
  input wire ready
);
  // Remember whether a request is awaiting completion.
  bit pending;
  // Track requests until the matching response arrives.
  always @(posedge clk) begin : p_track_requests
    if (!rst_n) pending <= 0;
    else if (start) begin
      if (pending) $fatal(1, "Overlapping bus request");
      pending <= 1;
    end else if (ready) begin
      if (!pending) $fatal(1, "Unexpected bus response");
      pending <= 0;
    end
  end
endmodule : dnc_accelerator_mpsoc_classes_monitor
