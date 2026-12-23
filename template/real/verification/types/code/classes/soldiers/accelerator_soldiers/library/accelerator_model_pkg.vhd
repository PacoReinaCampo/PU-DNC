--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2020-2021 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------

-- Provide histogram operations and text reports for the random distribution tests.

library ieee;
  use ieee.std_logic_1164.all;
  use std.textio.all;
  use ieee.std_logic_textio.all;

-- Histogram storage and reporting for the distribution tests.
package accelerator_model_pkg is

  -- Each sample value indexes its occurrence count.

  type integer_array_t is array(integer range <>) of integer;

  -- Start an unnumbered test with empty bins.

  procedure test_init (
    -- Heading printed before the first samples.
    test_name : string;
    -- Reset all supplied counters.
    variable results : inout integer_array_t
  );

  -- Number the test before clearing its bins.

  procedure test_init (
    -- Description included after the test number.
    test_name : string;
    -- Histogram and running test number updated in place.
    variable results : inout integer_array_t;
    variable count   : inout natural
  );

  -- Count one observation and trace early samples.

  procedure accumulate_results (
    -- Bin selector and position in the sample stream.
    sample_value : integer;
    sample_index : integer;
    -- Update the bin indexed by the sample value.
    variable results : inout integer_array_t
  );

  -- Report the nonempty bins of the supplied histogram.

  procedure print_results (
    -- Bins to inspect in ascending index order.
    results : integer_array_t);

end package accelerator_model_pkg;

-- Implement histogram initialization, accumulation and reporting.

package body accelerator_model_pkg is

  -- Start an unnumbered test with empty bins.

  procedure test_init (
    -- Heading printed before the first samples.
    test_name : string;
    -- Reset all supplied counters.
    variable results : inout integer_array_t
  ) is
  begin

    write(OUTPUT, LF&LF & test_name & LF);
    results := (results'range => 0);
    write(OUTPUT, "1st 20 values = ");

  end procedure test_init;

  -- Number the test before clearing its bins.

  procedure test_init (
    -- Description included after the test number.
    test_name : string;
    -- Histogram and running test number updated in place.
    variable results : inout integer_array_t;
    variable count   : inout natural
  ) is
  begin

    count   := count + 1;
    write(OUTPUT, LF&LF & "Test " & integer'image(count) & ": " & test_name & LF);
    results := (results'range => 0);
    write(OUTPUT, "1st 20 values = ");

  end procedure test_init;

  -- Count one observation and trace early samples.

  procedure accumulate_results (
    -- Bin selector and position in the sample stream.
    sample_value : integer;
    sample_index : integer;
    -- Update the bin indexed by the sample value.
    variable results : inout integer_array_t
  ) is
  begin

    results(sample_value) := results(sample_value) + 1;

    if sample_index < 20 then
      write(OUTPUT, integer'image(sample_value) & " ");
    end if;

  end procedure accumulate_results;

  -- Print the index and count of each occupied bin.

  procedure print_results (
    -- Bins to inspect in ascending index order.
    results : integer_array_t) is
  begin

    write(OUTPUT, LF & "Accumulated Results.  Expecting approximately 1000 of each per weight." & LF);

    for i in results'range loop

      if results(i) > 0 then
        write(OUTPUT, "**  ");
        write(OUTPUT, integer'image(i) & " : " & integer'image(results(i)) & LF);
      end if;

    end loop;

  end procedure print_results;

end package body accelerator_model_pkg;
