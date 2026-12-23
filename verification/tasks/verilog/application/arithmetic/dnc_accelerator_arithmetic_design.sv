`timescale 1ns / 1ps

// Define the test sequence and expected responses for the simulation driver.
package dnc_accelerator_arithmetic_data_pkg;
  import dnc_accelerator_vectors_pkg::*;
  // Unsigned carry / borrow, including wraparound at 64 bits.
  localparam int COUNT = 11;
  localparam int TOLERANCE = 0;

  // Retrieve the stimulus at the selected vector index.
  function automatic vector_t get_vector(
  // Position within the ordered test vector table.
                                         input int index);
    case (index)
      0:       return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      1:       return {1'b0, 64'h0000000000000013, 64'h0000000000000017, 64'h000000000000002a, 1'b0};
      2:       return {1'b1, 64'h0000000000000017, 64'h0000000000000013, 64'h0000000000000004, 1'b0};
      3:       return {1'b1, 64'h0000000000000000, 64'h0000000000000001, 64'hffffffffffffffff, 1'b1};
      4:       return {1'b0, 64'hffffffffffffffff, 64'h0000000000000001, 64'h0000000000000000, 1'b1};
      5:       return {1'b0, 64'h7fffffffffffffff, 64'h0000000000000001, 64'h8000000000000000, 1'b0};
      6:       return {1'b1, 64'hffffffffffffffff, 64'hffffffffffffffff, 64'h0000000000000000, 1'b0};
      7:       return {1'b0, 64'hffffffffffffffff, 64'hffffffffffffffff, 64'hfffffffffffffffe, 1'b1};
      8:       return {1'b1, 64'h8000000000000000, 64'h0000000000000001, 64'h7fffffffffffffff, 1'b0};
      9:       return {1'b1, 64'h0000000000000000, 64'hffffffffffffffff, 64'h0000000000000001, 1'b1};
      10:      return {1'b0, 64'haaaaaaaaaaaaaaaa, 64'h5555555555555555, 64'hffffffffffffffff, 1'b0};
      default: $fatal(1, "Invalid arithmetic vector %0d", index);
    endcase
  endfunction
endpackage : dnc_accelerator_arithmetic_data_pkg

// Connect the test driver to the arithmetic datapath.
module dnc_accelerator_arithmetic_design (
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
  // Check a second, variable-latency operation in parallel. The iterative
  // multiplier zero-extends A and uses the signed low nibble of B as a factor.
  wire                add_ready;
  wire                mul_ready;
  wire        [ 63:0] factor = {{60{b[3]}}, b[3:0]};
  wire        [ 63:0] high_word;
  wire        [ 63:0] low_word;
  wire signed [127:0] product = $signed({1'b0, a}) * $signed(factor);
  // Record completed arithmetic operations.
  logic               added;

  // Supply the operands to the adder under test.
  accelerator_scalar_integer_adder u_adder (
    .clk         (clk),
    .rst         (rst_n),
    .start       (start),
    .ready       (add_ready),
    .operation   (op),
    .data_a_in   (a),
    .data_b_in   (b),
    .data_out    (result),
    .overflow_out(flag)
  );
  // Supply the operands to the multiplier under test.
  accelerator_scalar_integer_multiplier u_multiplier (
    .clk         (clk),
    .rst         (rst_n),
    .start       (start),
    .ready       (mul_ready),
    .data_a_in   (a),
    .data_b_in   (factor),
    .data_out    (low_word),
    .overflow_out(high_word)
  );

  assign ready = mul_ready;
  // Check transfer ordering and response stability.
  always @(posedge clk) begin : p_check_protocol
    if (!rst_n || start) added <= 0;
    else begin
      if (add_ready && added) $fatal(1, "Duplicate adder completion");
      if (add_ready) added <= 1;
      if (mul_ready && (!(added || add_ready) || {high_word, low_word} !== product))
        $fatal(1, "Missing sum or invalid 128-bit product");
    end
  end
endmodule : dnc_accelerator_arithmetic_design
