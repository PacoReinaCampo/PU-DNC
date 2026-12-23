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
// Sequence the shared-gate LSTM cell updates over the arithmetic operator.
module accelerator_dnc_lstm_cell (
  // Timing, request control and datapath interface.
  input  wire         clk,
  input  wire         rst,
  input  wire         start,
  input  wire  [63:0] activation_in,
  input  wire  [63:0] gate_in,
  input  wire  [63:0] cell_in,
  input  wire         completed,
  input  wire  [63:0] result,
  output logic [ 3:0] op,
  output logic [63:0] a,
  output logic [63:0] b,
  output wire         ready,
  output wire  [63:0] cell_out,
  output wire  [63:0] h_out
);
  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Phases of the arithmetic operation.
  typedef enum logic [3:0] {
    STATE_DOUBLE_ARG,
    STATE_DECAY_ARG,
    STATE_DENOMINATOR,
    STATE_SIGMOID,
    STATE_SCALE,
    STATE_OFFSET,
    STATE_INPUT_GATE,
    STATE_FORGET_GATE,
    STATE_UPDATE_CELL,
    STATE_OUTPUT_GATE,
    STATE_FINISH
  } phase_t;
  // Current arithmetic phase and operand registers.
  phase_t  phase;
  // Track the second traversal of the arithmetic sequence.
  logic    second_pass;
  // Hold the input argument and intermediate operands.
  dnc_word arg;
  dnc_word temp;
  dnc_word decay;
  dnc_word candidate;

  assign ready    = phase == STATE_FINISH;
  assign cell_out = arg;
  assign h_out    = temp;

  // Select operands and arithmetic controls for the current phase.
  always @* begin : p_operands
    op = OPCODE_DNC_IDLE;
    a  = ZERO_DATA;
    b  = ZERO_DATA;
    case (phase)
      STATE_DOUBLE_ARG: begin
        op = OPCODE_DNC_ADD;
        a  = arg;
        b  = arg;
      end
      STATE_DECAY_ARG: begin
        op = OPCODE_DNC_EXP;
        a  = temp;
      end
      STATE_DENOMINATOR: begin
        op = OPCODE_DNC_ADD;
        a  = ONE_DATA;
        b  = decay;
      end
      STATE_SIGMOID: begin
        op = OPCODE_DNC_DIV;
        a  = select_sign(arg, decay, ONE_DATA);
        b  = temp;
      end
      STATE_SCALE: begin
        op = OPCODE_DNC_MUL;
        a  = TWO_DATA;
        b  = temp;
      end
      STATE_OFFSET: begin
        op = OPCODE_DNC_SUB;
        a  = temp;
        b  = ONE_DATA;
      end
      STATE_INPUT_GATE: begin
        op = OPCODE_DNC_MUL;
        a  = gate_in;
        b  = temp;
      end
      STATE_FORGET_GATE: begin
        op = OPCODE_DNC_MUL;
        a  = gate_in;
        b  = cell_in;
      end
      STATE_UPDATE_CELL: begin
        op = OPCODE_DNC_ADD;
        a  = candidate;
        b  = temp;
      end
      STATE_OUTPUT_GATE: begin
        op = OPCODE_DNC_MUL;
        a  = gate_in;
        b  = temp;
      end
      default: op = OPCODE_DNC_IDLE;
    endcase
  end

  // Advance the datapath through the operation phases.
  always @(posedge clk) begin : p_sequencer
    if (!rst || !start) begin
      phase       <= STATE_DOUBLE_ARG;
      second_pass <= 0;
      arg         <= activation_in;
    end else if (completed) begin
      temp <= result;
      case (phase)
        STATE_DOUBLE_ARG:  phase <= STATE_DECAY_ARG;
        STATE_DECAY_ARG: begin
          decay <= result;
          phase <= STATE_DENOMINATOR;
        end
        STATE_DENOMINATOR: phase <= STATE_SIGMOID;
        STATE_SIGMOID:     phase <= STATE_SCALE;
        STATE_SCALE:       phase <= STATE_OFFSET;
        STATE_OFFSET: begin
          if (second_pass) phase <= STATE_OUTPUT_GATE;
          else phase <= STATE_INPUT_GATE;
        end
        STATE_INPUT_GATE: begin
          candidate <= result;
          phase     <= STATE_FORGET_GATE;
        end
        STATE_FORGET_GATE: phase <= STATE_UPDATE_CELL;
        STATE_UPDATE_CELL: begin
          arg         <= result;
          second_pass <= 1;
          phase       <= STATE_DOUBLE_ARG;
        end
        STATE_OUTPUT_GATE: phase <= STATE_FINISH;
        default:           phase <= STATE_DOUBLE_ARG;
      endcase
    end
  end
endmodule : accelerator_dnc_lstm_cell

// Run a complete DNC frame and retain recurrent state between compatible frames.
module accelerator_top #(
  // Data and control widths in bits and controller selection.
  parameter         DATA_SIZE    = 64,
  parameter         CONTROL_SIZE = 4,
  parameter         USE_LSTM     = 1'b0,
  parameter integer STORAGE_BITS = 0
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

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // Recurrent DNC with FNN (default) or shared-weight LSTM controller. M = W+5, S = 3*W+3.
  // W arrives in X,L order. The other streams use the port order, last index fastest.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Zero follows CONTROL_SIZE through 8 bits. Wider control ports default
  // to the bus profile unless storage is explicitly sized.
  localparam integer DEFAULT_INDEX_BITS = CONTROL_SIZE > 8 ? 4 : CONTROL_SIZE;
  localparam integer LIMITED_INDEX_BITS = STORAGE_BITS < CONTROL_SIZE ? STORAGE_BITS : CONTROL_SIZE;
  localparam integer INDEX_BITS = STORAGE_BITS == 0 ? DEFAULT_INDEX_BITS : LIMITED_INDEX_BITS;
  localparam integer MAX_DIM = 2 ** INDEX_BITS - 1;
  generate
    // Elaborate the invalid dimensions path.
    if (STORAGE_BITS < 0 || STORAGE_BITS > 8 || CONTROL_SIZE < 1) begin : gen_invalid_dimensions
      // Check configured buffer dimensions.
      initial begin : p_validate_dimensions
        $fatal(1, "Invalid DNC control or storage width");
      end
    end
  endgenerate
  // State encoding for the controller sequence.
  typedef enum logic [4:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_PREVIOUS,
    STATE_XI_START,
    STATE_XI_SUM,
    STATE_XI_STORE,
    STATE_RHO_START,
    STATE_RHO_SUM,
    STATE_RHO_STORE,
    STATE_MODES_START,
    STATE_MODES_MAXIMUM,
    STATE_MODES_EXPONENT,
    STATE_MODES_SUM,
    STATE_MODES_NORMALIZE,
    STATE_MODES_NEXT,
    STATE_READ_KEY,
    STATE_WRITE_GATE,
    STATE_WRITE_KEY,
    STATE_ADDRESS_START,
    STATE_ADDRESS_WAIT,
    STATE_HIDDEN_BIAS,
    STATE_HIDDEN_INPUT,
    STATE_HIDDEN_READ,
    STATE_HIDDEN_RHO,
    STATE_HIDDEN_XI,
    STATE_HIDDEN_RECURRENT,
    STATE_HIDDEN_STORE,
    STATE_LSTM,
    STATE_OUTPUT_START,
    STATE_OUTPUT_READ,
    STATE_OUTPUT_HIDDEN,
    STATE_OUTPUT_VALID
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                             current_state;
  // Active dimension bounds for local loops.
  logic            [                    $clog2(MAX_DIM+1)-1:0] len_x;
  logic            [                    $clog2(MAX_DIM+1)-1:0] len_y;
  logic            [                    $clog2(MAX_DIM+1)-1:0] len_n;
  logic            [                    $clog2(MAX_DIM+1)-1:0] len_w;
  logic            [                    $clog2(MAX_DIM+1)-1:0] len_l;
  logic            [                    $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [                $clog2((MAX_DIM+5)+1)-1:0] len_m;
  logic            [              $clog2((3*MAX_DIM+3)+1)-1:0] len_s;
  logic            [                    $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [                    $clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [                    $clog2(MAX_DIM+1)-1:0] idx_l;
  logic            [                  $clog2(MAX_DIM+5+1)-1:0] idx_m;
  logic            [                    $clog2(MAX_DIM+1)-1:0] idx_p;
  logic            [                $clog2(3*MAX_DIM+3+1)-1:0] idx_s;
  logic            [                    $clog2(MAX_DIM+1)-1:0] idx_x;
  logic            [                    $clog2(MAX_DIM+1)-1:0] idx_y;
  logic            [            $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_w;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_w_1;
  logic            [    $clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_k;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_k_1;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_k_2;
  logic            [            $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_u;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_u_1;
  logic            [      $clog2(MAX_DIM*(3*MAX_DIM+3)+1)-1:0] count_v;
  logic            [              $clog2((3*MAX_DIM+3)+1)-1:0] pos_v_1;
  logic            [$clog2(MAX_DIM*MAX_DIM*(MAX_DIM+5)+1)-1:0] count_d;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_d_1;
  logic            [                $clog2((MAX_DIM+5)+1)-1:0] pos_d_2;
  logic            [                    $clog2(MAX_DIM+1)-1:0] count_b;
  logic            [                    $clog2(MAX_DIM+1)-1:0] count_x;
  logic            [    $clog2(MAX_DIM*MAX_DIM*MAX_DIM+1)-1:0] count_p;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_p_1;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_p_2;
  logic            [            $clog2(MAX_DIM*MAX_DIM+1)-1:0] count_q;
  logic            [                    $clog2(MAX_DIM+1)-1:0] pos_q_1;

  // Activation and interface accumulators.
  dnc_word                                 activation;
  dnc_word                                 acc_xi;
  dnc_word                                 acc_rho;
  dnc_word                                 mode_max;
  dnc_word                                 mode_total;
  dnc_word                                 gw_buf;
  dnc_word                                 ga_buf;
  dnc_word                                 beta_write_buf;
  dnc_word                                 projection;
  // Track initialization of the local state.
  logic                                    initialized;
  // Buffered w values.
  dnc_word                                 w_buf            [            0:MAX_DIM*MAX_DIM-1];
  dnc_word                                 k_buf            [    0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word                                 u_buf            [            0:MAX_DIM*MAX_DIM-1];
  dnc_word                                 v_buf            [      0:MAX_DIM*(3*MAX_DIM+3)-1];
  dnc_word                                 d_buf            [0:MAX_DIM*MAX_DIM*(MAX_DIM+5)-1];
  dnc_word                                 b_buf            [                    0:MAX_DIM-1];
  dnc_word                                 x_buf            [                    0:MAX_DIM-1];
  dnc_word                                 p_buf            [    0:MAX_DIM*MAX_DIM*MAX_DIM-1];
  dnc_word                                 q_buf            [            0:MAX_DIM*MAX_DIM-1];
  dnc_word                                 h_buf            [                    0:MAX_DIM-1];
  dnc_word                                 prev_buf         [                    0:MAX_DIM-1];
  dnc_word                                 xi_buf           [              0:(3*MAX_DIM+3)-1];
  dnc_word                                 rho_buf          [        0:MAX_DIM*(MAX_DIM+5)-1];
  dnc_word                                 r_buf            [            0:MAX_DIM*MAX_DIM-1];
  dnc_word                                 pi_buf           [                  0:MAX_DIM*3-1];
  dnc_word                                 f_buf            [                    0:MAX_DIM-1];
  dnc_word                                 beta_read_buf    [                    0:MAX_DIM-1];
  dnc_word                                 k_read_buf       [            0:MAX_DIM*MAX_DIM-1];
  dnc_word                                 v_write_buf      [                    0:MAX_DIM-1];
  dnc_word                                 e_write_buf      [                    0:MAX_DIM-1];
  dnc_word                                 k_write_buf      [                    0:MAX_DIM-1];
  // Request an addressing operation and track its completion.
  logic                                    address_start;
  logic                                    address_ready;
  logic                                    read_valid;
  logic                                    address_rst;
  // Retain the word returned by the read path.
  dnc_word                                 read_data;
  // Count the read elements transferred.
  logic    [$clog2(MAX_DIM*MAX_DIM+1)-1:0] read_count;
  logic    [$clog2(MAX_DIM*MAX_DIM+1)-1:0] k_read_pos;
  logic    [        $clog2(MAX_DIM+1)-1:0] beta_read_pos;
  logic    [        $clog2(MAX_DIM+1)-1:0] f_pos;
  logic    [      $clog2(MAX_DIM*3+1)-1:0] pi_pos;
  logic    [        $clog2(MAX_DIM+1)-1:0] k_write_pos;
  logic    [        $clog2(MAX_DIM+1)-1:0] e_write_pos;
  logic    [        $clog2(MAX_DIM+1)-1:0] v_write_pos;
  // Capture the K_READ stream at the transfer boundary.
  dnc_word                                 k_read_sample;
  dnc_word                                 beta_read_sample;
  dnc_word                                 f_sample;
  dnc_word                                 pi_sample;
  dnc_word                                 k_write_sample;
  dnc_word                                 e_write_sample;
  dnc_word                                 v_write_sample;


  // Feed independent memory streams. Hold each final sample until the memory step completes.
  assign k_read_sample    = k_read_buf[k_read_pos];
  assign beta_read_sample = beta_read_buf[beta_read_pos];
  assign f_sample         = f_buf[f_pos];
  assign pi_sample        = pi_buf[pi_pos];
  assign k_write_sample   = k_write_buf[k_write_pos];
  assign e_write_sample   = e_write_buf[e_write_pos];
  assign v_write_sample   = v_write_buf[v_write_pos];
  assign address_rst      = rst && (initialized || current_state == STATE_ADDRESS_WAIT);
  // Connect the memory and addressing paths.
  accelerator_addressing #(
    .DATA_SIZE   (DATA_SIZE),
    .CONTROL_SIZE(INDEX_BITS)
  ) u_memory (
    .clk                 (clk),
    .rst                 (address_rst),
    .start               (address_start),
    .ready               (address_ready),
    .r_out_i_enable      (),
    .r_out_k_enable      (read_valid),
    .r_out               (read_data),
    .size_r_in           (INDEX_BITS'(len_r)),
    .size_n_in           (INDEX_BITS'(len_n)),
    .size_w_in           (INDEX_BITS'(len_w)),
    .beta_write_in       (beta_write_buf),
    .ga_write_in         (ga_buf),
    .gw_write_in         (gw_buf),
    .k_read_in_i_enable  (1'b1),
    .k_read_out_i_enable (),
    .k_read_in_k_enable  (1'b1),
    .k_read_out_k_enable (),
    .k_read_in           (k_read_sample),
    .beta_read_in_enable (1'b1),
    .beta_read_out_enable(),
    .beta_read_in        (beta_read_sample),
    .f_read_in_enable    (1'b1),
    .f_read_out_enable   (),
    .f_read_in           (f_sample),
    .pi_read_in_i_enable (1'b1),
    .pi_read_out_i_enable(),
    .pi_read_in_p_enable (1'b1),
    .pi_read_out_p_enable(),
    .pi_read_in          (pi_sample),
    .k_write_in_k_enable (1'b1),
    .k_write_out_k_enable(),
    .k_write_in          (k_write_sample),
    .e_write_in_k_enable (1'b1),
    .e_write_out_k_enable(),
    .e_write_in          (e_write_sample),
    .v_write_in_k_enable (1'b1),
    .v_write_out_k_enable(),
    .v_write_in          (v_write_sample)
  );

  // Hold the controller indices until all operations in this state retire.
  logic    [ 3:0] op;
  logic    [ 3:0] stage;
  // Inputs to the shared arithmetic unit.
  dnc_word        operand_a;
  dnc_word        operand_b;
  dnc_word        term      [0:8];
  wire     [63:0] result;
  wire            completed;

  // Capture the W stream at the transfer boundary.
  dnc_word w_sample;
  wire     load_w = count_w < len_x * len_l && w_in_l_enable == 1'b1 && (w_in_x_enable == 1'b1 || pos_w_1 != 0);
  dnc_word k_sample;
  wire     load_k;
  assign load_k = count_k < len_r * len_l * len_w && k_in_k_enable == 1'b1 &&
    (k_in_i_enable == 1'b1 || pos_k_1 != 0 || pos_k_2 != 0) && (k_in_l_enable == 1'b1 || pos_k_2 != 0);
  // Capture the U stream at the transfer boundary.
  dnc_word u_sample;
  wire     load_u = count_u < len_l * len_l && u_in_p_enable == 1'b1 && (u_in_l_enable == 1'b1 || pos_u_1 != 0);
  dnc_word v_sample;
  wire     load_v = count_v < len_l * len_s && v_in_s_enable == 1'b1 && (v_in_l_enable == 1'b1 || pos_v_1 != 0);
  dnc_word d_sample;
  wire     load_d;
  assign load_d = count_d < len_r * len_l * len_m && d_in_m_enable == 1'b1 &&
    (d_in_i_enable == 1'b1 || pos_d_1 != 0 || pos_d_2 != 0) && (d_in_l_enable == 1'b1 || pos_d_2 != 0);
  // Capture the P stream at the transfer boundary.
  dnc_word p_sample;
  wire     load_p;
  assign load_p = count_p < len_r * len_y * len_w && p_in_k_enable == 1'b1 &&
    (p_in_i_enable == 1'b1 || pos_p_1 != 0 || pos_p_2 != 0) && (p_in_y_enable == 1'b1 || pos_p_2 != 0);
  // Capture the Q stream at the transfer boundary.
  dnc_word q_sample;
  wire     load_q = count_q < len_y * len_l && q_in_l_enable == 1'b1 && (q_in_y_enable == 1'b1 || pos_q_1 != 0);

  // Separate synchronous weight RAMs. No reset on the storage array.
  // FETCH registers a single read before the corresponding multiply.
  always @(posedge clk) begin : p_ram_w
    if (rst && current_state == STATE_INPUT && load_w) w_buf[count_w] <= w_in;
    if (op == OPCODE_DNC_FETCH && current_state == STATE_HIDDEN_INPUT)
      w_sample <= w_buf[int'(idx_x)*int'(len_l)+int'(idx_l)];
  end

  // Access the K storage array.
  always @(posedge clk) begin : p_ram_k
    if (rst && current_state == STATE_INPUT && load_k) k_buf[count_k] <= k_in;
    if (op == OPCODE_DNC_FETCH && current_state == STATE_HIDDEN_READ)
      k_sample <= k_buf[(int'(idx_i)*int'(len_l)+int'(idx_l))*int'(len_w)+int'(idx_k)];
  end

  // Access the U storage array.
  always @(posedge clk) begin : p_ram_u
    if (rst && current_state == STATE_INPUT && load_u) u_buf[count_u] <= u_in;
    if (op == OPCODE_DNC_FETCH && current_state == STATE_HIDDEN_RECURRENT)
      u_sample <= u_buf[int'(idx_l)*int'(len_l)+int'(idx_p)];
  end

  // Access the V storage array.
  always @(posedge clk) begin : p_ram_v
    if (rst && current_state == STATE_INPUT && load_v) v_buf[count_v] <= v_in;
    if (op == OPCODE_DNC_FETCH && (current_state == STATE_XI_SUM || current_state == STATE_HIDDEN_XI))
      v_sample <= v_buf[int'(idx_l)*int'(len_s)+int'(idx_s)];
  end

  // Access the D storage array.
  always @(posedge clk) begin : p_ram_d
    if (rst && current_state == STATE_INPUT && load_d) d_buf[count_d] <= d_in;
    if (op == OPCODE_DNC_FETCH && (current_state == STATE_RHO_SUM || current_state == STATE_HIDDEN_RHO))
      d_sample <= d_buf[(int'(idx_i)*int'(len_l)+int'(idx_l))*int'(len_m)+int'(idx_m)];
  end

  // Access the P storage array.
  always @(posedge clk) begin : p_ram_p
    if (rst && current_state == STATE_INPUT && load_p) p_buf[count_p] <= p_in;
    if (op == OPCODE_DNC_FETCH && current_state == STATE_OUTPUT_READ)
      p_sample <= p_buf[(int'(idx_i)*int'(len_y)+int'(idx_y))*int'(len_w)+int'(idx_k)];
  end

  // Access the Q storage array.
  always @(posedge clk) begin : p_ram_q
    if (rst && current_state == STATE_INPUT && load_q) q_buf[count_q] <= q_in;
    if (op == OPCODE_DNC_FETCH && current_state == STATE_OUTPUT_HIDDEN)
      q_sample <= q_buf[int'(idx_y)*int'(len_l)+int'(idx_l)];
  end

  // The gate in term[2] stays stable while the cell owns the operator.
  wire [ 3:0] cell_op;
  wire [63:0] cell_a;
  wire [63:0] cell_b;
  wire [63:0] hidden;
  wire        cell_ready;
  generate
    // Elaborate the LSTM path.
    if (USE_LSTM) begin : gen_lstm
      // Buffered cell values.
      dnc_word        cell_buf                             [0:MAX_DIM-1];
      wire     [63:0] next_cell;
      wire            active = current_state == STATE_LSTM;
      // Evaluate the LSTM cell.
      accelerator_dnc_lstm_cell u_cell (
        .clk          (clk),
        .rst          (rst),
        .start        (active),
        .activation_in(activation),
        .gate_in      (term[2]),
        .cell_in      (cell_buf[idx_l]),
        .completed    (completed),
        .result       (result),
        .op           (cell_op),
        .a            (cell_a),
        .b            (cell_b),
        .ready        (cell_ready),
        .cell_out     (next_cell),
        .h_out        (hidden)
      );
      // Update the internal data store.
      always @(posedge clk) begin : p_storage
        if (current_state == STATE_PREVIOUS && !initialized) cell_buf[idx_l] <= ZERO_DATA;
        else if (current_state == STATE_LSTM && cell_ready) cell_buf[idx_l] <= next_cell;
      end
    end else begin : gen_fnn  // Select the feed-forward controller.
      assign cell_op    = OPCODE_DNC_IDLE;
      assign cell_a     = ZERO_DATA;
      assign cell_b     = ZERO_DATA;
      assign cell_ready = 1'b1;
      assign hidden     = term[2];
    end
  endgenerate

  // Share the arithmetic datapath across operation phases.
  accelerator_dnc_operator u_operator (
    .clk  (clk),
    .rst_n(rst),
    .op   (op),
    .a    (operand_a),
    .b    (operand_b),
    .done (completed),
    .value(result)
  );

  // Advance the datapath through the operation phases.
  always @(posedge clk) begin : p_sequencer
    if (!rst || current_state == STATE_LSTM || op == OPCODE_DNC_IDLE) stage <= 0;
    else if (op == OPCODE_DNC_FETCH || completed) begin
      if (completed) term[stage] <= result;
      stage <= stage + 1'b1;
    end
  end

  // Select operands and arithmetic controls for the current phase.
  always @* begin : p_operands
    op        = OPCODE_DNC_IDLE;
    operand_a = ZERO_DATA;
    operand_b = ZERO_DATA;
    case (current_state)
      STATE_XI_SUM:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = v_sample;
          operand_b = prev_buf[idx_l];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = acc_xi;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_RHO_SUM:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = d_sample;
          operand_b = prev_buf[idx_l];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = acc_rho;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_MODES_START:
      case (stage)
        0: begin
          op        = OPCODE_DNC_EXP;
          operand_a = rho_buf[int'(idx_i)*int'(len_m)+3];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_DIV;
          operand_a = select_sign(rho_buf[int'(idx_i)*int'(len_m)+3], term[0], ONE_DATA);
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = select_sign(rho_buf[int'(idx_i)*int'(len_m)+4], ZERO_DATA, rho_buf[int'(idx_i)*int'(len_m)+4]);
        end
        4: begin
          op        = OPCODE_DNC_LOG;
          operand_a = rho_buf[int'(idx_i)*int'(len_m)+4];
        end
        5: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[3];
          operand_b = term[4];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_MODES_EXPONENT:
      case (stage)
        0: begin
          op        = OPCODE_DNC_SUB;
          operand_a = mode_max;
          operand_b = rho_buf[int'(idx_i)*int'(len_m)+int'(idx_p)];
        end
        1: begin
          op        = OPCODE_DNC_EXP;
          operand_a = term[0];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_MODES_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_ADD;
          operand_a = mode_total;
          operand_b = pi_buf[int'(idx_i)*3+int'(idx_p)];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_MODES_NORMALIZE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_DIV;
          operand_a = pi_buf[int'(idx_i)*3+int'(idx_p)];
          operand_b = mode_total;
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_GATE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_EXP;
          operand_a = xi_buf[0];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_DIV;
          operand_a = select_sign(xi_buf[0], term[0], ONE_DATA);
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_EXP;
          operand_a = xi_buf[1];
        end
        4: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = term[3];
        end
        5: begin
          op        = OPCODE_DNC_DIV;
          operand_a = select_sign(xi_buf[1], term[3], ONE_DATA);
          operand_b = term[4];
        end
        6: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = select_sign(xi_buf[2*int'(len_w)+2], ZERO_DATA, xi_buf[2*int'(len_w)+2]);
        end
        7: begin
          op        = OPCODE_DNC_LOG;
          operand_a = xi_buf[2*int'(len_w)+2];
        end
        8: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[6];
          operand_b = term[7];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_KEY:
      case (stage)
        0: begin
          op        = OPCODE_DNC_EXP;
          operand_a = xi_buf[int'(len_w)+int'(idx_k)+2];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_DIV;
          operand_a = select_sign(xi_buf[int'(len_w)+int'(idx_k)+2], term[0], ONE_DATA);
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_HIDDEN_INPUT:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = w_sample;
          operand_b = x_buf[idx_x];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = activation;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_HIDDEN_READ:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = k_sample;
          operand_b = r_buf[int'(idx_i)*int'(len_w)+int'(idx_k)];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = activation;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_HIDDEN_RHO:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = d_sample;
          operand_b = rho_buf[int'(idx_i)*int'(len_m)+int'(idx_m)];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = activation;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_HIDDEN_XI:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = v_sample;
          operand_b = xi_buf[idx_s];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = activation;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_HIDDEN_RECURRENT:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = u_sample;
          operand_b = prev_buf[idx_p];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = activation;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_HIDDEN_STORE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_EXP;
          operand_a = activation;
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = ONE_DATA;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_DIV;
          operand_a = select_sign(activation, term[0], ONE_DATA);
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_LSTM: begin
        op        = cell_op;
        operand_a = cell_a;
        operand_b = cell_b;
      end
      STATE_OUTPUT_READ:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = p_sample;
          operand_b = r_buf[int'(idx_i)*int'(len_w)+int'(idx_k)];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = projection;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_OUTPUT_HIDDEN:
      case (stage)
        0: begin
          op = OPCODE_DNC_FETCH;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = q_sample;
          operand_b = h_buf[idx_l];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = projection;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      default: op = OPCODE_DNC_IDLE;
    endcase
  end

  // Sequence the top datapath and completion handshake.
  always @(posedge clk) begin : p_control
    if (rst == 1'b0) begin
      current_state  <= STATE_STARTER;
      ready          <= 1'b0;
      w_out_l_enable <= 1'b0;
      w_out_x_enable <= 1'b0;
      k_out_i_enable <= 1'b0;
      k_out_l_enable <= 1'b0;
      k_out_k_enable <= 1'b0;
      u_out_l_enable <= 1'b0;
      u_out_p_enable <= 1'b0;
      v_out_l_enable <= 1'b0;
      v_out_s_enable <= 1'b0;
      d_out_i_enable <= 1'b0;
      d_out_l_enable <= 1'b0;
      d_out_m_enable <= 1'b0;
      b_out_enable   <= 1'b0;
      x_out_enable   <= 1'b0;
      p_out_i_enable <= 1'b0;
      p_out_y_enable <= 1'b0;
      p_out_k_enable <= 1'b0;
      q_out_y_enable <= 1'b0;
      q_out_l_enable <= 1'b0;
      y_out_enable   <= 1'b0;
      y_out          <= ZERO_DATA;
      idx_i          <= 0;
      idx_k          <= 0;
      idx_l          <= 0;
      idx_m          <= 0;
      idx_p          <= 0;
      idx_s          <= 0;
      idx_x          <= 0;
      idx_y          <= 0;
      initialized    <= 1'b0;
      address_start  <= 1'b0;
      read_count     <= 0;
      k_read_pos     <= 0;
      beta_read_pos  <= 0;
      f_pos          <= 0;
      pi_pos         <= 0;
      k_write_pos    <= 0;
      e_write_pos    <= 0;
      v_write_pos    <= 0;
      len_x          <= 0;
      len_y          <= 0;
      len_n          <= 0;
      len_w          <= 0;
      len_l          <= 0;
      len_r          <= 0;
      len_m          <= 0;
      len_s          <= 0;
      count_w        <= 0;
      pos_w_1        <= 0;
      count_k        <= 0;
      pos_k_1        <= 0;
      pos_k_2        <= 0;
      count_u        <= 0;
      pos_u_1        <= 0;
      count_v        <= 0;
      pos_v_1        <= 0;
      count_d        <= 0;
      pos_d_1        <= 0;
      pos_d_2        <= 0;
      count_b        <= 0;
      count_x        <= 0;
      count_p        <= 0;
      pos_p_1        <= 0;
      pos_p_2        <= 0;
      count_q        <= 0;
      pos_q_1        <= 0;
    end else begin
      ready          <= 1'b0;
      w_out_l_enable <= 1'b0;
      w_out_x_enable <= 1'b0;
      k_out_i_enable <= 1'b0;
      k_out_l_enable <= 1'b0;
      k_out_k_enable <= 1'b0;
      u_out_l_enable <= 1'b0;
      u_out_p_enable <= 1'b0;
      v_out_l_enable <= 1'b0;
      v_out_s_enable <= 1'b0;
      d_out_i_enable <= 1'b0;
      d_out_l_enable <= 1'b0;
      d_out_m_enable <= 1'b0;
      b_out_enable   <= 1'b0;
      x_out_enable   <= 1'b0;
      p_out_i_enable <= 1'b0;
      p_out_y_enable <= 1'b0;
      p_out_k_enable <= 1'b0;
      q_out_y_enable <= 1'b0;
      q_out_l_enable <= 1'b0;
      y_out_enable   <= 1'b0;
      if (op == OPCODE_DNC_IDLE && (current_state != STATE_LSTM || cell_ready))
        case (current_state)

          STATE_STARTER: begin
            if (start && (size_x_in > CONTROL_SIZE'(MAX_DIM) || size_y_in > CONTROL_SIZE'(MAX_DIM) ||
                          size_n_in > CONTROL_SIZE'(MAX_DIM) || size_w_in > CONTROL_SIZE'(MAX_DIM) ||
                          size_l_in > CONTROL_SIZE'(MAX_DIM) || size_r_in > CONTROL_SIZE'(MAX_DIM))) begin
              // Reject oversized frames before narrowing a dimension or changing state.
              ready <= 1'b1;
            end else if (start == 1'b1) begin
              len_x <= size_x_in[INDEX_BITS-1:0];
              len_y <= size_y_in[INDEX_BITS-1:0];
              len_n <= size_n_in[INDEX_BITS-1:0];
              len_w <= size_w_in[INDEX_BITS-1:0];
              len_l <= size_l_in[INDEX_BITS-1:0];
              len_r <= size_r_in[INDEX_BITS-1:0];
              len_s <= 3 * size_w_in[INDEX_BITS-1:0] + 3;
              len_m <= size_w_in[INDEX_BITS-1:0] + 5;
              idx_i <= 0;
              idx_k <= 0;
              idx_l <= 0;
              idx_m <= 0;
              idx_p <= 0;
              idx_s <= 0;
              idx_x <= 0;
              idx_y <= 0;
              if (len_x != size_x_in[INDEX_BITS-1:0] || len_y != size_y_in[INDEX_BITS-1:0] ||
                  len_n != size_n_in[INDEX_BITS-1:0] || len_w != size_w_in[INDEX_BITS-1:0] ||
                  len_l != size_l_in[INDEX_BITS-1:0] || len_r != size_r_in[INDEX_BITS-1:0]) begin
                initialized <= 1'b0;
              end
              if (size_x_in == 0 || size_y_in == 0 || size_n_in == 0 || size_w_in == 0 || size_l_in == 0 ||
                  size_r_in == 0) begin
                ready <= 1'b1;
              end else begin
                count_w        <= 0;
                pos_w_1        <= 0;
                w_out_x_enable <= 1'b1;
                w_out_l_enable <= 1'b1;
                count_k        <= 0;
                pos_k_1        <= 0;
                pos_k_2        <= 0;
                k_out_i_enable <= 1'b1;
                k_out_l_enable <= 1'b1;
                k_out_k_enable <= 1'b1;
                count_u        <= 0;
                pos_u_1        <= 0;
                u_out_l_enable <= 1'b1;
                u_out_p_enable <= 1'b1;
                count_v        <= 0;
                pos_v_1        <= 0;
                v_out_l_enable <= 1'b1;
                v_out_s_enable <= 1'b1;
                count_d        <= 0;
                pos_d_1        <= 0;
                pos_d_2        <= 0;
                d_out_i_enable <= 1'b1;
                d_out_l_enable <= 1'b1;
                d_out_m_enable <= 1'b1;
                count_b        <= 0;
                b_out_enable   <= 1'b1;
                count_x        <= 0;
                x_out_enable   <= 1'b1;
                count_p        <= 0;
                pos_p_1        <= 0;
                pos_p_2        <= 0;
                p_out_i_enable <= 1'b1;
                p_out_y_enable <= 1'b1;
                p_out_k_enable <= 1'b1;
                count_q        <= 0;
                pos_q_1        <= 0;
                q_out_y_enable <= 1'b1;
                q_out_l_enable <= 1'b1;
                current_state  <= STATE_INPUT;
              end
            end
          end

          STATE_INPUT: begin
            if (load_w) begin
              count_w <= count_w + 1;
              if (count_w + 1 < len_x * len_l) begin
                if (pos_w_1 + 1 == len_l) begin
                  w_out_x_enable <= 1'b1;
                end
                w_out_l_enable <= 1'b1;
              end
              if (pos_w_1 + 1 == len_l) begin
                pos_w_1 <= 0;
              end else begin
                pos_w_1 <= pos_w_1 + 1;
              end
            end
            if (load_k) begin
              count_k <= count_k + 1;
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
            if (load_u) begin
              count_u <= count_u + 1;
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
            if (load_v) begin
              count_v <= count_v + 1;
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
            if (load_d) begin
              count_d <= count_d + 1;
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
            if (load_p) begin
              count_p <= count_p + 1;
              if (count_p + 1 < len_r * len_y * len_w) begin
                if (pos_p_1 + 1 == len_y && pos_p_2 + 1 == len_w) begin
                  p_out_i_enable <= 1'b1;
                end
                if (pos_p_2 + 1 == len_w) begin
                  p_out_y_enable <= 1'b1;
                end
                p_out_k_enable <= 1'b1;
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
              if (count_q + 1 < len_y * len_l) begin
                if (pos_q_1 + 1 == len_l) begin
                  q_out_y_enable <= 1'b1;
                end
                q_out_l_enable <= 1'b1;
              end
              if (pos_q_1 + 1 == len_l) begin
                pos_q_1 <= 0;
              end else begin
                pos_q_1 <= pos_q_1 + 1;
              end
            end
            if (count_w == len_x * len_l && count_k == len_r * len_l * len_w && count_u == len_l * len_l &&
                count_v == len_l * len_s && count_d == len_r * len_l * len_m && count_b == len_l && count_x == len_x &&
                count_p == len_r * len_y * len_w && count_q == len_y * len_l) begin
              current_state <= STATE_PREVIOUS;
            end
          end

          STATE_PREVIOUS: begin
            // Retain the previous hidden state until all neurons have been updated.
            if (initialized == 1'b0) begin
              prev_buf[idx_l] <= ZERO_DATA;
            end else begin
              prev_buf[idx_l] <= h_buf[idx_l];
            end
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_XI_START;
            end else begin
              idx_l <= idx_l + 1;
            end
          end

          STATE_XI_START: begin
            acc_xi        <= ZERO_DATA;
            current_state <= STATE_XI_SUM;
          end

          STATE_XI_SUM: begin
            acc_xi <= term[2];
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_XI_STORE;
            end else begin
              idx_l <= idx_l + 1;
            end
          end

          STATE_XI_STORE: begin
            xi_buf[idx_s] <= acc_xi;
            if (idx_s + 1 == len_s) begin
              idx_s         <= 0;
              current_state <= STATE_RHO_START;
            end else begin
              idx_s         <= idx_s + 1;
              current_state <= STATE_XI_START;
            end
          end

          STATE_RHO_START: begin
            acc_rho       <= ZERO_DATA;
            current_state <= STATE_RHO_SUM;
          end

          STATE_RHO_SUM: begin
            acc_rho <= term[2];
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_RHO_STORE;
            end else begin
              idx_l <= idx_l + 1;
            end
          end

          STATE_RHO_STORE: begin
            rho_buf[int'(idx_i)*int'(len_m)+int'(idx_m)] <= acc_rho;
            if (idx_m + 1 == len_m) begin
              idx_m <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_MODES_START;
              end else begin
                idx_i         <= idx_i + 1;
                current_state <= STATE_RHO_START;
              end
            end else begin
              idx_m         <= idx_m + 1;
              current_state <= STATE_RHO_START;
            end
          end

          STATE_MODES_START: begin
            // Rho layout per head: three modes, free gate, strength, then key.
            mode_max             <= rho_buf[int'(idx_i)*int'(len_m)+0];
            mode_total           <= ZERO_DATA;
            f_buf[idx_i]         <= term[2];
            beta_read_buf[idx_i] <= term[5];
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
            pi_buf[int'(idx_i)*3+int'(idx_p)] <= term[1];
            if (idx_p + 1 == 3) begin
              idx_p         <= 0;
              current_state <= STATE_MODES_SUM;
            end else begin
              idx_p <= idx_p + 1;
            end
          end

          STATE_MODES_SUM: begin
            mode_total <= term[0];
            if (idx_p + 1 == 3) begin
              idx_p         <= 0;
              current_state <= STATE_MODES_NORMALIZE;
            end else begin
              idx_p <= idx_p + 1;
            end
          end

          STATE_MODES_NORMALIZE: begin
            pi_buf[int'(idx_i)*3+int'(idx_p)] <= term[0];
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
                current_state <= STATE_WRITE_GATE;
              end else begin
                idx_i <= idx_i + 1;
              end
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_WRITE_GATE: begin
            // Xi layout: write gate, allocation gate, value, erase, strength, key.
            gw_buf         <= term[2];
            ga_buf         <= term[5];
            beta_write_buf <= term[8];
            current_state  <= STATE_WRITE_KEY;
          end

          STATE_WRITE_KEY: begin
            v_write_buf[idx_k] <= xi_buf[int'(idx_k)+2];
            e_write_buf[idx_k] <= term[2];
            k_write_buf[idx_k] <= xi_buf[2*int'(len_w)+int'(idx_k)+3];
            if (idx_k + 1 == len_w) begin
              idx_k         <= 0;
              current_state <= STATE_ADDRESS_START;
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_ADDRESS_START: begin
            address_start <= 1'b1;
            read_count    <= 0;
            k_read_pos    <= 0;
            beta_read_pos <= 0;
            f_pos         <= 0;
            pi_pos        <= 0;
            k_write_pos   <= 0;
            e_write_pos   <= 0;
            v_write_pos   <= 0;
            current_state <= STATE_ADDRESS_WAIT;
          end

          STATE_ADDRESS_WAIT: begin
            address_start <= 1'b0;
            if (address_start == 1'b0) begin
              if (k_read_pos + 1 < len_r * len_w) begin
                k_read_pos <= k_read_pos + 1;
              end
              if (beta_read_pos + 1 < len_r) begin
                beta_read_pos <= beta_read_pos + 1;
              end
              if (f_pos + 1 < len_r) begin
                f_pos <= f_pos + 1;
              end
              if (pi_pos + 1 < len_r * 3) begin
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
              read_count        <= read_count + 1;
            end
            if (address_ready == 1'b1) begin
              initialized   <= 1'b1;
              current_state <= STATE_HIDDEN_BIAS;
            end
          end

          STATE_HIDDEN_BIAS: begin
            // Accumulate one term at a time before applying the activation.
            activation    <= b_buf[idx_l];
            current_state <= STATE_HIDDEN_INPUT;
          end

          STATE_HIDDEN_INPUT: begin
            activation <= term[2];
            if (idx_x + 1 == len_x) begin
              idx_x         <= 0;
              current_state <= STATE_HIDDEN_READ;
            end else begin
              idx_x <= idx_x + 1;
            end
          end

          STATE_HIDDEN_READ: begin
            activation <= term[2];
            if (idx_k + 1 == len_w) begin
              idx_k <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_HIDDEN_RHO;
              end else begin
                idx_i <= idx_i + 1;
              end
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_HIDDEN_RHO: begin
            activation <= term[2];
            if (idx_m + 1 == len_m) begin
              idx_m <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_HIDDEN_XI;
              end else begin
                idx_i <= idx_i + 1;
              end
            end else begin
              idx_m <= idx_m + 1;
            end
          end

          STATE_HIDDEN_XI: begin
            activation <= term[2];
            if (idx_s + 1 == len_s) begin
              idx_s         <= 0;
              current_state <= STATE_HIDDEN_RECURRENT;
            end else begin
              idx_s <= idx_s + 1;
            end
          end

          STATE_HIDDEN_RECURRENT: begin
            activation <= term[2];
            if (idx_p + 1 == len_l) begin
              idx_p         <= 0;
              current_state <= STATE_HIDDEN_STORE;
            end else begin
              idx_p <= idx_p + 1;
            end
          end

          STATE_HIDDEN_STORE, STATE_LSTM: begin
            if (USE_LSTM && current_state == STATE_HIDDEN_STORE) begin
              current_state <= STATE_LSTM;
            end else begin
              h_buf[idx_l] <= hidden;
              if (idx_l + 1 == len_l) begin
                idx_l         <= 0;
                current_state <= STATE_OUTPUT_START;
              end else begin
                idx_l         <= idx_l + 1;
                current_state <= STATE_HIDDEN_BIAS;
              end
            end
          end

          STATE_OUTPUT_START: begin
            // Project the read vectors and hidden state.
            projection    <= ZERO_DATA;
            current_state <= STATE_OUTPUT_READ;
          end

          STATE_OUTPUT_READ: begin
            projection <= term[2];
            if (idx_k + 1 == len_w) begin
              idx_k <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_OUTPUT_HIDDEN;
              end else begin
                idx_i <= idx_i + 1;
              end
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_OUTPUT_HIDDEN: begin
            projection <= term[2];
            if (idx_l + 1 == len_l) begin
              idx_l         <= 0;
              current_state <= STATE_OUTPUT_VALID;
            end else begin
              idx_l <= idx_l + 1;
            end
          end

          STATE_OUTPUT_VALID: begin
            y_out        <= projection;
            y_out_enable <= 1'b1;
            if (idx_y + 1 == len_y) begin
              idx_y         <= 0;
              current_state <= STATE_STARTER;
              ready         <= 1'b1;
            end else begin
              idx_y         <= idx_y + 1;
              current_state <= STATE_OUTPUT_START;
            end
          end

          default: current_state <= STATE_STARTER;
        endcase
    end
  end

endmodule : accelerator_top
