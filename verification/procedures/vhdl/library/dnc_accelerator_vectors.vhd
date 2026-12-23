library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Shared transactions for the procedures, types and OSVVM suites.
package dnc_accelerator_vectors_pkg is

  -- Bit pattern of one operand or result.

  subtype word_t is std_logic_vector(63 downto 0);

  -- Operation selector and input words for a transaction.

  type request_t is record
    -- Operation code and both operands.
    op : std_logic;
    a  : word_t;
    b  : word_t;
  end record;

  -- Returned word and its associated status flag.

  type sample_t is record
    -- Captured value and status bit.
    result : word_t;
    flag   : std_logic;
  end record;

  -- Pair each stimulus with its expected sample.

  type vector_t is record
    -- Stimulus and corresponding reference sample.
    request  : request_t;
    expected : sample_t;
  end record;

  -- Store transactions in their execution order.

  type vector_array_t is array(natural range <>) of vector_t;

  -- Inactive request with both operands cleared.
  constant IDLE : request_t := ('0', (others => '0'), (others => '0'));

  -- Build the frame of register writes and expected reads.

  function dnc_steps (
    -- Select the register transfer granularity.
    halfword : boolean;
    use_lstm : boolean := false
  ) return vector_array_t;

  -- Verify that the completion pulse has ended.

  procedure retire (
    -- Clock the fixture and synchronize request and response sampling.
    signal clk   : in std_logic;
    signal ready : in std_logic
  );

  -- Check status and compare the result against the permitted tolerance.

  procedure check_sample (
    -- Test position, expected and actual samples, and accepted error bound.
    index     : natural;
    expected  : sample_t;
    actual    : sample_t;
    tolerance : natural
  );

  -- Issue one request and wait for completion with a bounded timeout.

  procedure transact (
    -- Clock the fixture and synchronize request and response sampling.
    signal clk     : in std_logic;
    signal start   : out std_logic;
    signal ready   : in std_logic;
    signal request : out request_t;
    -- Request driven during this transaction.
    constant STIMULUS : request_t
  );

end package dnc_accelerator_vectors_pkg;

-- Implement the shared routines declared by the package.

package body dnc_accelerator_vectors_pkg is

  -- One DNC frame. X=N=W=L=R=1, Y=2. Q=[1,-1].
  -- FNN uses zero bias, LSTM uses unit bias. Check both indexed projections.
  -- Initialize the nine binary64 registers before pushing W/K/U, then the rest.

  function write_reg (
    -- Register address and expected transaction outcome.
    addr : word_t;
    data : word_t;
    error : std_logic
  ) return vector_t is
  begin

    return (('1', addr, data), (x"0000000000000000", error));

  end function;

  -- Construct a read request and the corresponding reference sample.

  function read_reg (
    -- Register address and expected transaction outcome.
    addr : word_t;
    data : word_t;
    error : std_logic
  ) return vector_t is
  begin

    return (('0', addr, x"0000000000000000"), (data, error));

  end function;

  -- Build the frame of register writes and expected reads.

  function dnc_steps (
    -- Select the register transfer granularity.
    halfword : boolean;
    use_lstm : boolean := false
  ) return vector_array_t is

    -- Assemble register transactions and track their positions.
    variable steps  : vector_array_t(0 to 73);
    variable words  : natural;
    variable stride : natural;
    variable count  : natural;
    variable data   : word_t;

    -- Choose the expected word for the selected controller.

    function expected_word (
      -- Reference words for each controller variant.
      fnn : word_t;
      lstm : word_t
    ) return word_t is
    begin

      if use_lstm then return lstm; end if;

      return fnn;

    end function;

  begin

    if halfword then
      words  := 36;
      stride := 2;
      count  := 38;
    else
      words  := 18;
      stride := 4;
      count  := 33;
    end if;

    for i in 0 to words - 1 loop

      data := (others => '0');
      -- Q=[1,-1]. Use B=1 for LSTM so every result word is observable.
      if i = words - 1 or (use_lstm and (i + 1) * stride = 48) then
        if halfword then data := x"0000000000003FF0";
        else data := x"000000003FF00000"; end if;
      end if;

      steps(i) := (('1', std_logic_vector(to_unsigned(48 + i * stride, 64)), data), (x"0000000000000000", '0'));

    end loop;

    if not halfword then
      -- Reject a zero dimension and verify the engine stayed idle.
      steps(words + 0) := write_reg(x"0000000000000014", x"0000000000000000", '0');
      steps(words + 1) := write_reg(x"0000000000000008", x"0000000000000005", '1');
      steps(words + 2) := read_reg(x"000000000000000C", x"0000000000000000", '0');
      steps(words + 3) := write_reg(x"0000000000000014", x"0000000000111121", '0');
      steps(words + 4) := write_reg(x"0000000000000008", x"0000000000000005", '0');
      -- Split the pending requests and send six V and D samples.
      steps(words + 5)  := read_reg(x"000000000000001C", x"00000000000001FF", '0');
      steps(words + 6)  := write_reg(x"0000000000000018", x"0000000000000007", '0');
      steps(words + 7)  := read_reg(x"000000000000001C", x"00000000000001F8", '0');
      steps(words + 8)  := write_reg(x"0000000000000018", x"00000000000001F8", '0');
      steps(words + 9)  := read_reg(x"000000000000001C", x"0000000000000198", '0');
      steps(words + 10) := write_reg(x"0000000000000074", x"00000000BFF00000", '0');
      steps(words + 11) := write_reg(x"0000000000000018", x"0000000000000198", '0');
      steps(words + 12) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 13) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 14) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 15) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 16) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 17) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 18) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 19) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 20) := read_reg(x"000000000000001C", x"0000000000000000", '0');
      -- Bit 63 defers status sampling until IRQ. Check the last result first.
      steps(words + 21) := read_reg(x"800000000000000C", x"0000000000000005", '0');
      steps(words + 22) := read_reg(x"0000000000000024", x"0000000000000201", '0');
      steps(words + 23) := read_reg(x"0000000000000028", expected_word(x"0000000000000000", x"0000000067902C02"), '0');
      steps(words + 24) := read_reg(x"000000000000002C", expected_word(x"00000000BFE00000", x"00000000BFD7A7A1"), '0');
      -- An out-of-range index must leave the previous selection unchanged.
      steps(words + 25) := write_reg(x"0000000000000024", x"0000000000000002", '1');
      steps(words + 26) := read_reg(x"0000000000000024", x"0000000000000201", '0');
      steps(words + 27) := write_reg(x"0000000000000024", x"0000000000000000", '0');
      steps(words + 28) := read_reg(x"0000000000000024", x"0000000000000200", '0');
      steps(words + 29) := read_reg(x"0000000000000028", expected_word(x"0000000000000000", x"0000000067902C02"), '0');
      steps(words + 30) := read_reg(x"000000000000002C", expected_word(x"000000003FE00000", x"000000003FD7A7A1"), '0');
      steps(words + 31) := write_reg(x"0000000000000008", x"0000000000000008", '0');
      steps(words + 32) := read_reg(x"000000000000000C", x"0000000000000000", '0');
    else
      -- Reject a zero dimension and verify the engine stayed idle.
      steps(words + 0) := write_reg(x"0000000000000014", x"0000000000000000", '0');
      steps(words + 1) := write_reg(x"0000000000000008", x"0000000000000005", '0');
      steps(words + 2) := read_reg(x"000000000000000C", x"0000000000000000", '0');
      steps(words + 3) := write_reg(x"0000000000000014", x"0000000000001121", '0');
      steps(words + 4) := write_reg(x"0000000000000016", x"0000000000000011", '0');
      -- Split the pending requests and send six V and D samples.
      steps(words + 5)  := write_reg(x"0000000000000008", x"0000000000000005", '0');
      steps(words + 6)  := read_reg(x"000000000000001C", x"00000000000001FF", '0');
      steps(words + 7)  := write_reg(x"0000000000000018", x"0000000000000007", '0');
      steps(words + 8)  := read_reg(x"000000000000001C", x"00000000000001F8", '0');
      steps(words + 9)  := write_reg(x"0000000000000018", x"00000000000001F8", '0');
      steps(words + 10) := read_reg(x"000000000000001C", x"0000000000000198", '0');
      steps(words + 11) := write_reg(x"0000000000000076", x"000000000000BFF0", '0');
      steps(words + 12) := write_reg(x"0000000000000018", x"0000000000000198", '0');
      steps(words + 13) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 14) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 15) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 16) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 17) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 18) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 19) := read_reg(x"000000000000001C", x"0000000000000018", '0');
      steps(words + 20) := write_reg(x"0000000000000018", x"0000000000000018", '0');
      steps(words + 21) := read_reg(x"000000000000001C", x"0000000000000000", '0');
      -- Bit 63 defers status sampling until IRQ. Check the last result first.
      steps(words + 22) := read_reg(x"800000000000000C", x"0000000000000005", '0');
      steps(words + 23) := read_reg(x"0000000000000024", x"0000000000000201", '0');
      steps(words + 24) := read_reg(x"0000000000000028", expected_word(x"0000000000000000", x"0000000000002C02"), '0');
      steps(words + 25) := read_reg(x"000000000000002A", expected_word(x"0000000000000000", x"0000000000006790"), '0');
      steps(words + 26) := read_reg(x"000000000000002C", expected_word(x"0000000000000000", x"000000000000A7A1"), '0');
      steps(words + 27) := read_reg(x"000000000000002E", expected_word(x"000000000000BFE0", x"000000000000BFD7"), '0');
      -- An out-of-range index must leave the previous selection unchanged.
      steps(words + 28) := write_reg(x"0000000000000024", x"0000000000000002", '0');
      steps(words + 29) := read_reg(x"0000000000000024", x"0000000000000201", '0');
      steps(words + 30) := write_reg(x"0000000000000024", x"0000000000000000", '0');
      steps(words + 31) := read_reg(x"0000000000000024", x"0000000000000200", '0');
      steps(words + 32) := read_reg(x"0000000000000028", expected_word(x"0000000000000000", x"0000000000002C02"), '0');
      steps(words + 33) := read_reg(x"000000000000002A", expected_word(x"0000000000000000", x"0000000000006790"), '0');
      steps(words + 34) := read_reg(x"000000000000002C", expected_word(x"0000000000000000", x"000000000000A7A1"), '0');
      steps(words + 35) := read_reg(x"000000000000002E", expected_word(x"0000000000003FE0", x"0000000000003FD7"), '0');
      steps(words + 36) := write_reg(x"0000000000000008", x"0000000000000008", '0');
      steps(words + 37) := read_reg(x"000000000000000C", x"0000000000000000", '0');
    end if;

    return steps(0 to words + count - 1);

  end function;

  -- Verify that the completion pulse has ended.

  procedure retire (
    -- Clock the fixture and synchronize request and response sampling.
    signal clk   : in std_logic;
    signal ready : in std_logic
  ) is
  begin

    for cycle in 1 to 4 loop

      wait until falling_edge(clk);
      -- Check for unexpected or extended ready.
      a_unexpected_or_extended_ready : assert ready = '0' report "Unexpected or extended READY" severity failure;

    end loop;

  end procedure;

  -- Check status and compare the result against the permitted tolerance.

  procedure check_sample (
    -- Test position, expected and actual samples, and accepted error bound.
    index     : natural;
    expected  : sample_t;
    actual    : sample_t;
    tolerance : natural
  ) is

    -- Difference between observed and expected result encodings.
    variable delta : unsigned(63 downto 0);

  begin

    -- Reject unresolved bits before comparing the result.
    a_unknown_data_at_vector : assert not is_x(actual.result) report "Unknown data at vector " & integer'image(index) severity failure;

    if unsigned(actual.result) >= unsigned(expected.result) then
      delta := unsigned(actual.result) - unsigned(expected.result);
    else
      delta := unsigned(expected.result) - unsigned(actual.result);
    end if;

    -- Check the status bit and the permitted error in the result.
    a_vector : assert actual.flag = expected.flag and delta <= tolerance
      report "Vector " & integer'image(index) & " got " & to_hstring(actual.result) & "/" &
             std_logic'image(actual.flag) & ", expected " & to_hstring(expected.result) & "/" &
             std_logic'image(expected.flag) severity failure;

  end procedure;

  -- Issue one request and wait for completion with a bounded timeout.

  procedure transact (
    -- Clock the fixture and synchronize request and response sampling.
    signal clk     : in std_logic;
    signal start   : out std_logic;
    signal ready   : in std_logic;
    signal request : out request_t;
    -- Request driven during this transaction.
    constant STIMULUS : request_t
  ) is
  begin

    -- Reject a completion before issuing a request.
    a_unexpected_ready_before_start : assert ready = '0' report "Unexpected READY before START" severity failure;
    request <= STIMULUS;
    start   <= '1';
    wait until falling_edge(clk);
    start   <= '0';

    for cycle in 0 to 16384 loop

      -- Require a defined completion indication.
      a_unknown_ready : assert not is_x(ready) report "Unknown READY" severity failure;

      if ready = '1' then
        return;
      end if;

      exit when cycle = 16384;
      wait until falling_edge(clk);

    end loop;

    -- Report the operands that failed to complete in time.
    a_timeout_for : assert false report "Timeout for " & to_hstring(STIMULUS.a) & "/" & to_hstring(STIMULUS.b) severity failure;

  end procedure;

end package body dnc_accelerator_vectors_pkg;

library ieee;
  use ieee.std_logic_1164.all;

-- Wait for the interrupt before starting a marked transfer. The driver bounds the wait.

entity dnc_accelerator_launch is
  port (
    -- Clock the fixture and synchronize request and response sampling.
    clk      : in    std_logic;
    rst_n    : in    std_logic;
    start    : in    std_logic;
    wait_irq : in    std_logic;
    irq      : in    std_logic;
    launch   : out   std_logic
  );
end entity dnc_accelerator_launch;

-- Implement the DNC accelerator vectors behavior.

architecture sim of dnc_accelerator_launch is

  -- Remember whether a request is awaiting completion.
  signal pending : std_logic;

begin

  launch <= (start and not wait_irq) or ((pending or start) and irq);

  -- Check that each completion corresponds to one outstanding request.
  p_request_monitor : process (clk)
  begin

    if rising_edge(clk) then
      if rst_n = '0' or launch = '1' then
        pending <= '0';
      elsif start = '1' and wait_irq = '1' then
        pending <= '1';
      end if;
    end if;

  end process p_request_monitor;

end architecture sim;
