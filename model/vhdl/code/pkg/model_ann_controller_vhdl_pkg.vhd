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

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.math_real.all;
  use ieee.float_pkg.all;
  use work.model_arithmetic_vhdl_pkg.all;
  use work.model_math_vhdl_pkg.all;

-- Define shared ANN controller declarations for the behavioral model.
package model_ann_controller_vhdl_pkg is

  -- COMPOMENTS

  component model_masked_multi_head_attention is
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

      k_in_h_enable : in    std_logic; -- for h in 0 to H-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      q_in_h_enable : in    std_logic; -- for h in 0 to H-1
      q_in_d_enable : in    std_logic; -- for d in 0 to D-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      v_in_h_enable : in    std_logic; -- for h in 0 to H-1
      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_k_enable : in    std_logic; -- for k in 0 to K-1

      m_in_m_enable : in    std_logic; -- for n in 0 to N-1
      m_in_n_enable : in    std_logic; -- for n in 0 to N-1

      w_oh_in_l_enable : in    std_logic; -- for l in 0 to L-1
      w_oh_in_d_enable : in    std_logic; -- for d in 0 to D-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      y_out_n_enable : in    std_logic; -- for n in 0 to N-1
      y_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_h_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- M input stream.
      m_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_oh_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- X input stream.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_masked_multi_head_attention;

  component model_masked_scaled_dot_product_attention is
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

      k_in_h_enable : in    std_logic; -- for h in 0 to H-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      q_in_h_enable : in    std_logic; -- for h in 0 to H-1
      q_in_d_enable : in    std_logic; -- for d in 0 to D-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      v_in_h_enable : in    std_logic; -- for h in 0 to H-1
      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_k_enable : in    std_logic; -- for k in 0 to K-1

      m_in_m_enable : in    std_logic; -- for n in 0 to N-1
      m_in_n_enable : in    std_logic; -- for n in 0 to N-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      u_out_n_enable : in    std_logic; -- for n in 0 to N-1
      u_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- M input stream.
      m_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- X input stream.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- U result stream.
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_masked_scaled_dot_product_attention;

  component model_multi_head_attention is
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

      k_in_h_enable : in    std_logic; -- for h in 0 to H-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      q_in_h_enable : in    std_logic; -- for h in 0 to H-1
      q_in_d_enable : in    std_logic; -- for d in 0 to D-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      v_in_h_enable : in    std_logic; -- for h in 0 to H-1
      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_k_enable : in    std_logic; -- for k in 0 to K-1

      w_oh_in_l_enable : in    std_logic; -- for l in 0 to L-1
      w_oh_in_d_enable : in    std_logic; -- for d in 0 to D-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      y_out_n_enable : in    std_logic; -- for n in 0 to N-1
      y_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_h_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_oh_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- X input stream.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_multi_head_attention;

  component model_scaled_dot_product_attention is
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

      k_in_h_enable : in    std_logic; -- for h in 0 to H-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      q_in_h_enable : in    std_logic; -- for h in 0 to H-1
      q_in_d_enable : in    std_logic; -- for d in 0 to D-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      v_in_h_enable : in    std_logic; -- for h in 0 to H-1
      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_k_enable : in    std_logic; -- for k in 0 to K-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      u_out_n_enable : in    std_logic; -- for n in 0 to N-1
      u_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- X input stream.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- U result stream.
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scaled_dot_product_attention;

  -- INPUTS

  component model_inputs_vector is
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

      w_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w_in_x_enable : in    std_logic; -- for x in 0 to X-1

      k_in_r_enable : in    std_logic; -- for r in 0 to R-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_w_enable : in    std_logic; -- for w in 0 to W-1

      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_s_enable : in    std_logic; -- for s in 0 to S-1

      d_in_r_enable : in    std_logic; -- for r in 0 to R-1
      d_in_d_enable : in    std_logic; -- for d in 0 to D-1
      d_in_p_enable : in    std_logic; -- for p in 0 to P-1

      x_in_l_enable : in    std_logic; -- for l in 0 to L-1
      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_x_enable : in    std_logic; -- for x in 0 to X-1

      r_in_l_enable : in    std_logic; -- for l in 0 to L-1
      r_in_n_enable : in    std_logic; -- for n in 0 to N-1
      r_in_r_enable : in    std_logic; -- for r in 0 to R-1
      r_in_w_enable : in    std_logic; -- for w in 0 to W-1

      xi_in_l_enable : in    std_logic; -- for l in 0 to L-1
      xi_in_n_enable : in    std_logic; -- for n in 0 to N-1
      xi_in_s_enable : in    std_logic; -- for s in 0 to S-1

      rho_in_l_enable : in    std_logic; -- for l in 0 to L-1
      rho_in_n_enable : in    std_logic; -- for n in 0 to N-1
      rho_in_r_enable : in    std_logic; -- for r in 0 to R-1
      rho_in_p_enable : in    std_logic; -- for p in 0 to P-1

      x_out_l_enable : in    std_logic; -- for l in 0 to L-1
      x_out_n_enable : in    std_logic; -- for n in 0 to N-1
      x_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_q_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_p_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- X result stream.
      x_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_inputs_vector;

  component model_keys_vector is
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

      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      k_out_n_enable : in    std_logic; -- for n in 0 to N-1
      k_out_k_enable : in    std_logic; -- for k in 0 to K-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- K result stream.
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_keys_vector;

  component model_queries_vector is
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

      q_in_n_enable : in    std_logic; -- for n in 0 to N-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      k_out_n_enable : in    std_logic; -- for n in 0 to N-1
      k_out_k_enable : in    std_logic; -- for k in 0 to K-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with Q.
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- K result stream.
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_queries_vector;

  component model_values_vector is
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

      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_v_enable : in    std_logic; -- for v in 0 to V-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      v_out_n_enable : in    std_logic; -- for n in 0 to N-1
      v_out_v_enable : in    std_logic; -- for v in 0 to V-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with V.
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- V result stream.
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_values_vector;

  -- FUNCTIONS

  component model_layer_norm is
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

      z_in_n_enable : in    std_logic; -- for n in 0 to N-1
      z_in_d_enable : in    std_logic; -- for d in 0 to D-1

      gamma_in_n_enable : in    std_logic; -- for n in 0 to N-1
      gamma_in_d_enable : in    std_logic; -- for d in 0 to D-1

      beta_in_n_enable : in    std_logic; -- for n in 0 to N-1
      beta_in_d_enable : in    std_logic; -- for d in 0 to D-1

      n_out_n_enable : in    std_logic; -- for n in 0 to N-1
      n_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with Z.
      z_in     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      gamma_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      beta_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- N result stream.
      n_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_layer_norm;

  component model_positional_encoding is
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

      x_in_l_enable : in    std_logic; -- for l in 0 to L-1
      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      pe_in_l_enable : in    std_logic; -- for l in 0 to L-1
      pe_in_n_enable : in    std_logic; -- for n in 0 to N-1
      pe_in_d_enable : in    std_logic; -- for d in 0 to D-1

      y_out_l_enable : in    std_logic; -- for l in 0 to L-1
      y_out_n_enable : in    std_logic; -- for n in 0 to N-1
      y_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      pe_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_positional_encoding;

  -- FNN

  component accelerator_fnn is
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

      w1_in_m_enable : in    std_logic; -- for m in 0 to M-1
      w1_in_d_enable : in    std_logic; -- for d in 0 to D-1

      b1_in_m_enable : in    std_logic; -- for m in 0 to M-1

      w2_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w2_in_m_enable : in    std_logic; -- for m in 0 to M-1

      b2_in_d_enable : in    std_logic; -- for d in 0 to D-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      y_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      w2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      x_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component accelerator_fnn;

  -- LSTM

  component accelerator_lstm is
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

      w1_in_m_enable : in    std_logic; -- for m in 0 to M-1
      w1_in_d_enable : in    std_logic; -- for d in 0 to D-1

      b1_in_m_enable : in    std_logic; -- for m in 0 to M-1

      w2_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w2_in_m_enable : in    std_logic; -- for m in 0 to M-1

      b2_in_d_enable : in    std_logic; -- for d in 0 to D-1

      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      y_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      w2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      x_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component accelerator_lstm;

  -- TOP

  component model_controller is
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

      w_i_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w_i_in_x_enable : in    std_logic; -- for x in 0 to X-1

      k_i_in_r_enable : in    std_logic; -- for r in 0 to R-1
      k_i_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_i_in_w_enable : in    std_logic; -- for w in 0 to W-1

      v_i_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_i_in_s_enable : in    std_logic; -- for s in 0 to S-1

      d_i_in_r_enable : in    std_logic; -- for r in 0 to R-1
      d_i_in_d_enable : in    std_logic; -- for d in 0 to D-1
      d_i_in_p_enable : in    std_logic; -- for p in 0 to P-1

      x_i_in_l_enable : in    std_logic; -- for l in 0 to L-1
      x_i_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_i_in_x_enable : in    std_logic; -- for x in 0 to X-1

      r_i_in_l_enable : in    std_logic; -- for l in 0 to L-1
      r_i_in_n_enable : in    std_logic; -- for n in 0 to N-1
      r_i_in_r_enable : in    std_logic; -- for r in 0 to R-1
      r_i_in_w_enable : in    std_logic; -- for w in 0 to W-1

      xi_i_in_l_enable : in    std_logic; -- for l in 0 to L-1
      xi_i_in_n_enable : in    std_logic; -- for n in 0 to N-1
      xi_i_in_s_enable : in    std_logic; -- for s in 0 to S-1

      rho_i_in_l_enable : in    std_logic; -- for l in 0 to L-1
      rho_i_in_n_enable : in    std_logic; -- for n in 0 to N-1
      rho_i_in_r_enable : in    std_logic; -- for r in 0 to R-1
      rho_i_in_p_enable : in    std_logic; -- for p in 0 to P-1

      w_o_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w_o_in_x_enable : in    std_logic; -- for x in 0 to X-1

      k_o_in_r_enable : in    std_logic; -- for r in 0 to R-1
      k_o_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_o_in_w_enable : in    std_logic; -- for w in 0 to W-1

      v_o_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_o_in_s_enable : in    std_logic; -- for s in 0 to S-1

      d_o_in_r_enable : in    std_logic; -- for r in 0 to R-1
      d_o_in_d_enable : in    std_logic; -- for d in 0 to D-1
      d_o_in_p_enable : in    std_logic; -- for p in 0 to P-1

      x_o_in_l_enable : in    std_logic; -- for l in 0 to L-1
      x_o_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_o_in_x_enable : in    std_logic; -- for x in 0 to X-1

      r_o_in_l_enable : in    std_logic; -- for l in 0 to L-1
      r_o_in_n_enable : in    std_logic; -- for n in 0 to N-1
      r_o_in_r_enable : in    std_logic; -- for r in 0 to R-1
      r_o_in_w_enable : in    std_logic; -- for w in 0 to W-1

      xi_o_in_l_enable : in    std_logic; -- for l in 0 to L-1
      xi_o_in_n_enable : in    std_logic; -- for n in 0 to N-1
      xi_o_in_s_enable : in    std_logic; -- for s in 0 to S-1

      rho_o_in_l_enable : in    std_logic; -- for l in 0 to L-1
      rho_o_in_n_enable : in    std_logic; -- for n in 0 to N-1
      rho_o_in_r_enable : in    std_logic; -- for r in 0 to R-1
      rho_o_in_p_enable : in    std_logic; -- for p in 0 to P-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_h_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_oh_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      z_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Z result stream.
      z_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_controller;

  component model_decoder is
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

      k_in_h_enable : in    std_logic; -- for h in 0 to H-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      q_in_h_enable : in    std_logic; -- for h in 0 to H-1
      q_in_d_enable : in    std_logic; -- for d in 0 to D-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      v_in_h_enable : in    std_logic; -- for h in 0 to H-1
      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_k_enable : in    std_logic; -- for k in 0 to K-1

      w_oh_in_l_enable : in    std_logic; -- for l in 0 to L-1
      w_oh_in_d_enable : in    std_logic; -- for d in 0 to D-1

      w1_in_m_enable : in    std_logic; -- for m in 0 to M-1
      w1_in_d_enable : in    std_logic; -- for d in 0 to D-1

      b1_in_m_enable : in    std_logic; -- for m in 0 to M-1

      w2_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w2_in_m_enable : in    std_logic; -- for m in 0 to M-1

      b2_in_d_enable : in    std_logic; -- for d in 0 to D-1

      x_in_l_enable : in    std_logic; -- for l in 0 to L-1
      x_in_n_enable : in    std_logic; -- for n in 0 to N-1
      x_in_d_enable : in    std_logic; -- for d in 0 to D-1

      z_in_l_enable : in    std_logic; -- for l in 0 to L-1
      z_in_n_enable : in    std_logic; -- for n in 0 to N-1
      z_in_d_enable : in    std_logic; -- for d in 0 to D-1

      z_out_l_enable : in    std_logic; -- for l in 0 to L-1
      z_out_n_enable : in    std_logic; -- for n in 0 to N-1
      z_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_h_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_oh_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b1_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b2_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      z_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Z result stream.
      z_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_decoder;

  component model_encoder is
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

      k_in_h_enable : in    std_logic; -- for h in 0 to H-1
      k_in_d_enable : in    std_logic; -- for d in 0 to D-1
      k_in_k_enable : in    std_logic; -- for k in 0 to K-1

      q_in_h_enable : in    std_logic; -- for h in 0 to H-1
      q_in_d_enable : in    std_logic; -- for d in 0 to D-1
      q_in_k_enable : in    std_logic; -- for k in 0 to K-1

      v_in_h_enable : in    std_logic; -- for h in 0 to H-1
      v_in_d_enable : in    std_logic; -- for d in 0 to D-1
      v_in_k_enable : in    std_logic; -- for k in 0 to K-1

      w_oh_in_l_enable : in    std_logic; -- for l in 0 to L-1
      w_oh_in_d_enable : in    std_logic; -- for d in 0 to D-1

      w1_in_m_enable : in    std_logic; -- for m in 0 to M-1
      w1_in_d_enable : in    std_logic; -- for d in 0 to D-1

      b1_in_m_enable : in    std_logic; -- for m in 0 to M-1

      w2_in_d_enable : in    std_logic; -- for d in 0 to D-1
      w2_in_m_enable : in    std_logic; -- for m in 0 to M-1

      b2_in_d_enable : in    std_logic; -- for d in 0 to D-1

      pe_in_l_enable : in    std_logic; -- for l in 0 to L-1
      pe_in_n_enable : in    std_logic; -- for n in 0 to N-1
      pe_in_d_enable : in    std_logic; -- for d in 0 to D-1

      z_out_l_enable : in    std_logic; -- for l in 0 to L-1
      z_out_n_enable : in    std_logic; -- for n in 0 to N-1
      z_out_d_enable : in    std_logic; -- for d in 0 to D-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_n_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_d_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_h_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_p_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with K.
      k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      q_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_oh_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w1_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      b1_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w2_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      b2_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      k_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      v_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      d_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X_I.
      x_i_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      r_i_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      xi_i_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      rho_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_o_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      k_o_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      v_o_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      d_o_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X_O.
      x_o_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      r_o_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      xi_o_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      rho_o_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- PE input stream.
      pe_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Z result stream.
      z_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_encoder;

  component model_trainer_vector_differentiation is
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
      x_in_l_enable : in    std_logic; -- for l in 0 to L-1

      x_out_t_enable : out   std_logic; -- for t in 0 to T-1
      x_out_l_enable : out   std_logic; -- for l in 0 to L-1

      y_out_t_enable : out   std_logic; -- for l in 0 to T-1
      y_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Active dimension limits for the streamed operands.
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- X input stream.
      x_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Y result stream.
      y_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_trainer_vector_differentiation;

  component model_trainer_matrix_differentiation is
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
  end component model_trainer_matrix_differentiation;

  -- COMPOMENTS

  -- Evaluate the masked multi head attention operation.

  function function_model_masked_multi_head_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix M.
    matrix_m_input : matrix_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the masked scaled dot product attention operation.

  function function_model_masked_scaled_dot_product_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_k_input : matrix_buffer;
    matrix_q_input : matrix_buffer;
    matrix_v_input : matrix_buffer;

    -- Input matrix M.
    matrix_m_input : matrix_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the multi head attention operation.

  function function_model_multi_head_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the scaled dot product attention operation.

  function function_model_scaled_dot_product_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer;

  -- INPUTS

  -- Evaluate the inputs vector operation.

  function function_model_inputs_vector (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_p_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;

    -- Tensor operands and related buffers.
    tensor_x_input   : tensor_buffer;
    array4_r_input   : array4_buffer_t;
    tensor_xi_input  : tensor_buffer;
    array4_rho_input : array4_buffer_t
  ) return tensor_buffer;

  -- Evaluate the keys vector operation.

  function function_model_keys_vector (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_k_input : matrix_buffer;
    matrix_x_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the queries vector operation.

  function function_model_queries_vector (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_x_input : matrix_buffer;
    matrix_q_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the values vector operation.

  function function_model_values_vector (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_x_input : matrix_buffer;
    matrix_v_input : matrix_buffer
  ) return matrix_buffer;

  -- FUNCTIONS

  -- Evaluate the layer norm operation.

  function function_model_layer_norm (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_z_input     : matrix_buffer;
    matrix_gamma_input : matrix_buffer;
    matrix_beta_input  : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the positional encoding operation.

  function function_model_positional_encoding (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_x_input  : tensor_buffer;
    tensor_pe_input : tensor_buffer
  ) return tensor_buffer;

  -- CONVOLUTIONAL

  -- Evaluate the FNN convolutional controller operation.

  function function_model_fnn_convolutional_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer;

  -- STANDARD

  -- Evaluate the FNN standard controller operation.

  function function_model_fnn_standard_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer;

  -- CONVOLUTIONAL

  -- Evaluate the LSTM convolutional controller operation.

  function function_model_lstm_convolutional_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer;

  -- STANDARD

  -- Evaluate the LSTM standard controller operation.

  function function_model_lstm_standard_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer;

  -- TOP

  -- Evaluate the decoder operation.

  function function_model_decoder (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Tensor operands.
    tensor_x_input : tensor_buffer;
    tensor_z_input : tensor_buffer
  ) return tensor_buffer;

  -- Evaluate the encoder operation.

  function function_model_encoder (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input tensor X.
    tensor_x_input : tensor_buffer
  ) return tensor_buffer;

  -- Evaluate the controller operation.

  function function_model_controller (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_p_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w_i_input : matrix_buffer;
    tensor_k_i_input : tensor_buffer;
    matrix_v_i_input : matrix_buffer;
    tensor_d_i_input : tensor_buffer;

    -- Tensor operands and related buffers.
    tensor_x_i_input   : tensor_buffer;
    array4_r_i_input   : array4_buffer_t;
    tensor_xi_i_input  : tensor_buffer;
    array4_rho_i_input : array4_buffer_t;

    -- Matrix operands and related buffers.
    matrix_w_o_input : matrix_buffer;
    tensor_k_o_input : tensor_buffer;
    matrix_v_o_input : matrix_buffer;
    tensor_d_o_input : tensor_buffer;

    -- Tensor operands and related buffers.
    tensor_x_o_input   : tensor_buffer;
    array4_r_o_input   : array4_buffer_t;
    tensor_xi_o_input  : tensor_buffer;
    array4_rho_o_input : array4_buffer_t;

    -- Input tensor PE.
    tensor_pe_input : tensor_buffer
  ) return tensor_buffer;

end package model_ann_controller_vhdl_pkg;

package body model_ann_controller_vhdl_pkg is

  -- COMPOMENTS

  -- Evaluate the masked multi head attention operation.

  function function_model_masked_multi_head_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix M.
    matrix_m_input : matrix_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_y_output : matrix_buffer;

  begin

    return matrix_y_output;

  end function function_model_masked_multi_head_attention;

  -- Evaluate the masked scaled dot product attention operation.

  function function_model_masked_scaled_dot_product_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_k_input : matrix_buffer;
    matrix_q_input : matrix_buffer;
    matrix_v_input : matrix_buffer;

    -- Input matrix M.
    matrix_m_input : matrix_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer is

    -- Local matrix storage for the input operands.
    variable matrix_k_int : matrix_buffer;
    variable matrix_q_int : matrix_buffer;
    variable matrix_v_int : matrix_buffer;

    -- Intermediate matrix arithmetic result.
    variable matrix_operation_int : matrix_buffer;
    variable matrix_dimension_int : matrix_buffer;

    -- Buffer the matrix results.
    variable matrix_u_output : matrix_buffer;

  begin

    matrix_k_int := function_model_keys_vector (
                                                size_n_in => size_n_in,
                                                size_d_in => size_d_in,
                                                size_k_in => size_k_in,

                                                matrix_k_input => matrix_k_input,
                                                matrix_x_input => matrix_x_input
                                              );

    matrix_q_int := function_model_keys_vector (
                                                size_n_in => size_n_in,
                                                size_d_in => size_d_in,
                                                size_k_in => size_k_in,

                                                matrix_k_input => matrix_q_input,
                                                matrix_x_input => matrix_x_input
                                              );

    matrix_operation_int := function_matrix_transpose (
                                                       size_i_in => size_n_in,
                                                       size_j_in => size_n_in,

                                                       matrix_input => matrix_k_int
                                                     );

    matrix_operation_int := function_matrix_product (
                                                     size_a_i_in => size_n_in,
                                                     size_a_j_in => size_n_in,
                                                     size_b_i_in => size_n_in,
                                                     size_b_j_in => size_n_in,

                                                     matrix_a_input => matrix_q_int,
                                                     matrix_b_input => matrix_operation_int
                                                   );

    matrix_operation_int := function_matrix_float_adder (
                                                         operation => '0',

                                                         size_i_in => size_n_in,
                                                         size_j_in => size_n_in,

                                                         matrix_a_input => matrix_operation_int,
                                                         matrix_b_input => matrix_m_input
                                                       );

    for i in 0 to to_integer(unsigned(size_n_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_n_in)) - 1 loop

        matrix_dimension_int(i, j) := to_slv(to_float(sqrt(to_real(to_float(size_d_in, float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    matrix_operation_int := function_matrix_float_divider (
                                                           size_i_in => size_n_in,
                                                           size_j_in => size_n_in,

                                                           matrix_a_input => matrix_operation_int,
                                                           matrix_b_input => matrix_dimension_int
                                                         );

    matrix_operation_int := function_matrix_softmax (
                                                     size_i_in => size_n_in,
                                                     size_j_in => size_n_in,

                                                     matrix_input => matrix_operation_int
                                                   );

    matrix_v_int := function_model_keys_vector (
                                                size_n_in => size_n_in,
                                                size_d_in => size_d_in,
                                                size_k_in => size_k_in,

                                                matrix_k_input => matrix_v_input,
                                                matrix_x_input => matrix_x_input
                                              );

    matrix_u_output := function_matrix_product (
                                                size_a_i_in => size_n_in,
                                                size_a_j_in => size_n_in,
                                                size_b_i_in => size_n_in,
                                                size_b_j_in => size_n_in,

                                                matrix_a_input => matrix_operation_int,
                                                matrix_b_input => matrix_v_int
                                              );

    return matrix_u_output;

  end function function_model_masked_scaled_dot_product_attention;

  -- Evaluate the multi head attention operation.

  function function_model_multi_head_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_y_output : matrix_buffer;

  begin

    return matrix_y_output;

  end function function_model_multi_head_attention;

  -- Evaluate the scaled dot product attention operation.

  function function_model_scaled_dot_product_attention (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix X.
    matrix_x_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_u_output : matrix_buffer;

  begin

    return matrix_u_output;

  end function function_model_scaled_dot_product_attention;

  -- INPUTS

  -- Evaluate the inputs vector operation.

  function function_model_inputs_vector (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_p_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;

    -- Tensor operands and related buffers.
    tensor_x_input   : tensor_buffer;
    array4_r_input   : array4_buffer_t;
    tensor_xi_input  : tensor_buffer;
    array4_rho_input : array4_buffer_t
  ) return tensor_buffer is

    -- Local matrix storage for the input operands.
    variable matrix_x_int  : matrix_buffer;
    variable matrix_xi_int : matrix_buffer;

    -- Local tensor storage for the input operands.
    variable tensor_r_int   : tensor_buffer;
    variable tensor_rho_int : tensor_buffer;

    -- Buffer the tensor results.
    variable tensor_x_output : tensor_buffer;

  begin

    -- X(l;n;d) = W(d;x)·x(l;n;x) + K(i;d;k)·r(l;n;i;k) + D(i;d;p)·rho(l;n;i;p) + V(d;s)·xi(l;n;s)

    for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

      for n in 0 to to_integer(unsigned(size_n_in)) - 1 loop

        for x in 0 to to_integer(unsigned(size_x_in)) - 1 loop

          matrix_x_int(n, x) := tensor_x_input(l, n, x);

        end loop;

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for k in 0 to to_integer(unsigned(size_w_in)) - 1 loop

            tensor_r_int(n, i, k) := array4_r_input(l, n, i, k);

          end loop;

          for p in 0 to to_integer(unsigned(size_p_in)) - 1 loop

            tensor_rho_int(n, i, p) := array4_rho_input(l, n, i, p);

          end loop;

        end loop;

        for s in 0 to to_integer(unsigned(size_s_in)) - 1 loop

          matrix_xi_int(n, s) := tensor_xi_input(l, n, s);

        end loop;

        -- W(d;x)·x(l;n;x)

        -- K(i;d;k)·r(l;n;i;k)
        for d in 0 to to_integer(unsigned(size_d_in)) - 1 loop

          for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          end loop;

        end loop;

      -- D(i;d;p)·rho(l;n;i;p)

      -- V(d;s)·xi(l;n;s)

      end loop;

    end loop;

    return tensor_x_output;

  end function function_model_inputs_vector;

  -- Evaluate the keys vector operation.

  function function_model_keys_vector (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_k_input : matrix_buffer;
    matrix_x_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_k_output : matrix_buffer;

  begin

    -- K(n;k) = X(n;d)·K(d;k)
    matrix_k_output := function_matrix_product (
                                                size_a_i_in => size_n_in,
                                                size_a_j_in => size_d_in,
                                                size_b_i_in => size_d_in,
                                                size_b_j_in => size_k_in,

                                                matrix_a_input => matrix_x_input,
                                                matrix_b_input => matrix_k_input
                                              );

    return matrix_k_output;

  end function function_model_keys_vector;

  -- Evaluate the queries vector operation.

  function function_model_queries_vector (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_x_input : matrix_buffer;
    matrix_q_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_q_output : matrix_buffer;

  begin

    -- Q(n;k) = X(n;d)·Q(d;k)
    matrix_q_output := function_matrix_product (
                                                size_a_i_in => size_n_in,
                                                size_a_j_in => size_d_in,
                                                size_b_i_in => size_d_in,
                                                size_b_j_in => size_k_in,

                                                matrix_a_input => matrix_x_input,
                                                matrix_b_input => matrix_q_input
                                              );

    return matrix_q_output;

  end function function_model_queries_vector;

  -- Evaluate the values vector operation.

  function function_model_values_vector (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_x_input : matrix_buffer;
    matrix_v_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_v_output : matrix_buffer;

  begin

    -- V(n;v) = X(n;d)·V(d;v)
    matrix_v_output := function_matrix_product (
                                                size_a_i_in => size_n_in,
                                                size_a_j_in => size_d_in,
                                                size_b_i_in => size_d_in,
                                                size_b_j_in => size_v_in,

                                                matrix_a_input => matrix_x_input,
                                                matrix_b_input => matrix_v_input
                                              );

    return matrix_v_output;

  end function function_model_values_vector;

  -- FUNCTIONS

  -- Evaluate the layer norm operation.

  function function_model_layer_norm (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_z_input     : matrix_buffer;
    matrix_gamma_input : matrix_buffer;
    matrix_beta_input  : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_n_output : matrix_buffer;

  begin

    return matrix_n_output;

  end function function_model_layer_norm;

  -- Evaluate the positional encoding operation.

  function function_model_positional_encoding (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_x_input  : tensor_buffer;
    tensor_pe_input : tensor_buffer
  ) return tensor_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_one_int   : real;
    variable scalar_operation_two_int   : real;
    variable scalar_operation_three_int : real;

    -- Buffer the tensor results.
    variable tensor_y_output : tensor_buffer;

  begin

    scalar_operation_three_int := to_real(to_float(size_d_in, float64'high, -float64'low));

    -- Data Outputs
    for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

      for n in 0 to to_integer(unsigned(size_n_in)) - 1 loop

        for d in 0 to to_integer(unsigned(size_d_in)) - 1 loop

          scalar_operation_one_int := to_real(to_float(tensor_pe_input(l, n, d), float64'high, -float64'low));
          scalar_operation_two_int := to_real(to_float(tensor_x_input(l, n, d), float64'high, -float64'low));

          if (tensor_x_input(l, n, d)(0) = '0') then
            tensor_y_output(l, n, d) := to_slv(to_float(sin(scalar_operation_one_int / 10000.0 ** (2.0 * scalar_operation_two_int / scalar_operation_three_int)), float64'high, -float64'low));
          else
            tensor_y_output(l, n, d) := to_slv(to_float(cos(scalar_operation_one_int / 10000.0 ** (2.0 * scalar_operation_two_int / scalar_operation_three_int)), float64'high, -float64'low));
          end if;

        end loop;

      end loop;

    end loop;

    return tensor_y_output;

  end function function_model_positional_encoding;

  -- CONVOLUTIONAL

  -- Evaluate the FNN convolutional controller operation.

  function function_model_fnn_convolutional_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate vector arithmetic result.
    variable vector_operation_int : vector_buffer;

    -- Buffer the vector results.
    variable vector_y_output : vector_buffer;

  begin

    -- y(n;d) = W2(d;m)*(sigmoid(W1(m;d)*x(n;d) + b1(m))) + b2(d)

    -- W1(m;d)*x(n;d)
    vector_operation_int := function_matrix_vector_convolution (
                                                                size_a_i_in => size_m_in,
                                                                size_a_j_in => size_d_in,
                                                                size_b_in   => size_d_in,

                                                                matrix_a_input => matrix_w1_input,
                                                                vector_b_input => vector_x_input
                                                              );

    -- b1(m)
    vector_operation_int := function_vector_float_adder (
                                                         operation => '0',

                                                         size_in => size_m_in,

                                                         vector_a_input => vector_operation_int,
                                                         vector_b_input => vector_b1_input
                                                       );

    -- sigmoid(.)
    vector_operation_int := function_vector_logistic (
                                                      size_in => size_m_in,

                                                      vector_input => vector_operation_int
                                                    );

    -- W2(d;m)*sigmoid(.)
    vector_operation_int := function_matrix_vector_convolution (
                                                                size_a_i_in => size_d_in,
                                                                size_a_j_in => size_m_in,
                                                                size_b_in   => size_m_in,

                                                                matrix_a_input => matrix_w2_input,
                                                                vector_b_input => vector_operation_int
                                                              );

    -- b2(d)
    vector_y_output := function_vector_float_adder (
                                                    operation => '0',

                                                    size_in => size_d_in,

                                                    vector_a_input => vector_operation_int,
                                                    vector_b_input => vector_b2_input
                                                  );

    return vector_y_output;

  end function function_model_fnn_convolutional_controller;

  -- STANDARD

  -- Evaluate the FNN standard controller operation.

  function function_model_fnn_standard_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate vector arithmetic result.
    variable vector_operation_int : vector_buffer;

    -- Buffer the vector results.
    variable vector_y_output : vector_buffer;

  begin

    -- y(n;d) = W2(d;m)·(sigmoid(W1(m;d)·x(n;d) + b1(m))) + b2(d)

    -- W1(m;d)·x(n;d)
    vector_operation_int := function_matrix_vector_product (
                                                            size_a_i_in => size_m_in,
                                                            size_a_j_in => size_d_in,
                                                            size_b_in   => size_d_in,

                                                            matrix_a_input => matrix_w1_input,
                                                            vector_b_input => vector_x_input
                                                          );

    -- b1(m)
    vector_operation_int := function_vector_float_adder (
                                                         operation => '0',

                                                         size_in => size_m_in,

                                                         vector_a_input => vector_operation_int,
                                                         vector_b_input => vector_b1_input
                                                       );

    -- sigmoid(.)
    vector_operation_int := function_vector_logistic (
                                                      size_in => size_m_in,

                                                      vector_input => vector_operation_int
                                                    );

    -- W2(d;m)·sigmoid(.)
    vector_operation_int := function_matrix_vector_product (
                                                            size_a_i_in => size_d_in,
                                                            size_a_j_in => size_m_in,
                                                            size_b_in   => size_m_in,

                                                            matrix_a_input => matrix_w2_input,
                                                            vector_b_input => vector_operation_int
                                                          );

    -- b2(d)
    vector_y_output := function_vector_float_adder (
                                                    operation => '0',

                                                    size_in => size_d_in,

                                                    vector_a_input => vector_operation_int,
                                                    vector_b_input => vector_b2_input
                                                  );

    return vector_y_output;

  end function function_model_fnn_standard_controller;

  -- CONVOLUTIONAL

  -- Evaluate the LSTM convolutional controller operation.

  function function_model_lstm_convolutional_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate vector arithmetic result.
    variable vector_operation_int : vector_buffer;

    -- Buffer the vector results.
    variable vector_y_output : vector_buffer;

  begin

    -- y(n;d) = W2(d;m)*(sigmoid(W1(m;d)*x(n;d) + b1(m))) + b2(d)

    -- W1(m;d)*x(n;d)
    vector_operation_int := function_matrix_vector_convolution (
                                                                size_a_i_in => size_m_in,
                                                                size_a_j_in => size_d_in,
                                                                size_b_in   => size_d_in,

                                                                matrix_a_input => matrix_w1_input,
                                                                vector_b_input => vector_x_input
                                                              );

    -- b1(m)
    vector_operation_int := function_vector_float_adder (
                                                         operation => '0',

                                                         size_in => size_m_in,

                                                         vector_a_input => vector_operation_int,
                                                         vector_b_input => vector_b1_input
                                                       );

    -- sigmoid(.)
    vector_operation_int := function_vector_logistic (
                                                      size_in => size_m_in,

                                                      vector_input => vector_operation_int
                                                    );

    -- W2(d;m)*sigmoid(.)
    vector_operation_int := function_matrix_vector_convolution (
                                                                size_a_i_in => size_d_in,
                                                                size_a_j_in => size_m_in,
                                                                size_b_in   => size_m_in,

                                                                matrix_a_input => matrix_w2_input,
                                                                vector_b_input => vector_operation_int
                                                              );

    -- b2(d)
    vector_y_output := function_vector_float_adder (
                                                    operation => '0',

                                                    size_in => size_d_in,

                                                    vector_a_input => vector_operation_int,
                                                    vector_b_input => vector_b2_input
                                                  );

    return vector_y_output;

  end function function_model_lstm_convolutional_controller;

  -- STANDARD

  -- Evaluate the LSTM standard controller operation.

  function function_model_lstm_standard_controller (
    -- Active bounds for the operand loops.
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input vector X.
    vector_x_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate vector arithmetic result.
    variable vector_operation_int : vector_buffer;

    -- Buffer the vector results.
    variable vector_y_output : vector_buffer;

  begin

    -- y(n;d) = W2(d;m)·(sigmoid(W1(m;d)·x(n;d) + b1(m))) + b2(d)

    -- W1(m;d)·x(n;d)
    vector_operation_int := function_matrix_vector_product (
                                                            size_a_i_in => size_m_in,
                                                            size_a_j_in => size_d_in,
                                                            size_b_in   => size_d_in,

                                                            matrix_a_input => matrix_w1_input,
                                                            vector_b_input => vector_x_input
                                                          );

    -- b1(m)
    vector_operation_int := function_vector_float_adder (
                                                         operation => '0',

                                                         size_in => size_m_in,

                                                         vector_a_input => vector_operation_int,
                                                         vector_b_input => vector_b1_input
                                                       );

    -- sigmoid(.)
    vector_operation_int := function_vector_logistic (
                                                      size_in => size_m_in,

                                                      vector_input => vector_operation_int
                                                    );

    -- W2(d;m)·sigmoid(.)
    vector_operation_int := function_matrix_vector_product (
                                                            size_a_i_in => size_d_in,
                                                            size_a_j_in => size_m_in,
                                                            size_b_in   => size_m_in,

                                                            matrix_a_input => matrix_w2_input,
                                                            vector_b_input => vector_operation_int
                                                          );

    -- b2(d)
    vector_y_output := function_vector_float_adder (
                                                    operation => '0',

                                                    size_in => size_d_in,

                                                    vector_a_input => vector_operation_int,
                                                    vector_b_input => vector_b2_input
                                                  );

    return vector_y_output;

  end function function_model_lstm_standard_controller;

  -- TOP

  -- Evaluate the decoder operation.

  function function_model_decoder (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Tensor operands.
    tensor_x_input : tensor_buffer;
    tensor_z_input : tensor_buffer
  ) return tensor_buffer is

    -- Local matrix storage for the input operands.
    variable matrix_gamma_input : matrix_buffer;
    variable matrix_beta_input  : matrix_buffer;

    -- Local matrix storage for the input operands.
    variable matrix_m_input : matrix_buffer;

    -- Local vector storage for the input operands.
    variable vector_x_int : vector_buffer;
    variable vector_y_int : vector_buffer;

    -- Local matrix storage for the input operands.
    variable matrix_x_int : matrix_buffer;
    variable matrix_y_int : matrix_buffer;
    variable matrix_z_int : matrix_buffer;

    -- Buffer the tensor results.
    variable tensor_z_output : tensor_buffer;

  begin

    for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

      for n in 0 to to_integer(unsigned(size_n_in)) - 1 loop

        for d in 0 to to_integer(unsigned(size_d_in)) - 1 loop

          matrix_x_int(n, d) := tensor_x_input(l, n, d);

        end loop;

      end loop;

      matrix_y_int := function_model_masked_multi_head_attention (
                                                                  size_n_in => size_n_in,
                                                                  size_d_in => size_d_in,
                                                                  size_k_in => size_k_in,
                                                                  size_v_in => size_v_in,
                                                                  size_h_in => size_h_in,

                                                                  tensor_k_input => tensor_k_input,
                                                                  tensor_q_input => tensor_q_input,
                                                                  tensor_v_input => tensor_v_input,

                                                                  matrix_m_input => matrix_m_input,

                                                                  matrix_w_oh_input => matrix_w_oh_input,

                                                                  matrix_x_input => matrix_x_int
                                                                );

      matrix_z_int := function_matrix_float_adder (
                                                   operation => '0',

                                                   size_i_in => size_n_in,
                                                   size_j_in => size_d_in,

                                                   matrix_a_input => matrix_x_int,
                                                   matrix_b_input => matrix_y_int
                                                 );

      matrix_x_int := function_model_layer_norm (
                                                 size_n_in => size_n_in,
                                                 size_d_in => size_d_in,

                                                 matrix_z_input     => matrix_z_int,
                                                 matrix_gamma_input => matrix_gamma_input,
                                                 matrix_beta_input  => matrix_beta_input
                                               );

      for n in 0 to to_integer(unsigned(size_n_in)) - 1 loop

        for d in 0 to to_integer(unsigned(size_d_in)) - 1 loop

          matrix_z_int(n, d) := tensor_z_input(l, n, d);

        end loop;

      end loop;

      matrix_y_int := function_model_multi_head_attention (
                                                           size_n_in => size_n_in,
                                                           size_d_in => size_d_in,
                                                           size_k_in => size_k_in,
                                                           size_v_in => size_v_in,
                                                           size_h_in => size_h_in,

                                                           tensor_k_input => tensor_k_input,
                                                           tensor_q_input => tensor_q_input,
                                                           tensor_v_input => tensor_v_input,

                                                           matrix_w_oh_input => matrix_w_oh_input,

                                                           matrix_x_input => matrix_x_int
                                                         );

      matrix_z_int := function_matrix_float_adder (
                                                   operation => '0',

                                                   size_i_in => size_n_in,
                                                   size_j_in => size_d_in,

                                                   matrix_a_input => matrix_x_int,
                                                   matrix_b_input => matrix_y_int
                                                 );

      matrix_x_int := function_model_layer_norm (
                                                 size_n_in => size_n_in,
                                                 size_d_in => size_d_in,

                                                 matrix_z_input     => matrix_z_int,
                                                 matrix_gamma_input => matrix_gamma_input,
                                                 matrix_beta_input  => matrix_beta_input
                                               );

      vector_y_int := function_model_fnn_standard_controller (
                                                              size_n_in => size_n_in,
                                                              size_d_in => size_d_in,
                                                              size_m_in => size_m_in,

                                                              matrix_w1_input => matrix_w1_input,
                                                              vector_b1_input => vector_b1_input,

                                                              matrix_w2_input => matrix_w2_input,
                                                              vector_b2_input => vector_b2_input,

                                                              vector_x_input => vector_x_int
                                                            );

      matrix_z_int := function_matrix_float_adder (
                                                   operation => '0',

                                                   size_i_in => size_n_in,
                                                   size_j_in => size_d_in,

                                                   matrix_a_input => matrix_x_int,
                                                   matrix_b_input => matrix_y_int
                                                 );

      matrix_x_int := function_model_layer_norm (
                                                 size_n_in => size_n_in,
                                                 size_d_in => size_d_in,

                                                 matrix_z_input     => matrix_z_int,
                                                 matrix_gamma_input => matrix_gamma_input,
                                                 matrix_beta_input  => matrix_beta_input
                                               );

    end loop;

    return tensor_z_output;

  end function function_model_decoder;

  -- Evaluate the encoder operation.

  function function_model_encoder (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Input tensor X.
    tensor_x_input : tensor_buffer
  ) return tensor_buffer is

    -- Local matrix storage for the input operands.
    variable matrix_gamma_input : matrix_buffer;
    variable matrix_beta_input  : matrix_buffer;

    -- Local vector storage for the input operands.
    variable vector_x_int : vector_buffer;
    variable vector_y_int : vector_buffer;

    -- Local matrix storage for the input operands.
    variable matrix_x_int : matrix_buffer;
    variable matrix_y_int : matrix_buffer;
    variable matrix_z_int : matrix_buffer;

    -- Buffer the tensor results.
    variable tensor_z_output : tensor_buffer;

  begin

    for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

      for n in 0 to to_integer(unsigned(size_n_in)) - 1 loop

        for d in 0 to to_integer(unsigned(size_d_in)) - 1 loop

          matrix_z_int(n, d) := tensor_x_input(l, n, d);

        end loop;

      end loop;

      matrix_y_int := function_model_multi_head_attention (
                                                           size_n_in => size_n_in,
                                                           size_d_in => size_d_in,
                                                           size_k_in => size_k_in,
                                                           size_v_in => size_v_in,
                                                           size_h_in => size_h_in,

                                                           tensor_k_input => tensor_k_input,
                                                           tensor_q_input => tensor_q_input,
                                                           tensor_v_input => tensor_v_input,

                                                           matrix_w_oh_input => matrix_w_oh_input,

                                                           matrix_x_input => matrix_x_int
                                                         );

      matrix_z_int := function_matrix_float_adder (
                                                   operation => '0',

                                                   size_i_in => size_n_in,
                                                   size_j_in => size_d_in,

                                                   matrix_a_input => matrix_x_int,
                                                   matrix_b_input => matrix_y_int
                                                 );

      matrix_x_int := function_model_layer_norm (
                                                 size_n_in => size_n_in,
                                                 size_d_in => size_d_in,

                                                 matrix_z_input     => matrix_z_int,
                                                 matrix_gamma_input => matrix_gamma_input,
                                                 matrix_beta_input  => matrix_beta_input
                                               );

      vector_y_int := function_model_fnn_standard_controller (
                                                              size_n_in => size_n_in,
                                                              size_d_in => size_d_in,
                                                              size_m_in => size_m_in,

                                                              matrix_w1_input => matrix_w1_input,
                                                              vector_b1_input => vector_b1_input,

                                                              matrix_w2_input => matrix_w2_input,
                                                              vector_b2_input => vector_b2_input,

                                                              vector_x_input => vector_x_int
                                                            );

      matrix_z_int := function_matrix_float_adder (
                                                   operation => '0',

                                                   size_i_in => size_n_in,
                                                   size_j_in => size_d_in,

                                                   matrix_a_input => matrix_x_int,
                                                   matrix_b_input => matrix_y_int
                                                 );

      matrix_x_int := function_model_layer_norm (
                                                 size_n_in => size_n_in,
                                                 size_d_in => size_d_in,

                                                 matrix_z_input     => matrix_z_int,
                                                 matrix_gamma_input => matrix_gamma_input,
                                                 matrix_beta_input  => matrix_beta_input
                                               );

    end loop;

    return tensor_z_output;

  end function function_model_encoder;

  -- Evaluate the controller operation.

  function function_model_controller (
    -- Active bounds for the operand loops.
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_d_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_v_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_h_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_p_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_k_input : tensor_buffer;
    tensor_q_input : tensor_buffer;
    tensor_v_input : tensor_buffer;

    -- Input matrix W.
    matrix_w_oh_input : matrix_buffer;

    -- Matrix operands and related buffers.
    matrix_w1_input : matrix_buffer;
    vector_b1_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w2_input : matrix_buffer;
    vector_b2_input : vector_buffer;

    -- Matrix operands and related buffers.
    matrix_w_i_input : matrix_buffer;
    tensor_k_i_input : tensor_buffer;
    matrix_v_i_input : matrix_buffer;
    tensor_d_i_input : tensor_buffer;

    -- Tensor operands and related buffers.
    tensor_x_i_input   : tensor_buffer;
    array4_r_i_input   : array4_buffer_t;
    tensor_xi_i_input  : tensor_buffer;
    array4_rho_i_input : array4_buffer_t;

    -- Matrix operands and related buffers.
    matrix_w_o_input : matrix_buffer;
    tensor_k_o_input : tensor_buffer;
    matrix_v_o_input : matrix_buffer;
    tensor_d_o_input : tensor_buffer;

    -- Tensor operands and related buffers.
    tensor_x_o_input   : tensor_buffer;
    array4_r_o_input   : array4_buffer_t;
    tensor_xi_o_input  : tensor_buffer;
    array4_rho_o_input : array4_buffer_t;

    -- Input tensor PE.
    tensor_pe_input : tensor_buffer
  ) return tensor_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_x_in_int  : tensor_buffer;
    variable tensor_x_out_int : tensor_buffer;

    -- Local tensor storage for the input operands.
    variable tensor_x_int : tensor_buffer;
    variable tensor_y_int : tensor_buffer;
    variable tensor_z_int : tensor_buffer;

    -- Buffer the tensor results.
    variable tensor_z_output : tensor_buffer;

  begin

    -- Input Embedding
    tensor_x_in_int := function_model_inputs_vector (
                                                     size_l_in => size_l_in,
                                                     size_n_in => size_n_in,
                                                     size_d_in => size_d_in,
                                                     size_k_in => size_k_in,
                                                     size_v_in => size_v_in,
                                                     size_x_in => size_x_in,
                                                     size_w_in => size_w_in,
                                                     size_r_in => size_r_in,
                                                     size_p_in => size_p_in,
                                                     size_s_in => size_s_in,

                                                     matrix_w_input => matrix_w_i_input,
                                                     tensor_k_input => tensor_k_i_input,
                                                     matrix_v_input => matrix_v_i_input,
                                                     tensor_d_input => tensor_d_i_input,

                                                     tensor_x_input   => tensor_x_i_input,
                                                     array4_r_input   => array4_r_i_input,
                                                     tensor_xi_input  => tensor_xi_i_input,
                                                     array4_rho_input => array4_rho_i_input
                                                   );

    tensor_x_in_int := function_model_positional_encoding (
                                                           size_l_in => size_l_in,
                                                           size_n_in => size_n_in,
                                                           size_d_in => size_d_in,

                                                           tensor_x_input  => tensor_x_in_int,
                                                           tensor_pe_input => tensor_pe_input
                                                         );

    tensor_x_in_int := function_tensor_float_adder (
                                                    operation => '0',

                                                    size_i_in => size_l_in,
                                                    size_j_in => size_n_in,
                                                    size_k_in => size_d_in,

                                                    tensor_a_input => tensor_x_in_int,
                                                    tensor_b_input => tensor_y_int
                                                  );

    -- Output Embedding
    tensor_x_out_int := function_model_inputs_vector (
                                                      size_l_in => size_l_in,
                                                      size_n_in => size_n_in,
                                                      size_d_in => size_d_in,
                                                      size_k_in => size_k_in,
                                                      size_v_in => size_v_in,
                                                      size_x_in => size_x_in,
                                                      size_w_in => size_w_in,
                                                      size_r_in => size_r_in,
                                                      size_p_in => size_p_in,
                                                      size_s_in => size_s_in,

                                                      matrix_w_input => matrix_w_o_input,
                                                      tensor_k_input => tensor_k_o_input,
                                                      matrix_v_input => matrix_v_o_input,
                                                      tensor_d_input => tensor_d_o_input,

                                                      tensor_x_input   => tensor_x_o_input,
                                                      array4_r_input   => array4_r_o_input,
                                                      tensor_xi_input  => tensor_xi_o_input,
                                                      array4_rho_input => array4_rho_o_input
                                                    );

    tensor_x_out_int := function_model_positional_encoding (
                                                            size_l_in => size_l_in,
                                                            size_n_in => size_n_in,
                                                            size_d_in => size_d_in,

                                                            tensor_x_input  => tensor_x_out_int,
                                                            tensor_pe_input => tensor_pe_input
                                                          );

    tensor_x_out_int := function_tensor_float_adder (
                                                     operation => '0',

                                                     size_i_in => size_l_in,
                                                     size_j_in => size_n_in,
                                                     size_k_in => size_d_in,

                                                     tensor_a_input => tensor_x_out_int,
                                                     tensor_b_input => tensor_y_int
                                                   );

    -- Encoder
    tensor_z_output := function_model_encoder (
                                               size_l_in => size_l_in,
                                               size_n_in => size_n_in,
                                               size_d_in => size_d_in,
                                               size_m_in => size_m_in,
                                               size_k_in => size_k_in,
                                               size_v_in => size_v_in,
                                               size_h_in => size_h_in,

                                               tensor_k_input => tensor_k_input,
                                               tensor_q_input => tensor_q_input,
                                               tensor_v_input => tensor_v_input,

                                               matrix_w_oh_input => matrix_w_oh_input,

                                               matrix_w1_input => matrix_w1_input,
                                               vector_b1_input => vector_b1_input,

                                               matrix_w2_input => matrix_w2_input,
                                               vector_b2_input => vector_b2_input,

                                               tensor_x_input => tensor_x_int);

    -- Decoder
    tensor_z_output := function_model_decoder (
                                               size_l_in => size_l_in,
                                               size_n_in => size_n_in,
                                               size_d_in => size_d_in,
                                               size_m_in => size_m_in,
                                               size_k_in => size_k_in,
                                               size_v_in => size_v_in,
                                               size_h_in => size_h_in,

                                               tensor_k_input => tensor_k_input,
                                               tensor_q_input => tensor_q_input,
                                               tensor_v_input => tensor_v_input,

                                               matrix_w_oh_input => matrix_w_oh_input,

                                               matrix_w1_input => matrix_w1_input,
                                               vector_b1_input => vector_b1_input,

                                               matrix_w2_input => matrix_w2_input,
                                               vector_b2_input => vector_b2_input,

                                               tensor_x_input => tensor_x_out_int,
                                               tensor_z_input => tensor_z_int);

    return tensor_z_output;

  end function function_model_controller;

end package body model_ann_controller_vhdl_pkg;
