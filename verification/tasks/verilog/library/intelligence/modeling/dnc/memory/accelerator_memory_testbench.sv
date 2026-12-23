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

// Connect the memory stimulus source and selected test instances.
module accelerator_memory_testbench;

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

  // ALLOCATION WEIGHTING
  // CONTROL
  // Start and completion handshake for allocation weighting.
  wire start_allocation_weighting;
  wire ready_allocation_weighting;

  // Qualify input samples for allocation weighting.
  wire u_in_enable_allocation_weighting;

  // Qualify output samples for allocation weighting.
  wire u_out_enable_allocation_weighting;

  // Qualify output samples for allocation weighting.
  wire a_out_enable_allocation_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_allocation_weighting;

  // Input samples for U.
  wire [DATA_SIZE-1:0] u_in_allocation_weighting;

  // Output samples for A.
  wire [DATA_SIZE-1:0] a_out_allocation_weighting;

  // BACKWARD WEIGHTING
  // CONTROL
  // Start and completion handshake for backward weighting.
  wire start_backward_weighting;
  wire ready_backward_weighting;

  // Qualify input samples for backward weighting.
  wire l_in_g_enable_backward_weighting;
  wire l_in_j_enable_backward_weighting;

  // Qualify input samples for backward weighting.
  wire w_in_i_enable_backward_weighting;
  wire w_in_j_enable_backward_weighting;

  // Qualify stream samples for backward weighting.
  wire b_i_enable_backward_weighting;
  wire b_j_enable_backward_weighting;

  // Qualify output samples for backward weighting.
  wire b_out_i_enable_backward_weighting;
  wire b_out_j_enable_backward_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_backward_weighting;
  wire [DATA_SIZE-1:0] size_n_in_backward_weighting;

  // Input samples for L.
  wire [DATA_SIZE-1:0] l_in_backward_weighting;
  wire [DATA_SIZE-1:0] w_in_backward_weighting;

  // Output samples for B.
  wire [DATA_SIZE-1:0] b_out_backward_weighting;

  // FORWARD WEIGHTING
  // CONTROL
  // Start and completion handshake for forward weighting.
  wire start_forward_weighting;
  wire ready_forward_weighting;

  // Qualify input samples for forward weighting.
  wire l_in_g_enable_forward_weighting;
  wire l_in_j_enable_forward_weighting;

  // Qualify input samples for forward weighting.
  wire w_in_i_enable_forward_weighting;
  wire w_in_j_enable_forward_weighting;

  // Qualify stream samples for forward weighting.
  wire f_i_enable_forward_weighting;
  wire f_j_enable_forward_weighting;

  // Qualify output samples for forward weighting.
  wire f_out_i_enable_forward_weighting;
  wire f_out_j_enable_forward_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_forward_weighting;
  wire [DATA_SIZE-1:0] size_n_in_forward_weighting;

  // Input samples for L.
  wire [DATA_SIZE-1:0] l_in_forward_weighting;

  // Input samples for W.
  wire [DATA_SIZE-1:0] w_in_forward_weighting;

  // Output samples for F.
  wire [DATA_SIZE-1:0] f_out_forward_weighting;

  // MEMORY MATRIX
  // CONTROL
  // Start and completion handshake for memory matrix.
  wire start_memory_matrix;
  wire ready_memory_matrix;

  // Qualify input samples for memory matrix.
  wire m_in_j_enable_memory_matrix;
  wire m_in_k_enable_memory_matrix;

  // Qualify input samples for memory matrix.
  wire w_in_j_enable_memory_matrix;
  wire v_in_k_enable_memory_matrix;
  wire e_in_k_enable_memory_matrix;

  // Qualify output samples for memory matrix.
  wire w_out_j_enable_memory_matrix;
  wire v_out_k_enable_memory_matrix;
  wire e_out_k_enable_memory_matrix;

  // Qualify output samples for memory matrix.
  wire m_out_j_enable_memory_matrix;
  wire m_out_k_enable_memory_matrix;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_memory_matrix;
  wire [DATA_SIZE-1:0] size_w_in_memory_matrix;

  // Input samples for M.
  wire [DATA_SIZE-1:0] m_in_memory_matrix;

  // Input samples for W.
  wire [DATA_SIZE-1:0] w_in_memory_matrix;
  wire [DATA_SIZE-1:0] v_in_memory_matrix;
  wire [DATA_SIZE-1:0] e_in_memory_matrix;

  // Output samples for M.
  wire [DATA_SIZE-1:0] m_out_memory_matrix;

  // MEMORY RETENTION VECTOR
  // CONTROL
  // Start and completion handshake for memory retention vector.
  wire start_memory_retention_vector;
  wire ready_memory_retention_vector;

  // Qualify input samples for memory retention vector.
  wire f_in_enable_memory_retention_vector;

  // Qualify output samples for memory retention vector.
  wire f_out_enable_memory_retention_vector;

  // Qualify input samples for memory retention vector.
  wire w_in_i_enable_memory_retention_vector;
  wire w_in_j_enable_memory_retention_vector;

  // Qualify output samples for memory retention vector.
  wire w_out_i_enable_memory_retention_vector;
  wire w_out_j_enable_memory_retention_vector;

  // Qualify output samples for memory retention vector.
  wire psi_out_enable_memory_retention_vector;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_memory_retention_vector;
  wire [DATA_SIZE-1:0] size_n_in_memory_retention_vector;

  // Input samples for F.
  wire [DATA_SIZE-1:0] f_in_memory_retention_vector;
  wire [DATA_SIZE-1:0] w_in_memory_retention_vector;

  // Output samples for PSI.
  wire [DATA_SIZE-1:0] psi_out_memory_retention_vector;

  // PRECEDENCE WEIGHTING
  // CONTROL
  // Start and completion handshake for precedence weighting.
  wire start_precedence_weighting;
  wire ready_precedence_weighting;

  // Qualify input samples for precedence weighting.
  wire w_in_enable_precedence_weighting;
  wire p_in_enable_precedence_weighting;

  // Qualify output samples for precedence weighting.
  wire w_out_enable_precedence_weighting;
  wire p_out_enable_precedence_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_precedence_weighting;
  wire [DATA_SIZE-1:0] size_n_in_precedence_weighting;

  // Input samples for W.
  wire [DATA_SIZE-1:0] w_in_precedence_weighting;
  wire [DATA_SIZE-1:0] p_in_precedence_weighting;

  // Output samples for P.
  wire [DATA_SIZE-1:0] p_out_precedence_weighting;

  // READ CONTENT WEIGHTING
  // CONTROL
  // Start and completion handshake for read content weighting.
  wire start_read_content_weighting;
  wire ready_read_content_weighting;

  // Qualify input samples for read content weighting.
  wire k_in_enable_read_content_weighting;

  // Qualify output samples for read content weighting.
  wire k_out_enable_read_content_weighting;

  // Qualify input samples for read content weighting.
  wire m_in_j_enable_read_content_weighting;
  wire m_in_k_enable_read_content_weighting;

  // Qualify output samples for read content weighting.
  wire m_out_j_enable_read_content_weighting;
  wire m_out_k_enable_read_content_weighting;

  // Qualify output samples for read content weighting.
  wire c_out_enable_read_content_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_read_content_weighting;
  wire [DATA_SIZE-1:0] size_w_in_read_content_weighting;

  // Input samples for K.
  wire [DATA_SIZE-1:0] k_in_read_content_weighting;
  wire [DATA_SIZE-1:0] m_in_read_content_weighting;
  wire [DATA_SIZE-1:0] beta_in_read_content_weighting;

  // Output samples for C.
  wire [DATA_SIZE-1:0] c_out_read_content_weighting;

  // READ VECTORS
  // CONTROL
  // Start and completion handshake for read vectors.
  wire start_read_vectors;
  wire ready_read_vectors;

  // Qualify input samples for read vectors.
  wire m_in_j_enable_read_vectors;
  wire m_in_k_enable_read_vectors;

  // Qualify output samples for read vectors.
  wire m_out_j_enable_read_vectors;
  wire m_out_k_enable_read_vectors;

  // Qualify input samples for read vectors.
  wire w_in_i_enable_read_vectors;
  wire w_in_j_enable_read_vectors;

  // Qualify output samples for read vectors.
  wire w_out_i_enable_read_vectors;
  wire w_out_j_enable_read_vectors;

  // Qualify output samples for read vectors.
  wire r_out_i_enable_read_vectors;
  wire r_out_k_enable_read_vectors;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_read_vectors;
  wire [DATA_SIZE-1:0] size_n_in_read_vectors;
  wire [DATA_SIZE-1:0] size_w_in_read_vectors;

  // Input samples for M.
  wire [DATA_SIZE-1:0] m_in_read_vectors;
  wire [DATA_SIZE-1:0] w_in_read_vectors;

  // Output samples for R.
  wire [DATA_SIZE-1:0] r_out_read_vectors;

  // READ WEIGHTING
  // CONTROL
  // Start and completion handshake for read weighting.
  wire start_read_weighting;
  wire ready_read_weighting;

  // Qualify input samples for read weighting.
  wire pi_in_i_enable_read_weighting;
  wire pi_in_p_enable_read_weighting;

  // Qualify output samples for read weighting.
  wire pi_out_i_enable_read_weighting;
  wire pi_out_p_enable_read_weighting;

  // Qualify input samples for read weighting.
  wire b_in_i_enable_read_weighting;
  wire b_in_j_enable_read_weighting;

  // Qualify output samples for read weighting.
  wire b_out_i_enable_read_weighting;
  wire b_out_j_enable_read_weighting;

  // Qualify input samples for read weighting.
  wire c_in_i_enable_read_weighting;
  wire c_in_j_enable_read_weighting;

  // Qualify output samples for read weighting.
  wire c_out_i_enable_read_weighting;
  wire c_out_j_enable_read_weighting;

  // Qualify input samples for read weighting.
  wire f_in_i_enable_read_weighting;
  wire f_in_j_enable_read_weighting;

  // Qualify output samples for read weighting.
  wire f_out_i_enable_read_weighting;
  wire f_out_j_enable_read_weighting;

  // Qualify output samples for read weighting.
  wire w_out_i_enable_read_weighting;
  wire w_out_j_enable_read_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_read_weighting;
  wire [DATA_SIZE-1:0] size_n_in_read_weighting;

  // Input samples for PI.
  wire [DATA_SIZE-1:0] pi_in_read_weighting;

  // Input samples for B.
  wire [DATA_SIZE-1:0] b_in_read_weighting;
  wire [DATA_SIZE-1:0] c_in_read_weighting;
  wire [DATA_SIZE-1:0] f_in_read_weighting;

  // Output samples for W.
  wire [DATA_SIZE-1:0] w_out_read_weighting;

  // TEMPORAL LINK MATRIX
  // CONTROL
  // Start and completion handshake for temporal link matrix.
  wire start_temporal_link_matrix;
  wire ready_temporal_link_matrix;

  // Qualify input samples for temporal link matrix.
  wire l_in_g_enable_temporal_link_matrix;
  wire l_in_j_enable_temporal_link_matrix;

  // Qualify input samples for temporal link matrix.
  wire w_in_enable_temporal_link_matrix;
  wire p_in_enable_temporal_link_matrix;

  // Qualify output samples for temporal link matrix.
  wire w_out_enable_temporal_link_matrix;
  wire p_out_enable_temporal_link_matrix;

  // Qualify output samples for temporal link matrix.
  wire l_out_g_enable_temporal_link_matrix;
  wire l_out_j_enable_temporal_link_matrix;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_temporal_link_matrix;

  // Input samples for L.
  wire [DATA_SIZE-1:0] l_in_temporal_link_matrix;
  wire [DATA_SIZE-1:0] w_in_temporal_link_matrix;
  wire [DATA_SIZE-1:0] p_in_temporal_link_matrix;

  // Output samples for L.
  wire [DATA_SIZE-1:0] l_out_temporal_link_matrix;

  // USAGE VECTOR
  // CONTROL
  // Start and completion handshake for usage vector.
  wire start_usage_vector;
  wire ready_usage_vector;

  // Qualify input samples for usage vector.
  wire u_in_enable_usage_vector;
  wire w_in_enable_usage_vector;
  wire psi_in_enable_usage_vector;

  // Qualify output samples for usage vector.
  wire u_out_enable_usage_vector;
  wire w_out_enable_usage_vector;
  wire psi_out_enable_usage_vector;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_usage_vector;

  // Input samples for U.
  wire [DATA_SIZE-1:0] u_in_usage_vector;
  wire [DATA_SIZE-1:0] w_in_usage_vector;
  wire [DATA_SIZE-1:0] psi_in_usage_vector;

  // Output samples for U.
  wire [DATA_SIZE-1:0] u_out_usage_vector;

  // WRITE CONTENT WEIGHTING
  // CONTROL
  // Start and completion handshake for write content weighting.
  wire start_write_content_weighting;
  wire ready_write_content_weighting;

  // Qualify input samples for write content weighting.
  wire k_in_enable_write_content_weighting;

  // Qualify output samples for write content weighting.
  wire k_out_enable_write_content_weighting;

  // Qualify input samples for write content weighting.
  wire m_in_j_enable_write_content_weighting;
  wire m_in_k_enable_write_content_weighting;

  // Qualify output samples for write content weighting.
  wire m_out_j_enable_write_content_weighting;
  wire m_out_k_enable_write_content_weighting;

  // Qualify output samples for write content weighting.
  wire c_out_enable_write_content_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_write_content_weighting;
  wire [DATA_SIZE-1:0] size_w_in_write_content_weighting;

  // Input samples for K.
  wire [DATA_SIZE-1:0] k_in_write_content_weighting;
  wire [DATA_SIZE-1:0] m_in_write_content_weighting;
  wire [DATA_SIZE-1:0] beta_in_write_content_weighting;

  // Output samples for C.
  wire [DATA_SIZE-1:0] c_out_content_weighting;

  // WRITE WEIGHTING
  // CONTROL
  // Start and completion handshake for write weighting.
  wire start_write_weighting;
  wire ready_write_weighting;

  // Qualify input samples for write weighting.
  wire a_in_enable_write_weighting;
  wire c_in_enable_write_weighting;

  // Qualify output samples for write weighting.
  wire a_out_enable_write_weighting;
  wire c_out_enable_write_weighting;

  // Qualify output samples for write weighting.
  wire w_out_enable_write_weighting;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_n_in_write_weighting;

  // Input samples for A.
  wire [DATA_SIZE-1:0] a_in_write_weighting;
  wire [DATA_SIZE-1:0] c_in_write_weighting;

  // Input samples for GA.
  wire [DATA_SIZE-1:0] ga_in_write_weighting;
  wire [DATA_SIZE-1:0] gw_in_write_weighting;

  // Output samples for W.
  wire [DATA_SIZE-1:0] w_out_write_weighting;

  // ADDRESSING
  // CONTROL
  // Start and completion handshake for addressing.
  wire start_addressing;
  wire ready_addressing;

  // Qualify input samples for addressing.
  wire k_read_in_i_enable_addressing;
  wire k_read_in_k_enable_addressing;

  // Qualify output samples for addressing.
  wire k_read_out_i_enable_addressing;
  wire k_read_out_k_enable_addressing;

  // Qualify input samples for addressing.
  wire beta_read_in_enable_addressing;

  // Qualify output samples for addressing.
  wire beta_read_out_enable_addressing;

  // Qualify input samples for addressing.
  wire f_read_in_enable_addressing;

  // Qualify output samples for addressing.
  wire f_read_out_enable_addressing;

  // Qualify input samples for addressing.
  wire pi_read_in_enable_addressing;

  // Qualify output samples for addressing.
  wire pi_read_out_enable_addressing;

  // Qualify input samples for addressing.
  wire k_write_in_k_enable_addressing;

  // Qualify output samples for addressing.
  wire k_write_out_k_enable_addressing;

  // Qualify input samples for addressing.
  wire e_write_in_k_enable_addressing;

  // Qualify output samples for addressing.
  wire e_write_out_k_enable_addressing;

  // Qualify input samples for addressing.
  wire v_write_in_k_enable_addressing;

  // Qualify output samples for addressing.
  wire v_write_out_k_enable_addressing;

  // Qualify output samples for addressing.
  wire r_out_i_enable_addressing;
  wire r_out_k_enable_addressing;

  // DATA
  // Operand dimensions and data for the current operation.
  wire [DATA_SIZE-1:0] size_r_in_addressing;
  wire [DATA_SIZE-1:0] size_w_in_addressing;

  // Input samples on the READ stream for k.
  wire [DATA_SIZE-1:0] k_read_in_addressing;
  wire [DATA_SIZE-1:0] beta_read_in_addressing;
  wire [DATA_SIZE-1:0] f_read_in_addressing;
  wire [DATA_SIZE-1:0] pi_read_in_addressing;

  // Input samples for k write.
  wire [DATA_SIZE-1:0] k_write_in_addressing;
  wire [DATA_SIZE-1:0] beta_write_in_addressing;
  wire [DATA_SIZE-1:0] e_write_in_addressing;
  wire [DATA_SIZE-1:0] v_write_in_addressing;
  wire [DATA_SIZE-1:0] ga_write_in_addressing;
  wire [DATA_SIZE-1:0] gw_write_in_addressing;

  // Output samples for R.
  wire [DATA_SIZE-1:0] r_out_addressing;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // STIMULUS
  // Supply test vectors and handshake controls for memory.
  accelerator_memory_stimulus #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_memory_stimulus (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .accelerator_memory_start(start_addressing),
    .accelerator_memory_ready(ready_addressing),

    .accelerator_memory_k_read_in_i_enable(k_read_in_i_enable_addressing),
    .accelerator_memory_k_read_in_k_enable(k_read_in_k_enable_addressing),

    .accelerator_memory_k_read_out_i_enable(k_read_out_i_enable_addressing),
    .accelerator_memory_k_read_out_k_enable(k_read_out_k_enable_addressing),

    .accelerator_memory_beta_read_in_enable(beta_read_in_enable_addressing),

    .accelerator_memory_beta_read_out_enable(beta_read_out_enable_addressing),

    .accelerator_memory_f_read_in_enable(f_read_in_enable_addressing),

    .accelerator_memory_f_read_out_enable(f_read_out_enable_addressing),

    .accelerator_memory_pi_read_in_enable(pi_read_in_enable_addressing),

    .accelerator_memory_pi_read_out_enable(pi_read_out_enable_addressing),

    .accelerator_memory_k_write_in_k_enable(k_write_in_k_enable_addressing),

    .accelerator_memory_k_write_out_k_enable(k_write_out_k_enable_addressing),

    .accelerator_memory_e_write_in_k_enable(e_write_in_k_enable_addressing),

    .accelerator_memory_e_write_out_k_enable(e_write_out_k_enable_addressing),

    .accelerator_memory_v_write_in_k_enable(v_write_in_k_enable_addressing),

    .accelerator_memory_v_write_out_k_enable(v_write_out_k_enable_addressing),

    .accelerator_memory_r_out_i_enable(r_out_i_enable_addressing),
    .accelerator_memory_r_out_k_enable(r_out_k_enable_addressing),

    // DATA
    .accelerator_memory_size_r_in(size_r_in_addressing),
    .accelerator_memory_size_w_in(size_w_in_addressing),

    .accelerator_memory_k_read_in   (k_read_in_addressing),
    .accelerator_memory_beta_read_in(beta_read_in_addressing),
    .accelerator_memory_f_read_in   (f_read_in_addressing),
    .accelerator_memory_pi_read_in  (pi_read_in_addressing),

    .accelerator_memory_k_write_in   (k_write_in_addressing),
    .accelerator_memory_beta_write_in(beta_write_in_addressing),
    .accelerator_memory_e_write_in   (e_write_in_addressing),
    .accelerator_memory_v_write_in   (v_write_in_addressing),
    .accelerator_memory_ga_write_in  (ga_write_in_addressing),
    .accelerator_memory_gw_write_in  (gw_write_in_addressing),

    .accelerator_memory_r_out(r_out_addressing)
  );

  // ALLOCATION WEIGHTING
  accelerator_allocation_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_allocation_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_allocation_weighting),
    .ready(ready_allocation_weighting),

    .u_in_enable(u_in_enable_allocation_weighting),

    .u_out_enable(u_out_enable_allocation_weighting),

    .a_out_enable(a_out_enable_allocation_weighting),

    // DATA
    .size_n_in(size_n_in_allocation_weighting),

    .u_in(u_in_allocation_weighting),

    .a_out(a_out_allocation_weighting)
  );

  // BACKWARD WEIGHTING
  accelerator_backward_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_backward_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_backward_weighting),
    .ready(ready_backward_weighting),

    .l_in_g_enable(l_in_g_enable_backward_weighting),
    .l_in_j_enable(l_in_j_enable_backward_weighting),

    .w_in_i_enable(w_in_i_enable_backward_weighting),
    .w_in_j_enable(w_in_j_enable_backward_weighting),

    .w_out_i_enable(b_i_enable_backward_weighting),
    .w_out_j_enable(b_j_enable_backward_weighting),

    .b_out_i_enable(b_out_i_enable_backward_weighting),
    .b_out_j_enable(b_out_j_enable_backward_weighting),

    // DATA
    .size_r_in(size_r_in_backward_weighting),
    .size_n_in(size_n_in_backward_weighting),

    .l_in(l_in_backward_weighting),

    .w_in(w_in_backward_weighting),

    .b_out(b_out_backward_weighting)
  );

  // FORWARD WEIGHTING
  accelerator_forward_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_forward_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_forward_weighting),
    .ready(ready_forward_weighting),

    .l_in_g_enable(l_in_g_enable_forward_weighting),
    .l_in_j_enable(l_in_j_enable_forward_weighting),

    .w_in_i_enable(w_in_i_enable_forward_weighting),
    .w_in_j_enable(w_in_j_enable_forward_weighting),

    .F_I_ENABLE(f_i_enable_forward_weighting),
    .F_J_ENABLE(f_j_enable_forward_weighting),

    .f_out_i_enable(f_out_i_enable_forward_weighting),
    .f_out_j_enable(f_out_j_enable_forward_weighting),

    // DATA
    .size_r_in(size_r_in_forward_weighting),
    .SIZE_N_IN(size_n_in_forward_weighting),
    .l_in     (l_in_forward_weighting),
    .w_in     (w_in_forward_weighting),
    .f_out    (f_out_forward_weighting)
  );

  // MEMORY MATRIX
  accelerator_memory_matrix #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_memory_matrix (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_memory_matrix),
    .ready(ready_memory_matrix),

    .m_in_j_enable(m_in_j_enable_memory_matrix),
    .m_in_k_enable(m_in_k_enable_memory_matrix),

    .w_in_j_enable(w_in_j_enable_memory_matrix),
    .v_in_k_enable(v_in_k_enable_memory_matrix),
    .e_in_k_enable(e_in_k_enable_memory_matrix),

    .w_out_j_enable(w_out_j_enable_memory_matrix),
    .v_out_k_enable(v_out_k_enable_memory_matrix),
    .e_out_k_enable(e_out_k_enable_memory_matrix),

    .m_out_j_enable(m_out_j_enable_memory_matrix),
    .m_out_k_enable(m_out_k_enable_memory_matrix),

    // DATA
    .size_n_in(size_n_in_memory_matrix),
    .size_w_in(size_w_in_memory_matrix),

    .m_in(m_in_memory_matrix),

    .w_in(w_in_memory_matrix),
    .v_in(v_in_memory_matrix),
    .e_in(e_in_memory_matrix),

    .m_out(m_out_memory_matrix)
  );

  // MEMORY RETENTION VECTOR
  accelerator_memory_retention_vector #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_memory_retention_vector (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_memory_retention_vector),
    .ready(ready_memory_retention_vector),

    .f_in_enable(f_in_enable_memory_retention_vector),

    .f_out_enable(f_out_enable_memory_retention_vector),

    .w_in_i_enable(w_in_i_enable_memory_retention_vector),
    .w_in_j_enable(w_in_j_enable_memory_retention_vector),

    .w_out_i_enable(w_out_i_enable_memory_retention_vector),
    .w_out_j_enable(w_out_j_enable_memory_retention_vector),

    .psi_out_enable(psi_out_enable_memory_retention_vector),

    // DATA
    .size_r_in(size_r_in_memory_retention_vector),
    .size_n_in(size_n_in_memory_retention_vector),

    .f_in(f_in_memory_retention_vector),
    .w_in(w_in_memory_retention_vector),

    .psi_out(psi_out_memory_retention_vector)
  );

  // PRECEDENCE WEIGHTING
  accelerator_precedence_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_precedence_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_precedence_weighting),
    .ready(ready_precedence_weighting),

    .w_in_enable(w_in_enable_precedence_weighting),
    .p_in_enable(p_in_enable_precedence_weighting),

    .w_out_enable(w_out_enable_precedence_weighting),
    .p_out_enable(p_out_enable_precedence_weighting),

    // DATA
    .SIZE_R_IN(size_r_in_precedence_weighting),
    .size_n_in(size_n_in_precedence_weighting),

    .w_in(w_in_precedence_weighting),
    .p_in(p_in_precedence_weighting),

    .p_out(p_out_precedence_weighting)
  );

  // READ CONTENT WEIGHTING
  accelerator_read_content_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_content_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_read_content_weighting),
    .ready(ready_read_content_weighting),

    .k_in_enable(k_in_enable_read_content_weighting),

    .k_out_enable(k_out_enable_read_content_weighting),

    .m_in_j_enable(m_in_j_enable_read_content_weighting),
    .m_in_k_enable(m_in_k_enable_read_content_weighting),

    .m_out_j_enable(m_out_j_enable_read_content_weighting),
    .m_out_k_enable(m_out_k_enable_read_content_weighting),

    .c_out_enable(c_out_enable_read_content_weighting),

    // DATA
    .size_n_in(size_n_in_read_content_weighting),
    .size_w_in(size_w_in_read_content_weighting),

    .k_in   (k_in_read_content_weighting),
    .m_in   (m_in_read_content_weighting),
    .beta_in(beta_in_read_content_weighting),

    .c_out(c_out_read_content_weighting)
  );

  // READ VECTORS
  accelerator_read_vectors #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_vectors (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_read_vectors),
    .ready(ready_read_vectors),

    .m_in_j_enable(m_in_j_enable_read_vectors),
    .m_in_k_enable(m_in_k_enable_read_vectors),

    .m_out_j_enable(m_out_j_enable_read_vectors),
    .m_out_k_enable(m_out_k_enable_read_vectors),

    .w_in_i_enable(w_in_i_enable_read_vectors),
    .w_in_j_enable(w_in_j_enable_read_vectors),

    .w_out_i_enable(w_out_i_enable_read_vectors),
    .w_out_j_enable(w_out_j_enable_read_vectors),

    .r_out_i_enable(r_out_i_enable_read_vectors),
    .r_out_k_enable(r_out_k_enable_read_vectors),

    // DATA
    .size_r_in(size_r_in_read_vectors),
    .size_n_in(size_n_in_read_vectors),
    .size_w_in(size_w_in_read_vectors),

    .m_in(m_in_read_vectors),
    .w_in(w_in_read_vectors),

    .r_out(r_out_read_vectors)
  );

  // READ WEIGHTING
  accelerator_read_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_read_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_read_weighting),
    .ready(ready_read_weighting),

    .pi_in_i_enable(pi_in_i_enable_read_weighting),
    .pi_in_p_enable(pi_in_p_enable_read_weighting),

    .pi_out_i_enable(pi_out_i_enable_read_weighting),
    .pi_out_p_enable(pi_out_p_enable_read_weighting),

    .b_in_i_enable(b_in_i_enable_read_weighting),
    .b_in_j_enable(b_in_j_enable_read_weighting),

    .b_out_i_enable(b_out_i_enable_read_weighting),
    .b_out_j_enable(b_out_j_enable_read_weighting),

    .c_in_i_enable(c_in_i_enable_read_weighting),
    .c_in_j_enable(c_in_j_enable_read_weighting),

    .c_out_i_enable(c_out_i_enable_read_weighting),
    .c_out_j_enable(c_out_j_enable_read_weighting),

    .f_in_i_enable(f_in_i_enable_read_weighting),
    .f_in_j_enable(f_in_j_enable_read_weighting),

    .f_out_i_enable(f_out_i_enable_read_weighting),
    .f_out_j_enable(f_out_j_enable_read_weighting),

    .w_out_i_enable(w_out_i_enable_read_weighting),
    .w_out_j_enable(w_out_j_enable_read_weighting),

    // DATA
    .size_r_in(size_r_in_read_weighting),
    .size_n_in(size_n_in_read_weighting),

    .pi_in(pi_in_read_weighting),

    .b_in(b_in_read_weighting),
    .c_in(c_in_read_weighting),
    .f_in(f_in_read_weighting),

    .w_out(w_out_read_weighting)
  );

  // TEMPORAL LINK MATRIX
  accelerator_temporal_link_matrix #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_temporal_link_matrix (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_temporal_link_matrix),
    .ready(ready_temporal_link_matrix),

    .l_in_g_enable(l_in_g_enable_temporal_link_matrix),
    .l_in_j_enable(l_in_j_enable_temporal_link_matrix),

    .w_in_enable(w_in_enable_temporal_link_matrix),
    .p_in_enable(p_in_enable_temporal_link_matrix),

    .w_out_enable(w_out_enable_temporal_link_matrix),
    .p_out_enable(p_out_enable_temporal_link_matrix),

    .l_out_g_enable(l_out_g_enable_temporal_link_matrix),
    .l_out_j_enable(l_out_j_enable_temporal_link_matrix),

    // DATA
    .size_n_in(size_n_in_temporal_link_matrix),

    .l_in(l_in_temporal_link_matrix),
    .w_in(w_in_temporal_link_matrix),
    .p_in(p_in_temporal_link_matrix),

    .l_out(l_out_temporal_link_matrix)
  );

  // USAGE VECTOR
  accelerator_usage_vector #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_usage_vector (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_usage_vector),
    .ready(ready_usage_vector),

    .u_in_enable  (u_in_enable_usage_vector),
    .w_in_enable  (w_in_enable_usage_vector),
    .psi_in_enable(psi_in_enable_usage_vector),

    .u_out_enable  (u_out_enable_usage_vector),
    .w_out_enable  (w_out_enable_usage_vector),
    .psi_out_enable(psi_out_enable_usage_vector),

    // DATA
    .size_n_in(size_n_in_usage_vector),

    .u_in  (u_in_usage_vector),
    .w_in  (w_in_usage_vector),
    .psi_in(psi_in_usage_vector),

    .u_out(u_out_usage_vector)
  );

  // WRITE CONTENT WEIGHTING
  accelerator_write_content_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_content_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_write_content_weighting),
    .ready(ready_write_content_weighting),

    .k_in_enable(k_in_enable_write_content_weighting),

    .k_out_enable(k_out_enable_write_content_weighting),

    .m_in_j_enable(m_in_j_enable_write_content_weighting),
    .m_in_k_enable(m_in_k_enable_write_content_weighting),

    .m_out_j_enable(m_out_j_enable_write_content_weighting),
    .m_out_k_enable(m_out_k_enable_write_content_weighting),

    .c_out_enable(c_out_enable_write_content_weighting),

    // DATA
    .size_n_in(size_n_in_write_content_weighting),
    .size_w_in(size_w_in_write_content_weighting),

    .k_in   (k_in_write_content_weighting),
    .m_in   (m_in_write_content_weighting),
    .beta_in(beta_in_write_content_weighting),

    .c_out(c_out_content_weighting)
  );

  // WRITE WEIGHTING
  accelerator_write_weighting #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_write_weighting (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_write_weighting),
    .ready(ready_write_weighting),

    .a_in_enable(a_in_enable_write_weighting),
    .c_in_enable(c_in_enable_write_weighting),

    .a_out_enable(a_out_enable_write_weighting),
    .c_out_enable(c_out_enable_write_weighting),

    .w_out_enable(w_out_enable_write_weighting),

    // DATA
    .size_n_in(size_n_in_write_weighting),

    .a_in(a_in_write_weighting),
    .c_in(c_in_write_weighting),

    .ga_in(ga_in_write_weighting),
    .gw_in(gw_in_write_weighting),

    .w_out(w_out_write_weighting)
  );

  // ADDRESSING
  // Connect the addressing to the test fixture.
  accelerator_addressing #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) u_addressing (
    // GLOBAL
    .clk(clk),
    .rst(rst),

    // CONTROL
    .start(start_addressing),
    .ready(ready_addressing),

    .k_read_in_i_enable(k_read_in_i_enable_addressing),
    .k_read_in_k_enable(k_read_in_k_enable_addressing),

    .k_read_out_i_enable(k_read_out_i_enable_addressing),
    .k_read_out_k_enable(k_read_out_k_enable_addressing),

    .beta_read_in_enable(beta_read_in_enable_addressing),

    .beta_read_out_enable(beta_read_out_enable_addressing),

    .f_read_in_enable(f_read_in_enable_addressing),

    .f_read_out_enable(f_read_out_enable_addressing),

    .PI_READ_IN_ENABLE(pi_read_in_enable_addressing),

    .PI_READ_OUT_ENABLE(pi_read_out_enable_addressing),

    .k_write_in_k_enable(k_write_in_k_enable_addressing),

    .k_write_out_k_enable(k_write_out_k_enable_addressing),

    .e_write_in_k_enable(e_write_in_k_enable_addressing),

    .e_write_out_k_enable(e_write_out_k_enable_addressing),

    .v_write_in_k_enable(v_write_in_k_enable_addressing),

    .v_write_out_k_enable(v_write_out_k_enable_addressing),

    .r_out_i_enable(r_out_i_enable_addressing),
    .r_out_k_enable(r_out_k_enable_addressing),

    // DATA
    .size_r_in(size_r_in_addressing),
    .size_w_in(size_w_in_addressing),

    .k_read_in   (k_read_in_addressing),
    .beta_read_in(beta_read_in_addressing),
    .f_read_in   (f_read_in_addressing),
    .pi_read_in  (pi_read_in_addressing),

    .k_write_in   (k_write_in_addressing),
    .beta_write_in(beta_write_in_addressing),
    .e_write_in   (e_write_in_addressing),
    .v_write_in   (v_write_in_addressing),
    .ga_write_in  (ga_write_in_addressing),
    .gw_write_in  (gw_write_in_addressing),

    .r_out(r_out_addressing)
  );

endmodule : accelerator_memory_testbench
