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

// Evaluate the LSTM convolutional controller from the input and recurrent streams.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_controller #(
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
  input  wire  d_in_i_enable,
  input  wire  d_in_l_enable,
  input  wire  d_in_m_enable,
  output logic d_out_i_enable,
  output logic d_out_l_enable,
  output logic d_out_m_enable,
  input  wire  u_in_l_enable,
  input  wire  u_in_p_enable,
  output logic u_out_l_enable,
  output logic u_out_p_enable,
  input  wire  v_in_l_enable,
  input  wire  v_in_s_enable,
  output logic v_out_l_enable,
  output logic v_out_s_enable,
  input  wire  b_in_enable,
  output logic b_out_enable,
  input  wire  x_in_enable,
  output logic x_out_enable,
  input  wire  r_in_i_enable,
  input  wire  r_in_k_enable,
  output logic r_out_i_enable,
  output logic r_out_k_enable,
  input  wire  rho_in_i_enable,
  input  wire  rho_in_m_enable,
  output logic rho_out_i_enable,
  output logic rho_out_m_enable,
  input  wire  xi_in_enable,
  output logic xi_out_enable,
  input  wire  h_in_enable,
  output logic h_out_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_x_in,
  input  wire  [CONTROL_SIZE-1:0] size_w_in,
  input  wire  [CONTROL_SIZE-1:0] size_l_in,
  input  wire  [CONTROL_SIZE-1:0] size_r_in,
  input  wire  [CONTROL_SIZE-1:0] size_s_in,
  input  wire  [CONTROL_SIZE-1:0] size_m_in,
  input  wire  [   DATA_SIZE-1:0] w_in,
  input  wire  [   DATA_SIZE-1:0] d_in,
  input  wire  [   DATA_SIZE-1:0] k_in,
  input  wire  [   DATA_SIZE-1:0] u_in,
  input  wire  [   DATA_SIZE-1:0] v_in,
  input  wire  [   DATA_SIZE-1:0] b_in,
  input  wire  [   DATA_SIZE-1:0] x_in,
  input  wire  [   DATA_SIZE-1:0] r_in,
  input  wire  [   DATA_SIZE-1:0] rho_in,
  input  wire  [   DATA_SIZE-1:0] xi_in,
  input  wire  [   DATA_SIZE-1:0] h_in,
  output logic [   DATA_SIZE-1:0] h_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Accumulate input, read, interface and recurrent contributions for each neuron.
  // Causal convolution over leading axes, with zero padding and a sum over channels.
  // The four gates share the supplied weights. Retain the cell until reset or a size change.
  // H_OUT_ENABLE qualifies the new hidden state.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [3:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_NEURON_BIAS,
    STATE_NEURON_INPUT,
    STATE_NEURON_READ,
    STATE_NEURON_RHO,
    STATE_NEURON_XI,
    STATE_NEURON_RECURRENT,
    STATE_NEURON_GATES,
    STATE_NEURON_CELL,
    STATE_NEURON_RESULT,
    STATE_COMMIT
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                         current_state;
  // Active dimension bounds for local loops.
  logic            [                $clog2(MAX_DIM+1)-1:0] len_x;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_w;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_l;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_s;
  logic            [                $clog2(MAX_DIM+1)-1:0] len_m;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_g;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_j;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_m;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_p;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_s;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_w;
  logic            [                $clog2(MAX_DIM+1)-1:0] idx_x;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_w;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_w_1;
  logic            [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_k;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_k_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_k_2;
  logic            [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_d;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_d_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_d_2;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_u;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_u_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_v;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_v_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] count_b;
  logic            [                $clog2(MAX_DIM+1)-1:0] count_x;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_r;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_r_1;
  logic            [        $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_rho;
  logic            [                $clog2(MAX_DIM+1)-1:0] pos_rho_1;
  logic            [                $clog2(MAX_DIM+1)-1:0] count_xi;
  logic            [                $clog2(MAX_DIM+1)-1:0] count_h;

  // Activation and interface accumulators.
  dnc_word activation;
  dnc_word previous;
  dnc_word gate;
  dnc_word candidate;
  // Track initialization of the local state.
  logic    initialized;
  // Buffered w values.
  dnc_word w_buf       [        0:MAX_DIM*MAX_DIM-1];
  dnc_word k_buf       [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word d_buf       [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word u_buf       [        0:MAX_DIM*MAX_DIM-1];
  dnc_word v_buf       [        0:MAX_DIM*MAX_DIM-1];
  dnc_word b_buf       [                0:MAX_DIM-1];
  dnc_word x_buf       [                0:MAX_DIM-1];
  dnc_word r_buf       [        0:MAX_DIM*MAX_DIM-1];
  dnc_word rho_buf     [        0:MAX_DIM*MAX_DIM-1];
  dnc_word xi_buf      [                0:MAX_DIM-1];
  dnc_word h_buf       [                0:MAX_DIM-1];
  dnc_word cell_buf    [                0:MAX_DIM-1];


  // Sequence the controller datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state    <= STATE_STARTER;
      ready            <= 1'b0;
      w_out_l_enable   <= 1'b0;
      w_out_x_enable   <= 1'b0;
      k_out_i_enable   <= 1'b0;
      k_out_l_enable   <= 1'b0;
      k_out_k_enable   <= 1'b0;
      d_out_i_enable   <= 1'b0;
      d_out_l_enable   <= 1'b0;
      d_out_m_enable   <= 1'b0;
      u_out_l_enable   <= 1'b0;
      u_out_p_enable   <= 1'b0;
      v_out_l_enable   <= 1'b0;
      v_out_s_enable   <= 1'b0;
      b_out_enable     <= 1'b0;
      x_out_enable     <= 1'b0;
      r_out_i_enable   <= 1'b0;
      r_out_k_enable   <= 1'b0;
      rho_out_i_enable <= 1'b0;
      rho_out_m_enable <= 1'b0;
      xi_out_enable    <= 1'b0;
      h_out_enable     <= 1'b0;
      h_out            <= ZERO_DATA;
      idx_g            <= 0;
      idx_i            <= 0;
      idx_j            <= 0;
      idx_l            <= 0;
      idx_m            <= 0;
      idx_p            <= 0;
      idx_s            <= 0;
      idx_w            <= 0;
      idx_x            <= 0;
      initialized      <= 1'b0;
      len_x            <= 0;
      len_w            <= 0;
      len_l            <= 0;
      len_r            <= 0;
      len_s            <= 0;
      len_m            <= 0;
      count_w          <= 0;
      pos_w_1          <= 0;
      count_k          <= 0;
      pos_k_1          <= 0;
      pos_k_2          <= 0;
      count_d          <= 0;
      pos_d_1          <= 0;
      pos_d_2          <= 0;
      count_u          <= 0;
      pos_u_1          <= 0;
      count_v          <= 0;
      pos_v_1          <= 0;
      count_b          <= 0;
      count_x          <= 0;
      count_r          <= 0;
      pos_r_1          <= 0;
      count_rho        <= 0;
      pos_rho_1        <= 0;
      count_xi         <= 0;
      count_h          <= 0;
    end else begin
      ready            <= 1'b0;
      w_out_l_enable   <= 1'b0;
      w_out_x_enable   <= 1'b0;
      k_out_i_enable   <= 1'b0;
      k_out_l_enable   <= 1'b0;
      k_out_k_enable   <= 1'b0;
      d_out_i_enable   <= 1'b0;
      d_out_l_enable   <= 1'b0;
      d_out_m_enable   <= 1'b0;
      u_out_l_enable   <= 1'b0;
      u_out_p_enable   <= 1'b0;
      v_out_l_enable   <= 1'b0;
      v_out_s_enable   <= 1'b0;
      b_out_enable     <= 1'b0;
      x_out_enable     <= 1'b0;
      r_out_i_enable   <= 1'b0;
      r_out_k_enable   <= 1'b0;
      rho_out_i_enable <= 1'b0;
      rho_out_m_enable <= 1'b0;
      xi_out_enable    <= 1'b0;
      h_out_enable     <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_x <= size_x_in;
            len_w <= size_w_in;
            len_l <= size_l_in;
            len_r <= size_r_in;
            len_s <= size_s_in;
            len_m <= size_m_in;
            idx_g <= 0;
            idx_i <= 0;
            idx_j <= 0;
            idx_l <= 0;
            idx_m <= 0;
            idx_p <= 0;
            idx_s <= 0;
            idx_w <= 0;
            idx_x <= 0;
            if (len_x != size_x_in || len_w != size_w_in || len_l != size_l_in || len_r != size_r_in ||
                len_s != size_s_in || len_m != size_m_in) begin
              initialized <= 1'b0;
            end
            if (size_x_in == 0 || size_w_in == 0 || size_l_in == 0 || size_r_in == 0 || size_s_in == 0 ||
                size_m_in == 0) begin
              ready <= 1'b1;
            end else begin
              count_w          <= 0;
              pos_w_1          <= 0;
              w_out_l_enable   <= 1'b1;
              w_out_x_enable   <= 1'b1;
              count_k          <= 0;
              pos_k_1          <= 0;
              pos_k_2          <= 0;
              k_out_i_enable   <= 1'b1;
              k_out_l_enable   <= 1'b1;
              k_out_k_enable   <= 1'b1;
              count_d          <= 0;
              pos_d_1          <= 0;
              pos_d_2          <= 0;
              d_out_i_enable   <= 1'b1;
              d_out_l_enable   <= 1'b1;
              d_out_m_enable   <= 1'b1;
              count_u          <= 0;
              pos_u_1          <= 0;
              u_out_l_enable   <= 1'b1;
              u_out_p_enable   <= 1'b1;
              count_v          <= 0;
              pos_v_1          <= 0;
              v_out_l_enable   <= 1'b1;
              v_out_s_enable   <= 1'b1;
              count_b          <= 0;
              b_out_enable     <= 1'b1;
              count_x          <= 0;
              x_out_enable     <= 1'b1;
              count_r          <= 0;
              pos_r_1          <= 0;
              r_out_i_enable   <= 1'b1;
              r_out_k_enable   <= 1'b1;
              count_rho        <= 0;
              pos_rho_1        <= 0;
              rho_out_i_enable <= 1'b1;
              rho_out_m_enable <= 1'b1;
              count_xi         <= 0;
              xi_out_enable    <= 1'b1;
              count_h          <= 0;
              current_state    <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
          if (count_w < len_l * len_x && w_in_x_enable == 1'b1 && (w_in_l_enable == 1'b1 || pos_w_1 != 0)) begin
            w_buf[count_w] <= w_in;
            count_w        <= count_w + 1;
            if (count_w + 1 < len_l * len_x) begin
              if (pos_w_1 + 1 == len_x) begin
                w_out_l_enable <= 1'b1;
              end
              w_out_x_enable <= 1'b1;
            end
            if (pos_w_1 + 1 == len_x) begin
              pos_w_1 <= 0;
            end else begin
              pos_w_1 <= pos_w_1 + 1;
            end
          end
          if (count_k < len_r * len_l * len_w && k_in_k_enable == 1'b1 &&
              (k_in_i_enable == 1'b1 || pos_k_1 != 0 || pos_k_2 != 0) && (k_in_l_enable == 1'b1 || pos_k_2 != 0)) begin
            k_buf[count_k] <= k_in;
            count_k        <= count_k + 1;
            if (count_k + 1 < len_r * len_l * len_w) begin
              if (pos_k_1 + 1 == len_l && pos_k_2 + 1 == len_w) begin
                k_out_i_enable <= 1'b1;
              end
              if (pos_k_2 + 1 == len_w) begin
                k_out_l_enable <= 1'b1;
              end
              k_out_k_enable <= 1'b1;
            end
            if (pos_k_2 + 1 == len_w) begin
              pos_k_2 <= 0;
              if (pos_k_1 + 1 == len_l) begin
                pos_k_1 <= 0;
              end else begin
                pos_k_1 <= pos_k_1 + 1;
              end
            end else begin
              pos_k_2 <= pos_k_2 + 1;
            end
          end
          if (count_d < len_r * len_l * len_m && d_in_m_enable == 1'b1 &&
              (d_in_i_enable == 1'b1 || pos_d_1 != 0 || pos_d_2 != 0) && (d_in_l_enable == 1'b1 || pos_d_2 != 0)) begin
            d_buf[count_d] <= d_in;
            count_d        <= count_d + 1;
            if (count_d + 1 < len_r * len_l * len_m) begin
              if (pos_d_1 + 1 == len_l && pos_d_2 + 1 == len_m) begin
                d_out_i_enable <= 1'b1;
              end
              if (pos_d_2 + 1 == len_m) begin
                d_out_l_enable <= 1'b1;
              end
              d_out_m_enable <= 1'b1;
            end
            if (pos_d_2 + 1 == len_m) begin
              pos_d_2 <= 0;
              if (pos_d_1 + 1 == len_l) begin
                pos_d_1 <= 0;
              end else begin
                pos_d_1 <= pos_d_1 + 1;
              end
            end else begin
              pos_d_2 <= pos_d_2 + 1;
            end
          end
          if (count_u < len_l * len_l && u_in_p_enable == 1'b1 && (u_in_l_enable == 1'b1 || pos_u_1 != 0)) begin
            u_buf[count_u] <= u_in;
            count_u        <= count_u + 1;
            if (count_u + 1 < len_l * len_l) begin
              if (pos_u_1 + 1 == len_l) begin
                u_out_l_enable <= 1'b1;
              end
              u_out_p_enable <= 1'b1;
            end
            if (pos_u_1 + 1 == len_l) begin
              pos_u_1 <= 0;
            end else begin
              pos_u_1 <= pos_u_1 + 1;
            end
          end
          if (count_v < len_l * len_s && v_in_s_enable == 1'b1 && (v_in_l_enable == 1'b1 || pos_v_1 != 0)) begin
            v_buf[count_v] <= v_in;
            count_v        <= count_v + 1;
            if (count_v + 1 < len_l * len_s) begin
              if (pos_v_1 + 1 == len_s) begin
                v_out_l_enable <= 1'b1;
              end
              v_out_s_enable <= 1'b1;
            end
            if (pos_v_1 + 1 == len_s) begin
              pos_v_1 <= 0;
            end else begin
              pos_v_1 <= pos_v_1 + 1;
            end
          end
          if (count_b < len_l && b_in_enable == 1'b1) begin
            b_buf[count_b] <= b_in;
            count_b        <= count_b + 1;
            if (count_b + 1 < len_l) begin
              b_out_enable <= 1'b1;
            end
          end
          if (count_x < len_x && x_in_enable == 1'b1) begin
            x_buf[count_x] <= x_in;
            count_x        <= count_x + 1;
            if (count_x + 1 < len_x) begin
              x_out_enable <= 1'b1;
            end
          end
          if (count_r < len_r * len_w && r_in_k_enable == 1'b1 && (r_in_i_enable == 1'b1 || pos_r_1 != 0)) begin
            r_buf[count_r] <= r_in;
            count_r        <= count_r + 1;
            if (count_r + 1 < len_r * len_w) begin
              if (pos_r_1 + 1 == len_w) begin
                r_out_i_enable <= 1'b1;
              end
              r_out_k_enable <= 1'b1;
            end
            if (pos_r_1 + 1 == len_w) begin
              pos_r_1 <= 0;
            end else begin
              pos_r_1 <= pos_r_1 + 1;
            end
          end
          if (count_rho < len_r * len_m && rho_in_m_enable == 1'b1 && (rho_in_i_enable == 1'b1 || pos_rho_1 != 0)) begin
            rho_buf[count_rho] <= rho_in;
            count_rho          <= count_rho + 1;
            if (count_rho + 1 < len_r * len_m) begin
              if (pos_rho_1 + 1 == len_m) begin
                rho_out_i_enable <= 1'b1;
              end
              rho_out_m_enable <= 1'b1;
            end
            if (pos_rho_1 + 1 == len_m) begin
              pos_rho_1 <= 0;
            end else begin
              pos_rho_1 <= pos_rho_1 + 1;
            end
          end
          if (count_xi < len_s && xi_in_enable == 1'b1) begin
            xi_buf[count_xi] <= xi_in;
            count_xi         <= count_xi + 1;
            if (count_xi + 1 < len_s) begin
              xi_out_enable <= 1'b1;
            end
          end
          if (count_h < len_l && h_in_enable == 1'b1) begin
            h_buf[count_h] <= h_in;
            count_h        <= count_h + 1;
          end
          if (count_w == len_l * len_x && count_k == len_r * len_l * len_w && count_d == len_r * len_l * len_m &&
              count_u == len_l * len_l && count_v == len_l * len_s && count_b == len_l && count_x == len_x &&
              count_r == len_r * len_w && count_rho == len_r * len_m && count_xi == len_s && count_h == len_l) begin
            current_state <= STATE_NEURON_BIAS;
          end
        end

        STATE_NEURON_BIAS: begin
          activation    <= b_buf[idx_l];
          current_state <= STATE_NEURON_INPUT;
        end

        STATE_NEURON_INPUT: begin
          if (idx_j <= idx_l && idx_l - idx_j < len_x) begin
            activation <=
              fp_add(activation, fp_mul(w_buf[int'(idx_j)*int'(len_x)+int'(idx_x)], x_buf[int'(idx_l)-int'(idx_j)]));
          end
          if (idx_x + 1 == len_x) begin
            idx_x <= 0;
            if (idx_j + 1 == len_l) begin
              idx_j         <= 0;
              current_state <= STATE_NEURON_READ;
            end else begin
              idx_j <= idx_j + 1;
            end
          end else begin
            idx_x <= idx_x + 1;
          end
        end

        STATE_NEURON_READ: begin
          if (idx_g <= idx_i && idx_j <= idx_l && idx_l - idx_j < len_w) begin
            activation <= fp_add(
              activation,
              fp_mul(
                k_buf[(int'(idx_g)*int'(len_l)+int'(idx_j))*int'(len_w)+int'(idx_w)],
                r_buf[(int'(idx_i)-int'(idx_g))*int'(len_w)+int'(idx_l)-int'(idx_j)])
            );
          end
          if (idx_w + 1 == len_w) begin
            idx_w <= 0;
            if (idx_j + 1 == len_l) begin
              idx_j <= 0;
              if (idx_g + 1 == len_r) begin
                idx_g <= 0;
                if (idx_i + 1 == len_r) begin
                  idx_i         <= 0;
                  current_state <= STATE_NEURON_RHO;
                end else begin
                  idx_i <= idx_i + 1;
                end
              end else begin
                idx_g <= idx_g + 1;
              end
            end else begin
              idx_j <= idx_j + 1;
            end
          end else begin
            idx_w <= idx_w + 1;
          end
        end

        STATE_NEURON_RHO: begin
          if (idx_g <= idx_i && idx_j <= idx_l && idx_l - idx_j < len_m) begin
            activation <= fp_add(
              activation,
              fp_mul(
                d_buf[(int'(idx_g)*int'(len_l)+int'(idx_j))*int'(len_m)+int'(idx_m)],
                rho_buf[(int'(idx_i)-int'(idx_g))*int'(len_m)+int'(idx_l)-int'(idx_j)])
            );
          end
          if (idx_m + 1 == len_m) begin
            idx_m <= 0;
            if (idx_j + 1 == len_l) begin
              idx_j <= 0;
              if (idx_g + 1 == len_r) begin
                idx_g <= 0;
                if (idx_i + 1 == len_r) begin
                  idx_i         <= 0;
                  current_state <= STATE_NEURON_XI;
                end else begin
                  idx_i <= idx_i + 1;
                end
              end else begin
                idx_g <= idx_g + 1;
              end
            end else begin
              idx_j <= idx_j + 1;
            end
          end else begin
            idx_m <= idx_m + 1;
          end
        end

        STATE_NEURON_XI: begin
          if (idx_j <= idx_l && idx_l - idx_j < len_s) begin
            activation <=
              fp_add(activation, fp_mul(v_buf[int'(idx_j)*int'(len_s)+int'(idx_s)], xi_buf[int'(idx_l)-int'(idx_j)]));
          end
          if (idx_s + 1 == len_s) begin
            idx_s <= 0;
            if (idx_j + 1 == len_l) begin
              idx_j         <= 0;
              current_state <= STATE_NEURON_RECURRENT;
            end else begin
              idx_j <= idx_j + 1;
            end
          end else begin
            idx_s <= idx_s + 1;
          end
        end

        STATE_NEURON_RECURRENT: begin
          if (idx_j <= idx_l && idx_l - idx_j < len_l) begin
            activation <=
              fp_add(activation, fp_mul(u_buf[int'(idx_j)*int'(len_l)+int'(idx_p)], h_buf[int'(idx_l)-int'(idx_j)]));
          end
          if (idx_p + 1 == len_l) begin
            idx_p <= 0;
            if (idx_j + 1 == len_l) begin
              idx_j         <= 0;
              current_state <= STATE_NEURON_GATES;
            end else begin
              idx_j <= idx_j + 1;
            end
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        STATE_NEURON_GATES: begin
          if (initialized == 1'b0) begin
            previous <= ZERO_DATA;
          end else begin
            previous <= cell_buf[idx_l];
          end
          gate          <= logistic(activation);
          candidate     <= fp_tanh(activation);
          current_state <= STATE_NEURON_CELL;
        end

        STATE_NEURON_CELL: begin
          cell_buf[idx_l] <= fp_add(fp_mul(gate, previous), fp_mul(gate, candidate));
          current_state   <= STATE_NEURON_RESULT;
        end

        STATE_NEURON_RESULT: begin
          h_out        <= fp_mul(gate, fp_tanh(cell_buf[idx_l]));
          h_out_enable <= 1'b1;
          if (idx_l + 1 == len_l) begin
            idx_l         <= 0;
            current_state <= STATE_COMMIT;
          end else begin
            idx_l         <= idx_l + 1;
            current_state <= STATE_NEURON_BIAS;
          end
        end

        STATE_COMMIT: begin
          initialized   <= 1'b1;
          current_state <= STATE_STARTER;
          ready         <= 1'b1;
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_controller
