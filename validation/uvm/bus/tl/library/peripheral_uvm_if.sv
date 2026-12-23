// Expose bus controls and payload signals to the virtual interface clients.
interface peripheral_uvm_if;

  // Control flags
  bit has_checks = 1;
  bit has_coverage = 1;

  // Actual Signals
  logic clk;
  logic rst;

  // Address and cycle attributes used to compute the next beat.
  logic [31:0] adr_i;
  // Drive the external read data when the interface owns the bus.
  wire  [31:0] dat_i;
  // Select participating bytes for the current access.
  logic [ 3:0] sel_i;
  logic        we_i;
  logic [ 1:0] bte_i;
  logic [ 2:0] cti_i;
  logic        cyc_i;
  logic        stb_i;

  // Acknowledge the accepted bus transaction.
  logic        ack_o;
  logic        err_o;
  logic [31:0] dat_o;

  // Request a read from the peripheral.
  logic sig_read;
  logic sig_write;

  // Select when the interface drives the shared data bus.
  logic rw;

  assign dat_i = rw ? dat_o : 32'bz;

  // Coverage and assertions to be implemented here.

endinterface : peripheral_uvm_if
