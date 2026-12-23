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

-- Stream scaled temporal differences for each matrix coordinate, starting with a zero plane.

entity accelerator_trainer_matrix_differentiation is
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

    x_in_t_enable : in    std_logic; -- for t in 0 to T-1
    x_in_i_enable : in    std_logic; -- for i in 0 to R-1
    x_in_l_enable : in    std_logic; -- for l in 0 to L-1

    x_out_t_enable : out   std_logic; -- for t in 0 to T-1
    x_out_i_enable : out   std_logic; -- for i in 0 to R-1
    x_out_l_enable : out   std_logic; -- for l in 0 to L-1

    y_out_t_enable : out   std_logic; -- for l in 0 to T-1
    y_out_i_enable : out   std_logic; -- for i in 0 to R-1
    y_out_l_enable : out   std_logic; -- for l in 0 to L-1

    -- Active dimension limits for the streamed operands.
    size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active dimension limits for the streamed operands.
    length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- X input stream.
    x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Y result stream.
    y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_trainer_matrix_differentiation;

-- Active-low reset clears the controller asynchronously. Sample requests on rising clock edges.

architecture accelerator_trainer_matrix_differentiation_architecture of accelerator_trainer_matrix_differentiation is

  -- Backward difference scaled by LENGTH_IN. Only the previous plane is needed.
  constant MAX_DIM : positive := 2 ** CONTROL_SIZE - 1;

  -- Representation of the plane data.

  type plane_t is array(0 to MAX_DIM * MAX_DIM - 1) of dnc_word;

  -- Prior samples and differentiation controls.
  signal history : plane_t;
  signal scale   : dnc_word;
  signal active  : boolean;
  signal len_t   : natural range 0 to MAX_DIM;
  signal len_l   : natural range 0 to MAX_DIM;
  signal step    : natural range 0 to MAX_DIM;
  signal col     : natural range 0 to MAX_DIM;
  signal len_r   : natural range 0 to MAX_DIM;
  signal row     : natural range 0 to MAX_DIM;

begin

  -- Sequence the trainer matrix differentiation datapath and completion handshake.
  p_control : process (clk, rst)

    -- Register address, payload and transfer controls.
    variable addr  : natural;
    variable first : boolean;

  begin

    if rst = '0' then
      active         <= false;
      ready          <= '0';
      y_out          <= ZERO_DATA;
      x_out_t_enable <= '0';
      y_out_t_enable <= '0';
      x_out_i_enable <= '0';
      y_out_i_enable <= '0';
      x_out_l_enable <= '0';
      y_out_l_enable <= '0';
    elsif rising_edge(clk) then
      ready          <= '0';
      x_out_t_enable <= '0';
      y_out_t_enable <= '0';
      x_out_i_enable <= '0';
      y_out_i_enable <= '0';
      x_out_l_enable <= '0';
      y_out_l_enable <= '0';
      first          := row = 0 and col = 0;
      addr           := row * len_l + col;
      if not active and start = '1' then
        len_t <= to_integer(unsigned(size_t_in));
        len_l <= to_integer(unsigned(size_l_in));
        scale <= length_in;
        step  <= 0;
        col   <= 0;
        len_r <= to_integer(unsigned(size_r_in));
        row   <= 0;
        if unsigned(size_t_in) = 0 or unsigned(size_l_in) = 0 or unsigned(size_r_in) = 0 then
          ready <= '1';
        else
          active         <= true;
          x_out_t_enable <= '1';
          x_out_i_enable <= '1';
          x_out_l_enable <= '1';
        end if;
      elsif active and x_in_l_enable = '1' and (col /= 0 or x_in_i_enable = '1') and (not first or x_in_t_enable = '1') then
        if step = 0 then
          y_out <= ZERO_DATA;
        else
          y_out <= fp_mul(fp_sub(x_in, history(addr)), scale);
        end if;
        y_out_t_enable <= '1' when first else '0';
        y_out_i_enable <= '1' when col = 0 else '0';
        y_out_l_enable <= '1';
        if not (col + 1 = len_l and row + 1 = len_r and step + 1 = len_t) then
          x_out_t_enable <= '1' when col + 1 = len_l and row + 1 = len_r else '0';
          x_out_i_enable <= '1' when col + 1 = len_l else '0';
          x_out_l_enable <= '1';
        end if;
        history(addr) <= x_in;
        if col + 1 = len_l then
          col <= 0;
          if row + 1 = len_r then
            row <= 0;
            if step + 1 = len_t then
              ready  <= '1';
              active <= false;
            else
              step <= step + 1;
            end if;
          else
            row <= row + 1;
          end if;
        else
          col <= col + 1;
        end if;
      end if;
    end if;

  end process p_control;

end architecture accelerator_trainer_matrix_differentiation_architecture;
