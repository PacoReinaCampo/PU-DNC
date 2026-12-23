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
  use work.accelerator_math_vhdl_pkg.all;
  use work.accelerator_core_vhdl_pkg.all;

-- Compute the write content weighting from the supplied data streams.

entity accelerator_write_content_weighting is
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

    k_in_enable : in    std_logic; -- for k in 0 to W-1

    k_out_enable : out   std_logic; -- for k in 0 to W-1

    m_in_j_enable : in    std_logic; -- for j in 0 to N-1
    m_in_k_enable : in    std_logic; -- for k in 0 to W-1

    m_out_j_enable : out   std_logic; -- for j in 0 to N-1
    m_out_k_enable : out   std_logic; -- for k in 0 to W-1

    c_out_enable : out   std_logic; -- for j in 0 to N-1

    -- Active dimension limits for the streamed operands.
    size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input streams starting with K.
    k_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    m_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
    beta_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

    -- C result stream.
    c_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
  );
end entity accelerator_write_content_weighting;

-- Implement the write content weighting datapath and control logic.

architecture accelerator_write_content_weighting_architecture of accelerator_write_content_weighting is

begin

  -- Compute content-based addressing weights.
  u_content : accelerator_content_based_addressing
    generic map (DATA_SIZE => DATA_SIZE, CONTROL_SIZE => CONTROL_SIZE)
    port map (
      clk            => clk,
      rst            => rst,
      start          => start,
      ready          => ready,
      k_in_enable    => k_in_enable,
      k_out_enable   => k_out_enable,
      m_in_i_enable  => m_in_j_enable,
      m_in_j_enable  => m_in_k_enable,
      m_out_i_enable => m_out_j_enable,
      m_out_j_enable => m_out_k_enable,
      c_out_enable   => c_out_enable,
      size_i_in      => size_n_in,
      size_j_in      => size_w_in,
      k_in           => k_in,
      m_in           => m_in,
      beta_in        => beta_in,
      c_out          => c_out
    );

end architecture accelerator_write_content_weighting_architecture;
