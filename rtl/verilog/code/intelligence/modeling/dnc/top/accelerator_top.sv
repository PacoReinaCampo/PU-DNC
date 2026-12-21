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

// The DNC shares its input sums and sigmoid with the standard FNN path.
// As in lstm/standard, the three sigmoid gates share one set of weights.
// C = gate*Cprev + gate*tanh(activation), H = gate*tanh(C).
// Reuse the parent operator for both tanh passes. Hold inputs until READY.
module accelerator_dnc_lstm_cell (
  input wire CLK, RST, START,
  input wire [63:0] ACTIVATION_IN, GATE_IN, CELL_IN,
  input wire COMPLETED,
  input wire [63:0] RESULT,
  output logic [3:0] OP,
  output logic [63:0] A, B,
  output wire READY,
  output wire [63:0] CELL_OUT, H_OUT
);
  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  typedef enum logic [3:0] {
    DOUBLE_ARG, DECAY_ARG, DENOMINATOR, SIGMOID, SCALE, OFFSET,
    INPUT_GATE, FORGET_GATE, UPDATE_CELL, OUTPUT_GATE, FINISH
  } phase_t;
  phase_t phase;
  logic second_pass;
  dnc_word arg, temp, decay, candidate;

  assign READY = phase == FINISH;
  assign CELL_OUT = arg;
  assign H_OUT = temp;

  always @* begin
    OP = DNC_IDLE;
    A = ZERO_DATA;
    B = ZERO_DATA;
    case (phase)
      DOUBLE_ARG: begin OP = DNC_ADD; A = arg; B = arg; end
      DECAY_ARG: begin OP = DNC_EXP; A = temp; end
      DENOMINATOR: begin OP = DNC_ADD; A = ONE_DATA; B = decay; end
      SIGMOID: begin OP = DNC_DIV; A = select_sign(arg, decay, ONE_DATA); B = temp; end
      SCALE: begin OP = DNC_MUL; A = TWO_DATA; B = temp; end
      OFFSET: begin OP = DNC_SUB; A = temp; B = ONE_DATA; end
      INPUT_GATE: begin OP = DNC_MUL; A = GATE_IN; B = temp; end
      FORGET_GATE: begin OP = DNC_MUL; A = GATE_IN; B = CELL_IN; end
      UPDATE_CELL: begin OP = DNC_ADD; A = candidate; B = temp; end
      OUTPUT_GATE: begin OP = DNC_MUL; A = GATE_IN; B = temp; end
      default: OP = DNC_IDLE;
    endcase
  end

  always @(posedge CLK) begin
    if (!RST || !START) begin
      phase <= DOUBLE_ARG;
      second_pass <= 0;
      arg <= ACTIVATION_IN;
    end else if (COMPLETED) begin
      temp <= RESULT;
      case (phase)
        DOUBLE_ARG: phase <= DECAY_ARG;
        DECAY_ARG: begin
          decay <= RESULT;
          phase <= DENOMINATOR;
        end
        DENOMINATOR: phase <= SIGMOID;
        SIGMOID: phase <= SCALE;
        SCALE: phase <= OFFSET;
        OFFSET: begin
          if (second_pass) phase <= OUTPUT_GATE;
          else phase <= INPUT_GATE;
        end
        INPUT_GATE: begin
          candidate <= RESULT;
          phase <= FORGET_GATE;
        end
        FORGET_GATE: phase <= UPDATE_CELL;
        UPDATE_CELL: begin
          arg <= RESULT;
          second_pass <= 1;
          phase <= DOUBLE_ARG;
        end
        OUTPUT_GATE: phase <= FINISH;
        default: phase <= DOUBLE_ARG;
      endcase
    end
  end
endmodule

module accelerator_top #(
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4,
  parameter USE_LSTM     = 1'b0,
  parameter integer STORAGE_BITS = 0
) (
  // GLOBAL
  input  wire  CLK,
  input  wire  RST,

  // CONTROL
  input  wire  START,
  output logic READY,
  input  wire  W_IN_L_ENABLE,
  input  wire  W_IN_X_ENABLE,
  output logic W_OUT_L_ENABLE,
  output logic W_OUT_X_ENABLE,
  input  wire  K_IN_I_ENABLE,
  input  wire  K_IN_L_ENABLE,
  input  wire  K_IN_K_ENABLE,
  output logic K_OUT_I_ENABLE,
  output logic K_OUT_L_ENABLE,
  output logic K_OUT_K_ENABLE,
  input  wire  U_IN_L_ENABLE,
  input  wire  U_IN_P_ENABLE,
  output logic U_OUT_L_ENABLE,
  output logic U_OUT_P_ENABLE,
  input  wire  V_IN_L_ENABLE,
  input  wire  V_IN_S_ENABLE,
  output logic V_OUT_L_ENABLE,
  output logic V_OUT_S_ENABLE,
  input  wire  D_IN_I_ENABLE,
  input  wire  D_IN_L_ENABLE,
  input  wire  D_IN_M_ENABLE,
  output logic D_OUT_I_ENABLE,
  output logic D_OUT_L_ENABLE,
  output logic D_OUT_M_ENABLE,
  input  wire  B_IN_ENABLE,
  output logic B_OUT_ENABLE,
  input  wire  X_IN_ENABLE,
  output logic X_OUT_ENABLE,
  input  wire  P_IN_I_ENABLE,
  input  wire  P_IN_Y_ENABLE,
  input  wire  P_IN_K_ENABLE,
  output logic P_OUT_I_ENABLE,
  output logic P_OUT_Y_ENABLE,
  output logic P_OUT_K_ENABLE,
  input  wire  Q_IN_Y_ENABLE,
  input  wire  Q_IN_L_ENABLE,
  output logic Q_OUT_Y_ENABLE,
  output logic Q_OUT_L_ENABLE,
  output logic Y_OUT_ENABLE,

  // DATA
  input  wire  [CONTROL_SIZE-1:0] SIZE_X_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_Y_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_N_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_W_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_L_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_R_IN,
  input  wire  [DATA_SIZE-1:0] W_IN,
  input  wire  [DATA_SIZE-1:0] K_IN,
  input  wire  [DATA_SIZE-1:0] U_IN,
  input  wire  [DATA_SIZE-1:0] V_IN,
  input  wire  [DATA_SIZE-1:0] D_IN,
  input  wire  [DATA_SIZE-1:0] B_IN,
  input  wire  [DATA_SIZE-1:0] X_IN,
  input  wire  [DATA_SIZE-1:0] P_IN,
  input  wire  [DATA_SIZE-1:0] Q_IN,
  output logic [DATA_SIZE-1:0] Y_OUT
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  //////////////////////////////////////////////////////////////////////////////
  // Functionality
  //////////////////////////////////////////////////////////////////////////////

  // Recurrent DNC with FNN (default) or shared-weight LSTM controller. M = W+5, S = 3*W+3.
  // W arrives in X,L order. The other streams use the port order, last index fastest.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  //////////////////////////////////////////////////////////////////////////////
  // Types
  //////////////////////////////////////////////////////////////////////////////

  // Zero follows CONTROL_SIZE through 8 bits. Wider control ports default
  // to the bus profile unless storage is explicitly sized.
  localparam integer INDEX_BITS = STORAGE_BITS == 0 ? (CONTROL_SIZE > 8 ? 4 : CONTROL_SIZE) :
                                  (STORAGE_BITS < CONTROL_SIZE ? STORAGE_BITS : CONTROL_SIZE);
  localparam integer MAX_DIM = 2**INDEX_BITS-1;
  generate
    if (STORAGE_BITS < 0 || STORAGE_BITS > 8 || CONTROL_SIZE < 1) begin : invalid_dimensions
      initial $fatal(1, "Invalid DNC control or storage width");
    end
  endgenerate
  typedef enum logic [4:0] {
    STARTER_STATE,
    INPUT_STATE,
    PREVIOUS_STATE,
    XI_START_STATE,
    XI_SUM_STATE,
    XI_STORE_STATE,
    RHO_START_STATE,
    RHO_SUM_STATE,
    RHO_STORE_STATE,
    MODES_START_STATE,
    MODES_MAXIMUM_STATE,
    MODES_EXPONENT_STATE,
    MODES_SUM_STATE,
    MODES_NORMALIZE_STATE,
    MODES_NEXT_STATE,
    READ_KEY_STATE,
    WRITE_GATE_STATE,
    WRITE_KEY_STATE,
    ADDRESS_START_STATE,
    ADDRESS_WAIT_STATE,
    HIDDEN_BIAS_STATE,
    HIDDEN_INPUT_STATE,
    HIDDEN_READ_STATE,
    HIDDEN_RHO_STATE,
    HIDDEN_XI_STATE,
    HIDDEN_RECURRENT_STATE,
    HIDDEN_STORE_STATE,
    LSTM_STATE,
    OUTPUT_START_STATE,
    OUTPUT_READ_STATE,
    OUTPUT_HIDDEN_STATE,
    OUTPUT_VALID_STATE
  } controller_fsm;

  //////////////////////////////////////////////////////////////////////////////
  // Signals
  //////////////////////////////////////////////////////////////////////////////

  controller_fsm state;
  logic [$clog2(MAX_DIM+1)-1:0] len_x;
  logic [$clog2(MAX_DIM+1)-1:0] len_y;
  logic [$clog2(MAX_DIM+1)-1:0] len_n;
  logic [$clog2(MAX_DIM+1)-1:0] len_w;
  logic [$clog2(MAX_DIM+1)-1:0] len_l;
  logic [$clog2(MAX_DIM+1)-1:0] len_r;
  logic [$clog2((MAX_DIM+5)+1)-1:0] len_m;
  logic [$clog2((3*MAX_DIM+3)+1)-1:0] len_s;
  logic [$clog2(MAX_DIM+1)-1:0] idx_i;
  logic [$clog2(MAX_DIM+1)-1:0] idx_k;
  logic [$clog2(MAX_DIM+1)-1:0] idx_l;
  logic [$clog2(MAX_DIM+5+1)-1:0] idx_m;
  logic [$clog2(MAX_DIM+1)-1:0] idx_p;
  logic [$clog2(3*MAX_DIM+3+1)-1:0] idx_s;
  logic [$clog2(MAX_DIM+1)-1:0] idx_x;
  logic [$clog2(MAX_DIM+1)-1:0] idx_y;
  logic [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_w;
  logic [$clog2(MAX_DIM+1)-1:0] pos_w_1;
  logic [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_k;
  logic [$clog2(MAX_DIM+1)-1:0] pos_k_1;
  logic [$clog2(MAX_DIM+1)-1:0] pos_k_2;
  logic [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_u;
  logic [$clog2(MAX_DIM+1)-1:0] pos_u_1;
  logic [$clog2(MAX_DIM*(3*MAX_DIM+3)+1)-1:0] count_v;
  logic [$clog2((3*MAX_DIM+3)+1)-1:0] pos_v_1;
  logic [$clog2(MAX_DIM*MAX_DIM*(MAX_DIM+5)+1)-1:0] count_d;
  logic [$clog2(MAX_DIM+1)-1:0] pos_d_1;
  logic [$clog2((MAX_DIM+5)+1)-1:0] pos_d_2;
  logic [$clog2(MAX_DIM+1)-1:0] count_b;
  logic [$clog2(MAX_DIM+1)-1:0] count_x;
  logic [$clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_p;
  logic [$clog2(MAX_DIM+1)-1:0] pos_p_1;
  logic [$clog2(MAX_DIM+1)-1:0] pos_p_2;
  logic [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_q;
  logic [$clog2(MAX_DIM+1)-1:0] pos_q_1;

  dnc_word activation;
  dnc_word acc_xi;
  dnc_word acc_rho;
  dnc_word mode_max;
  dnc_word mode_total;
  dnc_word gw_buf;
  dnc_word ga_buf;
  dnc_word beta_write_buf;
  dnc_word projection;
  logic initialized;
  dnc_word w_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word k_buf [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word u_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word v_buf [0:MAX_DIM*(3*MAX_DIM+3)-1];
  dnc_word d_buf [0:MAX_DIM*MAX_DIM*(MAX_DIM+5)-1];
  dnc_word b_buf [0:MAX_DIM-1];
  dnc_word x_buf [0:MAX_DIM-1];
  dnc_word p_buf [0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word q_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word h_buf [0:MAX_DIM-1];
  dnc_word prev_buf [0:MAX_DIM-1];
  dnc_word xi_buf [0:(3*MAX_DIM+3)-1];
  dnc_word rho_buf [0:MAX_DIM*(MAX_DIM+5)-1];
  dnc_word r_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word pi_buf [0:MAX_DIM*3-1];
  dnc_word f_buf [0:MAX_DIM-1];
  dnc_word beta_read_buf [0:MAX_DIM-1];
  dnc_word k_read_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word v_write_buf [0:MAX_DIM-1];
  dnc_word e_write_buf [0:MAX_DIM-1];
  dnc_word k_write_buf [0:MAX_DIM-1];
  logic address_start;
  logic address_ready;
  logic read_valid;
  logic address_rst;
  dnc_word read_data;
  logic [$clog2(MAX_DIM*MAX_DIM+1)-1:0] read_count;
  logic [$clog2(MAX_DIM*MAX_DIM+1)-1:0] k_read_pos;
  logic [$clog2(MAX_DIM+1)-1:0] beta_read_pos;
  logic [$clog2(MAX_DIM+1)-1:0] f_pos;
  logic [$clog2(MAX_DIM*3+1)-1:0] pi_pos;
  logic [$clog2(MAX_DIM+1)-1:0] k_write_pos;
  logic [$clog2(MAX_DIM+1)-1:0] e_write_pos;
  logic [$clog2(MAX_DIM+1)-1:0] v_write_pos;
  dnc_word k_read_sample;
  dnc_word beta_read_sample;
  dnc_word f_sample;
  dnc_word pi_sample;
  dnc_word k_write_sample;
  dnc_word e_write_sample;
  dnc_word v_write_sample;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Feed independent memory streams. Hold each final sample until the memory step completes.
  assign k_read_sample = k_read_buf[k_read_pos];
  assign beta_read_sample = beta_read_buf[beta_read_pos];
  assign f_sample = f_buf[f_pos];
  assign pi_sample = pi_buf[pi_pos];
  assign k_write_sample = k_write_buf[k_write_pos];
  assign e_write_sample = e_write_buf[e_write_pos];
  assign v_write_sample = v_write_buf[v_write_pos];
  assign address_rst = RST && (initialized || state == ADDRESS_WAIT_STATE);
  accelerator_addressing #(.DATA_SIZE(DATA_SIZE), .CONTROL_SIZE(INDEX_BITS)) memory (
    .CLK(CLK),
    .RST(address_rst),
    .START(address_start),
    .READY(address_ready),
    .R_OUT_I_ENABLE(),
    .R_OUT_K_ENABLE(read_valid),
    .R_OUT(read_data),
    .SIZE_R_IN(INDEX_BITS'(len_r)),
    .SIZE_N_IN(INDEX_BITS'(len_n)),
    .SIZE_W_IN(INDEX_BITS'(len_w)),
    .BETA_WRITE_IN(beta_write_buf),
    .GA_WRITE_IN(ga_buf),
    .GW_WRITE_IN(gw_buf),
    .K_READ_IN_I_ENABLE(1'b1),
    .K_READ_OUT_I_ENABLE(),
    .K_READ_IN_K_ENABLE(1'b1),
    .K_READ_OUT_K_ENABLE(),
    .K_READ_IN(k_read_sample),
    .BETA_READ_IN_ENABLE(1'b1),
    .BETA_READ_OUT_ENABLE(),
    .BETA_READ_IN(beta_read_sample),
    .F_READ_IN_ENABLE(1'b1),
    .F_READ_OUT_ENABLE(),
    .F_READ_IN(f_sample),
    .PI_READ_IN_I_ENABLE(1'b1),
    .PI_READ_OUT_I_ENABLE(),
    .PI_READ_IN_P_ENABLE(1'b1),
    .PI_READ_OUT_P_ENABLE(),
    .PI_READ_IN(pi_sample),
    .K_WRITE_IN_K_ENABLE(1'b1),
    .K_WRITE_OUT_K_ENABLE(),
    .K_WRITE_IN(k_write_sample),
    .E_WRITE_IN_K_ENABLE(1'b1),
    .E_WRITE_OUT_K_ENABLE(),
    .E_WRITE_IN(e_write_sample),
    .V_WRITE_IN_K_ENABLE(1'b1),
    .V_WRITE_OUT_K_ENABLE(),
    .V_WRITE_IN(v_write_sample)
  );

  // Hold the controller indices until all operations in this state retire.
  logic [3:0] op, stage;
  dnc_word operand_a, operand_b;
  dnc_word term [0:8];
  wire [63:0] result;
  wire completed;

  dnc_word w_sample;
  wire load_w = count_w < len_x*len_l && W_IN_L_ENABLE == 1'b1 && (W_IN_X_ENABLE == 1'b1 || pos_w_1 != 0);
  dnc_word k_sample;
  wire load_k = count_k < len_r*len_l*len_w && K_IN_K_ENABLE == 1'b1 && (K_IN_I_ENABLE == 1'b1 || pos_k_1 != 0 || pos_k_2 != 0) && (K_IN_L_ENABLE == 1'b1 || pos_k_2 != 0);
  dnc_word u_sample;
  wire load_u = count_u < len_l*len_l && U_IN_P_ENABLE == 1'b1 && (U_IN_L_ENABLE == 1'b1 || pos_u_1 != 0);
  dnc_word v_sample;
  wire load_v = count_v < len_l*len_s && V_IN_S_ENABLE == 1'b1 && (V_IN_L_ENABLE == 1'b1 || pos_v_1 != 0);
  dnc_word d_sample;
  wire load_d = count_d < len_r*len_l*len_m && D_IN_M_ENABLE == 1'b1 && (D_IN_I_ENABLE == 1'b1 || pos_d_1 != 0 || pos_d_2 != 0) && (D_IN_L_ENABLE == 1'b1 || pos_d_2 != 0);
  dnc_word p_sample;
  wire load_p = count_p < len_r*len_y*len_w && P_IN_K_ENABLE == 1'b1 && (P_IN_I_ENABLE == 1'b1 || pos_p_1 != 0 || pos_p_2 != 0) && (P_IN_Y_ENABLE == 1'b1 || pos_p_2 != 0);
  dnc_word q_sample;
  wire load_q = count_q < len_y*len_l && Q_IN_L_ENABLE == 1'b1 && (Q_IN_Y_ENABLE == 1'b1 || pos_q_1 != 0);

  // Separate synchronous weight RAMs. No reset on the storage array.
  // FETCH registers a single read before the corresponding multiply.
  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_w) w_buf[count_w] <= W_IN;
    if (op == DNC_FETCH && state == HIDDEN_INPUT_STATE)
      w_sample <= w_buf[int'(idx_x)*int'(len_l) + int'(idx_l)];
  end

  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_k) k_buf[count_k] <= K_IN;
    if (op == DNC_FETCH && state == HIDDEN_READ_STATE)
      k_sample <= k_buf[(int'(idx_i)*int'(len_l) + int'(idx_l))*int'(len_w) + int'(idx_k)];
  end

  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_u) u_buf[count_u] <= U_IN;
    if (op == DNC_FETCH && state == HIDDEN_RECURRENT_STATE)
      u_sample <= u_buf[int'(idx_l)*int'(len_l) + int'(idx_p)];
  end

  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_v) v_buf[count_v] <= V_IN;
    if (op == DNC_FETCH && (state == XI_SUM_STATE || state == HIDDEN_XI_STATE))
      v_sample <= v_buf[int'(idx_l)*int'(len_s) + int'(idx_s)];
  end

  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_d) d_buf[count_d] <= D_IN;
    if (op == DNC_FETCH && (state == RHO_SUM_STATE || state == HIDDEN_RHO_STATE))
      d_sample <= d_buf[(int'(idx_i)*int'(len_l) + int'(idx_l))*int'(len_m) + int'(idx_m)];
  end

  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_p) p_buf[count_p] <= P_IN;
    if (op == DNC_FETCH && state == OUTPUT_READ_STATE)
      p_sample <= p_buf[(int'(idx_i)*int'(len_y) + int'(idx_y))*int'(len_w) + int'(idx_k)];
  end

  always @(posedge CLK) begin
    if (RST && state == INPUT_STATE && load_q) q_buf[count_q] <= Q_IN;
    if (op == DNC_FETCH && state == OUTPUT_HIDDEN_STATE)
      q_sample <= q_buf[int'(idx_y)*int'(len_l) + int'(idx_l)];
  end

  // The gate in term[2] stays stable while the cell owns the operator.
  wire [3:0] cell_op;
  wire [63:0] cell_a, cell_b, hidden;
  wire cell_ready;
  generate
    if (USE_LSTM) begin : lstm
      dnc_word cell_buf [0:MAX_DIM-1];
      wire [63:0] next_cell;
      wire active = state == LSTM_STATE;
      accelerator_dnc_lstm_cell cell_i (
        .CLK(CLK), .RST(RST), .START(active),
        .ACTIVATION_IN(activation), .GATE_IN(term[2]), .CELL_IN(cell_buf[idx_l]),
        .COMPLETED(completed), .RESULT(result), .OP(cell_op), .A(cell_a), .B(cell_b),
        .READY(cell_ready), .CELL_OUT(next_cell), .H_OUT(hidden)
      );
      always @(posedge CLK) begin
        if (state == PREVIOUS_STATE && !initialized) cell_buf[idx_l] <= ZERO_DATA;
        else if (state == LSTM_STATE && cell_ready) cell_buf[idx_l] <= next_cell;
      end
    end else begin : fnn
      assign cell_op = DNC_IDLE;
      assign cell_a = ZERO_DATA;
      assign cell_b = ZERO_DATA;
      assign cell_ready = 1'b1;
      assign hidden = term[2];
    end
  endgenerate

  accelerator_dnc_operator operator_i (
    .clk(CLK), .rst_n(RST), .op(op), .a(operand_a), .b(operand_b),
    .done(completed), .value(result)
  );

  always @(posedge CLK) begin
    if (!RST || state == LSTM_STATE || op == DNC_IDLE) stage <= 0;
    else if (op == DNC_FETCH || completed) begin
      if (completed) term[stage] <= result;
      stage <= stage + 1'b1;
    end
  end

  always @* begin
    op = DNC_IDLE;
    operand_a = ZERO_DATA;
    operand_b = ZERO_DATA;
    case (state)
      XI_SUM_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = v_sample; operand_b = prev_buf[idx_l]; end
        2: begin op = DNC_ADD; operand_a = acc_xi; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      RHO_SUM_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = d_sample; operand_b = prev_buf[idx_l]; end
        2: begin op = DNC_ADD; operand_a = acc_rho; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      MODES_START_STATE: case (stage)
        0: begin op = DNC_EXP; operand_a = rho_buf[int'(idx_i)*int'(len_m) + 3]; end
        1: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = term[0]; end
        2: begin op = DNC_DIV; operand_a = select_sign(rho_buf[int'(idx_i)*int'(len_m) + 3], term[0], ONE_DATA); operand_b = term[1]; end
        3: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = select_sign(rho_buf[int'(idx_i)*int'(len_m) + 4], ZERO_DATA, rho_buf[int'(idx_i)*int'(len_m) + 4]); end
        4: begin op = DNC_LOG; operand_a = rho_buf[int'(idx_i)*int'(len_m) + 4]; end
        5: begin op = DNC_ADD; operand_a = term[3]; operand_b = term[4]; end
        default: op = DNC_IDLE;
      endcase
      MODES_EXPONENT_STATE: case (stage)
        0: begin op = DNC_SUB; operand_a = mode_max; operand_b = rho_buf[int'(idx_i)*int'(len_m) + int'(idx_p)]; end
        1: begin op = DNC_EXP; operand_a = term[0]; end
        default: op = DNC_IDLE;
      endcase
      MODES_SUM_STATE: case (stage)
        0: begin op = DNC_ADD; operand_a = mode_total; operand_b = pi_buf[int'(idx_i)*3 + int'(idx_p)]; end
        default: op = DNC_IDLE;
      endcase
      MODES_NORMALIZE_STATE: case (stage)
        0: begin op = DNC_DIV; operand_a = pi_buf[int'(idx_i)*3 + int'(idx_p)]; operand_b = mode_total; end
        default: op = DNC_IDLE;
      endcase
      WRITE_GATE_STATE: case (stage)
        0: begin op = DNC_EXP; operand_a = xi_buf[0]; end
        1: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = term[0]; end
        2: begin op = DNC_DIV; operand_a = select_sign(xi_buf[0], term[0], ONE_DATA); operand_b = term[1]; end
        3: begin op = DNC_EXP; operand_a = xi_buf[1]; end
        4: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = term[3]; end
        5: begin op = DNC_DIV; operand_a = select_sign(xi_buf[1], term[3], ONE_DATA); operand_b = term[4]; end
        6: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = select_sign(xi_buf[2 * int'(len_w) + 2], ZERO_DATA, xi_buf[2 * int'(len_w) + 2]); end
        7: begin op = DNC_LOG; operand_a = xi_buf[2 * int'(len_w) + 2]; end
        8: begin op = DNC_ADD; operand_a = term[6]; operand_b = term[7]; end
        default: op = DNC_IDLE;
      endcase
      WRITE_KEY_STATE: case (stage)
        0: begin op = DNC_EXP; operand_a = xi_buf[int'(len_w) + int'(idx_k) + 2]; end
        1: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = term[0]; end
        2: begin op = DNC_DIV; operand_a = select_sign(xi_buf[int'(len_w) + int'(idx_k) + 2], term[0], ONE_DATA); operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      HIDDEN_INPUT_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = w_sample; operand_b = x_buf[idx_x]; end
        2: begin op = DNC_ADD; operand_a = activation; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      HIDDEN_READ_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = k_sample; operand_b = r_buf[int'(idx_i)*int'(len_w) + int'(idx_k)]; end
        2: begin op = DNC_ADD; operand_a = activation; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      HIDDEN_RHO_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = d_sample; operand_b = rho_buf[int'(idx_i)*int'(len_m) + int'(idx_m)]; end
        2: begin op = DNC_ADD; operand_a = activation; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      HIDDEN_XI_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = v_sample; operand_b = xi_buf[idx_s]; end
        2: begin op = DNC_ADD; operand_a = activation; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      HIDDEN_RECURRENT_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = u_sample; operand_b = prev_buf[idx_p]; end
        2: begin op = DNC_ADD; operand_a = activation; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      HIDDEN_STORE_STATE: case (stage)
        0: begin op = DNC_EXP; operand_a = activation; end
        1: begin op = DNC_ADD; operand_a = ONE_DATA; operand_b = term[0]; end
        2: begin op = DNC_DIV; operand_a = select_sign(activation, term[0], ONE_DATA); operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      LSTM_STATE: begin
        op = cell_op;
        operand_a = cell_a;
        operand_b = cell_b;
      end
      OUTPUT_READ_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = p_sample; operand_b = r_buf[int'(idx_i)*int'(len_w) + int'(idx_k)]; end
        2: begin op = DNC_ADD; operand_a = projection; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      OUTPUT_HIDDEN_STATE: case (stage)
        0: begin op = DNC_FETCH; end
        1: begin op = DNC_MUL; operand_a = q_sample; operand_b = h_buf[idx_l]; end
        2: begin op = DNC_ADD; operand_a = projection; operand_b = term[1]; end
        default: op = DNC_IDLE;
      endcase
      default: op = DNC_IDLE;
    endcase
  end

  always @(posedge CLK) begin : ctrl_fsm
    if (RST == 1'b0) begin
      state <= STARTER_STATE;
      READY <= 1'b0;
      W_OUT_L_ENABLE <= 1'b0;
      W_OUT_X_ENABLE <= 1'b0;
      K_OUT_I_ENABLE <= 1'b0;
      K_OUT_L_ENABLE <= 1'b0;
      K_OUT_K_ENABLE <= 1'b0;
      U_OUT_L_ENABLE <= 1'b0;
      U_OUT_P_ENABLE <= 1'b0;
      V_OUT_L_ENABLE <= 1'b0;
      V_OUT_S_ENABLE <= 1'b0;
      D_OUT_I_ENABLE <= 1'b0;
      D_OUT_L_ENABLE <= 1'b0;
      D_OUT_M_ENABLE <= 1'b0;
      B_OUT_ENABLE <= 1'b0;
      X_OUT_ENABLE <= 1'b0;
      P_OUT_I_ENABLE <= 1'b0;
      P_OUT_Y_ENABLE <= 1'b0;
      P_OUT_K_ENABLE <= 1'b0;
      Q_OUT_Y_ENABLE <= 1'b0;
      Q_OUT_L_ENABLE <= 1'b0;
      Y_OUT_ENABLE <= 1'b0;
      Y_OUT <= ZERO_DATA;
      idx_i <= 0;
      idx_k <= 0;
      idx_l <= 0;
      idx_m <= 0;
      idx_p <= 0;
      idx_s <= 0;
      idx_x <= 0;
      idx_y <= 0;
      initialized <= 1'b0;
      address_start <= 1'b0;
      read_count <= 0;
      k_read_pos <= 0;
      beta_read_pos <= 0;
      f_pos <= 0;
      pi_pos <= 0;
      k_write_pos <= 0;
      e_write_pos <= 0;
      v_write_pos <= 0;
      len_x <= 0;
      len_y <= 0;
      len_n <= 0;
      len_w <= 0;
      len_l <= 0;
      len_r <= 0;
      len_m <= 0;
      len_s <= 0;
      count_w <= 0;
      pos_w_1 <= 0;
      count_k <= 0;
      pos_k_1 <= 0;
      pos_k_2 <= 0;
      count_u <= 0;
      pos_u_1 <= 0;
      count_v <= 0;
      pos_v_1 <= 0;
      count_d <= 0;
      pos_d_1 <= 0;
      pos_d_2 <= 0;
      count_b <= 0;
      count_x <= 0;
      count_p <= 0;
      pos_p_1 <= 0;
      pos_p_2 <= 0;
      count_q <= 0;
      pos_q_1 <= 0;
    end else begin
      READY <= 1'b0;
      W_OUT_L_ENABLE <= 1'b0;
      W_OUT_X_ENABLE <= 1'b0;
      K_OUT_I_ENABLE <= 1'b0;
      K_OUT_L_ENABLE <= 1'b0;
      K_OUT_K_ENABLE <= 1'b0;
      U_OUT_L_ENABLE <= 1'b0;
      U_OUT_P_ENABLE <= 1'b0;
      V_OUT_L_ENABLE <= 1'b0;
      V_OUT_S_ENABLE <= 1'b0;
      D_OUT_I_ENABLE <= 1'b0;
      D_OUT_L_ENABLE <= 1'b0;
      D_OUT_M_ENABLE <= 1'b0;
      B_OUT_ENABLE <= 1'b0;
      X_OUT_ENABLE <= 1'b0;
      P_OUT_I_ENABLE <= 1'b0;
      P_OUT_Y_ENABLE <= 1'b0;
      P_OUT_K_ENABLE <= 1'b0;
      Q_OUT_Y_ENABLE <= 1'b0;
      Q_OUT_L_ENABLE <= 1'b0;
      Y_OUT_ENABLE <= 1'b0;
      if (op == DNC_IDLE && (state != LSTM_STATE || cell_ready)) case (state)

        STARTER_STATE: begin
          if (START && (SIZE_X_IN > CONTROL_SIZE'(MAX_DIM) || SIZE_Y_IN > CONTROL_SIZE'(MAX_DIM) ||
                        SIZE_N_IN > CONTROL_SIZE'(MAX_DIM) || SIZE_W_IN > CONTROL_SIZE'(MAX_DIM) ||
                        SIZE_L_IN > CONTROL_SIZE'(MAX_DIM) || SIZE_R_IN > CONTROL_SIZE'(MAX_DIM))) begin
            // Reject oversized frames before narrowing a dimension or changing state.
            READY <= 1'b1;
          end else if (START == 1'b1) begin
            len_x <= SIZE_X_IN[INDEX_BITS-1:0];
            len_y <= SIZE_Y_IN[INDEX_BITS-1:0];
            len_n <= SIZE_N_IN[INDEX_BITS-1:0];
            len_w <= SIZE_W_IN[INDEX_BITS-1:0];
            len_l <= SIZE_L_IN[INDEX_BITS-1:0];
            len_r <= SIZE_R_IN[INDEX_BITS-1:0];
            len_s <= 3*SIZE_W_IN[INDEX_BITS-1:0] + 3;
            len_m <= SIZE_W_IN[INDEX_BITS-1:0] + 5;
            idx_i <= 0;
            idx_k <= 0;
            idx_l <= 0;
            idx_m <= 0;
            idx_p <= 0;
            idx_s <= 0;
            idx_x <= 0;
            idx_y <= 0;
            if (len_x != SIZE_X_IN[INDEX_BITS-1:0] || len_y != SIZE_Y_IN[INDEX_BITS-1:0] || len_n != SIZE_N_IN[INDEX_BITS-1:0] || len_w != SIZE_W_IN[INDEX_BITS-1:0] || len_l != SIZE_L_IN[INDEX_BITS-1:0] || len_r != SIZE_R_IN[INDEX_BITS-1:0]) begin
              initialized <= 1'b0;
            end
            if (SIZE_X_IN == 0 || SIZE_Y_IN == 0 || SIZE_N_IN == 0 || SIZE_W_IN == 0 || SIZE_L_IN == 0 || SIZE_R_IN == 0) begin
              READY <= 1'b1;
            end else begin
              count_w <= 0;
              pos_w_1 <= 0;
              W_OUT_X_ENABLE <= 1'b1;
              W_OUT_L_ENABLE <= 1'b1;
              count_k <= 0;
              pos_k_1 <= 0;
              pos_k_2 <= 0;
              K_OUT_I_ENABLE <= 1'b1;
              K_OUT_L_ENABLE <= 1'b1;
              K_OUT_K_ENABLE <= 1'b1;
              count_u <= 0;
              pos_u_1 <= 0;
              U_OUT_L_ENABLE <= 1'b1;
              U_OUT_P_ENABLE <= 1'b1;
              count_v <= 0;
              pos_v_1 <= 0;
              V_OUT_L_ENABLE <= 1'b1;
              V_OUT_S_ENABLE <= 1'b1;
              count_d <= 0;
              pos_d_1 <= 0;
              pos_d_2 <= 0;
              D_OUT_I_ENABLE <= 1'b1;
              D_OUT_L_ENABLE <= 1'b1;
              D_OUT_M_ENABLE <= 1'b1;
              count_b <= 0;
              B_OUT_ENABLE <= 1'b1;
              count_x <= 0;
              X_OUT_ENABLE <= 1'b1;
              count_p <= 0;
              pos_p_1 <= 0;
              pos_p_2 <= 0;
              P_OUT_I_ENABLE <= 1'b1;
              P_OUT_Y_ENABLE <= 1'b1;
              P_OUT_K_ENABLE <= 1'b1;
              count_q <= 0;
              pos_q_1 <= 0;
              Q_OUT_Y_ENABLE <= 1'b1;
              Q_OUT_L_ENABLE <= 1'b1;
              state <= INPUT_STATE;
            end
          end
        end

        INPUT_STATE: begin
          if (load_w) begin
            count_w <= count_w + 1;
            if (count_w + 1 < len_x*len_l) begin
              if (pos_w_1 + 1 == len_l) begin
                W_OUT_X_ENABLE <= 1'b1;
              end
              W_OUT_L_ENABLE <= 1'b1;
            end
            if (pos_w_1 + 1 == len_l) begin
              pos_w_1 <= 0;
            end else begin
              pos_w_1 <= pos_w_1 + 1;
            end
          end
          if (load_k) begin
            count_k <= count_k + 1;
            if (count_k + 1 < len_r*len_l*len_w) begin
              if (pos_k_1 + 1 == len_l && pos_k_2 + 1 == len_w) begin
                K_OUT_I_ENABLE <= 1'b1;
              end
              if (pos_k_2 + 1 == len_w) begin
                K_OUT_L_ENABLE <= 1'b1;
              end
              K_OUT_K_ENABLE <= 1'b1;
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
          if (load_u) begin
            count_u <= count_u + 1;
            if (count_u + 1 < len_l*len_l) begin
              if (pos_u_1 + 1 == len_l) begin
                U_OUT_L_ENABLE <= 1'b1;
              end
              U_OUT_P_ENABLE <= 1'b1;
            end
            if (pos_u_1 + 1 == len_l) begin
              pos_u_1 <= 0;
            end else begin
              pos_u_1 <= pos_u_1 + 1;
            end
          end
          if (load_v) begin
            count_v <= count_v + 1;
            if (count_v + 1 < len_l*len_s) begin
              if (pos_v_1 + 1 == len_s) begin
                V_OUT_L_ENABLE <= 1'b1;
              end
              V_OUT_S_ENABLE <= 1'b1;
            end
            if (pos_v_1 + 1 == len_s) begin
              pos_v_1 <= 0;
            end else begin
              pos_v_1 <= pos_v_1 + 1;
            end
          end
          if (load_d) begin
            count_d <= count_d + 1;
            if (count_d + 1 < len_r*len_l*len_m) begin
              if (pos_d_1 + 1 == len_l && pos_d_2 + 1 == len_m) begin
                D_OUT_I_ENABLE <= 1'b1;
              end
              if (pos_d_2 + 1 == len_m) begin
                D_OUT_L_ENABLE <= 1'b1;
              end
              D_OUT_M_ENABLE <= 1'b1;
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
          if (count_b < len_l && B_IN_ENABLE == 1'b1) begin
            b_buf[count_b] <= B_IN;
            count_b <= count_b + 1;
            if (count_b + 1 < len_l) begin
              B_OUT_ENABLE <= 1'b1;
            end
          end
          if (count_x < len_x && X_IN_ENABLE == 1'b1) begin
            x_buf[count_x] <= X_IN;
            count_x <= count_x + 1;
            if (count_x + 1 < len_x) begin
              X_OUT_ENABLE <= 1'b1;
            end
          end
          if (load_p) begin
            count_p <= count_p + 1;
            if (count_p + 1 < len_r*len_y*len_w) begin
              if (pos_p_1 + 1 == len_y && pos_p_2 + 1 == len_w) begin
                P_OUT_I_ENABLE <= 1'b1;
              end
              if (pos_p_2 + 1 == len_w) begin
                P_OUT_Y_ENABLE <= 1'b1;
              end
              P_OUT_K_ENABLE <= 1'b1;
            end
            if (pos_p_2 + 1 == len_w) begin
              pos_p_2 <= 0;
              if (pos_p_1 + 1 == len_y) begin
                pos_p_1 <= 0;
              end else begin
                pos_p_1 <= pos_p_1 + 1;
              end
            end else begin
              pos_p_2 <= pos_p_2 + 1;
            end
          end
          if (load_q) begin
            count_q <= count_q + 1;
            if (count_q + 1 < len_y*len_l) begin
              if (pos_q_1 + 1 == len_l) begin
                Q_OUT_Y_ENABLE <= 1'b1;
              end
              Q_OUT_L_ENABLE <= 1'b1;
            end
            if (pos_q_1 + 1 == len_l) begin
              pos_q_1 <= 0;
            end else begin
              pos_q_1 <= pos_q_1 + 1;
            end
          end
          if (count_w == len_x*len_l && count_k == len_r*len_l*len_w && count_u == len_l*len_l && count_v == len_l*len_s && count_d == len_r*len_l*len_m && count_b == len_l && count_x == len_x && count_p == len_r*len_y*len_w && count_q == len_y*len_l) begin
            state <= PREVIOUS_STATE;
          end
        end

        PREVIOUS_STATE: begin
          // Retain the previous hidden state until all neurons have been updated.
          if (initialized == 1'b0) begin
            prev_buf[idx_l] <= ZERO_DATA;
          end else begin
            prev_buf[idx_l] <= h_buf[idx_l];
          end
          if (idx_l + 1 == len_l) begin
            idx_l <= 0;
            state <= XI_START_STATE;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        XI_START_STATE: begin
          acc_xi <= ZERO_DATA;
          state <= XI_SUM_STATE;
        end

        XI_SUM_STATE: begin
          acc_xi <= term[2];
          if (idx_l + 1 == len_l) begin
            idx_l <= 0;
            state <= XI_STORE_STATE;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        XI_STORE_STATE: begin
          xi_buf[idx_s] <= acc_xi;
          if (idx_s + 1 == len_s) begin
            idx_s <= 0;
            state <= RHO_START_STATE;
          end else begin
            idx_s <= idx_s + 1;
            state <= XI_START_STATE;
          end
        end

        RHO_START_STATE: begin
          acc_rho <= ZERO_DATA;
          state <= RHO_SUM_STATE;
        end

        RHO_SUM_STATE: begin
          acc_rho <= term[2];
          if (idx_l + 1 == len_l) begin
            idx_l <= 0;
            state <= RHO_STORE_STATE;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        RHO_STORE_STATE: begin
          rho_buf[int'(idx_i)*int'(len_m) + int'(idx_m)] <= acc_rho;
          if (idx_m + 1 == len_m) begin
            idx_m <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              state <= MODES_START_STATE;
            end else begin
              idx_i <= idx_i + 1;
              state <= RHO_START_STATE;
            end
          end else begin
            idx_m <= idx_m + 1;
            state <= RHO_START_STATE;
          end
        end

        MODES_START_STATE: begin
          // Rho layout per head: three modes, free gate, strength, then key.
          mode_max <= rho_buf[int'(idx_i)*int'(len_m) + 0];
          mode_total <= ZERO_DATA;
          f_buf[idx_i] <= term[2];
          beta_read_buf[idx_i] <= term[5];
          state <= MODES_MAXIMUM_STATE;
        end

        MODES_MAXIMUM_STATE: begin
          if (fp_less(mode_max, rho_buf[int'(idx_i)*int'(len_m) + int'(idx_p)])) begin
            mode_max <= rho_buf[int'(idx_i)*int'(len_m) + int'(idx_p)];
          end
          if (idx_p + 1 == 3) begin
            idx_p <= 0;
            state <= MODES_EXPONENT_STATE;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        MODES_EXPONENT_STATE: begin
          pi_buf[int'(idx_i)*3 + int'(idx_p)] <= term[1];
          if (idx_p + 1 == 3) begin
            idx_p <= 0;
            state <= MODES_SUM_STATE;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        MODES_SUM_STATE: begin
          mode_total <= term[0];
          if (idx_p + 1 == 3) begin
            idx_p <= 0;
            state <= MODES_NORMALIZE_STATE;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        MODES_NORMALIZE_STATE: begin
          pi_buf[int'(idx_i)*3 + int'(idx_p)] <= term[0];
          if (idx_p + 1 == 3) begin
            idx_p <= 0;
            state <= MODES_NEXT_STATE;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        MODES_NEXT_STATE: begin
          if (idx_i + 1 == len_r) begin
            idx_i <= 0;
            state <= READ_KEY_STATE;
          end else begin
            idx_i <= idx_i + 1;
            state <= MODES_START_STATE;
          end
        end

        READ_KEY_STATE: begin
          k_read_buf[int'(idx_i)*int'(len_w) + int'(idx_k)] <= rho_buf[int'(idx_i)*int'(len_m) + int'(idx_k) + 5];
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              state <= WRITE_GATE_STATE;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        WRITE_GATE_STATE: begin
          // Xi layout: write gate, allocation gate, value, erase, strength, key.
          gw_buf <= term[2];
          ga_buf <= term[5];
          beta_write_buf <= term[8];
          state <= WRITE_KEY_STATE;
        end

        WRITE_KEY_STATE: begin
          v_write_buf[idx_k] <= xi_buf[int'(idx_k) + 2];
          e_write_buf[idx_k] <= term[2];
          k_write_buf[idx_k] <= xi_buf[2 * int'(len_w) + int'(idx_k) + 3];
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            state <= ADDRESS_START_STATE;
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        ADDRESS_START_STATE: begin
          address_start <= 1'b1;
          read_count <= 0;
          k_read_pos <= 0;
          beta_read_pos <= 0;
          f_pos <= 0;
          pi_pos <= 0;
          k_write_pos <= 0;
          e_write_pos <= 0;
          v_write_pos <= 0;
          state <= ADDRESS_WAIT_STATE;
        end

        ADDRESS_WAIT_STATE: begin
          address_start <= 1'b0;
          if (address_start == 1'b0) begin
            if (k_read_pos + 1 < len_r*len_w) begin
              k_read_pos <= k_read_pos + 1;
            end
            if (beta_read_pos + 1 < len_r) begin
              beta_read_pos <= beta_read_pos + 1;
            end
            if (f_pos + 1 < len_r) begin
              f_pos <= f_pos + 1;
            end
            if (pi_pos + 1 < len_r*3) begin
              pi_pos <= pi_pos + 1;
            end
            if (k_write_pos + 1 < len_w) begin
              k_write_pos <= k_write_pos + 1;
            end
            if (e_write_pos + 1 < len_w) begin
              e_write_pos <= e_write_pos + 1;
            end
            if (v_write_pos + 1 < len_w) begin
              v_write_pos <= v_write_pos + 1;
            end
          end
          if (read_valid == 1'b1) begin
            r_buf[read_count] <= read_data;
            read_count <= read_count + 1;
          end
          if (address_ready == 1'b1) begin
            initialized <= 1'b1;
            state <= HIDDEN_BIAS_STATE;
          end
        end

        HIDDEN_BIAS_STATE: begin
          // Accumulate one term at a time before applying the activation.
          activation <= b_buf[idx_l];
          state <= HIDDEN_INPUT_STATE;
        end

        HIDDEN_INPUT_STATE: begin
          activation <= term[2];
          if (idx_x + 1 == len_x) begin
            idx_x <= 0;
            state <= HIDDEN_READ_STATE;
          end else begin
            idx_x <= idx_x + 1;
          end
        end

        HIDDEN_READ_STATE: begin
          activation <= term[2];
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              state <= HIDDEN_RHO_STATE;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        HIDDEN_RHO_STATE: begin
          activation <= term[2];
          if (idx_m + 1 == len_m) begin
            idx_m <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              state <= HIDDEN_XI_STATE;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_m <= idx_m + 1;
          end
        end

        HIDDEN_XI_STATE: begin
          activation <= term[2];
          if (idx_s + 1 == len_s) begin
            idx_s <= 0;
            state <= HIDDEN_RECURRENT_STATE;
          end else begin
            idx_s <= idx_s + 1;
          end
        end

        HIDDEN_RECURRENT_STATE: begin
          activation <= term[2];
          if (idx_p + 1 == len_l) begin
            idx_p <= 0;
            state <= HIDDEN_STORE_STATE;
          end else begin
            idx_p <= idx_p + 1;
          end
        end

        HIDDEN_STORE_STATE, LSTM_STATE: begin
          if (USE_LSTM && state == HIDDEN_STORE_STATE) begin
            state <= LSTM_STATE;
          end else begin
            h_buf[idx_l] <= hidden;
            if (idx_l + 1 == len_l) begin
              idx_l <= 0;
              state <= OUTPUT_START_STATE;
            end else begin
              idx_l <= idx_l + 1;
              state <= HIDDEN_BIAS_STATE;
            end
          end
        end

        OUTPUT_START_STATE: begin
          // Project the read vectors and hidden state.
          projection <= ZERO_DATA;
          state <= OUTPUT_READ_STATE;
        end

        OUTPUT_READ_STATE: begin
          projection <= term[2];
          if (idx_k + 1 == len_w) begin
            idx_k <= 0;
            if (idx_i + 1 == len_r) begin
              idx_i <= 0;
              state <= OUTPUT_HIDDEN_STATE;
            end else begin
              idx_i <= idx_i + 1;
            end
          end else begin
            idx_k <= idx_k + 1;
          end
        end

        OUTPUT_HIDDEN_STATE: begin
          projection <= term[2];
          if (idx_l + 1 == len_l) begin
            idx_l <= 0;
            state <= OUTPUT_VALID_STATE;
          end else begin
            idx_l <= idx_l + 1;
          end
        end

        OUTPUT_VALID_STATE: begin
          Y_OUT <= projection;
          Y_OUT_ENABLE <= 1'b1;
          if (idx_y + 1 == len_y) begin
            idx_y <= 0;
            state <= STARTER_STATE;
            READY <= 1'b1;
          end else begin
            idx_y <= idx_y + 1;
            state <= OUTPUT_START_STATE;
          end
        end

        default: state <= STARTER_STATE;
      endcase
    end
  end

endmodule
