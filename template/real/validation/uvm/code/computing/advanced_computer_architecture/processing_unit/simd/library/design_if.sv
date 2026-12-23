// Sample the detector output one time step before the clock and drive the input 3 ns after it.
interface design_if (
  // Rising edges synchronize the clocking block.
  input bit clk
);

  // Declaration of signals
  logic rst_n;
  logic in;
  logic out;

  // Clocking block
  clocking cb @(posedge clk);
    default input #1step output #3ns;
    input out;
    output in;
  endclocking
endinterface : design_if
