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

// One binary64 operator per controller. The caller holds op and operands until
// done. Division and square root emit one bit per cycle. The gate rotations
// follow the same Q10.54 table and rounding rules as the reference functions.
// Execute one binary64 operation per request and signal completion to the controller.
module accelerator_dnc_operator (
  // Timing, request control and datapath interface.
  input  wire         clk,
  input  wire         rst_n,
  input  wire  [ 3:0] op,
  input  wire  [63:0] a,
  input  wire  [63:0] b,
  output logic        done,
  output logic [63:0] value
);
  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Phases of the arithmetic operation.
  typedef enum logic [3:0] {
    STATE_IDLE,
    STATE_ADD,
    STATE_MULTIPLY,
    STATE_DIVIDE,
    STATE_ROOT,
    STATE_COARSE,
    STATE_DECAY,
    STATE_LOGARITHM,
    STATE_NORMALIZE
  } phase_t;
  // Current arithmetic phase and operand registers.
  phase_t             phase;
  dnc_word            lhs;
  dnc_word            rhs;
  dnc_word            residue;
  dnc_word            term;
  dnc_word            divisor;
  // Radicand and partial square root.
  logic        [53:0] radicand;
  logic        [ 5:0] digit;
  logic               second;
  logic               negative;
  logic signed [12:0] power;

  // Execute the selected arithmetic operation.
  always @(posedge clk) begin : p_execute
    // Trial value and remainder for the next iteration.
    dnc_word trial;
    dnc_word remainder;
    dnc_word next_term;
    dnc_word delta;
    done <= 0;
    if (!rst_n) begin
      phase <= STATE_IDLE;
    end else if (!done) begin
      case (phase)
        STATE_IDLE: begin
          lhs <= a;
          rhs <= op == OPCODE_DNC_SUB ? {~b[63], b[62:0]} : b;
          case (op)
            OPCODE_DNC_ADD, OPCODE_DNC_SUB: phase <= STATE_ADD;
            OPCODE_DNC_MUL:                 phase <= STATE_MULTIPLY;
            OPCODE_DNC_DIV, OPCODE_DNC_SQRT: begin
              digit <= 55;
              term  <= 0;
              if (exponent(a) == 0 || (op == OPCODE_DNC_DIV ? exponent(b) == 0 : a[63])) begin
                value <= ZERO_DATA;
                done  <= 1;
              end else if (op == OPCODE_DNC_DIV) begin
                negative <= a[63] ^ b[63];
                power    <= 13'(exponent(a) - exponent(b) + 1023);
                residue  <= {11'b0, fraction(a)};
                divisor  <= {11'b0, fraction(b)};
                phase    <= STATE_DIVIDE;
              end else begin
                negative <= 0;
                power    <= 13'((exponent(a) + 1023) / 2);
                residue  <= 0;
                radicand <= a[52] ? {1'b0, fraction(a)} : {fraction(a), 1'b0};
                phase    <= STATE_ROOT;
              end
            end
            OPCODE_DNC_EXP, OPCODE_DNC_LOG: begin
              negative <= 0;
              power    <= 1024;
              digit    <= 6;
              second   <= 0;
              residue  <= exponent(a) >= 1029 ? 0 : {4'b0, fraction(a), 7'b0} >> (1028 - exponent(a));
              term     <= exponent(a) >= 1029 ? 0 : UNIT_Q;
              phase    <= STATE_COARSE;
            end
            default:                        phase <= STATE_IDLE;
          endcase
        end
        STATE_ADD: begin
          value <= fp_add(lhs, rhs);
          done  <= 1;
          phase <= STATE_IDLE;
        end
        STATE_MULTIPLY: begin
          value <= fp_mul(lhs, rhs);
          done  <= 1;
          phase <= STATE_IDLE;
        end
        STATE_DIVIDE, STATE_ROOT: begin
          remainder = phase == STATE_ROOT ? {residue[61:0], radicand[53:52]} : residue;
          trial     = phase == STATE_ROOT ? (term << 2) | 1 : divisor;
          next_term = term << 1;
          if (remainder >= trial) begin
            remainder    = remainder - trial;
            next_term[0] = 1;
          end
          if (phase == STATE_DIVIDE) remainder = remainder << 1;
          residue  <= remainder;
          radicand <= radicand << 2;
          if (digit == 0) begin
            if (remainder != 0) next_term[0] = 1;
            phase <= STATE_NORMALIZE;
          end else digit <= digit - 1'b1;
          term <= next_term;
        end
        STATE_COARSE: begin
          delta = step_q(1) << digit;
          if (residue >= delta) begin
            residue <= residue - delta;
            term    <= term >> (1 << digit);
          end
          if (digit == 0) begin
            digit <= 2;
            phase <= STATE_DECAY;
          end else digit <= digit - 1'b1;
        end
        STATE_DECAY, STATE_LOGARITHM: begin
          next_term = term;
          delta     = step_q(int'(digit));
          if (phase == STATE_DECAY) begin
            if (residue >= delta) begin
              residue <= residue - delta;
              next_term = term - (term >> digit);
            end
          end else begin
            trial = residue - (residue >> digit);
            if (trial >= UNIT_Q) begin
              residue <= trial;
              next_term = term + delta;
            end
          end
          second <= !second;
          if (second && digit == 54) begin
            if (phase == STATE_DECAY && op == OPCODE_DNC_LOG) begin
              residue <= UNIT_Q + next_term;
              next_term = 0;
              digit <= 1;
              phase <= STATE_LOGARITHM;
            end else phase <= STATE_NORMALIZE;
          end else if (second) digit <= digit + 1'b1;
          term <= next_term;
        end
        STATE_NORMALIZE: begin
          value <= pack_word(negative, int'(power), term);
          done  <= 1;
          phase <= STATE_IDLE;
        end
        default: phase <= STATE_IDLE;
      endcase
    end
  end
endmodule : accelerator_dnc_operator

// Update DNC memory, link and weighting state from the read and write head streams.
module accelerator_addressing #(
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
  input  wire  k_read_in_i_enable,
  input  wire  k_read_in_k_enable,
  output logic k_read_out_i_enable,
  output logic k_read_out_k_enable,
  input  wire  beta_read_in_enable,
  output logic beta_read_out_enable,
  input  wire  f_read_in_enable,
  output logic f_read_out_enable,
  input  wire  pi_read_in_i_enable,
  input  wire  pi_read_in_p_enable,
  output logic pi_read_out_i_enable,
  output logic pi_read_out_p_enable,
  input  wire  k_write_in_k_enable,
  input  wire  e_write_in_k_enable,
  input  wire  v_write_in_k_enable,
  output logic k_write_out_k_enable,
  output logic e_write_out_k_enable,
  output logic v_write_out_k_enable,
  output logic r_out_i_enable,
  output logic r_out_k_enable,

  // Active dimension limits for the streamed operands.
  input  wire  [CONTROL_SIZE-1:0] size_r_in,
  input  wire  [CONTROL_SIZE-1:0] size_n_in,
  input  wire  [CONTROL_SIZE-1:0] size_w_in,
  input  wire  [   DATA_SIZE-1:0] k_read_in,
  input  wire  [   DATA_SIZE-1:0] beta_read_in,
  input  wire  [   DATA_SIZE-1:0] f_read_in,
  input  wire  [   DATA_SIZE-1:0] pi_read_in,
  input  wire  [   DATA_SIZE-1:0] k_write_in,
  input  wire  [   DATA_SIZE-1:0] beta_write_in,
  input  wire  [   DATA_SIZE-1:0] e_write_in,
  input  wire  [   DATA_SIZE-1:0] v_write_in,
  input  wire  [   DATA_SIZE-1:0] ga_write_in,
  input  wire  [   DATA_SIZE-1:0] gw_write_in,
  output logic [   DATA_SIZE-1:0] r_out
);

  import accelerator_arithmetic_verilog_pkg::*;
  import accelerator_core_verilog_pkg::*;

  // Functionality

  // One recurrent memory step per START. Reset or a dimension change clears the history.
  // Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  // Types

  // Upper bound on the local dimension.
  localparam integer MAX_DIM = 2 ** CONTROL_SIZE - 1;
  // State encoding for the controller sequence.
  typedef enum logic [5:0] {
    STATE_STARTER,
    STATE_INPUT,
    STATE_INIT_MEMORY,
    STATE_INIT_LINKS,
    STATE_INIT_USAGE,
    STATE_INIT_READ,
    STATE_USAGE_START,
    STATE_USAGE_RETAIN,
    STATE_USAGE_UPDATE,
    STATE_ALLOCATION_START,
    STATE_ALLOCATION_PRODUCT,
    STATE_ALLOCATION_STORE,
    STATE_WRITE_START,
    STATE_WRITE_COSINE,
    STATE_WRITE_STORE,
    STATE_WRITE_FIRST,
    STATE_WRITE_MAXIMUM,
    STATE_WRITE_EXPONENT,
    STATE_WRITE_SUM,
    STATE_WRITE_DIVIDE,
    STATE_WRITE_WEIGHT,
    STATE_WRITE_MEMORY,
    STATE_LINKS,
    STATE_CLEAR,
    STATE_SUM,
    STATE_PRECEDENCE,
    STATE_FORWARD_START,
    STATE_FORWARD_SUM,
    STATE_FORWARD_STORE,
    STATE_BACKWARD_START,
    STATE_BACKWARD_SUM,
    STATE_BACKWARD_STORE,
    STATE_READ_START,
    STATE_READ_COSINE,
    STATE_READ_STORE,
    STATE_READ_SOFTMAX_FIRST,
    STATE_READ_SOFTMAX_MAXIMUM,
    STATE_READ_SOFTMAX_EXPONENT,
    STATE_READ_SOFTMAX_SUM,
    STATE_READ_SOFTMAX_DIVIDE,
    STATE_READ_SOFTMAX_NEXT,
    STATE_READ_WEIGHT,
    STATE_COMMIT,
    STATE_READOUT_START,
    STATE_READOUT_SUM,
    STATE_READOUT_STORE
  } controller_fsm_t;

  // Signals

  // Controller state and working registers.
  controller_fsm_t                                 current_state;
  // Active dimension bounds for local loops.
  logic            [        $clog2(MAX_DIM+1)-1:0] len_r;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_n;
  logic            [        $clog2(MAX_DIM+1)-1:0] len_w;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_g;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_i;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_j;
  logic            [        $clog2(MAX_DIM+1)-1:0] idx_k;
  logic            [$clog2(MAX_DIM*MAX_DIM+1)-1:0] count_k_read;
  logic            [        $clog2(MAX_DIM+1)-1:0] pos_k_read_1;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_beta_read;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_f_read;
  logic            [      $clog2(MAX_DIM*3+1)-1:0] count_pi_read;
  logic            [              $clog2(3+1)-1:0] pos_pi_read_1;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_k_write;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_e_write;
  logic            [        $clog2(MAX_DIM+1)-1:0] count_v_write;

  // Buffered beta write values.
  dnc_word beta_write_buf;
  dnc_word ga_write_buf;
  dnc_word gw_write_buf;
  dnc_word retention;
  dnc_word product_int;
  dnc_word write_dot;
  dnc_word write_square;
  dnc_word write_norm;
  dnc_word write_max;
  dnc_word write_total;
  dnc_word acc_forward;
  dnc_word acc_backward;
  dnc_word read_dot;
  dnc_word read_square;
  dnc_word read_norm;
  dnc_word read_max;
  dnc_word read_total;
  dnc_word acc_readout;
  // Track initialization of the local state.
  logic    initialized;
  // Buffered k read values.
  dnc_word k_read_buf       [0:MAX_DIM*MAX_DIM-1];
  dnc_word beta_read_buf    [        0:MAX_DIM-1];
  dnc_word f_read_buf       [        0:MAX_DIM-1];
  dnc_word pi_read_buf      [      0:MAX_DIM*3-1];
  dnc_word k_write_buf      [        0:MAX_DIM-1];
  dnc_word e_write_buf      [        0:MAX_DIM-1];
  dnc_word v_write_buf      [        0:MAX_DIM-1];
  dnc_word memory_buf       [0:MAX_DIM*MAX_DIM-1];
  dnc_word link_buf         [0:MAX_DIM*MAX_DIM-1];
  dnc_word precedence_buf   [        0:MAX_DIM-1];
  dnc_word u_buf            [        0:MAX_DIM-1];
  dnc_word write_buf        [        0:MAX_DIM-1];
  dnc_word read_buf         [0:MAX_DIM*MAX_DIM-1];
  dnc_word write_content_buf[        0:MAX_DIM-1];
  dnc_word read_content_buf [0:MAX_DIM*MAX_DIM-1];
  dnc_word forward_buf      [0:MAX_DIM*MAX_DIM-1];
  dnc_word backward_buf     [0:MAX_DIM*MAX_DIM-1];
  dnc_word alloc_buf        [        0:MAX_DIM-1];
  dnc_word write_score      [        0:MAX_DIM-1];
  dnc_word read_score       [0:MAX_DIM*MAX_DIM-1];


  // Hold the controller indices until all operations in this state retire.
  logic    [ 3:0] op;
  logic    [ 2:0] stage;
  // Inputs to the shared arithmetic unit.
  dnc_word        operand_a;
  dnc_word        operand_b;
  dnc_word        term      [0:5];
  wire     [63:0] result;
  wire            completed;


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
    if (!rst || op == OPCODE_DNC_IDLE) stage <= 0;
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
      STATE_USAGE_RETAIN:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = f_read_buf[idx_i];
          operand_b = read_buf[int'(idx_i)*int'(len_n)+int'(idx_j)];
        end
        1: begin
          op        = OPCODE_DNC_SUB;
          operand_a = ONE_DATA;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_MUL;
          operand_a = retention;
          operand_b = term[1];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_USAGE_UPDATE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_ADD;
          operand_a = u_buf[idx_j];
          operand_b = write_buf[idx_j];
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = u_buf[idx_j];
          operand_b = write_buf[idx_j];
        end
        2: begin
          op        = OPCODE_DNC_SUB;
          operand_a = term[0];
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_MUL;
          operand_a = term[2];
          operand_b = retention;
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_ALLOCATION_PRODUCT:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = product_int;
          operand_b = u_buf[idx_k];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_ALLOCATION_STORE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_SUB;
          operand_a = ONE_DATA;
          operand_b = u_buf[idx_j];
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = term[0];
          operand_b = product_int;
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_COSINE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = k_write_buf[idx_k];
          operand_b = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = write_dot;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_MUL;
          operand_a = k_write_buf[idx_k];
          operand_b = k_write_buf[idx_k];
        end
        3: begin
          op        = OPCODE_DNC_ADD;
          operand_a = write_square;
          operand_b = term[2];
        end
        4: begin
          op        = OPCODE_DNC_MUL;
          operand_a = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
          operand_b = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
        end
        5: begin
          op        = OPCODE_DNC_ADD;
          operand_a = write_norm;
          operand_b = term[4];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_STORE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = write_square;
          operand_b = write_norm;
        end
        1: begin
          op        = OPCODE_DNC_SQRT;
          operand_a = term[0];
        end
        2: begin
          op        = OPCODE_DNC_DIV;
          operand_a = write_dot;
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_MUL;
          operand_a = beta_write_buf;
          operand_b = term[2];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_EXPONENT:
      case (stage)
        0: begin
          op        = OPCODE_DNC_SUB;
          operand_a = write_max;
          operand_b = write_score[idx_j];
        end
        1: begin
          op        = OPCODE_DNC_EXP;
          operand_a = term[0];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_ADD;
          operand_a = write_total;
          operand_b = write_score[idx_j];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_DIVIDE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_DIV;
          operand_a = write_score[idx_j];
          operand_b = write_total;
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_WEIGHT:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = ga_write_buf;
          operand_b = alloc_buf[idx_j];
        end
        1: begin
          op        = OPCODE_DNC_SUB;
          operand_a = ONE_DATA;
          operand_b = ga_write_buf;
        end
        2: begin
          op        = OPCODE_DNC_MUL;
          operand_a = term[1];
          operand_b = write_content_buf[idx_j];
        end
        3: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[0];
          operand_b = term[2];
        end
        4: begin
          op        = OPCODE_DNC_MUL;
          operand_a = gw_write_buf;
          operand_b = term[3];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_WRITE_MEMORY:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = write_buf[idx_j];
          operand_b = e_write_buf[idx_k];
        end
        1: begin
          op        = OPCODE_DNC_SUB;
          operand_a = ONE_DATA;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_MUL;
          operand_a = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_MUL;
          operand_a = write_buf[idx_j];
          operand_b = v_write_buf[idx_k];
        end
        4: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[2];
          operand_b = term[3];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_LINKS:
      case (stage)
        0: begin
          op        = OPCODE_DNC_SUB;
          operand_a = ONE_DATA;
          operand_b = write_buf[idx_g];
        end
        1: begin
          op        = OPCODE_DNC_SUB;
          operand_a = term[0];
          operand_b = write_buf[idx_j];
        end
        2: begin
          op        = OPCODE_DNC_MUL;
          operand_a = term[1];
          operand_b = link_buf[int'(idx_g)*int'(len_n)+int'(idx_j)];
        end
        3: begin
          op        = OPCODE_DNC_MUL;
          operand_a = write_buf[idx_g];
          operand_b = precedence_buf[idx_j];
        end
        4: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[2];
          operand_b = term[3];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_ADD;
          operand_a = write_total;
          operand_b = write_buf[idx_j];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_PRECEDENCE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_SUB;
          operand_a = ONE_DATA;
          operand_b = write_total;
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = term[0];
          operand_b = precedence_buf[idx_j];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[1];
          operand_b = write_buf[idx_j];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_FORWARD_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = link_buf[int'(idx_j)*int'(len_n)+int'(idx_g)];
          operand_b = read_buf[int'(idx_i)*int'(len_n)+int'(idx_g)];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = acc_forward;
          operand_b = term[0];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_BACKWARD_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = link_buf[int'(idx_g)*int'(len_n)+int'(idx_j)];
          operand_b = read_buf[int'(idx_i)*int'(len_n)+int'(idx_g)];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = acc_backward;
          operand_b = term[0];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READ_COSINE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = k_read_buf[int'(idx_i)*int'(len_w)+int'(idx_k)];
          operand_b = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = read_dot;
          operand_b = term[0];
        end
        2: begin
          op        = OPCODE_DNC_MUL;
          operand_a = k_read_buf[int'(idx_i)*int'(len_w)+int'(idx_k)];
          operand_b = k_read_buf[int'(idx_i)*int'(len_w)+int'(idx_k)];
        end
        3: begin
          op        = OPCODE_DNC_ADD;
          operand_a = read_square;
          operand_b = term[2];
        end
        4: begin
          op        = OPCODE_DNC_MUL;
          operand_a = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
          operand_b = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
        end
        5: begin
          op        = OPCODE_DNC_ADD;
          operand_a = read_norm;
          operand_b = term[4];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READ_STORE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = read_square;
          operand_b = read_norm;
        end
        1: begin
          op        = OPCODE_DNC_SQRT;
          operand_a = term[0];
        end
        2: begin
          op        = OPCODE_DNC_DIV;
          operand_a = read_dot;
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_MUL;
          operand_a = beta_read_buf[idx_i];
          operand_b = term[2];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READ_SOFTMAX_EXPONENT:
      case (stage)
        0: begin
          op        = OPCODE_DNC_SUB;
          operand_a = read_max;
          operand_b = read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))];
        end
        1: begin
          op        = OPCODE_DNC_EXP;
          operand_a = term[0];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READ_SOFTMAX_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_ADD;
          operand_a = read_total;
          operand_b = read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READ_SOFTMAX_DIVIDE:
      case (stage)
        0: begin
          op        = OPCODE_DNC_DIV;
          operand_a = read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))];
          operand_b = read_total;
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READ_WEIGHT:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = pi_read_buf[int'(idx_i)*3+0];
          operand_b = backward_buf[int'(idx_i)*int'(len_n)+int'(idx_j)];
        end
        1: begin
          op        = OPCODE_DNC_MUL;
          operand_a = pi_read_buf[int'(idx_i)*3+1];
          operand_b = read_content_buf[int'(idx_i)*int'(len_n)+int'(idx_j)];
        end
        2: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[0];
          operand_b = term[1];
        end
        3: begin
          op        = OPCODE_DNC_MUL;
          operand_a = pi_read_buf[int'(idx_i)*3+2];
          operand_b = forward_buf[int'(idx_i)*int'(len_n)+int'(idx_j)];
        end
        4: begin
          op        = OPCODE_DNC_ADD;
          operand_a = term[2];
          operand_b = term[3];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      STATE_READOUT_SUM:
      case (stage)
        0: begin
          op        = OPCODE_DNC_MUL;
          operand_a = read_buf[int'(idx_i)*int'(len_n)+int'(idx_j)];
          operand_b = memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)];
        end
        1: begin
          op        = OPCODE_DNC_ADD;
          operand_a = acc_readout;
          operand_b = term[0];
        end
        default: op = OPCODE_DNC_IDLE;
      endcase
      default: op = OPCODE_DNC_IDLE;
    endcase
  end

  // Sequence the addressing datapath and completion handshake.
  always @(posedge clk) begin : p_control
    if (rst == 1'b0) begin
      current_state        <= STATE_STARTER;
      ready                <= 1'b0;
      k_read_out_i_enable  <= 1'b0;
      k_read_out_k_enable  <= 1'b0;
      beta_read_out_enable <= 1'b0;
      f_read_out_enable    <= 1'b0;
      pi_read_out_i_enable <= 1'b0;
      pi_read_out_p_enable <= 1'b0;
      k_write_out_k_enable <= 1'b0;
      e_write_out_k_enable <= 1'b0;
      v_write_out_k_enable <= 1'b0;
      r_out_i_enable       <= 1'b0;
      r_out_k_enable       <= 1'b0;
      r_out                <= ZERO_DATA;
      idx_g                <= 0;
      idx_i                <= 0;
      idx_j                <= 0;
      idx_k                <= 0;
      initialized          <= 1'b0;
      len_r                <= 0;
      len_n                <= 0;
      len_w                <= 0;
      count_k_read         <= 0;
      pos_k_read_1         <= 0;
      count_beta_read      <= 0;
      count_f_read         <= 0;
      count_pi_read        <= 0;
      pos_pi_read_1        <= 0;
      count_k_write        <= 0;
      count_e_write        <= 0;
      count_v_write        <= 0;
    end else begin
      ready                <= 1'b0;
      k_read_out_i_enable  <= 1'b0;
      k_read_out_k_enable  <= 1'b0;
      beta_read_out_enable <= 1'b0;
      f_read_out_enable    <= 1'b0;
      pi_read_out_i_enable <= 1'b0;
      pi_read_out_p_enable <= 1'b0;
      k_write_out_k_enable <= 1'b0;
      e_write_out_k_enable <= 1'b0;
      v_write_out_k_enable <= 1'b0;
      r_out_i_enable       <= 1'b0;
      r_out_k_enable       <= 1'b0;
      if (op == OPCODE_DNC_IDLE)
        case (current_state)

          STATE_STARTER: begin
            if (start == 1'b1) begin
              len_r <= size_r_in;
              len_n <= size_n_in;
              len_w <= size_w_in;
              idx_g <= 0;
              idx_i <= 0;
              idx_j <= 0;
              idx_k <= 0;
              if (len_r != size_r_in || len_n != size_n_in || len_w != size_w_in) begin
                initialized <= 1'b0;
              end
              if (size_r_in == 0 || size_n_in == 0 || size_w_in == 0) begin
                ready <= 1'b1;
              end else begin
                count_k_read         <= 0;
                pos_k_read_1         <= 0;
                k_read_out_i_enable  <= 1'b1;
                k_read_out_k_enable  <= 1'b1;
                count_beta_read      <= 0;
                beta_read_out_enable <= 1'b1;
                count_f_read         <= 0;
                f_read_out_enable    <= 1'b1;
                count_pi_read        <= 0;
                pos_pi_read_1        <= 0;
                pi_read_out_i_enable <= 1'b1;
                pi_read_out_p_enable <= 1'b1;
                count_k_write        <= 0;
                k_write_out_k_enable <= 1'b1;
                count_e_write        <= 0;
                e_write_out_k_enable <= 1'b1;
                count_v_write        <= 0;
                v_write_out_k_enable <= 1'b1;
                beta_write_buf       <= beta_write_in;
                ga_write_buf         <= ga_write_in;
                gw_write_buf         <= gw_write_in;
                current_state        <= STATE_INPUT;
              end
            end
          end

          STATE_INPUT: begin
            if (count_k_read < len_r * len_w && k_read_in_k_enable == 1'b1 &&
                (k_read_in_i_enable == 1'b1 || pos_k_read_1 != 0)) begin
              k_read_buf[count_k_read] <= k_read_in;
              count_k_read             <= count_k_read + 1;
              if (count_k_read + 1 < len_r * len_w) begin
                if (pos_k_read_1 + 1 == len_w) begin
                  k_read_out_i_enable <= 1'b1;
                end
                k_read_out_k_enable <= 1'b1;
              end
              if (pos_k_read_1 + 1 == len_w) begin
                pos_k_read_1 <= 0;
              end else begin
                pos_k_read_1 <= pos_k_read_1 + 1;
              end
            end
            if (count_beta_read < len_r && beta_read_in_enable == 1'b1) begin
              beta_read_buf[count_beta_read] <= beta_read_in;
              count_beta_read                <= count_beta_read + 1;
              if (count_beta_read + 1 < len_r) begin
                beta_read_out_enable <= 1'b1;
              end
            end
            if (count_f_read < len_r && f_read_in_enable == 1'b1) begin
              f_read_buf[count_f_read] <= f_read_in;
              count_f_read             <= count_f_read + 1;
              if (count_f_read + 1 < len_r) begin
                f_read_out_enable <= 1'b1;
              end
            end
            if (count_pi_read < len_r * 3 && pi_read_in_p_enable == 1'b1 &&
                (pi_read_in_i_enable == 1'b1 || pos_pi_read_1 != 0)) begin
              pi_read_buf[count_pi_read] <= pi_read_in;
              count_pi_read              <= count_pi_read + 1;
              if (count_pi_read + 1 < len_r * 3) begin
                if (pos_pi_read_1 + 1 == 3) begin
                  pi_read_out_i_enable <= 1'b1;
                end
                pi_read_out_p_enable <= 1'b1;
              end
              if (pos_pi_read_1 + 1 == 3) begin
                pos_pi_read_1 <= 0;
              end else begin
                pos_pi_read_1 <= pos_pi_read_1 + 1;
              end
            end
            if (count_k_write < len_w && k_write_in_k_enable == 1'b1) begin
              k_write_buf[count_k_write] <= k_write_in;
              count_k_write              <= count_k_write + 1;
              if (count_k_write + 1 < len_w) begin
                k_write_out_k_enable <= 1'b1;
              end
            end
            if (count_e_write < len_w && e_write_in_k_enable == 1'b1) begin
              e_write_buf[count_e_write] <= e_write_in;
              count_e_write              <= count_e_write + 1;
              if (count_e_write + 1 < len_w) begin
                e_write_out_k_enable <= 1'b1;
              end
            end
            if (count_v_write < len_w && v_write_in_k_enable == 1'b1) begin
              v_write_buf[count_v_write] <= v_write_in;
              count_v_write              <= count_v_write + 1;
              if (count_v_write + 1 < len_w) begin
                v_write_out_k_enable <= 1'b1;
              end
            end
            if (count_k_read == len_r * len_w && count_beta_read == len_r && count_f_read == len_r && count_pi_read ==
                len_r * 3 && count_k_write == len_w && count_e_write == len_w && count_v_write == len_w) begin
              current_state <= STATE_INIT_MEMORY;
            end
          end

          STATE_INIT_MEMORY: begin
            if (initialized == 1'b0) begin
              memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)] <= ZERO_DATA;
            end
            if (idx_k + 1 == len_w) begin
              idx_k <= 0;
              if (idx_j + 1 == len_n) begin
                idx_j         <= 0;
                current_state <= STATE_INIT_LINKS;
              end else begin
                idx_j <= idx_j + 1;
              end
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_INIT_LINKS: begin
            if (initialized == 1'b0) begin
              link_buf[int'(idx_j)*int'(len_n)+int'(idx_g)] <= ZERO_DATA;
            end
            if (idx_g + 1 == len_n) begin
              idx_g <= 0;
              if (idx_j + 1 == len_n) begin
                idx_j         <= 0;
                current_state <= STATE_INIT_USAGE;
              end else begin
                idx_j <= idx_j + 1;
              end
            end else begin
              idx_g <= idx_g + 1;
            end
          end

          STATE_INIT_USAGE: begin
            if (initialized == 1'b0) begin
              u_buf[idx_j]          <= ZERO_DATA;
              write_buf[idx_j]      <= ZERO_DATA;
              precedence_buf[idx_j] <= ZERO_DATA;
            end
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_INIT_READ;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_INIT_READ: begin
            if (initialized == 1'b0) begin
              read_buf[int'(idx_i)*int'(len_n)+int'(idx_j)] <= ZERO_DATA;
            end
            if (idx_j + 1 == len_n) begin
              idx_j <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_USAGE_START;
              end else begin
                idx_i <= idx_i + 1;
              end
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_USAGE_START: begin
            // Retain usage according to the previous read and write weights.
            retention     <= ONE_DATA;
            current_state <= STATE_USAGE_RETAIN;
          end

          STATE_USAGE_RETAIN: begin
            retention <= term[2];
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_USAGE_UPDATE;
            end else begin
              idx_i <= idx_i + 1;
            end
          end

          STATE_USAGE_UPDATE: begin
            u_buf[idx_j] <= term[3];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_ALLOCATION_START;
            end else begin
              idx_j         <= idx_j + 1;
              current_state <= STATE_USAGE_START;
            end
          end

          STATE_ALLOCATION_START: begin
            // Multiply preceding usages directly, with stable tie breaking.
            product_int   <= ONE_DATA;
            current_state <= STATE_ALLOCATION_PRODUCT;
          end

          STATE_ALLOCATION_PRODUCT: begin
            if (fp_less(u_buf[idx_k], u_buf[idx_j]) || (u_buf[idx_k] == u_buf[idx_j] && idx_k < idx_j)) begin
              product_int <= term[0];
            end
            if (idx_k + 1 == len_n) begin
              idx_k         <= 0;
              current_state <= STATE_ALLOCATION_STORE;
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_ALLOCATION_STORE: begin
            alloc_buf[idx_j] <= term[1];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_START;
            end else begin
              idx_j         <= idx_j + 1;
              current_state <= STATE_ALLOCATION_START;
            end
          end

          STATE_WRITE_START: begin
            // Content score = strength times cosine similarity.
            write_dot     <= ZERO_DATA;
            write_square  <= ZERO_DATA;
            write_norm    <= ZERO_DATA;
            current_state <= STATE_WRITE_COSINE;
          end

          STATE_WRITE_COSINE: begin
            write_dot    <= term[1];
            write_square <= term[3];
            write_norm   <= term[5];
            if (idx_k + 1 == len_w) begin
              idx_k         <= 0;
              current_state <= STATE_WRITE_STORE;
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_WRITE_STORE: begin
            write_score[idx_j] <= term[3];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_FIRST;
            end else begin
              idx_j         <= idx_j + 1;
              current_state <= STATE_WRITE_START;
            end
          end

          STATE_WRITE_FIRST: begin
            write_max     <= write_score[0];
            write_total   <= ZERO_DATA;
            current_state <= STATE_WRITE_MAXIMUM;
          end

          STATE_WRITE_MAXIMUM: begin
            if (fp_less(write_max, write_score[idx_j])) begin
              write_max <= write_score[idx_j];
            end
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_EXPONENT;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_WRITE_EXPONENT: begin
            write_score[idx_j] <= term[1];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_SUM;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_WRITE_SUM: begin
            write_total <= term[0];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_DIVIDE;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_WRITE_DIVIDE: begin
            write_content_buf[idx_j] <= term[0];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_WEIGHT;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_WRITE_WEIGHT: begin
            write_buf[idx_j] <= term[4];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_WRITE_MEMORY;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_WRITE_MEMORY: begin
            memory_buf[int'(idx_j)*int'(len_w)+int'(idx_k)] <= term[4];
            if (idx_k + 1 == len_w) begin
              idx_k <= 0;
              if (idx_j + 1 == len_n) begin
                idx_j         <= 0;
                current_state <= STATE_LINKS;
              end else begin
                idx_j <= idx_j + 1;
              end
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_LINKS: begin
            // Use the previous precedence vector, then advance it.
            if (idx_g == idx_j) begin
              link_buf[int'(idx_g)*int'(len_n)+int'(idx_j)] <= ZERO_DATA;
            end else begin
              link_buf[int'(idx_g)*int'(len_n)+int'(idx_j)] <= term[4];
            end
            if (idx_j + 1 == len_n) begin
              idx_j <= 0;
              if (idx_g + 1 == len_n) begin
                idx_g         <= 0;
                current_state <= STATE_CLEAR;
              end else begin
                idx_g <= idx_g + 1;
              end
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_CLEAR: begin
            write_total   <= ZERO_DATA;
            current_state <= STATE_SUM;
          end

          STATE_SUM: begin
            write_total <= term[0];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_PRECEDENCE;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_PRECEDENCE: begin
            precedence_buf[idx_j] <= term[2];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_FORWARD_START;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_FORWARD_START: begin
            acc_forward   <= ZERO_DATA;
            current_state <= STATE_FORWARD_SUM;
          end

          STATE_FORWARD_SUM: begin
            acc_forward <= term[1];
            if (idx_g + 1 == len_n) begin
              idx_g         <= 0;
              current_state <= STATE_FORWARD_STORE;
            end else begin
              idx_g <= idx_g + 1;
            end
          end

          STATE_FORWARD_STORE: begin
            forward_buf[int'(idx_i)*int'(len_n)+int'(idx_j)] <= acc_forward;
            if (idx_j + 1 == len_n) begin
              idx_j <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_BACKWARD_START;
              end else begin
                idx_i         <= idx_i + 1;
                current_state <= STATE_FORWARD_START;
              end
            end else begin
              idx_j         <= idx_j + 1;
              current_state <= STATE_FORWARD_START;
            end
          end

          STATE_BACKWARD_START: begin
            acc_backward  <= ZERO_DATA;
            current_state <= STATE_BACKWARD_SUM;
          end

          STATE_BACKWARD_SUM: begin
            acc_backward <= term[1];
            if (idx_g + 1 == len_n) begin
              idx_g         <= 0;
              current_state <= STATE_BACKWARD_STORE;
            end else begin
              idx_g <= idx_g + 1;
            end
          end

          STATE_BACKWARD_STORE: begin
            backward_buf[int'(idx_i)*int'(len_n)+int'(idx_j)] <= acc_backward;
            if (idx_j + 1 == len_n) begin
              idx_j <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_READ_START;
              end else begin
                idx_i         <= idx_i + 1;
                current_state <= STATE_BACKWARD_START;
              end
            end else begin
              idx_j         <= idx_j + 1;
              current_state <= STATE_BACKWARD_START;
            end
          end

          STATE_READ_START: begin
            // Content score = strength times cosine similarity.
            read_dot      <= ZERO_DATA;
            read_square   <= ZERO_DATA;
            read_norm     <= ZERO_DATA;
            current_state <= STATE_READ_COSINE;
          end

          STATE_READ_COSINE: begin
            read_dot    <= term[1];
            read_square <= term[3];
            read_norm   <= term[5];
            if (idx_k + 1 == len_w) begin
              idx_k         <= 0;
              current_state <= STATE_READ_STORE;
            end else begin
              idx_k <= idx_k + 1;
            end
          end

          STATE_READ_STORE: begin
            read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))] <= term[3];
            if (idx_j + 1 == len_n) begin
              idx_j <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_READ_SOFTMAX_FIRST;
              end else begin
                idx_i         <= idx_i + 1;
                current_state <= STATE_READ_START;
              end
            end else begin
              idx_j         <= idx_j + 1;
              current_state <= STATE_READ_START;
            end
          end

          STATE_READ_SOFTMAX_FIRST: begin
            read_max      <= read_score[(int'(idx_i)*int'(len_n)+0)];
            read_total    <= ZERO_DATA;
            current_state <= STATE_READ_SOFTMAX_MAXIMUM;
          end

          STATE_READ_SOFTMAX_MAXIMUM: begin
            if (fp_less(read_max, read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))])) begin
              read_max <= read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))];
            end
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_EXPONENT;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_READ_SOFTMAX_EXPONENT: begin
            read_score[(int'(idx_i)*int'(len_n)+int'(idx_j))] <= term[1];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_SUM;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_READ_SOFTMAX_SUM: begin
            read_total <= term[0];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_DIVIDE;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_READ_SOFTMAX_DIVIDE: begin
            read_content_buf[int'(idx_i)*int'(len_n)+int'(idx_j)] <= term[0];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_NEXT;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_READ_SOFTMAX_NEXT: begin
            if (idx_i + 1 == len_r) begin
              idx_i         <= 0;
              current_state <= STATE_READ_WEIGHT;
            end else begin
              idx_i         <= idx_i + 1;
              current_state <= STATE_READ_SOFTMAX_FIRST;
            end
          end

          STATE_READ_WEIGHT: begin
            read_buf[int'(idx_i)*int'(len_n)+int'(idx_j)] <= term[4];
            if (idx_j + 1 == len_n) begin
              idx_j <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_COMMIT;
              end else begin
                idx_i <= idx_i + 1;
              end
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_COMMIT: begin
            initialized   <= 1'b1;
            current_state <= STATE_READOUT_START;
          end

          STATE_READOUT_START: begin
            acc_readout   <= ZERO_DATA;
            current_state <= STATE_READOUT_SUM;
          end

          STATE_READOUT_SUM: begin
            acc_readout <= term[1];
            if (idx_j + 1 == len_n) begin
              idx_j         <= 0;
              current_state <= STATE_READOUT_STORE;
            end else begin
              idx_j <= idx_j + 1;
            end
          end

          STATE_READOUT_STORE: begin
            r_out <= acc_readout;
            if (idx_k == 0) begin
              r_out_i_enable <= 1'b1;
            end
            r_out_k_enable <= 1'b1;
            if (idx_k + 1 == len_w) begin
              idx_k <= 0;
              if (idx_i + 1 == len_r) begin
                idx_i         <= 0;
                current_state <= STATE_STARTER;
                ready         <= 1'b1;
              end else begin
                idx_i         <= idx_i + 1;
                current_state <= STATE_READOUT_START;
              end
            end else begin
              idx_k         <= idx_k + 1;
              current_state <= STATE_READOUT_START;
            end
          end

          default: current_state <= STATE_STARTER;
        endcase
    end
  end

endmodule : accelerator_addressing
