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

// Connect the write heads stimulus source and selected test instances.
module accelerator_write_heads_testbench;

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

  // ALLOCATION GATE
  // CONTROL
  // Start and completion handshake for allocation gate.
  wire start_allocation_gate;
  wire ready_allocation_gate;

  // DATA
  // Input samples for GA.
  wire [DATA_SIZE-1:0] ga_in_allocation_gate;
  wire                 ga_out_allocation_gate;

  // ERASE VECTOR
  // CONTROL
  // Start and completion handshake for erase vector.
  wire start_erase_vector;
  wire ready_erase_vector;

  // Qualify input samples for erase vector.
  wire e_in_enable_erase_vector;
  wire e_out_enable_erase_vector;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_w_in_erase_vector;
  wire [DATA_SIZE-1:0] e_in_erase_vector;
  wire                 e_out_erase_vector;

  // WRITE GATE
  // CONTROL
  // Start and completion handshake for write gate.
  wire start_write_gate;
  wire ready_write_gate;

  // DATA
  // Input samples for GW.
  wire [DATA_SIZE-1:0] gw_in_write_gate;
  wire                 gw_out_write_gate;

  // WRITE KEY
  // CONTROL
  // Start and completion handshake for write key.
  wire start_write_key;
  wire ready_write_key;

  // Qualify input samples on the KEY stream for write.
  wire k_in_enable_write_key;
  wire k_out_enable_write_key;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_w_in_write_key;
  wire [DATA_SIZE-1:0] k_in_write_key;
  wire [DATA_SIZE-1:0] k_out_write_key;

  // WRITE STRENGHT
  // CONTROL
  // Start and completion handshake for write strength.
  wire start_write_strength;
  wire ready_write_strength;

  // DATA
  // Input samples for beta.
  wire [DATA_SIZE-1:0] beta_in_write_strength;
  wire [DATA_SIZE-1:0] beta_out_write_strength;

  // WRITE VECTOR
  // CONTROL
  // Start and completion handshake for write vector.
  wire start_write_vector;
  wire ready_write_vector;

  // Qualify input samples for write vector.
  wire v_in_enable_write_vector;
  wire v_out_enable_write_vector;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_w_in_write_vector;
  wire [DATA_SIZE-1:0] v_in_write_vector;
  wire [DATA_SIZE-1:0] v_out_write_vector;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // STIMULUS
  // Supply test vectors and handshake controls for write heads.
  accelerator_write_heads_stimulus #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_heads_stimulus (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // ALLOCATION GATE
    // CONTROL
    .accelerator_allocation_gate_start(start_allocation_gate),
    .accelerator_allocation_gate_ready(ready_allocation_gate),

    // DATA
    .accelerator_allocation_gate_ga_in (ga_in_allocation_gate),
    .accelerator_allocation_gate_ga_out(ga_out_allocation_gate),

    // ERASE VECTOR
    // CONTROL
    .accelerator_erase_vector_start(start_erase_vector),
    .accelerator_erase_vector_ready(ready_erase_vector),

    .accelerator_erase_vector_e_in_enable (e_in_enable_erase_vector),
    .accelerator_erase_vector_e_out_enable(e_out_enable_erase_vector),

    // DATA
    .accelerator_erase_vector_size_w_in(size_w_in_erase_vector),
    .accelerator_erase_vector_e_in     (e_in_erase_vector),
    .accelerator_erase_vector_e_out    (e_out_erase_vector),

    // WRITE GATE
    // CONTROL
    .accelerator_write_gate_start(start_write_gate),
    .accelerator_write_gate_ready(ready_write_gate),

    // DATA
    .accelerator_write_gate_gw_in (gw_in_write_gate),
    .accelerator_write_gate_gw_out(gw_out_write_gate),

    // WRITE KEY
    // CONTROL
    .accelerator_write_key_start(start_write_key),
    .accelerator_write_key_ready(ready_write_key),

    .accelerator_write_key_k_in_enable (k_in_enable_write_key),
    .accelerator_write_key_k_out_enable(k_out_enable_write_key),

    // DATA
    .accelerator_write_key_size_w_in(size_w_in_write_key),
    .accelerator_write_key_k_in     (k_in_write_key),
    .accelerator_write_key_k_out    (k_out_write_key),

    // WRITE STRENGTH
    // CONTROL
    .accelerator_write_strength_start(start_write_strength),
    .accelerator_write_strength_ready(ready_write_strength),

    // DATA
    .accelerator_write_strength_beta_in (beta_in_write_strength),
    .accelerator_write_strength_beta_out(beta_out_write_strength),

    // WRITE VECTOR
    // CONTROL
    .accelerator_write_vector_start(start_write_vector),
    .accelerator_write_vector_ready(ready_write_vector),

    .accelerator_write_vector_v_in_enable (v_in_enable_write_vector),
    .accelerator_write_vector_v_out_enable(v_out_enable_write_vector),

    // DATA
    .accelerator_write_vector_size_w_in(size_w_in_write_vector),
    .accelerator_write_vector_v_in     (v_in_write_vector),
    .accelerator_write_vector_v_out    (v_out_write_vector)
  );

  // ALLOCATION GATE
  accelerator_allocation_gate #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_allocation_gate (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_allocation_gate),
    .READY(ready_allocation_gate),

    // DATA
    .GA_IN (ga_in_allocation_gate),
    .GA_OUT(ga_out_allocation_gate)
  );

  // ERASE VECTOR
  accelerator_erase_vector #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_erase_vector (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_erase_vector),
    .READY(ready_erase_vector),

    .E_IN_ENABLE (e_in_enable_erase_vector),
    .E_OUT_ENABLE(e_out_enable_erase_vector),

    // DATA
    .SIZE_W_IN(size_w_in_erase_vector),
    .E_IN     (e_in_erase_vector),
    .E_OUT    (e_out_erase_vector)
  );

  // WRITE GATE
  accelerator_write_gate #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_gate (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_write_gate),
    .READY(ready_write_gate),

    // DATA
    .GW_IN (gw_in_write_gate),
    .GW_OUT(gw_out_write_gate)
  );

  // WRITE KEY
  accelerator_write_key #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_key (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_write_key),
    .READY(ready_write_key),

    .K_IN_ENABLE (k_in_enable_write_key),
    .K_OUT_ENABLE(k_out_enable_write_key),

    // DATA
    .SIZE_W_IN(size_w_in_write_key),
    .K_IN     (k_in_write_key),
    .K_OUT    (k_out_write_key)
  );

  // WRITE STRENGTH
  accelerator_write_strength #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_strength (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_write_strength),
    .READY(ready_write_strength),

    // DATA
    .BETA_IN (beta_in_write_strength),
    .BETA_OUT(beta_out_write_strength)
  );

  // WRITE VECTOR
  accelerator_write_vector #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_vector (
    // GLOBAL
    .CLK(clk),
    .RST(rst),

    // CONTROL
    .START(start_write_vector),
    .READY(ready_write_vector),

    .V_IN_ENABLE (v_in_enable_write_vector),
    .V_OUT_ENABLE(v_out_enable_write_vector),

    // DATA
    .SIZE_W_IN(size_w_in_write_vector),
    .V_IN     (v_in_write_vector),
    .V_OUT    (v_out_write_vector)
  );

endmodule : accelerator_write_heads_testbench
