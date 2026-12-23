////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              Peripheral-NTM for MPSoC                                      //
//              Neural Turing Machine for MPSoC                               //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2025 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

// Drive clock and reset for the unsigned adder simulation.
module accelerator_testbench;
  // Clock for the driver and monitor.
  reg clk;
  reg rst;

  // Operands used to exercise the adder.
  reg [7:0] operand_a;
  reg [7:0] operand_b;

  // Result returned by the adder.
  wire [8:0] out;

  // Connect the selected device to the test driver.
  accelerator_design u_dut (
    .clk(clk),
    .rst(rst),

    .in1(operand_a),
    .in2(operand_b),

    .out(out)
  );

  // Clock the fixture until the test completes.
  always begin : p_clock
    #1 clk = ~clk;
  end

  // Apply the test sequence and check completed transactions.
  initial begin : p_stimulus
    // Dump waves
    $dumpfile("system.vcd");
    $dumpvars(0, accelerator_testbench);

    clk = 0;
    rst = 0;

    operand_a = 0;
    operand_b = 0;
    #2;

    rst = 1;
    #2;

    rst = 0;
    #4;

    operand_a = 5;
    operand_b = 2;
    #5;

    $display("End");
    $finish();
  end

endmodule : accelerator_testbench
