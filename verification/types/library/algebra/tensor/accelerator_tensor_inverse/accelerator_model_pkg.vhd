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

library ieee;
  use ieee.std_logic_1164.all;
  use std.textio.all;
  use ieee.std_logic_textio.all;

-- Accumulate a frequency histogram and print the first twenty random samples for each test.
package accelerator_model_pkg is

  -- Histogram bin counts indexed by sample value.

  type integer_array_t is array(integer range <>) of integer;

  -- Initialize counters and identify the test distribution.

  procedure test_init (
    -- Identify the distribution and initialize its counters.
    test_name : string;
    -- Accumulate the number of occurrences of each sample.
    variable results : inout integer_array_t
  );

  -- Initialize counters and identify the test distribution.

  procedure test_init (
    -- Identify the distribution and initialize its counters.
    test_name : string;
    -- Accumulate the number of occurrences of each sample.
    variable results : inout integer_array_t;
    variable count   : inout natural
  );

  -- Add one generated sample to the histogram.

  procedure accumulate_results (
    -- Sample and trial index used to update the histogram.
    sample_value : integer;
    sample_index : integer;
    -- Accumulate the number of occurrences of each sample.
    variable results : inout integer_array_t
  );

  -- Write the distribution of collected samples.

  procedure print_results (
    -- Sample counts indexed by value.
    results : integer_array_t
  );

end accelerator_model_pkg;

-- Implement the shared routines declared by the package.

package body accelerator_model_pkg is

  -- Initialize counters and identify the test distribution.

  procedure test_init (
    -- Identify the distribution and initialize its counters.
    test_name : string;
    -- Accumulate the number of occurrences of each sample.
    variable results : inout integer_array_t
  ) is
  begin

    write(OUTPUT, LF&LF & test_name & LF);
    results := (results'range => 0);
    write(OUTPUT, "1st 20 values = ");

  end procedure test_init;

  -- Initialize counters and identify the test distribution.

  procedure test_init (
    -- Identify the distribution and initialize its counters.
    test_name : string;
    -- Accumulate the number of occurrences of each sample.
    variable results : inout integer_array_t;
    variable count   : inout natural
  ) is
  begin

    count   := count + 1;
    write(OUTPUT, LF&LF & "Test " & integer'image(count) & ": " & test_name & LF);
    results := (results'range => 0);
    write(OUTPUT, "1st 20 values = ");

  end procedure test_init;

  -- Add one generated sample to the histogram.

  procedure accumulate_results (
    -- Sample and trial index used to update the histogram.
    sample_value : integer;
    sample_index : integer;
    -- Accumulate the number of occurrences of each sample.
    variable results : inout integer_array_t
  ) is
  begin

    results(sample_value) := results(sample_value) + 1;

    if sample_index < 20 then
      write(OUTPUT, integer'image(sample_value) & " ");
    end if;

  end procedure accumulate_results;

  -- Write the distribution of collected samples.

  procedure print_results (
    -- Sample counts indexed by value.
    results : integer_array_t
  ) is
  begin

    write(OUTPUT, LF & "Accumulated Results.  Expecting approximately 1000 of each per weight." & LF);

    for i in results'range loop

      if results(i) > 0 then
        write(OUTPUT, "**  ");
        write(OUTPUT, integer'image(i) & " : " & integer'image(results(i)) & LF);
      end if;

    end loop;

  end procedure print_results;

end accelerator_model_pkg;
