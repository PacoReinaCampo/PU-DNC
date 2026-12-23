library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.dnc_model_vectors_pkg.all;

-- Share dnc model arithmetic data stimulus declarations with the test driver.
package dnc_model_arithmetic_data_pkg is

  -- Unsigned carry / borrow, including wraparound at 64 bits.
  constant TOLERANCE : natural        := 0;
  constant VECTORS   : vector_array_t := ((('0', x"0000000000000000", x"0000000000000000"), (x"0000000000000000", '0')), (('0', x"0000000000000013", x"0000000000000017"), (x"000000000000002A", '0')), (('1', x"0000000000000017", x"0000000000000013"), (x"0000000000000004", '0')), (('1', x"0000000000000000", x"0000000000000001"), (x"FFFFFFFFFFFFFFFF", '1')), (('0', x"FFFFFFFFFFFFFFFF", x"0000000000000001"), (x"0000000000000000", '1')), (('0', x"7FFFFFFFFFFFFFFF", x"0000000000000001"), (x"8000000000000000", '0')), (('1', x"FFFFFFFFFFFFFFFF", x"FFFFFFFFFFFFFFFF"), (x"0000000000000000", '0')), (('0', x"FFFFFFFFFFFFFFFF", x"FFFFFFFFFFFFFFFF"), (x"FFFFFFFFFFFFFFFE", '1')), (('1', x"8000000000000000", x"0000000000000001"), (x"7FFFFFFFFFFFFFFF", '0')), (('1', x"0000000000000000", x"FFFFFFFFFFFFFFFF"), (x"0000000000000001", '1')), (('0', x"AAAAAAAAAAAAAAAA", x"5555555555555555"), (x"FFFFFFFFFFFFFFFF", '0')), (('0', x"8000000000000000", x"8000000000000000"), (x"0000000000000000", '1')), (('1', x"8000000000000000", x"FFFFFFFFFFFFFFFF"), (x"8000000000000001", '1')), (('0', x"7FFFFFFFFFFFFFFF", x"7FFFFFFFFFFFFFFF"), (x"FFFFFFFFFFFFFFFE", '0')), (('1', x"12345678ABCDEF01", x"DA00001A00000031"), (x"3834565EABCDEED0", '1')));

end package dnc_model_arithmetic_data_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Connect the shared test driver to the arithmetic datapath.

entity dnc_model_arithmetic_design is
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
end entity dnc_model_arithmetic_design;

-- Adapt the test interface to the selected implementation.

architecture sim of dnc_model_arithmetic_design is

  -- Check both halves of the signed 64 x 64 product in parallel with the sum.
  signal add_ready : std_logic;
  signal mul_ready : std_logic;
  signal added     : std_logic;
  signal high_word : std_logic_vector(63 downto 0);
  signal low_word  : std_logic_vector(63 downto 0);
  signal product   : signed(127 downto 0);

begin

  product <= signed(a) * signed(b);

  -- Supply the operands to the adder under test.
  u_adder : entity work.model_scalar_integer_adder
    port map (clk => clk, RST => rst_n, start => start, ready => add_ready, OPERATION => op,
      DATA_A_IN   => a, DATA_B_IN => b, DATA_OUT => result, OVERFLOW_OUT => flag);

  -- Supply the operands to the multiplier under test.
  u_multiplier : entity work.model_scalar_integer_multiplier
    port map (clk => clk, RST => rst_n, start => start, ready => mul_ready,
      DATA_A_IN   => a, DATA_B_IN => b, DATA_OUT => low_word, OVERFLOW_OUT => high_word);

  ready <= mul_ready;

  -- Collect completed samples for coverage analysis.
  p_collect_samples : process (clk)
  begin

    if rising_edge(clk) then
      if rst_n = '0' or start = '1' then
        added <= '0';
      else
        -- Check for duplicate adder completion.
        a_duplicate_adder_completion : assert not (add_ready = '1' and added = '1') report "Duplicate adder completion" severity failure;
        if add_ready = '1' then added <= '1'; end if;
        if mul_ready = '1' then
          -- Check for missing sum or invalid 128 bit product.
          a_missing_sum_or_invalid_128_bit_product : assert (added or add_ready) = '1' and (high_word & low_word) = std_logic_vector(product)
            report "Missing sum or invalid 128-bit product" severity failure;
        end if;
      end if;
    end if;

  end process p_collect_samples;

end architecture sim;
