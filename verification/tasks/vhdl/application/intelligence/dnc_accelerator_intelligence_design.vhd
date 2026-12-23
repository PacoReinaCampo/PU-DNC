library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.dnc_accelerator_vectors_pkg.all;

-- Share dnc accelerator intelligence data stimulus declarations with the test driver.
package dnc_accelerator_intelligence_data_pkg is

  -- Three memory slots, two read heads and one output. A = X, B = bias.
  -- OP clears recurrent state before START. Replaying a prefix checks reset.
  -- Expected Y = H + R[0] - R[1]/2, rounded after each binary64 operation.
  -- The hidden preactivation is X + B + Hprev/2 + K*R + V*XI + D*RHO.
  constant TOLERANCE   : natural        := 0;
  constant FNN_VECTORS : vector_array_t := ((('1', x"3FE0000000000000", x"BFE0000000000000"), (x"3FE0000000000000", '0')), (('0', x"3FE0000000000000", x"BFE0000000000000"), (x"3FEFBEEEC7FAC2D4", '0')), (('0', x"BFE0000000000000", x"3FF0000000000000"), (x"3FEFF7A7FA557C63", '0')), (('0', x"BFF0000000000000", x"BFD0000000000000"), (x"3FEFD5BD62237951", '0')), (('0', x"3FF8000000000000", x"3FD0000000000000"), (x"3FEFDC7BE74A44B1", '0')), (('1', x"3FE0000000000000", x"BFE0000000000000"), (x"3FE0000000000000", '0')), (('0', x"3FE0000000000000", x"BFE0000000000000"), (x"3FEFBEEEC7FAC2D4", '0')), (('1', x"BFF0000000000000", x"3FF0000000000000"), (x"3FE0000000000000", '0')), (('0', x"0000000000000000", x"0000000000000000"), (x"3FEFBEEEC7FAC2D4", '0')), (('0', x"3FE0000000000000", x"3FE0000000000000"), (x"3FEFF8322064CDE4", '0')), (('0', x"4000000000000000", x"0000000000000000"), (x"3FF1BCD290812F96", '0')), (('0', x"4000000000000000", x"0000000000000000"), (x"3FF1BCD290812F96", '0')), (('0', x"0000000000000000", x"0000000000000000"), (x"3FE0000000000000", '0')));

  -- Shared gates. The first five frames retain C, then restart and replay.
  constant LSTM_VECTORS : vector_array_t := ((('1', x"3FF8000000000000", x"BFE0000000000000"), (x"3FD7A7A167902C02", '0')), (('0', x"3FE0000000000000", x"BFE0000000000000"), (x"3FEBD571B28DE8A1", '0')), (('0', x"BFE0000000000000", x"3FF0000000000000"), (x"3FEFAF0FBC411148", '0')), (('0', x"BFF0000000000000", x"BFD0000000000000"), (x"3FEFDA6BF622F78D", '0')), (('0', x"3FF8000000000000", x"3FD0000000000000"), (x"3FEFE1BCDA495CD7", '0')), (('1', x"3FF8000000000000", x"BFE0000000000000"), (x"3FD7A7A167902C02", '0')), (('0', x"3FE0000000000000", x"BFE0000000000000"), (x"3FEBD571B28DE8A1", '0')), (('1', x"BFF0000000000000", x"3FF0000000000000"), (x"0000000000000000", '0')), (('0', x"0000000000000000", x"0000000000000000"), (x"0000000000000000", '0')), (('0', x"3FE0000000000000", x"3FE0000000000000"), (x"3FD7A7A167902C02", '0')), (('0', x"4000000000000000", x"0000000000000000"), (x"3FD37B41341F4760", '0')), (('0', x"4000000000000000", x"0000000000000000"), (x"3FDD344B3A803986", '0')), (('0', x"0000000000000000", x"0000000000000000"), (x"0000000000000000", '0')));

  -- Return the ordered requests and expected responses.

  function test_vectors (
    -- Controller configuration for the vector set.
    use_lstm : boolean
  ) return vector_array_t;

end package dnc_accelerator_intelligence_data_pkg;

-- Implement the shared routines declared by the package.

package body dnc_accelerator_intelligence_data_pkg is

  -- Return the ordered requests and expected responses.

  function test_vectors (
    -- Controller configuration for the vector set.
    use_lstm : boolean
  ) return vector_array_t is
  begin

    if use_lstm then return LSTM_VECTORS; end if;

    return FNN_VECTORS;

  end function;

end package body dnc_accelerator_intelligence_data_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Stream the controller inputs and capture its output for comparison with the expected vector.

entity dnc_accelerator_intelligence_design is
  generic (
    -- Select the controller variant for this test.
    USE_LSTM : boolean := false
  );
  port (
    -- Clock the fixture and synchronize request and response sampling.
    clk    : in    std_logic;
    rst_n  : in    std_logic;
    start  : in    std_logic;
    op     : in    std_logic;
    a      : in    std_logic_vector(63 downto 0);
    b      : in    std_logic_vector(63 downto 0);
    ready  : out   std_logic;
    result : out   std_logic_vector(63 downto 0);
    flag   : out   std_logic
  );
end entity dnc_accelerator_intelligence_design;

-- Adapt the test interface to the selected implementation.

architecture sim of dnc_accelerator_intelligence_design is

  -- Bit pattern of one operand or result.

  subtype word_t is std_logic_vector(63 downto 0);

  -- Ordered words supplied to the input streams.

  type samples_t is array(natural range <>) of word_t;

  -- Packed input weights in stream order.
  constant WEIGHTS : samples_t := (x"3FE0000000000000", x"BFF0000000000000", x"3FE0000000000000", x"3FD0000000000000", x"3FE0000000000000", x"0000000000000000", x"0000000000000000");
  constant V       : samples_t := (x"3FE0000000000000", x"BFE0000000000000", x"3FF0000000000000", x"3FF0000000000000", x"BFF0000000000000", x"3FD0000000000000", x"0000000000000000");
  constant D       : samples_t := (x"3FD0000000000000", x"BFD0000000000000", x"3FE0000000000000", x"BFD0000000000000", x"3FF0000000000000", x"BFF0000000000000", x"BFE0000000000000", x"3FE0000000000000", x"3FD0000000000000", x"3FE0000000000000", x"BFD0000000000000", x"3FF0000000000000", x"0000000000000000");

  -- Control the operation and capture the returned samples.
  signal launch       : std_logic;
  signal core_reset_n : std_logic;
  signal valid        : std_logic;
  signal complete     : std_logic;
  signal y            : word_t;
  signal k            : word_t;
  signal p            : word_t;
  signal v_sample     : word_t;
  signal d_sample     : word_t;
  signal request      : std_logic_vector(8 downto 0);
  signal pending      : std_logic_vector(8 downto 0);
  signal send_word    : std_logic_vector(8 downto 0);

  -- A=2 selects two frames with X=[1,2,-1], L=2, R=1 and Q=[1,1].
  -- Stream W by (x,l) to obtain [1,-0.5]. Only C can carry state here.
  -- Return to L=1 without reset to check dimension-triggered invalidation.
  signal wide     : boolean;
  signal size_x   : std_logic_vector(3 downto 0);
  signal size_l   : std_logic_vector(3 downto 0);
  signal size_r   : std_logic_vector(3 downto 0);
  signal weight   : word_t;
  signal x_sample : word_t;
  signal u        : word_t;

  -- Track the current beat and the positions in each input stream.
  signal beat : natural := 0;
  signal vi   : natural := 0;
  signal di   : natural := 0;
  signal ki   : natural := 0;
  signal pi   : natural := 0;
  signal wi   : natural := 0;
  signal xi   : natural := 0;

begin

  core_reset_n <= rst_n and not (start and op);
  wide         <= a = x"4000000000000000";
  size_x       <= x"3" when wide else x"1";
  size_l       <= x"2" when wide else x"1";
  size_r       <= x"1" when wide else x"2";
  weight       <= WEIGHTS(wi) when wide else x"3FF0000000000000";
  x_sample     <= a when not wide or xi = 1 else
                  x"3FF0000000000000" when xi = 0 else x"BFF0000000000000";
  u            <= (others => '0') when wide else x"3FE0000000000000";
  v_sample     <= (others => '0') when wide or vi >= V'length else V(vi);
  d_sample     <= (others => '0') when wide else D(di);
  k            <= (others => '0') when wide else x"3FD0000000000000" when ki = 0 else x"BFE0000000000000";
  p            <= (others => '0') when wide else x"3FF0000000000000" when pi = 0 else x"BFE0000000000000";
  -- Stall V and D on alternating cycles. Retain requests until accepted.
  send_word <= (request or pending) and "111101111" when beat mod 2 = 1 else
               (request or pending) and "111110111";

  flag   <= '0';
  result <= y;
  ready  <= complete;

  -- Feed the input streams and track the accepted samples.
  p_stream_inputs : process (clk)
  begin

    if rising_edge(clk) then
      launch <= rst_n and start;
      if rst_n = '0' or start = '1' then
        beat    <= 0;
        wi      <= 0;
        xi      <= 0;
        vi      <= 0;
        di      <= 0;
        ki      <= 0;
        pi      <= 0;
        pending <= (others => '0');
      else
        beat    <= beat + 1;
        pending <= (pending or request) and not send_word;
        if send_word(0) = '1' then wi <= wi + 1; end if;
        if send_word(6) = '1' then xi <= xi + 1; end if;
        if send_word(1) = '1' then ki <= ki + 1; end if;
        if send_word(3) = '1' then vi <= vi + 1; end if;
        if send_word(4) = '1' then di <= di + 1; end if;
        if send_word(7) = '1' then pi <= pi + 1; end if;
        -- Check for invalid or repeated DNC input request.
        a_invalid_or_repeated_dnc_input_request : assert not is_x(request) and (request and pending) = "000000000"
          report "Invalid or repeated DNC input request" severity failure;
        -- Check for invalid DNC output or stream length.
        a_invalid_dnc_output_or_stream_length : assert valid = complete and (complete = '0' or
          (di = 12 and ki = 2 and pending = "000000000" and
           ((wide and wi = 6 and xi = 3 and vi = 12 and pi = 1) or
            (not wide and wi = 1 and xi = 1 and vi = 6 and pi = 2))))
          report "Invalid DNC output or stream length" severity failure;
      end if;
    end if;

  end process p_stream_inputs;

  -- Connect the selected device to the test driver.
  u_dut : entity work.accelerator_top
    generic map (USE_LSTM => USE_LSTM)
    port map (
      clk            => clk,
      RST            => core_reset_n,
      start          => launch,
      ready          => complete,
      W_IN_X_ENABLE  => send_word(0),
      W_IN_L_ENABLE  => send_word(0),
      W_OUT_X_ENABLE => open,
      W_OUT_L_ENABLE => request(0),
      K_IN_I_ENABLE  => send_word(1),
      K_IN_L_ENABLE  => send_word(1),
      K_IN_K_ENABLE  => send_word(1),
      K_OUT_I_ENABLE => open,
      K_OUT_L_ENABLE => open,
      K_OUT_K_ENABLE => request(1),
      U_IN_L_ENABLE  => send_word(2),
      U_IN_P_ENABLE  => send_word(2),
      U_OUT_L_ENABLE => open,
      U_OUT_P_ENABLE => request(2),
      V_IN_L_ENABLE  => send_word(3),
      V_IN_S_ENABLE  => send_word(3),
      V_OUT_L_ENABLE => open,
      V_OUT_S_ENABLE => request(3),
      D_IN_I_ENABLE  => send_word(4),
      D_IN_L_ENABLE  => send_word(4),
      D_IN_M_ENABLE  => send_word(4),
      D_OUT_I_ENABLE => open,
      D_OUT_L_ENABLE => open,
      D_OUT_M_ENABLE => request(4),
      B_IN_ENABLE    => send_word(5),
      B_OUT_ENABLE   => request(5),
      X_IN_ENABLE    => send_word(6),
      X_OUT_ENABLE   => request(6),
      P_IN_I_ENABLE  => send_word(7),
      P_IN_Y_ENABLE  => send_word(7),
      P_IN_K_ENABLE  => send_word(7),
      P_OUT_I_ENABLE => open,
      P_OUT_Y_ENABLE => open,
      P_OUT_K_ENABLE => request(7),
      Q_IN_Y_ENABLE  => send_word(8),
      Q_IN_L_ENABLE  => send_word(8),
      Q_OUT_Y_ENABLE => open,
      Q_OUT_L_ENABLE => request(8),
      Y_OUT_ENABLE   => valid,
      SIZE_X_IN      => size_x,
      SIZE_Y_IN      => x"1",
      SIZE_N_IN      => x"3",
      SIZE_W_IN      => x"1",
      SIZE_L_IN      => size_l,
      SIZE_R_IN      => size_r,
      W_IN           => weight,
      K_IN           => k,
      U_IN           => u,
      V_IN           => v_sample,
      D_IN           => d_sample,
      B_IN           => b,
      X_IN           => x_sample,
      P_IN           => p,
      Q_IN           => x"3FF0000000000000",
      Y_OUT          => y
    );

end architecture sim;
