library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.dnc_accelerator_vectors_pkg.all;

-- Bind the shared procedures fixture to typed transactions.

entity dnc_accelerator_mpsoc_axi4_types_design is
  generic (
    -- Select the controller variant for this test.
    USE_LSTM : boolean := false
  );
  port (
    -- Clock the fixture and synchronize request and response sampling.
    clk     : in    std_logic;
    rst_n   : in    std_logic;
    start   : in    std_logic;
    request : in    request_t;
    ready   : out   std_logic;
    actual  : out   sample_t
  );
end entity dnc_accelerator_mpsoc_axi4_types_design;

-- Adapt the test interface to the selected implementation.

architecture sim of dnc_accelerator_mpsoc_axi4_types_design is

begin

  -- Check the sequence of request and completion events.
  u_monitor : entity work.dnc_accelerator_mpsoc_types_monitor port map (clk, rst_n, start, ready);

  -- Connect the transaction driver to the shared test fixture.
  u_fixture : entity work.dnc_accelerator_mpsoc_axi4_design
    generic map (USE_LSTM => USE_LSTM)
    port map (clk, rst_n, start, request.op, request.a, request.b, ready, actual.result, actual.flag);

end architecture sim;
