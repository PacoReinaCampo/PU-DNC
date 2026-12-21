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

module accelerator_trainer_linear_testbench;
  import accelerator_core_verilog_pkg::*;

  // Unit dimensions. H and S ramp from 1 to 3, gate inputs are 0.5. dU uses H(t-1).
  logic CLK = 0, RST = 0, START = 0, valid = 0;
  logic [63:0] sample_in = 0;
  wire dut0_ready;
  wire dut0_w_out_x_enable;
  wire dut0_b_out_l_enable;
  wire [63:0] dut0_w_out;
  wire [63:0] dut0_b_out;
  integer dut0_w_count = 0;
  integer dut0_b_count = 0;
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
    .W_OUT_L_ENABLE(),
    .W_OUT_X_ENABLE(dut0_w_out_x_enable),
    .B_OUT_L_ENABLE(dut0_b_out_l_enable),
    .SIZE_T_IN(4'd3),
    .SIZE_X_IN(4'd1),
    .SIZE_L_IN(4'd1),
    .X_IN(64'h4000000000000000),
    .W_OUT(dut0_w_out),
    .B_OUT(dut0_b_out),
    .H_IN_T_ENABLE(valid),
    .H_IN_L_ENABLE(valid),
    .H_OUT_T_ENABLE(),
    .H_OUT_L_ENABLE(),
    .H_IN(sample_in)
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
      if (dut0_b_out_l_enable) begin
        if (dut0_b_count == 0 && dut0_b_out !== 64'h4000000000000000) $fatal(1, "accelerator_trainer B[0] %h", dut0_b_out);
        dut0_b_count = dut0_b_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
    end
    if (dut0_w_count != 1) $fatal(1, "accelerator_trainer W count %0d", dut0_w_count);
    if (dut0_b_count != 1) $fatal(1, "accelerator_trainer B count %0d", dut0_b_count);
    if (dut0_ready_count != 1) $fatal(1, "accelerator_trainer READY count %0d", dut0_ready_count);
    $display("PASS accelerator_trainer_linear_testbench");
    $finish;
  end
endmodule
