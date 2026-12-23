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
  use ieee.fixed_pkg.all;
  use ieee.float_pkg.all;
  use work.model_arithmetic_vhdl_pkg.all;

-- Define shared math declarations for the behavioral model.
package model_math_vhdl_pkg is

  -- MATH - ALGEBRA

  -- VECTOR
  component model_dot_product is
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
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_dot_product;

  component model_vector_convolution is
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

      -- Element request strobes.
      data_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_convolution;

  component model_vector_cosine_similarity is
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
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_cosine_similarity;

  component model_vector_multiplication is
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
      data_in_length_enable : in    std_logic;
      data_in_enable        : in    std_logic;

      -- Element request strobes.
      data_length_enable : out   std_logic;
      data_enable        : out   std_logic;

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_multiplication;

  component model_vector_summation is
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
      data_in_length_enable : in    std_logic;
      data_in_enable        : in    std_logic;

      -- Element request strobes.
      data_length_enable : out   std_logic;
      data_enable        : out   std_logic;

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_summation;

  component model_vector_module is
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
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_module;

  -- MATRIX
  component model_matrix_convolution is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_convolution;

  component model_matrix_vector_convolution is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_b_in_enable   : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_vector_convolution;

  component model_matrix_inverse is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_inverse;

  component model_matrix_multiplication is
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
      data_in_length_enable : in    std_logic;
      data_in_i_enable      : in    std_logic;
      data_in_j_enable      : in    std_logic;

      -- Element request strobes.
      data_length_enable : out   std_logic;
      data_i_enable      : out   std_logic;
      data_j_enable      : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_multiplication;

  component model_matrix_product is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_product;

  component model_matrix_vector_product is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_b_in_enable   : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_vector_product;

  component model_transpose_vector_product is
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

      -- Element request strobes.
      data_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimension limits for the streamed operands.
      size_a_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);

      -- Operand and result words.
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_transpose_vector_product;

  component model_matrix_summation is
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
      data_in_length_enable : in    std_logic;
      data_in_i_enable      : in    std_logic;
      data_in_j_enable      : in    std_logic;

      -- Element request strobes.
      data_length_enable : out   std_logic;
      data_i_enable      : out   std_logic;
      data_j_enable      : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_summation;

  component model_matrix_transpose is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_transpose;

  -- TENSOR
  component model_tensor_convolution is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_a_in_k_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;
      data_b_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_convolution;

  component model_tensor_matrix_convolution is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_a_in_k_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_matrix_convolution;

  component model_tensor_inverse is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;
      data_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_inverse;

  component model_tensor_product is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_a_in_k_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;
      data_b_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_product;

  component model_tensor_matrix_product is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_a_in_k_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_a_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_a_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_b_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_matrix_product;

  component model_tensor_transpose is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;
      data_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_transpose;

  -- MATH - SERIES

  -- SCALAR
  component model_scalar_cosh_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_cosh_function;

  component model_scalar_exponentiator_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_exponentiator_function;

  component model_scalar_logarithm_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_logarithm_function;

  component model_scalar_power_function is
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

      -- Operand and result words.
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_power_function;

  component model_scalar_sinh_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_sinh_function;

  component model_scalar_sqrt_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_sqrt_function;

  component model_scalar_tanh_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_tanh_function;

  -- VECTOR
  component model_vector_cosh_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_cosh_function;

  component model_vector_exponentiator_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_exponentiator_function;

  component model_vector_logarithm_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_logarithm_function;

  component model_vector_power_function is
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
      size_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_power_function;

  component model_vector_sinh_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_sinh_function;

  component model_vector_sqrt_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_sqrt_function;

  component model_vector_tanh_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_tanh_function;

  -- MATRIX
  component model_matrix_cosh_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_cosh_function;

  component model_matrix_exponentiator_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_exponentiator_function;

  component model_matrix_logarithm_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_logarithm_function;

  component model_matrix_power_function is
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
      data_a_in_i_enable : in    std_logic;
      data_a_in_j_enable : in    std_logic;
      data_b_in_i_enable : in    std_logic;
      data_b_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_a_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_b_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_power_function;

  component model_matrix_sinh_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_sinh_function;

  component model_matrix_sqrt_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_sqrt_function;

  component model_matrix_tanh_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_tanh_function;

  -- MATH - FUNCTION

  -- SCALAR
  component model_scalar_logistic_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_logistic_function;

  component model_scalar_oneplus_function is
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

      -- Operand and result words.
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_scalar_oneplus_function;

  -- VECTOR
  component model_vector_logistic_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_logistic_function;

  component model_vector_oneplus_function is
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

      -- Result transfer strobes.
      data_out_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_oneplus_function;

  -- MATRIX
  component model_matrix_logistic_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_logistic_function;

  component model_matrix_oneplus_function is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_oneplus_function;

  -- MATH - CALCULUS

  -- VECTOR
  component model_vector_differentiation is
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
  end component model_vector_differentiation;

  component model_vector_integration is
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
  end component model_vector_integration;

  component model_vector_softmax is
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
      size_in  : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in  : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_vector_softmax;

  -- MATRIX
  component model_matrix_differentiation is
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

      -- Datapath control input.
      control : in    std_logic;

      -- Input transfer strobes.
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_i_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      length_j_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_in     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_differentiation;

  component model_matrix_integration is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_integration;

  component model_matrix_softmax is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_matrix_softmax;

  -- TENSOR
  component model_tensor_differentiation is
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

      -- Datapath control input.
      control : in    std_logic_vector(1 downto 0);

      -- Input transfer strobes.
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;
      data_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in   : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_i_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      length_j_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      length_k_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_in     : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out    : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_differentiation;

  component model_tensor_integration is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;
      data_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      length_in : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_integration;

  component model_tensor_softmax is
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
      data_in_i_enable : in    std_logic;
      data_in_j_enable : in    std_logic;
      data_in_k_enable : in    std_logic;

      -- Element request strobes.
      data_i_enable : out   std_logic;
      data_j_enable : out   std_logic;
      data_k_enable : out   std_logic;

      -- Result transfer strobes.
      data_out_i_enable : out   std_logic;
      data_out_j_enable : out   std_logic;
      data_out_k_enable : out   std_logic;

      -- Active dimensions and data words for the transfer.
      size_i_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_j_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      size_k_in : in    std_logic_vector(CONTROL_SIZE - 1 downto 0);
      data_in   : in    std_logic_vector(DATA_SIZE - 1 downto 0);
      data_out  : out   std_logic_vector(DATA_SIZE - 1 downto 0)
    );
  end component model_tensor_softmax;

  -- MATH - ALGEBRA

  -- SCALAR

  -- Evaluate the scalar summation operation.

  function function_scalar_summation (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Scalar operand.
    scalar_input : vector_buffer

  ) return std_logic_vector;

  -- VECTOR

  -- Evaluate the dot product operation.

  function function_dot_product (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector convolution operation.

  function function_vector_convolution (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector cosine similarity operation.

  function function_vector_cosine_similarity (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector module operation.

  function function_vector_module (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector multiplication operation.

  function function_vector_multiplication (
    -- Active bounds for the operand loops.
    size_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer

  ) return vector_buffer;

  -- Evaluate the vector summation operation.

  function function_vector_summation (
    -- Active bounds for the operand loops.
    size_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer

  ) return vector_buffer;

  -- MATRIX

  -- Evaluate the matrix convolution operation.

  function function_matrix_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_a_input : matrix_buffer;
    matrix_b_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix vector convolution operation.

  function function_matrix_vector_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_a_input : matrix_buffer;
    vector_b_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the matrix inverse operation.

  function function_matrix_inverse (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix multiplication operation.

  function function_matrix_multiplication (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix product operation.

  function function_matrix_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_a_input : matrix_buffer;
    matrix_b_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix vector product operation.

  function function_matrix_vector_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_a_input : matrix_buffer;
    vector_b_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the transpose vector product operation.

  function function_transpose_vector_product (
    -- Active bounds for the operand loops.
    size_a_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer
  ) return matrix_buffer;

  -- Evaluate the matrix summation operation.

  function function_matrix_summation (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix transpose operation.

  function function_matrix_transpose (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- TENSOR

  -- Evaluate the tensor convolution operation.

  function function_tensor_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_a_input : tensor_buffer;
    tensor_b_input : tensor_buffer

  ) return tensor_buffer;

  -- Evaluate the tensor matrix convolution operation.

  function function_tensor_matrix_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands and related buffers.
    tensor_a_input : tensor_buffer;
    matrix_b_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the tensor inverse operation.

  function function_tensor_inverse (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer

  ) return tensor_buffer;

  -- Evaluate the tensor product operation.

  function function_tensor_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_a_input : tensor_buffer;
    tensor_b_input : tensor_buffer

  ) return tensor_buffer;

  -- Evaluate the tensor matrix product operation.

  function function_tensor_matrix_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands and related buffers.
    tensor_a_input : tensor_buffer;
    matrix_b_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the tensor transpose operation.

  function function_tensor_transpose (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer

  ) return tensor_buffer;

  -- MATH - FUNCTION

  -- SCALAR

  -- Evaluate the scalar logistic operation.

  function function_scalar_logistic (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar oneplus operation.

  function function_scalar_oneplus (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- VECTOR

  -- Evaluate the vector logistic operation.

  function function_vector_logistic (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the vector oneplus operation.

  function function_vector_oneplus (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer;

  -- MATRIX

  -- Evaluate the matrix logistic operation.

  function function_matrix_logistic (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the matrix oneplus operation.

  function function_matrix_oneplus (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer;

  -- MATH - CALCULUS

  -- VECTOR

  -- Evaluate the vector differentiation operation.

  function function_vector_differentiation (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the vector integration operation.

  function function_vector_integration (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer;

  -- Evaluate the vector softmax operation.

  function function_vector_softmax (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer;

  -- MATRIX

  -- Evaluate the matrix differentiation operation.

  function function_matrix_differentiation (
    -- Control operand.
    control : std_logic;

    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_i_in : std_logic_vector(DATA_SIZE - 1 downto 0);
    length_j_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the matrix integration operation.

  function function_matrix_integration (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer;

  -- Evaluate the matrix softmax operation.

  function function_matrix_softmax (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer;

  -- TENSOR

  -- Evaluate the tensor differentiation operation.

  function function_tensor_differentiation (
    -- Control operand.
    control : std_logic_vector(1 downto 0);

    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_i_in : std_logic_vector(DATA_SIZE - 1 downto 0);
    length_j_in : std_logic_vector(DATA_SIZE - 1 downto 0);
    length_k_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer;

  -- Evaluate the tensor integration operation.

  function function_tensor_integration (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer;

  -- Evaluate the tensor softmax operation.

  function function_tensor_softmax (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer;

  -- MATH - SERIES

  -- SCALAR

  -- Evaluate the scalar cosh operation.

  function function_scalar_cosh (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar exponentiator operation.

  function function_scalar_exponentiator (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar sqrt operation.

  function function_scalar_sqrt (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar power operation.

  function function_scalar_power (
    -- Scalar operands.
    scalar_a_input : std_logic_vector(DATA_SIZE - 1 downto 0);
    scalar_b_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar logarithm operation.

  function function_scalar_logarithm (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar sinh operation.

  function function_scalar_sinh (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- Evaluate the scalar tanh operation.

  function function_scalar_tanh (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector;

  -- VECTOR

  -- Evaluate the vector cosh operation.

  function function_vector_cosh (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector exponentiator operation.

  function function_vector_exponentiator (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector sqrt operation.

  function function_vector_sqrt (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector power operation.

  function function_vector_power (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector logarithm operation.

  function function_vector_logarithm (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector sinh operation.

  function function_vector_sinh (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- Evaluate the vector tanh operation.

  function function_vector_tanh (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer;

  -- MATRIX

  -- Evaluate the matrix cosh operation.

  function function_matrix_cosh (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix exponentiator operation.

  function function_matrix_exponentiator (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix sqrt operation.

  function function_matrix_sqrt (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix power operation.

  function function_matrix_power (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_a_input : matrix_buffer;
    matrix_b_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix logarithm operation.

  function function_matrix_logarithm (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix sinh operation.

  function function_matrix_sinh (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- Evaluate the matrix tanh operation.

  function function_matrix_tanh (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer

  ) return matrix_buffer;

  -- MATH - STATITICS

  -- SCALAR

  -- Evaluate the scalar mean operation.

  function function_model_scalar_mean (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Scalar operand.
    scalar_input : vector_buffer
  ) return std_logic_vector;

  -- Evaluate the scalar deviation operation.

  function function_model_scalar_deviation (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Scalar operands.
    scalar_input : vector_buffer;
    scalar_mean  : std_logic_vector
  ) return std_logic_vector;

  -- VECTOR

  -- Evaluate the vector mean operation.

  function function_model_vector_mean (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer
  ) return vector_buffer;

  -- Evaluate the vector deviation operation.

  function function_model_vector_deviation (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operands.
    vector_input : matrix_buffer;
    vector_mean  : vector_buffer
  ) return vector_buffer;

  -- MATRIX

  -- Evaluate the matrix mean operation.

  function function_model_matrix_mean (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer
  ) return matrix_buffer;

  -- Evaluate the matrix deviation operation.

  function function_model_matrix_deviation (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_input : tensor_buffer;
    matrix_mean  : matrix_buffer
  ) return matrix_buffer;

end package model_math_vhdl_pkg;

package body model_math_vhdl_pkg is

  -- MATH - ALGEBRA

  -- SCALAR

  -- Evaluate the scalar summation operation.

  function function_scalar_summation (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Scalar operand.
    scalar_input : vector_buffer

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := ZERO_DATA;

    for t in 0 to to_integer(unsigned(length_in)) - 1 loop

      scalar_output := function_scalar_float_adder (
                                                    operation => '0',

                                                    scalar_a_input => scalar_output,
                                                    scalar_b_input => scalar_input(t)
                                                  );

    end loop;

    return scalar_output;

  end function function_scalar_summation;

  -- VECTOR

  -- Evaluate the dot product operation.

  function function_dot_product (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    vector_output := (others => ZERO_DATA);

    for i in 0 to to_integer(unsigned(length_in)) - 1 loop

      scalar_operation_int := function_scalar_float_multiplier (
                                                                scalar_a_input => vector_a_input(i),
                                                                scalar_b_input => vector_b_input(i)
                                                              );

      vector_output(i) := function_scalar_float_adder (
                                                       operation => '0',

                                                       scalar_a_input => scalar_operation_int,
                                                       scalar_b_input => vector_output(i)
                                                     );

    end loop;

    return vector_output;

  end function function_dot_product;

  -- Evaluate the vector convolution operation.

  function function_vector_convolution (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(length_in)) - 1 loop

      vector_output(i) := ZERO_DATA;

      for m in 0 to i loop

        scalar_operation_int := function_scalar_float_multiplier (
                                                                  scalar_a_input => vector_a_input(m),
                                                                  scalar_b_input => vector_b_input(i - m)
                                                                );

        vector_output(i) := function_scalar_float_adder (
                                                         operation => '0',

                                                         scalar_a_input => scalar_operation_int,
                                                         scalar_b_input => vector_output(i)
                                                       );

      end loop;

    end loop;

    return vector_output;

  end function function_vector_convolution;

  -- Evaluate the vector cosine similarity operation.

  function function_vector_cosine_similarity (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer is

    -- Accumulators for the input reduction.
    variable dot           : std_logic_vector(DATA_SIZE - 1 downto 0) := ZERO_DATA;
    variable norm_a        : std_logic_vector(DATA_SIZE - 1 downto 0) := ZERO_DATA;
    variable norm_b        : std_logic_vector(DATA_SIZE - 1 downto 0) := ZERO_DATA;
    variable denominator   : std_logic_vector(DATA_SIZE - 1 downto 0) := ZERO_DATA;
    variable vector_output : vector_buffer                            := (others => ZERO_DATA);

  begin

    -- Prefix results support streaming. Empty memory rows have zero similarity.
    for i in 0 to to_integer(unsigned(length_in)) - 1 loop

      dot    := function_scalar_float_adder('0', dot, function_scalar_float_multiplier(vector_a_input(i), vector_b_input(i)));
      norm_a := function_scalar_float_adder('0', norm_a, function_scalar_float_multiplier(vector_a_input(i), vector_a_input(i)));
      norm_b := function_scalar_float_adder('0', norm_b, function_scalar_float_multiplier(vector_b_input(i), vector_b_input(i)));

      if norm_a = norm_b then
        denominator := norm_a;
      else
        denominator := function_scalar_float_multiplier(function_scalar_sqrt(norm_a), function_scalar_sqrt(norm_b));
      end if;

      if denominator /= ZERO_DATA then
        vector_output(i) := function_scalar_float_divider(dot, denominator);
      end if;

    end loop;

    return vector_output;

  end function function_vector_cosine_similarity;

  -- Evaluate the vector module operation.

  function function_vector_module (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer

  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    vector_output := (others => ZERO_DATA);

    for i in 0 to to_integer(unsigned(length_in)) - 1 loop

      scalar_operation_int := function_scalar_float_multiplier (
                                                                scalar_a_input => vector_input(i),
                                                                scalar_b_input => vector_input(i)
                                                              );

      vector_output(i) := function_scalar_float_adder (
                                                       operation => '0',

                                                       scalar_a_input => scalar_operation_int,
                                                       scalar_b_input => vector_output(i)
                                                     );

    end loop;

    for i in 0 to to_integer(unsigned(length_in)) - 1 loop

      vector_output(i) := function_scalar_sqrt (
                                                scalar_input => vector_output(i)
                                              );

    end loop;

    return vector_output;

  end function function_vector_module;

  -- Evaluate the vector multiplication operation.

  function function_vector_multiplication (
    -- Active bounds for the operand loops.
    size_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer

  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := ONE_DATA;

    end loop;

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      for t in 0 to to_integer(unsigned(length_in)) - 1 loop

        vector_output(i) := function_scalar_float_multiplier (
                                                              scalar_a_input => vector_output(i),
                                                              scalar_b_input => vector_input(i, t)
                                                            );

      end loop;

    end loop;

    return vector_output;

  end function function_vector_multiplication;

  -- Evaluate the vector summation operation.

  function function_vector_summation (
    -- Active bounds for the operand loops.
    size_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer

  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    vector_output := (others => ZERO_DATA);

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      for t in 0 to to_integer(unsigned(length_in)) - 1 loop

        vector_output(i) := function_scalar_float_adder (
                                                         operation => '0',
                                                         scalar_a_input => vector_output(i),
                                                         scalar_b_input => vector_input(i, t)
                                                       );

      end loop;

    end loop;

    return vector_output;

  end function function_vector_summation;

  -- MATRIX

  -- Evaluate the matrix convolution operation.

  function function_matrix_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_a_input : matrix_buffer;
    matrix_b_input : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_b_j_in)) - 1 loop

        matrix_output(i, j) := ZERO_DATA;

        for m in 0 to i loop

          for n in 0 to j loop

            scalar_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => matrix_a_input(m, n),
                                                                      scalar_b_input => matrix_b_input(i - m, j - n)
                                                                    );

            matrix_output(i, j) := function_scalar_float_adder (
                                                                operation => '0',

                                                                scalar_a_input => scalar_operation_int,
                                                                scalar_b_input => matrix_output(i, j)
                                                              );

          end loop;

        end loop;

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_convolution;

  -- Evaluate the matrix vector convolution operation.

  function function_matrix_vector_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_a_input : matrix_buffer;
    vector_b_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      vector_output(i) := ZERO_DATA;

      for j in 0 to to_integer(unsigned(size_a_j_in)) - 1 loop

        for m in 0 to i loop

          for n in 0 to j loop

            scalar_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => matrix_a_input(m, n),
                                                                      scalar_b_input => vector_b_input(j - n)
                                                                    );

            vector_output(i) := function_scalar_float_adder (
                                                             operation => '0',

                                                             scalar_a_input => scalar_operation_int,
                                                             scalar_b_input => vector_output(i)
                                                           );

          end loop;

        end loop;

      end loop;

    end loop;

    return vector_output;

  end function function_matrix_vector_convolution;

  -- Evaluate the matrix inverse operation.

  function function_matrix_inverse (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Storage layout for augmented vector elements.

    type augmented_vector_buffer_t is array(2 * CONTROL_SIZE - 1 downto 0) of std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Storage layout for augmented matrix elements.

    type augmented_matrix_buffer_t is array(CONTROL_SIZE - 1 downto 0, 2 * CONTROL_SIZE - 1 downto 0) of std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Active iteration bound.
    variable n : integer;

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

    -- Local vector storage for the input operands.
    variable vector_in_int : augmented_vector_buffer_t;
    variable matrix_in_int : augmented_matrix_buffer_t;

    -- Local scalar storage for the input operands.
    variable scalar_ratio_int : std_logic_vector(DATA_SIZE - 1 downto 0);
    variable scalar_sum_int   : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    if size_i_in /= size_j_in then
      return (others => (others => (others => 'X')));
    end if;

    -- Augmenting Identity Matrix of Order SIZE_IN
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_in_int(i, j) := matrix_input(i, j);

        if (i = j) then
          matrix_in_int(i, j + to_integer(unsigned(size_j_in))) := ONE_DATA;
        else
          matrix_in_int(i, j + to_integer(unsigned(size_j_in))) := ZERO_DATA;
        end if;

      end loop;

    end loop;

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      -- Search the reduced matrix. A singular matrix has no inverse.
      n := i;

      while n < to_integer(unsigned(size_i_in)) loop

        exit when matrix_in_int(n, i)(DATA_SIZE - 2 downto 0) /= ZERO_DATA(DATA_SIZE - 2 downto 0);
        n := n + 1;

      end loop;

      if n = to_integer(unsigned(size_i_in)) then
        return (others => (others => (others => 'X')));
      elsif n /= i then

        for j in 0 to 2 * to_integer(unsigned(size_j_in)) - 1 loop

          vector_in_int(j)    := matrix_in_int(i, j);
          matrix_in_int(i, j) := matrix_in_int(n, j);
          matrix_in_int(n, j) := vector_in_int(j);

        end loop;

      end if;

      -- Applying Gauss Jordan Elimination
      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        if (i /= j) then
          scalar_ratio_int := function_scalar_float_divider (
                                                             scalar_a_input => matrix_in_int(j, i),
                                                             scalar_b_input => matrix_in_int(i, i)
                                                           );

          for m in 0 to 2 * to_integer(unsigned(size_j_in)) - 1 loop

            scalar_sum_int := function_scalar_float_multiplier (
                                                                scalar_a_input => scalar_ratio_int,
                                                                scalar_b_input => matrix_in_int(i, m)
                                                              );

            matrix_in_int(j, m) := function_scalar_float_adder (
                                                                operation => '1',

                                                                scalar_a_input => matrix_in_int(j, m),
                                                                scalar_b_input => scalar_sum_int
                                                              );

          end loop;

        end if;

      end loop;

    end loop;

    -- Row Operation to Make Principal Diagonal to 1
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in to_integer(unsigned(size_j_in)) to 2 * to_integer(unsigned(size_j_in)) - 1 loop

        matrix_in_int(i, j) := function_scalar_float_divider (
                                                              scalar_a_input => matrix_in_int(i, j),
                                                              scalar_b_input => matrix_in_int(i, i)
                                                            );

      end loop;

    end loop;

    -- Output
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := matrix_in_int(i, j + to_integer(unsigned(size_j_in)));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_inverse;

  -- Evaluate the matrix multiplication operation.

  function function_matrix_multiplication (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := ONE_DATA;

      end loop;

    end loop;

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for t in 0 to to_integer(unsigned(length_in)) - 1 loop

          matrix_output(i, j) := function_scalar_float_multiplier (
                                                                   scalar_a_input => matrix_output(i, j),
                                                                   scalar_b_input => matrix_input(i, j, t)
                                                                 );

        end loop;

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_multiplication;

  -- Evaluate the matrix product operation.

  function function_matrix_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_a_input : matrix_buffer;
    matrix_b_input : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_b_j_in)) - 1 loop

        matrix_output(i, j) := ZERO_DATA;

        for m in 0 to to_integer(unsigned(size_a_j_in)) - 1 loop

          scalar_operation_int := function_scalar_float_multiplier (
                                                                    scalar_a_input => matrix_a_input(i, m),
                                                                    scalar_b_input => matrix_b_input(m, j)
                                                                  );

          matrix_output(i, j) := function_scalar_float_adder (
                                                              operation => '0',

                                                              scalar_a_input => scalar_operation_int,
                                                              scalar_b_input => matrix_output(i, j)
                                                            );

        end loop;

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_product;

  -- Evaluate the matrix vector product operation.

  function function_matrix_vector_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in   : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands and related buffers.
    matrix_a_input : matrix_buffer;
    vector_b_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      vector_output(i) := ZERO_DATA;

      for m in 0 to to_integer(unsigned(size_a_j_in)) - 1 loop

        scalar_operation_int := function_scalar_float_multiplier (
                                                                  scalar_a_input => matrix_a_input(i, m),
                                                                  scalar_b_input => vector_b_input(m)
                                                                );

        vector_output(i) := function_scalar_float_adder (
                                                         operation => '0',

                                                         scalar_a_input => scalar_operation_int,
                                                         scalar_b_input => vector_output(i)
                                                       );

      end loop;

    end loop;

    return vector_output;

  end function function_matrix_vector_product;

  -- Evaluate the transpose vector product operation.

  function function_transpose_vector_product (
    -- Active bounds for the operand loops.
    size_a_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Outer product, one multiplication per output element.
    for i in 0 to to_integer(unsigned(size_a_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_b_in)) - 1 loop

        matrix_output(i, j) := function_scalar_float_multiplier(vector_a_input(i), vector_b_input(j));

      end loop;

    end loop;

    return matrix_output;

  end function function_transpose_vector_product;

  -- Evaluate the matrix summation operation.

  function function_matrix_summation (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    length_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    matrix_output := (others => (others => ZERO_DATA));

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for t in 0 to to_integer(unsigned(length_in)) - 1 loop

          matrix_output(i, j) := function_scalar_float_adder (
                                                              operation => '0',

                                                              scalar_a_input => matrix_output(i, j),
                                                              scalar_b_input => matrix_input(i, j, t)
                                                            );

        end loop;

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_summation;

  -- Evaluate the matrix transpose operation.

  function function_matrix_transpose (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := matrix_input(j, i);

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_transpose;

  -- TENSOR

  -- Evaluate the tensor convolution operation.

  function function_tensor_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_a_input : tensor_buffer;
    tensor_b_input : tensor_buffer
  ) return tensor_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_b_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_b_k_in)) - 1 loop

          tensor_output(i, j, k) := ZERO_DATA;

          for m in 0 to i loop

            for n in 0 to j loop

              for p in 0 to k loop

                scalar_operation_int := function_scalar_float_multiplier (
                                                                          scalar_a_input => tensor_a_input(m, n, p),
                                                                          scalar_b_input => tensor_b_input(i - m, j - n, k - p)
                                                                        );

                tensor_output(i, j, k) := function_scalar_float_adder (
                                                                       operation => '0',

                                                                       scalar_a_input => scalar_operation_int,
                                                                       scalar_b_input => tensor_output(i, j, k)
                                                                     );

              end loop;

            end loop;

          end loop;

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_convolution;

  -- Evaluate the tensor matrix convolution operation.

  function function_tensor_matrix_convolution (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands and related buffers.
    tensor_a_input : tensor_buffer;
    matrix_b_input : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_b_j_in)) - 1 loop

        matrix_output(i, j) := ZERO_DATA;

        for k in 0 to to_integer(unsigned(size_a_k_in)) - 1 loop

          for m in 0 to i loop

            for n in 0 to j loop

              for p in 0 to k loop

                scalar_operation_int := function_scalar_float_multiplier (
                                                                          scalar_a_input => tensor_a_input(m, n, p),
                                                                          scalar_b_input => matrix_b_input(i - m, j - n)
                                                                        );

                matrix_output(i, j) := function_scalar_float_adder (
                                                                    operation => '0',

                                                                    scalar_a_input => scalar_operation_int,
                                                                    scalar_b_input => matrix_output(i, j)
                                                                  );

              end loop;

            end loop;

          end loop;

        end loop;

      end loop;

    end loop;

    return matrix_output;

  end function function_tensor_matrix_convolution;

  -- Evaluate the tensor inverse operation.

  function function_tensor_inverse (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer is

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;

    -- Local tensor storage for the input operands.
    variable tensor_in_int : tensor_buffer;

    -- Temporary storage for the row exchange.
    variable data_interchange_in_int  : vector_buffer;
    variable data_interchange_out_int : vector_buffer;

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Quotient used to normalize the pivot.
    variable data_quotient_int : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    tensor_in_int := tensor_input;

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

          if (i = j and j = k) then
            tensor_output(i, j, k) := ONE_DATA;
          else
            tensor_output(i, j, k) := ZERO_DATA;
          end if;

        end loop;

      end loop;

    end loop;

    for m in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      if (tensor_in_int(m, m, m) = ZERO_DATA) then

        for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

          if (tensor_in_int(i, m, m) /= ZERO_DATA) then

            for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

              if (tensor_in_int(i, j, m) /= ZERO_DATA) then

                for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

                  data_interchange_in_int(k)  := tensor_in_int(m, m, k);
                  data_interchange_out_int(k) := tensor_output(m, m, k);

                  tensor_in_int(m, m, k) := tensor_in_int(i, j, k);
                  tensor_output(m, m, k) := tensor_output(i, j, k);

                  tensor_in_int(i, j, k) := data_interchange_in_int(k);
                  tensor_output(i, j, k) := data_interchange_out_int(k);

                end loop;

              end if;

            end loop;

          end if;

        end loop;

      end if;

      for i in m + 1 to to_integer(unsigned(size_i_in)) - 1 loop

        data_quotient_int := function_scalar_float_divider (
                                                            scalar_a_input => tensor_in_int(i, m, m),
                                                            scalar_b_input => tensor_in_int(m, m, m)
                                                          );

        for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

          for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

            scalar_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => data_quotient_int,
                                                                      scalar_b_input => tensor_in_int(m, j, k)
                                                                    );

            tensor_in_int(i, j, k) := function_scalar_float_adder (
                                                                   operation => '1',

                                                                   scalar_a_input => tensor_in_int(i, j, k),
                                                                   scalar_b_input => scalar_operation_int
                                                                 );

            scalar_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => data_quotient_int,
                                                                      scalar_b_input => tensor_output(m, j, k)
                                                                    );

            tensor_output(i, j, k) := function_scalar_float_adder (
                                                                   operation => '1',

                                                                   scalar_a_input => tensor_output(i, j, k),
                                                                   scalar_b_input => scalar_operation_int
                                                                 );

          end loop;

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_inverse;

  -- Evaluate the tensor product operation.

  function function_tensor_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands.
    tensor_a_input : tensor_buffer;
    tensor_b_input : tensor_buffer
  ) return tensor_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_b_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_b_k_in)) - 1 loop

          tensor_output(i, j, k) := ZERO_DATA;

          for m in 0 to to_integer(unsigned(size_a_j_in)) - 1 loop

            scalar_operation_int := function_scalar_float_multiplier (
                                                                      scalar_a_input => tensor_a_input(i, j, m),
                                                                      scalar_b_input => tensor_b_input(i, m, k)
                                                                    );

            tensor_output(i, j, k) := function_scalar_float_adder (
                                                                   operation => '0',

                                                                   scalar_a_input => scalar_operation_int,
                                                                   scalar_b_input => tensor_output(i, j, k)
                                                                 );

          end loop;

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_product;

  -- Evaluate the tensor matrix product operation.

  function function_tensor_matrix_product (
    -- Active bounds for the operand loops.
    size_a_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_a_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_b_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operands and related buffers.
    tensor_a_input : tensor_buffer;
    matrix_b_input : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_a_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_a_j_in)) - 1 loop

        matrix_output(i, j) := ZERO_DATA;

        for m in 0 to to_integer(unsigned(size_a_k_in)) - 1 loop

          scalar_operation_int := function_scalar_float_multiplier (
                                                                    scalar_a_input => tensor_a_input(i, j, m),
                                                                    scalar_b_input => matrix_b_input(i, m)
                                                                  );

          matrix_output(i, j) := function_scalar_float_adder (
                                                              operation => '0',

                                                              scalar_a_input => scalar_operation_int,
                                                              scalar_b_input => matrix_output(i, j)
                                                            );

        end loop;

      end loop;

    end loop;

    return matrix_output;

  end function function_tensor_matrix_product;

  -- Evaluate the tensor transpose operation.

  function function_tensor_transpose (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer is

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

          tensor_output(i, j, k) := tensor_input(i, j, k);

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_transpose;

  -- MATH - FUNCTION

  -- SCALAR

  -- Evaluate the scalar logistic operation.

  function function_scalar_logistic (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Input and intermediate values for the activation.
    variable x     : real := to_real(to_float(scalar_input, float64'high, -float64'low));
    variable decay : real := exp(-abs(x));
    variable value : real;

  begin

    -- Keep the exponent nonpositive for either sign of the input.
    if x < 0.0 then
      value := decay / (1.0 + decay);
    else
      value := 1.0 / (1.0 + decay);
    end if;

    return to_slv(to_float(value, float64'high, -float64'low));

  end function function_scalar_logistic;

  -- Evaluate the scalar oneplus operation.

  function function_scalar_oneplus (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Input and intermediate values for the activation.
    variable x    : real := to_real(to_float(scalar_input, float64'high, -float64'low));
    variable base : real := 1.0;

  begin

    if x > 0.0 then base := base + x; end if;

    return to_slv(to_float(base + log(1.0 + exp(-abs(x))), float64'high, -float64'low));

  end function function_scalar_oneplus;

  -- VECTOR

  -- Evaluate the vector logistic operation.

  function function_vector_logistic (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := function_scalar_logistic(vector_input(i));

    end loop;

    return vector_output;

  end function function_vector_logistic;

  -- Evaluate the vector oneplus operation.

  function function_vector_oneplus (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := function_scalar_oneplus(vector_input(i));

    end loop;

    return vector_output;

  end function function_vector_oneplus;

  -- MATRIX

  -- Evaluate the matrix logistic operation.

  function function_matrix_logistic (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := function_scalar_logistic(matrix_input(i, j));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_logistic;

  -- Evaluate the matrix oneplus operation.

  function function_matrix_oneplus (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := function_scalar_oneplus(matrix_input(i, j));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_oneplus;

  -- MATH - CALCULUS

  -- VECTOR

  -- Evaluate the vector differentiation operation.

  function function_vector_differentiation (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      if (i = 0) then
        vector_output(i) := ZERO_DATA;
      else
        scalar_operation_int := function_scalar_float_adder (
                                                             operation => '1',

                                                             scalar_a_input => vector_input(i),
                                                             scalar_b_input => vector_input(i - 1)
                                                           );

        vector_output(i) := function_scalar_float_divider (
                                                           scalar_a_input => scalar_operation_int,
                                                           scalar_b_input => length_in
                                                         );
      end if;

    end loop;

    return vector_output;

  end function function_vector_differentiation;

  -- Evaluate the vector integration operation.

  function function_vector_integration (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := ZERO_DATA;

      scalar_operation_int := function_scalar_float_multiplier (
                                                                scalar_a_input => vector_input(i),
                                                                scalar_b_input => length_in
                                                              );

      vector_output(i) := function_scalar_float_adder (
                                                       operation => '0',

                                                       scalar_a_input => scalar_operation_int,
                                                       scalar_b_input => vector_output(i)
                                                     );

    end loop;

    return vector_output;

  end function function_vector_integration;

  -- Evaluate the vector softmax operation.

  function function_vector_softmax (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Number of active input elements.
    constant LENGTH : natural := to_integer(unsigned(size_in));

    -- Buffer the vector results.
    variable vector_output : vector_buffer := (others => ZERO_DATA);
    variable values        : real_vector(vector_buffer'range);
    variable maximum       : real          := 0.0;
    variable total         : real          := 0.0;

  begin

    -- Subtract the maximum before exponentiation. Normalize the complete vector.
    for i in 0 to LENGTH - 1 loop

      values(i) := to_real(to_float(vector_input(i), float64'high, -float64'low));

      if i = 0 or values(i) > maximum then maximum := values(i); end if;

    end loop;

    for i in 0 to LENGTH - 1 loop

      values(i) := exp(values(i) - maximum);
      total     := total + values(i);

    end loop;

    for i in 0 to LENGTH - 1 loop

      vector_output(i) := to_slv(to_float(values(i) / total, float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_softmax;

  -- MATRIX

  -- Evaluate the matrix differentiation operation.

  function function_matrix_differentiation (
    -- Control operand.
    control : std_logic;

    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_i_in : std_logic_vector(DATA_SIZE - 1 downto 0);
    length_j_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        if (control = '0') then
          if (i = 0) then
            matrix_output(i, j) := ZERO_DATA;
          else
            scalar_operation_int := function_scalar_float_adder (
                                                                 operation => '1',

                                                                 scalar_a_input => matrix_input(i, j),
                                                                 scalar_b_input => matrix_input(i - 1, j)
                                                               );

            matrix_output(i, j) := function_scalar_float_divider (
                                                                  scalar_a_input => scalar_operation_int,
                                                                  scalar_b_input => length_i_in
                                                                );
          end if;
        elsif (control = '1') then
          if (j = 0) then
            matrix_output(i, j) := ZERO_DATA;
          else
            scalar_operation_int := function_scalar_float_adder (
                                                                 operation => '1',

                                                                 scalar_a_input => matrix_input(i, j),
                                                                 scalar_b_input => matrix_input(i, j - 1)
                                                               );

            matrix_output(i, j) := function_scalar_float_divider (
                                                                  scalar_a_input => scalar_operation_int,
                                                                  scalar_b_input => length_j_in
                                                                );
          end if;
        end if;

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_differentiation;

  -- Evaluate the matrix integration operation.

  function function_matrix_integration (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := ZERO_DATA;

        scalar_operation_int := function_scalar_float_multiplier (
                                                                  scalar_a_input => matrix_input(i, j),
                                                                  scalar_b_input => length_in
                                                                );

        matrix_output(i, j) := function_scalar_float_adder (
                                                            operation => '0',

                                                            scalar_a_input => scalar_operation_int,
                                                            scalar_b_input => matrix_output(i, j)
                                                          );

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_integration;

  -- Evaluate the matrix softmax operation.

  function function_matrix_softmax (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;
    variable row           : vector_buffer;

  begin

    -- Normalize each slice along the last axis.
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        row(j) := matrix_input(i, j);

      end loop;

      row := function_vector_softmax(size_j_in, row);

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := row(j);

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_softmax;

  -- TENSOR

  -- Evaluate the tensor differentiation operation.

  function function_tensor_differentiation (
    -- Control operand.
    control : std_logic_vector(1 downto 0);

    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_i_in : std_logic_vector(DATA_SIZE - 1 downto 0);
    length_j_in : std_logic_vector(DATA_SIZE - 1 downto 0);
    length_k_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

          if (control = "01") then
            if (i = 0) then
              tensor_output(i, j, k) := ZERO_DATA;
            else
              scalar_operation_int := function_scalar_float_adder (
                                                                   operation => '1',

                                                                   scalar_a_input => tensor_input(i, j, k),
                                                                   scalar_b_input => tensor_input(i - 1, j, k)
                                                                 );

              tensor_output(i, j, k) := function_scalar_float_divider (
                                                                       scalar_a_input => scalar_operation_int,
                                                                       scalar_b_input => length_i_in
                                                                     );
            end if;
          elsif (control = "10") then
            if (j = 0) then
              tensor_output(i, j, k) := ZERO_DATA;
            else
              scalar_operation_int := function_scalar_float_adder (
                                                                   operation => '1',

                                                                   scalar_a_input => tensor_input(i, j, k),
                                                                   scalar_b_input => tensor_input(i, j - 1, k)
                                                                 );

              tensor_output(i, j, k) := function_scalar_float_divider (
                                                                       scalar_a_input => scalar_operation_int,
                                                                       scalar_b_input => length_j_in
                                                                     );
            end if;
          elsif (control = "11") then
            if (k = 0) then
              tensor_output(i, j, k) := ZERO_DATA;
            else
              scalar_operation_int := function_scalar_float_adder (
                                                                   operation => '1',

                                                                   scalar_a_input => tensor_input(i, j, k),
                                                                   scalar_b_input => tensor_input(i, j, k - 1)
                                                                 );

              tensor_output(i, j, k) := function_scalar_float_divider (
                                                                       scalar_a_input => scalar_operation_int,
                                                                       scalar_b_input => length_k_in
                                                                     );
            end if;
          end if;

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_differentiation;

  -- Evaluate the tensor integration operation.

  function function_tensor_integration (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

          tensor_output(i, j, k) := ZERO_DATA;

          scalar_operation_int := function_scalar_float_multiplier (
                                                                    scalar_a_input => tensor_input(i, j, k),
                                                                    scalar_b_input => length_in
                                                                  );

          tensor_output(i, j, k) := function_scalar_float_adder (
                                                                 operation => '0',

                                                                 scalar_a_input => scalar_operation_int,
                                                                 scalar_b_input => tensor_output(i, j, k)
                                                               );

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_integration;

  -- Evaluate the tensor softmax operation.

  function function_tensor_softmax (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_k_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Tensor operand.
    tensor_input : tensor_buffer
  ) return tensor_buffer is

    -- Buffer the tensor results.
    variable tensor_output : tensor_buffer;
    variable row           : vector_buffer;

  begin

    -- Normalize each slice along the last axis.
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

          row(k) := tensor_input(i, j, k);

        end loop;

        row := function_vector_softmax(size_k_in, row);

        for k in 0 to to_integer(unsigned(size_k_in)) - 1 loop

          tensor_output(i, j, k) := row(k);

        end loop;

      end loop;

    end loop;

    return tensor_output;

  end function function_tensor_softmax;

  -- MATH - SERIES

  -- SCALAR

  -- Evaluate the scalar cosh operation.

  function function_scalar_cosh (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(cosh(to_real(to_float(scalar_input, float64'high, -float64'low))), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_cosh;

  -- Evaluate the scalar exponentiator operation.

  function function_scalar_exponentiator (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(exp(to_real(to_float(scalar_input, float64'high, -float64'low))), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_exponentiator;

  -- Evaluate the scalar sqrt operation.

  function function_scalar_sqrt (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(sqrt(to_real(to_float(scalar_input, float64'high, -float64'low))), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_sqrt;

  -- Evaluate the scalar power operation.

  function function_scalar_power (
    -- Scalar operands.
    scalar_a_input : std_logic_vector(DATA_SIZE - 1 downto 0);
    scalar_b_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(to_real(to_float(scalar_a_input, float64'high, -float64'low)) ** to_real(to_float(scalar_b_input, float64'high, -float64'low)), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_power;

  -- Evaluate the scalar logarithm operation.

  function function_scalar_logarithm (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(log(to_real(to_float(scalar_input, float64'high, -float64'low))), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_logarithm;

  -- Evaluate the scalar sinh operation.

  function function_scalar_sinh (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(sinh(to_real(to_float(scalar_input, float64'high, -float64'low))), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_sinh;

  -- Evaluate the scalar tanh operation.

  function function_scalar_tanh (
    -- Scalar operand.
    scalar_input : std_logic_vector(DATA_SIZE - 1 downto 0)

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := to_slv(to_float(tanh(to_real(to_float(scalar_input, float64'high, -float64'low))), float64'high, -float64'low));

    return scalar_output;

  end function function_scalar_tanh;

  -- VECTOR

  -- Evaluate the vector cosh operation.

  function function_vector_cosh (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(cosh(to_real(to_float(vector_input(i), float64'high, -float64'low))), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_cosh;

  -- Evaluate the vector exponentiator operation.

  function function_vector_exponentiator (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(exp(to_real(to_float(vector_input(i), float64'high, -float64'low))), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_exponentiator;

  -- Evaluate the vector sqrt operation.

  function function_vector_sqrt (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(sqrt(to_real(to_float(vector_input(i), float64'high, -float64'low))), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_sqrt;

  -- Evaluate the vector power operation.

  function function_vector_power (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operands.
    vector_a_input : vector_buffer;
    vector_b_input : vector_buffer

  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(to_real(to_float(vector_a_input(i), float64'high, -float64'low)) ** to_real(to_float(vector_b_input(i), float64'high, -float64'low)), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_power;

  -- Evaluate the vector logarithm operation.

  function function_vector_logarithm (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(log(to_real(to_float(vector_input(i), float64'high, -float64'low))), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_logarithm;

  -- Evaluate the vector sinh operation.

  function function_vector_sinh (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(sinh(to_real(to_float(vector_input(i), float64'high, -float64'low))), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_sinh;

  -- Evaluate the vector tanh operation.

  function function_vector_tanh (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : vector_buffer
  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := to_slv(to_float(tanh(to_real(to_float(vector_input(i), float64'high, -float64'low))), float64'high, -float64'low));

    end loop;

    return vector_output;

  end function function_vector_tanh;

  -- MATRIX

  -- Evaluate the matrix cosh operation.

  function function_matrix_cosh (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(cosh(to_real(to_float(matrix_input(i, j), float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_cosh;

  -- Evaluate the matrix exponentiator operation.

  function function_matrix_exponentiator (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(exp(to_real(to_float(matrix_input(i, j), float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_exponentiator;

  -- Evaluate the matrix sqrt operation.

  function function_matrix_sqrt (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(sqrt(to_real(to_float(matrix_input(i, j), float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_sqrt;

  -- Evaluate the matrix power operation.

  function function_matrix_power (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_a_input : matrix_buffer;
    matrix_b_input : matrix_buffer

  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(to_real(to_float(matrix_a_input(i, j), float64'high, -float64'low)) ** to_real(to_float(matrix_b_input(i, j), float64'high, -float64'low)), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_power;

  -- Evaluate the matrix logarithm operation.

  function function_matrix_logarithm (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(log(to_real(to_float(matrix_input(i, j), float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_logarithm;

  -- Evaluate the matrix sinh operation.

  function function_matrix_sinh (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(sinh(to_real(to_float(matrix_input(i, j), float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_sinh;

  -- Evaluate the matrix tanh operation.

  function function_matrix_tanh (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : matrix_buffer
  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := to_slv(to_float(tanh(to_real(to_float(matrix_input(i, j), float64'high, -float64'low))), float64'high, -float64'low));

      end loop;

    end loop;

    return matrix_output;

  end function function_matrix_tanh;

  -- MATH - STATITICS

  -- SCALAR

  -- Evaluate the scalar mean operation.

  function function_model_scalar_mean (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Scalar operand.
    scalar_input : vector_buffer

  ) return std_logic_vector is

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := ZERO_DATA;

    for m in 0 to to_integer(unsigned(length_in)) - 1 loop

      scalar_output := function_scalar_float_adder (
                                                    operation => '0',

                                                    scalar_a_input => scalar_output,
                                                    scalar_b_input => scalar_input(m)
                                                  );

    end loop;

    scalar_output := function_scalar_float_divider (
                                                    scalar_a_input => scalar_output,
                                                    scalar_b_input => length_in
                                                  );

    return scalar_output;

  end function function_model_scalar_mean;

  -- Evaluate the scalar deviation operation.

  function function_model_scalar_deviation (
    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Scalar operands.
    scalar_input : vector_buffer;
    scalar_mean  : std_logic_vector

  ) return std_logic_vector is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the scalar results.
    variable scalar_output : std_logic_vector(DATA_SIZE - 1 downto 0);

  begin

    -- Data Inputs
    scalar_output := ZERO_DATA;

    for m in 0 to to_integer(unsigned(length_in)) - 1 loop

      scalar_output := function_scalar_float_adder (
                                                    operation => '0',

                                                    scalar_a_input => scalar_output,
                                                    scalar_b_input => scalar_input(m)
                                                  );

      scalar_operation_int := function_scalar_power (
                                                     scalar_a_input => scalar_mean,
                                                     scalar_b_input => TWO_DATA
                                                   );

      scalar_output := function_scalar_float_adder (
                                                    operation => '1',

                                                    scalar_a_input => scalar_output,
                                                    scalar_b_input => scalar_operation_int
                                                  );

    end loop;

    scalar_output := function_scalar_float_divider (
                                                    scalar_a_input => scalar_output,
                                                    scalar_b_input => length_in
                                                  );

    scalar_output := function_scalar_sqrt (
                                           scalar_input => scalar_output
                                         );

    return scalar_output;

  end function function_model_scalar_deviation;

  -- VECTOR

  -- Evaluate the vector mean operation.

  function function_model_vector_mean (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operand.
    vector_input : matrix_buffer

  ) return vector_buffer is

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    vector_output := (others => ZERO_DATA);

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      for m in 0 to to_integer(unsigned(length_in)) - 1 loop

        vector_output(i) := function_scalar_float_adder (
                                                         operation => '0',

                                                         scalar_a_input => vector_output(i),
                                                         scalar_b_input => vector_input(i, m)
                                                       );

      end loop;

    end loop;

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := function_scalar_float_divider (
                                                         scalar_a_input => vector_output(i),
                                                         scalar_b_input => length_in
                                                       );

    end loop;

    return vector_output;

  end function function_model_vector_mean;

  -- Evaluate the vector deviation operation.

  function function_model_vector_deviation (
    -- Active bounds for the operand loops.
    size_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Vector operands.
    vector_input : matrix_buffer;
    vector_mean  : vector_buffer

  ) return vector_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the vector results.
    variable vector_output : vector_buffer;

  begin

    -- Data Inputs
    vector_output := (others => ZERO_DATA);

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      for m in 0 to to_integer(unsigned(length_in)) - 1 loop

        vector_output(i) := function_scalar_float_adder (
                                                         operation => '0',

                                                         scalar_a_input => vector_output(i),
                                                         scalar_b_input => vector_input(i, m)
                                                       );

        scalar_operation_int := function_scalar_power (
                                                       scalar_a_input => vector_mean(i),
                                                       scalar_b_input => TWO_DATA
                                                     );

        vector_output(i) := function_scalar_float_adder (
                                                         operation => '1',

                                                         scalar_a_input => vector_output(i),
                                                         scalar_b_input => scalar_operation_int
                                                       );

      end loop;

    end loop;

    for i in 0 to to_integer(unsigned(size_in)) - 1 loop

      vector_output(i) := function_scalar_float_divider (
                                                         scalar_a_input => vector_output(i),
                                                         scalar_b_input => length_in
                                                       );

    end loop;

    vector_output := function_vector_sqrt (
                                           size_in => size_in,

                                           vector_input => vector_output
                                         );

    return vector_output;

  end function function_model_vector_deviation;

  -- MATRIX

  -- Evaluate the matrix mean operation.

  function function_model_matrix_mean (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operand.
    matrix_input : tensor_buffer

  ) return matrix_buffer is

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    matrix_output := (others => (others => ZERO_DATA));

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for m in 0 to to_integer(unsigned(length_in)) - 1 loop

          matrix_output(i, j) := function_scalar_float_adder (
                                                              operation => '0',

                                                              scalar_a_input => matrix_output(i, j),
                                                              scalar_b_input => matrix_input(i, j, m)
                                                            );

        end loop;

      end loop;

    end loop;

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := function_scalar_float_divider (

                                                              scalar_a_input => matrix_output(i, j),
                                                              scalar_b_input => length_in
                                                            );

      end loop;

    end loop;

    return matrix_output;

  end function function_model_matrix_mean;

  -- Evaluate the matrix deviation operation.

  function function_model_matrix_deviation (
    -- Active bounds for the operand loops.
    size_i_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);
    size_j_in : std_logic_vector(CONTROL_SIZE - 1 downto 0);

    -- Active bounds for the operand loops.
    length_in : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Matrix operands.
    matrix_input : tensor_buffer;
    matrix_mean  : matrix_buffer
  ) return matrix_buffer is

    -- Intermediate scalar arithmetic result.
    variable scalar_operation_int : std_logic_vector(DATA_SIZE - 1 downto 0);

    -- Buffer the matrix results.
    variable matrix_output : matrix_buffer;

  begin

    -- Data Inputs
    matrix_output := (others => (others => ZERO_DATA));

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        for m in 0 to to_integer(unsigned(length_in)) - 1 loop

          matrix_output(i, j) := function_scalar_float_adder (
                                                              operation => '0',

                                                              scalar_a_input => matrix_output(i, j),
                                                              scalar_b_input => matrix_input(i, j, m)
                                                            );

          scalar_operation_int := function_scalar_power (
                                                         scalar_a_input => matrix_mean(i, j),
                                                         scalar_b_input => TWO_DATA
                                                       );

          matrix_output(i, j) := function_scalar_float_adder (
                                                              operation => '1',

                                                              scalar_a_input => matrix_output(i, j),
                                                              scalar_b_input => scalar_operation_int
                                                            );

        end loop;

      end loop;

    end loop;

    for i in 0 to to_integer(unsigned(size_i_in)) - 1 loop

      for j in 0 to to_integer(unsigned(size_j_in)) - 1 loop

        matrix_output(i, j) := function_scalar_float_divider (

                                                              scalar_a_input => matrix_output(i, j),
                                                              scalar_b_input => length_in
                                                            );

      end loop;

    end loop;

    matrix_output := function_matrix_sqrt (
                                           size_i_in => size_i_in,
                                           size_j_in => size_j_in,

                                           matrix_input => matrix_output
                                         );

    return matrix_output;

  end function function_model_matrix_deviation;

end package body model_math_vhdl_pkg;
