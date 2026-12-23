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
  use work.model_arithmetic_vhdl_pkg.all;
  use work.model_math_vhdl_pkg.all;

-- Compute the vector differentiation from the supplied data streams.

entity model_vector_differentiation is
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

    -- Input transfer strobes.
    data_in_enable : in    std_logic;

    -- Element request strobes.
    data_enable : out   std_logic;

    -- Result transfer strobes.
    data_out_enable : out   std_logic;

    -- Active dimensions and data words for the transfer.
    size_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity model_vector_differentiation;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture model_vector_differentiation_architecture of model_vector_differentiation is

  -- Types

  -- Finite State Machine

  type differentiation_ctrl_fsm_t is (
    STATE_STARTER,  -- STEP 0
    STATE_INPUT,    -- STEP 1
    STATE_ENDER,    -- STEP 2
    STATE_CLEAN,    -- STEP 3
    STATE_OPERATION -- STEP 4
  );

  -- Signals

  -- Finite State Machine
  signal differentiation_ctrl_fsm_int : differentiation_ctrl_fsm_t;

  -- Local vector storage for the input operands.
  signal vector_in_int : vector_buffer;

  -- Buffer the vector results.
  signal vector_out_int : vector_buffer;

  -- Control Internal
  signal index_loop : std_logic_vector(CONTROL_SIZE - 1 downto 0);

begin

  -- DATA_OUT = differentiation(DATA_IN)

  -- Sequence the vector differentiation datapath and completion handshake.
  p_control : process (clk, rst)
  begin

    if (rst = '0') then
      differentiation_ctrl_fsm_int <= STATE_STARTER;

      -- Data Outputs
      data_out <= ZERO_DATA;

      -- Control Outputs
      ready <= '0';

      data_out_enable <= '0';

      -- Control Internal
      index_loop <= ZERO_CONTROL;
    elsif (rising_edge(clk)) then

      case differentiation_ctrl_fsm_int is

        when STATE_STARTER => -- STEP 0

          -- Control Outputs
          ready <= '0';

          data_out_enable <= '0';

          if (start = '1') then
            -- Control Outputs
            data_enable <= '1';

            -- Control Internal
            index_loop <= ZERO_CONTROL;

            -- FSM Control
            differentiation_ctrl_fsm_int <= STATE_INPUT;
          else
            -- Control Outputs
            data_enable <= '0';
          end if;

        when STATE_INPUT => -- STEP 1

          if (data_in_enable = '1') then
            -- Data Inputs
            vector_in_int(to_integer(unsigned(index_loop))) <= data_in;

            -- FSM Control
            differentiation_ctrl_fsm_int <= STATE_ENDER;
          end if;

          -- Control Outputs
          data_enable <= '0';

        when STATE_ENDER => -- STEP 2

          if (unsigned(index_loop) = unsigned(size_in) - unsigned(ONE_CONTROL)) then
            -- Control Internal
            index_loop <= ZERO_CONTROL;

            -- Data Internal
            vector_out_int <= function_vector_differentiation (
                                                               size_in      => size_in,

                                                               length_in    => length_in,

                                                               vector_input => vector_in_int
                                                             );

            -- FSM Control
            differentiation_ctrl_fsm_int <= STATE_CLEAN;
          else
            -- Control Internal
            index_loop <= std_logic_vector(unsigned(index_loop) + unsigned(ONE_CONTROL));

            -- Control Outputs
            data_enable <= '1';

            -- FSM Control
            differentiation_ctrl_fsm_int <= STATE_INPUT;
          end if;

        when STATE_CLEAN => -- STEP 3

          -- Control Outputs
          data_enable <= '0';

          data_out_enable <= '0';

          -- FSM Control
          differentiation_ctrl_fsm_int <= STATE_OPERATION;

        when STATE_OPERATION => -- STEP 4

          if (unsigned(index_loop) = unsigned(size_in) - unsigned(ONE_CONTROL)) then
            -- Control Outputs
            ready <= '1';

            -- Control Internal
            index_loop <= ZERO_CONTROL;

            -- FSM Control
            differentiation_ctrl_fsm_int <= STATE_STARTER;
          else
            -- Control Internal
            index_loop <= std_logic_vector(unsigned(index_loop) + unsigned(ONE_CONTROL));

            -- FSM Control
            differentiation_ctrl_fsm_int <= STATE_CLEAN;
          end if;

          -- Data Outputs
          data_out <= vector_out_int(to_integer(unsigned(index_loop)));

          -- Control Outputs
          data_out_enable <= '1';

        when others =>

          -- FSM Control
          differentiation_ctrl_fsm_int <= STATE_STARTER;

      end case;

    end if;

  end process p_control;

end architecture model_vector_differentiation_architecture;
