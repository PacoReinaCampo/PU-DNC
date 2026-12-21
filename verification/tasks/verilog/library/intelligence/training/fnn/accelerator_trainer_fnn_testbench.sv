////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              Peripheral-NTM for MPSoC                                      //
//              Neural Turing Machine for MPSoC                               //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2020-2021 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

module accelerator_trainer_fnn_testbench;
  import accelerator_core_verilog_pkg::*;

  // Unit dimensions. H and S ramp from 1 to 3, gate inputs are 0.5. dU uses H(t-1).
  logic CLK = 0, RST = 0, START = 0, valid = 0;
  logic [63:0] sample_in = 0;
  wire dut0_ready;
  wire dut0_w_out_x_enable;
  wire dut0_k_out_k_enable;
  wire dut0_d_out_m_enable;
  wire dut0_u_out_p_enable;
  wire dut0_v_out_s_enable;
  wire dut0_b_out_l_enable;
  wire [63:0] dut0_w_out;
  wire [63:0] dut0_d_out;
  wire [63:0] dut0_k_out;
  wire [63:0] dut0_u_out;
  wire [63:0] dut0_v_out;
  wire [63:0] dut0_b_out;
  integer dut0_w_count = 0;
  integer dut0_k_count = 0;
  integer dut0_d_count = 0;
  integer dut0_v_count = 0;
  integer dut0_b_count = 0;
  integer dut0_u_count = 0;
  integer dut0_ready_count = 0;

  always #5 CLK = ~CLK;

  accelerator_trainer dut0 (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(dut0_ready),
    .X_IN_T_ENABLE(valid),
    .X_IN_X_ENABLE(valid),
    .X_OUT_T_ENABLE(),
    .X_OUT_X_ENABLE(),
    .R_IN_T_ENABLE(valid),
    .R_IN_I_ENABLE(valid),
    .R_IN_K_ENABLE(valid),
    .R_OUT_T_ENABLE(),
    .R_OUT_I_ENABLE(),
    .R_OUT_K_ENABLE(),
    .RHO_IN_T_ENABLE(valid),
    .RHO_IN_I_ENABLE(valid),
    .RHO_IN_M_ENABLE(valid),
    .RHO_OUT_T_ENABLE(),
    .RHO_OUT_I_ENABLE(),
    .RHO_OUT_M_ENABLE(),
    .XI_IN_T_ENABLE(valid),
    .XI_IN_S_ENABLE(valid),
    .XI_OUT_T_ENABLE(),
    .XI_OUT_S_ENABLE(),
    .H_IN_T_ENABLE(valid),
    .H_IN_L_ENABLE(valid),
    .H_OUT_T_ENABLE(),
    .H_OUT_L_ENABLE(),
    .W_OUT_L_ENABLE(),
    .W_OUT_X_ENABLE(dut0_w_out_x_enable),
    .K_OUT_L_ENABLE(),
    .K_OUT_I_ENABLE(),
    .K_OUT_K_ENABLE(dut0_k_out_k_enable),
    .D_OUT_L_ENABLE(),
    .D_OUT_I_ENABLE(),
    .D_OUT_M_ENABLE(dut0_d_out_m_enable),
    .U_OUT_L_ENABLE(),
    .U_OUT_P_ENABLE(dut0_u_out_p_enable),
    .V_OUT_L_ENABLE(),
    .V_OUT_S_ENABLE(dut0_v_out_s_enable),
    .B_OUT_L_ENABLE(dut0_b_out_l_enable),
    .SIZE_T_IN(4'd3),
    .SIZE_X_IN(4'd1),
    .SIZE_W_IN(4'd1),
    .SIZE_L_IN(4'd1),
    .SIZE_R_IN(4'd1),
    .SIZE_S_IN(4'd1),
    .SIZE_M_IN(4'd1),
    .X_IN(64'h4000000000000000),
    .R_IN(64'h4008000000000000),
    .RHO_IN(64'h4010000000000000),
    .XI_IN(64'h4014000000000000),
    .H_IN(sample_in),
    .W_OUT(dut0_w_out),
    .D_OUT(dut0_d_out),
    .K_OUT(dut0_k_out),
    .U_OUT(dut0_u_out),
    .V_OUT(dut0_v_out),
    .B_OUT(dut0_b_out)
  );

  initial begin
    repeat (2) @(negedge CLK);
    RST = 1;
    START = 1;
    @(negedge CLK);
    START = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 3;
      case (cycle)
        0: sample_in = 64'h3ff0000000000000;
        2: sample_in = 64'h4000000000000000;
        3: sample_in = 64'h4008000000000000;
        default: sample_in = 0;
      endcase
      @(negedge CLK);
      if (dut0_w_out_x_enable) begin
        if (dut0_w_count == 0 && dut0_w_out !== 64'h4010000000000000) $fatal(1, "accelerator_trainer W[0] %h", dut0_w_out);
        dut0_w_count = dut0_w_count + 1;
      end
      if (dut0_k_out_k_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'h4018000000000000) $fatal(1, "accelerator_trainer K[0] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_d_out_m_enable) begin
        if (dut0_d_count == 0 && dut0_d_out !== 64'h4020000000000000) $fatal(1, "accelerator_trainer D[0] %h", dut0_d_out);
        dut0_d_count = dut0_d_count + 1;
      end
      if (dut0_v_out_s_enable) begin
        if (dut0_v_count == 0 && dut0_v_out !== 64'h4024000000000000) $fatal(1, "accelerator_trainer V[0] %h", dut0_v_out);
        dut0_v_count = dut0_v_count + 1;
      end
      if (dut0_b_out_l_enable) begin
        if (dut0_b_count == 0 && dut0_b_out !== 64'h4000000000000000) $fatal(1, "accelerator_trainer B[0] %h", dut0_b_out);
        dut0_b_count = dut0_b_count + 1;
      end
      if (dut0_u_out_p_enable) begin
        if (dut0_u_count == 0 && dut0_u_out !== 64'h4008000000000000) $fatal(1, "accelerator_trainer U[0] %h", dut0_u_out);
        dut0_u_count = dut0_u_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
    end
    if (dut0_w_count != 1) $fatal(1, "accelerator_trainer W count %0d", dut0_w_count);
    if (dut0_k_count != 1) $fatal(1, "accelerator_trainer K count %0d", dut0_k_count);
    if (dut0_d_count != 1) $fatal(1, "accelerator_trainer D count %0d", dut0_d_count);
    if (dut0_v_count != 1) $fatal(1, "accelerator_trainer V count %0d", dut0_v_count);
    if (dut0_b_count != 1) $fatal(1, "accelerator_trainer B count %0d", dut0_b_count);
    if (dut0_u_count != 1) $fatal(1, "accelerator_trainer U count %0d", dut0_u_count);
    if (dut0_ready_count != 1) $fatal(1, "accelerator_trainer READY count %0d", dut0_ready_count);
    $display("PASS accelerator_trainer_fnn_testbench");
    $finish;
  end
endmodule
