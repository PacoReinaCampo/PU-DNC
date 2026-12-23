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

// Decode read keys, strengths, free gates and normalized read modes from the interface matrix.
// Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.
module accelerator_read_heads #(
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
  input  wire  rho_in_i_enable,
  input  wire  rho_in_m_enable,
  output logic rho_out_i_enable,
  output logic rho_out_m_enable,
  output logic k_out_i_enable,
  output logic k_out_k_enable,
  output logic beta_out_enable,
  output logic f_out_enable,
  output logic pi_out_i_enable,
  output logic pi_out_p_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_m_in,
  input  wire  [CONTROL_SIZE-1:0] size_r_in,
  input  wire  [CONTROL_SIZE-1:0] size_w_in,
  input  wire  [   DATA_SIZE-1:0] rho_in,
  output logic [   DATA_SIZE-1:0] k_out,
  output logic [   DATA_SIZE-1:0] beta_out,
  output logic [   DATA_SIZE-1:0] f_out,
  output logic [   DATA_SIZE-1:0] pi_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Decode R rows of W+5 interface values. Softmax is normalized per row.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [3:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_MODES_START,
    STATE_MODES_MAXIMUM,
    STATE_MODES_EXPONENT,
    STATE_MODES_SUM,
    STATE_MODES_NORMALIZE,
    STATE_MODES_NEXT,
    STATE_READ_KEY,
    STATE_GATES,
    STATE_MODES,
    STATE_KEYS
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                 current_state;
  // Active dimension bounds for local loops.
  logic            [        $clog2(MAX_DIM+1)-1:0] len_m;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_w;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_p;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_rho;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_rho_1;

  // Mode normalization and read interface buffers.
  dnc_word mode_max;
  dnc_word mode_total;
  dnc_word rho_buf      [0:MAX_DIM*MAX_DIM-1];
  dnc_word pi_buf       [      0:MAX_DIM*3-1];
  dnc_word f_buf        [        0:MAX_DIM-1];
  dnc_word beta_read_buf[        0:MAX_DIM-1];
  dnc_word k_read_buf   [0:MAX_DIM*MAX_DIM-1];


  // Sequence the read heads datapath and completion handshake.
  always @(posedge clk or negedge rst) begin : p_control
    if (rst == 1'b0) begin
      current_state    <= STATE_STARTER;
      ready            <= 1'b0;
      rho_out_i_enable <= 1'b0;
      rho_out_m_enable <= 1'b0;
      k_out_i_enable   <= 1'b0;
      k_out_k_enable   <= 1'b0;
      beta_out_enable  <= 1'b0;
      f_out_enable     <= 1'b0;
      pi_out_i_enable  <= 1'b0;
      pi_out_p_enable  <= 1'b0;
      k_out            <= ZERO_DATA;
      beta_out         <= ZERO_DATA;
      f_out            <= ZERO_DATA;
      pi_out           <= ZERO_DATA;
      idx_i            <= 0;
      idx_k            <= 0;
      idx_p            <= 0;
      len_m            <= 0;
      len_r            <= 0;
      len_w            <= 0;
      count_rho        <= 0;
      pos_rho_1        <= 0;
    end else begin
      ready            <= 1'b0;
      rho_out_i_enable <= 1'b0;
      rho_out_m_enable <= 1'b0;
      k_out_i_enable   <= 1'b0;
      k_out_k_enable   <= 1'b0;
      beta_out_enable  <= 1'b0;
      f_out_enable     <= 1'b0;
      pi_out_i_enable  <= 1'b0;
      pi_out_p_enable  <= 1'b0;
      case (current_state)

        STATE_STARTER: begin
          if (start == 1'b1) begin
            len_m <= size_m_in;
            len_r <= size_r_in;
            len_w <= size_w_in;
            idx_i <= 0;
            idx_k <= 0;
            idx_p <= 0;
            if (size_m_in == 0 || size_r_in == 0 || size_w_in == 0 || size_m_in < size_w_in + 5) begin
              ready <= 1'b1;
            end else begin
              count_rho        <= 0;
              pos_rho_1        <= 0;
              rho_out_i_enable <= 1'b1;
              rho_out_m_enable <= 1'b1;
              current_state    <= STATE_INPUT;
            end
          end
        end

        STATE_INPUT: begin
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
          if (count_rho == len_r * len_m) begin
            current_state <= STATE_MODES_START;
          end
        end

        STATE_MODES_START: begin
          // Rho layout per head: three modes, free gate, strength, then key.
          mode_max             <= rho_buf[int'(idx_i)*int'(len_m)+0];
          mode_total           <= ZERO_DATA;
          f_buf[idx_i]         <= logistic(rho_buf[int'(idx_i)*int'(len_m)+3]);
          beta_read_buf[idx_i] <= oneplus(rho_buf[int'(idx_i)*int'(len_m)+4]);
          current_state        <= STATE_MODES_MAXIMUM;
        end

        STATE_MODES_MAXIMUM: begin
          if (fp_less(mode_max, rho_buf[int'(idx_i)*int'(len_m)+int'(idx_p)])) begin
            mode_max <= rho_buf[int'(idx_i)*int'(len_m)+int'(idx_p)];
          end
          if (idx_p + 1 == 3) begin
            idx_p         <= 0;
            current_state <= STATE_MODES_EXPONENT;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        STATE_MODES_EXPONENT: begin
          pi_buf[int'(idx_i)*3+int'(idx_p)] <= exp_negative(
            fp_sub(mode_max, rho_buf[int'(idx_i)*int'(len_m)+int'(idx_p)])
          );
          if (idx_p + 1 == 3) begin
            idx_p         <= 0;
            current_state <= STATE_MODES_SUM;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        STATE_MODES_SUM: begin
          mode_total <= fp_add(mode_total, pi_buf[int'(idx_i)*3+int'(idx_p)]);
          if (idx_p + 1 == 3) begin
            idx_p         <= 0;
            current_state <= STATE_MODES_NORMALIZE;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        STATE_MODES_NORMALIZE: begin
          pi_buf[int'(idx_i)*3+int'(idx_p)] <= fp_div(pi_buf[int'(idx_i)*3+int'(idx_p)], mode_total);
          if (idx_p + 1 == 3) begin
            idx_p         <= 0;
            current_state <= STATE_MODES_NEXT;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        STATE_MODES_NEXT: begin
          if (idx_i + 1 == len_r) begin
            idx_i         <= 0;
            current_state <= STATE_READ_KEY;
          end else begin
            idx_i         <= idx_i + 1;
            current_state <= STATE_MODES_START;
          end
        end

        STATE_READ_KEY: begin
          k_read_buf[int'(idx_i)*int'(len_w)+int'(idx_k)] <= rho_buf[int'(idx_i)*int'(len_m)+int'(idx_k)+5];
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_GATES;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        STATE_GATES: begin
          beta_out        <= beta_read_buf[idx_i];
          f_out           <= f_buf[idx_i];
          beta_out_enable <= 1'b1;
          f_out_enable    <= 1'b1;
          if (idx_i + 1 == len_r) begin
            idx_i         <= 0;
            current_state <= STATE_MODES;
          end else begin
            idx_i <= idx_i + 1;
          end
        end

        STATE_MODES: begin
          pi_out <= pi_buf[int'(idx_i)*3+int'(idx_p)];
          if (idx_p == 0) begin
            pi_out_i_enable <= 1'b1;
          end
          pi_out_p_enable <= 1'b1;
          if (idx_p + 1 == 3) begin
            idx_p <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_KEYS;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        STATE_KEYS: begin
          k_out <= k_read_buf[int'(idx_i)*int'(len_w)+int'(idx_k)];
          if (idx_k == 0) begin
            k_out_i_enable <= 1'b1;
          end
          k_out_k_enable <= 1'b1;
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_STARTER;
              ready         <= 1'b1;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        default: current_state <= STATE_STARTER;
      endcase
    end
  end

endmodule : accelerator_read_heads
