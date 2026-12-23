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

-- One binary64 operator per controller. The caller holds op and operands until
-- done. Division and square root emit one bit per cycle. The gate rotations
-- follow the same Q10.54 table and rounding rules as the reference functions.
-- Execute one binary64 operation per request and signal completion to the controller.

entity accelerator_dnc_operator is
  port (
    -- Timing, request control and datapath interface.
    clk   : in    std_logic;
    rst_n : in    std_logic;
    op    : in    dnc_operation_t;
    a     : in    dnc_word;
    b     : in    dnc_word;
    done  : out   std_logic;
    value : out   dnc_word
  );
end entity accelerator_dnc_operator;

-- Implement the addressing datapath and control logic.

architecture rtl of accelerator_dnc_operator is

  -- Phases of the arithmetic operation.

  type phase_t is (STATE_IDLE, STATE_ADD, STATE_MULTIPLY, STATE_DIVIDE, STATE_ROOT, STATE_COARSE, STATE_DECAY, STATE_LOGARITHM, STATE_NORMALIZE);

  -- Current arithmetic phase and operand registers.
  signal phase    : phase_t;
  signal lhs      : dnc_word;
  signal rhs      : dnc_word;
  signal residue  : magnitude_t;
  signal term     : magnitude_t;
  signal divisor  : magnitude_t;
  signal radicand : unsigned(53 downto 0);
  signal digit    : natural range 0 to 55;
  signal second   : std_logic;
  signal negative : std_logic;
  signal power    : integer range -4096 to 4095;

begin

  -- Execute the selected arithmetic operation.
  p_execute : process (clk)

    -- Trial value and remainder for the next iteration.
    variable trial     : magnitude_t;
    variable remainder : magnitude_t;
    variable next_term : magnitude_t;
    variable delta     : magnitude_t;

  begin

    if rising_edge(clk) then
      done <= '0';
      if rst_n = '0' then
        phase <= STATE_IDLE;
      elsif done = '0' then

        case phase is

          when STATE_IDLE =>

            lhs <= a;
            rhs <= b;
            if op = OPCODE_DNC_SUB then rhs(63) <= not b(63); end if;

            case op is

              when OPCODE_DNC_ADD | OPCODE_DNC_SUB => phase <= STATE_ADD;

              when OPCODE_DNC_MUL => phase <= STATE_MULTIPLY;

              when OPCODE_DNC_DIV | OPCODE_DNC_SQRT =>

                digit <= 55;
                term  <= (others => '0');
                if exponent(a) = 0 or (op = OPCODE_DNC_DIV and exponent(b) = 0) or
                   (op = OPCODE_DNC_SQRT and a(63) = '1') then
                  value <= ZERO_DATA;
                  done  <= '1';
                elsif op = OPCODE_DNC_DIV then
                  negative <= a(63) xor b(63);
                  power    <= exponent(a) - exponent(b) + 1023;
                  residue  <= resize(fraction(a), 64);
                  divisor  <= resize(fraction(b), 64);
                  phase    <= STATE_DIVIDE;
                else
                  negative <= '0';
                  power    <= (exponent(a) + 1023) / 2;
                  residue  <= (others => '0');
                  if a(52) = '1' then
                    radicand <= resize(fraction(a), 54);
                  else
                    radicand <= fraction(a) & '0';
                  end if;
                  phase <= STATE_ROOT;
                end if;

              when OPCODE_DNC_EXP | OPCODE_DNC_LOG =>

                negative <= '0';
                power    <= 1024;
                digit    <= 6;
                second   <= '0';
                if exponent(a) >= 1029 then
                  residue <= (others => '0');
                  term    <= (others => '0');
                else
                  residue <= shift_right(shift_left(resize(fraction(a), 64), 7), 1028 - exponent(a));
                  term    <= UNIT_Q;
                end if;
                phase <= STATE_COARSE;

              when others => phase <= STATE_IDLE;

            end case;

          when STATE_ADD =>

            value <= fp_add(lhs, rhs);
            done  <= '1';
            phase <= STATE_IDLE;

          when STATE_MULTIPLY =>

            value <= fp_mul(lhs, rhs);
            done  <= '1';
            phase <= STATE_IDLE;

          when STATE_DIVIDE | STATE_ROOT =>

            remainder := residue;
            trial     := divisor;
            if phase = STATE_ROOT then
              remainder := residue(61 downto 0) & radicand(53 downto 52);
              trial     := shift_left(term, 2) + 1;
            end if;
            next_term := shift_left(term, 1);
            if remainder >= trial then
              remainder    := remainder - trial;
              next_term(0) := '1';
            end if;
            if phase = STATE_DIVIDE then remainder := shift_left(remainder, 1); end if;
            residue                                <= remainder;
            radicand                               <= shift_left(radicand, 2);
            if digit = 0 then
              if remainder /= 0 then next_term(0) := '1'; end if;
              phase                               <= STATE_NORMALIZE;
            else
              digit <= digit - 1;
            end if;
            term <= next_term;

          when STATE_COARSE =>

            delta := shift_left(STEP_Q(1), digit);
            if residue >= delta then
              residue <= residue - delta;
              term    <= shift_right(term, to_integer(shift_left(to_unsigned(1, 7), digit)));
            end if;
            if digit = 0 then
              digit <= 2;
              phase <= STATE_DECAY;
            else
              digit <= digit - 1;
            end if;

          when STATE_DECAY | STATE_LOGARITHM =>

            next_term := term;
            delta     := STEP_Q(digit);
            if phase = STATE_DECAY then
              if residue >= delta then
                residue   <= residue - delta;
                next_term := term - shift_right(term, digit);
              end if;
            else
              trial := residue - shift_right(residue, digit);
              if trial >= UNIT_Q then
                residue   <= trial;
                next_term := term + delta;
              end if;
            end if;
            second <= not second;
            if second = '1' and digit = 54 then
              if phase = STATE_DECAY and op = OPCODE_DNC_LOG then
                residue   <= UNIT_Q + next_term;
                next_term := (others => '0');
                digit     <= 1;
                phase     <= STATE_LOGARITHM;
              else
                phase <= STATE_NORMALIZE;
              end if;
            elsif second = '1' then
              digit <= digit + 1;
            end if;
            term <= next_term;

          when STATE_NORMALIZE =>

            value <= pack_word(negative, power, term);
            done  <= '1';
            phase <= STATE_IDLE;

        end case;

      end if;
    end if;

  end process p_execute;

end architecture rtl;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_core_vhdl_pkg.all;

-- Update DNC memory, link and weighting state from the read and write head streams.

entity accelerator_addressing is
  generic (
    -- Data and control widths in bits.
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 4
  );
  port (
    -- Clock and reset inputs.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Request and completion handshake.
    start : in    std_logic;
    ready : out   std_logic;

    k_read_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
    k_read_in_k_enable : in    std_logic; -- for k in 0 to W-1

    k_read_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    k_read_out_k_enable : out   std_logic; -- for k in 0 to W-1

    beta_read_in_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)

    beta_read_out_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)

    f_read_in_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)

    f_read_out_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)

    pi_read_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
    pi_read_in_p_enable : in    std_logic; -- for p in 0 to 2

    pi_read_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    pi_read_out_p_enable : out   std_logic; -- for p in 0 to 2

    k_write_in_k_enable : in    std_logic; -- for k in 0 to W-1
    e_write_in_k_enable : in    std_logic; -- for k in 0 to W-1
    v_write_in_k_enable : in    std_logic; -- for k in 0 to W-1

    k_write_out_k_enable : out   std_logic; -- for k in 0 to W-1
    e_write_out_k_enable : out   std_logic; -- for k in 0 to W-1
    v_write_out_k_enable : out   std_logic; -- for k in 0 to W-1

    r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
    r_out_k_enable : out   std_logic; -- for k in 0 to W-1

    -- Active dimension limits for the streamed operands.
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with K_READ.
    k_read_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    beta_read_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    f_read_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    pi_read_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Input streams starting with K_WRITE.
    k_write_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    beta_write_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    e_write_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    v_write_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    ga_write_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    gw_write_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- R result stream.
    r_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_addressing;

-- Implement the addressing datapath and control logic.

architecture accelerator_addressing_architecture of accelerator_addressing is

  -- Functionality

  -- One recurrent memory step per START. Reset or a dimension change clears the history.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  -- Types

  -- Upper bound on the local dimension.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- State encoding for the controller sequence.

  type controller_fsm_t is (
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
  );

  -- Signals

  -- Controller state and working registers.
  signal current_state   : controller_fsm_t;
  signal len_r           : natural range 0 to MAX_DIM;
  signal len_n           : natural range 0 to MAX_DIM;
  signal len_w           : natural range 0 to MAX_DIM;
  signal idx_g           : natural range 0 to MAX_DIM;
  signal idx_i           : natural range 0 to MAX_DIM;
  signal idx_j           : natural range 0 to MAX_DIM;
  signal idx_k           : natural range 0 to MAX_DIM;
  signal count_k_read    : natural range 0 to MAX_DIM * MAX_DIM;
  signal pos_k_read_1    : natural range 0 to MAX_DIM;
  signal count_beta_read : natural range 0 to MAX_DIM;
  signal count_f_read    : natural range 0 to MAX_DIM;
  signal count_pi_read   : natural range 0 to MAX_DIM * 3;
  signal pos_pi_read_1   : natural range 0 to 3;
  signal count_k_write   : natural range 0 to MAX_DIM;
  signal count_e_write   : natural range 0 to MAX_DIM;
  signal count_v_write   : natural range 0 to MAX_DIM;

  -- Buffered beta write values.
  signal beta_write_buf    : dnc_word;
  signal ga_write_buf      : dnc_word;
  signal gw_write_buf      : dnc_word;
  signal retention         : dnc_word;
  signal product_int       : dnc_word;
  signal write_dot         : dnc_word;
  signal write_square      : dnc_word;
  signal write_norm        : dnc_word;
  signal write_max         : dnc_word;
  signal write_total       : dnc_word;
  signal acc_forward       : dnc_word;
  signal acc_backward      : dnc_word;
  signal read_dot          : dnc_word;
  signal read_square       : dnc_word;
  signal read_norm         : dnc_word;
  signal read_max          : dnc_word;
  signal read_total        : dnc_word;
  signal acc_readout       : dnc_word;
  signal initialized       : std_logic;
  signal k_read_buf        : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal beta_read_buf     : dnc_buffer_t(0 to MAX_DIM - 1);
  signal f_read_buf        : dnc_buffer_t(0 to MAX_DIM - 1);
  signal pi_read_buf       : dnc_buffer_t(0 to MAX_DIM * 3 - 1);
  signal k_write_buf       : dnc_buffer_t(0 to MAX_DIM - 1);
  signal e_write_buf       : dnc_buffer_t(0 to MAX_DIM - 1);
  signal v_write_buf       : dnc_buffer_t(0 to MAX_DIM - 1);
  signal memory_buf        : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal link_buf          : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal precedence_buf    : dnc_buffer_t(0 to MAX_DIM - 1);
  signal u_buf             : dnc_buffer_t(0 to MAX_DIM - 1);
  signal write_buf         : dnc_buffer_t(0 to MAX_DIM - 1);
  signal read_buf          : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal write_content_buf : dnc_buffer_t(0 to MAX_DIM - 1);
  signal read_content_buf  : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal forward_buf       : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal backward_buf      : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);
  signal alloc_buf         : dnc_buffer_t(0 to MAX_DIM - 1);
  signal write_score       : dnc_buffer_t(0 to MAX_DIM - 1);
  signal read_score        : dnc_buffer_t(0 to MAX_DIM * MAX_DIM - 1);

  -- Hold the controller indices until all operations in this state retire.
  signal op        : dnc_operation_t;
  signal stage     : natural range 0 to 6;
  signal operand_a : dnc_word;
  signal operand_b : dnc_word;
  signal result    : dnc_word;
  signal term      : dnc_buffer_t(0 to 5);
  signal completed : std_logic;

begin

  -- Share the arithmetic datapath across operation phases.
  u_operator : entity work.accelerator_dnc_operator
    port map (clk, rst, op, operand_a, operand_b, completed, result);

  -- Advance the datapath through the operation phases.
  p_sequencer : process (clk)
  begin

    if rising_edge(clk) then
      if rst = '0' or op = OPCODE_DNC_IDLE then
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

      when STATE_USAGE_RETAIN =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= f_read_buf(idx_i); operand_b <= read_buf((idx_i * len_n + idx_j));

          when 1 => op <= OPCODE_DNC_SUB; operand_a <= ONE_DATA; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_MUL; operand_a <= retention; operand_b <= term(1);

          when others => null;

        end case;

      when STATE_USAGE_UPDATE =>

        case stage is

          when 0 => op <= OPCODE_DNC_ADD; operand_a <= u_buf(idx_j); operand_b <= write_buf(idx_j);

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= u_buf(idx_j); operand_b <= write_buf(idx_j);

          when 2 => op <= OPCODE_DNC_SUB; operand_a <= term(0); operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_MUL; operand_a <= term(2); operand_b <= retention;

          when others => null;

        end case;

      when STATE_ALLOCATION_PRODUCT =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= product_int; operand_b <= u_buf(idx_k);

          when others => null;

        end case;

      when STATE_ALLOCATION_STORE =>

        case stage is

          when 0 => op <= OPCODE_DNC_SUB; operand_a <= ONE_DATA; operand_b <= u_buf(idx_j);

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= term(0); operand_b <= product_int;

          when others => null;

        end case;

      when STATE_WRITE_COSINE =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= k_write_buf(idx_k); operand_b <= memory_buf((idx_j * len_w + idx_k));

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= write_dot; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_MUL; operand_a <= k_write_buf(idx_k); operand_b <= k_write_buf(idx_k);

          when 3 => op <= OPCODE_DNC_ADD; operand_a <= write_square; operand_b <= term(2);

          when 4 => op <= OPCODE_DNC_MUL; operand_a <= memory_buf((idx_j * len_w + idx_k)); operand_b <= memory_buf((idx_j * len_w + idx_k));

          when 5 => op <= OPCODE_DNC_ADD; operand_a <= write_norm; operand_b <= term(4);

          when others => null;

        end case;

      when STATE_WRITE_STORE =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= write_square; operand_b <= write_norm;

          when 1 => op <= OPCODE_DNC_SQRT; operand_a <= term(0);

          when 2 => op <= OPCODE_DNC_DIV; operand_a <= write_dot; operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_MUL; operand_a <= beta_write_buf; operand_b <= term(2);

          when others => null;

        end case;

      when STATE_WRITE_EXPONENT =>

        case stage is

          when 0 => op <= OPCODE_DNC_SUB; operand_a <= write_max; operand_b <= write_score(idx_j);

          when 1 => op <= OPCODE_DNC_EXP; operand_a <= term(0);

          when others => null;

        end case;

      when STATE_WRITE_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_ADD; operand_a <= write_total; operand_b <= write_score(idx_j);

          when others => null;

        end case;

      when STATE_WRITE_DIVIDE =>

        case stage is

          when 0 => op <= OPCODE_DNC_DIV; operand_a <= write_score(idx_j); operand_b <= write_total;

          when others => null;

        end case;

      when STATE_WRITE_WEIGHT =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= ga_write_buf; operand_b <= alloc_buf(idx_j);

          when 1 => op <= OPCODE_DNC_SUB; operand_a <= ONE_DATA; operand_b <= ga_write_buf;

          when 2 => op <= OPCODE_DNC_MUL; operand_a <= term(1); operand_b <= write_content_buf(idx_j);

          when 3 => op <= OPCODE_DNC_ADD; operand_a <= term(0); operand_b <= term(2);

          when 4 => op <= OPCODE_DNC_MUL; operand_a <= gw_write_buf; operand_b <= term(3);

          when others => null;

        end case;

      when STATE_WRITE_MEMORY =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= write_buf(idx_j); operand_b <= e_write_buf(idx_k);

          when 1 => op <= OPCODE_DNC_SUB; operand_a <= ONE_DATA; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_MUL; operand_a <= memory_buf((idx_j * len_w + idx_k)); operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_MUL; operand_a <= write_buf(idx_j); operand_b <= v_write_buf(idx_k);

          when 4 => op <= OPCODE_DNC_ADD; operand_a <= term(2); operand_b <= term(3);

          when others => null;

        end case;

      when STATE_LINKS =>

        case stage is

          when 0 => op <= OPCODE_DNC_SUB; operand_a <= ONE_DATA; operand_b <= write_buf(idx_g);

          when 1 => op <= OPCODE_DNC_SUB; operand_a <= term(0); operand_b <= write_buf(idx_j);

          when 2 => op <= OPCODE_DNC_MUL; operand_a <= term(1); operand_b <= link_buf((idx_g * len_n + idx_j));

          when 3 => op <= OPCODE_DNC_MUL; operand_a <= write_buf(idx_g); operand_b <= precedence_buf(idx_j);

          when 4 => op <= OPCODE_DNC_ADD; operand_a <= term(2); operand_b <= term(3);

          when others => null;

        end case;

      when STATE_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_ADD; operand_a <= write_total; operand_b <= write_buf(idx_j);

          when others => null;

        end case;

      when STATE_PRECEDENCE =>

        case stage is

          when 0 => op <= OPCODE_DNC_SUB; operand_a <= ONE_DATA; operand_b <= write_total;

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= term(0); operand_b <= precedence_buf(idx_j);

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= term(1); operand_b <= write_buf(idx_j);

          when others => null;

        end case;

      when STATE_FORWARD_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= link_buf((idx_j * len_n + idx_g)); operand_b <= read_buf((idx_i * len_n + idx_g));

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= acc_forward; operand_b <= term(0);

          when others => null;

        end case;

      when STATE_BACKWARD_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= link_buf((idx_g * len_n + idx_j)); operand_b <= read_buf((idx_i * len_n + idx_g));

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= acc_backward; operand_b <= term(0);

          when others => null;

        end case;

      when STATE_READ_COSINE =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= k_read_buf((idx_i * len_w + idx_k)); operand_b <= memory_buf((idx_j * len_w + idx_k));

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= read_dot; operand_b <= term(0);

          when 2 => op <= OPCODE_DNC_MUL; operand_a <= k_read_buf((idx_i * len_w + idx_k)); operand_b <= k_read_buf((idx_i * len_w + idx_k));

          when 3 => op <= OPCODE_DNC_ADD; operand_a <= read_square; operand_b <= term(2);

          when 4 => op <= OPCODE_DNC_MUL; operand_a <= memory_buf((idx_j * len_w + idx_k)); operand_b <= memory_buf((idx_j * len_w + idx_k));

          when 5 => op <= OPCODE_DNC_ADD; operand_a <= read_norm; operand_b <= term(4);

          when others => null;

        end case;

      when STATE_READ_STORE =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= read_square; operand_b <= read_norm;

          when 1 => op <= OPCODE_DNC_SQRT; operand_a <= term(0);

          when 2 => op <= OPCODE_DNC_DIV; operand_a <= read_dot; operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_MUL; operand_a <= beta_read_buf(idx_i); operand_b <= term(2);

          when others => null;

        end case;

      when STATE_READ_SOFTMAX_EXPONENT =>

        case stage is

          when 0 => op <= OPCODE_DNC_SUB; operand_a <= read_max; operand_b <= read_score((idx_i * len_n + idx_j));

          when 1 => op <= OPCODE_DNC_EXP; operand_a <= term(0);

          when others => null;

        end case;

      when STATE_READ_SOFTMAX_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_ADD; operand_a <= read_total; operand_b <= read_score((idx_i * len_n + idx_j));

          when others => null;

        end case;

      when STATE_READ_SOFTMAX_DIVIDE =>

        case stage is

          when 0 => op <= OPCODE_DNC_DIV; operand_a <= read_score((idx_i * len_n + idx_j)); operand_b <= read_total;

          when others => null;

        end case;

      when STATE_READ_WEIGHT =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= pi_read_buf((idx_i * 3 + 0)); operand_b <= backward_buf((idx_i * len_n + idx_j));

          when 1 => op <= OPCODE_DNC_MUL; operand_a <= pi_read_buf((idx_i * 3 + 1)); operand_b <= read_content_buf((idx_i * len_n + idx_j));

          when 2 => op <= OPCODE_DNC_ADD; operand_a <= term(0); operand_b <= term(1);

          when 3 => op <= OPCODE_DNC_MUL; operand_a <= pi_read_buf((idx_i * 3 + 2)); operand_b <= forward_buf((idx_i * len_n + idx_j));

          when 4 => op <= OPCODE_DNC_ADD; operand_a <= term(2); operand_b <= term(3);

          when others => null;

        end case;

      when STATE_READOUT_SUM =>

        case stage is

          when 0 => op <= OPCODE_DNC_MUL; operand_a <= read_buf((idx_i * len_n + idx_j)); operand_b <= memory_buf((idx_j * len_w + idx_k));

          when 1 => op <= OPCODE_DNC_ADD; operand_a <= acc_readout; operand_b <= term(0);

          when others => null;

        end case;

      when others => null;

    end case;

  end process p_operands;

  -- Sequence the addressing datapath and completion handshake.
  p_control : process (clk)
  begin

    if rising_edge(clk) then
      ready                <= '0';
      k_read_out_i_enable  <= '0';
      k_read_out_k_enable  <= '0';
      beta_read_out_enable <= '0';
      f_read_out_enable    <= '0';
      pi_read_out_i_enable <= '0';
      pi_read_out_p_enable <= '0';
      k_write_out_k_enable <= '0';
      e_write_out_k_enable <= '0';
      v_write_out_k_enable <= '0';
      r_out_i_enable       <= '0';
      r_out_k_enable       <= '0';
      if rst = '0' then
        current_state   <= STATE_STARTER;
        r_out           <= ZERO_DATA;
        idx_g           <= 0;
        idx_i           <= 0;
        idx_j           <= 0;
        idx_k           <= 0;
        initialized     <= '0';
        len_r           <= 0;
        len_n           <= 0;
        len_w           <= 0;
        count_k_read    <= 0;
        pos_k_read_1    <= 0;
        count_beta_read <= 0;
        count_f_read    <= 0;
        count_pi_read   <= 0;
        pos_pi_read_1   <= 0;
        count_k_write   <= 0;
        count_e_write   <= 0;
        count_v_write   <= 0;
      elsif op = OPCODE_DNC_IDLE then

        case current_state is

          when STATE_STARTER =>

            if (start = '1') then
              len_r <= to_integer(unsigned(size_r_in));
              len_n <= to_integer(unsigned(size_n_in));
              len_w <= to_integer(unsigned(size_w_in));
              idx_g <= 0;
              idx_i <= 0;
              idx_j <= 0;
              idx_k <= 0;
              if (len_r /= to_integer(unsigned(size_r_in)) or len_n /= to_integer(unsigned(size_n_in)) or len_w /= to_integer(unsigned(size_w_in))) then
                initialized <= '0';
              end if;
              if (to_integer(unsigned(size_r_in)) = 0 or to_integer(unsigned(size_n_in)) = 0 or to_integer(unsigned(size_w_in)) = 0) then
                ready <= '1';
              else
                count_k_read         <= 0;
                pos_k_read_1         <= 0;
                k_read_out_i_enable  <= '1';
                k_read_out_k_enable  <= '1';
                count_beta_read      <= 0;
                beta_read_out_enable <= '1';
                count_f_read         <= 0;
                f_read_out_enable    <= '1';
                count_pi_read        <= 0;
                pos_pi_read_1        <= 0;
                pi_read_out_i_enable <= '1';
                pi_read_out_p_enable <= '1';
                count_k_write        <= 0;
                k_write_out_k_enable <= '1';
                count_e_write        <= 0;
                e_write_out_k_enable <= '1';
                count_v_write        <= 0;
                v_write_out_k_enable <= '1';
                beta_write_buf       <= beta_write_in;
                ga_write_buf         <= ga_write_in;
                gw_write_buf         <= gw_write_in;
                current_state        <= STATE_INPUT;
              end if;
            end if;

          when STATE_INPUT =>

            if (count_k_read < len_r * len_w and k_read_in_k_enable = '1' and (k_read_in_i_enable = '1' or pos_k_read_1 /= 0)) then
              k_read_buf(count_k_read) <= k_read_in;
              count_k_read             <= count_k_read + 1;
              if (count_k_read + 1 < len_r * len_w) then
                if (pos_k_read_1 + 1 = len_w) then
                  k_read_out_i_enable <= '1';
                end if;
                k_read_out_k_enable <= '1';
              end if;
              if (pos_k_read_1 + 1 = len_w) then
                pos_k_read_1 <= 0;
              else
                pos_k_read_1 <= pos_k_read_1 + 1;
              end if;
            end if;
            if (count_beta_read < len_r and beta_read_in_enable = '1') then
              beta_read_buf(count_beta_read) <= beta_read_in;
              count_beta_read                <= count_beta_read + 1;
              if (count_beta_read + 1 < len_r) then
                beta_read_out_enable <= '1';
              end if;
            end if;
            if (count_f_read < len_r and f_read_in_enable = '1') then
              f_read_buf(count_f_read) <= f_read_in;
              count_f_read             <= count_f_read + 1;
              if (count_f_read + 1 < len_r) then
                f_read_out_enable <= '1';
              end if;
            end if;
            if (count_pi_read < len_r * 3 and pi_read_in_p_enable = '1' and (pi_read_in_i_enable = '1' or pos_pi_read_1 /= 0)) then
              pi_read_buf(count_pi_read) <= pi_read_in;
              count_pi_read              <= count_pi_read + 1;
              if (count_pi_read + 1 < len_r * 3) then
                if (pos_pi_read_1 + 1 = 3) then
                  pi_read_out_i_enable <= '1';
                end if;
                pi_read_out_p_enable <= '1';
              end if;
              if (pos_pi_read_1 + 1 = 3) then
                pos_pi_read_1 <= 0;
              else
                pos_pi_read_1 <= pos_pi_read_1 + 1;
              end if;
            end if;
            if (count_k_write < len_w and k_write_in_k_enable = '1') then
              k_write_buf(count_k_write) <= k_write_in;
              count_k_write              <= count_k_write + 1;
              if (count_k_write + 1 < len_w) then
                k_write_out_k_enable <= '1';
              end if;
            end if;
            if (count_e_write < len_w and e_write_in_k_enable = '1') then
              e_write_buf(count_e_write) <= e_write_in;
              count_e_write              <= count_e_write + 1;
              if (count_e_write + 1 < len_w) then
                e_write_out_k_enable <= '1';
              end if;
            end if;
            if (count_v_write < len_w and v_write_in_k_enable = '1') then
              v_write_buf(count_v_write) <= v_write_in;
              count_v_write              <= count_v_write + 1;
              if (count_v_write + 1 < len_w) then
                v_write_out_k_enable <= '1';
              end if;
            end if;
            if (count_k_read = len_r * len_w and count_beta_read = len_r and count_f_read = len_r and count_pi_read = len_r * 3 and count_k_write = len_w and count_e_write = len_w and count_v_write = len_w) then
              current_state <= STATE_INIT_MEMORY;
            end if;

          when STATE_INIT_MEMORY =>

            if (initialized = '0') then
              memory_buf((idx_j * len_w + idx_k)) <= ZERO_DATA;
            end if;
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_j + 1 = len_n) then
                idx_j         <= 0;
                current_state <= STATE_INIT_LINKS;
              else
                idx_j <= idx_j + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_INIT_LINKS =>

            if (initialized = '0') then
              link_buf((idx_j * len_n + idx_g)) <= ZERO_DATA;
            end if;
            if (idx_g + 1 = len_n) then
              idx_g <= 0;
              if (idx_j + 1 = len_n) then
                idx_j         <= 0;
                current_state <= STATE_INIT_USAGE;
              else
                idx_j <= idx_j + 1;
              end if;
            else
              idx_g <= idx_g + 1;
            end if;

          when STATE_INIT_USAGE =>

            if (initialized = '0') then
              u_buf(idx_j)          <= ZERO_DATA;
              write_buf(idx_j)      <= ZERO_DATA;
              precedence_buf(idx_j) <= ZERO_DATA;
            end if;
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_INIT_READ;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_INIT_READ =>

            if (initialized = '0') then
              read_buf((idx_i * len_n + idx_j)) <= ZERO_DATA;
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_USAGE_START;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_USAGE_START =>

            -- Retain usage according to the previous read and write weights.
            retention     <= ONE_DATA;
            current_state <= STATE_USAGE_RETAIN;

          when STATE_USAGE_RETAIN =>

            retention <= term(2);
            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_USAGE_UPDATE;
            else
              idx_i <= idx_i + 1;
            end if;

          when STATE_USAGE_UPDATE =>

            u_buf(idx_j) <= term(3);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_ALLOCATION_START;
            else
              idx_j         <= idx_j + 1;
              current_state <= STATE_USAGE_START;
            end if;

          when STATE_ALLOCATION_START =>

            -- Multiply preceding usages directly, with stable tie breaking.
            product_int   <= ONE_DATA;
            current_state <= STATE_ALLOCATION_PRODUCT;

          when STATE_ALLOCATION_PRODUCT =>

            if (fp_less(u_buf(idx_k), u_buf(idx_j)) or (u_buf(idx_k) = u_buf(idx_j) and idx_k < idx_j)) then
              product_int <= term(0);
            end if;
            if (idx_k + 1 = len_n) then
              idx_k         <= 0;
              current_state <= STATE_ALLOCATION_STORE;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_ALLOCATION_STORE =>

            alloc_buf(idx_j) <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_START;
            else
              idx_j         <= idx_j + 1;
              current_state <= STATE_ALLOCATION_START;
            end if;

          when STATE_WRITE_START =>

            -- Content score = strength times cosine similarity.
            write_dot     <= ZERO_DATA;
            write_square  <= ZERO_DATA;
            write_norm    <= ZERO_DATA;
            current_state <= STATE_WRITE_COSINE;

          when STATE_WRITE_COSINE =>

            write_dot    <= term(1);
            write_square <= term(3);
            write_norm   <= term(5);
            if (idx_k + 1 = len_w) then
              idx_k         <= 0;
              current_state <= STATE_WRITE_STORE;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_WRITE_STORE =>

            write_score(idx_j) <= term(3);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_FIRST;
            else
              idx_j         <= idx_j + 1;
              current_state <= STATE_WRITE_START;
            end if;

          when STATE_WRITE_FIRST =>

            write_max     <= write_score(0);
            write_total   <= ZERO_DATA;
            current_state <= STATE_WRITE_MAXIMUM;

          when STATE_WRITE_MAXIMUM =>

            if (fp_less(write_max, write_score(idx_j))) then
              write_max <= write_score(idx_j);
            end if;
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_EXPONENT;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_WRITE_EXPONENT =>

            write_score(idx_j) <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_SUM;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_WRITE_SUM =>

            write_total <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_DIVIDE;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_WRITE_DIVIDE =>

            write_content_buf(idx_j) <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_WEIGHT;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_WRITE_WEIGHT =>

            write_buf(idx_j) <= term(4);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_WRITE_MEMORY;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_WRITE_MEMORY =>

            memory_buf((idx_j * len_w + idx_k)) <= term(4);
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_j + 1 = len_n) then
                idx_j         <= 0;
                current_state <= STATE_LINKS;
              else
                idx_j <= idx_j + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_LINKS =>

            -- Use the previous precedence vector, then advance it.
            if (idx_g = idx_j) then
              link_buf((idx_g * len_n + idx_j)) <= ZERO_DATA;
            else
              link_buf((idx_g * len_n + idx_j)) <= term(4);
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_g + 1 = len_n) then
                idx_g         <= 0;
                current_state <= STATE_CLEAR;
              else
                idx_g <= idx_g + 1;
              end if;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_CLEAR =>

            write_total   <= ZERO_DATA;
            current_state <= STATE_SUM;

          when STATE_SUM =>

            write_total <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_PRECEDENCE;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_PRECEDENCE =>

            precedence_buf(idx_j) <= term(2);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_FORWARD_START;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_FORWARD_START =>

            acc_forward   <= ZERO_DATA;
            current_state <= STATE_FORWARD_SUM;

          when STATE_FORWARD_SUM =>

            acc_forward <= term(1);
            if (idx_g + 1 = len_n) then
              idx_g         <= 0;
              current_state <= STATE_FORWARD_STORE;
            else
              idx_g <= idx_g + 1;
            end if;

          when STATE_FORWARD_STORE =>

            forward_buf((idx_i * len_n + idx_j)) <= acc_forward;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_BACKWARD_START;
              else
                idx_i         <= idx_i + 1;
                current_state <= STATE_FORWARD_START;
              end if;
            else
              idx_j         <= idx_j + 1;
              current_state <= STATE_FORWARD_START;
            end if;

          when STATE_BACKWARD_START =>

            acc_backward  <= ZERO_DATA;
            current_state <= STATE_BACKWARD_SUM;

          when STATE_BACKWARD_SUM =>

            acc_backward <= term(1);
            if (idx_g + 1 = len_n) then
              idx_g         <= 0;
              current_state <= STATE_BACKWARD_STORE;
            else
              idx_g <= idx_g + 1;
            end if;

          when STATE_BACKWARD_STORE =>

            backward_buf((idx_i * len_n + idx_j)) <= acc_backward;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_READ_START;
              else
                idx_i         <= idx_i + 1;
                current_state <= STATE_BACKWARD_START;
              end if;
            else
              idx_j         <= idx_j + 1;
              current_state <= STATE_BACKWARD_START;
            end if;

          when STATE_READ_START =>

            -- Content score = strength times cosine similarity.
            read_dot      <= ZERO_DATA;
            read_square   <= ZERO_DATA;
            read_norm     <= ZERO_DATA;
            current_state <= STATE_READ_COSINE;

          when STATE_READ_COSINE =>

            read_dot    <= term(1);
            read_square <= term(3);
            read_norm   <= term(5);
            if (idx_k + 1 = len_w) then
              idx_k         <= 0;
              current_state <= STATE_READ_STORE;
            else
              idx_k <= idx_k + 1;
            end if;

          when STATE_READ_STORE =>

            read_score((idx_i * len_n + idx_j)) <= term(3);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_READ_SOFTMAX_FIRST;
              else
                idx_i         <= idx_i + 1;
                current_state <= STATE_READ_START;
              end if;
            else
              idx_j         <= idx_j + 1;
              current_state <= STATE_READ_START;
            end if;

          when STATE_READ_SOFTMAX_FIRST =>

            read_max      <= read_score((idx_i * len_n + 0));
            read_total    <= ZERO_DATA;
            current_state <= STATE_READ_SOFTMAX_MAXIMUM;

          when STATE_READ_SOFTMAX_MAXIMUM =>

            if (fp_less(read_max, read_score((idx_i * len_n + idx_j)))) then
              read_max <= read_score((idx_i * len_n + idx_j));
            end if;
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_EXPONENT;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_READ_SOFTMAX_EXPONENT =>

            read_score((idx_i * len_n + idx_j)) <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_SUM;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_READ_SOFTMAX_SUM =>

            read_total <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_DIVIDE;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_READ_SOFTMAX_DIVIDE =>

            read_content_buf((idx_i * len_n + idx_j)) <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_READ_SOFTMAX_NEXT;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_READ_SOFTMAX_NEXT =>

            if (idx_i + 1 = len_r) then
              idx_i         <= 0;
              current_state <= STATE_READ_WEIGHT;
            else
              idx_i         <= idx_i + 1;
              current_state <= STATE_READ_SOFTMAX_FIRST;
            end if;

          when STATE_READ_WEIGHT =>

            read_buf((idx_i * len_n + idx_j)) <= term(4);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_COMMIT;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_COMMIT =>

            initialized   <= '1';
            current_state <= STATE_READOUT_START;

          when STATE_READOUT_START =>

            acc_readout   <= ZERO_DATA;
            current_state <= STATE_READOUT_SUM;

          when STATE_READOUT_SUM =>

            acc_readout <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j         <= 0;
              current_state <= STATE_READOUT_STORE;
            else
              idx_j <= idx_j + 1;
            end if;

          when STATE_READOUT_STORE =>

            r_out <= acc_readout;
            if (idx_k = 0) then
              r_out_i_enable <= '1';
            end if;
            r_out_k_enable <= '1';
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_i + 1 = len_r) then
                idx_i         <= 0;
                current_state <= STATE_STARTER;
                ready         <= '1';
              else
                idx_i         <= idx_i + 1;
                current_state <= STATE_READOUT_START;
              end if;
            else
              idx_k         <= idx_k + 1;
              current_state <= STATE_READOUT_START;
            end if;

          when others => current_state <= STATE_STARTER;

        end case;

      end if;
    end if;

  end process p_control;

end architecture accelerator_addressing_architecture;
