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

-- SISD PU register interface. Byte addresses, little-endian lanes, 32-bit words.
-- 00/04  Scalar operands A/B. 10 returns the low 16 bits of A +/- B.
-- 08     Command strobes: bit 0 start, 1 subtract, 2 select DNC, 3 acknowledge, 4 abort.
-- 0C     Status: bit 0 done (IRQ), 1 busy, 2 Y valid. Acknowledge clears done and Y valid.
-- 14     X,Y,N,W,L,R dimensions in consecutive nibbles, least significant first.
-- 18     Push one sample per selected input. 1C holds pending requests until pushed.
-- 24     Output index (bits 3:0) and number of captured words (bits 11:8).
-- 28/2C  Selected Y, low word first. Defaults to the last word received.
-- A new DNC command retains memory. Abort clears the recurrent state.
-- 30..74 W,K,U,V,D,B,X,P,Q samples, two words each. Push and request bits use this order.
-- The bus adapter checks alignment. Invalid addresses and writes to read-only words fail.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Expose the scalar and DNC command registers of one processing unit.

entity accelerator_pu is
  generic (
    -- Core enable and controller selection.
    ENABLE_ACCELERATOR_TOP : boolean := true;
    USE_LSTM               : boolean := false
  );
  port (
    -- Clock and active-low reset with byte-enabled register access.
    clk       : in    std_logic;
    rst_n     : in    std_logic;
    access_en : in    std_logic;
    wr        : in    std_logic;
    addr      : in    std_logic_vector(31 downto 0);
    wdata     : in    std_logic_vector(31 downto 0);
    strb      : in    std_logic_vector(3 downto 0);
    rdata     : out   std_logic_vector(31 downto 0);
    error     : out   std_logic;
    irq       : out   std_logic
  );
end entity accelerator_pu;

-- Implement the PU register and control logic.

architecture accelerator_pu_architecture of accelerator_pu is

  -- Register word representation.

  subtype word_t is std_logic_vector(31 downto 0);

  -- Representation of the sample array data.

  type sample_array_t is array(0 to 8) of std_logic_vector(63 downto 0);

  -- Representation of the result array data.

  type result_array_t is array(0 to 14) of std_logic_vector(63 downto 0);

  -- Operand and command registers.
  signal lhs     : word_t;
  signal rhs     : word_t;
  signal sizes   : word_t;
  signal mask    : word_t;
  signal data    : word_t;
  signal samples : sample_array_t;

  -- Result slots and readback controls.
  signal results     : result_array_t;
  signal y_index     : natural range 0 to 15;
  signal y_count     : natural range 0 to 15;
  signal sizes_valid : boolean;
  signal operand_a   : std_logic_vector(63 downto 0);
  signal operand_b   : std_logic_vector(63 downto 0);
  signal sum         : std_logic_vector(63 downto 0);
  signal y_sample    : std_logic_vector(63 downto 0);
  signal y_out       : std_logic_vector(63 downto 0);
  signal value       : std_logic_vector(15 downto 0);
  signal enables     : std_logic_vector(18 downto 0);
  signal pending     : std_logic_vector(8 downto 0);
  signal push        : std_logic_vector(8 downto 0);
  signal req         : std_logic_vector(8 downto 0);
  signal start_alu   : std_logic;
  signal start_dnc   : std_logic;
  signal running_dnc : std_logic;
  signal abort_op    : std_logic;
  signal subtract    : std_logic;
  signal busy        : std_logic;
  signal done        : std_logic;
  signal valid       : std_logic;
  signal core_rst_n  : std_logic;
  signal ready_dnc   : std_logic;
  signal ready_alu   : std_logic;
  signal y_valid     : std_logic;
  signal slot        : integer range 0 to 8;
  signal sample_sel  : boolean;

begin

  irq         <= done;
  req(0)      <= enables(0) or enables(1);
  req(1)      <= enables(2) or enables(3) or enables(4);
  req(2)      <= enables(5) or enables(6);
  req(3)      <= enables(7) or enables(8);
  req(4)      <= enables(9) or enables(10) or enables(11);
  req(5)      <= enables(12);
  req(6)      <= enables(13);
  req(7)      <= enables(14) or enables(15) or enables(16);
  req(8)      <= enables(17) or enables(18);
  core_rst_n  <= rst_n and not abort_op;
  y_sample    <= results(y_index) when y_index < y_count else (others => '0');
  sizes_valid <= sizes(3 downto 0) /= x"0" and sizes(7 downto 4) /= x"0" and
                 sizes(11 downto 8) /= x"0" and sizes(15 downto 12) /= x"0" and
                 sizes(19 downto 16) /= x"0" and sizes(23 downto 20) /= x"0";

  -- Replicate processing lanes across the register bank.

  gen_lanes : for i in 0 to 3 generate
    mask(8 * i + 7 downto 8 * i) <= (others => strb(i));
  end generate gen_lanes;

  data       <= wdata and mask;
  sample_sel <= addr(31 downto 7) = (31 downto 7 => '0') and
                unsigned(addr(6 downto 3)) >= 6 and unsigned(addr(6 downto 3)) <= 14;
  slot       <= to_integer(unsigned(addr(6 downto 3))) - 6 when
                  unsigned(addr(6 downto 3)) >= 6 and unsigned(addr(6 downto 3)) <= 14 else 0;

  -- Decode the request and drive the response fields.
  p_decode : process (all)
  begin

    error <= addr(1) or addr(0);
    rdata <= (others => '0');

    case addr is

      when x"00000000" => rdata <= lhs;

      when x"00000004" => rdata <= rhs;

      when x"00000008" =>

        error <= not wr or (data(0) and busy);

        if (not ENABLE_ACCELERATOR_TOP or not sizes_valid) and data(0) = '1' and data(2) = '1' then
          error <= '1';
        end if;

      when x"0000000C" => rdata(2 downto 0) <= valid & busy & done; error <= wr;

      when x"00000010" => rdata(15 downto 0) <= value; error <= wr;

      when x"00000014" => rdata <= sizes; error <= wr and busy;

      when x"00000018" => error <= not wr or not running_dnc or not busy;

      when x"0000001C" => rdata(8 downto 0) <= pending; error <= wr;

      when x"00000024" =>

        rdata(3 downto 0)  <= std_logic_vector(to_unsigned(y_index, 4));
        rdata(11 downto 8) <= std_logic_vector(to_unsigned(y_count, 4));

        if wr = '1' then
          error <= busy;
          if strb(0) = '1' and unsigned(data(3 downto 0)) >= y_count then error <= '1'; end if;
        end if;

      when x"00000028" => rdata <= y_sample(31 downto 0); error <= wr;

      when x"0000002C" => rdata <= y_sample(63 downto 32); error <= wr;

      when others =>

        if sample_sel then
          if addr(2) = '1' then
            rdata <= samples(slot)(63 downto 32);
          else
            rdata <= samples(slot)(31 downto 0);
          end if;
        else
          error <= '1';
        end if;

    end case;

  end process p_decode;

  -- Apply register writes and track command completion.
  p_registers : process (clk, rst_n)
  begin

    if rst_n = '0' then
      lhs         <= (others => '0');
      rhs         <= (others => '0');
      sizes       <= x"00222222";
      value       <= (others => '0');
      y_count     <= 0;
      y_index     <= 0;
      samples     <= (others => (others => '0'));
      pending     <= (others => '0');
      push        <= (others => '0');
      start_alu   <= '0';
      start_dnc   <= '0';
      running_dnc <= '0';
      abort_op    <= '0';
      subtract    <= '0';
      busy        <= '0';
      done        <= '0';
      valid       <= '0';
    elsif rising_edge(clk) then
      start_alu <= '0';
      start_dnc <= '0';
      abort_op  <= '0';
      push      <= (others => '0');

      if busy = '1' and running_dnc = '1' then
        pending <= pending or req;
        if y_valid = '1' then
          results(y_count) <= y_out;
          y_index          <= y_count;
          y_count          <= y_count + 1;
          valid            <= '1';
        end if;
      end if;
      if busy = '1' and ((running_dnc = '1' and ready_dnc = '1') or
                         (running_dnc = '0' and ready_alu = '1')) then
        if running_dnc = '0' then
          value <= sum(15 downto 0);
        end if;
        busy    <= '0';
        done    <= '1';
        pending <= (others => '0');
      end if;

      if access_en = '1' and wr = '1' and error = '0' then

        case addr is

          when x"00000000" => lhs <= (lhs and not mask) or data;

          when x"00000004" => rhs <= (rhs and not mask) or data;

          when x"00000008" =>

            if data(3) = '1' or data(4) = '1' or data(0) = '1' then
              done  <= '0';
              valid <= '0';
            end if;
            if data(4) = '1' or data(0) = '1' then
              y_count <= 0;
              y_index <= 0;
            end if;
            if data(4) = '1' then
              abort_op <= '1';
              busy     <= '0';
              pending  <= (others => '0');
            elsif data(0) = '1' then
              running_dnc <= data(2);
              start_dnc   <= data(2);
              start_alu   <= not data(2);
              subtract    <= data(1);
              busy        <= '1';
              pending     <= (others => '0');
            end if;

          when x"00000024" =>

            if strb(0) = '1' then y_index <= to_integer(unsigned(data(3 downto 0))); end if;

          when x"00000014" => sizes <= (sizes and not mask) or data;

          when x"00000018" =>

            push    <= data(8 downto 0);
            pending <= (pending or req) and not data(8 downto 0);

          when others =>

            if sample_sel then
              if addr(2) = '1' then
                samples(slot)(63 downto 32) <= (samples(slot)(63 downto 32) and not mask) or data;
              else
                samples(slot)(31 downto 0) <= (samples(slot)(31 downto 0) and not mask) or data;
              end if;
            end if;

        end case;

      end if;
    end if;

  end process p_registers;

  operand_a <= x"00000000" & lhs;
  operand_b <= x"00000000" & rhs;

  -- Connect the arithmetic execution unit.
  u_arithmetic : entity work.accelerator_scalar_integer_adder
    port map (clk => clk, rst => core_rst_n, start => start_alu, ready => ready_alu, operation => subtract,
      data_a_in   => operand_a, data_b_in => operand_b, data_out => sum, overflow_out => open);

  -- Include the DNC datapath when enabled.

  gen_dnc : if gen_enabled : ENABLE_ACCELERATOR_TOP generate

    -- Connect the DNC datapath to the local control interface.
    u_core : entity work.accelerator_top
      generic map (USE_LSTM => USE_LSTM)
      port map (
        clk            => clk,
        rst            => core_rst_n,
        start          => start_dnc,
        ready          => ready_dnc,
        w_in_l_enable  => push(0),
        w_in_x_enable  => push(0),
        w_out_l_enable => enables(0),
        w_out_x_enable => enables(1),
        k_in_i_enable  => push(1),
        k_in_l_enable  => push(1),
        k_in_k_enable  => push(1),
        k_out_i_enable => enables(2),
        k_out_l_enable => enables(3),
        k_out_k_enable => enables(4),
        u_in_l_enable  => push(2),
        u_in_p_enable  => push(2),
        u_out_l_enable => enables(5),
        u_out_p_enable => enables(6),
        v_in_l_enable  => push(3),
        v_in_s_enable  => push(3),
        v_out_l_enable => enables(7),
        v_out_s_enable => enables(8),
        d_in_i_enable  => push(4),
        d_in_l_enable  => push(4),
        d_in_m_enable  => push(4),
        d_out_i_enable => enables(9),
        d_out_l_enable => enables(10),
        d_out_m_enable => enables(11),
        b_in_enable    => push(5),
        b_out_enable   => enables(12),
        x_in_enable    => push(6),
        x_out_enable   => enables(13),
        p_in_i_enable  => push(7),
        p_in_y_enable  => push(7),
        p_in_k_enable  => push(7),
        p_out_i_enable => enables(14),
        p_out_y_enable => enables(15),
        p_out_k_enable => enables(16),
        q_in_y_enable  => push(8),
        q_in_l_enable  => push(8),
        q_out_y_enable => enables(17),
        q_out_l_enable => enables(18),
        y_out_enable   => y_valid,
        size_x_in      => sizes(3 downto 0),
        size_y_in      => sizes(7 downto 4),
        size_n_in      => sizes(11 downto 8),
        size_w_in      => sizes(15 downto 12),
        size_l_in      => sizes(19 downto 16),
        size_r_in      => sizes(23 downto 20),
        w_in           => samples(0),
        k_in           => samples(1),
        u_in           => samples(2),
        v_in           => samples(3),
        d_in           => samples(4),
        b_in           => samples(5),
        x_in           => samples(6),
        p_in           => samples(7),
        q_in           => samples(8),
        y_out          => y_out
      );

  else gen_disabled : generate
    ready_dnc <= '0';
    y_valid   <= '0';
    enables   <= (others => '0');
    y_out     <= (others => '0');
  end generate gen_dnc;

end architecture accelerator_pu_architecture;
