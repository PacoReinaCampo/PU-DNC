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
//              Peripheral-DNC for MPSoC                                      //
//              Differentiable Neural Computer for MPSoC                      //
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

// Compute the write content weighting from the supplied data streams.
module accelerator_write_content_weighting #(
  // Data and control widths in bits.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // Timing, request control and datapath interface.
  input                     clk,
  input                     rst,
  input                     start,
  output                    ready,
  input                     k_in_enable,
  output                    k_out_enable,
  input                     m_in_j_enable,
  input                     m_in_k_enable,
  output                    m_out_j_enable,
  output                    m_out_k_enable,
  output                    c_out_enable,
  input  [CONTROL_SIZE-1:0] size_n_in,
  input  [CONTROL_SIZE-1:0] size_w_in,
  input  [   DATA_SIZE-1:0] k_in,
  input  [   DATA_SIZE-1:0] m_in,
  input  [   DATA_SIZE-1:0] beta_in,
  output [   DATA_SIZE-1:0] c_out
);

  // Compute content-based addressing weights.
  accelerator_content_based_addressing #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_content (
    .clk           (clk),
    .rst           (rst),
    .start         (start),
    .ready         (ready),
    .k_in_enable   (k_in_enable),
    .k_out_enable  (k_out_enable),
    .m_in_i_enable (m_in_j_enable),
    .m_in_j_enable (m_in_k_enable),
    .m_out_i_enable(m_out_j_enable),
    .m_out_j_enable(m_out_k_enable),
    .c_out_enable  (c_out_enable),
    .size_i_in     (size_n_in),
    .size_j_in     (size_w_in),
    .k_in          (k_in),
    .m_in          (m_in),
    .beta_in       (beta_in),
    .c_out         (c_out)
  );

endmodule : accelerator_write_content_weighting
