library ieee;
  use ieee.std_logic_1164.all;

-- One bus request must retire exactly once before the next request.

entity dnc_accelerator_mpsoc_types_monitor is
  port (
    -- Clock the fixture and synchronize request and response sampling.
    clk   : in    std_logic;
    rst_n : in    std_logic;
    start : in    std_logic;
    ready : in    std_logic
  );
end entity dnc_accelerator_mpsoc_types_monitor;

-- Track request and response events at the clock boundary.

architecture sim of dnc_accelerator_mpsoc_types_monitor is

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
