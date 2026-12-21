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

module accelerator_write_heads_testbench;
  import accelerator_core_verilog_pkg::*;

  // Write and allocation gates, data, erase, strength and keys in XI order.
  logic CLK = 0, RST = 0, START = 0, valid = 0;
  logic [63:0] sample_in = 0;
  wire dut0_ready;
  wire dut0_k_out_enable;
  wire dut0_e_out_enable;
  wire dut0_v_out_enable;
  wire [63:0] dut0_k_out;
  wire [63:0] dut0_beta_out;
  wire [63:0] dut0_e_out;
  wire [63:0] dut0_v_out;
  wire [63:0] dut0_ga_out;
  wire [63:0] dut0_gw_out;
  integer dut0_k_count = 0;
  integer dut0_e_count = 0;
  integer dut0_v_count = 0;
  integer dut0_ga_count = 0;
  integer dut0_gw_count = 0;
  integer dut0_beta_count = 0;
  integer dut0_ready_count = 0;

  always #5 CLK = ~CLK;

  accelerator_write_heads dut0 (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(dut0_ready),
    .XI_IN_ENABLE(valid),
    .XI_OUT_ENABLE(),
    .K_OUT_ENABLE(dut0_k_out_enable),
    .E_OUT_ENABLE(dut0_e_out_enable),
    .V_OUT_ENABLE(dut0_v_out_enable),
    .SIZE_S_IN(4'd9),
    .SIZE_W_IN(4'd2),
    .XI_IN(sample_in),
    .K_OUT(dut0_k_out),
    .BETA_OUT(dut0_beta_out),
    .E_OUT(dut0_e_out),
    .V_OUT(dut0_v_out),
    .GA_OUT(dut0_ga_out),
    .GW_OUT(dut0_gw_out)
  );

  initial begin
    repeat (2) @(negedge CLK);
    RST = 1;
    START = 1;
    @(negedge CLK);
    START = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 9;
      case (cycle)
        0: sample_in = 64'h3ff0000000000000;
        2: sample_in = 64'hbff0000000000000;
        3: sample_in = 64'h4000000000000000;
        4: sample_in = 64'hc000000000000000;
        5: sample_in = 64'hbff0000000000000;
        6: sample_in = 64'h3ff0000000000000;
        7: sample_in = 64'h0000000000000000;
        8: sample_in = 64'hbff0000000000000;
        9: sample_in = 64'h3ff0000000000000;
        default: sample_in = 0;
      endcase
      @(negedge CLK);
      if (dut0_k_out_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'hbff0000000000000) $fatal(1, "accelerator_write_heads K[0] %h", dut0_k_out);
        if (dut0_k_count == 1 && dut0_k_out !== 64'h3ff0000000000000) $fatal(1, "accelerator_write_heads K[1] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_e_out_enable) begin
        if (dut0_e_count == 0 && dut0_e_out !== 64'h3fd136561454ba8a) $fatal(1, "accelerator_write_heads E[0] %h", dut0_e_out);
        if (dut0_e_count == 1 && dut0_e_out !== 64'h3fe764d4f5d5a2bb) $fatal(1, "accelerator_write_heads E[1] %h", dut0_e_out);
        dut0_e_count = dut0_e_count + 1;
      end
      if (dut0_v_out_enable) begin
        if (dut0_v_count == 0 && dut0_v_out !== 64'h4000000000000000) $fatal(1, "accelerator_write_heads V[0] %h", dut0_v_out);
        if (dut0_v_count == 1 && dut0_v_out !== 64'hc000000000000000) $fatal(1, "accelerator_write_heads V[1] %h", dut0_v_out);
        dut0_v_count = dut0_v_count + 1;
      end
      if (dut0_ready) begin
        if (dut0_ga_count == 0 && dut0_ga_out !== 64'h3fd136561454ba8a) $fatal(1, "accelerator_write_heads GA[0] %h", dut0_ga_out);
        dut0_ga_count = dut0_ga_count + 1;
      end
      if (dut0_ready) begin
        if (dut0_gw_count == 0 && dut0_gw_out !== 64'h3fe764d4f5d5a2bb) $fatal(1, "accelerator_write_heads GW[0] %h", dut0_gw_out);
        dut0_gw_count = dut0_gw_count + 1;
      end
      if (dut0_ready) begin
        if (dut0_beta_count == 0 && dut0_beta_out !== 64'h3ffb17217f7d1cf8) $fatal(1, "accelerator_write_heads BETA[0] %h", dut0_beta_out);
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
endmodule
