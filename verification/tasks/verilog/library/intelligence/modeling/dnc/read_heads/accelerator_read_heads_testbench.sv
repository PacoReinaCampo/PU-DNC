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

// Sample read heads outputs on falling edges and check data and completion counts.
module accelerator_read_heads_testbench;
  import accelerator_core_verilog_pkg::*;

  // Modes, free gate, strength and keys in RHO order.
  logic          clk = 0;
  logic          rst = 0;
  logic          start = 0;
  logic          valid = 0;
  logic   [63:0] sample_in = 0;
  // Completion signal returned by the selected operation.
  wire           dut0_ready;
  wire           dut0_k_out_k_enable;
  wire           dut0_beta_out_enable;
  wire           dut0_f_out_enable;
  wire           dut0_pi_out_p_enable;
  wire    [63:0] dut0_k_out;
  wire    [63:0] dut0_beta_out;
  wire    [63:0] dut0_f_out;
  wire    [63:0] dut0_pi_out;
  // Count accepted outputs and completion pulses from the device.
  integer        dut0_k_count = 0;
  integer        dut0_beta_count = 0;
  integer        dut0_f_count = 0;
  integer        dut0_pi_count = 0;
  integer        dut0_ready_count = 0;

  // Clock the fixture until the test completes.
  always begin : p_update_clk
    #5 clk = ~clk;
  end

  // Exercise the read head outputs and their enable signals.
  accelerator_read_heads u_read_heads (
    .clk             (clk),
    .rst             (rst),
    .start           (start),
    .ready           (dut0_ready),
    .rho_in_i_enable (valid),
    .rho_in_m_enable (valid),
    .rho_out_i_enable(),
    .rho_out_m_enable(),
    .k_out_i_enable  (),
    .k_out_k_enable  (dut0_k_out_k_enable),
    .beta_out_enable (dut0_beta_out_enable),
    .f_out_enable    (dut0_f_out_enable),
    .pi_out_i_enable (),
    .pi_out_p_enable (dut0_pi_out_p_enable),
    .size_m_in       (4'd7),
    .size_r_in       (4'd1),
    .size_w_in       (4'd2),
    .rho_in          (sample_in),
    .k_out           (dut0_k_out),
    .beta_out        (dut0_beta_out),
    .f_out           (dut0_f_out),
    .pi_out          (dut0_pi_out)
  );

  // Reset the interface and check the response to each request.
  initial begin : p_check_vectors
    if (fp_add(64'h3ff0000000000000, 64'h3ca0000000000000) !== 64'h3ff0000000000000) $fatal(1, "fp_add boundary");
    if (fp_add(64'h3ff0000000000001, 64'h3ca0000000000000) !== 64'h3ff0000000000002) $fatal(1, "fp_add boundary");
    if (fp_mul(64'h0000000000000001, 64'h3ff0000000000000) !== 64'h0000000000000000) $fatal(1, "fp_mul boundary");
    if (fp_div(64'h3ff0000000000000, 64'h0000000000000000) !== 64'h0000000000000000) $fatal(1, "fp_div boundary");
    if (fp_add(64'h7fefffffffffffff, 64'h7fefffffffffffff) !== 64'h7fefffffffffffff) $fatal(1, "fp_add boundary");
    repeat (2) @(negedge clk);
    rst   = 1;
    start = 1;
    @(negedge clk);
    start = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 7;
      case (cycle)
        0:       sample_in = 64'h3ff0000000000000;
        2:       sample_in = 64'h0000000000000000;
        3:       sample_in = 64'hbff0000000000000;
        4:       sample_in = 64'h3ff0000000000000;
        5:       sample_in = 64'h0000000000000000;
        6:       sample_in = 64'h3ff0000000000000;
        7:       sample_in = 64'hbff0000000000000;
        default: sample_in = 0;
      endcase
      @(negedge clk);
      if (dut0_k_out_k_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'h3ff0000000000000)
          $fatal(1, "accelerator_read_heads K[0] %h", dut0_k_out);
        if (dut0_k_count == 1 && dut0_k_out !== 64'hbff0000000000000)
          $fatal(1, "accelerator_read_heads K[1] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_beta_out_enable) begin
        if (dut0_beta_count == 0 && dut0_beta_out !== 64'h3ffb17217f7d1cf8)
          $fatal(1, "accelerator_read_heads BETA[0] %h", dut0_beta_out);
        dut0_beta_count = dut0_beta_count + 1;
      end
      if (dut0_f_out_enable) begin
        if (dut0_f_count == 0 && dut0_f_out !== 64'h3fe764d4f5d5a2bb)
          $fatal(1, "accelerator_read_heads F[0] %h", dut0_f_out);
        dut0_f_count = dut0_f_count + 1;
      end
      if (dut0_pi_out_p_enable) begin
        if (dut0_pi_count == 0 && dut0_pi_out !== 64'h3fe549a766a0678d)
          $fatal(1, "accelerator_read_heads PI[0] %h", dut0_pi_out);
        if (dut0_pi_count == 1 && dut0_pi_out !== 64'h3fcf534335ca4bd3)
          $fatal(1, "accelerator_read_heads PI[1] %h", dut0_pi_out);
        if (dut0_pi_count == 2 && dut0_pi_out !== 64'h3fb70c3e5f682bf0)
          $fatal(1, "accelerator_read_heads PI[2] %h", dut0_pi_out);
        dut0_pi_count = dut0_pi_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
    end
    if (dut0_k_count != 2) $fatal(1, "accelerator_read_heads K count %0d", dut0_k_count);
    if (dut0_beta_count != 1) $fatal(1, "accelerator_read_heads BETA count %0d", dut0_beta_count);
    if (dut0_f_count != 1) $fatal(1, "accelerator_read_heads F count %0d", dut0_f_count);
    if (dut0_pi_count != 3) $fatal(1, "accelerator_read_heads PI count %0d", dut0_pi_count);
    if (dut0_ready_count != 1) $fatal(1, "accelerator_read_heads READY count %0d", dut0_ready_count);
    $display("PASS accelerator_read_heads_testbench");
    $finish;
  end
endmodule : accelerator_read_heads_testbench
