`timescale 1ns / 1ps

// Define the test sequence and expected responses for the simulation driver.
package dnc_model_algebra_data_pkg;
  import dnc_model_vectors_pkg::*;
  // Row-major 2 x 2 matrices, most significant 16-bit element first.
  // OP=1 checks the three products emitted by model_dot_product for [a,1,a] and [1,b,b].
  localparam int COUNT = 14;
  localparam int TOLERANCE = 0;

  // Retrieve the stimulus at the selected vector index.
  function automatic vector_t get_vector(
  // Position within the ordered test vector table.
                                         input int index);
    case (index)
      0:       return {1'b0, 64'h0001000200030004, 64'h0000000000000000, 64'h0001000300020004, 1'b0};
      1:       return {1'b0, 64'hdeadbeef12345678, 64'h0000000000000000, 64'hdead1234beef5678, 1'b0};
      2:       return {1'b0, 64'hffff0000aaaa5555, 64'h0000000000000000, 64'hffffaaaa00005555, 1'b0};
      3:       return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
      4:       return {1'b0, 64'h0001000000000001, 64'h0000000000000000, 64'h0001000000000001, 1'b0};
      5:       return {1'b0, 64'h0000000080000000, 64'h0000000000000000, 64'h0000800000000000, 1'b0};
      6:       return {1'b0, 64'h0000800000000000, 64'h0000000000000000, 64'h0000000080000000, 1'b0};
      7:       return {1'b0, 64'h7fff8000ffff0000, 64'h0000000000000000, 64'h7fffffff80000000, 1'b0};
      8:       return {1'b1, 64'h3ff0000000000000, 64'h3ff0000000000000, 64'h3ff0000000000000, 1'b0};
      9:       return {1'b1, 64'hbff0000000000000, 64'h3ff0000000000000, 64'hbff0000000000000, 1'b0};
      10:      return {1'b1, 64'h3fe0000000000000, 64'h3fd0000000000000, 64'h3fc0000000000000, 1'b0};
      11:      return {1'b1, 64'hbfd0000000000000, 64'hbfe0000000000000, 64'h3fc0000000000000, 1'b0};
      12:      return {1'b1, 64'h4000000000000000, 64'hbff0000000000000, 64'hc000000000000000, 1'b0};
      13:      return {1'b1, 64'h3ff8000000000000, 64'h3fd0000000000000, 64'h3fd8000000000000, 1'b0};
      default: $fatal(1, "Invalid algebra vector %0d", index);
    endcase
  endfunction
endpackage : dnc_model_algebra_data_pkg

// Connect the test driver to the algebra datapath.
module dnc_model_algebra_design (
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
  // Track the input position and count accepted and returned elements.
  wire           request_i;
  wire           request_j;
  wire           valid_i;
  wire           valid_j;
  wire           complete;
  wire    [63:0] data_out;
  // Input sample and corresponding result path.
  logic   [63:0] data_in;
  integer        sent;
  integer        received;

  // Qualify the current input sample for acceptance.
  wire        dot_valid;
  wire        dot_ready;
  wire [63:0] dot_result;
  wire [63:0] dot_a = received == 1 ? 64'h3ff0000000000000 : a;
  wire [63:0] dot_b = received == 0 ? 64'h3ff0000000000000 : b;
  wire        feed = op && !dot_valid;
  // Exercise the streamed dot product.
  model_dot_product u_dot (
    .clk             (clk),
    .rst             (rst_n),
    .start           (start && op),
    .ready           (dot_ready),
    .data_a_in_enable(feed),
    .data_b_in_enable(feed),
    .data_out_enable (dot_valid),
    .length_in       (4'd3),
    .data_a_in       (dot_a),
    .data_b_in       (dot_b),
    .data_out        (dot_result)
  );

  // Check the element order at the transpose output.
  model_matrix_transpose u_transpose (
    .clk              (clk),
    .rst              (rst_n),
    .start            (start && !op),
    .ready            (complete),
    .data_in_i_enable (request_i),
    .data_in_j_enable (request_j),
    .data_i_enable    (request_i),
    .data_j_enable    (request_j),
    .data_out_i_enable(valid_i),
    .data_out_j_enable(valid_j),
    .size_i_in        (4'd2),
    .size_j_in        (4'd2),
    .data_in          (data_in),
    .data_out         (data_out)
  );

  assign flag = 1'b0;
  // Select the operand for the current input position.
  always_comb begin : p_select_input
    data_in = (a >> (48 - 16 * (sent % 4))) & 64'hffff;
  end

  // Check transfer ordering and response stability.
  always @(posedge clk) begin : p_check_protocol
    ready <= 0;
    if (!rst_n || start) begin
      sent     <= 0;
      received <= 0;
      result   <= 0;
    end else if (op) begin
      if (dot_valid) begin
        if (dot_ready !== (received == 2)) $fatal(1, "Invalid dot product length");
        received <= received + 1;
        if ((received == 0 && dot_result !== a) || (received == 1 && dot_result !== b))
          $fatal(1, "Invalid intermediate product");
        result <= dot_result;
        ready  <= dot_ready;
      end else if (dot_ready) $fatal(1, "Missing dot product sample");
    end else begin
      if (request_j) sent <= sent + 1;
      if (valid_j) begin
        if (data_out[63:16] !== 0 || valid_i !== (received % 2 == 1))
          $fatal(1, "Invalid transpose element or row boundary");
        result   <= {result[47:0], data_out[15:0]};
        received <= received + 1;
      end
      if (complete) begin
        if (!valid_j || received != 3 || sent != 4) $fatal(1, "Invalid transpose length");
        ready <= 1;
      end
    end
  end
endmodule : dnc_model_algebra_design
