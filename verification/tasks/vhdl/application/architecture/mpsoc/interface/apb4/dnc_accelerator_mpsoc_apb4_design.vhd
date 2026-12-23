library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.dnc_accelerator_vectors_pkg.all;
  use work.dnc_accelerator_mpsoc_steps_pkg.all;

-- Share dnc accelerator mpsoc apb4 data stimulus declarations with the test driver.
package dnc_accelerator_mpsoc_apb4_data_pkg is

  -- A, B, command (start / subtract), done, result at byte offsets 0, 4, 8, 12, 16.
  -- A[35:32] overrides the full byte enables when nonzero.
  constant TOLERANCE   : natural        := 0;
  constant BUS_VECTORS : vector_array_t := vector_array_t'((('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000000", '0')), (('1', x"0000000000000000", x"0000000000000013"), (x"0000000000000000", '0')), (('1', x"0000000000000004", x"0000000000000017"), (x"0000000000000000", '0')), (('0', x"0000000000000000", x"0000000000000000"), (x"0000000000000013", '0')), (('0', x"0000000000000004", x"0000000000000000"), (x"0000000000000017", '0')), (('1', x"0000000000000008", x"0000000000000001"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000001", '0')), (('0', x"0000000000000010", x"0000000000000000"), (x"000000000000002A", '0')), (('1', x"0000000000000008", x"0000000000000003"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000001", '0')), (('0', x"0000000000000010", x"0000000000000000"), (x"000000000000FFFC", '0')), (('0', x"0000000000000020", x"0000000000000000"), (x"0000000000000000", '1')), (('0', x"0000000000000010", x"0000000000000000"), (x"000000000000FFFC", '0')), (('1', x"0000000000000030", x"0000000000001357"), (x"0000000000000000", '0')), (('1', x"0000000000000034", x"0000000000002468"), (x"0000000000000000", '0')), (('0', x"0000000000000030", x"0000000000000000"), (x"0000000000001357", '0')), (('0', x"0000000000000034", x"0000000000000000"), (x"0000000000002468", '0')), (('1', x"0000000000000008", x"0000000000000005"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000002", '0')), (('0', x"000000000000001C", x"0000000000000000"), (x"00000000000001FF", '0')), (('1', x"0000000000000018", x"00000000000001FF"), (x"0000000000000000", '0')), (('1', x"0000000000000008", x"0000000000000010"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000000", '0')), (('0', x"000000000000001C", x"0000000000000000"), (x"0000000000000000", '0')), (('0', x"0000000000000014", x"0000000000000000"), (x"0000000000222222", '0')), (('1', x"0000000000000018", x"0000000000000001"), (x"0000000000000000", '1')), (('0', x"0000000000000008", x"0000000000000000"), (x"0000000000000000", '1')), (('1', x"0000000000000010", x"000000000000007B"), (x"0000000000000000", '1')), (('0', x"0000000000000010", x"0000000000000000"), (x"000000000000FFFC", '0')), (('1', x"0000000000000008", x"0000000000000001"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000001", '0')), (('1', x"0000000000000008", x"0000000000000008"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000000", '0')), (('1', x"0000000000000008", x"0000000000000005"), (x"0000000000000000", '0')), (('1', x"0000000000000008", x"0000000000000001"), (x"0000000000000000", '1')), (('1', x"0000000000000014", x"0000000000001111"), (x"0000000000000000", '1')), (('0', x"0000000000000014", x"0000000000000000"), (x"0000000000222222", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000002", '0')), (('0', x"000000000000001C", x"0000000000000000"), (x"00000000000001FF", '0')), (('1', x"0000000000000008", x"0000000000000010"), (x"0000000000000000", '0')), (('0', x"000000000000001C", x"0000000000000000"), (x"0000000000000000", '0')), (('0', x"000000000000000C", x"0000000000000000"), (x"0000000000000000", '0')), (('1', x"0000000000000014", x"0000000000001111"), (x"0000000000000000", '0')), (('0', x"0000000000000014", x"0000000000000000"), (x"0000000000001111", '0')), (('1', x"0000000000000070", x"0000000011223344"), (x"0000000000000000", '0')), (('1', x"0000000000000074", x"0000000055667788"), (x"0000000000000000", '0')), (('1', x"0000000500000070", x"00000000DEADBEEF"), (x"0000000000000000", '0')), (('1', x"0000000000000071", x"0000000000000000"), (x"0000000000000000", '1')), (('0', x"0000000000000070", x"0000000000000000"), (x"0000000011AD33EF", '0')), (('0', x"0000000000000074", x"0000000000000000"), (x"0000000055667788", '0')), (('1', x"0000000000000078", x"0000000000000001"), (x"0000000000000000", '1')), (('0', x"0000000000000078", x"0000000000000000"), (x"0000000000000000", '1')), (('0', x"0000000000000030", x"0000000000000000"), (x"0000000000001357", '0')));

  -- Return the ordered requests and expected responses.

  function test_vectors (
    -- Controller configuration for the vector set.
    use_lstm : boolean
  ) return vector_array_t;

end package dnc_accelerator_mpsoc_apb4_data_pkg;

-- Implement the shared routines declared by the package.

package body dnc_accelerator_mpsoc_apb4_data_pkg is

  -- Return the ordered requests and expected responses.

  function test_vectors (
    -- Controller configuration for the vector set.
    use_lstm : boolean
  ) return vector_array_t is
  begin

    return BUS_VECTORS & dnc_steps(false, use_lstm) & arch_steps(false);

  end function;

end package body dnc_accelerator_mpsoc_apb4_data_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Adapt the common test transaction to the APB4 bus interface.

entity dnc_accelerator_mpsoc_apb4_design is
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
end entity dnc_accelerator_mpsoc_apb4_design;

-- Adapt the test interface to the selected implementation.

architecture sim of dnc_accelerator_mpsoc_apb4_design is

  -- APB data, status and access phase controls.
  signal prdata  : std_logic_vector(31 downto 0);
  signal pready  : std_logic;
  signal pslverr : std_logic;
  signal irq     : std_logic;
  signal launch  : std_logic;
  signal phase   : natural range 0 to 4 := 0;
  signal sel     : std_logic;
  signal enable  : std_logic;
  signal strobes : std_logic_vector(3 downto 0);
  signal lanes   : std_logic_vector(3 downto 0);

begin

  -- Translate the test request into a command.
  u_command : entity work.dnc_accelerator_launch
    port map (clk, rst_n, start, a(63), irq, launch);

  strobes <= lanes when op = '1' else x"0";
  lanes   <= x"F" when a(35 downto 32) = x"0" else a(35 downto 32);
  sel     <= '1' when phase /= 0 else '0';
  enable  <= '1' when phase = 2 else '0';

  -- Connect the selected device to the test driver.
  u_dut : entity work.accelerator_mpsoc_apb4
    generic map (USE_LSTM => USE_LSTM)
    port map (
      pclk    => clk,
      presetn => rst_n,
      psel    => sel,
      penable => enable,
      paddr   => a(31 downto 0),
      pwrite  => op,
      pprot   => "000",
      pwdata  => b(31 downto 0),
      pstrb   => strobes,
      prdata  => prdata,
      pready  => pready,
      pslverr => pslverr,
      irq     => irq
    );

  -- Advance the test transaction on each active clock edge.
  p_transfer : process (clk)
  begin

    if rising_edge(clk) then
      ready <= '0';
      if rst_n = '0' then
        phase  <= 0;
        result <= (others => '0');
        flag   <= '0';
      else
        if ready = '1' and op = '0' and a(31 downto 0) = x"0000000C" then
          -- Require the interrupt to match the completion indication.
          a_irq_disagrees_with_done : assert irq = (result(0) or a(62)) report "IRQ disagrees with DONE" severity failure;
        end if;
        -- Permit APB errors only during the access phase.
        a_pslverr_outside_access_phase : assert enable = '1' or pslverr = '0' report "PSLVERR outside access phase" severity failure;
        if launch = '1' then
          phase <= 1;
        elsif phase = 1 then
          phase <= 2;
        elsif enable = '1' and pready = '1' then
          if op = '1' then
            result <= (others => '0');
          else
            result <= std_logic_vector(resize(unsigned(prdata), 64));
          end if;
          flag  <= pslverr;
          ready <= '1';
          phase <= 0;
        end if;
      end if;
    end if;

  end process p_transfer;

end architecture sim;
