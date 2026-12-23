`timescale 1ns / 1ps

// Shared request and scoreboard for the tasks, classes and UVM suites.
package dnc_accelerator_vectors_pkg;
  // Pair each stimulus with its expected sample.
  typedef struct packed {
    // Operation code and both operands.
    logic op;
    logic [63:0] a;
    logic [63:0] b;
    logic [63:0] expected;
    logic flag;
  } vector_t;

  // Returned word and its associated status flag.
  typedef struct packed {
    // Captured value and status bit.
    logic [63:0] result;
    logic flag;
  } sample_t;

  function automatic void check_sample(input int index,  // Index of the current stimulus vector.
                                       input vector_t v,  // Reference transaction and expected response.
                                       input sample_t s,  // Response observed at the DUT interface.
                                       input int tolerance);
    // Difference between observed and expected result encodings.
    logic [63:0] delta;
    delta = (s.result >= v.expected) ? s.result - v.expected : v.expected - s.result;
    if ($isunknown(s) || s.flag !== v.flag || delta > tolerance)
      $fatal(1, "%m vector %0d got %h/%b, expected %h/%b", index, s.result, s.flag, v.expected, v.flag);
  endfunction

  // Select the DUT and the matching independent binary64 vectors together.
`ifdef DNC_LSTM
  // Select the reference results for the controller under test.
  localparam bit LSTM_TEST = 1;
`else
  // Select the reference results for the controller under test.
  localparam bit LSTM_TEST = 0;
`endif
  // X=N=W=L=R=1, Y=2. Q=[1,-1]. FNN uses zero bias, LSTM uses B=1.
  // Read every word of both signed projections, including BackBone halfwords.
  localparam int DNC_STEPS = 18 + 33;
  localparam int BB_STEPS = 36 + 38;

  function automatic vector_t write_reg(input logic [63:0] addr,  // Byte address of the target register.
                                        input logic [63:0] data,  // Data written or expected on the read path.
                                        input logic error);
    return {1'b1, addr, data, 64'b0, error};
  endfunction

  function automatic vector_t read_reg(input logic [63:0] addr,  // Byte address of the target register.
                                       input logic [63:0] data,  // Data written or expected on the read path.
                                       input logic error);
    return {1'b0, addr, 64'b0, data, error};
  endfunction

  function automatic vector_t dnc_step(input int index,  // Index of the current stimulus vector.
                                       input bit halfword);
    // Number of words in the current transfer.
    int          words;
    logic [63:0] address;
    logic [63:0] data;
    words = halfword ? 36 : 18;
    if (index < words) begin
      address = 64'h30 + index * (halfword ? 2 : 4);
      data    = 0;
      if (index == words - 1 || (LSTM_TEST && index == (halfword ? 23 : 11))) data = halfword ? 64'h3ff0 : 64'h3ff00000;
      return {1'b1, address, data, 64'b0, 1'b0};
    end
    if (!halfword) begin
      case (index - words)
        // Reject a zero dimension and verify the engine stayed idle.
        0:       return write_reg(64'h14, 64'h0, 1'b0);
        1:       return write_reg(64'h08, 64'h5, 1'b1);
        2:       return read_reg(64'h0c, 64'h0, 1'b0);
        3:       return write_reg(64'h14, 64'h111121, 1'b0);
        4:       return write_reg(64'h08, 64'h5, 1'b0);
        // Split the pending requests and send six V and D samples.
        5:       return read_reg(64'h1c, 64'h1ff, 1'b0);
        6:       return write_reg(64'h18, 64'h7, 1'b0);
        7:       return read_reg(64'h1c, 64'h1f8, 1'b0);
        8:       return write_reg(64'h18, 64'h1f8, 1'b0);
        9:       return read_reg(64'h1c, 64'h198, 1'b0);
        10:      return write_reg(64'h74, 64'hbff00000, 1'b0);
        11:      return write_reg(64'h18, 64'h198, 1'b0);
        12:      return read_reg(64'h1c, 64'h18, 1'b0);
        13:      return write_reg(64'h18, 64'h18, 1'b0);
        14:      return read_reg(64'h1c, 64'h18, 1'b0);
        15:      return write_reg(64'h18, 64'h18, 1'b0);
        16:      return read_reg(64'h1c, 64'h18, 1'b0);
        17:      return write_reg(64'h18, 64'h18, 1'b0);
        18:      return read_reg(64'h1c, 64'h18, 1'b0);
        19:      return write_reg(64'h18, 64'h18, 1'b0);
        20:      return read_reg(64'h1c, 64'h0, 1'b0);
        // Bit 63 defers status sampling until IRQ. Check the last result first.
        21:      return read_reg(64'h800000000000000c, 64'h5, 1'b0);
        22:      return read_reg(64'h24, 64'h201, 1'b0);
        23:      return read_reg(64'h28, LSTM_TEST ? 64'h67902c02 : 64'h0, 1'b0);
        24:      return read_reg(64'h2c, LSTM_TEST ? 64'hbfd7a7a1 : 64'hbfe00000, 1'b0);
        // An out-of-range index must leave the previous selection unchanged.
        25:      return write_reg(64'h24, 64'h2, 1'b1);
        26:      return read_reg(64'h24, 64'h201, 1'b0);
        27:      return write_reg(64'h24, 64'h0, 1'b0);
        28:      return read_reg(64'h24, 64'h200, 1'b0);
        29:      return read_reg(64'h28, LSTM_TEST ? 64'h67902c02 : 64'h0, 1'b0);
        30:      return read_reg(64'h2c, LSTM_TEST ? 64'h3fd7a7a1 : 64'h3fe00000, 1'b0);
        31:      return write_reg(64'h08, 64'h8, 1'b0);
        32:      return read_reg(64'h0c, 64'h0, 1'b0);
        default: $fatal(1, "Invalid DNC step %0d", index);
      endcase
    end else begin
      case (index - words)
        // Reject a zero dimension and verify the engine stayed idle.
        0:       return write_reg(64'h14, 64'h0, 1'b0);
        1:       return write_reg(64'h08, 64'h5, 1'b0);
        2:       return read_reg(64'h0c, 64'h0, 1'b0);
        3:       return write_reg(64'h14, 64'h1121, 1'b0);
        4:       return write_reg(64'h16, 64'h11, 1'b0);
        // Split the pending requests and send six V and D samples.
        5:       return write_reg(64'h08, 64'h5, 1'b0);
        6:       return read_reg(64'h1c, 64'h1ff, 1'b0);
        7:       return write_reg(64'h18, 64'h7, 1'b0);
        8:       return read_reg(64'h1c, 64'h1f8, 1'b0);
        9:       return write_reg(64'h18, 64'h1f8, 1'b0);
        10:      return read_reg(64'h1c, 64'h198, 1'b0);
        11:      return write_reg(64'h76, 64'hbff0, 1'b0);
        12:      return write_reg(64'h18, 64'h198, 1'b0);
        13:      return read_reg(64'h1c, 64'h18, 1'b0);
        14:      return write_reg(64'h18, 64'h18, 1'b0);
        15:      return read_reg(64'h1c, 64'h18, 1'b0);
        16:      return write_reg(64'h18, 64'h18, 1'b0);
        17:      return read_reg(64'h1c, 64'h18, 1'b0);
        18:      return write_reg(64'h18, 64'h18, 1'b0);
        19:      return read_reg(64'h1c, 64'h18, 1'b0);
        20:      return write_reg(64'h18, 64'h18, 1'b0);
        21:      return read_reg(64'h1c, 64'h0, 1'b0);
        // Bit 63 defers status sampling until IRQ. Check the last result first.
        22:      return read_reg(64'h800000000000000c, 64'h5, 1'b0);
        23:      return read_reg(64'h24, 64'h201, 1'b0);
        24:      return read_reg(64'h28, LSTM_TEST ? 64'h2c02 : 64'h0, 1'b0);
        25:      return read_reg(64'h2a, LSTM_TEST ? 64'h6790 : 64'h0, 1'b0);
        26:      return read_reg(64'h2c, LSTM_TEST ? 64'ha7a1 : 64'h0, 1'b0);
        27:      return read_reg(64'h2e, LSTM_TEST ? 64'hbfd7 : 64'hbfe0, 1'b0);
        // An out-of-range index must leave the previous selection unchanged.
        28:      return write_reg(64'h24, 64'h2, 1'b0);
        29:      return read_reg(64'h24, 64'h201, 1'b0);
        30:      return write_reg(64'h24, 64'h0, 1'b0);
        31:      return read_reg(64'h24, 64'h200, 1'b0);
        32:      return read_reg(64'h28, LSTM_TEST ? 64'h2c02 : 64'h0, 1'b0);
        33:      return read_reg(64'h2a, LSTM_TEST ? 64'h6790 : 64'h0, 1'b0);
        34:      return read_reg(64'h2c, LSTM_TEST ? 64'ha7a1 : 64'h0, 1'b0);
        35:      return read_reg(64'h2e, LSTM_TEST ? 64'h3fd7 : 64'h3fe0, 1'b0);
        36:      return write_reg(64'h08, 64'h8, 1'b0);
        37:      return read_reg(64'h0c, 64'h0, 1'b0);
        default: $fatal(1, "Invalid DNC step %0d", index);
      endcase
    end
  endfunction
endpackage : dnc_accelerator_vectors_pkg

// Connect the driver to request inputs and sample data and status on completion.
interface dnc_accelerator_if (
  // Clock and controls for the test interface.
  input logic clk
);
  import dnc_accelerator_vectors_pkg::*;
  // Release the active-low reset after initialization.
  logic                rst_n = 0;
  logic                start = 0;
  logic                op = 0;
  logic         [63:0] a = 0;
  logic         [63:0] b = 0;
  // Completion signal returned by the selected operation.
  wire                 ready;
  wire                 flag;
  wire          [63:0] result;
  wire sample_t        sampled = {result, flag};

  // Hold reset through startup before issuing requests.
  task automatic reset_dut();
`ifdef DNC_POST_ROUTE
    // Allow the FPGA global startup reset to expire before releasing the bus.
    repeat (12) @(negedge clk);
`else
    repeat (3) @(negedge clk);
`endif
    if (ready !== 0) $fatal(1, "%m READY during reset");
    rst_n = 1;
    @(negedge clk);
  endtask

  // Drive one sequence item through the interface.
  task automatic present(
  // Reference vector and expected response for this transfer.
                         input vector_t v);
    if (ready !== 0) $fatal(1, "%m Unexpected READY before START");
    op    = v.op;
    a     = v.a;
    b     = v.b;
    start = 1;
    @(negedge clk);
    start = 0;
    for (int cycle = 0; cycle < 16384 && ready === 0; cycle++) @(negedge clk);
    if ($isunknown(ready)) $fatal(1, "%m Unknown READY");
    if (ready !== 1) $fatal(1, "%m timeout for op=%b a=%h b=%h", op, a, b);
  endtask

  // Capture the completed response once the request is no longer asserted.
  function automatic sample_t snapshot();
    return sampled;
  endfunction

  // Verify that the completion pulse has ended.
  task automatic retire();
    repeat (4) begin
      @(negedge clk);
      if (ready !== 0) $fatal(1, "%m Unexpected or extended READY");
    end
  endtask
endinterface : dnc_accelerator_if

// Wait for the interrupt before starting a marked transfer. The driver bounds the wait.
module dnc_accelerator_launch (
  // Clock and controls for the test interface.
  input  logic clk,
  input  logic rst_n,
  input  logic start,
  input  logic wait_irq,
  input  logic irq,
  output wire  launch
);
  // Remember whether a request is awaiting completion.
  logic pending;
  assign launch = (start && !wait_irq) || ((pending || start) && irq);

  // Track requests until the matching response arrives.
  always @(posedge clk) begin : p_track_requests
    if (!rst_n || launch) pending <= 0;
    else if (start && wait_irq) pending <= 1;
  end
endmodule : dnc_accelerator_launch
