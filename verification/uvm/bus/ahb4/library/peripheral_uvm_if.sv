import peripheral_ahb4_pkg::*;

// Expose bus controls and payload signals to the virtual interface clients.
interface peripheral_uvm_if;

  // Control flags
  bit has_checks = 1;
  bit has_coverage = 1;

  // Actual Signals
  logic hclk;
  logic hresetn;

  // AHB selection and transfer controls.
  logic                  hsel;
  logic [HADDR_SIZE-1:0] haddr;
  // Write data driven by the bus master.
  wire  [HDATA_SIZE-1:0] hwdata;
  // AHB read data, termination and interrupt signals.
  logic [HDATA_SIZE-1:0] hrdata;
  logic                  hwrite;
  logic [           2:0] hburst;
  logic [           2:0] hsize;
  logic [           3:0] hprot;
  logic [           1:0] htrans;
  logic                  hmastlock;
  logic                  hreadyout;
  logic                  hready;
  logic                  hresp;

  // Select when the interface drives the shared data bus.
  logic rw;

  assign hwdata = rw ? hrdata : 32'bz;

  // Coverage and assertions to be implemented here.

endinterface : peripheral_uvm_if
