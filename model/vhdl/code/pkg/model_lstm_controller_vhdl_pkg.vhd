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
  use work.model_arithmetic_vhdl_pkg.all;
  use work.model_math_vhdl_pkg.all;
  use work.model_dnc_core_vhdl_pkg.all;

-- Define shared LSTM controller declarations for the behavioral model.
package model_lstm_controller_vhdl_pkg is

  -- Types

  -- Bundle the updated weights and biases.

  type trainer_output_t is record
    -- Weight and bias arrays returned by the trainer.
    matrix_w_output : matrix_buffer;
    tensor_k_output : tensor_buffer;
    matrix_v_output : matrix_buffer;
    tensor_d_output : tensor_buffer;
    matrix_u_output : matrix_buffer;
    vector_b_output : vector_buffer;
  end record trainer_output_t;

  -- Components

  component model_activation_gate_vector is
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

      d_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      d_in_l_enable : in    std_logic; -- for l in 0 to L-1
      d_in_m_enable : in    std_logic; -- for m in 0 to M-1

      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_m_enable : out   std_logic; -- for m in 0 to M-1

      u_in_l_enable : in    std_logic; -- for l in 0 to L-1
      u_in_p_enable : in    std_logic; -- for p in 0 to L-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_in_l_enable : in    std_logic; -- for l in 0 to L-1
      v_in_s_enable : in    std_logic; -- for s in 0 to S-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_in_enable : in    std_logic; -- for l in 0 to L-1

      b_out_enable : out   std_logic; -- for l in 0 to L-1

      x_in_enable : in    std_logic; -- for x in 0 to X-1

      x_out_enable : out   std_logic; -- for x in 0 to X-1

      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      a_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- A result stream.
      a_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_activation_gate_vector;

  component model_activation_trainer is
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

      x_in_t_enable : in    std_logic; -- for t in 0 to X-1
      x_in_x_enable : in    std_logic; -- for x in 0 to X-1

      x_out_t_enable : out   std_logic; -- for t in 0 to X-1
      x_out_x_enable : out   std_logic; -- for x in 0 to X-1

      r_in_t_enable : in    std_logic; -- for t in 0 to T-1
      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_t_enable : out   std_logic; -- for t in 0 to T-1
      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_t_enable : in    std_logic; -- for t in 0 to T-1
      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_t_enable : out   std_logic; -- for t in 0 to T-1
      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_t_enable : in    std_logic; -- for t in 0 to T-1
      xi_in_s_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_t_enable : out   std_logic; -- for t in 0 to T-1
      xi_out_s_enable : out   std_logic; -- for s in 0 to S-1

      h_in_t_enable : in    std_logic; -- for t in 0 to T-1
      h_in_l_enable : in    std_logic; -- for l in 0 to L-1

      h_out_t_enable : out   std_logic; -- for t in 0 to T-1
      h_out_l_enable : out   std_logic; -- for l in 0 to L-1

      a_in_t_enable : in    std_logic; -- for t in 0 to T-1
      a_in_l_enable : in    std_logic; -- for l in 0 to L-1

      a_out_t_enable : out   std_logic; -- for t in 0 to T-1
      a_out_l_enable : out   std_logic; -- for l in 0 to L-1

      i_in_t_enable : in    std_logic; -- for t in 0 to T-1
      i_in_l_enable : in    std_logic; -- for l in 0 to L-1

      i_out_t_enable : out   std_logic; -- for t in 0 to T-1
      i_out_l_enable : out   std_logic; -- for l in 0 to L-1

      s_in_t_enable : in    std_logic; -- for t in 0 to T-1
      s_in_l_enable : in    std_logic; -- for l in 0 to L-1

      s_out_t_enable : out   std_logic; -- for t in 0 to T-1
      s_out_l_enable : out   std_logic; -- for l in 0 to L-1

      w_out_l_enable : out   std_logic; -- for l in 0 to L-1
      w_out_x_enable : out   std_logic; -- for x in 0 to X-1

      k_out_l_enable : out   std_logic; -- for l in 0 to L-1
      k_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      k_out_k_enable : out   std_logic; -- for k in 0 to W-1

      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_m_enable : out   std_logic; -- for s in 0 to M-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with A.
      a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      i_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      s_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_activation_trainer;

  component model_input_gate_vector is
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

      d_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      d_in_l_enable : in    std_logic; -- for l in 0 to L-1
      d_in_m_enable : in    std_logic; -- for m in 0 to M-1

      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_m_enable : out   std_logic; -- for m in 0 to M-1

      u_in_l_enable : in    std_logic; -- for l in 0 to L-1
      u_in_p_enable : in    std_logic; -- for p in 0 to L-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_in_l_enable : in    std_logic; -- for l in 0 to L-1
      v_in_s_enable : in    std_logic; -- for s in 0 to S-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_in_enable : in    std_logic; -- for l in 0 to L-1

      b_out_enable : out   std_logic; -- for l in 0 to L-1

      x_in_enable : in    std_logic; -- for x in 0 to X-1

      x_out_enable : out   std_logic; -- for x in 0 to X-1

      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      i_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- I result stream.
      i_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_input_gate_vector;

  component model_input_trainer is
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

      x_in_t_enable : in    std_logic; -- for t in 0 to X-1
      x_in_x_enable : in    std_logic; -- for x in 0 to X-1

      x_out_t_enable : out   std_logic; -- for t in 0 to X-1
      x_out_x_enable : out   std_logic; -- for x in 0 to X-1

      r_in_t_enable : in    std_logic; -- for t in 0 to T-1
      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_t_enable : out   std_logic; -- for t in 0 to T-1
      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_t_enable : in    std_logic; -- for t in 0 to T-1
      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_t_enable : out   std_logic; -- for t in 0 to T-1
      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_t_enable : in    std_logic; -- for t in 0 to T-1
      xi_in_s_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_t_enable : out   std_logic; -- for t in 0 to T-1
      xi_out_s_enable : out   std_logic; -- for s in 0 to S-1

      h_in_t_enable : in    std_logic; -- for t in 0 to T-1
      h_in_l_enable : in    std_logic; -- for l in 0 to L-1

      h_out_t_enable : out   std_logic; -- for t in 0 to T-1
      h_out_l_enable : out   std_logic; -- for l in 0 to L-1

      a_in_t_enable : in    std_logic; -- for t in 0 to T-1
      a_in_l_enable : in    std_logic; -- for l in 0 to L-1

      a_out_t_enable : out   std_logic; -- for t in 0 to T-1
      a_out_l_enable : out   std_logic; -- for l in 0 to L-1

      i_in_t_enable : in    std_logic; -- for t in 0 to T-1
      i_in_l_enable : in    std_logic; -- for l in 0 to L-1

      i_out_t_enable : out   std_logic; -- for t in 0 to T-1
      i_out_l_enable : out   std_logic; -- for l in 0 to L-1

      s_in_t_enable : in    std_logic; -- for t in 0 to T-1
      s_in_l_enable : in    std_logic; -- for l in 0 to L-1

      s_out_t_enable : out   std_logic; -- for t in 0 to T-1
      s_out_l_enable : out   std_logic; -- for l in 0 to L-1

      w_out_l_enable : out   std_logic; -- for l in 0 to L-1
      w_out_x_enable : out   std_logic; -- for x in 0 to X-1

      k_out_l_enable : out   std_logic; -- for l in 0 to L-1
      k_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      k_out_k_enable : out   std_logic; -- for k in 0 to W-1

      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_m_enable : out   std_logic; -- for s in 0 to M-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with A.
      a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      i_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      s_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_input_trainer;

  component model_output_gate_vector is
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

      d_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      d_in_l_enable : in    std_logic; -- for l in 0 to L-1
      d_in_m_enable : in    std_logic; -- for m in 0 to M-1

      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_m_enable : out   std_logic; -- for m in 0 to M-1

      u_in_l_enable : in    std_logic; -- for l in 0 to L-1
      u_in_p_enable : in    std_logic; -- for p in 0 to L-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_in_l_enable : in    std_logic; -- for l in 0 to L-1
      v_in_s_enable : in    std_logic; -- for s in 0 to S-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_in_enable : in    std_logic; -- for l in 0 to L-1

      b_out_enable : out   std_logic; -- for l in 0 to L-1

      x_in_enable : in    std_logic; -- for x in 0 to X-1

      x_out_enable : out   std_logic; -- for x in 0 to X-1

      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      o_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- O result stream.
      o_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_output_gate_vector;

  component model_output_trainer is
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

      x_in_t_enable : in    std_logic; -- for t in 0 to X-1
      x_in_x_enable : in    std_logic; -- for x in 0 to X-1

      x_out_t_enable : out   std_logic; -- for t in 0 to X-1
      x_out_x_enable : out   std_logic; -- for x in 0 to X-1

      r_in_t_enable : in    std_logic; -- for t in 0 to T-1
      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_t_enable : out   std_logic; -- for t in 0 to T-1
      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_t_enable : in    std_logic; -- for t in 0 to T-1
      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_t_enable : out   std_logic; -- for t in 0 to T-1
      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_t_enable : in    std_logic; -- for t in 0 to T-1
      xi_in_s_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_t_enable : out   std_logic; -- for t in 0 to T-1
      xi_out_s_enable : out   std_logic; -- for s in 0 to S-1

      h_in_t_enable : in    std_logic; -- for t in 0 to T-1
      h_in_l_enable : in    std_logic; -- for l in 0 to L-1

      h_out_t_enable : out   std_logic; -- for t in 0 to T-1
      h_out_l_enable : out   std_logic; -- for l in 0 to L-1

      a_in_t_enable : in    std_logic; -- for t in 0 to T-1
      a_in_l_enable : in    std_logic; -- for l in 0 to L-1

      a_out_t_enable : out   std_logic; -- for t in 0 to T-1
      a_out_l_enable : out   std_logic; -- for l in 0 to L-1

      o_in_t_enable : in    std_logic; -- for t in 0 to T-1
      o_in_l_enable : in    std_logic; -- for l in 0 to L-1

      o_out_t_enable : out   std_logic; -- for t in 0 to T-1
      o_out_l_enable : out   std_logic; -- for l in 0 to L-1

      w_out_l_enable : out   std_logic; -- for l in 0 to L-1
      w_out_x_enable : out   std_logic; -- for x in 0 to X-1

      k_out_l_enable : out   std_logic; -- for l in 0 to L-1
      k_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      k_out_k_enable : out   std_logic; -- for k in 0 to W-1

      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_m_enable : out   std_logic; -- for s in 0 to M-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with A.
      a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      o_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_output_trainer;

  component model_forget_gate_vector is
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

      d_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      d_in_l_enable : in    std_logic; -- for l in 0 to L-1
      d_in_m_enable : in    std_logic; -- for m in 0 to M-1

      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_m_enable : out   std_logic; -- for m in 0 to M-1

      u_in_l_enable : in    std_logic; -- for l in 0 to L-1
      u_in_p_enable : in    std_logic; -- for p in 0 to L-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_in_l_enable : in    std_logic; -- for l in 0 to L-1
      v_in_s_enable : in    std_logic; -- for s in 0 to S-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_in_enable : in    std_logic; -- for l in 0 to L-1

      b_out_enable : out   std_logic; -- for l in 0 to L-1

      x_in_enable : in    std_logic; -- for x in 0 to X-1

      x_out_enable : out   std_logic; -- for x in 0 to X-1

      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      f_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- F result stream.
      f_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_forget_gate_vector;

  component model_forget_trainer is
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

      x_in_t_enable : in    std_logic; -- for t in 0 to X-1
      x_in_x_enable : in    std_logic; -- for x in 0 to X-1

      x_out_t_enable : out   std_logic; -- for t in 0 to X-1
      x_out_x_enable : out   std_logic; -- for x in 0 to X-1

      r_in_t_enable : in    std_logic; -- for t in 0 to T-1
      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_t_enable : out   std_logic; -- for t in 0 to T-1
      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_t_enable : in    std_logic; -- for t in 0 to T-1
      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_t_enable : out   std_logic; -- for t in 0 to T-1
      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_t_enable : in    std_logic; -- for t in 0 to T-1
      xi_in_s_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_t_enable : out   std_logic; -- for t in 0 to T-1
      xi_out_s_enable : out   std_logic; -- for s in 0 to S-1

      h_in_t_enable : in    std_logic; -- for t in 0 to T-1
      h_in_l_enable : in    std_logic; -- for l in 0 to L-1

      h_out_t_enable : out   std_logic; -- for t in 0 to T-1
      h_out_l_enable : out   std_logic; -- for l in 0 to L-1

      f_in_t_enable : in    std_logic; -- for t in 0 to T-1
      f_in_l_enable : in    std_logic; -- for l in 0 to L-1

      f_out_t_enable : out   std_logic; -- for t in 0 to T-1
      f_out_l_enable : out   std_logic; -- for l in 0 to L-1

      s_in_t_enable : in    std_logic; -- for t in 0 to T-1
      s_in_l_enable : in    std_logic; -- for l in 0 to L-1

      s_out_t_enable : out   std_logic; -- for t in 0 to T-1
      s_out_l_enable : out   std_logic; -- for l in 0 to L-1

      w_out_l_enable : out   std_logic; -- for l in 0 to L-1
      w_out_x_enable : out   std_logic; -- for x in 0 to X-1

      k_out_l_enable : out   std_logic; -- for l in 0 to L-1
      k_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      k_out_k_enable : out   std_logic; -- for k in 0 to W-1

      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_m_enable : out   std_logic; -- for s in 0 to M-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_out_l_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_t_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with F.
      f_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      s_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_forget_trainer;

  component model_state_gate_vector is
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

      i_in_enable : in    std_logic; -- for l in 0 to L-1
      f_in_enable : in    std_logic; -- for l in 0 to L-1
      a_in_enable : in    std_logic; -- for l in 0 to L-1

      i_out_enable : out   std_logic; -- for l in 0 to L-1
      f_out_enable : out   std_logic; -- for l in 0 to L-1
      a_out_enable : out   std_logic; -- for l in 0 to L-1

      s_in_enable : in    std_logic; -- for l in 0 to L-1

      s_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with S.
      s_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      i_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      f_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- S result stream.
      s_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_state_gate_vector;

  component model_hidden_gate_vector is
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

      s_in_enable : in    std_logic; -- for l in 0 to L-1
      o_in_enable : in    std_logic; -- for l in 0 to L-1

      s_out_enable : out   std_logic; -- for l in 0 to L-1
      o_out_enable : out   std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Input streams starting with S.
      s_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      o_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- H result stream.
      h_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_hidden_gate_vector;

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

      d_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      d_in_l_enable : in    std_logic; -- for l in 0 to L-1
      d_in_m_enable : in    std_logic; -- for m in 0 to M-1

      d_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      d_out_l_enable : out   std_logic; -- for l in 0 to L-1
      d_out_m_enable : out   std_logic; -- for m in 0 to M-1

      u_in_l_enable : in    std_logic; -- for l in 0 to L-1
      u_in_p_enable : in    std_logic; -- for p in 0 to L-1

      u_out_l_enable : out   std_logic; -- for l in 0 to L-1
      u_out_p_enable : out   std_logic; -- for p in 0 to L-1

      v_in_l_enable : in    std_logic; -- for l in 0 to L-1
      v_in_s_enable : in    std_logic; -- for s in 0 to S-1

      v_out_l_enable : out   std_logic; -- for l in 0 to L-1
      v_out_s_enable : out   std_logic; -- for s in 0 to S-1

      b_in_enable : in    std_logic; -- for l in 0 to L-1

      b_out_enable : out   std_logic; -- for l in 0 to L-1

      x_in_enable : in    std_logic; -- for x in 0 to X-1

      x_out_enable : out   std_logic; -- for x in 0 to X-1

      r_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      r_in_k_enable : in    std_logic; -- for k in 0 to W-1

      r_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      r_out_k_enable : out   std_logic; -- for k in 0 to W-1

      rho_in_i_enable : in    std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_in_m_enable : in    std_logic; -- for m in 0 to M-1

      rho_out_i_enable : out   std_logic; -- for i in 0 to R-1 (read heads flow)
      rho_out_m_enable : out   std_logic; -- for m in 0 to M-1

      xi_in_enable : in    std_logic; -- for s in 0 to S-1

      xi_out_enable : out   std_logic; -- for s in 0 to S-1

      h_in_enable : in    std_logic; -- for l in 0 to L-1

      h_out_enable : out   std_logic; -- for l in 0 to L-1

      -- Active dimension limits for the streamed operands.
      size_x_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_w_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_l_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_r_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_s_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_m_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Controller parameters presented to the datapath.
      w_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      d_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      u_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      v_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Input streams starting with X.
      x_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      r_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      rho_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      xi_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      h_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);

      -- Weight and bias results from the controller update.
      w_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      d_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      k_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      u_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      v_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);
      b_out : out   std_logic_vector(DATA_SIZE - 1 downto 0);

      -- H result stream.
      h_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_controller;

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

  -- Functions

  -- Evaluate the trainer vector differentiation operation.

  function function_trainer_vector_differentiation (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the trainer matrix differentiation operation.

  function function_trainer_matrix_differentiation (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer
  ) return tensor_buffer;

  -- CONVOLUTIONAL

  -- Evaluate the activation convolutional gate vector operation.

  function function_model_activation_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the input convolutional gate vector operation.

  function function_model_input_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the output convolutional gate vector operation.

  function function_model_output_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the forget convolutional gate vector operation.

  function function_model_forget_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the state convolutional gate vector operation.

  function function_model_state_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_i_input : vector_buffer;
    vector_f_input : vector_buffer;
    vector_a_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the hidden convolutional gate vector operation.

  function function_model_hidden_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_o_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the LSTM convolutional controller operation.

  function function_model_lstm_convolutional_controller (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- STANDARD

  -- Evaluate the activation standard gate vector operation.

  function function_model_activation_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the input standard gate vector operation.

  function function_model_input_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the output standard gate vector operation.

  function function_model_output_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the forget standard gate vector operation.

  function function_model_forget_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Evaluate the state standard gate vector operation.

  function function_model_state_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_i_input : vector_buffer;
    vector_f_input : vector_buffer;
    vector_a_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the hidden standard gate vector operation.

  function function_model_hidden_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_o_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the LSTM standard controller operation.

  function function_model_lstm_standard_controller (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer;

  -- Trainer

  -- Compute training updates for the LSTM activation w path.

  function function_model_lstm_activation_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector X.
    vector_x_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM activation k path.

  function function_model_lstm_activation_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix R.
    matrix_r_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM activation u path.

  function function_model_lstm_activation_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM activation v path.

  function function_model_lstm_activation_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector XI.
    vector_xi_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM activation d path.

  function function_model_lstm_activation_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix RHO.
    matrix_rho_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM activation b path.

  function function_model_lstm_activation_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return vector_buffer;

  -- Compute training updates for the LSTM activation path.

  function function_model_lstm_activation_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return trainer_output_t;

  -- Compute training updates for the LSTM forget w path.

  function function_model_lstm_forget_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector X.
    vector_x_input : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM forget k path.

  function function_model_lstm_forget_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix R.
    matrix_r_input : tensor_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM forget u path.

  function function_model_lstm_forget_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM forget v path.

  function function_model_lstm_forget_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector XI.
    vector_xi_input : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM forget d path.

  function function_model_lstm_forget_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix RHO.
    matrix_rho_input : tensor_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM forget b path.

  function function_model_lstm_forget_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return vector_buffer;

  -- Compute training updates for the LSTM forget path.

  function function_model_lstm_forget_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return trainer_output_t;

  -- Compute training updates for the LSTM input w path.

  function function_model_lstm_input_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector X.
    vector_x_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM input k path.

  function function_model_lstm_input_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix R.
    matrix_r_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM input u path.

  function function_model_lstm_input_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM input v path.

  function function_model_lstm_input_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector XI.
    vector_xi_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM input d path.

  function function_model_lstm_input_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix RHO.
    matrix_rho_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM input b path.

  function function_model_lstm_input_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return vector_buffer;

  -- Compute training updates for the LSTM input path.

  function function_model_lstm_input_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return trainer_output_t;

  -- Compute training updates for the LSTM output w path.

  function function_model_lstm_output_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_x_input : matrix_buffer;
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM output k path.

  function function_model_lstm_output_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_r_input : tensor_buffer;
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM output u path.

  function function_model_lstm_output_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM output v path.

  function function_model_lstm_output_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_xi_input : matrix_buffer;
    vector_h_input  : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return matrix_buffer;

  -- Compute training updates for the LSTM output d path.

  function function_model_lstm_output_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return tensor_buffer;

  -- Compute training updates for the LSTM output b path.

  function function_model_lstm_output_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return vector_buffer;

  -- Compute training updates for the LSTM output path.

  function function_model_lstm_output_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return trainer_output_t;

end package model_lstm_controller_vhdl_pkg;

package body model_lstm_controller_vhdl_pkg is

  -- Functions

  -- Evaluate the trainer vector differentiation operation.

  function function_trainer_vector_differentiation (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer
  ) return matrix_buffer is

    -- Local result storage.
    variable result : matrix_buffer := (others => (others => ZERO_DATA));

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        result(t, l) := fp_mul(fp_sub(vector_input(t, l), vector_input(t - 1, l)), length_in);

      end loop;

    end loop;

    return result;

  end function function_trainer_vector_differentiation;

  -- Evaluate the trainer matrix differentiation operation.

  function function_trainer_matrix_differentiation (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer
  ) return tensor_buffer is

    -- Local result storage.
    variable result : tensor_buffer := (others => (others => (others => ZERO_DATA)));

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

        for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

          result(t, i, l) := fp_mul(fp_sub(matrix_input(t, i, l), matrix_input(t - 1, i, l)), length_in);

        end loop;

      end loop;

    end loop;

    return result;

  end function function_trainer_matrix_differentiation;

  -- CONVOLUTIONAL

  -- Evaluate the activation convolutional gate vector operation.

  function function_model_activation_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_convolution : matrix_buffer;
    variable matrix_convolution : vector_buffer;
    variable vector_adder       : vector_buffer;

    -- Buffer the vector results.
    variable vector_a_output : vector_buffer;

  begin

    -- a(t;l) = tanh(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    -- K(i;l;k)*r(t;i;k)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_w_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_w_in,

                                                              tensor_a_input => tensor_k_input,
                                                              matrix_b_input => matrix_r_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- W(l;x)*x(t;x)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_x_in,
                                                              size_b_in   => size_x_in,

                                                              matrix_a_input => matrix_w_input,
                                                              vector_b_input => vector_x_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- V(l;s)*xi(t;s)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_s_in,
                                                              size_b_in   => size_s_in,

                                                              matrix_a_input => matrix_v_input,
                                                              vector_b_input => vector_xi_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- D(i;l;m)*rho(t;i;m)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_m_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_m_in,

                                                              tensor_a_input => tensor_d_input,
                                                              matrix_b_input => matrix_rho_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- U(l;l)*h(t-1;l)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_l_in,
                                                              size_b_in   => size_l_in,

                                                              matrix_a_input => matrix_u_input,
                                                              vector_b_input => vector_h_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- tanh(i(t;l))
    vector_a_output := function_vector_tanh (
                                             size_in => size_l_in,

                                             vector_input => vector_adder
                                           );

    return vector_a_output;

  end function function_model_activation_convolutional_gate_vector;

  -- Evaluate the input convolutional gate vector operation.

  function function_model_input_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_convolution : matrix_buffer;
    variable matrix_convolution : vector_buffer;
    variable vector_adder       : vector_buffer;

    -- Buffer the vector results.
    variable vector_i_output : vector_buffer;

  begin

    -- i(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    -- K(i;l;k)*r(t;i;k)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_w_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_w_in,

                                                              tensor_a_input => tensor_k_input,
                                                              matrix_b_input => matrix_r_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- W(l;x)*x(t;x)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_x_in,
                                                              size_b_in   => size_x_in,

                                                              matrix_a_input => matrix_w_input,
                                                              vector_b_input => vector_x_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- V(l;s)*xi(t;s)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_s_in,
                                                              size_b_in   => size_s_in,

                                                              matrix_a_input => matrix_v_input,
                                                              vector_b_input => vector_xi_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- D(i;l;m)*rho(t;i;m)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_m_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_m_in,

                                                              tensor_a_input => tensor_d_input,
                                                              matrix_b_input => matrix_rho_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- U(l;l)*h(t-1;l)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_l_in,
                                                              size_b_in   => size_l_in,

                                                              matrix_a_input => matrix_u_input,
                                                              vector_b_input => vector_h_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- logistic(i(t;l))
    vector_i_output := function_vector_logistic (
                                                 size_in => size_l_in,

                                                 vector_input => vector_adder
                                               );

    return vector_i_output;

  end function function_model_input_convolutional_gate_vector;

  -- Evaluate the output convolutional gate vector operation.

  function function_model_output_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_convolution : matrix_buffer;
    variable matrix_convolution : vector_buffer;
    variable vector_adder       : vector_buffer;

    -- Buffer the vector results.
    variable vector_o_output : vector_buffer;

  begin

    -- o(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    -- K(i;l;k)*r(t;i;k)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_w_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_w_in,

                                                              tensor_a_input => tensor_k_input,
                                                              matrix_b_input => matrix_r_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- W(l;x)*x(t;x)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_x_in,
                                                              size_b_in   => size_x_in,

                                                              matrix_a_input => matrix_w_input,
                                                              vector_b_input => vector_x_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- V(l;s)*xi(t;s)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_s_in,
                                                              size_b_in   => size_s_in,

                                                              matrix_a_input => matrix_v_input,
                                                              vector_b_input => vector_xi_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- D(i;l;m)*rho(t;i;m)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_m_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_m_in,

                                                              tensor_a_input => tensor_d_input,
                                                              matrix_b_input => matrix_rho_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- U(l;l)*h(t-1;l)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_l_in,
                                                              size_b_in   => size_l_in,

                                                              matrix_a_input => matrix_u_input,
                                                              vector_b_input => vector_h_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- logistic(o(t;l))
    vector_o_output := function_vector_logistic (
                                                 size_in => size_l_in,

                                                 vector_input => vector_adder
                                               );

    return vector_o_output;

  end function function_model_output_convolutional_gate_vector;

  -- Evaluate the forget convolutional gate vector operation.

  function function_model_forget_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_convolution : matrix_buffer;
    variable matrix_convolution : vector_buffer;
    variable vector_adder       : vector_buffer;

    -- Buffer the vector results.
    variable vector_f_output : vector_buffer;

  begin

    -- f(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))

    -- K(i;l;k)*r(t;i;k)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_w_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_w_in,

                                                              tensor_a_input => tensor_k_input,
                                                              matrix_b_input => matrix_r_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- W(l;x)*x(t;x)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_x_in,
                                                              size_b_in   => size_x_in,

                                                              matrix_a_input => matrix_w_input,
                                                              vector_b_input => vector_x_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- V(l;s)*xi(t;s)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_s_in,
                                                              size_b_in   => size_s_in,

                                                              matrix_a_input => matrix_v_input,
                                                              vector_b_input => vector_xi_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- D(i;l;m)*rho(t;i;m)
    tensor_convolution := function_tensor_matrix_convolution (
                                                              size_a_i_in => size_r_in,
                                                              size_a_j_in => size_l_in,
                                                              size_a_k_in => size_m_in,
                                                              size_b_i_in => size_r_in,
                                                              size_b_j_in => size_m_in,

                                                              tensor_a_input => tensor_d_input,
                                                              matrix_b_input => matrix_rho_input
                                                            );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_convolution
                                             );

    -- U(l;l)*h(t-1;l)
    matrix_convolution := function_matrix_vector_convolution (
                                                              size_a_i_in => size_l_in,
                                                              size_a_j_in => size_l_in,
                                                              size_b_in   => size_l_in,

                                                              matrix_a_input => matrix_u_input,
                                                              vector_b_input => vector_h_input
                                                            );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_convolution
                                               );

    -- logistic(f(t;l))
    vector_f_output := function_vector_logistic (
                                                 size_in => size_l_in,

                                                 vector_input => vector_adder
                                               );

    return vector_f_output;

  end function function_model_forget_convolutional_gate_vector;

  -- Evaluate the state convolutional gate vector operation.

  function function_model_state_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_i_input : vector_buffer;
    vector_f_input : vector_buffer;
    vector_a_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_first_operation_int  : std_logic_vector(DATA_SIZE - 1 downto 0);
    variable scalar_second_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_s_output : vector_buffer;

  begin

    -- s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)

    -- s(t=0;l) = 0

    for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

      scalar_first_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => vector_f_input(l),
                                                                      scalar_b_input => vector_s_input(l)
                                                                    );

      scalar_second_operation_int := function_scalar_float_multiplier (
                                                                       scalar_a_input => vector_i_input(l),
                                                                       scalar_b_input => vector_a_input(l)
                                                                     );

      vector_s_output(l) := function_scalar_float_adder (
                                                         operation => '1',

                                                         scalar_a_input => scalar_first_operation_int,
                                                         scalar_b_input => scalar_second_operation_int
                                                       );

    end loop;

    return vector_s_output;

  end function function_model_state_convolutional_gate_vector;

  -- Evaluate the hidden convolutional gate vector operation.

  function function_model_hidden_convolutional_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_o_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_h_output : vector_buffer;

  begin

    -- h(t;l) = o(t;l) o tanh(s(t;l))

    -- h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output := function_vector_tanh (
                                             size_in => size_l_in,

                                             vector_input => vector_s_input
                                           );

    vector_h_output := function_vector_float_multiplier (
                                                         size_in => size_l_in,

                                                         vector_a_input => vector_o_input,
                                                         vector_b_input => vector_h_output
                                                       );

    return vector_h_output;

  end function function_model_hidden_convolutional_gate_vector;

  -- Evaluate the LSTM convolutional controller operation.

  function function_model_lstm_convolutional_controller (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local vector storage for the input operands.
    variable vector_a_int : vector_buffer;
    variable vector_f_int : vector_buffer;
    variable vector_i_int : vector_buffer;
    variable vector_o_int : vector_buffer;

    -- Local vector storage for the input operands.
    variable vector_s_in_int  : vector_buffer;
    variable vector_s_out_int : vector_buffer;

    -- Buffer the vector results.
    variable vector_h_output : vector_buffer;

  begin

    -- VECTOR_ACTIVATION_STATE

    -- a(t;l) = tanh(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_a_int := function_model_activation_convolutional_gate_vector (
                                                                         size_x_in => size_x_in,
                                                                         size_w_in => size_w_in,
                                                                         size_l_in => size_l_in,
                                                                         size_r_in => size_r_in,
                                                                         size_s_in => size_s_in,
                                                                         size_m_in => size_m_in,

                                                                         matrix_w_input => matrix_w_input,
                                                                         tensor_k_input => tensor_k_input,
                                                                         matrix_u_input => matrix_u_input,
                                                                         matrix_v_input => matrix_v_input,
                                                                         tensor_d_input => tensor_d_input,
                                                                         vector_b_input => vector_b_input,

                                                                         vector_x_input   => vector_x_input,
                                                                         matrix_r_input   => matrix_r_input,
                                                                         vector_xi_input  => vector_xi_input,
                                                                         matrix_rho_input => matrix_rho_input,
                                                                         vector_h_input   => vector_h_input
                                                                       );

    -- VECTOR_FORGET_STATE

    -- f(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_f_int := function_model_forget_convolutional_gate_vector (
                                                                     size_x_in => size_x_in,
                                                                     size_w_in => size_w_in,
                                                                     size_l_in => size_l_in,
                                                                     size_r_in => size_r_in,
                                                                     size_s_in => size_s_in,
                                                                     size_m_in => size_m_in,

                                                                     matrix_w_input => matrix_w_input,
                                                                     tensor_k_input => tensor_k_input,
                                                                     matrix_u_input => matrix_u_input,
                                                                     matrix_v_input => matrix_v_input,
                                                                     tensor_d_input => tensor_d_input,
                                                                     vector_b_input => vector_b_input,

                                                                     vector_x_input   => vector_x_input,
                                                                     matrix_r_input   => matrix_r_input,
                                                                     vector_xi_input  => vector_xi_input,
                                                                     matrix_rho_input => matrix_rho_input,
                                                                     vector_h_input   => vector_h_input
                                                                   );

    -- VECTOR_INPUT_STATE

    -- i(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_i_int := function_model_input_convolutional_gate_vector (
                                                                    size_x_in => size_x_in,
                                                                    size_w_in => size_w_in,
                                                                    size_l_in => size_l_in,
                                                                    size_r_in => size_r_in,
                                                                    size_s_in => size_s_in,
                                                                    size_m_in => size_m_in,

                                                                    matrix_w_input => matrix_w_input,
                                                                    tensor_k_input => tensor_k_input,
                                                                    matrix_u_input => matrix_u_input,
                                                                    matrix_v_input => matrix_v_input,
                                                                    tensor_d_input => tensor_d_input,
                                                                    vector_b_input => vector_b_input,

                                                                    vector_x_input   => vector_x_input,
                                                                    matrix_r_input   => matrix_r_input,
                                                                    vector_xi_input  => vector_xi_input,
                                                                    matrix_rho_input => matrix_rho_input,
                                                                    vector_h_input   => vector_h_input
                                                                  );

    -- VECTOR_STATE_STATE

    -- s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)
    -- s(t=0;l) = 0
    vector_s_out_int := function_model_state_convolutional_gate_vector (
                                                                        size_x_in => size_x_in,
                                                                        size_w_in => size_w_in,
                                                                        size_l_in => size_l_in,
                                                                        size_r_in => size_r_in,
                                                                        size_s_in => size_s_in,
                                                                        size_m_in => size_m_in,

                                                                        vector_s_input => vector_s_in_int,
                                                                        vector_i_input => vector_i_int,
                                                                        vector_f_input => vector_f_int,
                                                                        vector_a_input => vector_a_int
                                                                      );

    -- VECTOR_OUTPUT_GATE

    -- o(t;l) = sigmoid(W(l;x)*x(t;x) + K(i;l;k)*r(t;i;k) + D(i;l;m)*rho(t;i;m) + V(l;s)*xi(t;s) + U(l;l)*h(t-1;l) + b(l))
    vector_o_int := function_model_output_convolutional_gate_vector (
                                                                     size_x_in => size_x_in,
                                                                     size_w_in => size_w_in,
                                                                     size_l_in => size_l_in,
                                                                     size_r_in => size_r_in,
                                                                     size_s_in => size_s_in,
                                                                     size_m_in => size_m_in,

                                                                     matrix_w_input => matrix_w_input,
                                                                     tensor_k_input => tensor_k_input,
                                                                     matrix_u_input => matrix_u_input,
                                                                     matrix_v_input => matrix_v_input,
                                                                     tensor_d_input => tensor_d_input,
                                                                     vector_b_input => vector_b_input,

                                                                     vector_x_input   => vector_x_input,
                                                                     matrix_r_input   => matrix_r_input,
                                                                     vector_xi_input  => vector_xi_input,
                                                                     matrix_rho_input => matrix_rho_input,
                                                                     vector_h_input   => vector_h_input
                                                                   );

    -- VECTOR_HIDDEN_GATE

    -- h(t;l) = o(t;l) o tanh(s(t;l))
    -- h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output := function_model_hidden_convolutional_gate_vector (
                                                                        size_x_in => size_x_in,
                                                                        size_w_in => size_w_in,
                                                                        size_l_in => size_l_in,
                                                                        size_r_in => size_r_in,
                                                                        size_s_in => size_s_in,
                                                                        size_m_in => size_m_in,

                                                                        vector_s_input => vector_s_out_int,
                                                                        vector_o_input => vector_o_int
                                                                      );

    return vector_h_output;

  end function function_model_lstm_convolutional_controller;

  -- STANDARD

  -- Evaluate the activation standard gate vector operation.

  function function_model_activation_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_product : matrix_buffer;
    variable matrix_product : vector_buffer;
    variable vector_adder   : vector_buffer;

    -- Buffer the vector results.
    variable vector_a_output : vector_buffer;

  begin

    -- a(t;l) = tanh(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    -- K(i;l;k)·r(t;i;k)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_w_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_w_in,

                                                      tensor_a_input => tensor_k_input,
                                                      matrix_b_input => matrix_r_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- W(l;x)·x(t;x)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_x_in,
                                                      size_b_in   => size_x_in,

                                                      matrix_a_input => matrix_w_input,
                                                      vector_b_input => vector_x_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- V(l;s)·xi(t;s)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_s_in,
                                                      size_b_in   => size_s_in,

                                                      matrix_a_input => matrix_v_input,
                                                      vector_b_input => vector_xi_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- D(i;l;m)·rho(t;i;m)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_m_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_m_in,

                                                      tensor_a_input => tensor_d_input,
                                                      matrix_b_input => matrix_rho_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- U(l;l)·h(t-1;l)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_l_in,
                                                      size_b_in   => size_l_in,

                                                      matrix_a_input => matrix_u_input,
                                                      vector_b_input => vector_h_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- tanh(i(t;l))
    vector_a_output := function_vector_tanh (
                                             size_in => size_l_in,

                                             vector_input => vector_adder
                                           );

    return vector_a_output;

  end function function_model_activation_standard_gate_vector;

  -- Evaluate the input standard gate vector operation.

  function function_model_input_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_product : matrix_buffer;
    variable matrix_product : vector_buffer;
    variable vector_adder   : vector_buffer;

    -- Buffer the vector results.
    variable vector_i_output : vector_buffer;

  begin

    -- i(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    -- K(i;l;k)·r(t;i;k)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_w_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_w_in,

                                                      tensor_a_input => tensor_k_input,
                                                      matrix_b_input => matrix_r_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- W(l;x)·x(t;x)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_x_in,
                                                      size_b_in   => size_x_in,

                                                      matrix_a_input => matrix_w_input,
                                                      vector_b_input => vector_x_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- V(l;s)·xi(t;s)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_s_in,
                                                      size_b_in   => size_s_in,

                                                      matrix_a_input => matrix_v_input,
                                                      vector_b_input => vector_xi_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- D(i;l;m)·rho(t;i;m)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_m_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_m_in,

                                                      tensor_a_input => tensor_d_input,
                                                      matrix_b_input => matrix_rho_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- U(l;l)·h(t-1;l)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_l_in,
                                                      size_b_in   => size_l_in,

                                                      matrix_a_input => matrix_u_input,
                                                      vector_b_input => vector_h_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- logistic(i(t;l))
    vector_i_output := function_vector_logistic (
                                                 size_in => size_l_in,

                                                 vector_input => vector_adder
                                               );

    return vector_i_output;

  end function function_model_input_standard_gate_vector;

  -- Evaluate the output standard gate vector operation.

  function function_model_output_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_product : matrix_buffer;
    variable matrix_product : vector_buffer;
    variable vector_adder   : vector_buffer;

    -- Buffer the vector results.
    variable vector_o_output : vector_buffer;

  begin

    -- o(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    -- K(i;l;k)·r(t;i;k)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_w_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_w_in,

                                                      tensor_a_input => tensor_k_input,
                                                      matrix_b_input => matrix_r_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- W(l;x)·x(t;x)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_x_in,
                                                      size_b_in   => size_x_in,

                                                      matrix_a_input => matrix_w_input,
                                                      vector_b_input => vector_x_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- V(l;s)·xi(t;s)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_s_in,
                                                      size_b_in   => size_s_in,

                                                      matrix_a_input => matrix_v_input,
                                                      vector_b_input => vector_xi_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- D(i;l;m)·rho(t;i;m)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_m_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_m_in,

                                                      tensor_a_input => tensor_d_input,
                                                      matrix_b_input => matrix_rho_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- U(l;l)·h(t-1;l)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_l_in,
                                                      size_b_in   => size_l_in,

                                                      matrix_a_input => matrix_u_input,
                                                      vector_b_input => vector_h_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- logistic(o(t;l))
    vector_o_output := function_vector_logistic (
                                                 size_in => size_l_in,

                                                 vector_input => vector_adder
                                               );

    return vector_o_output;

  end function function_model_output_standard_gate_vector;

  -- Evaluate the forget standard gate vector operation.

  function function_model_forget_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local tensor storage for the input operands.
    variable tensor_product : matrix_buffer;
    variable matrix_product : vector_buffer;
    variable vector_adder   : vector_buffer;

    -- Buffer the vector results.
    variable vector_f_output : vector_buffer;

  begin

    -- f(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))

    -- K(i;l;k)·r(t;i;k)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_w_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_w_in,

                                                      tensor_a_input => tensor_k_input,
                                                      matrix_b_input => matrix_r_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- W(l;x)·x(t;x)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_x_in,
                                                      size_b_in   => size_x_in,

                                                      matrix_a_input => matrix_w_input,
                                                      vector_b_input => vector_x_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- V(l;s)·xi(t;s)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_s_in,
                                                      size_b_in   => size_s_in,

                                                      matrix_a_input => matrix_v_input,
                                                      vector_b_input => vector_xi_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- D(i;l;m)·rho(t;i;m)
    tensor_product := function_tensor_matrix_product (
                                                      size_a_i_in => size_r_in,
                                                      size_a_j_in => size_l_in,
                                                      size_a_k_in => size_m_in,
                                                      size_b_i_in => size_r_in,
                                                      size_b_j_in => size_m_in,

                                                      tensor_a_input => tensor_d_input,
                                                      matrix_b_input => matrix_rho_input
                                                    );

    vector_adder := function_vector_summation (
                                               size_in   => size_l_in,
                                               length_in => size_r_in,

                                               vector_input => tensor_product
                                             );

    -- U(l;l)·h(t-1;l)
    matrix_product := function_matrix_vector_product (
                                                      size_a_i_in => size_l_in,
                                                      size_a_j_in => size_l_in,
                                                      size_b_in   => size_l_in,

                                                      matrix_a_input => matrix_u_input,
                                                      vector_b_input => vector_h_input
                                                    );

    vector_adder := function_vector_float_adder (
                                                 operation => '0',

                                                 size_in => size_l_in,

                                                 vector_a_input => vector_adder,
                                                 vector_b_input => matrix_product
                                               );

    -- logistic(f(t;l))
    vector_f_output := function_vector_logistic (
                                                 size_in => size_l_in,

                                                 vector_input => vector_adder
                                               );

    return vector_f_output;

  end function function_model_forget_standard_gate_vector;

  -- Evaluate the state standard gate vector operation.

  function function_model_state_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_i_input : vector_buffer;
    vector_f_input : vector_buffer;
    vector_a_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_first_operation_int  : std_logic_vector(DATA_SIZE - 1 downto 0);
    variable scalar_second_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_s_output : vector_buffer;

  begin

    -- s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)

    -- s(t=0;l) = 0

    for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

      scalar_first_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => vector_f_input(l),
                                                                      scalar_b_input => vector_s_input(l)
                                                                    );

      scalar_second_operation_int := function_scalar_float_multiplier (
                                                                       scalar_a_input => vector_i_input(l),
                                                                       scalar_b_input => vector_a_input(l)
                                                                     );

      vector_s_output(l) := function_scalar_float_adder (
                                                         operation => '1',

                                                         scalar_a_input => scalar_first_operation_int,
                                                         scalar_b_input => scalar_second_operation_int
                                                       );

    end loop;

    return vector_s_output;

  end function function_model_state_standard_gate_vector;

  -- Evaluate the hidden standard gate vector operation.

  function function_model_hidden_standard_gate_vector (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_s_input : vector_buffer;
    vector_o_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_h_output : vector_buffer;

  begin

    -- h(t;l) = o(t;l) o tanh(s(t;l))

    -- h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output := function_vector_tanh (
                                             size_in => size_l_in,

                                             vector_input => vector_s_input
                                           );

    vector_h_output := function_vector_float_multiplier (
                                                         size_in => size_l_in,

                                                         vector_a_input => vector_o_input,
                                                         vector_b_input => vector_h_output
                                                       );

    return vector_h_output;

  end function function_model_hidden_standard_gate_vector;

  -- Evaluate the LSTM standard controller operation.

  function function_model_lstm_standard_controller (
    -- Active bounds for the operand loops.
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    -- Vector operands and related buffers.
    vector_x_input   : vector_buffer;
    matrix_r_input   : matrix_buffer;
    vector_xi_input  : vector_buffer;
    matrix_rho_input : matrix_buffer;
    vector_h_input   : vector_buffer
  ) return vector_buffer is

    -- Local vector storage for the input operands.
    variable vector_a_int : vector_buffer;
    variable vector_f_int : vector_buffer;
    variable vector_i_int : vector_buffer;
    variable vector_o_int : vector_buffer;

    -- Local vector storage for the input operands.
    variable vector_s_in_int  : vector_buffer;
    variable vector_s_out_int : vector_buffer;

    -- Buffer the vector results.
    variable vector_h_output : vector_buffer;

  begin

    -- VECTOR_ACTIVATION_STATE

    -- a(t;l) = tanh(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_a_int := function_model_activation_standard_gate_vector (
                                                                    size_x_in => size_x_in,
                                                                    size_w_in => size_w_in,
                                                                    size_l_in => size_l_in,
                                                                    size_r_in => size_r_in,
                                                                    size_s_in => size_s_in,
                                                                    size_m_in => size_m_in,

                                                                    matrix_w_input => matrix_w_input,
                                                                    tensor_k_input => tensor_k_input,
                                                                    matrix_u_input => matrix_u_input,
                                                                    matrix_v_input => matrix_v_input,
                                                                    tensor_d_input => tensor_d_input,
                                                                    vector_b_input => vector_b_input,

                                                                    vector_x_input   => vector_x_input,
                                                                    matrix_r_input   => matrix_r_input,
                                                                    vector_xi_input  => vector_xi_input,
                                                                    matrix_rho_input => matrix_rho_input,
                                                                    vector_h_input   => vector_h_input
                                                                  );

    -- VECTOR_FORGET_STATE

    -- f(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_f_int := function_model_forget_standard_gate_vector (
                                                                size_x_in => size_x_in,
                                                                size_w_in => size_w_in,
                                                                size_l_in => size_l_in,
                                                                size_r_in => size_r_in,
                                                                size_s_in => size_s_in,
                                                                size_m_in => size_m_in,

                                                                matrix_w_input => matrix_w_input,
                                                                tensor_k_input => tensor_k_input,
                                                                matrix_u_input => matrix_u_input,
                                                                matrix_v_input => matrix_v_input,
                                                                tensor_d_input => tensor_d_input,
                                                                vector_b_input => vector_b_input,

                                                                vector_x_input   => vector_x_input,
                                                                matrix_r_input   => matrix_r_input,
                                                                vector_xi_input  => vector_xi_input,
                                                                matrix_rho_input => matrix_rho_input,
                                                                vector_h_input   => vector_h_input
                                                              );

    -- VECTOR_INPUT_STATE

    -- i(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_i_int := function_model_input_standard_gate_vector (
                                                               size_x_in => size_x_in,
                                                               size_w_in => size_w_in,
                                                               size_l_in => size_l_in,
                                                               size_r_in => size_r_in,
                                                               size_s_in => size_s_in,
                                                               size_m_in => size_m_in,

                                                               matrix_w_input => matrix_w_input,
                                                               tensor_k_input => tensor_k_input,
                                                               matrix_u_input => matrix_u_input,
                                                               matrix_v_input => matrix_v_input,
                                                               tensor_d_input => tensor_d_input,
                                                               vector_b_input => vector_b_input,

                                                               vector_x_input   => vector_x_input,
                                                               matrix_r_input   => matrix_r_input,
                                                               vector_xi_input  => vector_xi_input,
                                                               matrix_rho_input => matrix_rho_input,
                                                               vector_h_input   => vector_h_input
                                                             );

    -- VECTOR_STATE_STATE

    -- s(t;l) = f(t;l) o s(t-1;l) + i(t;l) o a(t;l)
    -- s(t=0;l) = 0
    vector_s_out_int := function_model_state_standard_gate_vector (
                                                                   size_x_in => size_x_in,
                                                                   size_w_in => size_w_in,
                                                                   size_l_in => size_l_in,
                                                                   size_r_in => size_r_in,
                                                                   size_s_in => size_s_in,
                                                                   size_m_in => size_m_in,

                                                                   vector_s_input => vector_s_in_int,
                                                                   vector_i_input => vector_i_int,
                                                                   vector_f_input => vector_f_int,
                                                                   vector_a_input => vector_a_int
                                                                 );

    -- VECTOR_OUTPUT_GATE

    -- o(t;l) = sigmoid(W(l;x)·x(t;x) + K(i;l;k)·r(t;i;k) + D(i;l;m)·rho(t;i;m) + V(l;s)·xi(t;s) + U(l;l)·h(t-1;l) + b(l))
    vector_o_int := function_model_output_standard_gate_vector (
                                                                size_x_in => size_x_in,
                                                                size_w_in => size_w_in,
                                                                size_l_in => size_l_in,
                                                                size_r_in => size_r_in,
                                                                size_s_in => size_s_in,
                                                                size_m_in => size_m_in,

                                                                matrix_w_input => matrix_w_input,
                                                                tensor_k_input => tensor_k_input,
                                                                matrix_u_input => matrix_u_input,
                                                                matrix_v_input => matrix_v_input,
                                                                tensor_d_input => tensor_d_input,
                                                                vector_b_input => vector_b_input,

                                                                vector_x_input   => vector_x_input,
                                                                matrix_r_input   => matrix_r_input,
                                                                vector_xi_input  => vector_xi_input,
                                                                matrix_rho_input => matrix_rho_input,
                                                                vector_h_input   => vector_h_input
                                                              );

    -- VECTOR_HIDDEN_GATE

    -- h(t;l) = o(t;l) o tanh(s(t;l))
    -- h(t=0;l) = 0; h(t;l=0) = 0
    vector_h_output := function_model_hidden_standard_gate_vector (
                                                                   size_x_in => size_x_in,
                                                                   size_w_in => size_w_in,
                                                                   size_l_in => size_l_in,
                                                                   size_r_in => size_r_in,
                                                                   size_s_in => size_s_in,
                                                                   size_m_in => size_m_in,

                                                                   vector_s_input => vector_s_out_int,
                                                                   vector_o_input => vector_o_int
                                                                 );

    return vector_h_output;

  end function function_model_lstm_standard_controller;

  -- Trainer

  -- Compute training updates for the LSTM activation w path.

  function function_model_lstm_activation_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector X.
    vector_x_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_x_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(delta_t, vector_i_input(t, l)), fp_sub(ONE_DATA, fp_mul(vector_a_input(t, l), vector_a_input(t, l))));

        for x in 0 to to_integer(unsigned(size_x_in)) - 1 loop

          result(l, x) := fp_add(result(l, x), fp_mul(delta_t, vector_x_input(t, x)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_activation_w_trainer;

  -- Compute training updates for the LSTM activation k path.

  function function_model_lstm_activation_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix R.
    matrix_r_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_w_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(delta_t, vector_i_input(t, l)), fp_sub(ONE_DATA, fp_mul(vector_a_input(t, l), vector_a_input(t, l))));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for k in 0 to to_integer(unsigned(size_w_in)) - 1 loop

            result(l, i, k) := fp_add(result(l, i, k), fp_mul(delta_t, matrix_r_input(t, i, k)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_activation_k_trainer;

  -- Compute training updates for the LSTM activation u path.

  function function_model_lstm_activation_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(delta_t, vector_i_input(t, l)), fp_sub(ONE_DATA, fp_mul(vector_a_input(t, l), vector_a_input(t, l))));

        for p in 0 to to_integer(unsigned(size_l_in)) - 1 loop

          result(l, p) := fp_add(result(l, p), fp_mul(delta_t, vector_h_input(t - 1, p)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_activation_u_trainer;

  -- Compute training updates for the LSTM activation d path.

  function function_model_lstm_activation_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix RHO.
    matrix_rho_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_m_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(delta_t, vector_i_input(t, l)), fp_sub(ONE_DATA, fp_mul(vector_a_input(t, l), vector_a_input(t, l))));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for m in 0 to to_integer(unsigned(size_m_in)) - 1 loop

            result(l, i, m) := fp_add(result(l, i, m), fp_mul(delta_t, matrix_rho_input(t, i, m)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_activation_d_trainer;

  -- Compute training updates for the LSTM activation v path.

  function function_model_lstm_activation_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector XI.
    vector_xi_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_s_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(delta_t, vector_i_input(t, l)), fp_sub(ONE_DATA, fp_mul(vector_a_input(t, l), vector_a_input(t, l))));

        for s in 0 to to_integer(unsigned(size_s_in)) - 1 loop

          result(l, s) := fp_add(result(l, s), fp_mul(delta_t, vector_xi_input(t, s)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_activation_v_trainer;

  -- Compute training updates for the LSTM activation b path.

  function function_model_lstm_activation_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return vector_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : vector_buffer := (others => ZERO_DATA);
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t   := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t   := fp_mul(fp_mul(delta_t, vector_i_input(t, l)), fp_sub(ONE_DATA, fp_mul(vector_a_input(t, l), vector_a_input(t, l))));
        result(l) := fp_add(result(l), delta_t);

      end loop;

    end loop;

    return result;

  end function function_model_lstm_activation_b_trainer;

  -- Compute training updates for the LSTM activation path.

  function function_model_lstm_activation_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return trainer_output_t is

    -- Trainer Variable
    variable matrix_w_output : matrix_buffer;
    variable tensor_k_output : tensor_buffer;
    variable matrix_u_output : matrix_buffer;
    variable matrix_v_output : matrix_buffer;
    variable tensor_d_output : tensor_buffer;
    variable vector_b_output : vector_buffer;

    -- Collect the LSTM update before returning it.
    variable trainer_lstm_output : trainer_output_t;

  begin

    -- TRAINER_STATE

    matrix_w_output := function_model_lstm_activation_w_trainer (
                                                                 size_t_in => size_t_in,
                                                                 size_x_in => size_x_in,
                                                                 size_l_in => size_l_in,

                                                                 vector_x_input => vector_x_input,

                                                                 vector_a_input => vector_a_input,
                                                                 vector_i_input => vector_i_input,
                                                                 vector_s_input => vector_s_input
                                                               );

    tensor_k_output := function_model_lstm_activation_k_trainer (
                                                                 size_t_in => size_t_in,
                                                                 size_w_in => size_w_in,
                                                                 size_l_in => size_l_in,
                                                                 size_r_in => size_r_in,

                                                                 matrix_r_input => matrix_r_input,

                                                                 vector_a_input => vector_a_input,
                                                                 vector_i_input => vector_i_input,
                                                                 vector_s_input => vector_s_input
                                                               );

    tensor_d_output := function_model_lstm_activation_d_trainer (
                                                                 size_t_in => size_t_in,
                                                                 size_l_in => size_l_in,
                                                                 size_r_in => size_r_in,
                                                                 size_m_in => size_m_in,

                                                                 matrix_rho_input => matrix_rho_input,

                                                                 vector_a_input => vector_a_input,
                                                                 vector_i_input => vector_i_input,
                                                                 vector_s_input => vector_s_input
                                                               );

    matrix_v_output := function_model_lstm_activation_v_trainer (
                                                                 size_t_in => size_t_in,
                                                                 size_l_in => size_l_in,
                                                                 size_s_in => size_s_in,

                                                                 vector_xi_input => vector_xi_input,

                                                                 vector_a_input => vector_a_input,
                                                                 vector_i_input => vector_i_input,
                                                                 vector_s_input => vector_s_input
                                                               );

    matrix_u_output := function_model_lstm_activation_u_trainer (
                                                                 size_t_in => size_t_in,
                                                                 size_l_in => size_l_in,

                                                                 vector_h_input => vector_h_input,

                                                                 vector_a_input => vector_a_input,
                                                                 vector_i_input => vector_i_input,
                                                                 vector_s_input => vector_s_input
                                                               );

    vector_b_output := function_model_lstm_activation_b_trainer (
                                                                 size_t_in => size_t_in,
                                                                 size_l_in => size_l_in,

                                                                 vector_a_input => vector_a_input,
                                                                 vector_i_input => vector_i_input,
                                                                 vector_s_input => vector_s_input
                                                               );

    trainer_lstm_output.matrix_w_output := matrix_w_output;
    trainer_lstm_output.tensor_k_output := tensor_k_output;
    trainer_lstm_output.matrix_v_output := matrix_v_output;
    trainer_lstm_output.tensor_d_output := tensor_d_output;
    trainer_lstm_output.matrix_u_output := matrix_u_output;
    trainer_lstm_output.vector_b_output := vector_b_output;

    return trainer_lstm_output;

  end function function_model_lstm_activation_trainer;

  -- Compute training updates for the LSTM forget w path.

  function function_model_lstm_forget_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector X.
    vector_x_input : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_x_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_s_input(t - 1, l)), vector_f_input(t, l)), fp_sub(ONE_DATA, vector_f_input(t, l)));

        for x in 0 to to_integer(unsigned(size_x_in)) - 1 loop

          result(l, x) := fp_add(result(l, x), fp_mul(delta_t, vector_x_input(t, x)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_forget_w_trainer;

  -- Compute training updates for the LSTM forget k path.

  function function_model_lstm_forget_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix R.
    matrix_r_input : tensor_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_w_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_s_input(t - 1, l)), vector_f_input(t, l)), fp_sub(ONE_DATA, vector_f_input(t, l)));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for k in 0 to to_integer(unsigned(size_w_in)) - 1 loop

            result(l, i, k) := fp_add(result(l, i, k), fp_mul(delta_t, matrix_r_input(t, i, k)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_forget_k_trainer;

  -- Compute training updates for the LSTM forget u path.

  function function_model_lstm_forget_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_s_input(t - 1, l)), vector_f_input(t, l)), fp_sub(ONE_DATA, vector_f_input(t, l)));

        for p in 0 to to_integer(unsigned(size_l_in)) - 1 loop

          result(l, p) := fp_add(result(l, p), fp_mul(delta_t, vector_h_input(t - 1, p)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_forget_u_trainer;

  -- Compute training updates for the LSTM forget v path.

  function function_model_lstm_forget_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector XI.
    vector_xi_input : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_s_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_s_input(t - 1, l)), vector_f_input(t, l)), fp_sub(ONE_DATA, vector_f_input(t, l)));

        for s in 0 to to_integer(unsigned(size_s_in)) - 1 loop

          result(l, s) := fp_add(result(l, s), fp_mul(delta_t, vector_xi_input(t, s)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_forget_v_trainer;

  -- Compute training updates for the LSTM forget d path.

  function function_model_lstm_forget_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix RHO.
    matrix_rho_input : tensor_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_m_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_s_input(t - 1, l)), vector_f_input(t, l)), fp_sub(ONE_DATA, vector_f_input(t, l)));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for m in 0 to to_integer(unsigned(size_m_in)) - 1 loop

            result(l, i, m) := fp_add(result(l, i, m), fp_mul(delta_t, matrix_rho_input(t, i, m)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_forget_d_trainer;

  -- Compute training updates for the LSTM forget b path.

  function function_model_lstm_forget_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return vector_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : vector_buffer := (others => ZERO_DATA);
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t   := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t   := fp_mul(fp_mul(fp_mul(delta_t, vector_s_input(t - 1, l)), vector_f_input(t, l)), fp_sub(ONE_DATA, vector_f_input(t, l)));
        result(l) := fp_add(result(l), delta_t);

      end loop;

    end loop;

    return result;

  end function function_model_lstm_forget_b_trainer;

  -- Compute training updates for the LSTM forget path.

  function function_model_lstm_forget_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_f_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return trainer_output_t is

    -- Trainer Variable
    variable matrix_w_output : matrix_buffer;
    variable tensor_k_output : tensor_buffer;
    variable matrix_u_output : matrix_buffer;
    variable matrix_v_output : matrix_buffer;
    variable tensor_d_output : tensor_buffer;
    variable vector_b_output : vector_buffer;

    -- Collect the LSTM update before returning it.
    variable trainer_lstm_output : trainer_output_t;

  begin

    -- TRAINER_STATE

    matrix_w_output := function_model_lstm_forget_w_trainer (
                                                             size_t_in => size_t_in,
                                                             size_x_in => size_x_in,
                                                             size_l_in => size_l_in,

                                                             vector_x_input => vector_x_input,

                                                             vector_f_input => vector_f_input,
                                                             vector_s_input => vector_s_input
                                                           );

    tensor_k_output := function_model_lstm_forget_k_trainer (
                                                             size_t_in => size_t_in,
                                                             size_w_in => size_w_in,
                                                             size_l_in => size_l_in,
                                                             size_r_in => size_r_in,

                                                             matrix_r_input => matrix_r_input,

                                                             vector_f_input => vector_f_input,
                                                             vector_s_input => vector_s_input
                                                           );

    tensor_d_output := function_model_lstm_forget_d_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,
                                                             size_r_in => size_r_in,
                                                             size_m_in => size_m_in,

                                                             matrix_rho_input => matrix_rho_input,

                                                             vector_f_input => vector_f_input,
                                                             vector_s_input => vector_s_input
                                                           );

    matrix_v_output := function_model_lstm_forget_v_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,
                                                             size_s_in => size_s_in,

                                                             vector_xi_input => vector_xi_input,

                                                             vector_f_input => vector_f_input,
                                                             vector_s_input => vector_s_input
                                                           );

    matrix_u_output := function_model_lstm_forget_u_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,

                                                             vector_h_input => vector_h_input,

                                                             vector_f_input => vector_f_input,
                                                             vector_s_input => vector_s_input
                                                           );

    vector_b_output := function_model_lstm_forget_b_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,

                                                             vector_f_input => vector_f_input,
                                                             vector_s_input => vector_s_input
                                                           );

    trainer_lstm_output.matrix_w_output := matrix_w_output;
    trainer_lstm_output.tensor_k_output := tensor_k_output;
    trainer_lstm_output.matrix_v_output := matrix_v_output;
    trainer_lstm_output.tensor_d_output := tensor_d_output;
    trainer_lstm_output.matrix_u_output := matrix_u_output;
    trainer_lstm_output.vector_b_output := vector_b_output;

    return trainer_lstm_output;

  end function function_model_lstm_forget_trainer;

  -- Compute training updates for the LSTM input w path.

  function function_model_lstm_input_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector X.
    vector_x_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_x_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_a_input(t, l)), vector_i_input(t, l)), fp_sub(ONE_DATA, vector_i_input(t, l)));

        for x in 0 to to_integer(unsigned(size_x_in)) - 1 loop

          result(l, x) := fp_add(result(l, x), fp_mul(delta_t, vector_x_input(t, x)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_input_w_trainer;

  -- Compute training updates for the LSTM input k path.

  function function_model_lstm_input_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix R.
    matrix_r_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_w_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_a_input(t, l)), vector_i_input(t, l)), fp_sub(ONE_DATA, vector_i_input(t, l)));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for k in 0 to to_integer(unsigned(size_w_in)) - 1 loop

            result(l, i, k) := fp_add(result(l, i, k), fp_mul(delta_t, matrix_r_input(t, i, k)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_input_k_trainer;

  -- Compute training updates for the LSTM input u path.

  function function_model_lstm_input_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_a_input(t, l)), vector_i_input(t, l)), fp_sub(ONE_DATA, vector_i_input(t, l)));

        for p in 0 to to_integer(unsigned(size_l_in)) - 1 loop

          result(l, p) := fp_add(result(l, p), fp_mul(delta_t, vector_h_input(t - 1, p)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_input_u_trainer;

  -- Compute training updates for the LSTM input v path.

  function function_model_lstm_input_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector XI.
    vector_xi_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_s_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_a_input(t, l)), vector_i_input(t, l)), fp_sub(ONE_DATA, vector_i_input(t, l)));

        for s in 0 to to_integer(unsigned(size_s_in)) - 1 loop

          result(l, s) := fp_add(result(l, s), fp_mul(delta_t, vector_xi_input(t, s)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_input_v_trainer;

  -- Compute training updates for the LSTM input d path.

  function function_model_lstm_input_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input matrix RHO.
    matrix_rho_input : tensor_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_m_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, vector_a_input(t, l)), vector_i_input(t, l)), fp_sub(ONE_DATA, vector_i_input(t, l)));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for m in 0 to to_integer(unsigned(size_m_in)) - 1 loop

            result(l, i, m) := fp_add(result(l, i, m), fp_mul(delta_t, matrix_rho_input(t, i, m)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_input_d_trainer;

  -- Compute training updates for the LSTM input b path.

  function function_model_lstm_input_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return vector_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : vector_buffer := (others => ZERO_DATA);
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t   := fp_sub(vector_s_input(t, l), vector_s_input(t - 1, l));
        delta_t   := fp_mul(fp_mul(fp_mul(delta_t, vector_a_input(t, l)), vector_i_input(t, l)), fp_sub(ONE_DATA, vector_i_input(t, l)));
        result(l) := fp_add(result(l), delta_t);

      end loop;

    end loop;

    return result;

  end function function_model_lstm_input_b_trainer;

  -- Compute training updates for the LSTM input path.

  function function_model_lstm_input_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_y_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_n_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_i_input : matrix_buffer;
    vector_s_input : matrix_buffer
  ) return trainer_output_t is

    -- Trainer Variable
    variable matrix_w_output : matrix_buffer;
    variable tensor_k_output : tensor_buffer;
    variable matrix_u_output : matrix_buffer;
    variable matrix_v_output : matrix_buffer;
    variable tensor_d_output : tensor_buffer;
    variable vector_b_output : vector_buffer;

    -- Collect the LSTM update before returning it.
    variable trainer_lstm_output : trainer_output_t;

  begin

    -- TRAINER_STATE

    matrix_w_output := function_model_lstm_input_w_trainer (
                                                            size_t_in => size_t_in,
                                                            size_x_in => size_x_in,
                                                            size_l_in => size_l_in,

                                                            vector_x_input => vector_x_input,

                                                            vector_a_input => vector_a_input,
                                                            vector_i_input => vector_i_input,
                                                            vector_s_input => vector_s_input
                                                          );

    tensor_k_output := function_model_lstm_input_k_trainer (
                                                            size_t_in => size_t_in,
                                                            size_w_in => size_w_in,
                                                            size_l_in => size_l_in,
                                                            size_r_in => size_r_in,

                                                            matrix_r_input => matrix_r_input,

                                                            vector_a_input => vector_a_input,
                                                            vector_i_input => vector_i_input,
                                                            vector_s_input => vector_s_input
                                                          );

    tensor_d_output := function_model_lstm_input_d_trainer (
                                                            size_t_in => size_t_in,
                                                            size_l_in => size_l_in,
                                                            size_r_in => size_r_in,
                                                            size_m_in => size_m_in,

                                                            matrix_rho_input => matrix_rho_input,

                                                            vector_a_input => vector_a_input,
                                                            vector_i_input => vector_i_input,
                                                            vector_s_input => vector_s_input
                                                          );

    matrix_v_output := function_model_lstm_input_v_trainer (
                                                            size_t_in => size_t_in,
                                                            size_l_in => size_l_in,
                                                            size_s_in => size_s_in,

                                                            vector_xi_input => vector_xi_input,

                                                            vector_a_input => vector_a_input,
                                                            vector_i_input => vector_i_input,
                                                            vector_s_input => vector_s_input
                                                          );

    matrix_u_output := function_model_lstm_input_u_trainer (
                                                            size_t_in => size_t_in,
                                                            size_l_in => size_l_in,

                                                            vector_h_input => vector_h_input,

                                                            vector_a_input => vector_a_input,
                                                            vector_i_input => vector_i_input,
                                                            vector_s_input => vector_s_input
                                                          );

    vector_b_output := function_model_lstm_input_b_trainer (
                                                            size_t_in => size_t_in,
                                                            size_l_in => size_l_in,

                                                            vector_a_input => vector_a_input,
                                                            vector_i_input => vector_i_input,
                                                            vector_s_input => vector_s_input
                                                          );

    trainer_lstm_output.matrix_w_output := matrix_w_output;
    trainer_lstm_output.tensor_k_output := tensor_k_output;
    trainer_lstm_output.matrix_v_output := matrix_v_output;
    trainer_lstm_output.tensor_d_output := tensor_d_output;
    trainer_lstm_output.matrix_u_output := matrix_u_output;
    trainer_lstm_output.vector_b_output := vector_b_output;

    return trainer_lstm_output;

  end function function_model_lstm_input_trainer;

  -- Compute training updates for the LSTM output w path.

  function function_model_lstm_output_w_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_x_input : matrix_buffer;
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_x_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_h_input(t, l), vector_h_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input(t, l))), vector_o_input(t, l)), fp_sub(ONE_DATA, vector_o_input(t, l)));

        for x in 0 to to_integer(unsigned(size_x_in)) - 1 loop

          result(l, x) := fp_add(result(l, x), fp_mul(delta_t, vector_x_input(t, x)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_output_w_trainer;

  -- Compute training updates for the LSTM output k path.

  function function_model_lstm_output_k_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_r_input : tensor_buffer;
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_w_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_h_input(t, l), vector_h_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input(t, l))), vector_o_input(t, l)), fp_sub(ONE_DATA, vector_o_input(t, l)));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for k in 0 to to_integer(unsigned(size_w_in)) - 1 loop

            result(l, i, k) := fp_add(result(l, i, k), fp_mul(delta_t, matrix_r_input(t, i, k)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_output_k_trainer;

  -- Compute training updates for the LSTM output u path.

  function function_model_lstm_output_u_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_h_input(t, l), vector_h_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input(t, l))), vector_o_input(t, l)), fp_sub(ONE_DATA, vector_o_input(t, l)));

        for p in 0 to to_integer(unsigned(size_l_in)) - 1 loop

          result(l, p) := fp_add(result(l, p), fp_mul(delta_t, vector_h_input(t - 1, p)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_output_u_trainer;

  -- Compute training updates for the LSTM output v path.

  function function_model_lstm_output_v_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_xi_input : matrix_buffer;
    vector_h_input  : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return matrix_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : matrix_buffer := (others => (others => ZERO_DATA));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_s_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_h_input(t, l), vector_h_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input(t, l))), vector_o_input(t, l)), fp_sub(ONE_DATA, vector_o_input(t, l)));

        for s in 0 to to_integer(unsigned(size_s_in)) - 1 loop

          result(l, s) := fp_add(result(l, s), fp_mul(delta_t, vector_xi_input(t, s)));

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_output_v_trainer;

  -- Compute training updates for the LSTM output d path.

  function function_model_lstm_output_d_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return tensor_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : tensor_buffer := (others => (others => (others => ZERO_DATA)));
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE and unsigned(size_r_in) <= CONTROL_SIZE and unsigned(size_m_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t := fp_sub(vector_h_input(t, l), vector_h_input(t - 1, l));
        delta_t := fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input(t, l))), vector_o_input(t, l)), fp_sub(ONE_DATA, vector_o_input(t, l)));

        for i in 0 to to_integer(unsigned(size_r_in)) - 1 loop

          for m in 0 to to_integer(unsigned(size_m_in)) - 1 loop

            result(l, i, m) := fp_add(result(l, i, m), fp_mul(delta_t, matrix_rho_input(t, i, m)));

          end loop;

        end loop;

      end loop;

    end loop;

    return result;

  end function function_model_lstm_output_d_trainer;

  -- Compute training updates for the LSTM output b path.

  function function_model_lstm_output_b_trainer (
    -- Active bounds for the operand loops.
    size_t_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Input vector H.
    vector_h_input : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return vector_buffer is

    -- Accumulate training terms from successive time steps.
    variable result  : vector_buffer := (others => ZERO_DATA);
    variable delta_t : dnc_word;

  begin

    -- Check that the requested dimensions fit the local storage.
    a_buffer_capacity : assert unsigned(size_t_in) <= CONTROL_SIZE and unsigned(size_l_in) <= CONTROL_SIZE
      report "Trainer buffer dimension exceeded" severity failure;

    for t in 1 to to_integer(unsigned(size_t_in)) - 1 loop

      for l in 0 to to_integer(unsigned(size_l_in)) - 1 loop

        delta_t   := fp_sub(vector_h_input(t, l), vector_h_input(t - 1, l));
        delta_t   := fp_mul(fp_mul(fp_mul(delta_t, fp_tanh(vector_a_input(t, l))), vector_o_input(t, l)), fp_sub(ONE_DATA, vector_o_input(t, l)));
        result(l) := fp_add(result(l), delta_t);

      end loop;

    end loop;

    return result;

  end function function_model_lstm_output_b_trainer;

  -- Compute training updates for the LSTM output path.

  function function_model_lstm_output_trainer (
    -- Active bounds for the operand loops.
    size_t_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_x_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_w_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_l_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_r_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_s_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_m_in : in std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands and related buffers.
    vector_x_input   : matrix_buffer;
    matrix_r_input   : tensor_buffer;
    vector_xi_input  : matrix_buffer;
    matrix_rho_input : tensor_buffer;
    vector_h_input   : matrix_buffer;

    -- Vector operands.
    vector_a_input : matrix_buffer;
    vector_o_input : matrix_buffer
  ) return trainer_output_t is

    -- Trainer Variable
    variable matrix_w_output : matrix_buffer;
    variable tensor_k_output : tensor_buffer;
    variable matrix_u_output : matrix_buffer;
    variable matrix_v_output : matrix_buffer;
    variable tensor_d_output : tensor_buffer;
    variable vector_b_output : vector_buffer;

    -- Collect the LSTM update before returning it.
    variable trainer_lstm_output : trainer_output_t;

  begin

    -- TRAINER_STATE

    matrix_w_output := function_model_lstm_output_w_trainer (
                                                             size_t_in => size_t_in,
                                                             size_x_in => size_x_in,
                                                             size_l_in => size_l_in,

                                                             vector_x_input => vector_x_input,
                                                             vector_h_input => vector_h_input,

                                                             vector_a_input => vector_a_input,
                                                             vector_o_input => vector_o_input
                                                           );

    tensor_k_output := function_model_lstm_output_k_trainer (
                                                             size_t_in => size_t_in,
                                                             size_w_in => size_w_in,
                                                             size_l_in => size_l_in,
                                                             size_r_in => size_r_in,

                                                             matrix_r_input => matrix_r_input,
                                                             vector_h_input => vector_h_input,

                                                             vector_a_input => vector_a_input,
                                                             vector_o_input => vector_o_input
                                                           );

    tensor_d_output := function_model_lstm_output_d_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,
                                                             size_r_in => size_r_in,
                                                             size_m_in => size_m_in,

                                                             matrix_rho_input => matrix_rho_input,
                                                             vector_h_input   => vector_h_input,

                                                             vector_a_input => vector_a_input,
                                                             vector_o_input => vector_o_input
                                                           );

    matrix_v_output := function_model_lstm_output_v_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,
                                                             size_s_in => size_s_in,

                                                             vector_xi_input => vector_xi_input,
                                                             vector_h_input  => vector_h_input,

                                                             vector_a_input => vector_a_input,
                                                             vector_o_input => vector_o_input
                                                           );

    matrix_u_output := function_model_lstm_output_u_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,

                                                             vector_h_input => vector_h_input,

                                                             vector_a_input => vector_a_input,
                                                             vector_o_input => vector_o_input
                                                           );

    vector_b_output := function_model_lstm_output_b_trainer (
                                                             size_t_in => size_t_in,
                                                             size_l_in => size_l_in,

                                                             vector_h_input => vector_h_input,

                                                             vector_a_input => vector_a_input,
                                                             vector_o_input => vector_o_input
                                                           );

    trainer_lstm_output.matrix_w_output := matrix_w_output;
    trainer_lstm_output.tensor_k_output := tensor_k_output;
    trainer_lstm_output.matrix_v_output := matrix_v_output;
    trainer_lstm_output.tensor_d_output := tensor_d_output;
    trainer_lstm_output.matrix_u_output := matrix_u_output;
    trainer_lstm_output.vector_b_output := vector_b_output;

    return trainer_lstm_output;

  end function function_model_lstm_output_trainer;

end package body model_lstm_controller_vhdl_pkg;
