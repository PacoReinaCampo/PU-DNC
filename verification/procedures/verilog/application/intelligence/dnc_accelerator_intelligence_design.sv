`timescale 1ns / 1ps

// Define the test sequence and expected responses for the simulation driver.
package dnc_accelerator_intelligence_data_pkg;
  import dnc_accelerator_vectors_pkg::*;
  // Three memory slots, two read heads and one output. A = X, B = bias.
  // OP clears recurrent state before START. Replaying a prefix checks reset.
  // Expected Y = H + R[0] - R[1]/2, rounded after each binary64 operation.
  // The hidden preactivation is X + B + Hprev/2 + K*R + V*XI + D*RHO.
  localparam int COUNT = 13;
  localparam int TOLERANCE = 0;

  // Retrieve the stimulus at the selected vector index.
  function automatic vector_t get_vector(
  // Position within the ordered test vector table.
                                         input int index);
    // Shared gates. The first five frames retain C, then restart and replay.
    if (LSTM_TEST) begin
      case (index)
        0:       return {1'b1, 64'h3ff8000000000000, 64'hbfe0000000000000, 64'h3fd7a7a167902c02, 1'b0};
        1:       return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3febd571b28de8a1, 1'b0};
        2:       return {1'b0, 64'hbfe0000000000000, 64'h3ff0000000000000, 64'h3fefaf0fbc411148, 1'b0};
        3:       return {1'b0, 64'hbff0000000000000, 64'hbfd0000000000000, 64'h3fefda6bf622f78d, 1'b0};
        4:       return {1'b0, 64'h3ff8000000000000, 64'h3fd0000000000000, 64'h3fefe1bcda495cd7, 1'b0};
        5:       return {1'b1, 64'h3ff8000000000000, 64'hbfe0000000000000, 64'h3fd7a7a167902c02, 1'b0};
        6:       return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3febd571b28de8a1, 1'b0};
        7:       return {1'b1, 64'hbff0000000000000, 64'h3ff0000000000000, 64'h0000000000000000, 1'b0};
        8:       return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
        9:       return {1'b0, 64'h3fe0000000000000, 64'h3fe0000000000000, 64'h3fd7a7a167902c02, 1'b0};
        10:      return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3fd37b41341f4760, 1'b0};
        11:      return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3fdd344b3a803986, 1'b0};
        12:      return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
        default: $fatal(1, "Invalid LSTM vector %0d", index);
      endcase
    end
    case (index)
      0:       return {1'b1, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fe0000000000000, 1'b0};
      1:       return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fefbeeec7fac2d4, 1'b0};
      2:       return {1'b0, 64'hbfe0000000000000, 64'h3ff0000000000000, 64'h3feff7a7fa557c63, 1'b0};
      3:       return {1'b0, 64'hbff0000000000000, 64'hbfd0000000000000, 64'h3fefd5bd62237951, 1'b0};
      4:       return {1'b0, 64'h3ff8000000000000, 64'h3fd0000000000000, 64'h3fefdc7be74a44b1, 1'b0};
      5:       return {1'b1, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fe0000000000000, 1'b0};
      6:       return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fefbeeec7fac2d4, 1'b0};
      7:       return {1'b1, 64'hbff0000000000000, 64'h3ff0000000000000, 64'h3fe0000000000000, 1'b0};
      8:       return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h3fefbeeec7fac2d4, 1'b0};
      9:       return {1'b0, 64'h3fe0000000000000, 64'h3fe0000000000000, 64'h3feff8322064cde4, 1'b0};
      10:      return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3ff1bcd290812f96, 1'b0};
      11:      return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3ff1bcd290812f96, 1'b0};
      12:      return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h3fe0000000000000, 1'b0};
      default: $fatal(1, "Invalid intelligence vector %0d", index);
    endcase
  endfunction
endpackage : dnc_accelerator_intelligence_data_pkg

// Stream the controller inputs and capture its output for comparison with the expected vector.
module dnc_accelerator_intelligence_design (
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

  // Control the operation and capture the returned samples.
  logic          launch;
  // Synchronize reset and control the core input streams.
  wire           core_reset_n = rst_n && !(start && op);
  wire           valid;
  wire           complete;
  wire    [63:0] y;
  wire    [ 8:0] request;
  // Remember whether a request is awaiting completion.
  logic   [ 8:0] pending;
  integer        beat;
  // Synchronize reset and control the core input streams.
  wire    [ 8:0] send = (request | pending) & (beat[0] ? 9'h1ef : 9'h1f7);
  // A=2 selects two frames with X=[1,2,-1], L=2, R=1 and Q=[1,1].
  // Stream W by (x,l) to obtain [1,-0.5]. Only C can carry state here.
  // Return to L=1 without reset to check dimension-triggered invalidation.
  wire           wide = a == 64'h4000000000000000;
  // Track positions in the input streams.
  integer        vi;
  integer        di;
  integer        ki;
  integer        pi;
  integer        wi;
  integer        xi;
  logic   [63:0] weight;
  // Samples streamed into the selected controller.
  wire    [63:0] x_sample = !wide || xi == 1 ? a : xi == 0 ? 64'h3ff0000000000000 : 64'hbff0000000000000;
  // Choose the weight supplied at the current stream position.
  always @* begin : p_update_weight
    case (wi)
      0, 2, 4: weight = 64'h3fe0000000000000;
      1:       weight = 64'hbff0000000000000;
      3:       weight = 64'h3fd0000000000000;
      default: weight = 0;
    endcase
  end
  // Current vector or sample used by this test.
  logic [63:0] v;
  logic [63:0] d;
  // Output samples from the controller.
  wire  [63:0] k = ki == 0 ? 64'h3fd0000000000000 : 64'hbfe0000000000000;
  wire  [63:0] p = pi == 0 ? 64'h3ff0000000000000 : 64'hbfe0000000000000;

  // Stall V and D on alternating cycles. Retain requests until accepted.
  always @* begin : p_select_vector
    case (vi)
      0:       v = 64'h3fe0000000000000;
      1:       v = 64'hbfe0000000000000;
      2:       v = 64'h3ff0000000000000;
      3:       v = 64'h3ff0000000000000;
      4:       v = 64'hbff0000000000000;
      5:       v = 64'h3fd0000000000000;
      default: v = 0;
    endcase
    case (di)
      0:       d = 64'h3fd0000000000000;
      1:       d = 64'hbfd0000000000000;
      2:       d = 64'h3fe0000000000000;
      3:       d = 64'hbfd0000000000000;
      4:       d = 64'h3ff0000000000000;
      5:       d = 64'hbff0000000000000;
      6:       d = 64'hbfe0000000000000;
      7:       d = 64'h3fe0000000000000;
      8:       d = 64'h3fd0000000000000;
      9:       d = 64'h3fe0000000000000;
      10:      d = 64'hbfd0000000000000;
      11:      d = 64'h3ff0000000000000;
      default: d = 0;
    endcase
  end

  assign flag   = 0;
  assign result = y;
  assign ready  = complete;
  // Track requests until the matching response arrives.
  always @(posedge clk) begin : p_track_requests
    launch <= rst_n && start;
    if (!rst_n || start) begin
      beat    <= 0;
      wi      <= 0;
      xi      <= 0;
      vi      <= 0;
      di      <= 0;
      ki      <= 0;
      pi      <= 0;
      pending <= 0;
    end else begin
      beat    <= beat + 1;
      pending <= (pending | request) & ~send;
      if (send[0]) wi <= wi + 1;
      if (send[6]) xi <= xi + 1;
      if (send[1]) ki <= ki + 1;
      if (send[3]) vi <= vi + 1;
      if (send[4]) di <= di + 1;
      if (send[7]) pi <= pi + 1;
      if ($isunknown(request) || |(request & pending)) $fatal(1, "Invalid or repeated DNC input request");
      if (valid !== complete || (complete && (pending != 0 || di != 12 || ki != 2 || wi != (wide ? 6 : 1) ||
                                              xi != (wide ? 3 : 1) || vi != (wide ? 12 : 6) || pi != (wide ? 1 : 2))))
        $fatal(1, "Invalid DNC output or stream length");
    end
  end

  // Connect the selected device to the test driver.
  accelerator_top #(
    .USE_LSTM(dnc_accelerator_vectors_pkg::LSTM_TEST)
  ) u_dut (
    .clk           (clk),
    .rst           (core_reset_n),
    .start         (launch),
    .ready         (complete),
    .w_in_x_enable (send[0]),
    .w_in_l_enable (send[0]),
    .w_out_x_enable(),
    .w_out_l_enable(request[0]),
    .k_in_i_enable (send[1]),
    .k_in_l_enable (send[1]),
    .k_in_k_enable (send[1]),
    .k_out_i_enable(),
    .k_out_l_enable(),
    .k_out_k_enable(request[1]),
    .u_in_l_enable (send[2]),
    .u_in_p_enable (send[2]),
    .u_out_l_enable(),
    .u_out_p_enable(request[2]),
    .v_in_l_enable (send[3]),
    .v_in_s_enable (send[3]),
    .v_out_l_enable(),
    .v_out_s_enable(request[3]),
    .d_in_i_enable (send[4]),
    .d_in_l_enable (send[4]),
    .d_in_m_enable (send[4]),
    .d_out_i_enable(),
    .d_out_l_enable(),
    .d_out_m_enable(request[4]),
    .b_in_enable   (send[5]),
    .b_out_enable  (request[5]),
    .x_in_enable   (send[6]),
    .x_out_enable  (request[6]),
    .p_in_i_enable (send[7]),
    .p_in_y_enable (send[7]),
    .p_in_k_enable (send[7]),
    .p_out_i_enable(),
    .p_out_y_enable(),
    .p_out_k_enable(request[7]),
    .q_in_y_enable (send[8]),
    .q_in_l_enable (send[8]),
    .q_out_y_enable(),
    .q_out_l_enable(request[8]),
    .y_out_enable  (valid),
    .size_x_in     (wide ? 4'd3 : 4'd1),
    .size_y_in     (4'd1),
    .size_n_in     (4'd3),
    .size_w_in     (4'd1),
    .size_l_in     (wide ? 4'd2 : 4'd1),
    .size_r_in     (wide ? 4'd1 : 4'd2),
    .w_in          (wide ? weight : 64'h3ff0000000000000),
    .k_in          (wide ? 64'b0 : k),
    .u_in          (wide ? 64'b0 : 64'h3fe0000000000000),
    .v_in          (wide ? 64'b0 : v),
    .d_in          (wide ? 64'b0 : d),
    .b_in          (b),
    .x_in          (x_sample),
    .p_in          (wide ? 64'b0 : p),
    .q_in          (64'h3ff0000000000000),
    .y_out         (y)
  );
endmodule : dnc_accelerator_intelligence_design
