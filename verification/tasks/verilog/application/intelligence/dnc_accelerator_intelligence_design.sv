`timescale 1ns/1ps

package dnc_accelerator_intelligence_data;
  import dnc_accelerator_vectors::*;
  // Three memory slots, two read heads and one output. A = X, B = bias.
  // OP clears recurrent state before START. Replaying a prefix checks reset.
  // Expected Y = H + R[0] - R[1]/2, rounded after each binary64 operation.
  // The hidden preactivation is X + B + Hprev/2 + K*R + V*XI + D*RHO.
  localparam int COUNT = 13;
  localparam int TOLERANCE = 0;

  function automatic vector_t get_vector(input int index);
    // Shared gates. The first five frames retain C, then restart and replay.
    if (LSTM_TEST) begin
      case (index)
        0: return {1'b1, 64'h3ff8000000000000, 64'hbfe0000000000000, 64'h3fd7a7a167902c02, 1'b0};
        1: return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3febd571b28de8a1, 1'b0};
        2: return {1'b0, 64'hbfe0000000000000, 64'h3ff0000000000000, 64'h3fefaf0fbc411148, 1'b0};
        3: return {1'b0, 64'hbff0000000000000, 64'hbfd0000000000000, 64'h3fefda6bf622f78d, 1'b0};
        4: return {1'b0, 64'h3ff8000000000000, 64'h3fd0000000000000, 64'h3fefe1bcda495cd7, 1'b0};
        5: return {1'b1, 64'h3ff8000000000000, 64'hbfe0000000000000, 64'h3fd7a7a167902c02, 1'b0};
        6: return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3febd571b28de8a1, 1'b0};
        7: return {1'b1, 64'hbff0000000000000, 64'h3ff0000000000000, 64'h0000000000000000, 1'b0};
        8: return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
        9: return {1'b0, 64'h3fe0000000000000, 64'h3fe0000000000000, 64'h3fd7a7a167902c02, 1'b0};
        10: return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3fd37b41341f4760, 1'b0};
        11: return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3fdd344b3a803986, 1'b0};
        12: return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h0000000000000000, 1'b0};
        default: $fatal(1, "Invalid LSTM vector %0d", index);
      endcase
    end
    case (index)
      0: return {1'b1, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fe0000000000000, 1'b0};
      1: return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fefbeeec7fac2d4, 1'b0};
      2: return {1'b0, 64'hbfe0000000000000, 64'h3ff0000000000000, 64'h3feff7a7fa557c63, 1'b0};
      3: return {1'b0, 64'hbff0000000000000, 64'hbfd0000000000000, 64'h3fefd5bd62237951, 1'b0};
      4: return {1'b0, 64'h3ff8000000000000, 64'h3fd0000000000000, 64'h3fefdc7be74a44b1, 1'b0};
      5: return {1'b1, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fe0000000000000, 1'b0};
      6: return {1'b0, 64'h3fe0000000000000, 64'hbfe0000000000000, 64'h3fefbeeec7fac2d4, 1'b0};
      7: return {1'b1, 64'hbff0000000000000, 64'h3ff0000000000000, 64'h3fe0000000000000, 1'b0};
      8: return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h3fefbeeec7fac2d4, 1'b0};
      9: return {1'b0, 64'h3fe0000000000000, 64'h3fe0000000000000, 64'h3feff8322064cde4, 1'b0};
      10: return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3ff1bcd290812f96, 1'b0};
      11: return {1'b0, 64'h4000000000000000, 64'h0000000000000000, 64'h3ff1bcd290812f96, 1'b0};
      12: return {1'b0, 64'h0000000000000000, 64'h0000000000000000, 64'h3fe0000000000000, 1'b0};
      default: $fatal(1, "Invalid intelligence vector %0d", index);
    endcase
  endfunction
endpackage

module dnc_accelerator_intelligence_design (
  input logic clk, rst_n, start, op,
  input logic [63:0] a, b,
  output logic ready,
  output logic [63:0] result,
  output logic flag
);

  logic launch;
  wire core_reset_n = rst_n && !(start && op);
  wire valid, complete;
  wire [63:0] y;
  wire [8:0] request;
  logic [8:0] pending;
  integer beat;
  wire [8:0] send = (request | pending) & (beat[0] ? 9'h1ef : 9'h1f7);
  // A=2 selects two frames with X=[1,2,-1], L=2, R=1 and Q=[1,1].
  // Stream W by (x,l) to obtain [1,-0.5]. Only C can carry state here.
  // Return to L=1 without reset to check dimension-triggered invalidation.
  wire wide = a == 64'h4000000000000000;
  integer vi, di, ki, pi, wi, xi;
  logic [63:0] weight;
  wire [63:0] x_sample = !wide || xi == 1 ? a :
                         xi == 0 ? 64'h3ff0000000000000 : 64'hbff0000000000000;
  always @* begin
    case (wi)
      0, 2, 4: weight = 64'h3fe0000000000000;
      1: weight = 64'hbff0000000000000;
      3: weight = 64'h3fd0000000000000;
      default: weight = 0;
    endcase
  end
  logic [63:0] v, d;
  wire [63:0] k = ki == 0 ? 64'h3fd0000000000000 : 64'hbfe0000000000000;
  wire [63:0] p = pi == 0 ? 64'h3ff0000000000000 : 64'hbfe0000000000000;

  // Stall V and D on alternating cycles. Retain requests until accepted.
  always @* begin
    case (vi)
      0: v = 64'h3fe0000000000000;
      1: v = 64'hbfe0000000000000;
      2: v = 64'h3ff0000000000000;
      3: v = 64'h3ff0000000000000;
      4: v = 64'hbff0000000000000;
      5: v = 64'h3fd0000000000000;
      default: v = 0;
    endcase
    case (di)
      0: d = 64'h3fd0000000000000;
      1: d = 64'hbfd0000000000000;
      2: d = 64'h3fe0000000000000;
      3: d = 64'hbfd0000000000000;
      4: d = 64'h3ff0000000000000;
      5: d = 64'hbff0000000000000;
      6: d = 64'hbfe0000000000000;
      7: d = 64'h3fe0000000000000;
      8: d = 64'h3fd0000000000000;
      9: d = 64'h3fe0000000000000;
      10: d = 64'hbfd0000000000000;
      11: d = 64'h3ff0000000000000;
      default: d = 0;
    endcase
  end

  assign flag = 0;
  assign result = y;
  assign ready = complete;
  always @(posedge clk) begin
    launch <= rst_n && start;
    if (!rst_n || start) begin
      beat <= 0;
      wi <= 0;
      xi <= 0;
      vi <= 0;
      di <= 0;
      ki <= 0;
      pi <= 0;
      pending <= 0;
    end else begin
      beat <= beat + 1;
      pending <= (pending | request) & ~send;
      if (send[0]) wi <= wi + 1;
      if (send[6]) xi <= xi + 1;
      if (send[1]) ki <= ki + 1;
      if (send[3]) vi <= vi + 1;
      if (send[4]) di <= di + 1;
      if (send[7]) pi <= pi + 1;
      if ($isunknown(request) || |(request & pending))
        $fatal(1, "Invalid or repeated DNC input request");
      if (valid !== complete || (complete && (pending != 0 || di != 12 || ki != 2 ||
          wi != (wide ? 6 : 1) || xi != (wide ? 3 : 1) ||
          vi != (wide ? 12 : 6) || pi != (wide ? 1 : 2))))
        $fatal(1, "Invalid DNC output or stream length");
    end
  end

  accelerator_top #(.USE_LSTM(dnc_accelerator_vectors::LSTM_TEST)) dut (
    .CLK(clk),
    .RST(core_reset_n),
    .START(launch),
    .READY(complete),
    .W_IN_X_ENABLE(send[0]),
    .W_IN_L_ENABLE(send[0]),
    .W_OUT_X_ENABLE(),
    .W_OUT_L_ENABLE(request[0]),
    .K_IN_I_ENABLE(send[1]),
    .K_IN_L_ENABLE(send[1]),
    .K_IN_K_ENABLE(send[1]),
    .K_OUT_I_ENABLE(),
    .K_OUT_L_ENABLE(),
    .K_OUT_K_ENABLE(request[1]),
    .U_IN_L_ENABLE(send[2]),
    .U_IN_P_ENABLE(send[2]),
    .U_OUT_L_ENABLE(),
    .U_OUT_P_ENABLE(request[2]),
    .V_IN_L_ENABLE(send[3]),
    .V_IN_S_ENABLE(send[3]),
    .V_OUT_L_ENABLE(),
    .V_OUT_S_ENABLE(request[3]),
    .D_IN_I_ENABLE(send[4]),
    .D_IN_L_ENABLE(send[4]),
    .D_IN_M_ENABLE(send[4]),
    .D_OUT_I_ENABLE(),
    .D_OUT_L_ENABLE(),
    .D_OUT_M_ENABLE(request[4]),
    .B_IN_ENABLE(send[5]),
    .B_OUT_ENABLE(request[5]),
    .X_IN_ENABLE(send[6]),
    .X_OUT_ENABLE(request[6]),
    .P_IN_I_ENABLE(send[7]),
    .P_IN_Y_ENABLE(send[7]),
    .P_IN_K_ENABLE(send[7]),
    .P_OUT_I_ENABLE(),
    .P_OUT_Y_ENABLE(),
    .P_OUT_K_ENABLE(request[7]),
    .Q_IN_Y_ENABLE(send[8]),
    .Q_IN_L_ENABLE(send[8]),
    .Q_OUT_Y_ENABLE(),
    .Q_OUT_L_ENABLE(request[8]),
    .Y_OUT_ENABLE(valid),
    .SIZE_X_IN(wide ? 4'd3 : 4'd1),
    .SIZE_Y_IN(4'd1),
    .SIZE_N_IN(4'd3),
    .SIZE_W_IN(4'd1),
    .SIZE_L_IN(wide ? 4'd2 : 4'd1),
    .SIZE_R_IN(wide ? 4'd1 : 4'd2),
    .W_IN(wide ? weight : 64'h3ff0000000000000),
    .K_IN(wide ? 64'b0 : k),
    .U_IN(wide ? 64'b0 : 64'h3fe0000000000000),
    .V_IN(wide ? 64'b0 : v),
    .D_IN(wide ? 64'b0 : d),
    .B_IN(b),
    .X_IN(x_sample),
    .P_IN(wide ? 64'b0 : p),
    .Q_IN(64'h3ff0000000000000),
    .Y_OUT(y)
  );
endmodule
