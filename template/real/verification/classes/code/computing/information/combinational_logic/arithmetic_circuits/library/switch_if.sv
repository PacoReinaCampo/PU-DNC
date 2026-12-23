// Carry an 8-bit address and 16-bit payload between the driver, switch and monitor.
interface switch_if (
  // Sampling clock shared with the switch.
  input bit clk
);
  // Synchronous low reset and valid qualifier.
  logic rst_n;
  logic vld;

  // Incoming address and payload.
  logic [ 7:0] addr;
  logic [15:0] data;

  // Address and payload routed to port A.
  logic [ 7:0] addr_a;
  logic [15:0] data_a;

  // Address and payload routed to port B.
  logic [ 7:0] addr_b;
  logic [15:0] data_b;
endinterface : switch_if
