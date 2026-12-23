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

// Sample trainer lstm outputs on falling edges and check data and completion counts.
module accelerator_trainer_lstm_testbench;
  import accelerator_core_verilog_pkg::*;

  // Unit dimensions. H and S ramp from 1 to 3, gate inputs are 0.5. dU uses H(t-1).
  logic          clk = 0;
  logic          rst = 0;
  logic          start = 0;
  logic          valid = 0;
  logic   [63:0] sample_in = 0;
  // Completion signal returned by the selected operation.
  wire           dut0_ready;
  wire           dut0_w_out_x_enable;
  wire           dut0_k_out_k_enable;
  wire           dut0_d_out_m_enable;
  wire           dut0_u_out_p_enable;
  wire           dut0_v_out_s_enable;
  wire           dut0_b_out_l_enable;
  wire    [63:0] dut0_w_out;
  wire    [63:0] dut0_d_out;
  wire    [63:0] dut0_k_out;
  wire    [63:0] dut0_u_out;
  wire    [63:0] dut0_v_out;
  wire    [63:0] dut0_b_out;
  wire           dut1_ready;
  wire           dut1_w_out_x_enable;
  wire           dut1_k_out_k_enable;
  wire           dut1_d_out_m_enable;
  wire           dut1_u_out_p_enable;
  wire           dut1_v_out_s_enable;
  wire           dut1_b_out_l_enable;
  wire    [63:0] dut1_w_out;
  wire    [63:0] dut1_d_out;
  wire    [63:0] dut1_k_out;
  wire    [63:0] dut1_u_out;
  wire    [63:0] dut1_v_out;
  wire    [63:0] dut1_b_out;
  wire           dut2_ready;
  wire           dut2_w_out_x_enable;
  wire           dut2_k_out_k_enable;
  wire           dut2_d_out_m_enable;
  wire           dut2_u_out_p_enable;
  wire           dut2_v_out_s_enable;
  wire           dut2_b_out_l_enable;
  wire    [63:0] dut2_w_out;
  wire    [63:0] dut2_d_out;
  wire    [63:0] dut2_k_out;
  wire    [63:0] dut2_u_out;
  wire    [63:0] dut2_v_out;
  wire    [63:0] dut2_b_out;
  wire           dut3_ready;
  wire           dut3_w_out_x_enable;
  wire           dut3_k_out_k_enable;
  wire           dut3_d_out_m_enable;
  wire           dut3_u_out_p_enable;
  wire           dut3_v_out_s_enable;
  wire           dut3_b_out_l_enable;
  wire    [63:0] dut3_w_out;
  wire    [63:0] dut3_d_out;
  wire    [63:0] dut3_k_out;
  wire    [63:0] dut3_u_out;
  wire    [63:0] dut3_v_out;
  wire    [63:0] dut3_b_out;
  // Count accepted outputs and completion pulses from the device.
  integer        dut0_w_count = 0;
  integer        dut0_k_count = 0;
  integer        dut0_d_count = 0;
  integer        dut0_v_count = 0;
  integer        dut0_b_count = 0;
  integer        dut0_u_count = 0;
  integer        dut0_ready_count = 0;
  integer        dut1_w_count = 0;
  integer        dut1_k_count = 0;
  integer        dut1_d_count = 0;
  integer        dut1_v_count = 0;
  integer        dut1_b_count = 0;
  integer        dut1_u_count = 0;
  integer        dut1_ready_count = 0;
  integer        dut2_w_count = 0;
  integer        dut2_k_count = 0;
  integer        dut2_d_count = 0;
  integer        dut2_v_count = 0;
  integer        dut2_b_count = 0;
  integer        dut2_u_count = 0;
  integer        dut2_ready_count = 0;
  integer        dut3_w_count = 0;
  integer        dut3_k_count = 0;
  integer        dut3_d_count = 0;
  integer        dut3_v_count = 0;
  integer        dut3_b_count = 0;
  integer        dut3_u_count = 0;
  integer        dut3_ready_count = 0;

  // Clock the fixture until the test completes.
  always begin : p_update_clk
    #5 clk = ~clk;
  end

  // Connect the activation trainer to the test fixture.
  accelerator_activation_trainer u_activation_trainer (
    .clk             (clk),
    .rst             (rst),
    .start           (start),
    .ready           (dut0_ready),
    .x_in_t_enable   (valid),
    .x_in_x_enable   (valid),
    .x_out_t_enable  (),
    .x_out_x_enable  (),
    .r_in_t_enable   (valid),
    .r_in_i_enable   (valid),
    .r_in_k_enable   (valid),
    .r_out_t_enable  (),
    .r_out_i_enable  (),
    .r_out_k_enable  (),
    .rho_in_t_enable (valid),
    .rho_in_i_enable (valid),
    .rho_in_m_enable (valid),
    .rho_out_t_enable(),
    .rho_out_i_enable(),
    .rho_out_m_enable(),
    .xi_in_t_enable  (valid),
    .xi_in_s_enable  (valid),
    .xi_out_t_enable (),
    .xi_out_s_enable (),
    .h_in_t_enable   (valid),
    .h_in_l_enable   (valid),
    .h_out_t_enable  (),
    .h_out_l_enable  (),
    .a_in_t_enable   (valid),
    .a_in_l_enable   (valid),
    .a_out_t_enable  (),
    .a_out_l_enable  (),
    .i_in_t_enable   (valid),
    .i_in_l_enable   (valid),
    .i_out_t_enable  (),
    .i_out_l_enable  (),
    .s_in_t_enable   (valid),
    .s_in_l_enable   (valid),
    .s_out_t_enable  (),
    .s_out_l_enable  (),
    .w_out_l_enable  (),
    .w_out_x_enable  (dut0_w_out_x_enable),
    .k_out_l_enable  (),
    .k_out_i_enable  (),
    .k_out_k_enable  (dut0_k_out_k_enable),
    .d_out_l_enable  (),
    .d_out_i_enable  (),
    .d_out_m_enable  (dut0_d_out_m_enable),
    .u_out_l_enable  (),
    .u_out_p_enable  (dut0_u_out_p_enable),
    .v_out_l_enable  (),
    .v_out_s_enable  (dut0_v_out_s_enable),
    .b_out_l_enable  (dut0_b_out_l_enable),
    .size_t_in       (4'd3),
    .size_x_in       (4'd1),
    .size_w_in       (4'd1),
    .size_l_in       (4'd1),
    .size_r_in       (4'd1),
    .size_s_in       (4'd1),
    .size_m_in       (4'd1),
    .x_in            (64'h4000000000000000),
    .r_in            (64'h4008000000000000),
    .rho_in          (64'h4010000000000000),
    .xi_in           (64'h4014000000000000),
    .h_in            (sample_in),
    .a_in            (64'h3fe0000000000000),
    .i_in            (64'h3fe0000000000000),
    .s_in            (sample_in),
    .w_out           (dut0_w_out),
    .d_out           (dut0_d_out),
    .k_out           (dut0_k_out),
    .u_out           (dut0_u_out),
    .v_out           (dut0_v_out),
    .b_out           (dut0_b_out)
  );

  // Connect the forget trainer to the test fixture.
  accelerator_forget_trainer u_forget_trainer (
    .clk             (clk),
    .rst             (rst),
    .start           (start),
    .ready           (dut1_ready),
    .x_in_t_enable   (valid),
    .x_in_x_enable   (valid),
    .x_out_t_enable  (),
    .x_out_x_enable  (),
    .r_in_t_enable   (valid),
    .r_in_i_enable   (valid),
    .r_in_k_enable   (valid),
    .r_out_t_enable  (),
    .r_out_i_enable  (),
    .r_out_k_enable  (),
    .rho_in_t_enable (valid),
    .rho_in_i_enable (valid),
    .rho_in_m_enable (valid),
    .rho_out_t_enable(),
    .rho_out_i_enable(),
    .rho_out_m_enable(),
    .xi_in_t_enable  (valid),
    .xi_in_s_enable  (valid),
    .xi_out_t_enable (),
    .xi_out_s_enable (),
    .h_in_t_enable   (valid),
    .h_in_l_enable   (valid),
    .h_out_t_enable  (),
    .h_out_l_enable  (),
    .f_in_t_enable   (valid),
    .f_in_l_enable   (valid),
    .f_out_t_enable  (),
    .f_out_l_enable  (),
    .s_in_t_enable   (valid),
    .s_in_l_enable   (valid),
    .s_out_t_enable  (),
    .s_out_l_enable  (),
    .w_out_l_enable  (),
    .w_out_x_enable  (dut1_w_out_x_enable),
    .k_out_l_enable  (),
    .k_out_i_enable  (),
    .k_out_k_enable  (dut1_k_out_k_enable),
    .d_out_l_enable  (),
    .d_out_i_enable  (),
    .d_out_m_enable  (dut1_d_out_m_enable),
    .u_out_l_enable  (),
    .u_out_p_enable  (dut1_u_out_p_enable),
    .v_out_l_enable  (),
    .v_out_s_enable  (dut1_v_out_s_enable),
    .b_out_l_enable  (dut1_b_out_l_enable),
    .size_t_in       (4'd3),
    .size_x_in       (4'd1),
    .size_w_in       (4'd1),
    .size_l_in       (4'd1),
    .size_r_in       (4'd1),
    .size_s_in       (4'd1),
    .size_m_in       (4'd1),
    .x_in            (64'h4000000000000000),
    .r_in            (64'h4008000000000000),
    .rho_in          (64'h4010000000000000),
    .xi_in           (64'h4014000000000000),
    .h_in            (sample_in),
    .f_in            (64'h3fe0000000000000),
    .s_in            (sample_in),
    .w_out           (dut1_w_out),
    .d_out           (dut1_d_out),
    .k_out           (dut1_k_out),
    .u_out           (dut1_u_out),
    .v_out           (dut1_v_out),
    .b_out           (dut1_b_out)
  );

  // Connect the input trainer to the test fixture.
  accelerator_input_trainer u_input_trainer (
    .clk             (clk),
    .rst             (rst),
    .start           (start),
    .ready           (dut2_ready),
    .x_in_t_enable   (valid),
    .x_in_x_enable   (valid),
    .x_out_t_enable  (),
    .x_out_x_enable  (),
    .r_in_t_enable   (valid),
    .r_in_i_enable   (valid),
    .r_in_k_enable   (valid),
    .r_out_t_enable  (),
    .r_out_i_enable  (),
    .r_out_k_enable  (),
    .rho_in_t_enable (valid),
    .rho_in_i_enable (valid),
    .rho_in_m_enable (valid),
    .rho_out_t_enable(),
    .rho_out_i_enable(),
    .rho_out_m_enable(),
    .xi_in_t_enable  (valid),
    .xi_in_s_enable  (valid),
    .xi_out_t_enable (),
    .xi_out_s_enable (),
    .h_in_t_enable   (valid),
    .h_in_l_enable   (valid),
    .h_out_t_enable  (),
    .h_out_l_enable  (),
    .a_in_t_enable   (valid),
    .a_in_l_enable   (valid),
    .a_out_t_enable  (),
    .a_out_l_enable  (),
    .i_in_t_enable   (valid),
    .i_in_l_enable   (valid),
    .i_out_t_enable  (),
    .i_out_l_enable  (),
    .s_in_t_enable   (valid),
    .s_in_l_enable   (valid),
    .s_out_t_enable  (),
    .s_out_l_enable  (),
    .w_out_l_enable  (),
    .w_out_x_enable  (dut2_w_out_x_enable),
    .k_out_l_enable  (),
    .k_out_i_enable  (),
    .k_out_k_enable  (dut2_k_out_k_enable),
    .d_out_l_enable  (),
    .d_out_i_enable  (),
    .d_out_m_enable  (dut2_d_out_m_enable),
    .u_out_l_enable  (),
    .u_out_p_enable  (dut2_u_out_p_enable),
    .v_out_l_enable  (),
    .v_out_s_enable  (dut2_v_out_s_enable),
    .b_out_l_enable  (dut2_b_out_l_enable),
    .size_t_in       (4'd3),
    .size_x_in       (4'd1),
    .size_w_in       (4'd1),
    .size_l_in       (4'd1),
    .size_r_in       (4'd1),
    .size_s_in       (4'd1),
    .size_m_in       (4'd1),
    .x_in            (64'h4000000000000000),
    .r_in            (64'h4008000000000000),
    .rho_in          (64'h4010000000000000),
    .xi_in           (64'h4014000000000000),
    .h_in            (sample_in),
    .a_in            (64'h3fe0000000000000),
    .i_in            (64'h3fe0000000000000),
    .s_in            (sample_in),
    .w_out           (dut2_w_out),
    .d_out           (dut2_d_out),
    .k_out           (dut2_k_out),
    .u_out           (dut2_u_out),
    .v_out           (dut2_v_out),
    .b_out           (dut2_b_out)
  );

  // Connect the output trainer to the test fixture.
  accelerator_output_trainer u_output_trainer (
    .clk             (clk),
    .rst             (rst),
    .start           (start),
    .ready           (dut3_ready),
    .x_in_t_enable   (valid),
    .x_in_x_enable   (valid),
    .x_out_t_enable  (),
    .x_out_x_enable  (),
    .r_in_t_enable   (valid),
    .r_in_i_enable   (valid),
    .r_in_k_enable   (valid),
    .r_out_t_enable  (),
    .r_out_i_enable  (),
    .r_out_k_enable  (),
    .rho_in_t_enable (valid),
    .rho_in_i_enable (valid),
    .rho_in_m_enable (valid),
    .rho_out_t_enable(),
    .rho_out_i_enable(),
    .rho_out_m_enable(),
    .xi_in_t_enable  (valid),
    .xi_in_s_enable  (valid),
    .xi_out_t_enable (),
    .xi_out_s_enable (),
    .h_in_t_enable   (valid),
    .h_in_l_enable   (valid),
    .h_out_t_enable  (),
    .h_out_l_enable  (),
    .a_in_t_enable   (valid),
    .a_in_l_enable   (valid),
    .a_out_t_enable  (),
    .a_out_l_enable  (),
    .o_in_t_enable   (valid),
    .o_in_l_enable   (valid),
    .o_out_t_enable  (),
    .o_out_l_enable  (),
    .w_out_l_enable  (),
    .w_out_x_enable  (dut3_w_out_x_enable),
    .k_out_l_enable  (),
    .k_out_i_enable  (),
    .k_out_k_enable  (dut3_k_out_k_enable),
    .d_out_l_enable  (),
    .d_out_i_enable  (),
    .d_out_m_enable  (dut3_d_out_m_enable),
    .u_out_l_enable  (),
    .u_out_p_enable  (dut3_u_out_p_enable),
    .v_out_l_enable  (),
    .v_out_s_enable  (dut3_v_out_s_enable),
    .b_out_l_enable  (dut3_b_out_l_enable),
    .size_t_in       (4'd3),
    .size_x_in       (4'd1),
    .size_w_in       (4'd1),
    .size_l_in       (4'd1),
    .size_r_in       (4'd1),
    .size_s_in       (4'd1),
    .size_m_in       (4'd1),
    .x_in            (64'h4000000000000000),
    .r_in            (64'h4008000000000000),
    .rho_in          (64'h4010000000000000),
    .xi_in           (64'h4014000000000000),
    .h_in            (sample_in),
    .a_in            (64'h3fe0000000000000),
    .o_in            (64'h3fe0000000000000),
    .w_out           (dut3_w_out),
    .d_out           (dut3_d_out),
    .k_out           (dut3_k_out),
    .u_out           (dut3_u_out),
    .v_out           (dut3_v_out),
    .b_out           (dut3_b_out)
  );

  // Reset the interface and check the response to each request.
  initial begin : p_check_vectors
    repeat (2) @(negedge clk);
    rst   = 1;
    start = 1;
    @(negedge clk);
    start = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 3;
      case (cycle)
        0:       sample_in = 64'h3ff0000000000000;
        2:       sample_in = 64'h4000000000000000;
        3:       sample_in = 64'h4008000000000000;
        default: sample_in = 0;
      endcase
      @(negedge clk);
      if (dut0_w_out_x_enable) begin
        if (dut0_w_count == 0 && dut0_w_out !== 64'h3ff8000000000000)
          $fatal(1, "accelerator_activation_trainer W[0] %h", dut0_w_out);
        dut0_w_count = dut0_w_count + 1;
      end
      if (dut0_k_out_k_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'h4002000000000000)
          $fatal(1, "accelerator_activation_trainer K[0] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_d_out_m_enable) begin
        if (dut0_d_count == 0 && dut0_d_out !== 64'h4008000000000000)
          $fatal(1, "accelerator_activation_trainer D[0] %h", dut0_d_out);
        dut0_d_count = dut0_d_count + 1;
      end
      if (dut0_v_out_s_enable) begin
        if (dut0_v_count == 0 && dut0_v_out !== 64'h400e000000000000)
          $fatal(1, "accelerator_activation_trainer V[0] %h", dut0_v_out);
        dut0_v_count = dut0_v_count + 1;
      end
      if (dut0_b_out_l_enable) begin
        if (dut0_b_count == 0 && dut0_b_out !== 64'h3fe8000000000000)
          $fatal(1, "accelerator_activation_trainer B[0] %h", dut0_b_out);
        dut0_b_count = dut0_b_count + 1;
      end
      if (dut0_u_out_p_enable) begin
        if (dut0_u_count == 0 && dut0_u_out !== 64'h3ff2000000000000)
          $fatal(1, "accelerator_activation_trainer U[0] %h", dut0_u_out);
        dut0_u_count = dut0_u_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
      if (dut1_w_out_x_enable) begin
        if (dut1_w_count == 0 && dut1_w_out !== 64'h3ff8000000000000)
          $fatal(1, "accelerator_forget_trainer W[0] %h", dut1_w_out);
        dut1_w_count = dut1_w_count + 1;
      end
      if (dut1_k_out_k_enable) begin
        if (dut1_k_count == 0 && dut1_k_out !== 64'h4002000000000000)
          $fatal(1, "accelerator_forget_trainer K[0] %h", dut1_k_out);
        dut1_k_count = dut1_k_count + 1;
      end
      if (dut1_d_out_m_enable) begin
        if (dut1_d_count == 0 && dut1_d_out !== 64'h4008000000000000)
          $fatal(1, "accelerator_forget_trainer D[0] %h", dut1_d_out);
        dut1_d_count = dut1_d_count + 1;
      end
      if (dut1_v_out_s_enable) begin
        if (dut1_v_count == 0 && dut1_v_out !== 64'h400e000000000000)
          $fatal(1, "accelerator_forget_trainer V[0] %h", dut1_v_out);
        dut1_v_count = dut1_v_count + 1;
      end
      if (dut1_b_out_l_enable) begin
        if (dut1_b_count == 0 && dut1_b_out !== 64'h3fe8000000000000)
          $fatal(1, "accelerator_forget_trainer B[0] %h", dut1_b_out);
        dut1_b_count = dut1_b_count + 1;
      end
      if (dut1_u_out_p_enable) begin
        if (dut1_u_count == 0 && dut1_u_out !== 64'h3ff4000000000000)
          $fatal(1, "accelerator_forget_trainer U[0] %h", dut1_u_out);
        dut1_u_count = dut1_u_count + 1;
      end
      if (dut1_ready) begin
        dut1_ready_count = dut1_ready_count + 1;
      end
      if (dut2_w_out_x_enable) begin
        if (dut2_w_count == 0 && dut2_w_out !== 64'h3fe0000000000000)
          $fatal(1, "accelerator_input_trainer W[0] %h", dut2_w_out);
        dut2_w_count = dut2_w_count + 1;
      end
      if (dut2_k_out_k_enable) begin
        if (dut2_k_count == 0 && dut2_k_out !== 64'h3fe8000000000000)
          $fatal(1, "accelerator_input_trainer K[0] %h", dut2_k_out);
        dut2_k_count = dut2_k_count + 1;
      end
      if (dut2_d_out_m_enable) begin
        if (dut2_d_count == 0 && dut2_d_out !== 64'h3ff0000000000000)
          $fatal(1, "accelerator_input_trainer D[0] %h", dut2_d_out);
        dut2_d_count = dut2_d_count + 1;
      end
      if (dut2_v_out_s_enable) begin
        if (dut2_v_count == 0 && dut2_v_out !== 64'h3ff4000000000000)
          $fatal(1, "accelerator_input_trainer V[0] %h", dut2_v_out);
        dut2_v_count = dut2_v_count + 1;
      end
      if (dut2_b_out_l_enable) begin
        if (dut2_b_count == 0 && dut2_b_out !== 64'h3fd0000000000000)
          $fatal(1, "accelerator_input_trainer B[0] %h", dut2_b_out);
        dut2_b_count = dut2_b_count + 1;
      end
      if (dut2_u_out_p_enable) begin
        if (dut2_u_count == 0 && dut2_u_out !== 64'h3fd8000000000000)
          $fatal(1, "accelerator_input_trainer U[0] %h", dut2_u_out);
        dut2_u_count = dut2_u_count + 1;
      end
      if (dut2_ready) begin
        dut2_ready_count = dut2_ready_count + 1;
      end
      if (dut3_w_out_x_enable) begin
        if (dut3_w_count == 0 && dut3_w_out !== 64'h3fdd9353d7568aec)
          $fatal(1, "accelerator_output_trainer W[0] %h", dut3_w_out);
        dut3_w_count = dut3_w_count + 1;
      end
      if (dut3_k_out_k_enable) begin
        if (dut3_k_count == 0 && dut3_k_out !== 64'h3fe62e7ee180e831)
          $fatal(1, "accelerator_output_trainer K[0] %h", dut3_k_out);
        dut3_k_count = dut3_k_count + 1;
      end
      if (dut3_d_out_m_enable) begin
        if (dut3_d_count == 0 && dut3_d_out !== 64'h3fed9353d7568aec)
          $fatal(1, "accelerator_output_trainer D[0] %h", dut3_d_out);
        dut3_d_count = dut3_d_count + 1;
      end
      if (dut3_v_out_s_enable) begin
        if (dut3_v_count == 0 && dut3_v_out !== 64'h3ff27c14669616d4)
          $fatal(1, "accelerator_output_trainer V[0] %h", dut3_v_out);
        dut3_v_count = dut3_v_count + 1;
      end
      if (dut3_b_out_l_enable) begin
        if (dut3_b_count == 0 && dut3_b_out !== 64'h3fcd9353d7568aec)
          $fatal(1, "accelerator_output_trainer B[0] %h", dut3_b_out);
        dut3_b_count = dut3_b_count + 1;
      end
      if (dut3_u_out_p_enable) begin
        if (dut3_u_count == 0 && dut3_u_out !== 64'h3fd62e7ee180e831)
          $fatal(1, "accelerator_output_trainer U[0] %h", dut3_u_out);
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
endmodule : accelerator_trainer_lstm_testbench
