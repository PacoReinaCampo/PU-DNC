--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              Peripheral-DNC for MPSoC                                      --
--              Differentiable Neural Computer for MPSoC                      --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2020-2021 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------
-- Author(s):
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_core_vhdl_pkg.all;

-- The DNC shares its input sums and sigmoid with the standard FNN path.
-- As in lstm/standard, the three sigmoid gates share one set of weights.
-- C = gate*Cprev + gate*tanh(activation), H = gate*tanh(C).
-- Reuse the parent operator for both tanh passes. Hold inputs until READY.
-- Sequence the shared-gate LSTM cell updates over the arithmetic operator.

entity accelerator_dnc_lstm_cell is
  port (
    -- Timing, request control and datapath interface.
    clk           : in    std_logic;
    rst           : in    std_logic;
    start         : in    std_logic;
    activation_in : in    dnc_word;
    gate_in       : in    dnc_word;
    cell_in       : in    dnc_word;
    completed     : in    std_logic;
    result        : in    dnc_word;
    op            : out   dnc_operation_t;
    a             : out   dnc_word;
    b             : out   dnc_word;
    ready         : out   std_logic;
    cell_out      : out   dnc_word;
    h_out         : out   dnc_word
  );
end entity accelerator_dnc_lstm_cell;

-- Implement the top datapath and control logic.

architecture rtl of accelerator_dnc_lstm_cell is

  -- Phases of the arithmetic operation.

  type phase_t is (
    STATE_DOUBLE_ARG, STATE_DECAY_ARG, STATE_DENOMINATOR, STATE_SIGMOID, STATE_SCALE, STATE_OFFSET,
    STATE_INPUT_GATE, STATE_FORGET_GATE, STATE_UPDATE_CELL, STATE_OUTPUT_GATE, STATE_FINISH
  );

  -- Current arithmetic phase and operand registers.
  signal phase       : phase_t;
  signal second_pass : boolean;
  signal arg         : dnc_word;
  signal temp        : dnc_word;
  signal decay       : dnc_word;
  signal candidate   : dnc_word;

begin

  ready    <= '1' when phase = STATE_FINISH else '0';
  cell_out <= arg;
  h_out    <= temp;

  -- Select operands and arithmetic controls for the current phase.
  p_operands : process (all)
  begin

    op <= OPCODE_DNC_IDLE;
    a  <= ZERO_DATA;
    b  <= ZERO_DATA;

    case phase is

      when STATE_DOUBLE_ARG => op <= OPCODE_DNC_ADD; a <= arg; b <= arg;

      when STATE_DECAY_ARG => op <= OPCODE_DNC_EXP; a <= temp;

      when STATE_DENOMINATOR => op <= OPCODE_DNC_ADD; a <= ONE_DATA; b <= decay;

      when STATE_SIGMOID => op <= OPCODE_DNC_DIV; a <= select_sign(arg, decay, ONE_DATA); b <= temp;

      when STATE_SCALE => op <= OPCODE_DNC_MUL; a <= TWO_DATA; b <= temp;

      when STATE_OFFSET => op <= OPCODE_DNC_SUB; a <= temp; b <= ONE_DATA;

      when STATE_INPUT_GATE => op <= OPCODE_DNC_MUL; a <= gate_in; b <= temp;

      when STATE_FORGET_GATE => op <= OPCODE_DNC_MUL; a <= gate_in; b <= cell_in;

      when STATE_UPDATE_CELL => op <= OPCODE_DNC_ADD; a <= candidate; b <= temp;

      when STATE_OUTPUT_GATE => op <= OPCODE_DNC_MUL; a <= gate_in; b <= temp;

      when others => null;

    end case;

  end process p_operands;

  -- Advance the datapath through the operation phases.
  p_sequencer : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '0' or start = '0' then
        phase       <= STATE_DOUBLE_ARG;
        second_pass <= false;
        arg         <= activation_in;
      elsif completed = '1' then
        temp <= result;

        case phase is

          when STATE_DOUBLE_ARG => phase <= STATE_DECAY_ARG;

          when STATE_DECAY_ARG =>

            decay <= result;
            phase <= STATE_DENOMINATOR;

          when STATE_DENOMINATOR => phase <= STATE_SIGMOID;

          when STATE_SIGMOID => phase <= STATE_SCALE;

          when STATE_SCALE => phase <= STATE_OFFSET;

          when STATE_OFFSET =>

            if second_pass then phase <= STATE_OUTPUT_GATE;
            else phase <= STATE_INPUT_GATE;
            end if;

          when STATE_INPUT_GATE =>

            candidate <= result;
            phase     <= STATE_FORGET_GATE;

          when STATE_FORGET_GATE => phase <= STATE_UPDATE_CELL;

          when STATE_UPDATE_CELL =>

            arg         <= result;
            second_pass <= true;
            phase       <= STATE_DOUBLE_ARG;

          when STATE_OUTPUT_GATE => phase <= STATE_FINISH;

          when others => phase <= STATE_DOUBLE_ARG;

        end case;

      end if;
    end if;

  end process p_sequencer;

end architecture rtl;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_core_vhdl_pkg.all;

-- Run a complete DNC frame and retain recurrent state between compatible frames.

entity accelerator_top is
  generic (
    -- Data and control widths in bits and controller selection.
    DATA_SIZE    : integer              := 64;
    CONTROL_SIZE : integer              := 4;
    USE_LSTM     : boolean              := false;
    STORAGE_BITS : natural range 0 to 8 := 0
  );
  port (
    -- Clock and reset inputs.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Request and completion handshake.
    start : in    std_logic;
    ready : out   std_logic;

    w_in_l_enable : in    std_logic; -- for l in 0 to L-1
    w_in_x_enable : in    std_logic; -- for x in 0 to X-1

    w_out_l_enable : out   std_logic; -- for l in 0 to L-1
    w_out_x_enable : out   std_logic; -- for x in 0 to X-1

    k_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
    k_in_l_enable : in    std_logic; -- for l in 0 to L-1
    k_in_k_enable : in    std_logic; -- for k in 0 to W-1

    k_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    k_out_l_enable : out   std_logic; -- for l in 0 to L-1
    k_out_k_enable : out   std_logic; -- for k in 0 to W-1

    u_in_l_enable : in    std_logic; -- for l in 0 to L-1
    u_in_p_enable : in    std_logic; -- for p in 0 to L-1

    u_out_l_enable : out   std_logic; -- for l in 0 to L-1
    u_out_p_enable : out   std_logic; -- for p in 0 to L-1

    v_in_l_enable : in    std_logic; -- for l in 0 to L-1
    v_in_s_enable : in    std_logic; -- for s in 0 to S-1

    v_out_l_enable : out   std_logic; -- for l in 0 to L-1
    v_out_s_enable : out   std_logic; -- for s in 0 to S-1

    d_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
    d_in_l_enable : in    std_logic; -- for l in 0 to L-1
    d_in_m_enable : in    std_logic; -- for m in 0 to M-1

    d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    d_out_l_enable : out   std_logic; -- for l in 0 to L-1
    d_out_m_enable : out   std_logic; -- for m in 0 to M-1

    b_in_enable : in    std_logic; -- for l in 0 to L-1

    b_out_enable : out   std_logic; -- for l in 0 to L-1

    x_in_enable : in    std_logic; -- for x in 0 to X-1

    x_out_enable : out   std_logic; -- for x in 0 to X-1

    p_in_i_enable : in    std_logic; -- for i in 0 to R-1
    p_in_y_enable : in    std_logic; -- for y in 0 to Y-1
    p_in_k_enable : in    std_logic; -- for k in 0 to W-1

    p_out_i_enable : out   std_logic; -- for i in 0 to R-1
    p_out_y_enable : out   std_logic; -- for y in 0 to Y-1
    p_out_k_enable : out   std_logic; -- for k in 0 to W-1

    q_in_y_enable : in    std_logic; -- for y in 0 to Y-1
    q_in_l_enable : in    std_logic; -- for l in 0 to L-1

    q_out_y_enable : out   std_logic; -- for y in 0 to Y-1
    q_out_l_enable : out   std_logic; -- for l in 0 to L-1

    y_out_enable : out   std_logic; -- for y in 0 to Y-1

    -- Active dimension limits for the streamed operands.
    size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Controller parameters presented to the datapath.
    w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- X input stream.
    x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input streams starting with P.
    p_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Y result stream.
    y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_top;

-- Implement the top datapath and control logic.

architecture accelerator_top_architecture of accelerator_top is

  -- Functionality

  -- Recurrent DNC with FNN (default) or shared-weight LSTM controller. M = W+5, S = 3*W+3.
  -- W arrives in X,L order. The other streams use the port order, last index fastest.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- A wide control port need not imply exponentially large memories.
  -- Zero follows CONTROL_SIZE through 8 bits, then uses the bus profile.

  function index_width return positive is
  begin

    if STORAGE_BITS > 0 and STORAGE_BITS < CONTROL_SIZE then return STORAGE_BITS; end if;

    if CONTROL_SIZE > 8 then
      if STORAGE_BITS > 0 then return STORAGE_BITS; end if;
      return 4;
    end if;

    return CONTROL_SIZE;

  end function index_width;

  -- Index width and maximum addressable dimension.
  constant INDEX_BITS : positive := index_width;
  constant MAX_DIM    : positive := 2 ** INDEX_BITS - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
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
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state : controller_fsm_t;
  signal len_x         : natural range 0 to MAX_DIM;
  signal len_y         : natural range 0 to MAX_DIM;
  signal len_n         : natural range 0 to MAX_DIM;
  signal len_w         : natural range 0 to MAX_DIM;
  signal len_l         : natural range 0 to MAX_DIM;
  signal len_r         : natural range 0 to MAX_DIM;
  signal len_m         : natural range 0 to (MAX_DIM + 5);
  signal len_s         : natural range 0 to (3 * MAX_DIM + 3);
  signal idx_i         : natural range 0 to MAX_DIM;
  signal idx_k         : natural range 0 to MAX_DIM;
  signal idx_l         : natural range 0 to MAX_DIM;
  signal idx_m         : natural range 0 to 3 * MAX_DIM + 3;
  signal idx_p         : natural range 0 to MAX_DIM;
  signal idx_s         : natural range 0 to 3 * MAX_DIM + 3;
  signal idx_x         : natural range 0 to MAX_DIM;
  signal idx_y         : natural range 0 to MAX_DIM;
  signal count_w       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_w_1       : natural range 0 to MAX_DIM;
  signal count_k       : natural range 0 to MAX_DIM * MAX_DIM * MAX_DIM;
  signal pos_k_1       : natural range 0 to MAX_DIM;
  signal pos_k_2       : natural range 0 to MAX_DIM;
  signal count_u       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_u_1       : natural range 0 to MAX_DIM;
  signal count_v       : natural range 0 to MAX_DIM * (3 * MAX_DIM + 3);
  signal pos_v_1       : natural range 0 to (3 * MAX_DIM + 3);
  signal count_d       : natural range 0 to MAX_DIM * MAX_DIM * (MAX_DIM + 5);
  signal pos_d_1       : natural range 0 to MAX_DIM;
  signal pos_d_2       : natural range 0 to (MAX_DIM + 5);
  signal count_b       : natural range 0 to MAX_DIM;
  signal count_x       : natural range 0 to MAX_DIM;
  signal count_p       : natural range 0 to MAX_DIM * MAX_DIM * MAX_DIM;
  signal pos_p_1       : natural range 0 to MAX_DIM;
  signal pos_p_2       : natural range 0 to MAX_DIM;
  signal count_q       : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_q_1       : natural range 0 to MAX_DIM;

  -- Activation and interface accumulators.
  signal activation       : dnc_word;
  signal acc_xi           : dnc_word;
  signal acc_rho          : dnc_word;
  signal mode_max         : dnc_word;
  signal mode_total       : dnc_word;
  signal gw_buf           : dnc_word;
  signal ga_buf           : dnc_word;
  signal beta_write_buf   : dnc_word;
  signal projection       : dnc_word;
  signal initialized      : std_logic;
  signal w_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal k_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM * MAX_DIM - 1);
  signal u_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal v_buf            : dnc_buffer_t(0 to MAX_DIM * (3 * MAX_DIM + 3) - 1);
  signal d_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM * (MAX_DIM + 5) - 1);
  signal b_buf            : dnc_buffer_t(0 to MAX_DIM - 1);
  signal x_buf            : dnc_buffer_t(0 to MAX_DIM - 1);
  signal p_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM * MAX_DIM - 1);
  signal q_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal h_buf            : dnc_buffer_t(0 to MAX_DIM - 1);
  signal prev_buf         : dnc_buffer_t(0 to MAX_DIM - 1);
  signal xi_buf           : dnc_buffer_t(0 to (3 * MAX_DIM + 3) - 1);
  signal rho_buf          : dnc_buffer_t(0 to MAX_DIM * (MAX_DIM + 5) - 1);
  signal r_buf            : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal pi_buf           : dnc_buffer_t(0 to MAX_DIM * 3 - 1);
  signal f_buf            : dnc_buffer_t(0 to MAX_DIM - 1);
  signal beta_read_buf    : dnc_buffer_t(0 to MAX_DIM - 1);
  signal k_read_buf       : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal v_write_buf      : dnc_buffer_t(0 to MAX_DIM - 1);
  signal e_write_buf      : dnc_buffer_t(0 to MAX_DIM - 1);
  signal k_write_buf      : dnc_buffer_t(0 to MAX_DIM - 1);
  signal size_r           : std_logic_vector(INDEX_BITS - 1 downto 0);
  signal size_n           : std_logic_vector(INDEX_BITS - 1 downto 0);
  signal size_w           : std_logic_vector(INDEX_BITS - 1 downto 0);
  signal address_start    : std_logic;
  signal address_ready    : std_logic;
  signal read_valid       : std_logic;
  signal address_rst      : std_logic;
  signal read_data        : dnc_word;
  signal read_count       : natural range 0 to MAX_DIM * MAX_DIM;
  signal k_read_pos       : natural range 0 to MAX_DIM * MAX_DIM;
  signal beta_read_pos    : natural range 0 to MAX_DIM;
  signal f_pos            : natural range 0 to MAX_DIM;
  signal pi_pos           : natural range 0 to MAX_DIM * 3;
  signal k_write_pos      : natural range 0 to MAX_DIM;
  signal e_write_pos      : natural range 0 to MAX_DIM;
  signal v_write_pos      : natural range 0 to MAX_DIM;
  signal k_read_sample    : dnc_word;
  signal beta_read_sample : dnc_word;
  signal f_sample         : dnc_word;
  signal pi_sample        : dnc_word;
  signal k_write_sample   : dnc_word;
  signal e_write_sample   : dnc_word;
  signal v_write_sample   : dnc_word;

  -- Hold the controller indices until all operations in this state retire.
  signal cell_op    : dnc_operation_t;
  signal cell_a     : dnc_word;
  signal cell_b     : dnc_word;
  signal hidden     : dnc_word;
  signal cell_ready : std_logic;
  signal op         : dnc_operation_t;
  signal stage      : natural range 0 to 9;
  signal operand_a  : dnc_word;
  signal operand_b  : dnc_word;
  signal result     : dnc_word;
  signal term       : dnc_buffer_t(0 to 8);
  signal completed  : std_logic;
  signal w_sample   : dnc_word;
  signal load_w     : boolean;
  signal k_sample   : dnc_word;
  signal load_k     : boolean;
  signal u_sample   : dnc_word;
  signal load_u     : boolean;
  signal v_sample   : dnc_word;
  signal load_v     : boolean;
  signal d_sample   : dnc_word;
  signal load_d     : boolean;
  signal p_sample   : dnc_word;
  signal load_p     : boolean;
  signal q_sample   : dnc_word;
  signal load_q     : boolean;

begin

  size_r <= std_logic_vector(to_unsigned(len_r, INDEX_BITS));
  size_n <= std_logic_vector(to_unsigned(len_n, INDEX_BITS));
  size_w <= std_logic_vector(to_unsigned(len_w, INDEX_BITS));
  -- Feed independent memory streams. Hold each final sample until the memory step completes.
  k_read_sample    <= k_read_buf(k_read_pos);
  beta_read_sample <= beta_read_buf(beta_read_pos);
  f_sample         <= f_buf(f_pos);
  pi_sample        <= pi_buf(pi_pos);
  k_write_sample   <= k_write_buf(k_write_pos);
  e_write_sample   <= e_write_buf(e_write_pos);
  v_write_sample   <= v_write_buf(v_write_pos);
  address_rst      <= rst when initialized = '1' or current_state = STATE_ADDRESS_WAIT else '0';

  -- Connect the memory and addressing paths.
  u_memory : entity work.accelerator_addressing
    generic map (DATA_SIZE => DATA_SIZE, CONTROL_SIZE => INDEX_BITS)
    port map (
      clk                  => clk,
      rst                  => address_rst,
      start                => address_start,
      ready                => address_ready,
      r_out_i_enable       => open,
      r_out_k_enable       => read_valid,
      r_out                => read_data,
      size_r_in            => size_r,
      size_n_in            => size_n,
      size_w_in            => size_w,
      beta_write_in        => beta_write_buf,
      ga_write_in          => ga_buf,
      gw_write_in          => gw_buf,
      k_read_in_i_enable   => '1',
      k_read_out_i_enable  => open,
      k_read_in_k_enable   => '1',
      k_read_out_k_enable  => open,
      k_read_in            => k_read_sample,
      beta_read_in_enable  => '1',
      beta_read_out_enable => open,
      beta_read_in         => beta_read_sample,
      f_read_in_enable     => '1',
      f_read_out_enable    => open,
      f_read_in            => f_sample,
      pi_read_in_i_enable  => '1',
      pi_read_out_i_enable => open,
      pi_read_in_p_enable  => '1',
      pi_read_out_p_enable => open,
      pi_read_in           => pi_sample,
      k_write_in_k_enable  => '1',
      k_write_out_k_enable => open,
      k_write_in           => k_write_sample,
      e_write_in_k_enable  => '1',
      e_write_out_k_enable => open,
      e_write_in           => e_write_sample,
      v_write_in_k_enable  => '1',
      v_write_out_k_enable => open,
      v_write_in           => v_write_sample
    );

  -- Separate synchronous weight RAMs. No reset on the storage array.
  -- FETCH registers a single read before the corresponding multiply.
  load_w <= count_w < len_x * len_l and w_in_l_enable = '1' and (w_in_x_enable = '1' or pos_w_1 /= 0);

  -- Access the W storage array.
  p_ram_w : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_w then
        w_buf(count_w) <= w_in;
      end if;
      if op = OPCODE_DNC_FETCH and current_state = STATE_HIDDEN_INPUT then
        w_sample <= w_buf((idx_x * len_l + idx_l));
      end if;
    end if;

  end process p_ram_w;

  load_k <= count_k < len_r * len_l * len_w and k_in_k_enable = '1' and (k_in_i_enable = '1' or pos_k_1 /= 0 or pos_k_2 /= 0) and (k_in_l_enable = '1' or pos_k_2 /= 0);

  -- Access the K storage array.
  p_ram_k : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_k then
        k_buf(count_k) <= k_in;
      end if;
      if op = OPCODE_DNC_FETCH and current_state = STATE_HIDDEN_READ then
        k_sample <= k_buf(((idx_i * len_l + idx_l) * len_w + idx_k));
      end if;
    end if;

  end process p_ram_k;

  load_u <= count_u < len_l * len_l and u_in_p_enable = '1' and (u_in_l_enable = '1' or pos_u_1 /= 0);

  -- Access the U storage array.
  p_ram_u : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_u then
        u_buf(count_u) <= u_in;
      end if;
      if op = OPCODE_DNC_FETCH and current_state = STATE_HIDDEN_RECURRENT then
        u_sample <= u_buf((idx_l * len_l + idx_p));
      end if;
    end if;

  end process p_ram_u;

  load_v <= count_v < len_l * len_s and v_in_s_enable = '1' and (v_in_l_enable = '1' or pos_v_1 /= 0);

  -- Access the V storage array.
  p_ram_v : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_v then
        v_buf(count_v) <= v_in;
      end if;
      if op = OPCODE_DNC_FETCH and (current_state = STATE_XI_SUM or current_state = STATE_HIDDEN_XI) then
        v_sample <= v_buf((idx_l * len_s + idx_s));
      end if;
    end if;

  end process p_ram_v;

  load_d <= count_d < len_r * len_l * len_m and d_in_m_enable = '1' and (d_in_i_enable = '1' or pos_d_1 /= 0 or pos_d_2 /= 0) and (d_in_l_enable = '1' or pos_d_2 /= 0);

  -- Access the D storage array.
  p_ram_d : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_d then
        d_buf(count_d) <= d_in;
      end if;
      if op = OPCODE_DNC_FETCH and (current_state = STATE_RHO_SUM or current_state = STATE_HIDDEN_RHO) then
        d_sample <= d_buf(((idx_i * len_l + idx_l) * len_m + idx_m));
      end if;
    end if;

  end process p_ram_d;

  load_p <= count_p < len_r * len_y * len_w and p_in_k_enable = '1' and (p_in_i_enable = '1' or pos_p_1 /= 0 or pos_p_2 /= 0) and (p_in_y_enable = '1' or pos_p_2 /= 0);

  -- Access the P storage array.
  p_ram_p : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_p then
        p_buf(count_p) <= p_in;
      end if;
      if op = OPCODE_DNC_FETCH and current_state = STATE_OUTPUT_READ then
        p_sample <= p_buf(((idx_i * len_y + idx_y) * len_w + idx_k));
      end if;
    end if;

  end process p_ram_p;

  load_q <= count_q < len_y * len_l and q_in_l_enable = '1' and (q_in_y_enable = '1' or pos_q_1 /= 0);

  -- Access the Q storage array.
  p_ram_q : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '1' and current_state = STATE_INPUT and load_q then
        q_buf(count_q) <= q_in;
      end if;
      if op = OPCODE_DNC_FETCH and current_state = STATE_OUTPUT_HIDDEN then
        q_sample <= q_buf((idx_y * len_l + idx_l));
      end if;
    end if;

  end process p_ram_q;

  -- The gate in term(2) stays stable while the cell owns the operator.

  gen_lstm : if USE_LSTM generate
    -- Buffered cell values.
    signal cell_buf      : dnc_buffer_t(0 to MAX_DIM - 1);
    signal next_cell     : dnc_word;
    signal previous_cell : dnc_word;
    signal active        : std_logic;

  begin
    active        <= '1' when current_state = STATE_LSTM else '0';
    previous_cell <= cell_buf(idx_l);

    -- Evaluate the LSTM cell.
    u_cell : entity work.accelerator_dnc_lstm_cell
      port map (
        clk           => clk, rst => rst, start => active,
        activation_in => activation, gate_in => term(2), cell_in => previous_cell,
        completed     => completed, result => result, op => cell_op, a => cell_a, b => cell_b,
        ready         => cell_ready, cell_out => next_cell, h_out => hidden
      );

    -- Update the internal data store.
    p_storage : process (clk)
    begin

      if rising_edge(clk) then
        if current_state = STATE_PREVIOUS and initialized = '0' then
          cell_buf(idx_l) <= ZERO_DATA;
        elsif current_state = STATE_LSTM and cell_ready = '1' then
          cell_buf(idx_l) <= next_cell;
        end if;
      end if;

    end process p_storage;

  end generate gen_lstm;

  -- Select the feed-forward controller.

  gen_fnn : if not USE_LSTM generate
    cell_op    <= OPCODE_DNC_IDLE;
    cell_a     <= ZERO_DATA;
    cell_b     <= ZERO_DATA;
    cell_ready <= '1';
    hidden     <= term(2);
  end generate gen_fnn;

  -- Share the arithmetic datapath across operation phases.
  u_operator : entity work.accelerator_dnc_operator
    port map (clk, rst, op, operand_a, operand_b, completed, result);

  -- Advance the datapath through the operation phases.
  p_sequencer : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '0' or current_state = STATE_LSTM or op = OPCODE_DNC_IDLE then
        stage <= 0;
      elsif op = OPCODE_DNC_FETCH or completed = '1' then
        if completed = '1' then term(stage) <= result; end if;
        stage                               <= stage + 1;
      end if;
    end if;

  end process p_sequencer;

  -- Select operands and arithmetic controls for the current phase.
  p_operands : process (all)
  begin

    op        <= OPCODE_DNC_IDLE;
    operand_a <= ZERO_DATA;
    operand_b <= ZERO_DATA;

    case current_state is

      when STATE_XI_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= v_sample; operand_b <= prev_buf(idx_l);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= acc_xi; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_RHO_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= d_sample; operand_b <= prev_buf(idx_l);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= acc_rho; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_MODES_START =>

        case stage is

          when 0 => op <= OPCODE_DNC_EXP; operand_a <= rho_buf((idx_i * len_m + 3));

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_DIV; operand_a <= select_sign(rho_buf((idx_i * len_m + 3)), term(0), ONE_DATA); operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= select_sign(rho_buf((idx_i * len_m + 4)), ZERO_DATA, rho_buf((idx_i * len_m + 4)));

          when 4 => op <= OPCODE_DNC_LOG; operand_a <= rho_buf((idx_i * len_m + 4));

          when 5 => op <= OPCODE_DNC_ADD; operand_a <= term(3); operand_b <= term(4);

          when others => null;

        end case;

      when STATE_MODES_EXPONENT =>

        case stage is

          when 0 => op <= OPCODE_DNC_SUB; operand_a <= mode_max; operand_b <= rho_buf((idx_i * len_m + idx_p));

          when 1 => op <= OPCODE_DNC_EXP; operand_a <= term(0);

          when others => null;

        end case;

      when STATE_MODES_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_ADD; operand_a <= mode_total; operand_b <= pi_buf((idx_i * 3 + idx_p));

          when others => null;

        end case;

      when STATE_MODES_NORMALIZE =>

        case stage is

          when 0 => op <= OPCODE_DNC_DIV; operand_a <= pi_buf((idx_i * 3 + idx_p)); operand_b <= mode_total;

          when others => null;

        end case;

      when STATE_WRITE_GATE =>

        case stage is

          when 0 => op <= OPCODE_DNC_EXP; operand_a <= xi_buf(0);

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_DIV; operand_a <= select_sign(xi_buf(0), term(0), ONE_DATA); operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_EXP; operand_a <= xi_buf(1);

          when 4 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= term(3);

          when 5 => op <= OPCODE_DNC_DIV; operand_a <= select_sign(xi_buf(1), term(3), ONE_DATA); operand_b <= term(4);

          when 6 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= select_sign(xi_buf(2 * len_w + 2), ZERO_DATA, xi_buf(2 * len_w + 2));

          when 7 => op <= OPCODE_DNC_LOG; operand_a <= xi_buf(2 * len_w + 2);

          when 8 => op <= OPCODE_DNC_ADD; operand_a <= term(6); operand_b <= term(7);

          when others => null;

        end case;

      when STATE_WRITE_KEY =>

        case stage is

          when 0 => op <= OPCODE_DNC_EXP; operand_a <= xi_buf(len_w + idx_k + 2);

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_DIV; operand_a <= select_sign(xi_buf(len_w + idx_k + 2), term(0), ONE_DATA); operand_b <= term(1);

          when others => null;

        end case;

      when STATE_HIDDEN_INPUT =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= w_sample; operand_b <= x_buf(idx_x);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= activation; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_HIDDEN_READ =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= k_sample; operand_b <= r_buf((idx_i * len_w + idx_k));

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= activation; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_HIDDEN_RHO =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= d_sample; operand_b <= rho_buf((idx_i * len_m + idx_m));

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= activation; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_HIDDEN_XI =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= v_sample; operand_b <= xi_buf(idx_s);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= activation; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_HIDDEN_RECURRENT =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= u_sample; operand_b <= prev_buf(idx_p);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= activation; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_HIDDEN_STORE =>

        case stage is

          when 0 => op <= OPCODE_DNC_EXP; operand_a <= activation;

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= ONE_DATA; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_DIV; operand_a <= select_sign(activation, term(0), ONE_DATA); operand_b <= term(1);

          when others => null;

        end case;

      when STATE_LSTM =>

        op        <= cell_op;
        operand_a <= cell_a;
        operand_b <= cell_b;

      when STATE_OUTPUT_READ =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= p_sample; operand_b <= r_buf((idx_i * len_w + idx_k));

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= projection; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_OUTPUT_HIDDEN =>

        case stage is

          when 0 => op <= OPCODE_DNC_FETCH;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= q_sample; operand_b <= h_buf(idx_l);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= projection; operand_b <= term(1);

          when others => null;

        end case;

      when others => null;

    end case;

  end process p_operands;

  -- Sequence the top datapath and completion handshake.
  p_control : process (clk)
  begin

    if rising_edge(clk) then
      ready          <= '0';
      w_out_l_enable <= '0';
      w_out_x_enable <= '0';
      k_out_i_enable <= '0';
      k_out_l_enable <= '0';
      k_out_k_enable <= '0';
      u_out_l_enable <= '0';
      u_out_p_enable <= '0';
      v_out_l_enable <= '0';
      v_out_s_enable <= '0';
      d_out_i_enable <= '0';
      d_out_l_enable <= '0';
      d_out_m_enable <= '0';
      b_out_enable   <= '0';
      x_out_enable   <= '0';
      p_out_i_enable <= '0';
      p_out_y_enable <= '0';
      p_out_k_enable <= '0';
      q_out_y_enable <= '0';
      q_out_l_enable <= '0';
      y_out_enable   <= '0';
      if rst = '0' then
        current_state <= STATE_STARTER;
        y_out         <= ZERO_DATA;
        idx_i         <= 0;
        idx_k         <= 0;
        idx_l         <= 0;
        idx_m         <= 0;
        idx_p         <= 0;
        idx_s         <= 0;
        idx_x         <= 0;
        idx_y         <= 0;
        initialized   <= '0';
        address_start <= '0';
        read_count    <= 0;
        k_read_pos    <= 0;
        beta_read_pos <= 0;
        f_pos         <= 0;
        pi_pos        <= 0;
        k_write_pos   <= 0;
        e_write_pos   <= 0;
        v_write_pos   <= 0;
        len_x         <= 0;
        len_y         <= 0;
        len_n         <= 0;
        len_w         <= 0;
        len_l         <= 0;
        len_r         <= 0;
        len_m         <= 0;
        len_s         <= 0;
        count_w       <= 0;
        pos_w_1       <= 0;
        count_k       <= 0;
        pos_k_1       <= 0;
        pos_k_2       <= 0;
        count_u       <= 0;
        pos_u_1       <= 0;
        count_v       <= 0;
        pos_v_1       <= 0;
        count_d       <= 0;
        pos_d_1       <= 0;
        pos_d_2       <= 0;
        count_b       <= 0;
        count_x       <= 0;
        count_p       <= 0;
        pos_p_1       <= 0;
        pos_p_2       <= 0;
        count_q       <= 0;
        pos_q_1       <= 0;
      elsif op = OPCODE_DNC_IDLE and (current_state /= STATE_LSTM or cell_ready = '1') then

        case current_state is

          when STATE_STARTER =>

            if start = '1' and (unsigned(size_x_in) > MAX_DIM or unsigned(size_y_in) > MAX_DIM or
                                unsigned(size_n_in) > MAX_DIM or unsigned(size_w_in) > MAX_DIM or
                                unsigned(size_l_in) > MAX_DIM or unsigned(size_r_in) > MAX_DIM) then
              -- Reject oversized frames before narrowing a dimension or changing state.
              ready <= '1';
            elsif (start = '1') then
              len_x <= to_integer(unsigned(size_x_in));
              len_y <= to_integer(unsigned(size_y_in));
              len_n <= to_integer(unsigned(size_n_in));
              len_w <= to_integer(unsigned(size_w_in));
              len_l <= to_integer(unsigned(size_l_in));
              len_r <= to_integer(unsigned(size_r_in));
              len_s <= 3 * to_integer(unsigned(size_w_in)) + 3;
              len_m <= to_integer(unsigned(size_w_in)) + 5;
              idx_i <= 0;
              idx_k <= 0;
              idx_l <= 0;
              idx_m <= 0;
              idx_p <= 0;
              idx_s <= 0;
              idx_x <= 0;
              idx_y <= 0;
              if (len_x /= to_integer(unsigned(size_x_in)) or len_y /= to_integer(unsigned(size_y_in)) or len_n /= to_integer(unsigned(size_n_in)) or len_w /= to_integer(unsigned(size_w_in)) or len_l /= to_integer(unsigned(size_l_in)) or len_r /= to_integer(unsigned(size_r_in))) then
                initialized <= '0';
              end if;
              if (to_integer(unsigned(size_x_in)) = 0 or to_integer(unsigned(size_y_in)) = 0 or to_integer(unsigned(size_n_in)) = 0 or to_integer(unsigned(size_w_in)) = 0 or to_integer(unsigned(size_l_in)) = 0 or to_integer(unsigned(size_r_in)) = 0) then
                ready <= '1';
              else
                count_w        <= 0;
                pos_w_1        <= 0;
                w_out_x_enable <= '1';
                w_out_l_enable <= '1';
                count_k        <= 0;
                pos_k_1        <= 0;
                pos_k_2        <= 0;
                k_out_i_enable <= '1';
                k_out_l_enable <= '1';
                k_out_k_enable <= '1';
                count_u        <= 0;
                pos_u_1        <= 0;
                u_out_l_enable <= '1';
                u_out_p_enable <= '1';
                count_v        <= 0;
                pos_v_1        <= 0;
                v_out_l_enable <= '1';
                v_out_s_enable <= '1';
                count_d        <= 0;
                pos_d_1        <= 0;
                pos_d_2        <= 0;
                d_out_i_enable <= '1';
                d_out_l_enable <= '1';
                d_out_m_enable <= '1';
                count_b        <= 0;
                b_out_enable   <= '1';
                count_x        <= 0;
                x_out_enable   <= '1';
                count_p        <= 0;
                pos_p_1        <= 0;
                pos_p_2        <= 0;
                p_out_i_enable <= '1';
                p_out_y_enable <= '1';
                p_out_k_enable <= '1';
                count_q        <= 0;
                pos_q_1        <= 0;
                q_out_y_enable <= '1';
                q_out_l_enable <= '1';
                current_state  <= STATE_INPUT;
              end if;
            end if;

          when STATE_INPUT =>

            if (load_w) then
              count_w <= count_w + 1;
              if (count_w + 1 < len_x * len_l) then
                if (pos_w_1 + 1 = len_l) then
                  w_out_x_enable <= '1';
                end if;
                w_out_l_enable <= '1';
              end if;
              if (pos_w_1 + 1 = len_l) then
                pos_w_1 <= 0;
              else
                pos_w_1 <= pos_w_1 + 1;
              end if;
            end if;
            if (load_k) then
              count_k <= count_k + 1;
              if (count_k + 1 < len_r * len_l * len_w) then
                if (pos_k_1 + 1 = len_l and pos_k_2 + 1 = len_w) then
                  k_out_i_enable <= '1';
                end if;
                if (pos_k_2 + 1 = len_w) then
                  k_out_l_enable <= '1';
                end if;
                k_out_k_enable <= '1';
              end if;
              if (pos_k_2 + 1 = len_w) then
                pos_k_2 <= 0;
                if (pos_k_1 + 1 = len_l) then
                  pos_k_1 <= 0;
                else
                  pos_k_1 <= pos_k_1 + 1;
                end if;
              else
                pos_k_2 <= pos_k_2 + 1;
              end if;
            end if;
            if (load_u) then
              count_u <= count_u + 1;
              if (count_u + 1 < len_l * len_l) then
                if (pos_u_1 + 1 = len_l) then
                  u_out_l_enable <= '1';
                end if;
                u_out_p_enable <= '1';
              end if;
              if (pos_u_1 + 1 = len_l) then
                pos_u_1 <= 0;
              else
                pos_u_1 <= pos_u_1 + 1;
              end if;
            end if;
            if (load_v) then
              count_v <= count_v + 1;
              if (count_v + 1 < len_l * len_s) then
                if (pos_v_1 + 1 = len_s) then
                  v_out_l_enable <= '1';
                end if;
                v_out_s_enable <= '1';
              end if;
              if (pos_v_1 + 1 = len_s) then
                pos_v_1 <= 0;
              else
                pos_v_1 <= pos_v_1 + 1;
              end if;
            end if;
            if (load_d) then
              count_d <= count_d + 1;
              if (count_d + 1 < len_r * len_l * len_m) then
                if (pos_d_1 + 1 = len_l and pos_d_2 + 1 = len_m) then
                  d_out_i_enable <= '1';
                end if;
                if (pos_d_2 + 1 = len_m) then
                  d_out_l_enable <= '1';
                end if;
                d_out_m_enable <= '1';
              end if;
              if (pos_d_2 + 1 = len_m) then
                pos_d_2 <= 0;
                if (pos_d_1 + 1 = len_l) then
                  pos_d_1 <= 0;
                else
                  pos_d_1 <= pos_d_1 + 1;
                end if;
              else
                pos_d_2 <= pos_d_2 + 1;
              end if;
            end if;
            if (count_b < len_l and b_in_enable = '1') then
              b_buf(count_b) <= b_in;
              count_b        <= count_b + 1;
              if (count_b + 1 < len_l) then
                b_out_enable <= '1';
              end if;
            end if;
            if (count_x < len_x and x_in_enable = '1') then
              x_buf(count_x) <= x_in;
              count_x        <= count_x + 1;
              if (count_x + 1 < len_x) then
                x_out_enable <= '1';
              end if;
            end if;
            if (load_p) then
              count_p <= count_p + 1;
              if (count_p + 1 < len_r * len_y * len_w) then
                if (pos_p_1 + 1 = len_y and pos_p_2 + 1 = len_w) then
                  p_out_i_enable <= '1';
                end if;
                if (pos_p_2 + 1 = len_w) then
                  p_out_y_enable <= '1';
                end if;
                p_out_k_enable <= '1';
              end if;
              if (pos_p_2 + 1 = len_w) then
                pos_p_2 <= 0;
                if (pos_p_1 + 1 = len_y) then
                  pos_p_1 <= 0;
                else
                  pos_p_1 <= pos_p_1 + 1;
                end if;
              else
                pos_p_2 <= pos_p_2 + 1;
              end if;
            end if;
            if (load_q) then
              count_q <= count_q + 1;
              if (count_q + 1 < len_y * len_l) then
                if (pos_q_1 + 1 = len_l) then
                  q_out_y_enable <= '1';
                end if;
                q_out_l_enable <= '1';
              end if;
              if (pos_q_1 + 1 = len_l) then
                pos_q_1 <= 0;
              else
                pos_q_1 <= pos_q_1 + 1;
              end if;
            end if;
            if (count_w = len_x * len_l and count_k = len_r * len_l * len_w and count_u = len_l * len_l and count_v = len_l * len_s and count_d = len_r * len_l * len_m and count_b = len_l and count_x = len_x and count_p = len_r * len_y * len_w and count_q = len_y * len_l) then
              current_state <= STATE_PREVIOUS;
            end if;

          when STATE_PREVIOUS =>

            -- Retain the previous hidden state until all neurons have been updated.
            if (initialized = '0') then
              prev_buf(idx_l) <= ZERO_DATA;
            else
              prev_buf(idx_l) <= h_buf(idx_l);
            end if;
            if (idx_l + 1 = len_l) then
              idx_l         <= 0;
              current_state <= STATE_XI_START;
            else
              idx_l <= idx_l + 1;
            end if;

          when STATE_XI_START =>

            acc_xi        <= ZERO_DATA;
            current_state <= STATE_XI_SUM;

          when STATE_XI_SUM =>

            acc_xi <= term(2);
            if (idx_l + 1 = len_l) then
              idx_l         <= 0;
              current_state <= STATE_XI_STORE;
            else
              idx_l <= idx_l + 1;
            end if;

          when STATE_XI_STORE =>

            xi_buf(idx_s) <= acc_xi;
            if (idx_s + 1 = len_s) then
              idx_s         <= 0;
              current_state <= STATE_RHO_START;
            else
              idx_s         <= idx_s + 1;
              current_state <= STATE_XI_START;
            end if;

          when STATE_RHO_START =>

            acc_rho       <= ZERO_DATA;
            current_state <= STATE_RHO_SUM;

          when STATE_RHO_SUM =>

            acc_rho <= term(2);
            if (idx_l + 1 = len_l) then
              idx_l         <= 0;
              current_state <= STATE_RHO_STORE;
            else
              idx_l <= idx_l + 1;
            end if;

          when STATE_RHO_STORE =>

            rho_buf((idx_i * len_m + idx_m)) <= acc_rho;
            if (idx_m + 1 = len_m) then
              idx_m <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_MODES_START;
              else
                idx_i         <= idx_i + 1;
                current_state <= STATE_RHO_START;
              end if;
            else
              idx_m         <= idx_m + 1;
              current_state <= STATE_RHO_START;
            end if;

          when STATE_MODES_START =>

            -- Rho layout per head: three modes, free gate, strength, then key.
            mode_max             <= rho_buf((idx_i * len_m + 0));
            mode_total           <= ZERO_DATA;
            f_buf(idx_i)         <= term(2);
            beta_read_buf(idx_i) <= term(5);
            current_state        <= STATE_MODES_MAXIMUM;

          when STATE_MODES_MAXIMUM =>

            if (fp_less(mode_max, rho_buf((idx_i * len_m + idx_p)))) then
              mode_max <= rho_buf((idx_i * len_m + idx_p));
            end if;
            if (idx_p + 1 = 3) then
              idx_p         <= 0;
              current_state <= STATE_MODES_EXPONENT;
            else
              idx_p <= idx_p + 1;
            end if;

          when STATE_MODES_EXPONENT =>

            pi_buf((idx_i * 3 + idx_p)) <= term(1);
            if (idx_p + 1 = 3) then
              idx_p         <= 0;
              current_state <= STATE_MODES_SUM;
            else
              idx_p <= idx_p + 1;
            end if;

          when STATE_MODES_SUM =>

            mode_total <= term(0);
            if (idx_p + 1 = 3) then
              idx_p         <= 0;
              current_state <= STATE_MODES_NORMALIZE;
            else
              idx_p <= idx_p + 1;
            end if;

          when STATE_MODES_NORMALIZE =>

            pi_buf((idx_i * 3 + idx_p)) <= term(0);
            if (idx_p + 1 = 3) then
              idx_p         <= 0;
              current_state <= STATE_MODES_NEXT;
            else
              idx_p <= idx_p + 1;
            end if;

          when STATE_MODES_NEXT =>

            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_READ_KEY;
            else
              idx_i         <= idx_i + 1;
              current_state <= STATE_MODES_START;
            end if;

          when STATE_READ_KEY =>

            k_read_buf((idx_i * len_w + idx_k)) <= rho_buf((idx_i * len_m + idx_k + 5));
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_WRITE_GATE;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_WRITE_GATE =>

            -- Xi layout: write gate, allocation gate, value, erase, strength, key.
            gw_buf         <= term(2);
            ga_buf         <= term(5);
            beta_write_buf <= term(8);
            current_state  <= STATE_WRITE_KEY;

          when STATE_WRITE_KEY =>

            v_write_buf(idx_k) <= xi_buf(idx_k + 2);
            e_write_buf(idx_k) <= term(2);
            k_write_buf(idx_k) <= xi_buf(2 * len_w + idx_k + 3);
            if (idx_k + 1 = len_w) then
              idx_k         <= 0;
              current_state <= STATE_ADDRESS_START;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_ADDRESS_START =>

            address_start <= '1';
            read_count    <= 0;
            k_read_pos    <= 0;
            beta_read_pos <= 0;
            f_pos         <= 0;
            pi_pos        <= 0;
            k_write_pos   <= 0;
            e_write_pos   <= 0;
            v_write_pos   <= 0;
            current_state <= STATE_ADDRESS_WAIT;

          when STATE_ADDRESS_WAIT =>

            address_start <= '0';
            if (address_start = '0') then
              if (k_read_pos + 1 < len_r * len_w) then
                k_read_pos <= k_read_pos + 1;
              end if;
              if (beta_read_pos + 1 < len_r) then
                beta_read_pos <= beta_read_pos + 1;
              end if;
              if (f_pos + 1 < len_r) then
                f_pos <= f_pos + 1;
              end if;
              if (pi_pos + 1 < len_r * 3) then
                pi_pos <= pi_pos + 1;
              end if;
              if (k_write_pos + 1 < len_w) then
                k_write_pos <= k_write_pos + 1;
              end if;
              if (e_write_pos + 1 < len_w) then
                e_write_pos <= e_write_pos + 1;
              end if;
              if (v_write_pos + 1 < len_w) then
                v_write_pos <= v_write_pos + 1;
              end if;
            end if;
            if (read_valid = '1') then
              r_buf(read_count) <= read_data;
              read_count        <= read_count + 1;
            end if;
            if (address_ready = '1') then
              initialized   <= '1';
              current_state <= STATE_HIDDEN_BIAS;
            end if;

          when STATE_HIDDEN_BIAS =>

            -- Accumulate one term at a time before applying the activation.
            activation    <= b_buf(idx_l);
            current_state <= STATE_HIDDEN_INPUT;

          when STATE_HIDDEN_INPUT =>

            activation <= term(2);
            if (idx_x + 1 = len_x) then
              idx_x         <= 0;
              current_state <= STATE_HIDDEN_READ;
            else
              idx_x <= idx_x + 1;
            end if;

          when STATE_HIDDEN_READ =>

            activation <= term(2);
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_HIDDEN_RHO;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_HIDDEN_RHO =>

            activation <= term(2);
            if (idx_m + 1 = len_m) then
              idx_m <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_HIDDEN_XI;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_m <= idx_m + 1;
            end if;

          when STATE_HIDDEN_XI =>

            activation <= term(2);
            if (idx_s + 1 = len_s) then
              idx_s         <= 0;
              current_state <= STATE_HIDDEN_RECURRENT;
            else
              idx_s <= idx_s + 1;
            end if;

          when STATE_HIDDEN_RECURRENT =>

            activation <= term(2);
            if (idx_p + 1 = len_l) then
              idx_p         <= 0;
              current_state <= STATE_HIDDEN_STORE;
            else
              idx_p <= idx_p + 1;
            end if;

          when STATE_HIDDEN_STORE | STATE_LSTM =>

            if USE_LSTM and current_state = STATE_HIDDEN_STORE then
              current_state <= STATE_LSTM;
            else
              h_buf(idx_l) <= hidden;
              if (idx_l + 1 = len_l) then
                idx_l         <= 0;
                current_state <= STATE_OUTPUT_START;
              else
                idx_l         <= idx_l + 1;
                current_state <= STATE_HIDDEN_BIAS;
              end if;
            end if;

          when STATE_OUTPUT_START =>

            -- Project the read vectors and hidden state.
            projection    <= ZERO_DATA;
            current_state <= STATE_OUTPUT_READ;

          when STATE_OUTPUT_READ =>

            projection <= term(2);
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_OUTPUT_HIDDEN;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_OUTPUT_HIDDEN =>

            projection <= term(2);
            if (idx_l + 1 = len_l) then
              idx_l         <= 0;
              current_state <= STATE_OUTPUT_VALID;
            else
              idx_l <= idx_l + 1;
            end if;

          when STATE_OUTPUT_VALID =>

            y_out        <= projection;
            y_out_enable <= '1';
            if (idx_y + 1 = len_y) then
              idx_y         <= 0;
              current_state <= STATE_STARTER;
              ready         <= '1';
            else
              idx_y         <= idx_y + 1;
              current_state <= STATE_OUTPUT_START;
            end if;

          when others => current_state <= STATE_STARTER;

        end case;

      end if;
    end if;

  end process p_control;

end architecture accelerator_top_architecture;
