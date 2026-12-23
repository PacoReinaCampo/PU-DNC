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
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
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
  use work.accelerator_math_vhdl_pkg.all;
-- Compute the vector cosine similarity from the supplied data streams.

entity accelerator_vector_cosine_similarity is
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

    -- Input transfer strobes for A.
    data_a_in_enable : in    std_logic;
    data_b_in_enable : in    std_logic;

    -- Result transfer strobes.
    data_out_enable : out   std_logic;

    -- Active dimensions and data words for the transfer.
    length_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_vector_cosine_similarity;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_vector_cosine_similarity_architecture of accelerator_vector_cosine_similarity is

  -- Types

  -- State encoding for the cosine similarity sequence.

  type cosine_similarity_ctrl_fsm_t is (
    STATE_STARTER,           -- STEP 0
    STATE_INPUT,             -- STEP 1
    STATE_SCALAR_MULTIPLIER, -- STEP 2
    STATE_SCALAR_ADDER       -- STEP 3
  );

  -- Signals

  -- Finite State Machine
  signal cosine_similarity_ctrl_fsm_int : cosine_similarity_ctrl_fsm_t;

  -- Data Internal
  signal index_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);

  -- Remember which operand elements have arrived.
  signal data_a_in_cosine_similarity_int : std_logic;
  signal data_b_in_cosine_similarity_int : std_logic;

  -- SCALAR ADDER
  -- Launch and completion handshake for the scalar float adder.
  signal start_scalar_float_adder : std_logic;
  signal ready_scalar_float_adder : std_logic;

  -- Operation selected for the scalar float adder.
  signal operation_scalar_float_adder : std_logic;

  -- Operands for the scalar float adder.
  signal data_a_in_scalar_float_adder : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_b_in_scalar_float_adder : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_scalar_float_adder  : std_logic_vector(DATA_SIZE - 1 downto 0);

  -- SCALAR MULTIPLIER
  -- Launch and completion handshake for the scalar float multiplier.
  signal start_scalar_float_multiplier : std_logic;
  signal ready_scalar_float_multiplier : std_logic;

  -- Operands for the scalar float multiplier.
  signal data_a_in_scalar_float_multiplier : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_b_in_scalar_float_multiplier : std_logic_vector(DATA_SIZE - 1 downto 0);
  signal data_out_scalar_float_multiplier  : std_logic_vector(DATA_SIZE - 1 downto 0);

begin

  -- DATA_OUT = DATA_A_IN · DATA_B_IN

  -- Sequence the vector cosine similarity datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      cosine_similarity_ctrl_fsm_int <= STATE_STARTER;

      -- Data Outputs
      data_out <= ZERO_DATA;

      -- Control Outputs
      ready <= '0';

      data_out_enable <= '0';

      -- Data Internal
      data_a_in_scalar_float_adder <= ZERO_DATA;
      data_b_in_scalar_float_adder <= ZERO_DATA;

      data_a_in_scalar_float_multiplier <= ZERO_DATA;
      data_b_in_scalar_float_multiplier <= ZERO_DATA;

      -- Control Internal
      start_scalar_float_adder      <= '0';
      start_scalar_float_multiplier <= '0';

      operation_scalar_float_adder <= '0';

      data_a_in_cosine_similarity_int <= '0';
      data_b_in_cosine_similarity_int <= '0';

      index_loop <= ZERO_CONTROL;

      -- Data Internal
      data_a_in_scalar_float_multiplier <= ZERO_DATA;
      data_b_in_scalar_float_multiplier <= ZERO_DATA;
    elsif (rising_edge(clk)) then

      case cosine_similarity_ctrl_fsm_int is

        when STATE_STARTER => -- STEP 0

          -- Control Outputs
          ready <= '0';

          data_out_enable <= '0';

          if (start = '1') then
            -- Control Internal
            index_loop <= ZERO_CONTROL;

            -- FSM Control
            cosine_similarity_ctrl_fsm_int <= STATE_INPUT;
          end if;

        when STATE_INPUT => -- STEP 1

          if (data_a_in_enable = '1') then
            -- Data Inputs
            data_a_in_scalar_float_multiplier <= data_a_in;

            -- Control Internal
            data_a_in_cosine_similarity_int <= '1';
          end if;

          if (data_b_in_enable = '1') then
            -- Data Inputs
            data_b_in_scalar_float_multiplier <= data_b_in;

            -- Control Internal
            data_b_in_cosine_similarity_int <= '1';
          end if;

          if (data_a_in_cosine_similarity_int = '1' and data_b_in_cosine_similarity_int = '1') then
            -- Control Internal
            start_scalar_float_multiplier <= '1';

            data_a_in_cosine_similarity_int <= '0';
            data_b_in_cosine_similarity_int <= '0';

            -- FSM Control
            cosine_similarity_ctrl_fsm_int <= STATE_SCALAR_MULTIPLIER;
          end if;

          -- Control Outputs
          data_out_enable <= '0';

        when STATE_SCALAR_MULTIPLIER => -- STEP 3

          if (ready_scalar_float_multiplier = '1') then
            -- Control Internal
            start_scalar_float_adder <= '1';

            operation_scalar_float_adder <= '0';

            -- Data Internal
            data_a_in_scalar_float_adder <= data_out_scalar_float_multiplier;

            if (unsigned(index_loop) = unsigned(ZERO_CONTROL)) then
              data_b_in_scalar_float_adder <= ZERO_DATA;
            else
              data_b_in_scalar_float_adder <= data_out_scalar_float_adder;
            end if;

            -- FSM Control
            cosine_similarity_ctrl_fsm_int <= STATE_SCALAR_ADDER;
          else
            -- Control Internal
            start_scalar_float_multiplier <= '0';

            data_a_in_cosine_similarity_int <= '0';
            data_b_in_cosine_similarity_int <= '0';
          end if;

        when STATE_SCALAR_ADDER => -- STEP 2

          if (ready_scalar_float_adder = '1') then
            if (unsigned(index_loop) = unsigned(length_in) - unsigned(ONE_CONTROL)) then
              -- Data Outputs
              data_out <= data_out_scalar_float_adder;

              -- Control Outputs
              ready <= '1';

              -- Control Internal
              index_loop <= ZERO_CONTROL;

              -- FSM Control
              cosine_similarity_ctrl_fsm_int <= STATE_STARTER;
            else
              -- Control Internal
              index_loop <= std_logic_vector(unsigned(index_loop) + unsigned(ONE_CONTROL));

              -- FSM Control
              cosine_similarity_ctrl_fsm_int <= STATE_INPUT;
            end if;

            -- Control Outputs
            data_out_enable <= '1';
          else
            -- Control Internal
            start_scalar_float_adder <= '0';
          end if;

        when others =>

          -- FSM Control
          cosine_similarity_ctrl_fsm_int <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

  -- SCALAR ADDER
  u_scalar_float_adder : accelerator_scalar_float_adder
    generic map (
      DATA_SIZE    => DATA_SIZE,
      CONTROL_SIZE => CONTROL_SIZE
    )
    port map (
      -- GLOBAL
      clk => clk,
      rst => rst,

      -- CONTROL
      start => start_scalar_float_adder,
      ready => ready_scalar_float_adder,

      operation => operation_scalar_float_adder,

      -- DATA
      data_a_in => data_a_in_scalar_float_adder,
      data_b_in => data_b_in_scalar_float_adder,
      data_out  => data_out_scalar_float_adder
    );

  -- SCALAR MULTIPLIER
  u_scalar_float_multiplier : accelerator_scalar_float_multiplier
    generic map (
      DATA_SIZE    => DATA_SIZE,
      CONTROL_SIZE => CONTROL_SIZE
    )
    port map (
      -- GLOBAL
      clk => clk,
      rst => rst,

      -- CONTROL
      start => start_scalar_float_multiplier,
      ready => ready_scalar_float_multiplier,

      -- DATA
      data_a_in => data_a_in_scalar_float_multiplier,
      data_b_in => data_b_in_scalar_float_multiplier,
      data_out  => data_out_scalar_float_multiplier
    );

end architecture accelerator_vector_cosine_similarity_architecture;
