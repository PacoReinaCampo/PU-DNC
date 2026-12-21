library ieee;
use ieee.std_logic_1164.all;

-- One bus request must retire exactly once before the next request.
entity dnc_accelerator_pu_osvvm_monitor is
  port (clk, rst_n, start, ready : in std_logic);
end entity;

architecture sim of dnc_accelerator_pu_osvvm_monitor is
begin
  process(clk)
    variable pending : boolean := false;
  begin
    if rising_edge(clk) then
      if rst_n = '0' then
        pending := false;
      elsif start = '1' then
        assert not pending report "Overlapping bus request" severity failure;
        pending := true;
      elsif ready = '1' then
        assert pending report "Unexpected bus response" severity failure;
        pending := false;
      end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
library osvvm;
use osvvm.TranscriptPkg.all;

-- Check the transaction count and every legal write/error pair even on
-- simulators that cannot elaborate the protected types in CoveragePkg.
entity dnc_accelerator_pu_coverage is
  generic (bus_name : string; count : positive; native_bins : boolean);
  port (clk, ready, op, flag : in std_logic; complete : out boolean);
end entity;

architecture sim of dnc_accelerator_pu_coverage is
  component dnc_accelerator_bus_bins is
    generic (bus_name : string; count : positive; has_flag : boolean);
    port (clk, ready, op, flag : in std_logic; complete : out boolean);
  end component;
  signal bins_complete, cross_complete : boolean := false;
begin
  native : if native_bins generate
    bins : dnc_accelerator_bus_bins
      generic map (bus_name, count, bus_name /= "bb")
      port map (clk, ready, op, flag, bins_complete);
  end generate;

  sample : process
    variable seen : std_logic_vector(3 downto 0) := "0000";
  begin
    for i in 0 to count - 1 loop
      wait until falling_edge(clk) and ready = '1';
      assert not is_x(op) and not is_x(flag) report "Unknown coverage sample" severity failure;
      seen(2 * boolean'pos(op = '1') + boolean'pos(flag = '1')) := '1';
    end loop;
    if bus_name = "bb" then
      cross_complete <= seen = "0101";
    else
      cross_complete <= seen = "1111";
    end if;
    wait for 0 ns;
    assert cross_complete report "Incomplete " & bus_name & " write/error cross" severity failure;
    Print(bus_name & " write/error coverage complete, transactions =" & integer'image(count));
    wait;
  end process;
  complete <= cross_complete and (not native_bins or bins_complete);
end architecture;
