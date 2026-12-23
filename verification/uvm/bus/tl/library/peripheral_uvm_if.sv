// Expose bus controls and payload signals to the virtual interface clients.
interface peripheral_uvm_if;

  // Control flags
  bit has_checks = 1;
  bit has_coverage = 1;

  // Actual Signals
  logic clk;
  logic rst;

  // Address of the current data transfer.
  logic [31:0] adri_i;
  // Drive the external read data when the interface owns the bus.
  wire  [31:0] d_i;
  // Size field of the current transfer.
  logic [ 3:0] size_i;
  logic        we_i;
  logic [ 1:0] type_i;
  logic [ 2:0] prot_i;
  logic        lock_i;
  logic        stb_i;

  // Acknowledge the accepted bus transaction.
  logic        ack_o;
  logic        err_o;
  logic [31:0] q_o;

  // Request a read from the peripheral.
  logic sig_read;
  logic sig_write;

  // Select when the interface drives the shared data bus.
  logic rw;

  assign d_i = rw ? q_o : 32'bz;

  // Coverage and assertions to be implemented here.

endinterface : peripheral_uvm_if
