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

// Sample trainer fnn outputs on falling edges and check data and completion counts.
module accelerator_trainer_fnn_testbench;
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
  // Count accepted outputs and completion pulses from the device.
  integer        dut0_w_count = 0;
  integer        dut0_k_count = 0;
  integer        dut0_d_count = 0;
  integer        dut0_v_count = 0;
  integer        dut0_b_count = 0;
  integer        dut0_u_count = 0;
  integer        dut0_ready_count = 0;

  // Clock the fixture until the test completes.
  always begin : p_update_clk
    #5 clk = ~clk;
  end

  // Connect the trainer to the test fixture.
  accelerator_trainer u_trainer (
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
    .w_out           (dut0_w_out),
    .d_out           (dut0_d_out),
    .k_out           (dut0_k_out),
    .u_out           (dut0_u_out),
    .v_out           (dut0_v_out),
    .b_out           (dut0_b_out)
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
        if (dut0_w_count == 0 && dut0_w_out !== 64'h4010000000000000)
          $fatal(1, "accelerator_trainer W[0] %h", dut0_w_out);
        dut0_w_count = dut0_w_count + 1;
      end
      if (dut0_k_out_k_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'h4018000000000000)
          $fatal(1, "accelerator_trainer K[0] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_d_out_m_enable) begin
        if (dut0_d_count == 0 && dut0_d_out !== 64'h4020000000000000)
          $fatal(1, "accelerator_trainer D[0] %h", dut0_d_out);
        dut0_d_count = dut0_d_count + 1;
      end
      if (dut0_v_out_s_enable) begin
        if (dut0_v_count == 0 && dut0_v_out !== 64'h4024000000000000)
          $fatal(1, "accelerator_trainer V[0] %h", dut0_v_out);
        dut0_v_count = dut0_v_count + 1;
      end
      if (dut0_b_out_l_enable) begin
        if (dut0_b_count == 0 && dut0_b_out !== 64'h4000000000000000)
          $fatal(1, "accelerator_trainer B[0] %h", dut0_b_out);
        dut0_b_count = dut0_b_count + 1;
      end
      if (dut0_u_out_p_enable) begin
        if (dut0_u_count == 0 && dut0_u_out !== 64'h4008000000000000)
          $fatal(1, "accelerator_trainer U[0] %h", dut0_u_out);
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
endmodule : accelerator_trainer_fnn_testbench
