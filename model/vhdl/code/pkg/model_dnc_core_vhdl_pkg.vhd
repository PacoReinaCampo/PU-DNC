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

package model_dnc_core_vhdl_pkg is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  ------------------------------------------------------------------------------
  -- READ HEADS
  ------------------------------------------------------------------------------

  component model_read_content_weighting is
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

      K_IN_ENABLE : in std_logic;         -- for k in 0 to W-1

      K_OUT_ENABLE : out std_logic;       -- for k in 0 to W-1

      M_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1
      M_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      M_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1
      M_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      C_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      K_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
      M_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
      BETA_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      C_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_read_heads is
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

      RHO_IN_I_ENABLE : in std_logic;     -- for i in 0 to R-1
      RHO_IN_M_ENABLE : in std_logic;     -- for m in 0 to M-1

      RHO_OUT_I_ENABLE : out std_logic;   -- for i in 0 to R-1
      RHO_OUT_M_ENABLE : out std_logic;   -- for m in 0 to M-1

      K_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      K_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      BETA_OUT_ENABLE : out std_logic;    -- for i in 0 to R-1

      F_OUT_ENABLE : out std_logic;       -- for i in 0 to R-1

      PI_OUT_I_ENABLE : out std_logic;    -- for i in 0 to R-1
      PI_OUT_P_ENABLE : out std_logic;    -- for p in 0 to 2

      -- DATA
      SIZE_M_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      RHO_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      K_OUT    : out std_logic_vector(DATA_SIZE-1 downto 0);
      BETA_OUT : out std_logic_vector(DATA_SIZE-1 downto 0);
      F_OUT    : out std_logic_vector(DATA_SIZE-1 downto 0);
      PI_OUT   : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_read_vectors is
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

      M_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1
      M_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      M_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1
      M_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      W_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1 (read heads flow)
      W_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      W_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      W_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      R_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      R_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      -- DATA
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      M_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      R_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_read_weighting is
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

      PI_IN_I_ENABLE : in std_logic;      -- for i in 0 to R-1
      PI_IN_P_ENABLE : in std_logic;      -- for p in 0 to 2

      PI_OUT_I_ENABLE : out std_logic;    -- for i in 0 to R-1
      PI_OUT_P_ENABLE : out std_logic;    -- for p in 0 to 2

      B_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      B_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      B_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      B_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      C_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      C_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      C_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      C_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      F_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      F_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      F_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      F_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      W_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      W_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      -- DATA
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      PI_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      B_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      C_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      F_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      W_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  -- WRITE HEADS
  ------------------------------------------------------------------------------

  component model_write_content_weighting is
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

      K_IN_ENABLE : in std_logic;         -- for k in 0 to W-1

      K_OUT_ENABLE : out std_logic;       -- for k in 0 to W-1

      M_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1
      M_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      M_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1
      M_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      C_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      K_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
      M_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
      BETA_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      C_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_write_heads is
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

      XI_IN_ENABLE : in std_logic;        -- for s in 0 to S-1

      XI_OUT_ENABLE : out std_logic;      -- for s in 0 to S-1

      K_OUT_ENABLE : out std_logic;       -- for i in 0 to W-1
      E_OUT_ENABLE : out std_logic;       -- for i in 0 to W-1
      V_OUT_ENABLE : out std_logic;       -- for i in 0 to W-1

      -- DATA
      SIZE_S_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      XI_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      K_OUT    : out std_logic_vector(DATA_SIZE-1 downto 0);
      BETA_OUT : out std_logic_vector(DATA_SIZE-1 downto 0);
      E_OUT    : out std_logic_vector(DATA_SIZE-1 downto 0);
      V_OUT    : out std_logic_vector(DATA_SIZE-1 downto 0);
      GA_OUT   : out std_logic_vector(DATA_SIZE-1 downto 0);
      GW_OUT   : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_write_weighting is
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

      A_IN_ENABLE : in std_logic;         -- for j in 0 to N-1
      C_IN_ENABLE : in std_logic;         -- for j in 0 to N-1

      A_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1
      C_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      W_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      A_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      C_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      GA_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      GW_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      W_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  -- MEMORY
  ------------------------------------------------------------------------------

  component model_addressing is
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
  end component;

  component model_allocation_weighting is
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

      U_IN_ENABLE : in std_logic;         -- for j in 0 to N-1

      U_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      A_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      U_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      A_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_backward_weighting is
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

      L_IN_G_ENABLE : in std_logic;       -- for g in 0 to N-1 (square tensor)
      L_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1 (square tensor)

      L_OUT_G_ENABLE : out std_logic;     -- for g in 0 to N-1 (square tensor)
      L_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1 (square tensor)

      W_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1 (read heads flow)
      W_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      W_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      W_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      B_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      B_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      -- DATA
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      L_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      B_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_content_based_addressing is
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

      K_IN_ENABLE : in std_logic;         -- for j in 0 to J-1

      K_OUT_ENABLE : out std_logic;       -- for j in 0 to J-1

      M_IN_I_ENABLE : in std_logic;       -- for i in 0 to I-1
      M_IN_J_ENABLE : in std_logic;       -- for j in 0 to J-1

      M_OUT_I_ENABLE : out std_logic;     -- for i in 0 to I-1
      M_OUT_J_ENABLE : out std_logic;     -- for j in 0 to J-1

      C_OUT_ENABLE : out std_logic;       -- for i in 0 to I-1

      -- DATA
      SIZE_I_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_J_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      K_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);
      BETA_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      M_IN    : in std_logic_vector(DATA_SIZE-1 downto 0);

      C_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_forward_weighting is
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

      L_IN_G_ENABLE : in std_logic;       -- for g in 0 to N-1 (square tensor)
      L_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1 (square tensor)

      L_OUT_G_ENABLE : out std_logic;     -- for g in 0 to N-1 (square tensor)
      L_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1 (square tensor)

      W_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1 (read heads flow)
      W_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      W_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      W_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      F_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      F_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      -- DATA
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      L_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      F_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_memory_matrix is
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

      M_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1
      M_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      M_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1
      M_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      W_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      W_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      V_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1
      E_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      V_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1
      E_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      M_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      V_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      E_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      M_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_memory_retention_vector is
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

      F_IN_ENABLE : in std_logic;         -- for i in 0 to R-1

      F_OUT_ENABLE : out std_logic;       -- for i in 0 to R-1

      W_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      W_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1

      W_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      W_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1

      PSI_OUT_ENABLE : out std_logic;     -- for j in 0 to N-1

      -- DATA
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      F_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      PSI_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_precedence_weighting is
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

      W_IN_ENABLE : in std_logic;         -- for j in 0 to N-1
      P_IN_ENABLE : in std_logic;         -- for j in 0 to N-1

      W_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1
      P_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      P_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      P_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_sort_vector is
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

      U_IN_ENABLE : in std_logic;         -- for j in 0 to N-1

      U_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      PHI_OUT_ENABLE : out std_logic;     -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      U_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      PHI_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_temporal_link_matrix is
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

      L_IN_G_ENABLE : in std_logic;       -- for g in 0 to N-1 (square matrix)
      L_IN_J_ENABLE : in std_logic;       -- for j in 0 to N-1 (square matrix)

      L_OUT_G_ENABLE : out std_logic;     -- for g in 0 to N-1 (square matrix)
      L_OUT_J_ENABLE : out std_logic;     -- for j in 0 to N-1 (square matrix)

      W_IN_ENABLE : in std_logic;         -- for j in 0 to N-1
      P_IN_ENABLE : in std_logic;         -- for j in 0 to N-1

      W_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1
      P_OUT_ENABLE : out std_logic;       -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      L_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      P_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      L_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_usage_vector is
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

      U_IN_ENABLE   : in std_logic;       -- for j in 0 to N-1
      W_IN_ENABLE   : in std_logic;       -- for j in 0 to N-1
      PSI_IN_ENABLE : in std_logic;       -- for j in 0 to N-1

      U_OUT_ENABLE   : out std_logic;     -- for j in 0 to N-1
      W_OUT_ENABLE   : out std_logic;     -- for j in 0 to N-1
      PSI_OUT_ENABLE : out std_logic;     -- for j in 0 to N-1

      -- DATA
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      U_IN   : in std_logic_vector(DATA_SIZE-1 downto 0);
      W_IN   : in std_logic_vector(DATA_SIZE-1 downto 0);
      PSI_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      U_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  -- TOP
  ------------------------------------------------------------------------------

  component model_interface_matrix is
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

      -- Weight
      U_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      U_IN_M_ENABLE : in std_logic;       -- for m in 0 to M-1
      U_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1

      U_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      U_OUT_M_ENABLE : out std_logic;     -- for m in 0 to M-1
      U_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

      -- Hidden State
      H_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      H_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1

      H_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      H_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

      -- Interface
      RHO_OUT_I_ENABLE : out std_logic;   -- for i in 0 to R-1
      RHO_OUT_M_ENABLE : out std_logic;   -- for m in 0 to M-1

      -- DATA
      SIZE_M_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      U_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      H_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      RHO_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_interface_vector is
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

      -- Weight
      U_IN_S_ENABLE : in std_logic;       -- for s in 0 to S-1
      U_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1

      U_OUT_S_ENABLE : out std_logic;     -- for s in 0 to S-1
      U_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

      -- Hidden State
      H_IN_ENABLE : in std_logic;         -- for l in 0 to L-1

      H_OUT_ENABLE : out std_logic;       -- for l in 0 to L-1

      -- Interface
      XI_OUT_ENABLE : out std_logic;      -- for s in 0 to S-1

      -- DATA
      SIZE_S_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      U_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      H_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      XI_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_output_vector is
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

      P_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      P_IN_Y_ENABLE : in std_logic;       -- for y in 0 to Y-1
      P_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      P_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      P_OUT_Y_ENABLE : out std_logic;     -- for y in 0 to Y-1
      P_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      R_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      R_IN_K_ENABLE : in std_logic;       -- for j in 0 to W-1

      R_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      R_OUT_K_ENABLE : out std_logic;     -- for j in 0 to W-1

      Q_IN_Y_ENABLE : in std_logic;       -- for y in 0 to Y-1
      Q_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1

      Q_OUT_Y_ENABLE : out std_logic;     -- for y in 0 to Y-1
      Q_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

      H_IN_ENABLE : in std_logic;         -- for l in 0 to L-1

      H_OUT_ENABLE : out std_logic;       -- for l in 0 to L-1

      Y_OUT_ENABLE : out std_logic;       -- for y in 0 to Y-1

      -- DATA
      SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      P_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      R_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      Q_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      H_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      Y_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  component model_top is
    generic (
      DATA_SIZE    : integer := 64;
      CONTROL_SIZE : integer := 4;
      USE_LSTM     : boolean := false;
      STORAGE_BITS : natural range 0 to 8 := 0
      );
    port (
      -- GLOBAL
      CLK : in std_logic;
      RST : in std_logic;

      -- CONTROL
      START : in  std_logic;
      READY : out std_logic;

      W_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1
      W_IN_X_ENABLE : in std_logic;       -- for x in 0 to X-1

      W_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1
      W_OUT_X_ENABLE : out std_logic;     -- for x in 0 to X-1

      K_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1 (read heads flow)
      K_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1
      K_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      K_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      K_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1
      K_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      U_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1
      U_IN_P_ENABLE : in std_logic;       -- for p in 0 to L-1

      U_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1
      U_OUT_P_ENABLE : out std_logic;     -- for p in 0 to L-1

      V_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1
      V_IN_S_ENABLE : in std_logic;       -- for s in 0 to S-1

      V_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1
      V_OUT_S_ENABLE : out std_logic;     -- for s in 0 to S-1

      D_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1 (read heads flow)
      D_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1
      D_IN_M_ENABLE : in std_logic;       -- for m in 0 to M-1

      D_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1 (read heads flow)
      D_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1
      D_OUT_M_ENABLE : out std_logic;     -- for m in 0 to M-1

      B_IN_ENABLE : in std_logic;         -- for l in 0 to L-1

      B_OUT_ENABLE : out std_logic;       -- for l in 0 to L-1

      X_IN_ENABLE : in std_logic;         -- for x in 0 to X-1

      X_OUT_ENABLE : out std_logic;       -- for x in 0 to X-1

      P_IN_I_ENABLE : in std_logic;       -- for i in 0 to R-1
      P_IN_Y_ENABLE : in std_logic;       -- for y in 0 to Y-1
      P_IN_K_ENABLE : in std_logic;       -- for k in 0 to W-1

      P_OUT_I_ENABLE : out std_logic;     -- for i in 0 to R-1
      P_OUT_Y_ENABLE : out std_logic;     -- for y in 0 to Y-1
      P_OUT_K_ENABLE : out std_logic;     -- for k in 0 to W-1

      Q_IN_Y_ENABLE : in std_logic;       -- for y in 0 to Y-1
      Q_IN_L_ENABLE : in std_logic;       -- for l in 0 to L-1

      Q_OUT_Y_ENABLE : out std_logic;     -- for y in 0 to Y-1
      Q_OUT_L_ENABLE : out std_logic;     -- for l in 0 to L-1

      Y_OUT_ENABLE : out std_logic;       -- for y in 0 to Y-1

      -- DATA
      SIZE_X_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
      SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

      W_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      K_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      U_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      V_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      D_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      B_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      X_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      P_IN : in std_logic_vector(DATA_SIZE-1 downto 0);
      Q_IN : in std_logic_vector(DATA_SIZE-1 downto 0);

      Y_OUT : out std_logic_vector(DATA_SIZE-1 downto 0)
      );
  end component;

  ------------------------------------------------------------------------------
  -- Behavioral arithmetic for the memory and interface streams
  ------------------------------------------------------------------------------

  -- Binary64 datapath for finite, normal operands. Flush subnormals to zero
  -- and saturate overflow. Gate functions use 54 fractional guard bits.
  subtype dnc_word is std_logic_vector(63 downto 0);
  type dnc_buffer is array (natural range <>) of dnc_word;

  subtype magnitude is unsigned(63 downto 0);
  constant unit_q : magnitude := x"0040000000000000";

  -- -ln(1 - 2**(-i)) in Q10.54. Each rotation uses one shift and subtraction.
  type log_table is array (1 to 54) of magnitude;
  constant step_q : log_table := (
     1 => x"002C5C85FDF473DE",
     2 => x"001269621134DB92",
     3 => x"00088BC74113F23E",
     4 => x"000421662D678E82",
     5 => x"0002082BB13CE888",
     6 => x"0001020565893584",
     7 => x"00008080ABAC46F4",
     8 => x"000040201565622D",
     9 => x"0000200802ABAB11",
    10 => x"0000100200556559",
    11 => x"00000800800AABAB",
    12 => x"0000040020015565",
    13 => x"0000020008002AAC",
    14 => x"0000010002000555",
    15 => x"00000080008000AB",
    16 => x"0000004000200015",
    17 => x"0000002000080003",
    18 => x"0000001000020000",
    19 => x"0000000800008000",
    20 => x"0000000400002000",
    21 => x"0000000200000800",
    22 => x"0000000100000200",
    23 => x"0000000080000080",
    24 => x"0000000040000020",
    25 => x"0000000020000008",
    26 => x"0000000010000002",
    27 => x"0000000008000000",
    28 => x"0000000004000000",
    29 => x"0000000002000000",
    30 => x"0000000001000000",
    31 => x"0000000000800000",
    32 => x"0000000000400000",
    33 => x"0000000000200000",
    34 => x"0000000000100000",
    35 => x"0000000000080000",
    36 => x"0000000000040000",
    37 => x"0000000000020000",
    38 => x"0000000000010000",
    39 => x"0000000000008000",
    40 => x"0000000000004000",
    41 => x"0000000000002000",
    42 => x"0000000000001000",
    43 => x"0000000000000800",
    44 => x"0000000000000400",
    45 => x"0000000000000200",
    46 => x"0000000000000100",
    47 => x"0000000000000080",
    48 => x"0000000000000040",
    49 => x"0000000000000020",
    50 => x"0000000000000010",
    51 => x"0000000000000008",
    52 => x"0000000000000004",
    53 => x"0000000000000002",
    54 => x"0000000000000001"
    );

  function exponent(a : dnc_word) return natural;
  function fraction(a : dnc_word) return unsigned;
  function pack_word(sign_bit : std_logic; power : integer; value : magnitude) return dnc_word;
  function select_sign(a, negative, positive_value : dnc_word) return dnc_word;
  function fp_less(a, b : dnc_word) return boolean;
  function fp_add(a, b : dnc_word) return dnc_word;
  function fp_sub(a, b : dnc_word) return dnc_word;
  function fp_mul(a, b : dnc_word) return dnc_word;
  function fp_div(a, b : dnc_word) return dnc_word;
  function fp_sqrt(a : dnc_word) return dnc_word;
  function exp_negative(a : dnc_word) return dnc_word;
  function logistic(a : dnc_word) return dnc_word;
  function fp_tanh(a : dnc_word) return dnc_word;
  function oneplus(a : dnc_word) return dnc_word;
end package;

package body model_dnc_core_vhdl_pkg is

  function select_sign(a, negative, positive_value : dnc_word) return dnc_word is
  begin
    if a(63) = '1' then return negative; end if;
    return positive_value;
  end function;

  function fp_less(a, b : dnc_word) return boolean is
  begin
    if a(63) /= b(63) then
      return a(63) = '1';
    elsif a(63) = '1' then
      return unsigned(a) > unsigned(b);
    end if;
    return unsigned(a) < unsigned(b);
  end function;

  function exponent(a : dnc_word) return natural is
  begin
    return to_integer(unsigned(a(62 downto 52)));
  end function;

  -- Normalize bit 55 and round to nearest, ties to even.
  function pack_word(sign_bit : std_logic; power : integer; value : magnitude) return dnc_word is
    variable mantissa : magnitude := value;
    variable e : integer := power;
  begin
    if value = 0 then return ZERO_DATA; end if;
    if mantissa(56) = '1' then
      mantissa(1) := mantissa(1) or mantissa(0);
      mantissa := shift_right(mantissa, 1);
      e := e + 1;
    end if;
    -- Six normalization stages instead of a chain of 55 shifts.
    for i in 5 downto 0 loop
      if shift_right(mantissa, 56 - 2**i) = 0 then
        mantissa := shift_left(mantissa, 2**i);
        e := e - 2**i;
      end if;
    end loop;
    if mantissa(2) = '1' and (mantissa(3) or mantissa(1) or mantissa(0)) = '1' then
      mantissa := mantissa + 8;
      if mantissa(56) = '1' then e := e + 1; end if;
    end if;
    if e < 1 then return ZERO_DATA; end if;
    if e > 2046 then return sign_bit & "111" & x"FEFFFFFFFFFFFFF"; end if;
    return sign_bit & std_logic_vector(to_unsigned(e, 11)) & std_logic_vector(mantissa(54 downto 3));
  end function;

  function fraction(a : dnc_word) return unsigned is
  begin
    return unsigned('1' & a(51 downto 0));
  end function;

  function fp_add(a, b : dnc_word) return dnc_word is
    variable large, small : dnc_word;
    variable x, y : magnitude;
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
  end function;

  function fp_sub(a, b : dnc_word) return dnc_word is
  begin
    return fp_add(a, (not b(63)) & b(62 downto 0));
  end function;

  function fp_mul(a, b : dnc_word) return dnc_word is
    variable product : unsigned(105 downto 0);
    variable m : magnitude;
  begin
    if exponent(a) = 0 or exponent(b) = 0 then return ZERO_DATA; end if;
    product := fraction(a) * fraction(b);
    m := resize(product(105 downto 49), 64);
    if product(48 downto 0) /= 0 then m(0) := '1'; end if;
    return pack_word(a(63) xor b(63), exponent(a) + exponent(b) - 1023, m);
  end function;

  -- A zero norm contributes zero similarity.
  function fp_div(a, b : dnc_word) return dnc_word is
    variable rem_q, divisor, quotient : magnitude;
  begin
    if exponent(a) = 0 or exponent(b) = 0 then return ZERO_DATA; end if;
    rem_q := resize(fraction(a), 64);
    divisor := resize(fraction(b), 64);
    quotient := (others => '0');
    for i in 55 downto 0 loop
      if rem_q >= divisor then
        quotient(i) := '1';
        rem_q := rem_q - divisor;
      end if;
      rem_q := shift_left(rem_q, 1);
    end loop;
    if rem_q /= 0 then quotient(0) := '1'; end if;
    return pack_word(a(63) xor b(63), exponent(a) - exponent(b) + 1023, quotient);
  end function;

  function fp_sqrt(a : dnc_word) return dnc_word is
    variable radicand : unsigned(111 downto 0);
    variable rem_q, root, trial : magnitude := (others => '0');
  begin
    if exponent(a) = 0 or a(63) = '1' then return ZERO_DATA; end if;
    radicand := shift_left(resize(fraction(a), 112), 58);
    if a(52) = '0' then radicand := shift_left(radicand, 1); end if;
    for i in 55 downto 0 loop
      rem_q := shift_left(rem_q, 2);
      rem_q(1 downto 0) := radicand(2*i+1 downto 2*i);
      trial := shift_left(root, 2) + 1;
      root := shift_left(root, 1);
      if rem_q >= trial then rem_q := rem_q - trial; root(0) := '1'; end if;
    end loop;
    if rem_q /= 0 then root(0) := '1'; end if;
    return pack_word('0', (exponent(a)+1023)/2, root);
  end function;


  function decay_q(a : dnc_word) return magnitude is
    variable residual, result : magnitude;
  begin
    if exponent(a) >= 1029 then
      residual := (others => '0');
      result := (others => '0');
    else
      residual := shift_right(shift_left(resize(fraction(a), 64), 7), 1028 - exponent(a));
      result := unit_q;
    end if;
    for i in 6 downto 0 loop
      if residual >= shift_left(step_q(1), i) then
        residual := residual - shift_left(step_q(1), i);
        result := shift_right(result, 2**i);
      end if;
    end loop;
    for i in 2 to 54 loop
      for j in 1 to 2 loop
        if residual >= step_q(i) then
          residual := residual - step_q(i);
          result := result - shift_right(result, i);
        end if;
      end loop;
    end loop;
    return result;
  end function;

  function exp_negative(a : dnc_word) return dnc_word is
  begin
    return pack_word('0', 1024, decay_q(a));
  end function;

  function logistic(a : dnc_word) return dnc_word is
    variable decay : dnc_word := exp_negative(a);
  begin
    if a(63) = '1' then return fp_div(decay, fp_add(ONE_DATA, decay)); end if;
    return fp_div(ONE_DATA, fp_add(ONE_DATA, decay));
  end function;

  function fp_tanh(a : dnc_word) return dnc_word is
  begin
    return fp_sub(fp_mul(TWO_DATA, logistic(fp_add(a, a))), ONE_DATA);
  end function;

  function oneplus(a : dnc_word) return dnc_word is
    variable residual, trial, result : magnitude;
    variable base : dnc_word := ONE_DATA;
  begin
    if a(63) = '0' then base := fp_add(base, a); end if;
    residual := unit_q + decay_q(a);
    result := (others => '0');
    for i in 1 to 54 loop
      for j in 1 to 2 loop
        trial := residual - shift_right(residual, i);
        if trial >= unit_q then
          residual := trial;
          result := result + step_q(i);
        end if;
      end loop;
    end loop;
    return fp_add(base, pack_word('0', 1024, result));
  end function;
end package body;

-- NTM compatibility API. Keep the original argument order and buffer types.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.float_pkg.all;
use work.model_arithmetic_vhdl_pkg.all;
use work.model_dnc_core_vhdl_pkg.all;

package model_ntm_core_vhdl_pkg is
  -- V(l,s) and D(i,l,m) require 2*W and N+W+3 coefficients per hidden unit.
  type ntm_v_buffer is array (0 to CONTROL_SIZE-1, 0 to 2*CONTROL_SIZE-1) of dnc_word;
  type ntm_d_buffer is array (0 to CONTROL_SIZE-1, 0 to CONTROL_SIZE-1, 0 to 2*CONTROL_SIZE+2) of dnc_word;

  function function_model_reading (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_w_input : matrix_buffer;
    matrix_m_input : matrix_buffer
    ) return matrix_buffer;

  ------------------------------------------------------------------------------
  -- WRITE HEADS
  ------------------------------------------------------------------------------

  function function_model_writing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_m_input : matrix_buffer;
    vector_a_input : vector_buffer;
    matrix_w_input : matrix_buffer
    ) return matrix_buffer;

  function function_model_erasing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_m_input : matrix_buffer;
    vector_e_input : vector_buffer;
    matrix_w_input : matrix_buffer
    ) return matrix_buffer;

  ------------------------------------------------------------------------------
  -- MEMORY
  ------------------------------------------------------------------------------

  function function_model_vector_content_based_addressing (
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    vector_k_input    : vector_buffer;
    scalar_beta_input : std_logic_vector(DATA_SIZE-1 downto 0);
    matrix_m_input    : matrix_buffer
    ) return vector_buffer;

  function function_model_matrix_content_based_addressing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_k_input    : matrix_buffer;
    vector_beta_input : vector_buffer;
    matrix_m_input    : matrix_buffer
    ) return matrix_buffer;

  function function_model_addressing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_k_input     : matrix_buffer;
    vector_beta_input  : vector_buffer;
    vector_g_input     : vector_buffer;
    matrix_s_input     : matrix_buffer;
    vector_gamma_input : vector_buffer;

    matrix_m_input : matrix_buffer;

    matrix_w_input : matrix_buffer

    ) return matrix_buffer;

  ------------------------------------------------------------------------------
  -- TOP - INTERFACE
  ------------------------------------------------------------------------------

  function function_model_interface_vector (
    SIZE_S_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_u_input : matrix_buffer;

    vector_h_input : vector_buffer
    ) return vector_buffer;

  function function_model_interface_matrix (
    SIZE_M_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    tensor_u_input : tensor_buffer;

    vector_h_input : vector_buffer
    ) return matrix_buffer;

  ------------------------------------------------------------------------------
  -- TOP - OUTPUT
  ------------------------------------------------------------------------------

  function function_model_output_vector (
    SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    tensor_p_input : tensor_buffer;
    matrix_r_input : matrix_buffer;

    matrix_q_input : matrix_buffer;
    vector_h_input : vector_buffer
    ) return vector_buffer;

  ------------------------------------------------------------------------------
  -- TOP
  ------------------------------------------------------------------------------

  function function_model_top (
    SIZE_T_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_X_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    vector_x_input : vector_buffer;

    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
    ) return vector_buffer;

  function function_model_top_extended (
    SIZE_T_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_X_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : ntm_v_buffer;
    tensor_d_input : ntm_d_buffer;
    vector_b_input : vector_buffer;

    vector_x_input : vector_buffer;

    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
    ) return vector_buffer;

end package;

package body model_ntm_core_vhdl_pkg is
  type ntm_rho_buffer is array (0 to CONTROL_SIZE-1, 0 to 2*CONTROL_SIZE+2) of dnc_word;

  function dimension(value : std_logic_vector) return natural is
  begin
    assert unsigned(value) <= CONTROL_SIZE report "NTM buffer dimension exceeded" severity failure;
    return to_integer(unsigned(value));
  end function;

  function sharpen(value, gamma : dnc_word) return dnc_word is
    variable weight : real;
  begin
    if not fp_less(ZERO_DATA, value) then return ZERO_DATA; end if;
    if not fp_less(ONE_DATA, gamma) then return value; end if;
    weight := ieee.math_real."**"(to_real(to_float(value, 11, 52)), to_real(to_float(gamma, 11, 52)));
    return to_slv(to_float(weight, 11, 52));
  end function;

  function function_model_reading (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_w_input : matrix_buffer;
    matrix_m_input : matrix_buffer
    ) return matrix_buffer is
    variable result : matrix_buffer := (others => (others => ZERO_DATA));
  begin
    for i in 0 to dimension(SIZE_R_IN)-1 loop
      for k in 0 to dimension(SIZE_W_IN)-1 loop
        for j in 0 to dimension(SIZE_N_IN)-1 loop
          result(i, k) := fp_add(result(i, k), fp_mul(matrix_w_input(i, j), matrix_m_input(j, k)));
        end loop;
      end loop;
    end loop;
    return result;
  end function;

  function function_model_writing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_m_input : matrix_buffer;
    vector_a_input : vector_buffer;
    matrix_w_input : matrix_buffer
    ) return matrix_buffer is
    variable result : matrix_buffer := (others => (others => ZERO_DATA));
  begin
    result := matrix_m_input;
    for j in 0 to dimension(SIZE_N_IN)-1 loop
      for k in 0 to dimension(SIZE_W_IN)-1 loop
        for i in 0 to dimension(SIZE_R_IN)-1 loop
          result(j, k) := fp_add(result(j, k), fp_mul(matrix_w_input(i, j), vector_a_input(k)));
        end loop;
      end loop;
    end loop;
    return result;
  end function;

  function function_model_erasing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_m_input : matrix_buffer;
    vector_e_input : vector_buffer;
    matrix_w_input : matrix_buffer
    ) return matrix_buffer is
    variable result : matrix_buffer := (others => (others => ZERO_DATA));
  begin
    result := matrix_m_input;
    for j in 0 to dimension(SIZE_N_IN)-1 loop
      for k in 0 to dimension(SIZE_W_IN)-1 loop
        for i in 0 to dimension(SIZE_R_IN)-1 loop
          result(j, k) := fp_mul(result(j, k), fp_sub(ONE_DATA, fp_mul(matrix_w_input(i, j), vector_e_input(k))));
        end loop;
      end loop;
    end loop;
    return result;
  end function;

  function function_model_vector_content_based_addressing (
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    vector_k_input    : vector_buffer;
    scalar_beta_input : std_logic_vector(DATA_SIZE-1 downto 0);
    matrix_m_input    : matrix_buffer
    ) return vector_buffer is
    variable result : vector_buffer := (others => ZERO_DATA);
    variable norm_key : dnc_word := ZERO_DATA;
    variable norm_row : dnc_word := ZERO_DATA;
    variable dot : dnc_word := ZERO_DATA;
    variable peak : dnc_word := ZERO_DATA;
    variable total : dnc_word := ZERO_DATA;
  begin
    for k in 0 to dimension(SIZE_W_IN)-1 loop
      norm_key := fp_add(norm_key, fp_mul(vector_k_input(k), vector_k_input(k)));
    end loop;
    for j in 0 to dimension(SIZE_N_IN)-1 loop
      norm_row := ZERO_DATA;
      dot := ZERO_DATA;
      for k in 0 to dimension(SIZE_W_IN)-1 loop
        norm_row := fp_add(norm_row, fp_mul(matrix_m_input(j, k), matrix_m_input(j, k)));
        dot := fp_add(dot, fp_mul(vector_k_input(k), matrix_m_input(j, k)));
      end loop;
      result(j) := fp_mul(scalar_beta_input, fp_div(dot, fp_mul(fp_sqrt(norm_key), fp_sqrt(norm_row))));
      if j = 0 or fp_less(peak, result(j)) then
        peak := result(j);
      end if;
    end loop;
    for j in 0 to dimension(SIZE_N_IN)-1 loop
      result(j) := exp_negative(fp_sub(peak, result(j)));
      total := fp_add(total, result(j));
    end loop;
    for j in 0 to dimension(SIZE_N_IN)-1 loop
      result(j) := fp_div(result(j), total);
    end loop;
    return result;
  end function;

  function function_model_matrix_content_based_addressing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_k_input    : matrix_buffer;
    vector_beta_input : vector_buffer;
    matrix_m_input    : matrix_buffer
    ) return matrix_buffer is
    variable result : matrix_buffer := (others => (others => ZERO_DATA));
    variable query : vector_buffer := (others => ZERO_DATA);
    variable weights : vector_buffer := (others => ZERO_DATA);
  begin
    for i in 0 to dimension(SIZE_R_IN)-1 loop
      for k in 0 to dimension(SIZE_W_IN)-1 loop
        query(k) := matrix_k_input(i, k);
      end loop;
      weights := function_model_vector_content_based_addressing(SIZE_N_IN, SIZE_W_IN, query, vector_beta_input(i), matrix_m_input);
      for j in 0 to dimension(SIZE_N_IN)-1 loop
        result(i, j) := weights(j);
      end loop;
    end loop;
    return result;
  end function;

  function function_model_addressing (
    SIZE_R_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_k_input     : matrix_buffer;
    vector_beta_input  : vector_buffer;
    vector_g_input     : vector_buffer;
    matrix_s_input     : matrix_buffer;
    vector_gamma_input : vector_buffer;

    matrix_m_input : matrix_buffer;

    matrix_w_input : matrix_buffer

    ) return matrix_buffer is
    variable result : matrix_buffer := (others => (others => ZERO_DATA));
    variable content : matrix_buffer := (others => (others => ZERO_DATA));
    variable mixed : vector_buffer := (others => ZERO_DATA);
    variable total : dnc_word := ZERO_DATA;
  begin
    content := function_model_matrix_content_based_addressing(SIZE_R_IN, SIZE_N_IN, SIZE_W_IN, matrix_k_input, vector_beta_input, matrix_m_input);
    for i in 0 to dimension(SIZE_R_IN)-1 loop
      for j in 0 to dimension(SIZE_N_IN)-1 loop
        mixed(j) := fp_add(fp_mul(vector_g_input(i), content(i, j)), fp_mul(fp_sub(ONE_DATA, vector_g_input(i)), matrix_w_input(i, j)));
      end loop;
      total := ZERO_DATA;
      for j in 0 to dimension(SIZE_N_IN)-1 loop
        for p in 0 to dimension(SIZE_N_IN)-1 loop
          result(i, j) := fp_add(result(i, j), fp_mul(mixed(p), matrix_s_input(i, (j+dimension(SIZE_N_IN)-p) mod dimension(SIZE_N_IN))));
        end loop;
        result(i, j) := sharpen(result(i, j), vector_gamma_input(i));
        total := fp_add(total, result(i, j));
      end loop;
      for j in 0 to dimension(SIZE_N_IN)-1 loop
        result(i, j) := fp_div(result(i, j), total);
      end loop;
    end loop;
    return result;
  end function;

  function function_model_interface_vector (
    SIZE_S_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_u_input : matrix_buffer;

    vector_h_input : vector_buffer
    ) return vector_buffer is
    variable result : vector_buffer := (others => ZERO_DATA);
  begin
    for j in 0 to dimension(SIZE_S_IN)-1 loop
      for l in 0 to dimension(SIZE_L_IN)-1 loop
        result(j) := fp_add(result(j), fp_mul(matrix_u_input(j, l), vector_h_input(l)));
      end loop;
    end loop;
    return result;
  end function;

  function function_model_interface_matrix (
    SIZE_M_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    tensor_u_input : tensor_buffer;

    vector_h_input : vector_buffer
    ) return matrix_buffer is
    variable result : matrix_buffer := (others => (others => ZERO_DATA));
  begin
    for i in 0 to dimension(SIZE_R_IN)-1 loop
      for j in 0 to dimension(SIZE_M_IN)-1 loop
        for l in 0 to dimension(SIZE_L_IN)-1 loop
          result(i, j) := fp_add(result(i, j), fp_mul(tensor_u_input(i, j, l), vector_h_input(l)));
        end loop;
      end loop;
    end loop;
    return result;
  end function;

  function function_model_output_vector (
    SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    tensor_p_input : tensor_buffer;
    matrix_r_input : matrix_buffer;

    matrix_q_input : matrix_buffer;
    vector_h_input : vector_buffer
    ) return vector_buffer is
    variable result : vector_buffer := (others => ZERO_DATA);
  begin
    for y in 0 to dimension(SIZE_Y_IN)-1 loop
      for i in 0 to dimension(SIZE_R_IN)-1 loop
        for k in 0 to dimension(SIZE_W_IN)-1 loop
          result(y) := fp_add(result(y), fp_mul(tensor_p_input(i, y, k), matrix_r_input(i, k)));
        end loop;
      end loop;
      for l in 0 to dimension(SIZE_L_IN)-1 loop
        result(y) := fp_add(result(y), fp_mul(matrix_q_input(y, l), vector_h_input(l)));
      end loop;
    end loop;
    return result;
  end function;

  function function_model_top_extended (
    SIZE_T_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_X_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : ntm_v_buffer;
    tensor_d_input : ntm_d_buffer;
    vector_b_input : vector_buffer;

    vector_x_input : vector_buffer;

    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
    ) return vector_buffer is
    variable rho : ntm_rho_buffer := (others => (others => ZERO_DATA));
    variable xi : ntm_v_buffer := (others => (others => ZERO_DATA));
    variable mem : matrix_buffer := (others => (others => ZERO_DATA));
    variable weights : matrix_buffer := (others => (others => ZERO_DATA));
    variable reads : matrix_buffer := (others => (others => ZERO_DATA));
    variable keys : matrix_buffer := (others => (others => ZERO_DATA));
    variable shifts : matrix_buffer := (others => (others => ZERO_DATA));
    variable hidden : vector_buffer := (others => ZERO_DATA);
    variable previous : vector_buffer := (others => ZERO_DATA);
    variable erase_vec : vector_buffer := (others => ZERO_DATA);
    variable add_vec : vector_buffer := (others => ZERO_DATA);
    variable beta : vector_buffer := (others => ZERO_DATA);
    variable gate : vector_buffer := (others => ZERO_DATA);
    variable gamma : vector_buffer := (others => ZERO_DATA);
    variable acc : dnc_word := ZERO_DATA;
    variable peak : dnc_word := ZERO_DATA;
    variable total : dnc_word := ZERO_DATA;
  begin
    -- Each step uses the previous hidden vector and the same external input.
    for t in 0 to to_integer(unsigned(SIZE_T_IN))-1 loop
      previous := hidden;
      for j in 0 to 2*dimension(SIZE_W_IN)-1 loop
        acc := ZERO_DATA;
        for l in 0 to dimension(SIZE_L_IN)-1 loop
          acc := fp_add(acc, fp_mul(matrix_v_input(l, j), previous(l)));
        end loop;
        xi(0, j) := acc;
      end loop;
      for k in 0 to dimension(SIZE_W_IN)-1 loop
        add_vec(k) := xi(0, k);
        erase_vec(k) := logistic(xi(0, dimension(SIZE_W_IN)+k));
      end loop;
      for i in 0 to dimension(SIZE_R_IN)-1 loop
        -- Gamma, shift logits, interpolation, strength and key.
        for j in 0 to dimension(SIZE_N_IN)+dimension(SIZE_W_IN)+3-1 loop
          acc := ZERO_DATA;
          for l in 0 to dimension(SIZE_L_IN)-1 loop
            acc := fp_add(acc, fp_mul(tensor_d_input(i, l, j), previous(l)));
          end loop;
          rho(i, j) := acc;
        end loop;
        gamma(i) := oneplus(rho(i, 0));
        gate(i) := logistic(rho(i, dimension(SIZE_N_IN)+1));
        beta(i) := oneplus(rho(i, dimension(SIZE_N_IN)+2));
        for k in 0 to dimension(SIZE_W_IN)-1 loop
          keys(i, k) := rho(i, dimension(SIZE_N_IN)+3+k);
        end loop;
        peak := rho(i, 1);
        total := ZERO_DATA;
        for j in 0 to dimension(SIZE_N_IN)-1 loop
          if fp_less(peak, rho(i, j+1)) then
            peak := rho(i, j+1);
          end if;
        end loop;
        for j in 0 to dimension(SIZE_N_IN)-1 loop
          shifts(i, j) := exp_negative(fp_sub(peak, rho(i, j+1)));
          total := fp_add(total, shifts(i, j));
        end loop;
        for j in 0 to dimension(SIZE_N_IN)-1 loop
          shifts(i, j) := fp_div(shifts(i, j), total);
        end loop;
      end loop;
      mem := function_model_erasing(SIZE_R_IN, SIZE_N_IN, SIZE_W_IN, mem, erase_vec, weights);
      mem := function_model_writing(SIZE_R_IN, SIZE_N_IN, SIZE_W_IN, mem, add_vec, weights);
      reads := function_model_reading(SIZE_R_IN, SIZE_N_IN, SIZE_W_IN, weights, mem);
      weights := function_model_addressing(SIZE_R_IN, SIZE_N_IN, SIZE_W_IN, keys, beta, gate, shifts, gamma, mem, weights);
      for l in 0 to dimension(SIZE_L_IN)-1 loop
        acc := vector_b_input(l);
        for x in 0 to dimension(SIZE_X_IN)-1 loop
          acc := fp_add(acc, fp_mul(matrix_w_input(l, x), vector_x_input(x)));
        end loop;
        for i in 0 to dimension(SIZE_R_IN)-1 loop
          for k in 0 to dimension(SIZE_W_IN)-1 loop
            acc := fp_add(acc, fp_mul(tensor_k_input(i, l, k), reads(i, k)));
          end loop;
          for j in 0 to dimension(SIZE_N_IN)+dimension(SIZE_W_IN)+3-1 loop
            acc := fp_add(acc, fp_mul(tensor_d_input(i, l, j), rho(i, j)));
          end loop;
        end loop;
        for j in 0 to 2*dimension(SIZE_W_IN)-1 loop
          acc := fp_add(acc, fp_mul(matrix_v_input(l, j), xi(0, j)));
        end loop;
        for p in 0 to dimension(SIZE_L_IN)-1 loop
          acc := fp_add(acc, fp_mul(matrix_u_input(l, p), previous(p)));
        end loop;
        hidden(l) := logistic(acc);
      end loop;
    end loop;
    return function_model_output_vector(SIZE_Y_IN, SIZE_L_IN, SIZE_W_IN, SIZE_R_IN, tensor_p_input, reads, matrix_q_input, hidden);
  end function;

  function function_model_top (
    SIZE_T_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_X_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_Y_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_N_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_W_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_L_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);
    SIZE_R_IN : in std_logic_vector(CONTROL_SIZE-1 downto 0);

    matrix_w_input : matrix_buffer;
    tensor_k_input : tensor_buffer;
    matrix_u_input : matrix_buffer;
    matrix_v_input : matrix_buffer;
    tensor_d_input : tensor_buffer;
    vector_b_input : vector_buffer;

    vector_x_input : vector_buffer;

    tensor_p_input : tensor_buffer;
    matrix_q_input : matrix_buffer
    ) return vector_buffer is
    variable coeff_v : ntm_v_buffer := (others => (others => ZERO_DATA));
    variable coeff_d : ntm_d_buffer := (others => (others => (others => ZERO_DATA)));
  begin
    -- Legacy arrays have only four columns. Unspecified coefficients are zero.
    for l in 0 to dimension(SIZE_L_IN)-1 loop
      for j in 0 to CONTROL_SIZE-1 loop
        coeff_v(l, j) := matrix_v_input(l, j);
        for i in 0 to dimension(SIZE_R_IN)-1 loop
          coeff_d(i, l, j) := tensor_d_input(i, l, j);
        end loop;
      end loop;
    end loop;
    return function_model_top_extended(SIZE_T_IN, SIZE_X_IN, SIZE_Y_IN, SIZE_N_IN, SIZE_W_IN, SIZE_L_IN, SIZE_R_IN,
                                       matrix_w_input, tensor_k_input, matrix_u_input, coeff_v, coeff_d, vector_b_input,
                                       vector_x_input, tensor_p_input, matrix_q_input);
  end function;

end package body;
