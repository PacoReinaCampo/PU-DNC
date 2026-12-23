library ieee;
  use ieee.std_logic_1164.all;

library osvvm;
  use osvvm.CoveragePkg.all;

-- Register a distinct coverage model for each testbench.
package dnc_accelerator_coverage_pkg is

  -- Allocate a coverage bin for each vector index.

  impure function create_coverage (
    -- Name and parameters of the coverage model.
    name : string;
    count : positive
  ) return CoverageIDType;

  -- Register the binary cross used for functional coverage.

  impure function create_cross (
    -- Name and parameters of the coverage model.
    name : string;
    has_flag : boolean := true
  ) return CoverageIDType;

  -- Record a pair of observed values in the functional cross.

  procedure sample_cross (
    -- Handle returned by the OSVVM coverage registry.
    id : CoverageIDType;
    a  : std_logic;
    b  : std_logic
  );

end package dnc_accelerator_coverage_pkg;

-- Implement the shared routines declared by the package.

package body dnc_accelerator_coverage_pkg is

  -- Allocate a coverage bin for each vector index.

  impure function create_coverage (
    -- Name and parameters of the coverage model.
    name : string;
    count : positive
  ) return CoverageIDType is

    -- Handle returned by the OSVVM coverage registry.
    variable id : CoverageIDType;

  begin

    id := NewID(name);
    AddBins(id, GenBin(0, count - 1));
    return id;

  end function;

  -- Register the binary cross used for functional coverage.

  impure function create_cross (
    -- Name and parameters of the coverage model.
    name : string;
    has_flag : boolean := true
  ) return CoverageIDType is

    -- Handle returned by the OSVVM coverage registry.
    variable id : CoverageIDType;

  begin

    id := NewID(name);

    if has_flag then
      AddCross(id, GenBin(0, 1), GenBin(0, 1));
    else
      -- BackBone has no error channel.
      AddCross(id, GenBin(0, 1), GenBin(0));
    end if;

    return id;

  end function;

  -- Record a pair of observed values in the functional cross.

  procedure sample_cross (
    -- Handle returned by the OSVVM coverage registry.
    id : CoverageIDType;
    a  : std_logic;
    b  : std_logic
  ) is
  begin

    -- Exclude undefined samples from coverage collection.
    a_unknown_coverage_sample : assert not is_x(a) and not is_x(b) report "Unknown coverage sample" severity failure;
    ICover(id, (boolean'pos(a = '1'), boolean'pos(b = '1')));

  end procedure;

end package body dnc_accelerator_coverage_pkg;

library ieee;
  use ieee.std_logic_1164.all;

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.dnc_accelerator_coverage_pkg.all;

-- Keep the protected coverage models in their own elaboration unit.

entity dnc_accelerator_bus_bins is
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
end entity dnc_accelerator_bus_bins;

-- Implement the DNC accelerator coverage pkg behavior.

architecture sim of dnc_accelerator_bus_bins is

begin

  -- Accumulate coverage when a result becomes available.
  p_sample_coverage : process

    -- Coverage identifiers for this test run.
    variable coverage   : CoverageIDType;
    variable functional : CoverageIDType;

  begin

    coverage   := create_coverage("dnc_accelerator_pu_" & BUS_NAME, COUNT);
    functional := create_cross(BUS_NAME & "_write_error", HAS_FLAG);

    for i in 0 to COUNT - 1 loop

      wait until falling_edge(clk) and ready = '1';
      ICover(coverage, i);
      sample_cross(functional, op, flag);

    end loop;

    complete <= IsCovered(functional) and IsCovered(coverage);
    wait;

  end process p_sample_coverage;

end architecture sim;
