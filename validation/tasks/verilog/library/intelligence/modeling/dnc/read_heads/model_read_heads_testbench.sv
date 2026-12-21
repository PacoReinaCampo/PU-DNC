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

module model_read_heads_testbench;
  import model_dnc_core_verilog_pkg::*;
  import model_arithmetic_verilog_pkg::*;
  import model_ntm_core_verilog_pkg::*;

  // Modes, free gate, strength and keys in RHO order.
  logic CLK = 0, RST = 0, START = 0, valid = 0;
  logic [63:0] sample_in = 0;
  wire dut0_ready;
  wire dut0_k_out_k_enable;
  wire dut0_beta_out_enable;
  wire dut0_f_out_enable;
  wire dut0_pi_out_p_enable;
  wire [63:0] dut0_k_out;
  wire [63:0] dut0_beta_out;
  wire [63:0] dut0_f_out;
  wire [63:0] dut0_pi_out;
  integer dut0_k_count = 0;
  integer dut0_beta_count = 0;
  integer dut0_f_count = 0;
  integer dut0_pi_count = 0;
  integer dut0_ready_count = 0;

  always #5 CLK = ~CLK;

  model_read_heads dut0 (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(dut0_ready),
    .RHO_IN_I_ENABLE(valid),
    .RHO_IN_M_ENABLE(valid),
    .RHO_OUT_I_ENABLE(),
    .RHO_OUT_M_ENABLE(),
    .K_OUT_I_ENABLE(),
    .K_OUT_K_ENABLE(dut0_k_out_k_enable),
    .BETA_OUT_ENABLE(dut0_beta_out_enable),
    .F_OUT_ENABLE(dut0_f_out_enable),
    .PI_OUT_I_ENABLE(),
    .PI_OUT_P_ENABLE(dut0_pi_out_p_enable),
    .SIZE_M_IN(4'd7),
    .SIZE_R_IN(4'd1),
    .SIZE_W_IN(4'd2),
    .RHO_IN(sample_in),
    .K_OUT(dut0_k_out),
    .BETA_OUT(dut0_beta_out),
    .F_OUT(dut0_f_out),
    .PI_OUT(dut0_pi_out)
  );

  // Check legacy NTM projections, memory updates and circular addressing.
  task automatic check_ntm;
    matrix_buffer mem, weights, shifts, result;
    tensor_buffer coeff;
    vector_buffer vec, output_vec;
    ntm_d_buffer full_d;
    begin
      mem = '0;
      weights = '0;
      shifts = '0;
      vec = '0;
      coeff = '0;
      full_d = '0;
      mem[0] = 64'h4000000000000000;
      weights[0] = 64'h3ff0000000000000;
      vec[0] = 64'h3fe0000000000000;
      result = function_model_erasing(1, 2, 1, mem, vec, weights);
      if (result[0] !== 64'h3ff0000000000000) $fatal(1, "NTM erase");
      result = function_model_writing(1, 2, 1, result, vec, weights);
      result = function_model_reading(1, 2, 1, weights, result);
      if (result[0] !== 64'h3ff8000000000000) $fatal(1, "NTM read after write");
      shifts[1] = 64'h3ff0000000000000;
      result = function_model_addressing(1, 2, 1, '0, vec, '0, shifts, vec, mem, weights);
      if (result[0] !== 0 || result[1] !== 64'h3ff0000000000000) $fatal(1, "NTM circular shift");
      output_vec = function_model_interface_vector(1, 1, mem, vec);
      if (output_vec[0] !== 64'h3ff0000000000000) $fatal(1, "NTM vector projection");
      coeff[0] = mem[0];
      result = function_model_interface_matrix(1, 1, 1, coeff, vec);
      if (result[0] !== 64'h3ff0000000000000) $fatal(1, "NTM matrix projection");
      output_vec = function_model_top(2, 1, 1, 2, 1, 1, 1, '0, '0, '0, '0, '0, '0, '0, coeff, mem);
      if (output_vec[0] !== 64'h3ff0000000000000) $fatal(1, "NTM top");
      full_d[10] = weights[0];
      output_vec = function_model_top_extended(2, 1, 1, 4, 4, 1, 1, '0, '0, '0, '0, full_d, '0, '0, coeff, weights);
      if (output_vec[0] !== logistic(vec[0])) $fatal(1, "NTM extended projection");
    end
  endtask

  initial begin
    check_ntm();
    if (fp_add(64'h3ff0000000000000, 64'h3ca0000000000000) !== 64'h3ff0000000000000) $fatal(1, "fp_add boundary");
    if (fp_add(64'h3ff0000000000001, 64'h3ca0000000000000) !== 64'h3ff0000000000002) $fatal(1, "fp_add boundary");
    if (fp_mul(64'h0000000000000001, 64'h3ff0000000000000) !== 64'h0000000000000000) $fatal(1, "fp_mul boundary");
    if (fp_div(64'h3ff0000000000000, 64'h0000000000000000) !== 64'h0000000000000000) $fatal(1, "fp_div boundary");
    if (fp_add(64'h7fefffffffffffff, 64'h7fefffffffffffff) !== 64'h7fefffffffffffff) $fatal(1, "fp_add boundary");
    repeat (2) @(negedge CLK);
    RST = 1;
    START = 1;
    @(negedge CLK);
    START = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 7;
      case (cycle)
        0: sample_in = 64'h3ff0000000000000;
        2: sample_in = 64'h0000000000000000;
        3: sample_in = 64'hbff0000000000000;
        4: sample_in = 64'h3ff0000000000000;
        5: sample_in = 64'h0000000000000000;
        6: sample_in = 64'h3ff0000000000000;
        7: sample_in = 64'hbff0000000000000;
        default: sample_in = 0;
      endcase
      @(negedge CLK);
      if (dut0_k_out_k_enable) begin
        if (dut0_k_count == 0 && dut0_k_out !== 64'h3ff0000000000000) $fatal(1, "model_read_heads K[0] %h", dut0_k_out);
        if (dut0_k_count == 1 && dut0_k_out !== 64'hbff0000000000000) $fatal(1, "model_read_heads K[1] %h", dut0_k_out);
        dut0_k_count = dut0_k_count + 1;
      end
      if (dut0_beta_out_enable) begin
        if (dut0_beta_count == 0 && dut0_beta_out !== 64'h3ffb17217f7d1cf8) $fatal(1, "model_read_heads BETA[0] %h", dut0_beta_out);
        dut0_beta_count = dut0_beta_count + 1;
      end
      if (dut0_f_out_enable) begin
        if (dut0_f_count == 0 && dut0_f_out !== 64'h3fe764d4f5d5a2bb) $fatal(1, "model_read_heads F[0] %h", dut0_f_out);
        dut0_f_count = dut0_f_count + 1;
      end
      if (dut0_pi_out_p_enable) begin
        if (dut0_pi_count == 0 && dut0_pi_out !== 64'h3fe549a766a0678d) $fatal(1, "model_read_heads PI[0] %h", dut0_pi_out);
        if (dut0_pi_count == 1 && dut0_pi_out !== 64'h3fcf534335ca4bd3) $fatal(1, "model_read_heads PI[1] %h", dut0_pi_out);
        if (dut0_pi_count == 2 && dut0_pi_out !== 64'h3fb70c3e5f682bf0) $fatal(1, "model_read_heads PI[2] %h", dut0_pi_out);
        dut0_pi_count = dut0_pi_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
    end
    if (dut0_k_count != 2) $fatal(1, "model_read_heads K count %0d", dut0_k_count);
    if (dut0_beta_count != 1) $fatal(1, "model_read_heads BETA count %0d", dut0_beta_count);
    if (dut0_f_count != 1) $fatal(1, "model_read_heads F count %0d", dut0_f_count);
    if (dut0_pi_count != 3) $fatal(1, "model_read_heads PI count %0d", dut0_pi_count);
    if (dut0_ready_count != 1) $fatal(1, "model_read_heads READY count %0d", dut0_ready_count);
    $display("PASS model_read_heads_testbench");
    $finish;
  end
endmodule
