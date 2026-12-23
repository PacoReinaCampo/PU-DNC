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

// Connect the top stimulus source and selected test instances.
module accelerator_top_testbench;

  //////////////////////////////////////////////////////////////////////////////
  // Types
  //////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  // SYSTEM-SIZE
  parameter DATA_SIZE = 64;
  parameter CONTROL_SIZE = 64;

  // Operand dimensions used by the selected tests.
  parameter X = 64;
  parameter Y = 64;
  parameter N = 64;
  parameter W = 64;
  parameter L = 64;
  parameter R = 64;

  // FUNCTIONALITY
  // Select the operations to exercise in this test.
  parameter STIMULUS_ACCELERATOR_TOP_TEST = 0;
  parameter STIMULUS_ACCELERATOR_TOP_CASE_0 = 0;
  parameter STIMULUS_ACCELERATOR_TOP_CASE_1 = 0;

  //////////////////////////////////////////////////////////////////////////////
  // Signals
  //////////////////////////////////////////////////////////////////////////////

  // GLOBAL
  // Clock for the driver and monitor.
  wire clk;
  wire rst;

  // TOP
  // CONTROL
  // Start and completion handshake for top.
  wire start_top;
  wire ready_top;

  // Qualify input samples for top.
  wire w_in_l_enable_top;
  wire w_in_x_enable_top;

  // Qualify output samples for top.
  wire w_out_l_enable_top;
  wire w_out_x_enable_top;

  // Qualify input samples for top.
  wire k_in_i_enable_top;
  wire k_in_l_enable_top;
  wire k_in_k_enable_top;

  // Qualify output samples for top.
  wire k_out_i_enable_top;
  wire k_out_l_enable_top;
  wire k_out_k_enable_top;

  // Qualify input samples for top.
  wire u_in_l_enable_top;
  wire u_in_p_enable_top;

  // Qualify output samples for top.
  wire u_out_l_enable_top;
  wire u_out_p_enable_top;

  // Qualify input samples for top.
  wire b_in_enable_top;

  // Qualify output samples for top.
  wire b_out_enable_top;

  // Qualify input samples for top.
  wire x_in_enable_top;
  wire y_out_enable_top;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_x_in_top;
  wire [DATA_SIZE-1:0] size_y_in_top;
  wire [DATA_SIZE-1:0] size_n_in_top;
  wire [DATA_SIZE-1:0] size_w_in_top;
  wire [DATA_SIZE-1:0] size_l_in_top;
  wire [DATA_SIZE-1:0] size_r_in_top;

  // Input samples for W.
  wire [DATA_SIZE-1:0] w_in_top;
  wire [DATA_SIZE-1:0] k_in_top;
  wire [DATA_SIZE-1:0] u_in_top;
  wire [DATA_SIZE-1:0] b_in_top;

  // Input samples for X.
  wire [DATA_SIZE-1:0] x_in_top;
  wire [DATA_SIZE-1:0] y_out_top;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // STIMULUS
  // Supply test vectors and handshake controls for top.
  accelerator_top_stimulus #(
    // SYSTEM-SIZE
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE),

    .X(X),
    .Y(Y),
    .N(N),
    .W(W),
    .L(L),
    .R(R),

    // FUNCTIONALITY
    .STIMULUS_ACCELERATOR_TOP_TEST  (STIMULUS_ACCELERATOR_TOP_TEST),
    .STIMULUS_ACCELERATOR_TOP_CASE_0(STIMULUS_ACCELERATOR_TOP_CASE_0),
    .STIMULUS_ACCELERATOR_TOP_CASE_1(STIMULUS_ACCELERATOR_TOP_CASE_1)
  ) u_top_stimulus (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .accelerator_top_start(start_top),
    .accelerator_top_ready(ready_top),

    .accelerator_top_w_in_l_enable(w_in_l_enable_top),
    .accelerator_top_w_in_x_enable(w_in_x_enable_top),

    .accelerator_top_w_out_l_enable(w_out_l_enable_top),
    .accelerator_top_w_out_x_enable(w_out_x_enable_top),

    .accelerator_top_k_in_i_enable(k_in_i_enable_top),
    .accelerator_top_k_in_l_enable(k_in_l_enable_top),
    .accelerator_top_k_in_k_enable(k_in_k_enable_top),

    .accelerator_top_k_out_i_enable(k_out_i_enable_top),
    .accelerator_top_k_out_l_enable(k_out_l_enable_top),
    .accelerator_top_k_out_k_enable(k_out_k_enable_top),

    .accelerator_top_u_in_l_enable(u_in_l_enable_top),
    .accelerator_top_u_in_p_enable(u_in_p_enable_top),

    .accelerator_top_u_out_l_enable(u_out_l_enable_top),
    .accelerator_top_u_out_p_enable(u_out_p_enable_top),

    .accelerator_top_b_in_enable(b_in_enable_top),

    .accelerator_top_b_out_enable(b_out_enable_top),

    .accelerator_top_x_in_enable (x_in_enable_top),
    .accelerator_top_y_out_enable(y_out_enable_top),

    // DATA
    .accelerator_top_size_x_in(size_x_in_top),
    .accelerator_top_size_y_in(size_y_in_top),
    .accelerator_top_size_n_in(size_n_in_top),
    .accelerator_top_size_w_in(size_w_in_top),
    .accelerator_top_size_l_in(size_l_in_top),
    .accelerator_top_size_r_in(size_r_in_top),

    .accelerator_top_w_in(w_in_top),
    .accelerator_top_k_in(k_in_top),
    .accelerator_top_u_in(u_in_top),
    .accelerator_top_b_in(b_in_top),

    .accelerator_top_x_in (x_in_top),
    .accelerator_top_y_out(y_out_top)
  );

  // TOP
  // Connect the DNC controller to the stream drivers.
  accelerator_top #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_top (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_top),
    .ready(ready_top),

    .w_in_l_enable(w_in_l_enable_top),
    .w_in_x_enable(w_in_x_enable_top),

    .w_out_l_enable(w_out_l_enable_top),
    .w_out_x_enable(w_out_x_enable_top),

    .k_in_i_enable(k_in_i_enable_top),
    .k_in_l_enable(k_in_l_enable_top),
    .k_in_k_enable(k_in_k_enable_top),

    .k_out_i_enable(k_out_i_enable_top),
    .k_out_l_enable(k_out_l_enable_top),
    .k_out_k_enable(k_out_k_enable_top),

    .u_in_l_enable(u_in_l_enable_top),
    .u_in_p_enable(u_in_p_enable_top),

    .u_out_l_enable(u_out_l_enable_top),
    .u_out_p_enable(u_out_p_enable_top),

    .b_in_enable(b_in_enable_top),

    .b_out_enable(b_out_enable_top),

    .x_in_enable (x_in_enable_top),
    .y_out_enable(y_out_enable_top),

    // DATA
    .size_x_in(size_x_in_top),
    .size_y_in(size_y_in_top),
    .size_n_in(size_n_in_top),
    .size_w_in(size_w_in_top),
    .size_l_in(size_l_in_top),
    .size_r_in(size_r_in_top),

    .w_in(w_in_top),
    .k_in(k_in_top),
    .u_in(u_in_top),
    .b_in(b_in_top),

    .x_in (x_in_top),
    .y_out(y_out_top)
  );

endmodule : accelerator_top_testbench
