`timescale 1ns / 1ps

// Define the test sequence and expected responses for the simulation driver.
package dnc_accelerator_math_data_pkg;
  import dnc_accelerator_vectors_pkg::*;
  // RTL series for cosh(x), sum of x^(2k)/(2k)! for k = 0..4. Allow two ULPs for rounding.
  // OP=1 selects the odd series for sinh(x) through x^9/9!.
  localparam int COUNT = 20;
  localparam int TOLERANCE = 2;

  // Retrieve the stimulus at the selected vector index.
  function automatic vector_t get_vector(
  // Position within the ordered test vector table.
                                         input int index);
    case (index)
      0:       return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h3ff0000000000000, 1'b0};
      1:       return {1'b0, 64'h3ff0000000000000, 64'h0000000000000000, 64'h3ff8b07507507508, 1'b0};
      2:       return {1'b0, 64'h3fe0000000000000, 64'h0000000000000000, 64'h3ff20ac186186186, 1'b0};
      3:       return {1'b0, 64'hbff0000000000000, 64'h0000000000000000, 64'h3ff8b07507507508, 1'b0};
      4:       return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h400e186186186186, 1'b0};
      5:       return {1'b0, 64'hc000000000000000, 64'h0000000000000000, 64'h400e186186186186, 1'b0};
      6:       return {1'b0, 64'h3fd0000000000000, 64'h0000000000000000, 64'h3ff080ab05ca5ca6, 1'b0};
      7:       return {1'b0, 64'hbfd0000000000000, 64'h0000000000000000, 64'h3ff080ab05ca5ca6, 1'b0};
      8:       return {1'b0, 64'h3ff8000000000000, 64'h0000000000000000, 64'h4002d1b3a83a83a8, 1'b0};
      9:       return {1'b0, 64'hbff8000000000000, 64'h0000000000000000, 64'h4002d1b3a83a83a8, 1'b0};
      10:      return {1'b1, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      11:      return {1'b1, 64'h3ff0000000000000, 64'h0000000000000000, 64'h3ff2cd9fbd8a1185, 1'b0};
      12:      return {1'b1, 64'h3fe0000000000000, 64'h0000000000000000, 64'h3fe0acd00fe48c82, 1'b0};
      13:      return {1'b1, 64'hbff0000000000000, 64'h0000000000000000, 64'hbff2cd9fbd8a1185, 1'b0};
      14:      return {1'b1, 64'h4000000000000000, 64'h0000000000000000, 64'h400d03b3c9757ae5, 1'b0};
      15:      return {1'b1, 64'hc000000000000000, 64'h0000000000000000, 64'hc00d03b3c9757ae5, 1'b0};
      16:      return {1'b1, 64'h3fd0000000000000, 64'h0000000000000000, 64'h3fd02accd9d08096, 1'b0};
      17:      return {1'b1, 64'hbfd0000000000000, 64'h0000000000000000, 64'hbfd02accd9d08096, 1'b0};
      18:      return {1'b1, 64'h3ff8000000000000, 64'h0000000000000000, 64'h400108c283a83a84, 1'b0};
      19:      return {1'b1, 64'hbff8000000000000, 64'h0000000000000000, 64'hc00108c283a83a84, 1'b0};
      default: $fatal(1, "Invalid math vector %0d", index);
    endcase
  endfunction
endpackage : dnc_accelerator_math_data_pkg

// Connect the test driver to the math datapath.
module dnc_accelerator_math_design (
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
  // Observe completion and results from the hyperbolic functions.
  wire        cosh_ready;
  wire        sinh_ready;
  wire [63:0] cosh_result;
  wire [63:0] sinh_result;
  assign flag   = 0;
  assign ready  = op ? sinh_ready : cosh_ready;
  assign result = op ? sinh_result : cosh_result;

  // Exercise the even terms of the series.
  accelerator_scalar_cosh_function u_even_series (
    .clk     (clk),
    .rst     (rst_n),
    .start   (start && !op),
    .ready   (cosh_ready),
    .data_in (a),
    .data_out(cosh_result)
  );
  // Exercise the odd terms of the series.
  accelerator_scalar_sinh_function u_odd_series (
    .clk     (clk),
    .rst     (rst_n),
    .start   (start && op),
    .ready   (sinh_ready),
    .data_in (a),
    .data_out(sinh_result)
  );
endmodule : dnc_accelerator_math_design
