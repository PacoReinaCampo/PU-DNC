`timescale 1ns / 1ps

// Define the AHB4 test sequence and expected responses for the simulation driver.
package dnc_accelerator_pu_ahb4_data_pkg;
  import dnc_accelerator_vectors_pkg::*;
  import dnc_accelerator_pu_steps_pkg::*;
  // A, B, command (start / subtract), done, result at byte offsets 0, 4, 8, 12, 16.
  // A[33:32] selects word, byte, halfword or unsupported doubleword.
  // Bit 34 pipelines the second address with the first data phase.
  localparam int BUS_COUNT = 59;
  localparam int COUNT = BUS_COUNT + DNC_STEPS + ARCH_COUNT;
  localparam int TOLERANCE = 0;

  // Retrieve the stimulus at the selected vector index.
  function automatic vector_t get_vector(
  // Position within the ordered test vector table.
                                         input int index);
    if (index >= COUNT - ARCH_COUNT) return arch_step(index - (COUNT - ARCH_COUNT), 1'b0);
    if (index >= BUS_COUNT) return dnc_step(index - BUS_COUNT, 1'b0);
    case (index)
      0:       return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      1:       return {1'b1, 64'h0000000000000000, 64'h0000000000000013, 64'h0000000000000000, 1'b0};
      2:       return {1'b1, 64'h0000000000000004, 64'h0000000000000017, 64'h0000000000000000, 1'b0};
      3:       return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000013, 1'b0};
      4:       return {1'b0, 64'h0000000000000004, 64'h0000000000000000, 64'h0000000000000017, 1'b0};
      5:       return {1'b1, 64'h0000000000000008, 64'h0000000000000001, 64'h0000000000000000, 1'b0};
      6:       return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000001, 1'b0};
      7:       return {1'b0, 64'h0000000000000010, 64'h0000000000000000, 64'h000000000000002a, 1'b0};
      8:       return {1'b1, 64'h0000000000000008, 64'h0000000000000003, 64'h0000000000000000, 1'b0};
      9:       return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000001, 1'b0};
      10:      return {1'b0, 64'h0000000000000010, 64'h0000000000000000, 64'h000000000000fffc, 1'b0};
      11:      return {1'b0, 64'h0000000000000020, 64'h0000000000000000, 64'h0000000000000000, 1'b1};
      12:      return {1'b0, 64'h0000000000000010, 64'h0000000000000000, 64'h000000000000fffc, 1'b0};
      13:      return {1'b1, 64'h0000000000000030, 64'h0000000000001357, 64'h0000000000000000, 1'b0};
      14:      return {1'b1, 64'h0000000000000034, 64'h0000000000002468, 64'h0000000000000000, 1'b0};
      15:      return {1'b0, 64'h0000000000000030, 64'h0000000000000000, 64'h0000000000001357, 1'b0};
      16:      return {1'b0, 64'h0000000000000034, 64'h0000000000000000, 64'h0000000000002468, 1'b0};
      17:      return {1'b1, 64'h0000000000000008, 64'h0000000000000005, 64'h0000000000000000, 1'b0};
      18:      return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000002, 1'b0};
      19:      return {1'b0, 64'h000000000000001c, 64'h0000000000000000, 64'h00000000000001ff, 1'b0};
      20:      return {1'b1, 64'h0000000000000018, 64'h00000000000001ff, 64'h0000000000000000, 1'b0};
      21:      return {1'b1, 64'h0000000000000008, 64'h0000000000000010, 64'h0000000000000000, 1'b0};
      22:      return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      23:      return {1'b0, 64'h000000000000001c, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      24:      return {1'b0, 64'h0000000000000014, 64'h0000000000000000, 64'h0000000000222222, 1'b0};
      25:      return {1'b1, 64'h0000000000000018, 64'h0000000000000001, 64'h0000000000000000, 1'b1};
      26:      return {1'b0, 64'h0000000000000008, 64'h0000000000000000, 64'h0000000000000000, 1'b1};
      27:      return {1'b1, 64'h0000000000000010, 64'h000000000000007b, 64'h0000000000000000, 1'b1};
      28:      return {1'b0, 64'h0000000000000010, 64'h0000000000000000, 64'h000000000000fffc, 1'b0};
      29:      return {1'b1, 64'h0000000000000008, 64'h0000000000000001, 64'h0000000000000000, 1'b0};
      30:      return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000001, 1'b0};
      31:      return {1'b1, 64'h0000000000000008, 64'h0000000000000008, 64'h0000000000000000, 1'b0};
      32:      return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      33:      return {1'b1, 64'h0000000000000008, 64'h0000000000000005, 64'h0000000000000000, 1'b0};
      34:      return {1'b1, 64'h0000000000000008, 64'h0000000000000001, 64'h0000000000000000, 1'b1};
      35:      return {1'b1, 64'h0000000000000014, 64'h0000000000001111, 64'h0000000000000000, 1'b1};
      36:      return {1'b0, 64'h0000000000000014, 64'h0000000000000000, 64'h0000000000222222, 1'b0};
      37:      return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000002, 1'b0};
      38:      return {1'b0, 64'h000000000000001c, 64'h0000000000000000, 64'h00000000000001ff, 1'b0};
      39:      return {1'b1, 64'h0000000000000008, 64'h0000000000000010, 64'h0000000000000000, 1'b0};
      40:      return {1'b0, 64'h000000000000001c, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      41:      return {1'b0, 64'h000000000000000c, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      42:      return {1'b1, 64'h0000000000000014, 64'h0000000000001111, 64'h0000000000000000, 1'b0};
      43:      return {1'b0, 64'h0000000000000014, 64'h0000000000000000, 64'h0000000000001111, 1'b0};
      44:      return {1'b1, 64'h0000000000000070, 64'h0000000011223344, 64'h0000000000000000, 1'b0};
      45:      return {1'b1, 64'h0000000000000074, 64'h0000000055667788, 64'h0000000000000000, 1'b0};
      46:      return {1'b1, 64'h0000000100000071, 64'h00000000deadbeef, 64'h0000000000000000, 1'b0};
      47:      return {1'b0, 64'h0000000000000070, 64'h0000000000000000, 64'h000000001122be44, 1'b0};
      48:      return {1'b1, 64'h0000000200000072, 64'h00000000deadbeef, 64'h0000000000000000, 1'b0};
      49:      return {1'b1, 64'h0000000200000071, 64'h0000000000000000, 64'h0000000000000000, 1'b1};
      50:      return {1'b0, 64'h0000000300000070, 64'h0000000000000000, 64'h0000000000000000, 1'b1};
      51:      return {1'b0, 64'h0000000000000070, 64'h0000000000000000, 64'h00000000deadbe44, 1'b0};
      52:      return {1'b0, 64'h0000000000000074, 64'h0000000000000000, 64'h0000000055667788, 1'b0};
      53:      return {1'b1, 64'h0000000000000078, 64'h0000000000000001, 64'h0000000000000000, 1'b1};
      54:      return {1'b0, 64'h0000000000000078, 64'h0000000000000000, 64'h0000000000000000, 1'b1};
      55:      return {1'b0, 64'h0000000000000030, 64'h0000000000000000, 64'h0000000000001357, 1'b0};
      56:      return {1'b1, 64'h0000000400000070, 64'h0123456789abcdef, 64'h0000000000000000, 1'b0};
      57:      return {1'b0, 64'h0000000400000070, 64'h0000000000000000, 64'h0123456789abcdef, 1'b0};
      58:      return {1'b0, 64'h0000000000000074, 64'h0000000000000000, 64'h0000000001234567, 1'b0};
      default: $fatal(1, "Invalid ahb4 vector %0d", index);
    endcase
  endfunction
endpackage : dnc_accelerator_pu_ahb4_data_pkg

// Adapt common test transactions to the AHB4 interface.
module dnc_accelerator_pu_ahb4_design (
  // Clock and controls for the test interface.
  input  logic        clk,
  input  logic        rst_n,
  input  logic        start,
  input  logic        op,
  input  logic [63:0] a,
  input  logic [63:0] b,
  output logic        ready,
  output logic [63:0] result,
  output logic        flag
);
  // AHB read data, termination and interrupt signals.
  wire [31:0] hrdata;
  wire        hreadyout;
  wire        hresp;
  wire        irq;
  wire        launch;
  // Translate the test request into a command.
  dnc_accelerator_launch u_command (
    clk,
    rst_n,
    start,
    a[63],
    irq,
    launch
  );
  // Current phase of the request and response sequence.
  integer       phase;
  // Operand dimensions used by the selected tests.
  wire    [2:0] size = a[33:32] == 0 ? 3'd2 : a[33:32] == 1 ? 3'd0 : a[33:32] == 2 ? 3'd1 : 3'd3;
  wire          seq = phase == 2 && a[34];
  wire          sel = phase == 1 || seq;

  // The synthesized netlist has fixed parameters. Only RTL accepts a controller override.
`ifdef DNC_NETLIST
  `define DNC_TEST_ACCELERATOR_PU_AHB4 accelerator_pu_ahb4
`else
  `define DNC_TEST_ACCELERATOR_PU_AHB4 accelerator_pu_ahb4 #(.USE_LSTM(dnc_accelerator_vectors_pkg::LSTM_TEST))
`endif
  `DNC_TEST_ACCELERATOR_PU_AHB4 u_dut (
    .hclk     (clk),
    .hresetn  (rst_n),
    .hsel     (sel),
    .haddr    (seq ? a[31:0] + 4 : a[31:0]),
    .htrans   ({sel, seq}),
    .hwrite   (op),
    .hsize    (size),
    .hburst   ({2'b0, a[34]}),
    .hprot    (4'b0),
    .hmastlock(1'b0),
    .hready   (hreadyout),
    .hwdata   (phase == 4 ? b[63:32] : b[31:0]),
    .hrdata   (hrdata),
    .hreadyout(hreadyout),
    .hresp    (hresp),
    .irq      (irq)
  );
  `undef DNC_TEST_ACCELERATOR_PU_AHB4

  // Check transfer ordering and response stability.
  always @(posedge clk) begin : p_check_protocol
    ready <= 0;
    if (!rst_n) begin
      phase  <= 0;
      result <= 0;
      flag   <= 0;
    end else begin
      if (ready && !op && a[31:0] == 12 && irq !== result[0]) $fatal(1, "IRQ disagrees with DONE");
      if (launch) phase <= 1;
      else if (phase == 1) phase <= 2;
      else if (seq || phase == 4) begin
        if (hresp !== 0 || hreadyout !== 1) $fatal(1, "Unexpected AHB burst response");
        if (seq) begin
          result <= op ? 0 : hrdata;
          phase  <= 4;
        end else begin
          result[63:32] <= op ? 0 : hrdata;
          flag          <= 0;
          ready         <= 1;
          phase         <= 0;
        end
      end else if (phase == 2 && hresp && !hreadyout) phase <= 3;
      else if (phase == 3 || (phase == 2 && hreadyout)) begin
        if (hreadyout !== 1 || hresp !== (phase == 3)) $fatal(1, "Invalid two-cycle AHB ERROR");
        result <= op ? 0 : hrdata;
        flag   <= hresp;
        ready  <= 1;
        phase  <= 0;
      end
    end
  end
endmodule : dnc_accelerator_pu_ahb4_design
