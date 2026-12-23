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
  use work.accelerator_arithmetic_vhdl_pkg.all;
  use work.accelerator_math_vhdl_pkg.all;

-- Define shared ANN controller declarations for the RTL hierarchy.
package accelerator_ann_controller_vhdl_pkg is

  -- COMPOMENTS

  component accelerator_masked_multi_head_attention is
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
  end component accelerator_masked_multi_head_attention;

  component accelerator_masked_scaled_dot_product_attention is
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
  end component accelerator_masked_scaled_dot_product_attention;

  component accelerator_multi_head_attention is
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
  end component accelerator_multi_head_attention;

  component accelerator_scaled_dot_product_attention is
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
  end component accelerator_scaled_dot_product_attention;

  -- INPUTS

  component accelerator_inputs_vector is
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
  end component accelerator_inputs_vector;

  component accelerator_keys_vector is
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
  end component accelerator_keys_vector;

  component accelerator_queries_vector is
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
  end component accelerator_queries_vector;

  component accelerator_values_vector is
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
  end component accelerator_values_vector;

  -- FUNCTIONS

  component accelerator_layer_norm is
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
  end component accelerator_layer_norm;

  component accelerator_positional_encoding is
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
  end component accelerator_positional_encoding;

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

  component accelerator_controller is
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
  end component accelerator_controller;

  component accelerator_decoder is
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
  end component accelerator_decoder;

  component accelerator_encoder is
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
  end component accelerator_encoder;

end package accelerator_ann_controller_vhdl_pkg;
