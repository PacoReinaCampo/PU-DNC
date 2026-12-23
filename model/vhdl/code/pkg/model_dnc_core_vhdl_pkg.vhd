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

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.model_arithmetic_vhdl_pkg.all;
  use work.model_math_vhdl_pkg.all;

-- Define shared DNC core declarations for the behavioral model.
package model_dnc_core_vhdl_pkg is

  -- READ HEADS

  component model_read_content_weighting is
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
  end component model_read_content_weighting;

  component model_read_heads is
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

      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      k_out_i_enable : out   std_logic; -- for i in 0 to R-1
      k_out_k_enable : out   std_logic; -- for k in 0 to W-1

      beta_out_enable : out   std_logic; -- for i in 0 to R-1

      f_out_enable : out   std_logic; -- for i in 0 to R-1

      pi_out_i_enable : out   std_logic; -- for i in 0 to R-1
      pi_out_p_enable : out   std_logic; -- for p in 0 to 2

      -- Active dimension limits for the streamed operands.
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- RHO input stream.
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Output streams starting with K.
      k_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      beta_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      f_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      pi_out   : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_read_heads;

  component model_read_vectors is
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

      m_in_j_enable : in    std_logic; -- for j in 0 to N-1
      m_in_k_enable : in    std_logic; -- for k in 0 to W-1

      m_out_j_enable : out   std_logic; -- for j in 0 to N-1
      m_out_k_enable : out   std_logic; -- for k in 0 to W-1

      w_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      w_in_j_enable : in    std_logic; -- for j in 0 to N-1

      w_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      w_out_j_enable : out   std_logic; -- for j in 0 to N-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      -- Active dimension limits for the streamed operands.
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with M.
      m_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- R result stream.
      r_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_read_vectors;

  component model_read_weighting is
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

      pi_in_i_enable : in    std_logic; -- for i in 0 to R-1
      pi_in_p_enable : in    std_logic; -- for p in 0 to 2

      pi_out_i_enable : out   std_logic; -- for i in 0 to R-1
      pi_out_p_enable : out   std_logic; -- for p in 0 to 2

      b_in_i_enable : in    std_logic; -- for i in 0 to R-1
      b_in_j_enable : in    std_logic; -- for j in 0 to N-1

      b_out_i_enable : out   std_logic; -- for i in 0 to R-1
      b_out_j_enable : out   std_logic; -- for j in 0 to N-1

      c_in_i_enable : in    std_logic; -- for i in 0 to R-1
      c_in_j_enable : in    std_logic; -- for j in 0 to N-1

      c_out_i_enable : out   std_logic; -- for i in 0 to R-1
      c_out_j_enable : out   std_logic; -- for j in 0 to N-1

      f_in_i_enable : in    std_logic; -- for i in 0 to R-1
      f_in_j_enable : in    std_logic; -- for j in 0 to N-1

      f_out_i_enable : out   std_logic; -- for i in 0 to R-1
      f_out_j_enable : out   std_logic; -- for j in 0 to N-1

      w_out_i_enable : out   std_logic; -- for i in 0 to R-1
      w_out_j_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- PI input stream.
      pi_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with B.
      b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      c_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      f_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_read_weighting;

  -- WRITE HEADS
  ------------------------------------------------------------------------------

  component model_write_content_weighting is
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
  end component model_write_content_weighting;

  component model_write_heads is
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

      xi_in_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      k_out_enable : out   std_logic; -- for i in 0 to W-1
      e_out_enable : out   std_logic; -- for i in 0 to W-1
      v_out_enable : out   std_logic; -- for i in 0 to W-1

      -- Active dimension limits for the streamed operands.
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- XI input stream.
      xi_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Output streams starting with K.
      k_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      beta_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      e_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      ga_out   : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      gw_out   : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_write_heads;

  component model_write_weighting is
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

      a_in_enable : in    std_logic; -- for j in 0 to N-1
      c_in_enable : in    std_logic; -- for j in 0 to N-1

      a_out_enable : out   std_logic; -- for j in 0 to N-1
      c_out_enable : out   std_logic; -- for j in 0 to N-1

      w_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with A.
      a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      c_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with GA.
      ga_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      gw_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_write_weighting;

  -- MEMORY
  ------------------------------------------------------------------------------

  component model_addressing is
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
  end component model_addressing;

  component model_allocation_weighting is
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

      u_in_enable : in    std_logic; -- for j in 0 to N-1

      u_out_enable : out   std_logic; -- for j in 0 to N-1

      a_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- U input stream.
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- A result stream.
      a_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_allocation_weighting;

  component model_backward_weighting is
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

      l_in_g_enable : in    std_logic; -- for g in 0 to N-1 (square tensor)
      l_in_j_enable : in    std_logic; -- for j in 0 to N-1 (square tensor)

      l_out_g_enable : out   std_logic; -- for g in 0 to N-1 (square tensor)
      l_out_j_enable : out   std_logic; -- for j in 0 to N-1 (square tensor)

      w_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      w_in_j_enable : in    std_logic; -- for j in 0 to N-1

      w_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      w_out_j_enable : out   std_logic; -- for j in 0 to N-1

      b_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      b_out_j_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- L input stream.
      l_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- B result stream.
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_backward_weighting;

  component model_content_based_addressing is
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

      k_in_enable : in    std_logic; -- for j in 0 to J-1

      k_out_enable : out   std_logic; -- for j in 0 to J-1

      m_in_i_enable : in    std_logic; -- for i in 0 to I-1
      m_in_j_enable : in    std_logic; -- for j in 0 to J-1

      m_out_i_enable : out   std_logic; -- for i in 0 to I-1
      m_out_j_enable : out   std_logic; -- for j in 0 to J-1

      c_out_enable : out   std_logic; -- for i in 0 to I-1

      -- Active dimension limits for the streamed operands.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      beta_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      m_in    : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- C result stream.
      c_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_content_based_addressing;

  component model_forward_weighting is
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

      l_in_g_enable : in    std_logic; -- for g in 0 to N-1 (square tensor)
      l_in_j_enable : in    std_logic; -- for j in 0 to N-1 (square tensor)

      l_out_g_enable : out   std_logic; -- for g in 0 to N-1 (square tensor)
      l_out_j_enable : out   std_logic; -- for j in 0 to N-1 (square tensor)

      w_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      w_in_j_enable : in    std_logic; -- for j in 0 to N-1

      w_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      w_out_j_enable : out   std_logic; -- for j in 0 to N-1

      f_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      f_out_j_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- L input stream.
      l_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- F result stream.
      f_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_forward_weighting;

  component model_memory_matrix is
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

      m_in_j_enable : in    std_logic; -- for j in 0 to N-1
      m_in_k_enable : in    std_logic; -- for k in 0 to W-1

      m_out_j_enable : out   std_logic; -- for j in 0 to N-1
      m_out_k_enable : out   std_logic; -- for k in 0 to W-1

      w_in_j_enable : in    std_logic; -- for j in 0 to N-1

      w_out_j_enable : out   std_logic; -- for j in 0 to N-1

      v_in_k_enable : in    std_logic; -- for k in 0 to W-1
      e_in_k_enable : in    std_logic; -- for k in 0 to W-1

      v_out_k_enable : out   std_logic; -- for k in 0 to W-1
      e_out_k_enable : out   std_logic; -- for k in 0 to W-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- M input stream.
      m_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      e_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- M result stream.
      m_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_memory_matrix;

  component model_memory_retention_vector is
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

      f_in_enable : in    std_logic; -- for i in 0 to R-1

      f_out_enable : out   std_logic; -- for i in 0 to R-1

      w_in_i_enable : in    std_logic; -- for i in 0 to R-1
      w_in_j_enable : in    std_logic; -- for j in 0 to N-1

      w_out_i_enable : out   std_logic; -- for i in 0 to R-1
      w_out_j_enable : out   std_logic; -- for j in 0 to N-1

      psi_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with F.
      f_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- PSI result stream.
      psi_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_memory_retention_vector;

  component model_precedence_weighting is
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

      w_in_enable : in    std_logic; -- for j in 0 to N-1
      p_in_enable : in    std_logic; -- for j in 0 to N-1

      w_out_enable : out   std_logic; -- for j in 0 to N-1
      p_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      p_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- P result stream.
      p_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_precedence_weighting;

  component model_sort_vector is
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

      u_in_enable : in    std_logic; -- for j in 0 to N-1

      u_out_enable : out   std_logic; -- for j in 0 to N-1

      phi_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- U input stream.
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- PHI result stream.
      phi_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_sort_vector;

  component model_temporal_link_matrix is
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

      l_in_g_enable : in    std_logic; -- for g in 0 to N-1 (square matrix)
      l_in_j_enable : in    std_logic; -- for j in 0 to N-1 (square matrix)

      l_out_g_enable : out   std_logic; -- for g in 0 to N-1 (square matrix)
      l_out_j_enable : out   std_logic; -- for j in 0 to N-1 (square matrix)

      w_in_enable : in    std_logic; -- for j in 0 to N-1
      p_in_enable : in    std_logic; -- for j in 0 to N-1

      w_out_enable : out   std_logic; -- for j in 0 to N-1
      p_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with L.
      l_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      p_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- L result stream.
      l_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_temporal_link_matrix;

  component model_usage_vector is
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

      u_in_enable   : in    std_logic; -- for j in 0 to N-1
      w_in_enable   : in    std_logic; -- for j in 0 to N-1
      psi_in_enable : in    std_logic; -- for j in 0 to N-1

      u_out_enable   : out   std_logic; -- for j in 0 to N-1
      w_out_enable   : out   std_logic; -- for j in 0 to N-1
      psi_out_enable : out   std_logic; -- for j in 0 to N-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with U.
      u_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      w_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      psi_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- U result stream.
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_usage_vector;

  -- TOP
  ------------------------------------------------------------------------------

  component model_interface_matrix is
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

      -- Weight
      u_in_i_enable : in    std_logic; -- for i in 0 to R-1
      u_in_m_enable : in    std_logic; -- for m in 0 to M-1
      u_in_l_enable : in    std_logic; -- for l in 0 to L-1

      u_out_i_enable : out   std_logic; -- for i in 0 to R-1
      u_out_m_enable : out   std_logic; -- for m in 0 to M-1
      u_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Hidden State
      h_in_i_enable : in    std_logic; -- for i in 0 to R-1
      h_in_l_enable : in    std_logic; -- for l in 0 to L-1

      h_out_i_enable : out   std_logic; -- for i in 0 to R-1
      h_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Interface
      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      -- Active dimension limits for the streamed operands.
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- U input stream.
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- H input stream.
      h_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- RHO result stream.
      rho_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_interface_matrix;

  component model_interface_vector is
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

      -- Weight
      u_in_s_enable : in    std_logic; -- for s in 0 to S-1
      u_in_l_enable : in    std_logic; -- for l in 0 to L-1

      u_out_s_enable : out   std_logic; -- for s in 0 to S-1
      u_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Hidden State
      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Interface
      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      -- Active dimension limits for the streamed operands.
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- U input stream.
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- H input stream.
      h_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- XI result stream.
      xi_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_interface_vector;

  component model_output_vector is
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

      p_in_i_enable : in    std_logic; -- for i in 0 to R-1
      p_in_y_enable : in    std_logic; -- for y in 0 to Y-1
      p_in_k_enable : in    std_logic; -- for k in 0 to W-1

      p_out_i_enable : out   std_logic; -- for i in 0 to R-1
      p_out_y_enable : out   std_logic; -- for y in 0 to Y-1
      p_out_k_enable : out   std_logic; -- for k in 0 to W-1

      r_in_i_enable : in    std_logic; -- for i in 0 to R-1
      r_in_k_enable : in    std_logic; -- for j in 0 to W-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1
      r_out_k_enable : out   std_logic; -- for j in 0 to W-1

      q_in_y_enable : in    std_logic; -- for y in 0 to Y-1
      q_in_l_enable : in    std_logic; -- for l in 0 to L-1

      q_out_y_enable : out   std_logic; -- for y in 0 to Y-1
      q_out_l_enable : out   std_logic; -- for l in 0 to L-1

      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      y_out_enable : out   std_logic; -- for y in 0 to Y-1

      -- Active dimension limits for the streamed operands.
      size_y_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with P.
      p_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with Q.
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_output_vector;

  component model_top is
    generic (
      -- Data and control widths in bits and controller selection.
      DATA_SIZE    : integer := 64;
      CONTROL_SIZE : integer := 4;
      USE_LSTM     : boolean := false;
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
  end component model_top;

  -- Behavioral arithmetic for the memory and interface streams

  -- Binary64 datapath for finite, normal operands. Flush subnormals to zero
  -- and saturate overflow. Gate functions use 54 fractional guard bits.

  subtype dnc_word is std_logic_vector(63 downto 0);

  -- Storage layout for DNC elements.

  type dnc_buffer_t is array(natural range <>) of dnc_word;

  -- Unsigned magnitude used for fixed-point operations.

  subtype magnitude_t is unsigned(63 downto 0);

  -- Fixed-point representation of unity.
  constant UNIT_Q : magnitude_t := x"0040000000000000";

  -- -ln(1 - 2**(-i)) in Q10.54. Each rotation uses one shift and subtraction.

  type log_table_t is array(1 to 54) of magnitude_t;

  -- Fixed-point rotation coefficients.
  constant STEP_Q : log_table_t := (01 => x"002C5C85FDF473DE", 02 => x"001269621134DB92", 03 => x"00088BC74113F23E", 04 => x"000421662D678E82", 05 => x"0002082BB13CE888", 06 => x"0001020565893584", 07 => x"00008080ABAC46F4", 08 => x"000040201565622D", 09 => x"0000200802ABAB11", 10 => x"0000100200556559", 11 => x"00000800800AABAB", 12 => x"0000040020015565", 13 => x"0000020008002AAC", 14 => x"0000010002000555", 15 => x"00000080008000AB", 16 => x"0000004000200015", 17 => x"0000002000080003", 18 => x"0000001000020000", 19 => x"0000000800008000", 20 => x"0000000400002000", 21 => x"0000000200000800", 22 => x"0000000100000200", 23 => x"0000000080000080", 24 => x"0000000040000020", 25 => x"0000000020000008", 26 => x"0000000010000002", 27 => x"0000000008000000", 28 => x"0000000004000000", 29 => x"0000000002000000", 30 => x"0000000001000000", 31 => x"0000000000800000", 32 => x"0000000000400000", 33 => x"0000000000200000", 34 => x"0000000000100000", 35 => x"0000000000080000", 36 => x"0000000000040000", 37 => x"0000000000020000", 38 => x"0000000000010000", 39 => x"0000000000008000", 40 => x"0000000000004000", 41 => x"0000000000002000", 42 => x"0000000000001000", 43 => x"0000000000000800", 44 => x"0000000000000400", 45 => x"0000000000000200", 46 => x"0000000000000100", 47 => x"0000000000000080", 48 => x"0000000000000040", 49 => x"0000000000000020", 50 => x"0000000000000010", 51 => x"0000000000000008", 52 => x"0000000000000004", 53 => x"0000000000000002", 54 => x"0000000000000001");

  -- Extract the exponent field.

  function exponent (
    -- Input word to evaluate.
    a : dnc_word
  ) return natural;

  -- Recover the significand bits.

  function fraction (
    -- Input word to evaluate.
    a : dnc_word
  ) return unsigned;

  -- Assemble a floating-point word from sign, exponent and magnitude.

  function pack_word (
    -- Sign, exponent and magnitude fields.
    sign_bit : std_logic;
    power : integer;
    value : magnitude_t
  ) return dnc_word;

  -- Choose the result according to the sign input.

  function select_sign (
    -- Floating-point operands.
    a : dnc_word;
    negative : dnc_word;
    positive_value : dnc_word
  ) return dnc_word;

  -- Compare two floating-point operands.

  function fp_less (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return boolean;

  -- Add floating-point operands.

  function fp_add (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word;

  -- Subtract the second floating-point operand from the first.

  function fp_sub (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word;

  -- Multiply two floating-point operands.

  function fp_mul (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word;

  -- Divide the first operand by the second.

  function fp_div (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word;

  -- Evaluate the floating-point square root.

  function fp_sqrt (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word;

  -- Evaluate the exponential decay factor.

  function exp_negative (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word;

  -- Evaluate the logistic activation.

  function logistic (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word;

  -- Evaluate the hyperbolic tangent activation.

  function fp_tanh (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word;

  -- Compute the oneplus activation.

  function oneplus (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word;

end package model_dnc_core_vhdl_pkg;

package body model_dnc_core_vhdl_pkg is

  -- Choose the result according to the sign input.

  function select_sign (
    -- Floating-point operands.
    a : dnc_word;
    negative : dnc_word;
    positive_value : dnc_word
  ) return dnc_word is
  begin

    if a(63) = '1' then return negative; end if;

    return positive_value;

  end function select_sign;

  -- Compare two floating-point operands.

  function fp_less (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return boolean is
  begin

    if a(63) /= b(63) then
      return a(63) = '1';
    elsif a(63) = '1' then
      return unsigned(a) > unsigned(b);
    end if;

    return unsigned(a) < unsigned(b);

  end function fp_less;

  -- Extract the exponent field.

  function exponent (
    -- Input word to evaluate.
    a : dnc_word
  ) return natural is
  begin

    return to_integer(unsigned(a(62 downto 52)));

  end function exponent;

  -- Normalize bit 55 and round to nearest, ties to even.

  function pack_word (
    -- Sign, exponent and magnitude fields.
    sign_bit : std_logic;
    power : integer;
    value : magnitude_t
  ) return dnc_word is

    -- Significand and exponent for normalization.
    variable mantissa : magnitude_t := value;
    variable e        : integer     := power;

  begin

    if value = 0 then return ZERO_DATA; end if;

    if mantissa(56) = '1' then
      mantissa(1) := mantissa(1) or mantissa(0);
      mantissa    := shift_right(mantissa, 1);
      e           := e + 1;
    end if;

    -- Six normalization stages instead of a chain of 55 shifts.
    for i in 5 downto 0 loop

      if shift_right(mantissa, 56 - 2 ** i) = 0 then
        mantissa := shift_left(mantissa, 2 ** i);
        e        := e - 2 ** i;
      end if;

    end loop;

    if mantissa(2) = '1' and (mantissa(3) or mantissa(1) or mantissa(0)) = '1' then
      mantissa := mantissa + 8;
      if mantissa(56) = '1' then e := e + 1; end if;
    end if;

    if e < 1 then return ZERO_DATA; end if;

    if e > 2046 then return sign_bit & "111" & x"FEFFFFFFFFFFFFF"; end if;

    return sign_bit & std_logic_vector(to_unsigned(e, 11)) & std_logic_vector(mantissa(54 downto 3));

  end function pack_word;

  -- Recover the significand bits.

  function fraction (
    -- Input word to evaluate.
    a : dnc_word
  ) return unsigned is
  begin

    return unsigned('1' & a(51 downto 0));

  end function fraction;

  -- Add floating-point operands.

  function fp_add (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word is

    -- Align the smaller operand to the larger exponent.
    variable large    : dnc_word;
    variable small    : dnc_word;
    variable x        : magnitude_t;
    variable y        : magnitude_t;
    variable distance : natural;

  begin

    if unsigned(a(62 downto 0)) >= unsigned(b(62 downto 0)) then
      large := a; small := b;
    else
      large := b; small := a;
    end if;

    if exponent(large) = 0 then return ZERO_DATA; end if;

    distance := exponent(large) - exponent(small);

    if exponent(small) = 0 or distance > 55 then return large; end if;

    x := shift_left(resize(fraction(large), 64), 3);
    y := shift_left(resize(fraction(small), 64), 3);

    if shift_left(shift_right(y, distance), distance) /= y then
      y := shift_right(y, distance); y(0) := '1';
    else
      y := shift_right(y, distance);
    end if;

    if large(63) = small(63) then x := x + y; else x := x - y; end if;

    return pack_word(large(63), exponent(large), x);

  end function fp_add;

  -- Subtract the second floating-point operand from the first.

  function fp_sub (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word is
  begin

    return fp_add(a, (not b(63)) & b(62 downto 0));

  end function fp_sub;

  -- Multiply two floating-point operands.

  function fp_mul (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word is

    -- Product and normalization workspace.
    variable product : unsigned(105 downto 0);
    variable m       : magnitude_t;

  begin

    if exponent(a) = 0 or exponent(b) = 0 then return ZERO_DATA; end if;

    product := fraction(a) * fraction(b);
    m       := resize(product(105 downto 49), 64);

    if product(48 downto 0) /= 0 then m(0) := '1'; end if;

    return pack_word(a(63) xor b(63), exponent(a) + exponent(b) - 1023, m);

  end function fp_mul;

  -- A zero norm contributes zero similarity.

  function fp_div (
    -- Floating-point operands.
    a : dnc_word;
    b : dnc_word
  ) return dnc_word is

    -- Remainder, divisor and quotient for iterative division.
    variable rem_q    : magnitude_t;
    variable divisor  : magnitude_t;
    variable quotient : magnitude_t;

  begin

    if exponent(a) = 0 or exponent(b) = 0 then return ZERO_DATA; end if;

    rem_q    := resize(fraction(a), 64);
    divisor  := resize(fraction(b), 64);
    quotient := (others => '0');

    for i in 55 downto 0 loop

      if rem_q >= divisor then
        quotient(i) := '1';
        rem_q       := rem_q - divisor;
      end if;

      rem_q := shift_left(rem_q, 1);

    end loop;

    if rem_q /= 0 then quotient(0) := '1'; end if;

    return pack_word(a(63) xor b(63), exponent(a) - exponent(b) + 1023, quotient);

  end function fp_div;

  -- Evaluate the floating-point square root.

  function fp_sqrt (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word is

    -- Radicand and partial square root.
    variable radicand : unsigned(111 downto 0);
    variable rem_q    : magnitude_t := (others => '0');
    variable root     : magnitude_t := (others => '0');
    variable trial    : magnitude_t := (others => '0');

  begin

    if exponent(a) = 0 or a(63) = '1' then return ZERO_DATA; end if;

    radicand := shift_left(resize(fraction(a), 112), 58);

    if a(52) = '0' then radicand := shift_left(radicand, 1); end if;

    for i in 55 downto 0 loop

      rem_q             := shift_left(rem_q, 2);
      rem_q(1 downto 0) := radicand(2 * i + 1 downto 2 * i);
      trial             := shift_left(root, 2) + 1;
      root              := shift_left(root, 1);

      if rem_q >= trial then rem_q := rem_q - trial; root(0) := '1'; end if;

    end loop;

    if rem_q /= 0 then root(0) := '1'; end if;

    return pack_word('0', (exponent(a) + 1023) / 2, root);

  end function fp_sqrt;

  -- Compute the fixed-point decay factor.

  function decay_q (
    -- Input word to evaluate.
    a : dnc_word
  ) return magnitude_t is

    -- Residual and accumulated approximation.
    variable residual : magnitude_t;
    variable result   : magnitude_t;

  begin

    if exponent(a) >= 1029 then
      residual := (others => '0');
      result   := (others => '0');
    else
      residual := shift_right(shift_left(resize(fraction(a), 64), 7), 1028 - exponent(a));
      result   := UNIT_Q;
    end if;

    for i in 6 downto 0 loop

      if residual >= shift_left(STEP_Q(1), i) then
        residual := residual - shift_left(STEP_Q(1), i);
        result   := shift_right(result, 2 ** i);
      end if;

    end loop;

    for i in 2 to 54 loop

      for j in 1 to 2 loop

        if residual >= STEP_Q(i) then
          residual := residual - STEP_Q(i);
          result   := result - shift_right(result, i);
        end if;

      end loop;

    end loop;

    return result;

  end function decay_q;

  -- Evaluate the exponential decay factor.

  function exp_negative (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word is
  begin

    return pack_word('0', 1024, decay_q(a));

  end function exp_negative;

  -- Evaluate the logistic activation.

  function logistic (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word is

    -- Decay factor used in the activation.
    variable decay : dnc_word := exp_negative(a);

  begin

    if a(63) = '1' then return fp_div(decay, fp_add(ONE_DATA, decay)); end if;

    return fp_div(ONE_DATA, fp_add(ONE_DATA, decay));

  end function logistic;

  -- Evaluate the hyperbolic tangent activation.

  function fp_tanh (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word is
  begin

    return fp_sub(fp_mul(TWO_DATA, logistic(fp_add(a, a))), ONE_DATA);

  end function fp_tanh;

  -- Compute the oneplus activation.

  function oneplus (
    -- Input word to evaluate.
    a : dnc_word
  ) return dnc_word is

    -- Residual and accumulated approximation.
    variable residual : magnitude_t;
    variable trial    : magnitude_t;
    variable result   : magnitude_t;
    variable base     : dnc_word := ONE_DATA;

  begin

    if a(63) = '0' then base := fp_add(base, a); end if;

    residual := UNIT_Q + decay_q(a);
    result   := (others => '0');

    for i in 1 to 54 loop

      for j in 1 to 2 loop

        trial := residual - shift_right(residual, i);

        if trial >= UNIT_Q then
          residual := trial;
          result   := result + STEP_Q(i);
        end if;

      end loop;

    end loop;

    return fp_add(base, pack_word('0', 1024, result));

  end function oneplus;

end package body model_dnc_core_vhdl_pkg;

-- NTM compatibility API. Keep the original argument order and buffer types.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.float_pkg.all;
  use work.model_arithmetic_vhdl_pkg.all;
  use work.model_dnc_core_vhdl_pkg.all;

-- Expose the legacy NTM buffer API and its extended coefficient interface.
package model_ntm_core_vhdl_pkg is

  -- V(l,s) and D(i,l,m) require 2*W and N+W+3 coefficients per hidden unit.

  type ntm_v_buffer is array(0 to CONTROL_SIZE - 1, 0 to 2 * CONTROL_SIZE - 1) of dnc_word;

  -- Storage layout for NTM d elements.

  type ntm_d_buffer is array(0 to CONTROL_SIZE - 1, 0 to CONTROL_SIZE - 1, 0 to 2 * CONTROL_SIZE + 2) of dnc_word;

  -- Evaluate the reading operation.

  function function_model_reading (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_w_input : matrix_buffer;
    matrix_m_input : matrix_buffer
  ) return matrix_buffer;

  -- WRITE HEADS

  function function_model_writing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_m_input : matrix_buffer;
    vector_a_input : vector_buffer;
    matrix_w_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the erasing operation.

  function function_model_erasing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_m_input : matrix_buffer;
    vector_e_input : vector_buffer;
    matrix_w_input : matrix_buffer
  ) return matrix_buffer;

  -- MEMORY

  -- Evaluate the vector content based addressing operation.

  function function_model_vector_content_based_addressing (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_k_input    : vector_buffer;
    scalar_beta_input : std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_m_input    : matrix_buffer
  ) return vector_buffer;

  -- Evaluate the matrix content based addressing operation.

  function function_model_matrix_content_based_addressing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_k_input    : matrix_buffer;
    vector_beta_input : vector_buffer;
    matrix_m_input    : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the addressing operation.

  function function_model_addressing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_k_input     : matrix_buffer;
    vector_beta_input  : vector_buffer;
    vector_g_input     : vector_buffer;
    matrix_s_input     : matrix_buffer;
    vector_gamma_input : vector_buffer;

    -- Input matrix M.
    matrix_m_input : matrix_buffer;

    -- Input matrix W.
    matrix_w_input : matrix_buffer

  ) return matrix_buffer;

  -- TOP - INTERFACE

  function function_model_interface_vector (
    -- Active bounds for the operand loops.
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix U.
    matrix_u_input : matrix_buffer;

    -- Input vector H.
    vector_h_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the interface matrix operation.

  function function_model_interface_matrix (
    -- Active bounds for the operand loops.
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input tensor U.
    tensor_u_input : tensor_buffer;

    -- Input vector H.
    vector_h_input : vector_buffer
  ) return matrix_buffer;

  -- TOP - OUTPUT

  function function_model_output_vector (
    -- Active bounds for the operand loops.
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands and related buffers.
    tensor_p_input : tensor_buffer;
    matrix_r_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_q_input : matrix_buffer;
    vector_h_input : vector_buffer
  ) return vector_buffer;

  -- TOP

  -- Compute the DNC output from the controller and memory inputs.

  function function_model_top (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer;

    -- Tensor operands and related buffers.
    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
  ) return vector_buffer;

  -- Evaluate the top extended operation.

  function function_model_top_extended (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : ntm_v_buffer;
    tensor_d_input : ntm_d_buffer;
    vector_b_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer;

    -- Tensor operands and related buffers.
    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
  ) return vector_buffer;

end package model_ntm_core_vhdl_pkg;

package body model_ntm_core_vhdl_pkg is

  -- Storage layout for NTM rho elements.

  type ntm_rho_buffer_t is array(0 to CONTROL_SIZE - 1, 0 to 2 * CONTROL_SIZE + 2) of dnc_word;

  -- Convert the dimension to an array bound.

  function dimension (
    -- Encoded input value.
    value : std_logic_vector
  ) return natural is
  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(value) <= CONTROL_SIZE report "NTM buffer dimension exceeded" severity failure;
    return to_integer(unsigned(value));

  end function dimension;

  -- Sharpen the addressing weights.

  function sharpen (
    -- Encoded input value.
    value : dnc_word;
    gamma : dnc_word
  ) return dnc_word is

    -- Current addressing weight.
    variable weight : real;

  begin

    if not fp_less(ZERO_DATA, value) then return ZERO_DATA; end if;

    if not fp_less(ONE_DATA, gamma) then return value; end if;

    weight := ieee.math_real."**"(to_real(to_float(value, 11, 52)), to_real(to_float(gamma, 11, 52)));
    return to_slv(to_float(weight, 11, 52));

  end function sharpen;

  -- Evaluate the reading operation.

  function function_model_reading (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_w_input : matrix_buffer;
    matrix_m_input : matrix_buffer
  ) return matrix_buffer is

    -- Local result storage.
    variable result : matrix_buffer := (others => (others => ZERO_DATA));

  begin

    for i in 0 to dimension(size_r_in) - 1 loop

      for k in 0 to dimension(size_w_in) - 1 loop

        for j in 0 to dimension(size_n_in) - 1 loop

          result(i, k) := fp_add(result(i, k), fp_mul(matrix_w_input(i, j), matrix_m_input(j, k)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_reading;

  -- Evaluate the writing operation.

  function function_model_writing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_m_input : matrix_buffer;
    vector_a_input : vector_buffer;
    matrix_w_input : matrix_buffer
  ) return matrix_buffer is

    -- Local result storage.
    variable result : matrix_buffer := (others => (others => ZERO_DATA));

  begin

    result := matrix_m_input;

    for j in 0 to dimension(size_n_in) - 1 loop

      for k in 0 to dimension(size_w_in) - 1 loop

        for i in 0 to dimension(size_r_in) - 1 loop

          result(j, k) := fp_add(result(j, k), fp_mul(matrix_w_input(i, j), vector_a_input(k)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_writing;

  -- Evaluate the erasing operation.

  function function_model_erasing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_m_input : matrix_buffer;
    vector_e_input : vector_buffer;
    matrix_w_input : matrix_buffer
  ) return matrix_buffer is

    -- Local result storage.
    variable result : matrix_buffer := (others => (others => ZERO_DATA));

  begin

    result := matrix_m_input;

    for j in 0 to dimension(size_n_in) - 1 loop

      for k in 0 to dimension(size_w_in) - 1 loop

        for i in 0 to dimension(size_r_in) - 1 loop

          result(j, k) := fp_mul(result(j, k), fp_sub(ONE_DATA, fp_mul(matrix_w_input(i, j), vector_e_input(k))));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_erasing;

  -- Evaluate the vector content based addressing operation.

  function function_model_vector_content_based_addressing (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_k_input    : vector_buffer;
    scalar_beta_input : std_logic_vector(DATA_SIZE - 1 downto 0);
    matrix_m_input    : matrix_buffer
  ) return vector_buffer is

    -- Local result storage.
    variable result   : vector_buffer := (others => ZERO_DATA);
    variable norm_key : dnc_word      := ZERO_DATA;
    variable norm_row : dnc_word      := ZERO_DATA;
    variable dot      : dnc_word      := ZERO_DATA;
    variable peak     : dnc_word      := ZERO_DATA;
    variable total    : dnc_word      := ZERO_DATA;

  begin

    for k in 0 to dimension(size_w_in) - 1 loop

      norm_key := fp_add(norm_key, fp_mul(vector_k_input(k), vector_k_input(k)));

    end loop;

    for j in 0 to dimension(size_n_in) - 1 loop

      norm_row := ZERO_DATA;
      dot      := ZERO_DATA;

      for k in 0 to dimension(size_w_in) - 1 loop

        norm_row := fp_add(norm_row, fp_mul(matrix_m_input(j, k), matrix_m_input(j, k)));
        dot      := fp_add(dot, fp_mul(vector_k_input(k), matrix_m_input(j, k)));

      end loop;

      result(j) := fp_mul(scalar_beta_input, fp_div(dot, fp_mul(fp_sqrt(norm_key), fp_sqrt(norm_row))));

      if j = 0 or fp_less(peak, result(j)) then
        peak := result(j);
      end if;

    end loop;

    for j in 0 to dimension(size_n_in) - 1 loop

      result(j) := exp_negative(fp_sub(peak, result(j)));
      total     := fp_add(total, result(j));

    end loop;

    for j in 0 to dimension(size_n_in) - 1 loop

      result(j) := fp_div(result(j), total);

    end loop;

    return result;

  end function function_model_vector_content_based_addressing;

  -- Evaluate the matrix content based addressing operation.

  function function_model_matrix_content_based_addressing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_k_input    : matrix_buffer;
    vector_beta_input : vector_buffer;
    matrix_m_input    : matrix_buffer
  ) return matrix_buffer is

    -- Local result storage.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable query   : vector_buffer := (others => ZERO_DATA);
    variable weights : vector_buffer := (others => ZERO_DATA);

  begin

    for i in 0 to dimension(size_r_in) - 1 loop

      for k in 0 to dimension(size_w_in) - 1 loop

        query(k) := matrix_k_input(i, k);

      end loop;

      weights := function_model_vector_content_based_addressing(size_n_in, size_w_in, query, vector_beta_input(i), matrix_m_input);

      for j in 0 to dimension(size_n_in) - 1 loop

        result(i, j) := weights(j);

      end loop;

    end loop;

    return result;

  end function function_model_matrix_content_based_addressing;

  -- Evaluate the addressing operation.

  function function_model_addressing (
    -- Active bounds for the operand loops.
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_k_input     : matrix_buffer;
    vector_beta_input  : vector_buffer;
    vector_g_input     : vector_buffer;
    matrix_s_input     : matrix_buffer;
    vector_gamma_input : vector_buffer;

    -- Input matrix M.
    matrix_m_input : matrix_buffer;

    -- Input matrix W.
    matrix_w_input : matrix_buffer

  ) return matrix_buffer is

    -- Local result storage.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable content : matrix_buffer := (others => (others => ZERO_DATA));
    variable mixed   : vector_buffer := (others => ZERO_DATA);
    variable total   : dnc_word      := ZERO_DATA;

  begin

    content := function_model_matrix_content_based_addressing(size_r_in, size_n_in, size_w_in, matrix_k_input, vector_beta_input, matrix_m_input);

    for i in 0 to dimension(size_r_in) - 1 loop

      for j in 0 to dimension(size_n_in) - 1 loop

        mixed(j) := fp_add(fp_mul(vector_g_input(i), content(i, j)), fp_mul(fp_sub(ONE_DATA, vector_g_input(i)), matrix_w_input(i, j)));

      end loop;

      total := ZERO_DATA;

      for j in 0 to dimension(size_n_in) - 1 loop

        for p in 0 to dimension(size_n_in) - 1 loop

          result(i, j) := fp_add(result(i, j), fp_mul(mixed(p), matrix_s_input(i, (j + dimension(size_n_in) - p) mod dimension(size_n_in))));

        end loop;

        result(i, j) := sharpen(result(i, j), vector_gamma_input(i));
        total        := fp_add(total, result(i, j));

      end loop;

      for j in 0 to dimension(size_n_in) - 1 loop

        result(i, j) := fp_div(result(i, j), total);

      end loop;

    end loop;

    return result;

  end function function_model_addressing;

  -- Evaluate the interface vector operation.

  function function_model_interface_vector (
    -- Active bounds for the operand loops.
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix U.
    matrix_u_input : matrix_buffer;

    -- Input vector H.
    vector_h_input : vector_buffer
  ) return vector_buffer is

    -- Local result storage.
    variable result : vector_buffer := (others => ZERO_DATA);

  begin

    for j in 0 to dimension(size_s_in) - 1 loop

      for l in 0 to dimension(size_l_in) - 1 loop

        result(j) := fp_add(result(j), fp_mul(matrix_u_input(j, l), vector_h_input(l)));

      end loop;

    end loop;

    return result;

  end function function_model_interface_vector;

  -- Evaluate the interface matrix operation.

  function function_model_interface_matrix (
    -- Active bounds for the operand loops.
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input tensor U.
    tensor_u_input : tensor_buffer;

    -- Input vector H.
    vector_h_input : vector_buffer
  ) return matrix_buffer is

    -- Local result storage.
    variable result : matrix_buffer := (others => (others => ZERO_DATA));

  begin

    for i in 0 to dimension(size_r_in) - 1 loop

      for j in 0 to dimension(size_m_in) - 1 loop

        for l in 0 to dimension(size_l_in) - 1 loop

          result(i, j) := fp_add(result(i, j), fp_mul(tensor_u_input(i, j, l), vector_h_input(l)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_interface_matrix;

  -- Evaluate the output vector operation.

  function function_model_output_vector (
    -- Active bounds for the operand loops.
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands and related buffers.
    tensor_p_input : tensor_buffer;
    matrix_r_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_q_input : matrix_buffer;
    vector_h_input : vector_buffer
  ) return vector_buffer is

    -- Local result storage.
    variable result : vector_buffer := (others => ZERO_DATA);

  begin

    for y in 0 to dimension(size_y_in) - 1 loop

      for i in 0 to dimension(size_r_in) - 1 loop

        for k in 0 to dimension(size_w_in) - 1 loop

          result(y) := fp_add(result(y), fp_mul(tensor_p_input(i, y, k), matrix_r_input(i, k)));

        end loop;

      end loop;

      for l in 0 to dimension(size_l_in) - 1 loop

        result(y) := fp_add(result(y), fp_mul(matrix_q_input(y, l), vector_h_input(l)));

      end loop;

    end loop;

    return result;

  end function function_model_output_vector;

  -- Evaluate the top extended operation.

  function function_model_top_extended (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : ntm_v_buffer;
    tensor_d_input : ntm_d_buffer;
    vector_b_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer;

    -- Tensor operands and related buffers.
    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
  ) return vector_buffer is

    -- Interface, control and memory buffers.
    variable rho       : ntm_rho_buffer_t := (others => (others => ZERO_DATA));
    variable xi        : ntm_v_buffer     := (others => (others => ZERO_DATA));
    variable mem       : matrix_buffer    := (others => (others => ZERO_DATA));
    variable weights   : matrix_buffer    := (others => (others => ZERO_DATA));
    variable reads     : matrix_buffer    := (others => (others => ZERO_DATA));
    variable keys      : matrix_buffer    := (others => (others => ZERO_DATA));
    variable shifts    : matrix_buffer    := (others => (others => ZERO_DATA));
    variable hidden    : vector_buffer    := (others => ZERO_DATA);
    variable previous  : vector_buffer    := (others => ZERO_DATA);
    variable erase_vec : vector_buffer    := (others => ZERO_DATA);
    variable add_vec   : vector_buffer    := (others => ZERO_DATA);
    variable beta      : vector_buffer    := (others => ZERO_DATA);
    variable gate      : vector_buffer    := (others => ZERO_DATA);
    variable gamma     : vector_buffer    := (others => ZERO_DATA);
    variable acc       : dnc_word         := ZERO_DATA;
    variable peak      : dnc_word         := ZERO_DATA;
    variable total     : dnc_word         := ZERO_DATA;

  begin

    -- Each step uses the previous hidden vector and the same external input.
    for t in 0 to to_integer(unsigned(size_t_in)) - 1 loop

      previous := hidden;

      for j in 0 to 2 * dimension(size_w_in) - 1 loop

        acc := ZERO_DATA;

        for l in 0 to dimension(size_l_in) - 1 loop

          acc := fp_add(acc, fp_mul(matrix_v_input(l, j), previous(l)));

        end loop;

        xi(0, j) := acc;

      end loop;

      for k in 0 to dimension(size_w_in) - 1 loop

        add_vec(k)   := xi(0, k);
        erase_vec(k) := logistic(xi(0, dimension(size_w_in) + k));

      end loop;

      for i in 0 to dimension(size_r_in) - 1 loop

        -- Gamma, shift logits, interpolation, strength and key.
        for j in 0 to dimension(size_n_in) + dimension(size_w_in) + 3 - 1 loop

          acc := ZERO_DATA;

          for l in 0 to dimension(size_l_in) - 1 loop

            acc := fp_add(acc, fp_mul(tensor_d_input(i, l, j), previous(l)));

          end loop;

          rho(i, j) := acc;

        end loop;

        gamma(i) := oneplus(rho(i, 0));
        gate(i)  := logistic(rho(i, dimension(size_n_in) + 1));
        beta(i)  := oneplus(rho(i, dimension(size_n_in) + 2));

        for k in 0 to dimension(size_w_in) - 1 loop

          keys(i, k) := rho(i, dimension(size_n_in) + 3 + k);

        end loop;

        peak  := rho(i, 1);
        total := ZERO_DATA;

        for j in 0 to dimension(size_n_in) - 1 loop

          if fp_less(peak, rho(i, j + 1)) then
            peak := rho(i, j + 1);
          end if;

        end loop;

        for j in 0 to dimension(size_n_in) - 1 loop

          shifts(i, j) := exp_negative(fp_sub(peak, rho(i, j + 1)));
          total        := fp_add(total, shifts(i, j));

        end loop;

        for j in 0 to dimension(size_n_in) - 1 loop

          shifts(i, j) := fp_div(shifts(i, j), total);

        end loop;

      end loop;

      mem     := function_model_erasing(size_r_in, size_n_in, size_w_in, mem, erase_vec, weights);
      mem     := function_model_writing(size_r_in, size_n_in, size_w_in, mem, add_vec, weights);
      reads   := function_model_reading(size_r_in, size_n_in, size_w_in, weights, mem);
      weights := function_model_addressing(size_r_in, size_n_in, size_w_in, keys, beta, gate, shifts, gamma, mem, weights);

      for l in 0 to dimension(size_l_in) - 1 loop

        acc := vector_b_input(l);

        for x in 0 to dimension(size_x_in) - 1 loop

          acc := fp_add(acc, fp_mul(matrix_w_input(l, x), vector_x_input(x)));

        end loop;

        for i in 0 to dimension(size_r_in) - 1 loop

          for k in 0 to dimension(size_w_in) - 1 loop

            acc := fp_add(acc, fp_mul(tensor_k_input(i, l, k), reads(i, k)));

          end loop;

          for j in 0 to dimension(size_n_in) + dimension(size_w_in) + 3 - 1 loop

            acc := fp_add(acc, fp_mul(tensor_d_input(i, l, j), rho(i, j)));

          end loop;

        end loop;

        for j in 0 to 2 * dimension(size_w_in) - 1 loop

          acc := fp_add(acc, fp_mul(matrix_v_input(l, j), xi(0, j)));

        end loop;

        for p in 0 to dimension(size_l_in) - 1 loop

          acc := fp_add(acc, fp_mul(matrix_u_input(l, p), previous(p)));

        end loop;

        hidden(l) := logistic(acc);

      end loop;

    end loop;

    return function_model_output_vector(size_y_in, size_l_in, size_w_in, size_r_in, tensor_p_input, reads, matrix_q_input, hidden);

  end function function_model_top_extended;

  -- Compute the DNC output from the controller and memory inputs.

  function function_model_top (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer;

    -- Tensor operands and related buffers.
    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
  ) return vector_buffer is

    -- Coefficients for the projection terms.
    variable coeff_v : ntm_v_buffer := (others => (others => ZERO_DATA));
    variable coeff_d : ntm_d_buffer := (others => (others => (others => ZERO_DATA)));

  begin

    -- Legacy arrays have only four columns. Unspecified coefficients are zero.
    for l in 0 to dimension(size_l_in) - 1 loop

      for j in 0 to CONTROL_SIZE - 1 loop

        coeff_v(l, j) := matrix_v_input(l, j);

        for i in 0 to dimension(size_r_in) - 1 loop

          coeff_d(i, l, j) := tensor_d_input(i, l, j);

        end loop;

      end loop;

    end loop;

    return function_model_top_extended(size_t_in, size_x_in, size_y_in, size_n_in, size_w_in, size_l_in, size_r_in,
                                       matrix_w_input, tensor_k_input, matrix_u_input, coeff_v, coeff_d, vector_b_input,
                                       vector_x_input, tensor_p_input, matrix_q_input);

  end function function_model_top;

end package body model_ntm_core_vhdl_pkg;
