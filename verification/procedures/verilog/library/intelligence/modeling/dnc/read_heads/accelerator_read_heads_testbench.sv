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

// Connect the read heads stimulus source and selected test instances.
module accelerator_read_heads_testbench;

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

  //////////////////////////////////////////////////////////////////////////////
  // Signals
  //////////////////////////////////////////////////////////////////////////////

  // GLOBAL
  // Clock for the driver and monitor.
  wire clk;
  wire rst;

  // FREE GATES
  // CONTROL
  // Qualify input samples for free gates.
  wire f_in_enable_free_gates;
  wire f_out_enable_free_gates;
  wire start_free_gates;
  wire ready_free_gates;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_free_gates;
  wire [DATA_SIZE-1:0] f_in_free_gates;
  wire                 f_out_free_gates;

  // READ KEYS
  // CONTROL
  // Qualify input samples on the KEYS stream for read.
  wire k_in_i_enable_read_keys;
  wire k_in_k_enable_read_keys;
  wire k_out_i_enable_read_keys;
  wire k_out_k_enable_read_keys;
  wire start_read_keys;
  wire ready_read_keys;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_read_keys;
  wire [DATA_SIZE-1:0] size_w_in_read_keys;
  wire [DATA_SIZE-1:0] k_in_read_keys;
  wire [DATA_SIZE-1:0] k_out_read_keys;

  // READ MODES
  // CONTROL
  // Qualify input samples for read modes.
  wire pi_in_i_enable_read_modes;
  wire pi_in_p_enable_read_modes;
  wire pi_out_i_enable_read_modes;
  wire pi_out_p_enable_read_modes;
  wire start_read_modes;
  wire ready_read_modes;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_read_modes;
  wire [DATA_SIZE-1:0] pi_in_read_modes;
  wire [DATA_SIZE-1:0] pi_out_read_modes;

  // READ STRENGTHS
  // CONTROL
  // Qualify input samples for read strengths.
  wire beta_in_enable_read_strengths;
  wire beta_out_enable_read_strengths;
  wire start_read_strengths;
  wire ready_read_strengths;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_read_strengths;
  wire [DATA_SIZE-1:0] beta_in_read_strengths;
  wire [DATA_SIZE-1:0] beta_out_read_strengths;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // STIMULUS
  // Supply test vectors and handshake controls for read heads memory.
  accelerator_read_heads_memory_stimulus #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_heads_memory_stimulus (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // FREE GATES
    // CONTROL
    .accelerator_free_gates_start(start_free_gates),
    .accelerator_free_gates_ready(ready_free_gates),

    .accelerator_free_gates_f_in_enable (f_in_enable_free_gates),
    .accelerator_free_gates_f_out_enable(f_out_enable_free_gates),

    // DATA
    .accelerator_free_gates_size_r_in(size_r_in_free_gates),
    .accelerator_free_gates_f_in     (f_in_free_gates),
    .accelerator_free_gates_f_out    (f_out_free_gates),

    // READ KEYS
    // CONTROL
    .accelerator_read_keys_start(start_read_keys),
    .accelerator_read_keys_ready(ready_read_keys),

    .accelerator_read_keys_k_in_i_enable (k_in_i_enable_read_keys),
    .accelerator_read_keys_k_in_k_enable (k_in_k_enable_read_keys),
    .accelerator_read_keys_k_out_i_enable(k_out_i_enable_read_keys),
    .accelerator_read_keys_k_out_k_enable(k_out_k_enable_read_keys),

    // DATA
    .accelerator_read_keys_size_r_in(size_r_in_read_keys),
    .accelerator_read_keys_size_w_in(size_w_in_read_keys),
    .accelerator_read_keys_k_in     (k_in_read_keys),
    .accelerator_read_keys_k_out    (k_out_read_keys),

    // READ MODES
    // CONTROL
    .accelerator_read_modes_start(start_read_modes),
    .accelerator_read_modes_ready(ready_read_modes),

    .accelerator_read_modes_pi_in_i_enable (pi_in_i_enable_read_modes),
    .accelerator_read_modes_pi_in_p_enable (pi_in_p_enable_read_modes),
    .accelerator_read_modes_pi_out_i_enable(pi_out_i_enable_read_modes),
    .accelerator_read_modes_pi_out_p_enable(pi_out_p_enable_read_modes),

    // DATA
    .accelerator_read_modes_size_r_in(size_r_in_free_gates),
    .accelerator_read_modes_pi_in    (pi_in_read_modes),
    .accelerator_read_modes_pi_out   (pi_out_read_modes),

    // READ STRENGTHS
    // CONTROL
    .accelerator_read_strengths_start(start_read_strengths),
    .accelerator_read_strengths_ready(ready_read_strengths),

    .accelerator_read_strengths_beta_in_enable (beta_in_enable_read_strengths),
    .accelerator_read_strengths_beta_out_enable(beta_out_enable_read_strengths),

    // DATA
    .accelerator_read_strengths_size_r_in(size_r_in_free_gates),
    .accelerator_read_strengths_beta_in  (beta_in_read_strengths),
    .accelerator_read_strengths_beta_out (beta_out_read_strengths)
  );

  // FREE GATES
  accelerator_free_gates #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_free_gates (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_free_gates),
    .READY(ready_free_gates),

    .F_IN_ENABLE (f_in_enable_free_gates),
    .F_OUT_ENABLE(f_out_enable_free_gates),

    // DATA
    .SIZE_R_IN(size_r_in_free_gates),
    .F_IN     (f_in_free_gates),
    .F_OUT    (f_out_free_gates)
  );

  // READ KEYS
  accelerator_read_keys #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_keys (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_read_keys),
    .READY(ready_read_keys),

    .K_IN_I_ENABLE (k_in_i_enable_read_keys),
    .K_IN_K_ENABLE (k_in_k_enable_read_keys),
    .K_OUT_I_ENABLE(k_out_i_enable_read_keys),
    .K_OUT_K_ENABLE(k_out_k_enable_read_keys),

    // DATA
    .SIZE_R_IN(size_r_in_read_keys),
    .SIZE_W_IN(size_w_in_read_keys),
    .K_IN     (k_in_read_keys),
    .K_OUT    (k_out_read_keys)
  );

  // READ MODES
  accelerator_read_modes #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_modes (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_read_modes),
    .READY(ready_read_modes),

    .PI_IN_I_ENABLE (pi_in_i_enable_read_modes),
    .PI_IN_P_ENABLE (pi_in_p_enable_read_modes),
    .PI_OUT_I_ENABLE(pi_out_i_enable_read_modes),
    .PI_OUT_P_ENABLE(pi_out_p_enable_read_modes),

    // DATA
    .SIZE_R_IN(size_r_in_free_gates),
    .PI_IN    (pi_in_read_modes),
    .PI_OUT   (pi_out_read_modes)
  );

  // READ STRENGTHS
  accelerator_read_strengths #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_strengths (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_read_strengths),
    .READY(ready_read_strengths),

    .BETA_IN_ENABLE (beta_in_enable_read_strengths),
    .BETA_OUT_ENABLE(beta_out_enable_read_strengths),

    // DATA
    .SIZE_R_IN(size_r_in_free_gates),
    .BETA_IN  (beta_in_read_strengths),
    .BETA_OUT (beta_out_read_strengths)
  );

endmodule : accelerator_read_heads_testbench
