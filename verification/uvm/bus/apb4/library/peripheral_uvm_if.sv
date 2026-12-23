// Expose bus controls and payload signals to the virtual interface clients.
interface peripheral_uvm_if;

  // Control flags
  bit has_checks = 1;
  bit has_coverage = 1;

  // Actual Signals
  logic pclk;
  logic presetn;

  // APB address and control signals.
  logic [15:0] paddr;
  logic [ 1:0] pstrb;
  logic        pwrite;
  logic        pready;
  logic        psel;
  // Write data driven by the bus master.
  wire  [ 7:0] pwdata;
  // APB data, status and access phase controls.
  logic [ 7:0] prdata;
  logic        penable;
  logic        pslverr;

  // Select when the interface drives the shared data bus.
  logic rw;

  assign pwdata = rw ? prdata : 8'bz;

  // Coverage and assertions to be implemented here.

endinterface : peripheral_uvm_if
