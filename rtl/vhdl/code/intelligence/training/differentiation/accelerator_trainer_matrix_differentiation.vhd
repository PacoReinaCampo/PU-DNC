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

entity accelerator_trainer_matrix_differentiation is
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

    X_IN_T_ENABLE : in std_logic;       -- for t in 0 to T-1
    X_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
    X_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1

    X_OUT_T_ENABLE : out std_logic;     -- for t in 0 to T-1
    X_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
    X_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

    Y_OUT_T_ENABLE : out std_logic;     -- for l in 0 to T-1
    Y_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
    Y_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

    -- DATA
    SIZE_T_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    LENGTH_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

    X_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

    Y_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
    );
end entity;

architecture accelerator_trainer_matrix_differentiation_architecture of accelerator_trainer_matrix_differentiation is

  -- Backward difference scaled by LENGTH_IN. Only the previous plane is needed.
  constant MAX_DIM : positive := 2**CONTROL_SIZE-1;
  type plane is array (0 to MAX_DIM*MAX_DIM-1) of dnc_word;
  signal history : plane;
  signal scale : dnc_word;
  signal active : boolean;
  signal len_t, len_l, step, col : natural range 0 to MAX_DIM;
  signal len_r, row : natural range 0 to MAX_DIM;
begin

  ctrl_fsm : process(CLK, RST)
    variable addr : natural;
    variable first : boolean;
  begin
    if RST = '0' then
      active <= false;
      READY <= '0';
      Y_OUT <= ZERO_DATA;
      X_OUT_T_ENABLE <= '0';
      Y_OUT_T_ENABLE <= '0';
      X_OUT_I_ENABLE <= '0';
      Y_OUT_I_ENABLE <= '0';
      X_OUT_L_ENABLE <= '0';
      Y_OUT_L_ENABLE <= '0';
    elsif rising_edge(CLK) then
      READY <= '0';
      X_OUT_T_ENABLE <= '0';
      Y_OUT_T_ENABLE <= '0';
      X_OUT_I_ENABLE <= '0';
      Y_OUT_I_ENABLE <= '0';
      X_OUT_L_ENABLE <= '0';
      Y_OUT_L_ENABLE <= '0';
      first := row = 0 and col = 0;
      addr := row*len_l + col;
      if not active and START = '1' then
        len_t <= to_integer(unsigned(SIZE_T_IN));
        len_l <= to_integer(unsigned(SIZE_L_IN));
        scale <= LENGTH_IN;
        step <= 0;
        col <= 0;
        len_r <= to_integer(unsigned(SIZE_R_IN));
        row <= 0;
        if unsigned(SIZE_T_IN) = 0 or unsigned(SIZE_L_IN) = 0 or unsigned(SIZE_R_IN) = 0 then
          READY <= '1';
        else
          active <= true;
          X_OUT_T_ENABLE <= '1';
          X_OUT_I_ENABLE <= '1';
          X_OUT_L_ENABLE <= '1';
        end if;
      elsif active and X_IN_L_ENABLE = '1' and (col /= 0 or X_IN_I_ENABLE = '1') and (not first or X_IN_T_ENABLE = '1') then
        if step = 0 then
          Y_OUT <= ZERO_DATA;
        else
          Y_OUT <= fp_mul(fp_sub(X_IN, history(addr)), scale);
        end if;
        Y_OUT_T_ENABLE <= '1' when first else '0';
        Y_OUT_I_ENABLE <= '1' when col = 0 else '0';
        Y_OUT_L_ENABLE <= '1';
        if not (col+1 = len_l and row+1 = len_r and step+1 = len_t) then
          X_OUT_T_ENABLE <= '1' when col+1 = len_l and row+1 = len_r else '0';
          X_OUT_I_ENABLE <= '1' when col+1 = len_l else '0';
          X_OUT_L_ENABLE <= '1';
        end if;
        history(addr) <= X_IN;
        if col+1 = len_l then
          col <= 0;
          if row+1 = len_r then
            row <= 0;
            if step+1 = len_t then
              READY <= '1';
              active <= false;
            else
              step <= step+1;
            end if;
          else
            row <= row+1;
          end if;
        else
          col <= col+1;
        end if;
      end if;
    end if;
  end process;
end architecture;
