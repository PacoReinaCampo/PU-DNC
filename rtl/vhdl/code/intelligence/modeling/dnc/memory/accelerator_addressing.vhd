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
entity accelerator_dnc_operator is
  port (
    clk, rst_n : in std_logic;
    op : in dnc_operation;
    a, b : in dnc_word;
    done : out std_logic;
    value : out dnc_word
    );
end entity;

architecture rtl of accelerator_dnc_operator is
  type phase_t is (IDLE, ADD, MULTIPLY, DIVIDE, ROOT, COARSE, DECAY, LOGARITHM, NORMALIZE);
  signal phase : phase_t;
  signal lhs, rhs : dnc_word;
  signal residue, term, divisor : magnitude;
  signal radicand : unsigned(53 downto 0);
  signal digit : natural range 0 to 55;
  signal second, negative : std_logic;
  signal power : integer range -4096 to 4095;
begin
  execute : process(clk)
    variable trial, remainder, next_term, delta : magnitude;
  begin
    if rising_edge(clk) then
      done <= '0';
      if rst_n = '0' then
        phase <= IDLE;
      elsif done = '0' then
        case phase is
          when IDLE =>
            lhs <= a;
            rhs <= b;
            if op = DNC_SUB then rhs(63) <= not b(63); end if;
            case op is
              when DNC_ADD | DNC_SUB => phase <= ADD;
              when DNC_MUL => phase <= MULTIPLY;
              when DNC_DIV | DNC_SQRT =>
                digit <= 55;
                term <= (others => '0');
                if exponent(a) = 0 or (op = DNC_DIV and exponent(b) = 0) or
                   (op = DNC_SQRT and a(63) = '1') then
                  value <= ZERO_DATA;
                  done <= '1';
                elsif op = DNC_DIV then
                  negative <= a(63) xor b(63);
                  power <= exponent(a) - exponent(b) + 1023;
                  residue <= resize(fraction(a), 64);
                  divisor <= resize(fraction(b), 64);
                  phase <= DIVIDE;
                else
                  negative <= '0';
                  power <= (exponent(a) + 1023) / 2;
                  residue <= (others => '0');
                  if a(52) = '1' then
                    radicand <= resize(fraction(a), 54);
                  else
                    radicand <= fraction(a) & '0';
                  end if;
                  phase <= ROOT;
                end if;
              when DNC_EXP | DNC_LOG =>
                negative <= '0';
                power <= 1024;
                digit <= 6;
                second <= '0';
                if exponent(a) >= 1029 then
                  residue <= (others => '0');
                  term <= (others => '0');
                else
                  residue <= shift_right(shift_left(resize(fraction(a), 64), 7), 1028 - exponent(a));
                  term <= unit_q;
                end if;
                phase <= COARSE;
              when others => phase <= IDLE;
            end case;
          when ADD =>
            value <= fp_add(lhs, rhs);
            done <= '1';
            phase <= IDLE;
          when MULTIPLY =>
            value <= fp_mul(lhs, rhs);
            done <= '1';
            phase <= IDLE;
          when DIVIDE | ROOT =>
            remainder := residue;
            trial := divisor;
            if phase = ROOT then
              remainder := residue(61 downto 0) & radicand(53 downto 52);
              trial := shift_left(term, 2) + 1;
            end if;
            next_term := shift_left(term, 1);
            if remainder >= trial then
              remainder := remainder - trial;
              next_term(0) := '1';
            end if;
            if phase = DIVIDE then remainder := shift_left(remainder, 1); end if;
            residue <= remainder;
            radicand <= shift_left(radicand, 2);
            if digit = 0 then
              if remainder /= 0 then next_term(0) := '1'; end if;
              phase <= NORMALIZE;
            else
              digit <= digit - 1;
            end if;
            term <= next_term;
          when COARSE =>
            delta := shift_left(step_q(1), digit);
            if residue >= delta then
              residue <= residue - delta;
              term <= shift_right(term, to_integer(shift_left(to_unsigned(1, 7), digit)));
            end if;
            if digit = 0 then
              digit <= 2;
              phase <= DECAY;
            else
              digit <= digit - 1;
            end if;
          when DECAY | LOGARITHM =>
            next_term := term;
            delta := step_q(digit);
            if phase = DECAY then
              if residue >= delta then
                residue <= residue - delta;
                next_term := term - shift_right(term, digit);
              end if;
            else
              trial := residue - shift_right(residue, digit);
              if trial >= unit_q then
                residue <= trial;
                next_term := term + delta;
              end if;
            end if;
            second <= not second;
            if second = '1' and digit = 54 then
              if phase = DECAY and op = DNC_LOG then
                residue <= unit_q + next_term;
                next_term := (others => '0');
                digit <= 1;
                phase <= LOGARITHM;
              else
                phase <= NORMALIZE;
              end if;
            elsif second = '1' then
              digit <= digit + 1;
            end if;
            term <= next_term;
          when NORMALIZE =>
            value <= pack_word(negative, power, term);
            done <= '1';
            phase <= IDLE;
        end case;
      end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.accelerator_arithmetic_vhdl_pkg.all;
use work.accelerator_core_vhdl_pkg.all;

entity accelerator_addressing is
  generic (
    DATA_SIZE    : integer := 64;
    CONTROL_SIZE : integer := 4
    );
  port (
    -- GLOBAL
    CLK : in std_logic;
    RST : in std_logic;

    -- CONTROL
    START : in  std_logic;
    READY : out std_logic;

    K_READ_IN_I_ENABLE : in std_logic;  -- for i in 0 to R-1 (read heads flow)
    K_READ_IN_K_ENABLE : in std_logic;  -- for k in 0 to W-1

    K_READ_OUT_I_ENABLE : out std_logic;  -- for i in 0 to R-1 (read heads flow)
    K_READ_OUT_K_ENABLE : out std_logic;  -- for k in 0 to W-1

    BETA_READ_IN_ENABLE : in std_logic;  -- for i in 0 to R-1 (read heads flow)

    BETA_READ_OUT_ENABLE : out std_logic;  -- for i in 0 to R-1 (read heads flow)

    F_READ_IN_ENABLE : in std_logic;    -- for i in 0 to R-1 (read heads flow)

    F_READ_OUT_ENABLE : out std_logic;  -- for i in 0 to R-1 (read heads flow)

    PI_READ_IN_I_ENABLE : in std_logic;  -- for i in 0 to R-1 (read heads flow)
    PI_READ_IN_P_ENABLE : in std_logic;  -- for p in 0 to 2

    PI_READ_OUT_I_ENABLE : out std_logic;  -- for i in 0 to R-1 (read heads flow)
    PI_READ_OUT_P_ENABLE : out std_logic;  -- for p in 0 to 2

    K_WRITE_IN_K_ENABLE : in std_logic;  -- for k in 0 to W-1
    E_WRITE_IN_K_ENABLE : in std_logic;  -- for k in 0 to W-1
    V_WRITE_IN_K_ENABLE : in std_logic;  -- for k in 0 to W-1

    K_WRITE_OUT_K_ENABLE : out std_logic;  -- for k in 0 to W-1
    E_WRITE_OUT_K_ENABLE : out std_logic;  -- for k in 0 to W-1
    V_WRITE_OUT_K_ENABLE : out std_logic;  -- for k in 0 to W-1

    R_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
    R_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

    -- DATA
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    K_READ_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
    BETA_READ_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
    F_READ_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
    PI_READ_IN   : in std_logic_vector(DATA_SIZE-1 downto 0);

    K_WRITE_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
    BETA_WRITE_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
    E_WRITE_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
    V_WRITE_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
    GA_WRITE_IN   : in std_logic_vector(DATA_SIZE-1 downto 0);
    GW_WRITE_IN   : in std_logic_vector(DATA_SIZE-1 downto 0);

    R_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
    );
end accelerator_addressing;

architecture accelerator_addressing_architecture of accelerator_addressing is

  ------------------------------------------------------------------------------
  -- Functionality
  ------------------------------------------------------------------------------

  -- One recurrent memory step per START. Reset or a dimension change clears the history.
  -- Dimensions and scalar inputs are latched on START. Each request accepts one sample.

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------

  constant MAX_DIM : positive := 2**CONTROL_SIZE-1;
  type controller_fsm is (
    STARTER_STATE,
    INPUT_STATE,
    INIT_MEMORY_STATE,
    INIT_LINKS_STATE,
    INIT_USAGE_STATE,
    INIT_READ_STATE,
    USAGE_START_STATE,
    USAGE_RETAIN_STATE,
    USAGE_UPDATE_STATE,
    ALLOCATION_START_STATE,
    ALLOCATION_PRODUCT_STATE,
    ALLOCATION_STORE_STATE,
    WRITE_START_STATE,
    WRITE_COSINE_STATE,
    WRITE_STORE_STATE,
    WRITE_FIRST_STATE,
    WRITE_MAXIMUM_STATE,
    WRITE_EXPONENT_STATE,
    WRITE_SUM_STATE,
    WRITE_DIVIDE_STATE,
    WRITE_WEIGHT_STATE,
    WRITE_MEMORY_STATE,
    LINKS_STATE,
    CLEAR_STATE,
    SUM_STATE,
    PRECEDENCE_STATE,
    FORWARD_START_STATE,
    FORWARD_SUM_STATE,
    FORWARD_STORE_STATE,
    BACKWARD_START_STATE,
    BACKWARD_SUM_STATE,
    BACKWARD_STORE_STATE,
    READ_START_STATE,
    READ_COSINE_STATE,
    READ_STORE_STATE,
    READ_SOFTMAX_FIRST_STATE,
    READ_SOFTMAX_MAXIMUM_STATE,
    READ_SOFTMAX_EXPONENT_STATE,
    READ_SOFTMAX_SUM_STATE,
    READ_SOFTMAX_DIVIDE_STATE,
    READ_SOFTMAX_NEXT_STATE,
    READ_WEIGHT_STATE,
    COMMIT_STATE,
    READOUT_START_STATE,
    READOUT_SUM_STATE,
    READOUT_STORE_STATE
    );

  ------------------------------------------------------------------------------
  -- Signals
  ------------------------------------------------------------------------------

  signal state : controller_fsm;
  signal len_r : natural range 0 to MAX_DIM;
  signal len_n : natural range 0 to MAX_DIM;
  signal len_w : natural range 0 to MAX_DIM;
  signal idx_g : natural range 0 to MAX_DIM;
  signal idx_i : natural range 0 to MAX_DIM;
  signal idx_j : natural range 0 to MAX_DIM;
  signal idx_k : natural range 0 to MAX_DIM;
  signal count_k_read : natural range 0 to MAX_DIM*MAX_DIM;
  signal pos_k_read_1 : natural range 0 to MAX_DIM;
  signal count_beta_read : natural range 0 to MAX_DIM;
  signal count_f_read : natural range 0 to MAX_DIM;
  signal count_pi_read : natural range 0 to MAX_DIM*3;
  signal pos_pi_read_1 : natural range 0 to 3;
  signal count_k_write : natural range 0 to MAX_DIM;
  signal count_e_write : natural range 0 to MAX_DIM;
  signal count_v_write : natural range 0 to MAX_DIM;

  signal beta_write_buf : dnc_word;
  signal ga_write_buf : dnc_word;
  signal gw_write_buf : dnc_word;
  signal retention : dnc_word;
  signal product_int : dnc_word;
  signal write_dot : dnc_word;
  signal write_square : dnc_word;
  signal write_norm : dnc_word;
  signal write_max : dnc_word;
  signal write_total : dnc_word;
  signal acc_forward : dnc_word;
  signal acc_backward : dnc_word;
  signal read_dot : dnc_word;
  signal read_square : dnc_word;
  signal read_norm : dnc_word;
  signal read_max : dnc_word;
  signal read_total : dnc_word;
  signal acc_readout : dnc_word;
  signal initialized : std_logic;
  signal k_read_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal beta_read_buf : dnc_buffer(0 to MAX_DIM-1);
  signal f_read_buf : dnc_buffer(0 to MAX_DIM-1);
  signal pi_read_buf : dnc_buffer(0 to MAX_DIM*3-1);
  signal k_write_buf : dnc_buffer(0 to MAX_DIM-1);
  signal e_write_buf : dnc_buffer(0 to MAX_DIM-1);
  signal v_write_buf : dnc_buffer(0 to MAX_DIM-1);
  signal memory_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal link_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal precedence_buf : dnc_buffer(0 to MAX_DIM-1);
  signal u_buf : dnc_buffer(0 to MAX_DIM-1);
  signal write_buf : dnc_buffer(0 to MAX_DIM-1);
  signal read_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal write_content_buf : dnc_buffer(0 to MAX_DIM-1);
  signal read_content_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal forward_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal backward_buf : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);
  signal alloc_buf : dnc_buffer(0 to MAX_DIM-1);
  signal write_score : dnc_buffer(0 to MAX_DIM-1);
  signal read_score : dnc_buffer(0 to MAX_DIM*MAX_DIM-1);

  -- Hold the controller indices until all operations in this state retire.
  signal op : dnc_operation;
  signal stage : natural range 0 to 6;
  signal operand_a, operand_b, result : dnc_word;
  signal term : dnc_buffer(0 to 5);
  signal completed : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Body
  ------------------------------------------------------------------------------

  operator_i : entity work.accelerator_dnc_operator
    port map (CLK, RST, op, operand_a, operand_b, completed, result);

  sequencer : process(CLK)
  begin
    if rising_edge(CLK) then
      if RST = '0' or op = DNC_IDLE then
        stage <= 0;
      elsif op = DNC_FETCH or completed = '1' then
        if completed = '1' then term(stage) <= result; end if;
        stage <= stage + 1;
      end if;
    end if;
  end process;

  operands : process(all)
  begin
    op <= DNC_IDLE;
    operand_a <= ZERO_DATA;
    operand_b <= ZERO_DATA;
    case state is
      when USAGE_RETAIN_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= f_read_buf(idx_i); operand_b <= read_buf((idx_i*len_n + idx_j));
          when 1 => op <= DNC_SUB; operand_a <= ONE_DATA; operand_b <= term(0);
          when 2 => op <= DNC_MUL; operand_a <= retention; operand_b <= term(1);
          when others => null;
        end case;
      when USAGE_UPDATE_STATE =>
        case stage is
          when 0 => op <= DNC_ADD; operand_a <= u_buf(idx_j); operand_b <= write_buf(idx_j);
          when 1 => op <= DNC_MUL; operand_a <= u_buf(idx_j); operand_b <= write_buf(idx_j);
          when 2 => op <= DNC_SUB; operand_a <= term(0); operand_b <= term(1);
          when 3 => op <= DNC_MUL; operand_a <= term(2); operand_b <= retention;
          when others => null;
        end case;
      when ALLOCATION_PRODUCT_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= product_int; operand_b <= u_buf(idx_k);
          when others => null;
        end case;
      when ALLOCATION_STORE_STATE =>
        case stage is
          when 0 => op <= DNC_SUB; operand_a <= ONE_DATA; operand_b <= u_buf(idx_j);
          when 1 => op <= DNC_MUL; operand_a <= term(0); operand_b <= product_int;
          when others => null;
        end case;
      when WRITE_COSINE_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= k_write_buf(idx_k); operand_b <= memory_buf((idx_j*len_w + idx_k));
          when 1 => op <= DNC_ADD; operand_a <= write_dot; operand_b <= term(0);
          when 2 => op <= DNC_MUL; operand_a <= k_write_buf(idx_k); operand_b <= k_write_buf(idx_k);
          when 3 => op <= DNC_ADD; operand_a <= write_square; operand_b <= term(2);
          when 4 => op <= DNC_MUL; operand_a <= memory_buf((idx_j*len_w + idx_k)); operand_b <= memory_buf((idx_j*len_w + idx_k));
          when 5 => op <= DNC_ADD; operand_a <= write_norm; operand_b <= term(4);
          when others => null;
        end case;
      when WRITE_STORE_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= write_square; operand_b <= write_norm;
          when 1 => op <= DNC_SQRT; operand_a <= term(0);
          when 2 => op <= DNC_DIV; operand_a <= write_dot; operand_b <= term(1);
          when 3 => op <= DNC_MUL; operand_a <= beta_write_buf; operand_b <= term(2);
          when others => null;
        end case;
      when WRITE_EXPONENT_STATE =>
        case stage is
          when 0 => op <= DNC_SUB; operand_a <= write_max; operand_b <= write_score(idx_j);
          when 1 => op <= DNC_EXP; operand_a <= term(0);
          when others => null;
        end case;
      when WRITE_SUM_STATE =>
        case stage is
          when 0 => op <= DNC_ADD; operand_a <= write_total; operand_b <= write_score(idx_j);
          when others => null;
        end case;
      when WRITE_DIVIDE_STATE =>
        case stage is
          when 0 => op <= DNC_DIV; operand_a <= write_score(idx_j); operand_b <= write_total;
          when others => null;
        end case;
      when WRITE_WEIGHT_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= ga_write_buf; operand_b <= alloc_buf(idx_j);
          when 1 => op <= DNC_SUB; operand_a <= ONE_DATA; operand_b <= ga_write_buf;
          when 2 => op <= DNC_MUL; operand_a <= term(1); operand_b <= write_content_buf(idx_j);
          when 3 => op <= DNC_ADD; operand_a <= term(0); operand_b <= term(2);
          when 4 => op <= DNC_MUL; operand_a <= gw_write_buf; operand_b <= term(3);
          when others => null;
        end case;
      when WRITE_MEMORY_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= write_buf(idx_j); operand_b <= e_write_buf(idx_k);
          when 1 => op <= DNC_SUB; operand_a <= ONE_DATA; operand_b <= term(0);
          when 2 => op <= DNC_MUL; operand_a <= memory_buf((idx_j*len_w + idx_k)); operand_b <= term(1);
          when 3 => op <= DNC_MUL; operand_a <= write_buf(idx_j); operand_b <= v_write_buf(idx_k);
          when 4 => op <= DNC_ADD; operand_a <= term(2); operand_b <= term(3);
          when others => null;
        end case;
      when LINKS_STATE =>
        case stage is
          when 0 => op <= DNC_SUB; operand_a <= ONE_DATA; operand_b <= write_buf(idx_g);
          when 1 => op <= DNC_SUB; operand_a <= term(0); operand_b <= write_buf(idx_j);
          when 2 => op <= DNC_MUL; operand_a <= term(1); operand_b <= link_buf((idx_g*len_n + idx_j));
          when 3 => op <= DNC_MUL; operand_a <= write_buf(idx_g); operand_b <= precedence_buf(idx_j);
          when 4 => op <= DNC_ADD; operand_a <= term(2); operand_b <= term(3);
          when others => null;
        end case;
      when SUM_STATE =>
        case stage is
          when 0 => op <= DNC_ADD; operand_a <= write_total; operand_b <= write_buf(idx_j);
          when others => null;
        end case;
      when PRECEDENCE_STATE =>
        case stage is
          when 0 => op <= DNC_SUB; operand_a <= ONE_DATA; operand_b <= write_total;
          when 1 => op <= DNC_MUL; operand_a <= term(0); operand_b <= precedence_buf(idx_j);
          when 2 => op <= DNC_ADD; operand_a <= term(1); operand_b <= write_buf(idx_j);
          when others => null;
        end case;
      when FORWARD_SUM_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= link_buf((idx_j*len_n + idx_g)); operand_b <= read_buf((idx_i*len_n + idx_g));
          when 1 => op <= DNC_ADD; operand_a <= acc_forward; operand_b <= term(0);
          when others => null;
        end case;
      when BACKWARD_SUM_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= link_buf((idx_g*len_n + idx_j)); operand_b <= read_buf((idx_i*len_n + idx_g));
          when 1 => op <= DNC_ADD; operand_a <= acc_backward; operand_b <= term(0);
          when others => null;
        end case;
      when READ_COSINE_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= k_read_buf((idx_i*len_w + idx_k)); operand_b <= memory_buf((idx_j*len_w + idx_k));
          when 1 => op <= DNC_ADD; operand_a <= read_dot; operand_b <= term(0);
          when 2 => op <= DNC_MUL; operand_a <= k_read_buf((idx_i*len_w + idx_k)); operand_b <= k_read_buf((idx_i*len_w + idx_k));
          when 3 => op <= DNC_ADD; operand_a <= read_square; operand_b <= term(2);
          when 4 => op <= DNC_MUL; operand_a <= memory_buf((idx_j*len_w + idx_k)); operand_b <= memory_buf((idx_j*len_w + idx_k));
          when 5 => op <= DNC_ADD; operand_a <= read_norm; operand_b <= term(4);
          when others => null;
        end case;
      when READ_STORE_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= read_square; operand_b <= read_norm;
          when 1 => op <= DNC_SQRT; operand_a <= term(0);
          when 2 => op <= DNC_DIV; operand_a <= read_dot; operand_b <= term(1);
          when 3 => op <= DNC_MUL; operand_a <= beta_read_buf(idx_i); operand_b <= term(2);
          when others => null;
        end case;
      when READ_SOFTMAX_EXPONENT_STATE =>
        case stage is
          when 0 => op <= DNC_SUB; operand_a <= read_max; operand_b <= read_score((idx_i*len_n + idx_j));
          when 1 => op <= DNC_EXP; operand_a <= term(0);
          when others => null;
        end case;
      when READ_SOFTMAX_SUM_STATE =>
        case stage is
          when 0 => op <= DNC_ADD; operand_a <= read_total; operand_b <= read_score((idx_i*len_n + idx_j));
          when others => null;
        end case;
      when READ_SOFTMAX_DIVIDE_STATE =>
        case stage is
          when 0 => op <= DNC_DIV; operand_a <= read_score((idx_i*len_n + idx_j)); operand_b <= read_total;
          when others => null;
        end case;
      when READ_WEIGHT_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= pi_read_buf((idx_i*3 + 0)); operand_b <= backward_buf((idx_i*len_n + idx_j));
          when 1 => op <= DNC_MUL; operand_a <= pi_read_buf((idx_i*3 + 1)); operand_b <= read_content_buf((idx_i*len_n + idx_j));
          when 2 => op <= DNC_ADD; operand_a <= term(0); operand_b <= term(1);
          when 3 => op <= DNC_MUL; operand_a <= pi_read_buf((idx_i*3 + 2)); operand_b <= forward_buf((idx_i*len_n + idx_j));
          when 4 => op <= DNC_ADD; operand_a <= term(2); operand_b <= term(3);
          when others => null;
        end case;
      when READOUT_SUM_STATE =>
        case stage is
          when 0 => op <= DNC_MUL; operand_a <= read_buf((idx_i*len_n + idx_j)); operand_b <= memory_buf((idx_j*len_w + idx_k));
          when 1 => op <= DNC_ADD; operand_a <= acc_readout; operand_b <= term(0);
          when others => null;
        end case;
      when others => null;
    end case;
  end process;

  ctrl_fsm : process(CLK)
  begin
    if rising_edge(CLK) then
      READY <= '0';
      K_READ_OUT_I_ENABLE <= '0';
      K_READ_OUT_K_ENABLE <= '0';
      BETA_READ_OUT_ENABLE <= '0';
      F_READ_OUT_ENABLE <= '0';
      PI_READ_OUT_I_ENABLE <= '0';
      PI_READ_OUT_P_ENABLE <= '0';
      K_WRITE_OUT_K_ENABLE <= '0';
      E_WRITE_OUT_K_ENABLE <= '0';
      V_WRITE_OUT_K_ENABLE <= '0';
      R_OUT_I_ENABLE <= '0';
      R_OUT_K_ENABLE <= '0';
      if RST = '0' then
        state <= STARTER_STATE;
        R_OUT <= ZERO_DATA;
        idx_g <= 0;
        idx_i <= 0;
        idx_j <= 0;
        idx_k <= 0;
        initialized <= '0';
        len_r <= 0;
        len_n <= 0;
        len_w <= 0;
        count_k_read <= 0;
        pos_k_read_1 <= 0;
        count_beta_read <= 0;
        count_f_read <= 0;
        count_pi_read <= 0;
        pos_pi_read_1 <= 0;
        count_k_write <= 0;
        count_e_write <= 0;
        count_v_write <= 0;
      elsif op = DNC_IDLE then
        case state is

          when STARTER_STATE =>
            if (START = '1') then
              len_r <= to_integer(unsigned(SIZE_R_IN));
              len_n <= to_integer(unsigned(SIZE_N_IN));
              len_w <= to_integer(unsigned(SIZE_W_IN));
              idx_g <= 0;
              idx_i <= 0;
              idx_j <= 0;
              idx_k <= 0;
              if (len_r /= to_integer(unsigned(SIZE_R_IN)) or len_n /= to_integer(unsigned(SIZE_N_IN)) or len_w /= to_integer(unsigned(SIZE_W_IN))) then
                initialized <= '0';
              end if;
              if (to_integer(unsigned(SIZE_R_IN)) = 0 or to_integer(unsigned(SIZE_N_IN)) = 0 or to_integer(unsigned(SIZE_W_IN)) = 0) then
                READY <= '1';
              else
                count_k_read <= 0;
                pos_k_read_1 <= 0;
                K_READ_OUT_I_ENABLE <= '1';
                K_READ_OUT_K_ENABLE <= '1';
                count_beta_read <= 0;
                BETA_READ_OUT_ENABLE <= '1';
                count_f_read <= 0;
                F_READ_OUT_ENABLE <= '1';
                count_pi_read <= 0;
                pos_pi_read_1 <= 0;
                PI_READ_OUT_I_ENABLE <= '1';
                PI_READ_OUT_P_ENABLE <= '1';
                count_k_write <= 0;
                K_WRITE_OUT_K_ENABLE <= '1';
                count_e_write <= 0;
                E_WRITE_OUT_K_ENABLE <= '1';
                count_v_write <= 0;
                V_WRITE_OUT_K_ENABLE <= '1';
                beta_write_buf <= BETA_WRITE_IN;
                ga_write_buf <= GA_WRITE_IN;
                gw_write_buf <= GW_WRITE_IN;
                state <= INPUT_STATE;
              end if;
            end if;

          when INPUT_STATE =>
            if (count_k_read < len_r*len_w and K_READ_IN_K_ENABLE = '1' and (K_READ_IN_I_ENABLE = '1' or pos_k_read_1 /= 0)) then
              k_read_buf(count_k_read) <= K_READ_IN;
              count_k_read <= count_k_read + 1;
              if (count_k_read + 1 < len_r*len_w) then
                if (pos_k_read_1 + 1 = len_w) then
                  K_READ_OUT_I_ENABLE <= '1';
                end if;
                K_READ_OUT_K_ENABLE <= '1';
              end if;
              if (pos_k_read_1 + 1 = len_w) then
                pos_k_read_1 <= 0;
              else
                pos_k_read_1 <= pos_k_read_1 + 1;
              end if;
            end if;
            if (count_beta_read < len_r and BETA_READ_IN_ENABLE = '1') then
              beta_read_buf(count_beta_read) <= BETA_READ_IN;
              count_beta_read <= count_beta_read + 1;
              if (count_beta_read + 1 < len_r) then
                BETA_READ_OUT_ENABLE <= '1';
              end if;
            end if;
            if (count_f_read < len_r and F_READ_IN_ENABLE = '1') then
              f_read_buf(count_f_read) <= F_READ_IN;
              count_f_read <= count_f_read + 1;
              if (count_f_read + 1 < len_r) then
                F_READ_OUT_ENABLE <= '1';
              end if;
            end if;
            if (count_pi_read < len_r*3 and PI_READ_IN_P_ENABLE = '1' and (PI_READ_IN_I_ENABLE = '1' or pos_pi_read_1 /= 0)) then
              pi_read_buf(count_pi_read) <= PI_READ_IN;
              count_pi_read <= count_pi_read + 1;
              if (count_pi_read + 1 < len_r*3) then
                if (pos_pi_read_1 + 1 = 3) then
                  PI_READ_OUT_I_ENABLE <= '1';
                end if;
                PI_READ_OUT_P_ENABLE <= '1';
              end if;
              if (pos_pi_read_1 + 1 = 3) then
                pos_pi_read_1 <= 0;
              else
                pos_pi_read_1 <= pos_pi_read_1 + 1;
              end if;
            end if;
            if (count_k_write < len_w and K_WRITE_IN_K_ENABLE = '1') then
              k_write_buf(count_k_write) <= K_WRITE_IN;
              count_k_write <= count_k_write + 1;
              if (count_k_write + 1 < len_w) then
                K_WRITE_OUT_K_ENABLE <= '1';
              end if;
            end if;
            if (count_e_write < len_w and E_WRITE_IN_K_ENABLE = '1') then
              e_write_buf(count_e_write) <= E_WRITE_IN;
              count_e_write <= count_e_write + 1;
              if (count_e_write + 1 < len_w) then
                E_WRITE_OUT_K_ENABLE <= '1';
              end if;
            end if;
            if (count_v_write < len_w and V_WRITE_IN_K_ENABLE = '1') then
              v_write_buf(count_v_write) <= V_WRITE_IN;
              count_v_write <= count_v_write + 1;
              if (count_v_write + 1 < len_w) then
                V_WRITE_OUT_K_ENABLE <= '1';
              end if;
            end if;
            if (count_k_read = len_r*len_w and count_beta_read = len_r and count_f_read = len_r and count_pi_read = len_r*3 and count_k_write = len_w and count_e_write = len_w and count_v_write = len_w) then
              state <= INIT_MEMORY_STATE;
            end if;

          when INIT_MEMORY_STATE =>
            if (initialized = '0') then
              memory_buf((idx_j*len_w + idx_k)) <= ZERO_DATA;
            end if;
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_j + 1 = len_n) then
                idx_j <= 0;
                state <= INIT_LINKS_STATE;
              else
                idx_j <= idx_j + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when INIT_LINKS_STATE =>
            if (initialized = '0') then
              link_buf((idx_j*len_n + idx_g)) <= ZERO_DATA;
            end if;
            if (idx_g + 1 = len_n) then
              idx_g <= 0;
              if (idx_j + 1 = len_n) then
                idx_j <= 0;
                state <= INIT_USAGE_STATE;
              else
                idx_j <= idx_j + 1;
              end if;
            else
              idx_g <= idx_g + 1;
            end if;

          when INIT_USAGE_STATE =>
            if (initialized = '0') then
              u_buf(idx_j) <= ZERO_DATA;
              write_buf(idx_j) <= ZERO_DATA;
              precedence_buf(idx_j) <= ZERO_DATA;
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= INIT_READ_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when INIT_READ_STATE =>
            if (initialized = '0') then
              read_buf((idx_i*len_n + idx_j)) <= ZERO_DATA;
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i <= 0;
                state <= USAGE_START_STATE;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_j <= idx_j + 1;
            end if;

          when USAGE_START_STATE =>
            -- Retain usage according to the previous read and write weights.
            retention <= ONE_DATA;
            state <= USAGE_RETAIN_STATE;

          when USAGE_RETAIN_STATE =>
            retention <= term(2);
            if (idx_i + 1 = len_r) then
              idx_i <= 0;
              state <= USAGE_UPDATE_STATE;
            else
              idx_i <= idx_i + 1;
            end if;

          when USAGE_UPDATE_STATE =>
            u_buf(idx_j) <= term(3);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= ALLOCATION_START_STATE;
            else
              idx_j <= idx_j + 1;
              state <= USAGE_START_STATE;
            end if;

          when ALLOCATION_START_STATE =>
            -- Multiply preceding usages directly, with stable tie breaking.
            product_int <= ONE_DATA;
            state <= ALLOCATION_PRODUCT_STATE;

          when ALLOCATION_PRODUCT_STATE =>
            if (fp_less(u_buf(idx_k), u_buf(idx_j)) or (u_buf(idx_k) = u_buf(idx_j) and idx_k < idx_j)) then
              product_int <= term(0);
            end if;
            if (idx_k + 1 = len_n) then
              idx_k <= 0;
              state <= ALLOCATION_STORE_STATE;
            else
              idx_k <= idx_k + 1;
            end if;

          when ALLOCATION_STORE_STATE =>
            alloc_buf(idx_j) <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_START_STATE;
            else
              idx_j <= idx_j + 1;
              state <= ALLOCATION_START_STATE;
            end if;

          when WRITE_START_STATE =>
            -- Content score = strength times cosine similarity.
            write_dot <= ZERO_DATA;
            write_square <= ZERO_DATA;
            write_norm <= ZERO_DATA;
            state <= WRITE_COSINE_STATE;

          when WRITE_COSINE_STATE =>
            write_dot <= term(1);
            write_square <= term(3);
            write_norm <= term(5);
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              state <= WRITE_STORE_STATE;
            else
              idx_k <= idx_k + 1;
            end if;

          when WRITE_STORE_STATE =>
            write_score(idx_j) <= term(3);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_FIRST_STATE;
            else
              idx_j <= idx_j + 1;
              state <= WRITE_START_STATE;
            end if;

          when WRITE_FIRST_STATE =>
            write_max <= write_score(0);
            write_total <= ZERO_DATA;
            state <= WRITE_MAXIMUM_STATE;

          when WRITE_MAXIMUM_STATE =>
            if (fp_less(write_max, write_score(idx_j))) then
              write_max <= write_score(idx_j);
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_EXPONENT_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when WRITE_EXPONENT_STATE =>
            write_score(idx_j) <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_SUM_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when WRITE_SUM_STATE =>
            write_total <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_DIVIDE_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when WRITE_DIVIDE_STATE =>
            write_content_buf(idx_j) <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_WEIGHT_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when WRITE_WEIGHT_STATE =>
            write_buf(idx_j) <= term(4);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= WRITE_MEMORY_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when WRITE_MEMORY_STATE =>
            memory_buf((idx_j*len_w + idx_k)) <= term(4);
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_j + 1 = len_n) then
                idx_j <= 0;
                state <= LINKS_STATE;
              else
                idx_j <= idx_j + 1;
              end if;
            else
              idx_k <= idx_k + 1;
            end if;

          when LINKS_STATE =>
            -- Use the previous precedence vector, then advance it.
            if (idx_g = idx_j) then
              link_buf((idx_g*len_n + idx_j)) <= ZERO_DATA;
            else
              link_buf((idx_g*len_n + idx_j)) <= term(4);
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_g + 1 = len_n) then
                idx_g <= 0;
                state <= CLEAR_STATE;
              else
                idx_g <= idx_g + 1;
              end if;
            else
              idx_j <= idx_j + 1;
            end if;

          when CLEAR_STATE =>
            write_total <= ZERO_DATA;
            state <= SUM_STATE;

          when SUM_STATE =>
            write_total <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= PRECEDENCE_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when PRECEDENCE_STATE =>
            precedence_buf(idx_j) <= term(2);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= FORWARD_START_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when FORWARD_START_STATE =>
            acc_forward <= ZERO_DATA;
            state <= FORWARD_SUM_STATE;

          when FORWARD_SUM_STATE =>
            acc_forward <= term(1);
            if (idx_g + 1 = len_n) then
              idx_g <= 0;
              state <= FORWARD_STORE_STATE;
            else
              idx_g <= idx_g + 1;
            end if;

          when FORWARD_STORE_STATE =>
            forward_buf((idx_i*len_n + idx_j)) <= acc_forward;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i <= 0;
                state <= BACKWARD_START_STATE;
              else
                idx_i <= idx_i + 1;
                state <= FORWARD_START_STATE;
              end if;
            else
              idx_j <= idx_j + 1;
              state <= FORWARD_START_STATE;
            end if;

          when BACKWARD_START_STATE =>
            acc_backward <= ZERO_DATA;
            state <= BACKWARD_SUM_STATE;

          when BACKWARD_SUM_STATE =>
            acc_backward <= term(1);
            if (idx_g + 1 = len_n) then
              idx_g <= 0;
              state <= BACKWARD_STORE_STATE;
            else
              idx_g <= idx_g + 1;
            end if;

          when BACKWARD_STORE_STATE =>
            backward_buf((idx_i*len_n + idx_j)) <= acc_backward;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i <= 0;
                state <= READ_START_STATE;
              else
                idx_i <= idx_i + 1;
                state <= BACKWARD_START_STATE;
              end if;
            else
              idx_j <= idx_j + 1;
              state <= BACKWARD_START_STATE;
            end if;

          when READ_START_STATE =>
            -- Content score = strength times cosine similarity.
            read_dot <= ZERO_DATA;
            read_square <= ZERO_DATA;
            read_norm <= ZERO_DATA;
            state <= READ_COSINE_STATE;

          when READ_COSINE_STATE =>
            read_dot <= term(1);
            read_square <= term(3);
            read_norm <= term(5);
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              state <= READ_STORE_STATE;
            else
              idx_k <= idx_k + 1;
            end if;

          when READ_STORE_STATE =>
            read_score((idx_i*len_n + idx_j)) <= term(3);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i <= 0;
                state <= READ_SOFTMAX_FIRST_STATE;
              else
                idx_i <= idx_i + 1;
                state <= READ_START_STATE;
              end if;
            else
              idx_j <= idx_j + 1;
              state <= READ_START_STATE;
            end if;

          when READ_SOFTMAX_FIRST_STATE =>
            read_max <= read_score((idx_i*len_n + 0));
            read_total <= ZERO_DATA;
            state <= READ_SOFTMAX_MAXIMUM_STATE;

          when READ_SOFTMAX_MAXIMUM_STATE =>
            if (fp_less(read_max, read_score((idx_i*len_n + idx_j)))) then
              read_max <= read_score((idx_i*len_n + idx_j));
            end if;
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= READ_SOFTMAX_EXPONENT_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when READ_SOFTMAX_EXPONENT_STATE =>
            read_score((idx_i*len_n + idx_j)) <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= READ_SOFTMAX_SUM_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when READ_SOFTMAX_SUM_STATE =>
            read_total <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= READ_SOFTMAX_DIVIDE_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when READ_SOFTMAX_DIVIDE_STATE =>
            read_content_buf((idx_i*len_n + idx_j)) <= term(0);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= READ_SOFTMAX_NEXT_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when READ_SOFTMAX_NEXT_STATE =>
            if (idx_i + 1 = len_r) then
              idx_i <= 0;
              state <= READ_WEIGHT_STATE;
            else
              idx_i <= idx_i + 1;
              state <= READ_SOFTMAX_FIRST_STATE;
            end if;

          when READ_WEIGHT_STATE =>
            read_buf((idx_i*len_n + idx_j)) <= term(4);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              if (idx_i + 1 = len_r) then
                idx_i <= 0;
                state <= COMMIT_STATE;
              else
                idx_i <= idx_i + 1;
              end if;
            else
              idx_j <= idx_j + 1;
            end if;

          when COMMIT_STATE =>
            initialized <= '1';
            state <= READOUT_START_STATE;

          when READOUT_START_STATE =>
            acc_readout <= ZERO_DATA;
            state <= READOUT_SUM_STATE;

          when READOUT_SUM_STATE =>
            acc_readout <= term(1);
            if (idx_j + 1 = len_n) then
              idx_j <= 0;
              state <= READOUT_STORE_STATE;
            else
              idx_j <= idx_j + 1;
            end if;

          when READOUT_STORE_STATE =>
            R_OUT <= acc_readout;
            if (idx_k = 0) then
              R_OUT_I_ENABLE <= '1';
            end if;
            R_OUT_K_ENABLE <= '1';
            if (idx_k + 1 = len_w) then
              idx_k <= 0;
              if (idx_i + 1 = len_r) then
                idx_i <= 0;
                state <= STARTER_STATE;
                READY <= '1';
              else
                idx_i <= idx_i + 1;
                state <= READOUT_START_STATE;
              end if;
            else
              idx_k <= idx_k + 1;
              state <= READOUT_START_STATE;
            end if;

          when others => state <= STARTER_STATE;
        end case;
      end if;
    end if;
  end process;

end architecture;
