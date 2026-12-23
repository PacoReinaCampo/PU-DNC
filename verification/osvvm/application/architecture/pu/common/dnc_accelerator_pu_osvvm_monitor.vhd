library ieee;
  use ieee.std_logic_1164.all;

-- One bus request must retire exactly once before the next request.

entity dnc_accelerator_pu_osvvm_monitor is
  port (
    -- Clock the fixture and synchronize request and response sampling.
    clk   : in    std_logic;
    rst_n : in    std_logic;
    start : in    std_logic;
    ready : in    std_logic
  );
end entity dnc_accelerator_pu_osvvm_monitor;

-- Track request and response events at the clock boundary.

architecture sim of dnc_accelerator_pu_osvvm_monitor is

begin

  -- Check that each completion corresponds to one outstanding request.
  p_request_monitor : process (clk)

    -- Remember whether a request is awaiting completion.
    variable pending : boolean := false;

  begin

    if rising_edge(clk) then
      if rst_n = '0' then
        pending := false;
      elsif start = '1' then
        -- Allow only one outstanding bus request.
        a_overlapping_bus_request : assert not pending report "Overlapping bus request" severity failure;
        pending := true;
      elsif ready = '1' then
        -- Require a matching request for every response.
        a_unexpected_bus_response : assert pending report "Unexpected bus response" severity failure;
        pending := false;
      end if;
    end if;

  end process p_request_monitor;

end architecture sim;

library ieee;
  use ieee.std_logic_1164.all;

library osvvm;
  use osvvm.TranscriptPkg.all;

-- Check the transaction count and every legal write/error pair even on
-- simulators that cannot elaborate the protected types in CoveragePkg.

entity dnc_accelerator_pu_coverage is
  generic (
    -- Identify the interface in test diagnostics.
    BUS_NAME    : string;
    COUNT       : positive;
    NATIVE_BINS : boolean
  );
  port (
    -- Clock the fixture and synchronize request and response sampling.
    clk      : in    std_logic;
    ready    : in    std_logic;
    op       : in    std_logic;
    flag     : in    std_logic;
    complete : out   boolean
  );
end entity dnc_accelerator_pu_coverage;

-- Track request and response events at the clock boundary.

architecture sim of dnc_accelerator_pu_coverage is

  component dnc_accelerator_bus_bins is
    generic (
      -- Identify the interface in test diagnostics.
      BUS_NAME : string;
      COUNT    : positive;
      HAS_FLAG : boolean
    );
    port (
      -- Clock the fixture and synchronize request and response sampling.
      clk      : in    std_logic;
      ready    : in    std_logic;
      op       : in    std_logic;
      flag     : in    std_logic;
      complete : out   boolean
    );
  end component;

  -- Values used by the bins complete test path.
  signal bins_complete  : boolean := false;
  signal cross_complete : boolean := false;

begin

  -- Elaborate the native coverage collector when enabled.

  gen_native : if NATIVE_BINS generate

    -- Collect coverage in the selected bins.
    u_bins : dnc_accelerator_bus_bins
      generic map (BUS_NAME, COUNT, BUS_NAME /= "bb")
      port map (clk, ready, op, flag, bins_complete);

  end generate gen_native;

  -- Accumulate coverage when a result becomes available.
  p_sample_coverage : process

    -- Track samples already observed by the monitor.
    variable seen : std_logic_vector(3 downto 0) := "0000";

  begin

    for i in 0 to COUNT - 1 loop

      wait until falling_edge(clk) and ready = '1';
      -- Exclude undefined samples from coverage collection.
      a_unknown_coverage_sample : assert not is_x(op) and not is_x(flag) report "Unknown coverage sample" severity failure;
      seen(2 * boolean'pos(op = '1') + boolean'pos(flag = '1')) := '1';

    end loop;

    if BUS_NAME = "bb" then
      cross_complete <= seen = "0101";
    else
      cross_complete <= seen = "1111";
    end if;

    wait for 0 ns;
    -- Check for incomplete.
    a_incomplete : assert cross_complete report "Incomplete " & BUS_NAME & " write/error cross" severity failure;
    Print(BUS_NAME & " write/error coverage complete, transactions =" & integer'image(COUNT));
    wait;

  end process p_sample_coverage;

  complete <= cross_complete and (not NATIVE_BINS or bins_complete);

end architecture sim;
