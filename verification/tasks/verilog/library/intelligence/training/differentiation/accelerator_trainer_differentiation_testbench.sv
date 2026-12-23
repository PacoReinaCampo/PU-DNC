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

// Sample trainer differentiation outputs on falling edges and check data and completion counts.
module accelerator_trainer_differentiation_testbench;
  import accelerator_core_verilog_pkg::*;

  // Two frames, two columns and a scale of 0.5. Stall after the first sample.
  logic          clk = 0;
  logic          rst = 0;
  logic          start = 0;
  logic          valid = 0;
  logic   [63:0] sample_in = 0;
  // Completion signal returned by the selected operation.
  wire           dut0_ready;
  wire           dut0_y_out_l_enable;
  wire    [63:0] dut0_y_out;
  wire           dut1_ready;
  wire           dut1_y_out_l_enable;
  wire    [63:0] dut1_y_out;
  // Count accepted outputs and completion pulses from the device.
  integer        dut0_y_count = 0;
  integer        dut0_ready_count = 0;
  integer        dut1_y_count = 0;
  integer        dut1_ready_count = 0;

  // Clock the fixture until the test completes.
  always begin : p_update_clk
    #5 clk = ~clk;
  end

  // Connect the trainer matrix differentiation to the test fixture.
  accelerator_trainer_matrix_differentiation u_trainer_matrix_differentiation (
    .clk           (clk),
    .rst           (rst),
    .start         (start),
    .ready         (dut0_ready),
    .x_in_t_enable (valid),
    .x_in_i_enable (valid),
    .x_in_l_enable (valid),
    .x_out_t_enable(),
    .x_out_i_enable(),
    .x_out_l_enable(),
    .y_out_t_enable(),
    .y_out_i_enable(),
    .y_out_l_enable(dut0_y_out_l_enable),
    .size_t_in     (4'd2),
    .size_r_in     (4'd2),
    .size_l_in     (4'd2),
    .length_in     (64'h3fe0000000000000),
    .x_in          (sample_in),
    .y_out         (dut0_y_out)
  );

  // Connect the trainer vector differentiation to the test fixture.
  accelerator_trainer_vector_differentiation u_trainer_vector_differentiation (
    .clk           (clk),
    .rst           (rst),
    .start         (start),
    .ready         (dut1_ready),
    .x_in_t_enable (valid),
    .x_in_l_enable (valid),
    .x_out_t_enable(),
    .x_out_l_enable(),
    .y_out_t_enable(),
    .y_out_l_enable(dut1_y_out_l_enable),
    .size_t_in     (4'd2),
    .size_l_in     (4'd2),
    .length_in     (64'h3fe0000000000000),
    .x_in          (sample_in),
    .y_out         (dut1_y_out)
  );

  // Reset the interface and check the response to each request.
  initial begin : p_check_vectors
    repeat (2) @(negedge clk);
    rst   = 1;
    start = 1;
    @(negedge clk);
    start = 0;
    for (integer cycle = 0; cycle < 128; cycle = cycle + 1) begin
      valid = cycle != 1 && cycle <= 8;
      case (cycle)
        0:       sample_in = 64'h3ff0000000000000;
        2:       sample_in = 64'h4000000000000000;
        3:       sample_in = 64'h4008000000000000;
        4:       sample_in = 64'h4010000000000000;
        5:       sample_in = 64'h4014000000000000;
        6:       sample_in = 64'h4018000000000000;
        7:       sample_in = 64'h401c000000000000;
        8:       sample_in = 64'h4020000000000000;
        default: sample_in = 0;
      endcase
      @(negedge clk);
      if (dut0_y_out_l_enable) begin
        if (dut0_y_count == 0 && dut0_y_out !== 64'h0000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[0] %h", dut0_y_out);
        if (dut0_y_count == 1 && dut0_y_out !== 64'h0000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[1] %h", dut0_y_out);
        if (dut0_y_count == 2 && dut0_y_out !== 64'h0000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[2] %h", dut0_y_out);
        if (dut0_y_count == 3 && dut0_y_out !== 64'h0000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[3] %h", dut0_y_out);
        if (dut0_y_count == 4 && dut0_y_out !== 64'h4000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[4] %h", dut0_y_out);
        if (dut0_y_count == 5 && dut0_y_out !== 64'h4000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[5] %h", dut0_y_out);
        if (dut0_y_count == 6 && dut0_y_out !== 64'h4000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[6] %h", dut0_y_out);
        if (dut0_y_count == 7 && dut0_y_out !== 64'h4000000000000000)
          $fatal(1, "accelerator_trainer_matrix_differentiation Y[7] %h", dut0_y_out);
        dut0_y_count = dut0_y_count + 1;
      end
      if (dut0_ready) begin
        dut0_ready_count = dut0_ready_count + 1;
      end
      if (dut1_y_out_l_enable) begin
        if (dut1_y_count == 0 && dut1_y_out !== 64'h0000000000000000)
          $fatal(1, "accelerator_trainer_vector_differentiation Y[0] %h", dut1_y_out);
        if (dut1_y_count == 1 && dut1_y_out !== 64'h0000000000000000)
          $fatal(1, "accelerator_trainer_vector_differentiation Y[1] %h", dut1_y_out);
        if (dut1_y_count == 2 && dut1_y_out !== 64'h3ff0000000000000)
          $fatal(1, "accelerator_trainer_vector_differentiation Y[2] %h", dut1_y_out);
        if (dut1_y_count == 3 && dut1_y_out !== 64'h3ff0000000000000)
          $fatal(1, "accelerator_trainer_vector_differentiation Y[3] %h", dut1_y_out);
        dut1_y_count = dut1_y_count + 1;
      end
      if (dut1_ready) begin
        dut1_ready_count = dut1_ready_count + 1;
      end
    end
    if (dut0_y_count != 8) $fatal(1, "accelerator_trainer_matrix_differentiation Y count %0d", dut0_y_count);
    if (dut0_ready_count != 1)
      $fatal(1, "accelerator_trainer_matrix_differentiation READY count %0d", dut0_ready_count);
    if (dut1_y_count != 4) $fatal(1, "accelerator_trainer_vector_differentiation Y count %0d", dut1_y_count);
    if (dut1_ready_count != 1)
      $fatal(1, "accelerator_trainer_vector_differentiation READY count %0d", dut1_ready_count);
    $display("PASS accelerator_trainer_differentiation_testbench");
    $finish;
  end
endmodule : accelerator_trainer_differentiation_testbench
