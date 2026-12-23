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

// Sample write heads outputs on falling edges and check data and completion counts.
module accelerator_write_heads_testbench;
  import accelerator_core_verilog_pkg::*;

  // Write and allocation gates, data, erase, strength and keys in XI order.
  logic          clk = 0;
  logic          rst = 0;
  logic          start = 0;
  logic          valid = 0;
  logic   [63:0] sample_in = 0;
  // Completion signal returned by the selected operation.
  wire           dut0_ready;
  wire           dut0_k_out_enable;
  wire           dut0_e_out_enable;
  wire           dut0_v_out_enable;
  wire    [63:0] dut0_k_out;
  wire    [63:0] dut0_beta_out;
  wire    [63:0] dut0_e_out;
  wire    [63:0] dut0_v_out;
  wire    [63:0] dut0_ga_out;
  wire    [63:0] dut0_gw_out;
  // Count accepted outputs and completion pulses from the device.
  integer        dut0_k_count = 0;
  integer        dut0_e_count = 0;
  integer        dut0_v_count = 0;
  integer        dut0_ga_count = 0;
  integer        dut0_gw_count = 0;
  integer        dut0_beta_count = 0;
  integer        dut0_ready_count = 0;

  // Clock the fixture until the test completes.
  always begin : p_update_clk
    #5 clk = ~clk;
  end

  // Connect the write heads to the test fixture.
  accelerator_write_heads u_write_heads (
    .clk          (clk),
    .rst          (rst),
    .start        (start),
    .ready        (dut0_ready),
    .xi_in_enable (valid),
    .xi_out_enable(),
    .k_out_enable (dut0_k_out_enable),
    .e_out_enable (dut0_e_out_enable),
    .v_out_enable (dut0_v_out_enable),
    .size_s_in    (4'd9),
    .size_w_in    (4'd2),
    .xi_in        (sample_in),
    .k_out        (dut0_k_out),
    .beta_out     (dut0_beta_out),
    .e_out        (dut0_e_out),
    .v_out        (dut0_v_out),
    .ga_out       (dut0_ga_out),
    .gw_out       (dut0_gw_out)
  );

  // Reset the interface and check the response to each request.
  initial begin : p_check_vectors
    repeat (2) @(negedge clk);
    rst   = 1;
    start = 1;
    @(negedge clk);
    start = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 9;
      case (cycle)
        0:       sample_in = 64'h3ff0000000000000;
        2:       sample_in = 64'hbff0000000000000;
        3:       sample_in = 64'h4000000000000000;
        4:       sample_in = 64'hc000000000000000;
        5:       sample_in = 64'hbff0000000000000;
        6:       sample_in = 64'h3ff0000000000000;
        7:       sample_in = 64'h0000000000000000;
        8:       sample_in = 64'hbff0000000000000;
        9:       sample_in = 64'h3ff0000000000000;
        default: sample_in = 0;
      endcase
      @(negedge clk);
      if (dut0_k_out_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'hbff0000000000000)
          $fatal(1, "accelerator_write_heads K[0] %h", dut0_k_out);
        if (dut0_k_count == 1 && dut0_k_out !== 64'h3ff0000000000000)
          $fatal(1, "accelerator_write_heads K[1] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_e_out_enable) begin
        if (dut0_e_count == 0 && dut0_e_out !== 64'h3fd136561454ba8a)
          $fatal(1, "accelerator_write_heads E[0] %h", dut0_e_out);
        if (dut0_e_count == 1 && dut0_e_out !== 64'h3fe764d4f5d5a2bb)
          $fatal(1, "accelerator_write_heads E[1] %h", dut0_e_out);
        dut0_e_count = dut0_e_count + 1;
      end
      if (dut0_v_out_enable) begin
        if (dut0_v_count == 0 && dut0_v_out !== 64'h4000000000000000)
          $fatal(1, "accelerator_write_heads V[0] %h", dut0_v_out);
        if (dut0_v_count == 1 && dut0_v_out !== 64'hc000000000000000)
          $fatal(1, "accelerator_write_heads V[1] %h", dut0_v_out);
        dut0_v_count = dut0_v_count + 1;
      end
      if (dut0_ready) begin
        if (dut0_ga_count == 0 && dut0_ga_out !== 64'h3fd136561454ba8a)
          $fatal(1, "accelerator_write_heads GA[0] %h", dut0_ga_out);
        dut0_ga_count = dut0_ga_count + 1;
      end
      if (dut0_ready) begin
        if (dut0_gw_count == 0 && dut0_gw_out !== 64'h3fe764d4f5d5a2bb)
          $fatal(1, "accelerator_write_heads GW[0] %h", dut0_gw_out);
        dut0_gw_count = dut0_gw_count + 1;
      end
      if (dut0_ready) begin
        if (dut0_beta_count == 0 && dut0_beta_out !== 64'h3ffb17217f7d1cf8)
          $fatal(1, "accelerator_write_heads BETA[0] %h", dut0_beta_out);
        dut0_beta_count = dut0_beta_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
    end
    if (dut0_k_count != 2) $fatal(1, "accelerator_write_heads K count %0d", dut0_k_count);
    if (dut0_e_count != 2) $fatal(1, "accelerator_write_heads E count %0d", dut0_e_count);
    if (dut0_v_count != 2) $fatal(1, "accelerator_write_heads V count %0d", dut0_v_count);
    if (dut0_ga_count != 1) $fatal(1, "accelerator_write_heads GA count %0d", dut0_ga_count);
    if (dut0_gw_count != 1) $fatal(1, "accelerator_write_heads GW count %0d", dut0_gw_count);
    if (dut0_beta_count != 1) $fatal(1, "accelerator_write_heads BETA count %0d", dut0_beta_count);
    if (dut0_ready_count != 1) $fatal(1, "accelerator_write_heads READY count %0d", dut0_ready_count);
    $display("PASS accelerator_write_heads_testbench");
    $finish;
  end
endmodule : accelerator_write_heads_testbench
