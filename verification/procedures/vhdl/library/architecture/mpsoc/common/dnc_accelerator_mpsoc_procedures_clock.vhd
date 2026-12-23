library ieee;
  use ieee.std_logic_1164.all;

-- Supply clock transitions until the driver signals completion.

entity dnc_accelerator_mpsoc_procedures_clock is
  port (
    -- Stop generating clock edges once the last check completes.
    finished : in    boolean;
    clk      : out   std_logic := '0'
  );
end entity dnc_accelerator_mpsoc_procedures_clock;

-- Generate the clock until the test signals completion.

architecture sim of dnc_accelerator_mpsoc_procedures_clock is

begin

  clk <= not clk after 5 ns when not finished else '0';

  -- Bound the test duration to catch a stalled transaction.
  p_watchdog : process (clk)
  begin

    -- Fail if the bus test exceeds its time budget.
    a_architecture_test_timed_out : assert finished or now <= 5 ms report "Architecture test timed out" severity failure;

  end process p_watchdog;

end architecture sim;
