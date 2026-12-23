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
//              PU-DNC                                                        //
//              DNC synthesis wrapper                                         //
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

// Bind the accelerator data and control streams for out-of-context synthesis.
module accelerator_top_synthesis #(
  // Data and control widths in bits.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // Clock and reset inputs.
  input wire clk,
  input wire rst,

  // Request and completion handshake.
  input  wire  start,
  output logic ready,
  input  wire  w_in_l_enable,
  input  wire  w_in_x_enable,
  output logic w_out_l_enable,
  output logic w_out_x_enable,
  input  wire  k_in_i_enable,
  input  wire  k_in_l_enable,
  input  wire  k_in_k_enable,
  output logic k_out_i_enable,
  output logic k_out_l_enable,
  output logic k_out_k_enable,
  input  wire  u_in_l_enable,
  input  wire  u_in_p_enable,
  output logic u_out_l_enable,
  output logic u_out_p_enable,
  input  wire  v_in_l_enable,
  input  wire  v_in_s_enable,
  output logic v_out_l_enable,
  output logic v_out_s_enable,
  input  wire  d_in_i_enable,
  input  wire  d_in_l_enable,
  input  wire  d_in_m_enable,
  output logic d_out_i_enable,
  output logic d_out_l_enable,
  output logic d_out_m_enable,
  input  wire  b_in_enable,
  output logic b_out_enable,
  input  wire  x_in_enable,
  output logic x_out_enable,
  input  wire  p_in_i_enable,
  input  wire  p_in_y_enable,
  input  wire  p_in_k_enable,
  output logic p_out_i_enable,
  output logic p_out_y_enable,
  output logic p_out_k_enable,
  input  wire  q_in_y_enable,
  input  wire  q_in_l_enable,
  output logic q_out_y_enable,
  output logic q_out_l_enable,
  output logic y_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_x_in,
  input  wire  [CONTROL_SIZE-1:0] size_y_in,
  input  wire  [CONTROL_SIZE-1:0] size_n_in,
  input  wire  [CONTROL_SIZE-1:0] size_w_in,
  input  wire  [CONTROL_SIZE-1:0] size_l_in,
  input  wire  [CONTROL_SIZE-1:0] size_r_in,
  input  wire  [   DATA_SIZE-1:0] w_in,
  input  wire  [   DATA_SIZE-1:0] k_in,
  input  wire  [   DATA_SIZE-1:0] u_in,
  input  wire  [   DATA_SIZE-1:0] v_in,
  input  wire  [   DATA_SIZE-1:0] d_in,
  input  wire  [   DATA_SIZE-1:0] b_in,
  input  wire  [   DATA_SIZE-1:0] x_in,
  input  wire  [   DATA_SIZE-1:0] p_in,
  input  wire  [   DATA_SIZE-1:0] q_in,
  output logic [   DATA_SIZE-1:0] y_out
);

  // Connect the DNC datapath to the local control interface.
  accelerator_top #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_core (
    .clk           (clk),
    .rst           (rst),
    .start         (start),
    .ready         (ready),
    .w_in_l_enable (w_in_l_enable),
    .w_in_x_enable (w_in_x_enable),
    .w_out_l_enable(w_out_l_enable),
    .w_out_x_enable(w_out_x_enable),
    .k_in_i_enable (k_in_i_enable),
    .k_in_l_enable (k_in_l_enable),
    .k_in_k_enable (k_in_k_enable),
    .k_out_i_enable(k_out_i_enable),
    .k_out_l_enable(k_out_l_enable),
    .k_out_k_enable(k_out_k_enable),
    .u_in_l_enable (u_in_l_enable),
    .u_in_p_enable (u_in_p_enable),
    .u_out_l_enable(u_out_l_enable),
    .u_out_p_enable(u_out_p_enable),
    .v_in_l_enable (v_in_l_enable),
    .v_in_s_enable (v_in_s_enable),
    .v_out_l_enable(v_out_l_enable),
    .v_out_s_enable(v_out_s_enable),
    .d_in_i_enable (d_in_i_enable),
    .d_in_l_enable (d_in_l_enable),
    .d_in_m_enable (d_in_m_enable),
    .d_out_i_enable(d_out_i_enable),
    .d_out_l_enable(d_out_l_enable),
    .d_out_m_enable(d_out_m_enable),
    .b_in_enable   (b_in_enable),
    .b_out_enable  (b_out_enable),
    .x_in_enable   (x_in_enable),
    .x_out_enable  (x_out_enable),
    .p_in_i_enable (p_in_i_enable),
    .p_in_y_enable (p_in_y_enable),
    .p_in_k_enable (p_in_k_enable),
    .p_out_i_enable(p_out_i_enable),
    .p_out_y_enable(p_out_y_enable),
    .p_out_k_enable(p_out_k_enable),
    .q_in_y_enable (q_in_y_enable),
    .q_in_l_enable (q_in_l_enable),
    .q_out_y_enable(q_out_y_enable),
    .q_out_l_enable(q_out_l_enable),
    .y_out_enable  (y_out_enable),
    .size_x_in     (size_x_in),
    .size_y_in     (size_y_in),
    .size_n_in     (size_n_in),
    .size_w_in     (size_w_in),
    .size_l_in     (size_l_in),
    .size_r_in     (size_r_in),
    .w_in          (w_in),
    .k_in          (k_in),
    .u_in          (u_in),
    .v_in          (v_in),
    .d_in          (d_in),
    .b_in          (b_in),
    .x_in          (x_in),
    .p_in          (p_in),
    .q_in          (q_in),
    .y_out         (y_out)
  );
endmodule : accelerator_top_synthesis
