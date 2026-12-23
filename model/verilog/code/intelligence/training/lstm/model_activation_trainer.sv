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

// Accumulate LSTM activation gate gradients from the supplied time series.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module model_activation_trainer #(
  // Data and control widths in bits.
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // Clock and reset inputs.
  input clk,
  input rst,

  // Request and completion handshake.
  input        start,
  output logic ready,

  // Input transfer strobes for X.
  input x_in_t_enable,
  input x_in_x_enable,

  // Result transfer strobes for X.
  output logic x_out_t_enable,
  output logic x_out_x_enable,

  // Input transfer strobes for R.
  input r_in_t_enable,
  input r_in_i_enable,
  input r_in_k_enable,

  // Result transfer strobes for R.
  output logic r_out_t_enable,
  output logic r_out_i_enable,
  output logic r_out_k_enable,

  // Input transfer strobes for RHO.
  input rho_in_t_enable,
  input rho_in_i_enable,
  input rho_in_m_enable,

  // Result transfer strobes for RHO.
  output logic rho_out_t_enable,
  output logic rho_out_i_enable,
  output logic rho_out_m_enable,

  // Input transfer strobes for XI.
  input xi_in_t_enable,
  input xi_in_s_enable,

  // Result transfer strobes for XI.
  output logic xi_out_t_enable,
  output logic xi_out_s_enable,

  // Input transfer strobes for H.
  input h_in_t_enable,
  input h_in_l_enable,

  // Result transfer strobes for H.
  output logic h_out_t_enable,
  output logic h_out_l_enable,

  // Input transfer strobes for A.
  input a_in_t_enable,
  input a_in_l_enable,

  // Result transfer strobes for A.
  output logic a_out_t_enable,
  output logic a_out_l_enable,

  // Input transfer strobes.
  input i_in_t_enable,
  input i_in_l_enable,

  // Result transfer strobes.
  output logic i_out_t_enable,
  output logic i_out_l_enable,

  // Input transfer strobes for S.
  input s_in_t_enable,
  input s_in_l_enable,

  // Result transfer strobes for S.
  output logic s_out_t_enable,
  output logic s_out_l_enable,

  // Result transfer strobes for W.
  output logic w_out_l_enable,
  output logic w_out_x_enable,

  // Result transfer strobes.
  output logic k_out_l_enable,
  output logic k_out_i_enable,
  output logic k_out_k_enable,

  // Result transfer strobes for D.
  output logic d_out_l_enable,
  output logic d_out_i_enable,
  output logic d_out_m_enable,

  // Result transfer strobes for U.
  output logic u_out_l_enable,
  output logic u_out_p_enable,

  // Result transfer strobes for V.
  output logic v_out_l_enable,
  output logic v_out_s_enable,

  // Result transfer strobes for B.
  output logic b_out_l_enable,

  // Active dimension limits for the streamed operands.
  input [CONTROL_SIZE-1:0] size_t_in,
  input [CONTROL_SIZE-1:0] size_x_in,
  input [CONTROL_SIZE-1:0] size_w_in,
  input [CONTROL_SIZE-1:0] size_l_in,
  input [CONTROL_SIZE-1:0] size_r_in,
  input [CONTROL_SIZE-1:0] size_s_in,
  input [CONTROL_SIZE-1:0] size_m_in,

  // Input streams starting with X.
  input [DATA_SIZE-1:0] x_in,
  input [DATA_SIZE-1:0] r_in,
  input [DATA_SIZE-1:0] rho_in,
  input [DATA_SIZE-1:0] xi_in,
  input [DATA_SIZE-1:0] h_in,

  // Input streams starting with A.
  input [DATA_SIZE-1:0] a_in,
  input [DATA_SIZE-1:0] i_in,
  input [DATA_SIZE-1:0] s_in,

  // Weight and bias results from the controller update.
  output logic [DATA_SIZE-1:0] w_out,
  output logic [DATA_SIZE-1:0] d_out,
  output logic [DATA_SIZE-1:0] k_out,
  output logic [DATA_SIZE-1:0] u_out,
  output logic [DATA_SIZE-1:0] v_out,
  output logic [DATA_SIZE-1:0] b_out
);

  import model_arithmetic_verilog_pkg::*;
  import model_dnc_core_verilog_pkg::*;

  // Functionality

  // Accumulate parameter gradients from the activation differences.
  // Use unit time steps, zero initial derivative and the previous hidden state for dU.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [4:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_DERIVATIVE_DIFFERENCE,
    STATE_DERIVATIVE_GATE,
    STATE_WEIGHT_START,
    STATE_WEIGHT_SUM,
    STATE_WEIGHT_STORE,
    STATE_READ_START,
    STATE_READ_SUM,
    STATE_READ_STORE,
    STATE_INTERFACE_START,
    STATE_INTERFACE_SUM,
    STATE_INTERFACE_STORE,
    STATE_CONTEXT_START,
    STATE_CONTEXT_SUM,
    STATE_CONTEXT_STORE,
    STATE_BIAS_START,
    STATE_BIAS_SUM,
    STATE_BIAS_STORE,
    STATE_RECURRENT_START,
    STATE_RECURRENT_SUM,
    STATE_RECURRENT_STORE
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                         current_state;
  // Active dimension bounds for local loops.
  logic            [                $clog2(MAX_DIM+1)-1:0] len_t;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_x;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_w;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_l;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_s;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_m;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_m;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_p;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_s;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_t;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_x;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_x;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_x_1;
  logic            [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_r;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_r_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_r_2;
  logic            [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_rho;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_rho_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_rho_2;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_xi;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_xi_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_h;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_h_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_a;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_a_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_i;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_i_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_s;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_s_1;

  // Change between time steps and accumulated updates.
  dnc_word change;
  dnc_word acc_weight;
  dnc_word acc_read;
  dnc_word acc_interface;
  dnc_word acc_context;
  dnc_word acc_bias;
  dnc_word acc_recurrent;
  dnc_word x_buf         [        0:MAX_DIM*MAX_DIM-1];
  dnc_word r_buf         [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word rho_buf       [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word xi_buf        [        0:MAX_DIM*MAX_DIM-1];
  dnc_word h_buf         [        0:MAX_DIM*MAX_DIM-1];
  dnc_word a_buf         [        0:MAX_DIM*MAX_DIM-1];
  dnc_word i_buf         [        0:MAX_DIM*MAX_DIM-1];
  dnc_word s_buf         [        0:MAX_DIM*MAX_DIM-1];
  dnc_word delta_buf     [        0:MAX_DIM*MAX_DIM-1];


  // Sequence the activation trainer datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state    <= STATE_STARTER;
      ready            <= 1'b0;
      x_out_t_enable   <= 1'b0;
      x_out_x_enable   <= 1'b0;
      r_out_t_enable   <= 1'b0;
      r_out_i_enable   <= 1'b0;
      r_out_k_enable   <= 1'b0;
      rho_out_t_enable <= 1'b0;
      rho_out_i_enable <= 1'b0;
      rho_out_m_enable <= 1'b0;
      xi_out_t_enable  <= 1'b0;
      xi_out_s_enable  <= 1'b0;
      h_out_t_enable   <= 1'b0;
      h_out_l_enable   <= 1'b0;
      a_out_t_enable   <= 1'b0;
      a_out_l_enable   <= 1'b0;
      i_out_t_enable   <= 1'b0;
      i_out_l_enable   <= 1'b0;
      s_out_t_enable   <= 1'b0;
      s_out_l_enable   <= 1'b0;
      w_out_l_enable   <= 1'b0;
      w_out_x_enable   <= 1'b0;
      k_out_l_enable   <= 1'b0;
      k_out_i_enable   <= 1'b0;
      k_out_k_enable   <= 1'b0;
      d_out_l_enable   <= 1'b0;
      d_out_i_enable   <= 1'b0;
      d_out_m_enable   <= 1'b0;
      u_out_l_enable   <= 1'b0;
      u_out_p_enable   <= 1'b0;
      v_out_l_enable   <= 1'b0;
      v_out_s_enable   <= 1'b0;
      b_out_l_enable   <= 1'b0;
      w_out            <= ZERO_DATA;
      d_out            <= ZERO_DATA;
      k_out            <= ZERO_DATA;
      u_out            <= ZERO_DATA;
      v_out            <= ZERO_DATA;
      b_out            <= ZERO_DATA;
      idx_i            <= 0;
      idx_k            <= 0;
      idx_l            <= 0;
      idx_m            <= 0;
      idx_p            <= 0;
      idx_s            <= 0;
      idx_t            <= 0;
      idx_x            <= 0;
      len_t            <= 0;
      len_x            <= 0;
      len_w            <= 0;
      len_l            <= 0;
      len_r            <= 0;
      len_s            <= 0;
      len_m            <= 0;
      count_x          <= 0;
      pos_x_1          <= 0;
      count_r          <= 0;
      pos_r_1          <= 0;
      pos_r_2          <= 0;
      count_rho        <= 0;
      pos_rho_1        <= 0;
      pos_rho_2        <= 0;
      count_xi         <= 0;
      pos_xi_1         <= 0;
      count_h          <= 0;
      pos_h_1          <= 0;
      count_a          <= 0;
      pos_a_1          <= 0;
      count_i          <= 0;
      pos_i_1          <= 0;
      count_s          <= 0;
      pos_s_1          <= 0;
    end else begin
      ready            <= 1'b0;
      x_out_t_enable   <= 1'b0;
      x_out_x_enable   <= 1'b0;
      r_out_t_enable   <= 1'b0;
      r_out_i_enable   <= 1'b0;
      r_out_k_enable   <= 1'b0;
      rho_out_t_enable <= 1'b0;
      rho_out_i_enable <= 1'b0;
      rho_out_m_enable <= 1'b0;
      xi_out_t_enable  <= 1'b0;
      xi_out_s_enable  <= 1'b0;
      h_out_t_enable   <= 1'b0;
      h_out_l_enable   <= 1'b0;
      a_out_t_enable   <= 1'b0;
      a_out_l_enable   <= 1'b0;
      i_out_t_enable   <= 1'b0;
      i_out_l_enable   <= 1'b0;
      s_out_t_enable   <= 1'b0;
      s_out_l_enable   <= 1'b0;
      w_out_l_enable   <= 1'b0;
      w_out_x_enable   <= 1'b0;
      k_out_l_enable   <= 1'b0;
      k_out_i_enable   <= 1'b0;
      k_out_k_enable   <= 1'b0;
      d_out_l_enable   <= 1'b0;
      d_out_i_enable   <= 1'b0;
      d_out_m_enable   <= 1'b0;
      u_out_l_enable   <= 1'b0;
      u_out_p_enable   <= 1'b0;
      v_out_l_enable   <= 1'b0;
      v_out_s_enable   <= 1'b0;
      b_out_l_enable   <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_t <= size_t_in;
            len_x <= size_x_in;
            len_w <= size_w_in;
            len_l <= size_l_in;
            len_r <= size_r_in;
            len_s <= size_s_in;
            len_m <= size_m_in;
            idx_i <= 0;
            idx_k <= 0;
            idx_l <= 0;
            idx_m <= 0;
            idx_p <= 0;
            idx_s <= 0;
            idx_t <= 0;
            idx_x <= 0;
            if (size_t_in == 0 || size_x_in == 0 || size_w_in == 0 || size_l_in == 0 || size_r_in == 0 ||
                size_s_in == 0 || size_m_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_x          <= 0;
              pos_x_1          <= 0;
              x_out_t_enable   <= 1'b1;
              x_out_x_enable   <= 1'b1;
              count_r          <= 0;
              pos_r_1          <= 0;
              pos_r_2          <= 0;
              r_out_t_enable   <= 1'b1;
              r_out_i_enable   <= 1'b1;
              r_out_k_enable   <= 1'b1;
              count_rho        <= 0;
              pos_rho_1        <= 0;
              pos_rho_2        <= 0;
              rho_out_t_enable <= 1'b1;
              rho_out_i_enable <= 1'b1;
              rho_out_m_enable <= 1'b1;
              count_xi         <= 0;
              pos_xi_1         <= 0;
              xi_out_t_enable  <= 1'b1;
              xi_out_s_enable  <= 1'b1;
              count_h          <= 0;
              pos_h_1          <= 0;
              h_out_t_enable   <= 1'b1;
              h_out_l_enable   <= 1'b1;
              count_a          <= 0;
              pos_a_1          <= 0;
              a_out_t_enable   <= 1'b1;
              a_out_l_enable   <= 1'b1;
              count_i          <= 0;
              pos_i_1          <= 0;
              i_out_t_enable   <= 1'b1;
              i_out_l_enable   <= 1'b1;
              count_s          <= 0;
              pos_s_1          <= 0;
              s_out_t_enable   <= 1'b1;
              s_out_l_enable   <= 1'b1;
              current_state    <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_x < len_t * len_x && x_in_x_enable == 1'b1 && (x_in_t_enable == 1'b1 || pos_x_1 != 0)) begin
            x_buf[count_x] <= x_in;
            count_x        <= count_x + 1;
            if (count_x + 1 < len_t * len_x) begin
              if (pos_x_1 + 1 == len_x) begin
                x_out_t_enable <= 1'b1;
              end
              x_out_x_enable <= 1'b1;
            end
            if (pos_x_1 + 1 == len_x) begin
              pos_x_1 <= 0;
            end else begin
              pos_x_1 <= pos_x_1 + 1;
            end
          end
          if (count_r < len_t * len_r * len_w && r_in_k_enable == 1'b1 &&
              (r_in_t_enable == 1'b1 || pos_r_1 != 0 || pos_r_2 != 0) && (r_in_i_enable == 1'b1 || pos_r_2 != 0)) begin
            r_buf[count_r] <= r_in;
            count_r        <= count_r + 1;
            if (count_r + 1 < len_t * len_r * len_w) begin
              if (pos_r_1 + 1 == len_r && pos_r_2 + 1 == len_w) begin
                r_out_t_enable <= 1'b1;
              end
              if (pos_r_2 + 1 == len_w) begin
                r_out_i_enable <= 1'b1;
              end
              r_out_k_enable <= 1'b1;
            end
            if (pos_r_2 + 1 == len_w) begin
              pos_r_2 <= 0;
              if (pos_r_1 + 1 == len_r) begin
                pos_r_1 <= 0;
              end else begin
                pos_r_1 <= pos_r_1 + 1;
              end
            end else begin
              pos_r_2 <= pos_r_2 + 1;
            end
          end
          if (count_rho < len_t * len_r * len_m && rho_in_m_enable == 1'b1 &&
              (rho_in_t_enable == 1'b1 || pos_rho_1 != 0 || pos_rho_2 != 0) &&
              (rho_in_i_enable == 1'b1 || pos_rho_2 != 0)) begin
            rho_buf[count_rho] <= rho_in;
            count_rho          <= count_rho + 1;
            if (count_rho + 1 < len_t * len_r * len_m) begin
              if (pos_rho_1 + 1 == len_r && pos_rho_2 + 1 == len_m) begin
                rho_out_t_enable <= 1'b1;
              end
              if (pos_rho_2 + 1 == len_m) begin
                rho_out_i_enable <= 1'b1;
              end
              rho_out_m_enable <= 1'b1;
            end
            if (pos_rho_2 + 1 == len_m) begin
              pos_rho_2 <= 0;
              if (pos_rho_1 + 1 == len_r) begin
                pos_rho_1 <= 0;
              end else begin
                pos_rho_1 <= pos_rho_1 + 1;
              end
            end else begin
              pos_rho_2 <= pos_rho_2 + 1;
            end
          end
          if (count_xi < len_t * len_s && xi_in_s_enable == 1'b1 && (xi_in_t_enable == 1'b1 || pos_xi_1 != 0)) begin
            xi_buf[count_xi] <= xi_in;
            count_xi         <= count_xi + 1;
            if (count_xi + 1 < len_t * len_s) begin
              if (pos_xi_1 + 1 == len_s) begin
                xi_out_t_enable <= 1'b1;
              end
              xi_out_s_enable <= 1'b1;
            end
            if (pos_xi_1 + 1 == len_s) begin
              pos_xi_1 <= 0;
            end else begin
              pos_xi_1 <= pos_xi_1 + 1;
            end
          end
          if (count_h < len_t * len_l && h_in_l_enable == 1'b1 && (h_in_t_enable == 1'b1 || pos_h_1 != 0)) begin
            h_buf[count_h] <= h_in;
            count_h        <= count_h + 1;
            if (count_h + 1 < len_t * len_l) begin
              if (pos_h_1 + 1 == len_l) begin
                h_out_t_enable <= 1'b1;
              end
              h_out_l_enable <= 1'b1;
            end
            if (pos_h_1 + 1 == len_l) begin
              pos_h_1 <= 0;
            end else begin
              pos_h_1 <= pos_h_1 + 1;
            end
          end
          if (count_a < len_t * len_l && a_in_l_enable == 1'b1 && (a_in_t_enable == 1'b1 || pos_a_1 != 0)) begin
            a_buf[count_a] <= a_in;
            count_a        <= count_a + 1;
            if (count_a + 1 < len_t * len_l) begin
              if (pos_a_1 + 1 == len_l) begin
                a_out_t_enable <= 1'b1;
              end
              a_out_l_enable <= 1'b1;
            end
            if (pos_a_1 + 1 == len_l) begin
              pos_a_1 <= 0;
            end else begin
              pos_a_1 <= pos_a_1 + 1;
            end
          end
          if (count_i < len_t * len_l && i_in_l_enable == 1'b1 && (i_in_t_enable == 1'b1 || pos_i_1 != 0)) begin
            i_buf[count_i] <= i_in;
            count_i        <= count_i + 1;
            if (count_i + 1 < len_t * len_l) begin
              if (pos_i_1 + 1 == len_l) begin
                i_out_t_enable <= 1'b1;
              end
              i_out_l_enable <= 1'b1;
            end
            if (pos_i_1 + 1 == len_l) begin
              pos_i_1 <= 0;
            end else begin
              pos_i_1 <= pos_i_1 + 1;
            end
          end
          if (count_s < len_t * len_l && s_in_l_enable == 1'b1 && (s_in_t_enable == 1'b1 || pos_s_1 != 0)) begin
            s_buf[count_s] <= s_in;
            count_s        <= count_s + 1;
            if (count_s + 1 < len_t * len_l) begin
              if (pos_s_1 + 1 == len_l) begin
                s_out_t_enable <= 1'b1;
              end
              s_out_l_enable <= 1'b1;
            end
            if (pos_s_1 + 1 == len_l) begin
              pos_s_1 <= 0;
            end else begin
              pos_s_1 <= pos_s_1 + 1;
            end
          end
          if (count_x == len_t * len_x && count_r == len_t * len_r * len_w && count_rho == len_t * len_r * len_m &&
              count_xi == len_t * len_s && count_h == len_t * len_l && count_a == len_t * len_l &&
              count_i == len_t * len_l && count_s == len_t * len_l) begin
            current_state <= STATE_DERIVATIVE_DIFFERENCE;
          end
        end

        STATE_DERIVATIVE_DIFFERENCE: begin
          if (idx_t == 0) begin
            change <= ZERO_DATA;
          end else begin
            change <=
              fp_sub(s_buf[int'(idx_t)*int'(len_l)+int'(idx_l)], s_buf[(int'(idx_t)-1)*int'(len_l)+int'(idx_l)]);
          end
          current_state <= STATE_DERIVATIVE_GATE;
        end

        STATE_DERIVATIVE_GATE: begin
          if (idx_t == 0) begin
            delta_buf[int'(idx_t)*int'(len_l)+int'(idx_l)] <= ZERO_DATA;
          end else begin
            delta_buf[int'(idx_t)*int'(len_l)+int'(idx_l)] <= fp_mul(
              fp_mul(
                change, i_buf[int'(idx_t)*int'(len_l)+int'(idx_l)]
              ),
              fp_sub(
                ONE_DATA,
                fp_mul(
                  a_buf[int'(idx_t)*int'(len_l)+int'(idx_l)], a_buf[int'(idx_t)*int'(len_l)+int'(idx_l)]))
            );
          end
          if (idx_l + 1 == len_l) begin
            idx_l <= 0;
            if (idx_t + 1 == len_t) begin
              idx_t         <= 0;
              current_state <= STATE_WEIGHT_START;
            end else begin
              idx_t         <= idx_t + 1;
              current_state <= STATE_DERIVATIVE_DIFFERENCE;
            end
          end else begin
            idx_l         <= idx_l + 1;
            current_state <= STATE_DERIVATIVE_DIFFERENCE;
          end
        end

        STATE_WEIGHT_START: begin
          acc_weight    <= ZERO_DATA;
          current_state <= STATE_WEIGHT_SUM;
        end

        STATE_WEIGHT_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(total, fp_mul(delta_buf[int'(sample)*int'(len_l)+int'(idx_l)],
                                       x_buf[int'(sample)*int'(len_x)+int'(idx_x)]));
          acc_weight    <= total;
          current_state <= STATE_WEIGHT_STORE;
        end

        STATE_WEIGHT_STORE: begin
          w_out <= acc_weight;
          if (idx_x == 0) begin
            w_out_l_enable <= 1'b1;
          end
          w_out_x_enable <= 1'b1;
          if (idx_x + 1 == len_x) begin
            idx_x <= 0;
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_READ_START;
            end else begin
              idx_l         <= idx_l + 1;
              current_state <= STATE_WEIGHT_START;
            end
          end else begin
            idx_x         <= idx_x + 1;
            current_state <= STATE_WEIGHT_START;
          end
        end

        STATE_READ_START: begin
          acc_read      <= ZERO_DATA;
          current_state <= STATE_READ_SUM;
        end

        STATE_READ_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(
            total,
            fp_mul(
              delta_buf[int'(sample)*int'(len_l)+int'(idx_l)],
              r_buf[(int'(sample)*int'(len_r)+int'(idx_i))*int'(len_w)+int'(idx_k)])
          );
          acc_read      <= total;
          current_state <= STATE_READ_STORE;
        end

        STATE_READ_STORE: begin
          k_out <= acc_read;
          if (idx_i == 0 && idx_k == 0) begin
            k_out_l_enable <= 1'b1;
          end
          if (idx_k == 0) begin
            k_out_i_enable <= 1'b1;
          end
          k_out_k_enable <= 1'b1;
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              if (idx_l + 1 == len_l) begin
                idx_l         <= 0;
                current_state <= STATE_INTERFACE_START;
              end else begin
                idx_l         <= idx_l + 1;
                current_state <= STATE_READ_START;
              end
            end else begin
              idx_i         <= idx_i + 1;
              current_state <= STATE_READ_START;
            end
          end else begin
            idx_k         <= idx_k + 1;
            current_state <= STATE_READ_START;
          end
        end

        STATE_INTERFACE_START: begin
          acc_interface <= ZERO_DATA;
          current_state <= STATE_INTERFACE_SUM;
        end

        STATE_INTERFACE_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(
            total,
            fp_mul(
              delta_buf[int'(sample)*int'(len_l)+int'(idx_l)],
              rho_buf[(int'(sample)*int'(len_r)+int'(idx_i))*int'(len_m)+int'(idx_m)])
          );
          acc_interface <= total;
          current_state <= STATE_INTERFACE_STORE;
        end

        STATE_INTERFACE_STORE: begin
          d_out <= acc_interface;
          if (idx_i == 0 && idx_m == 0) begin
            d_out_l_enable <= 1'b1;
          end
          if (idx_m == 0) begin
            d_out_i_enable <= 1'b1;
          end
          d_out_m_enable <= 1'b1;
          if (idx_m + 1 == len_m) begin
            idx_m <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              if (idx_l + 1 == len_l) begin
                idx_l         <= 0;
                current_state <= STATE_CONTEXT_START;
              end else begin
                idx_l         <= idx_l + 1;
                current_state <= STATE_INTERFACE_START;
              end
            end else begin
              idx_i         <= idx_i + 1;
              current_state <= STATE_INTERFACE_START;
            end
          end else begin
            idx_m         <= idx_m + 1;
            current_state <= STATE_INTERFACE_START;
          end
        end

        STATE_CONTEXT_START: begin
          acc_context   <= ZERO_DATA;
          current_state <= STATE_CONTEXT_SUM;
        end

        STATE_CONTEXT_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(total, fp_mul(delta_buf[int'(sample)*int'(len_l)+int'(idx_l)],
                                       xi_buf[int'(sample)*int'(len_s)+int'(idx_s)]));
          acc_context   <= total;
          current_state <= STATE_CONTEXT_STORE;
        end

        STATE_CONTEXT_STORE: begin
          v_out <= acc_context;
          if (idx_s == 0) begin
            v_out_l_enable <= 1'b1;
          end
          v_out_s_enable <= 1'b1;
          if (idx_s + 1 == len_s) begin
            idx_s <= 0;
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_BIAS_START;
            end else begin
              idx_l         <= idx_l + 1;
              current_state <= STATE_CONTEXT_START;
            end
          end else begin
            idx_s         <= idx_s + 1;
            current_state <= STATE_CONTEXT_START;
          end
        end

        STATE_BIAS_START: begin
          acc_bias      <= ZERO_DATA;
          current_state <= STATE_BIAS_SUM;
        end

        STATE_BIAS_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(total, delta_buf[int'(sample)*int'(len_l)+int'(idx_l)]);
          acc_bias      <= total;
          current_state <= STATE_BIAS_STORE;
        end

        STATE_BIAS_STORE: begin
          b_out          <= acc_bias;
          b_out_l_enable <= 1'b1;
          if (idx_l + 1 == len_l) begin
            idx_l         <= 0;
            current_state <= STATE_RECURRENT_START;
          end else begin
            idx_l         <= idx_l + 1;
            current_state <= STATE_BIAS_START;
          end
        end

        STATE_RECURRENT_START: begin
          acc_recurrent <= ZERO_DATA;
          current_state <= STATE_RECURRENT_SUM;
        end

        STATE_RECURRENT_SUM: begin
          // Accumulators for the input reduction.
          dnc_word total;
          total = ZERO_DATA;
          for (integer sample = 1; sample < len_t; sample = sample + 1)
          total = fp_add(
            total,
            fp_mul(
              delta_buf[int'(sample)*int'(len_l)+int'(idx_l)], h_buf[(int'(sample)-1)*int'(len_l)+int'(idx_p)])
          );
          acc_recurrent <= total;
          current_state <= STATE_RECURRENT_STORE;
        end

        STATE_RECURRENT_STORE: begin
          u_out <= acc_recurrent;
          if (idx_p == 0) begin
            u_out_l_enable <= 1'b1;
          end
          u_out_p_enable <= 1'b1;
          if (idx_p + 1 == len_l) begin
            idx_p <= 0;
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_STARTER;
              ready         <= 1'b1;
            end else begin
              idx_l         <= idx_l + 1;
              current_state <= STATE_RECURRENT_START;
            end
          end else begin
            idx_p         <= idx_p + 1;
            current_state <= STATE_RECURRENT_START;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : model_activation_trainer
