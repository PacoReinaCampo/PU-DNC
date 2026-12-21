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

module accelerator_trainer_lstm_testbench;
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
  wire dut1_ready;
  wire dut1_w_out_x_enable;
  wire dut1_k_out_k_enable;
  wire dut1_d_out_m_enable;
  wire dut1_u_out_p_enable;
  wire dut1_v_out_s_enable;
  wire dut1_b_out_l_enable;
  wire [63:0] dut1_w_out;
  wire [63:0] dut1_d_out;
  wire [63:0] dut1_k_out;
  wire [63:0] dut1_u_out;
  wire [63:0] dut1_v_out;
  wire [63:0] dut1_b_out;
  wire dut2_ready;
  wire dut2_w_out_x_enable;
  wire dut2_k_out_k_enable;
  wire dut2_d_out_m_enable;
  wire dut2_u_out_p_enable;
  wire dut2_v_out_s_enable;
  wire dut2_b_out_l_enable;
  wire [63:0] dut2_w_out;
  wire [63:0] dut2_d_out;
  wire [63:0] dut2_k_out;
  wire [63:0] dut2_u_out;
  wire [63:0] dut2_v_out;
  wire [63:0] dut2_b_out;
  wire dut3_ready;
  wire dut3_w_out_x_enable;
  wire dut3_k_out_k_enable;
  wire dut3_d_out_m_enable;
  wire dut3_u_out_p_enable;
  wire dut3_v_out_s_enable;
  wire dut3_b_out_l_enable;
  wire [63:0] dut3_w_out;
  wire [63:0] dut3_d_out;
  wire [63:0] dut3_k_out;
  wire [63:0] dut3_u_out;
  wire [63:0] dut3_v_out;
  wire [63:0] dut3_b_out;
  integer dut0_w_count = 0;
  integer dut0_k_count = 0;
  integer dut0_d_count = 0;
  integer dut0_v_count = 0;
  integer dut0_b_count = 0;
  integer dut0_u_count = 0;
  integer dut0_ready_count = 0;
  integer dut1_w_count = 0;
  integer dut1_k_count = 0;
  integer dut1_d_count = 0;
  integer dut1_v_count = 0;
  integer dut1_b_count = 0;
  integer dut1_u_count = 0;
  integer dut1_ready_count = 0;
  integer dut2_w_count = 0;
  integer dut2_k_count = 0;
  integer dut2_d_count = 0;
  integer dut2_v_count = 0;
  integer dut2_b_count = 0;
  integer dut2_u_count = 0;
  integer dut2_ready_count = 0;
  integer dut3_w_count = 0;
  integer dut3_k_count = 0;
  integer dut3_d_count = 0;
  integer dut3_v_count = 0;
  integer dut3_b_count = 0;
  integer dut3_u_count = 0;
  integer dut3_ready_count = 0;

  always #5 CLK = ~CLK;

  accelerator_activation_trainer dut0 (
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
    .A_IN_T_ENABLE(valid),
    .A_IN_L_ENABLE(valid),
    .A_OUT_T_ENABLE(),
    .A_OUT_L_ENABLE(),
    .I_IN_T_ENABLE(valid),
    .I_IN_L_ENABLE(valid),
    .I_OUT_T_ENABLE(),
    .I_OUT_L_ENABLE(),
    .S_IN_T_ENABLE(valid),
    .S_IN_L_ENABLE(valid),
    .S_OUT_T_ENABLE(),
    .S_OUT_L_ENABLE(),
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
    .A_IN(64'h3fe0000000000000),
    .I_IN(64'h3fe0000000000000),
    .S_IN(sample_in),
    .W_OUT(dut0_w_out),
    .D_OUT(dut0_d_out),
    .K_OUT(dut0_k_out),
    .U_OUT(dut0_u_out),
    .V_OUT(dut0_v_out),
    .B_OUT(dut0_b_out)
  );

  accelerator_forget_trainer dut1 (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(dut1_ready),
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
    .F_IN_T_ENABLE(valid),
    .F_IN_L_ENABLE(valid),
    .F_OUT_T_ENABLE(),
    .F_OUT_L_ENABLE(),
    .S_IN_T_ENABLE(valid),
    .S_IN_L_ENABLE(valid),
    .S_OUT_T_ENABLE(),
    .S_OUT_L_ENABLE(),
    .W_OUT_L_ENABLE(),
    .W_OUT_X_ENABLE(dut1_w_out_x_enable),
    .K_OUT_L_ENABLE(),
    .K_OUT_I_ENABLE(),
    .K_OUT_K_ENABLE(dut1_k_out_k_enable),
    .D_OUT_L_ENABLE(),
    .D_OUT_I_ENABLE(),
    .D_OUT_M_ENABLE(dut1_d_out_m_enable),
    .U_OUT_L_ENABLE(),
    .U_OUT_P_ENABLE(dut1_u_out_p_enable),
    .V_OUT_L_ENABLE(),
    .V_OUT_S_ENABLE(dut1_v_out_s_enable),
    .B_OUT_L_ENABLE(dut1_b_out_l_enable),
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
    .F_IN(64'h3fe0000000000000),
    .S_IN(sample_in),
    .W_OUT(dut1_w_out),
    .D_OUT(dut1_d_out),
    .K_OUT(dut1_k_out),
    .U_OUT(dut1_u_out),
    .V_OUT(dut1_v_out),
    .B_OUT(dut1_b_out)
  );

  accelerator_input_trainer dut2 (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(dut2_ready),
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
    .A_IN_T_ENABLE(valid),
    .A_IN_L_ENABLE(valid),
    .A_OUT_T_ENABLE(),
    .A_OUT_L_ENABLE(),
    .I_IN_T_ENABLE(valid),
    .I_IN_L_ENABLE(valid),
    .I_OUT_T_ENABLE(),
    .I_OUT_L_ENABLE(),
    .S_IN_T_ENABLE(valid),
    .S_IN_L_ENABLE(valid),
    .S_OUT_T_ENABLE(),
    .S_OUT_L_ENABLE(),
    .W_OUT_L_ENABLE(),
    .W_OUT_X_ENABLE(dut2_w_out_x_enable),
    .K_OUT_L_ENABLE(),
    .K_OUT_I_ENABLE(),
    .K_OUT_K_ENABLE(dut2_k_out_k_enable),
    .D_OUT_L_ENABLE(),
    .D_OUT_I_ENABLE(),
    .D_OUT_M_ENABLE(dut2_d_out_m_enable),
    .U_OUT_L_ENABLE(),
    .U_OUT_P_ENABLE(dut2_u_out_p_enable),
    .V_OUT_L_ENABLE(),
    .V_OUT_S_ENABLE(dut2_v_out_s_enable),
    .B_OUT_L_ENABLE(dut2_b_out_l_enable),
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
    .A_IN(64'h3fe0000000000000),
    .I_IN(64'h3fe0000000000000),
    .S_IN(sample_in),
    .W_OUT(dut2_w_out),
    .D_OUT(dut2_d_out),
    .K_OUT(dut2_k_out),
    .U_OUT(dut2_u_out),
    .V_OUT(dut2_v_out),
    .B_OUT(dut2_b_out)
  );

  accelerator_output_trainer dut3 (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(dut3_ready),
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
    .A_IN_T_ENABLE(valid),
    .A_IN_L_ENABLE(valid),
    .A_OUT_T_ENABLE(),
    .A_OUT_L_ENABLE(),
    .O_IN_T_ENABLE(valid),
    .O_IN_L_ENABLE(valid),
    .O_OUT_T_ENABLE(),
    .O_OUT_L_ENABLE(),
    .W_OUT_L_ENABLE(),
    .W_OUT_X_ENABLE(dut3_w_out_x_enable),
    .K_OUT_L_ENABLE(),
    .K_OUT_I_ENABLE(),
    .K_OUT_K_ENABLE(dut3_k_out_k_enable),
    .D_OUT_L_ENABLE(),
    .D_OUT_I_ENABLE(),
    .D_OUT_M_ENABLE(dut3_d_out_m_enable),
    .U_OUT_L_ENABLE(),
    .U_OUT_P_ENABLE(dut3_u_out_p_enable),
    .V_OUT_L_ENABLE(),
    .V_OUT_S_ENABLE(dut3_v_out_s_enable),
    .B_OUT_L_ENABLE(dut3_b_out_l_enable),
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
    .A_IN(64'h3fe0000000000000),
    .O_IN(64'h3fe0000000000000),
    .W_OUT(dut3_w_out),
    .D_OUT(dut3_d_out),
    .K_OUT(dut3_k_out),
    .U_OUT(dut3_u_out),
    .V_OUT(dut3_v_out),
    .B_OUT(dut3_b_out)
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
        if (dut0_w_count == 0 && dut0_w_out !== 64'h3ff8000000000000) $fatal(1, "accelerator_activation_trainer W[0] %h", dut0_w_out);
        dut0_w_count = dut0_w_count + 1;
      end
      if (dut0_k_out_k_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'h4002000000000000) $fatal(1, "accelerator_activation_trainer K[0] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_d_out_m_enable) begin
        if (dut0_d_count == 0 && dut0_d_out !== 64'h4008000000000000) $fatal(1, "accelerator_activation_trainer D[0] %h", dut0_d_out);
        dut0_d_count = dut0_d_count + 1;
      end
      if (dut0_v_out_s_enable) begin
        if (dut0_v_count == 0 && dut0_v_out !== 64'h400e000000000000) $fatal(1, "accelerator_activation_trainer V[0] %h", dut0_v_out);
        dut0_v_count = dut0_v_count + 1;
      end
      if (dut0_b_out_l_enable) begin
        if (dut0_b_count == 0 && dut0_b_out !== 64'h3fe8000000000000) $fatal(1, "accelerator_activation_trainer B[0] %h", dut0_b_out);
        dut0_b_count = dut0_b_count + 1;
      end
      if (dut0_u_out_p_enable) begin
        if (dut0_u_count == 0 && dut0_u_out !== 64'h3ff2000000000000) $fatal(1, "accelerator_activation_trainer U[0] %h", dut0_u_out);
        dut0_u_count = dut0_u_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
      if (dut1_w_out_x_enable) begin
        if (dut1_w_count == 0 && dut1_w_out !== 64'h3ff8000000000000) $fatal(1, "accelerator_forget_trainer W[0] %h", dut1_w_out);
        dut1_w_count = dut1_w_count + 1;
      end
      if (dut1_k_out_k_enable) begin
        if (dut1_k_count == 0 && dut1_k_out !== 64'h4002000000000000) $fatal(1, "accelerator_forget_trainer K[0] %h", dut1_k_out);
        dut1_k_count = dut1_k_count + 1;
      end
      if (dut1_d_out_m_enable) begin
        if (dut1_d_count == 0 && dut1_d_out !== 64'h4008000000000000) $fatal(1, "accelerator_forget_trainer D[0] %h", dut1_d_out);
        dut1_d_count = dut1_d_count + 1;
      end
      if (dut1_v_out_s_enable) begin
        if (dut1_v_count == 0 && dut1_v_out !== 64'h400e000000000000) $fatal(1, "accelerator_forget_trainer V[0] %h", dut1_v_out);
        dut1_v_count = dut1_v_count + 1;
      end
      if (dut1_b_out_l_enable) begin
        if (dut1_b_count == 0 && dut1_b_out !== 64'h3fe8000000000000) $fatal(1, "accelerator_forget_trainer B[0] %h", dut1_b_out);
        dut1_b_count = dut1_b_count + 1;
      end
      if (dut1_u_out_p_enable) begin
        if (dut1_u_count == 0 && dut1_u_out !== 64'h3ff4000000000000) $fatal(1, "accelerator_forget_trainer U[0] %h", dut1_u_out);
        dut1_u_count = dut1_u_count + 1;
      end
      if (dut1_ready) begin
        dut1_ready_count = dut1_ready_count + 1;
      end
      if (dut2_w_out_x_enable) begin
        if (dut2_w_count == 0 && dut2_w_out !== 64'h3fe0000000000000) $fatal(1, "accelerator_input_trainer W[0] %h", dut2_w_out);
        dut2_w_count = dut2_w_count + 1;
      end
      if (dut2_k_out_k_enable) begin
        if (dut2_k_count == 0 && dut2_k_out !== 64'h3fe8000000000000) $fatal(1, "accelerator_input_trainer K[0] %h", dut2_k_out);
        dut2_k_count = dut2_k_count + 1;
      end
      if (dut2_d_out_m_enable) begin
        if (dut2_d_count == 0 && dut2_d_out !== 64'h3ff0000000000000) $fatal(1, "accelerator_input_trainer D[0] %h", dut2_d_out);
        dut2_d_count = dut2_d_count + 1;
      end
      if (dut2_v_out_s_enable) begin
        if (dut2_v_count == 0 && dut2_v_out !== 64'h3ff4000000000000) $fatal(1, "accelerator_input_trainer V[0] %h", dut2_v_out);
        dut2_v_count = dut2_v_count + 1;
      end
      if (dut2_b_out_l_enable) begin
        if (dut2_b_count == 0 && dut2_b_out !== 64'h3fd0000000000000) $fatal(1, "accelerator_input_trainer B[0] %h", dut2_b_out);
        dut2_b_count = dut2_b_count + 1;
      end
      if (dut2_u_out_p_enable) begin
        if (dut2_u_count == 0 && dut2_u_out !== 64'h3fd8000000000000) $fatal(1, "accelerator_input_trainer U[0] %h", dut2_u_out);
        dut2_u_count = dut2_u_count + 1;
      end
      if (dut2_ready) begin
        dut2_ready_count = dut2_ready_count + 1;
      end
      if (dut3_w_out_x_enable) begin
        if (dut3_w_count == 0 && dut3_w_out !== 64'h3fdd9353d7568aec) $fatal(1, "accelerator_output_trainer W[0] %h", dut3_w_out);
        dut3_w_count = dut3_w_count + 1;
      end
      if (dut3_k_out_k_enable) begin
        if (dut3_k_count == 0 && dut3_k_out !== 64'h3fe62e7ee180e831) $fatal(1, "accelerator_output_trainer K[0] %h", dut3_k_out);
        dut3_k_count = dut3_k_count + 1;
      end
      if (dut3_d_out_m_enable) begin
        if (dut3_d_count == 0 && dut3_d_out !== 64'h3fed9353d7568aec) $fatal(1, "accelerator_output_trainer D[0] %h", dut3_d_out);
        dut3_d_count = dut3_d_count + 1;
      end
      if (dut3_v_out_s_enable) begin
        if (dut3_v_count == 0 && dut3_v_out !== 64'h3ff27c14669616d4) $fatal(1, "accelerator_output_trainer V[0] %h", dut3_v_out);
        dut3_v_count = dut3_v_count + 1;
      end
      if (dut3_b_out_l_enable) begin
        if (dut3_b_count == 0 && dut3_b_out !== 64'h3fcd9353d7568aec) $fatal(1, "accelerator_output_trainer B[0] %h", dut3_b_out);
        dut3_b_count = dut3_b_count + 1;
      end
      if (dut3_u_out_p_enable) begin
        if (dut3_u_count == 0 && dut3_u_out !== 64'h3fd62e7ee180e831) $fatal(1, "accelerator_output_trainer U[0] %h", dut3_u_out);
        dut3_u_count = dut3_u_count + 1;
      end
      if (dut3_ready) begin
        dut3_ready_count = dut3_ready_count + 1;
      end
    end
    if (dut0_w_count != 1) $fatal(1, "accelerator_activation_trainer W count %0d", dut0_w_count);
    if (dut0_k_count != 1) $fatal(1, "accelerator_activation_trainer K count %0d", dut0_k_count);
    if (dut0_d_count != 1) $fatal(1, "accelerator_activation_trainer D count %0d", dut0_d_count);
    if (dut0_v_count != 1) $fatal(1, "accelerator_activation_trainer V count %0d", dut0_v_count);
    if (dut0_b_count != 1) $fatal(1, "accelerator_activation_trainer B count %0d", dut0_b_count);
    if (dut0_u_count != 1) $fatal(1, "accelerator_activation_trainer U count %0d", dut0_u_count);
    if (dut0_ready_count != 1) $fatal(1, "accelerator_activation_trainer READY count %0d", dut0_ready_count);
    if (dut1_w_count != 1) $fatal(1, "accelerator_forget_trainer W count %0d", dut1_w_count);
    if (dut1_k_count != 1) $fatal(1, "accelerator_forget_trainer K count %0d", dut1_k_count);
    if (dut1_d_count != 1) $fatal(1, "accelerator_forget_trainer D count %0d", dut1_d_count);
    if (dut1_v_count != 1) $fatal(1, "accelerator_forget_trainer V count %0d", dut1_v_count);
    if (dut1_b_count != 1) $fatal(1, "accelerator_forget_trainer B count %0d", dut1_b_count);
    if (dut1_u_count != 1) $fatal(1, "accelerator_forget_trainer U count %0d", dut1_u_count);
    if (dut1_ready_count != 1) $fatal(1, "accelerator_forget_trainer READY count %0d", dut1_ready_count);
    if (dut2_w_count != 1) $fatal(1, "accelerator_input_trainer W count %0d", dut2_w_count);
    if (dut2_k_count != 1) $fatal(1, "accelerator_input_trainer K count %0d", dut2_k_count);
    if (dut2_d_count != 1) $fatal(1, "accelerator_input_trainer D count %0d", dut2_d_count);
    if (dut2_v_count != 1) $fatal(1, "accelerator_input_trainer V count %0d", dut2_v_count);
    if (dut2_b_count != 1) $fatal(1, "accelerator_input_trainer B count %0d", dut2_b_count);
    if (dut2_u_count != 1) $fatal(1, "accelerator_input_trainer U count %0d", dut2_u_count);
    if (dut2_ready_count != 1) $fatal(1, "accelerator_input_trainer READY count %0d", dut2_ready_count);
    if (dut3_w_count != 1) $fatal(1, "accelerator_output_trainer W count %0d", dut3_w_count);
    if (dut3_k_count != 1) $fatal(1, "accelerator_output_trainer K count %0d", dut3_k_count);
    if (dut3_d_count != 1) $fatal(1, "accelerator_output_trainer D count %0d", dut3_d_count);
    if (dut3_v_count != 1) $fatal(1, "accelerator_output_trainer V count %0d", dut3_v_count);
    if (dut3_b_count != 1) $fatal(1, "accelerator_output_trainer B count %0d", dut3_b_count);
    if (dut3_u_count != 1) $fatal(1, "accelerator_output_trainer U count %0d", dut3_u_count);
    if (dut3_ready_count != 1) $fatal(1, "accelerator_output_trainer READY count %0d", dut3_ready_count);
    $display("PASS accelerator_trainer_lstm_testbench");
    $finish;
  end
endmodule
