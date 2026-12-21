###################################################################################
##                                            __ _      _     _                  ##
##                                           / _(_)    | |   | |                 ##
##                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |                 ##
##               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |                 ##
##              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |                 ##
##               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|                 ##
##                  | |                                                          ##
##                  |_|                                                          ##
##                                                                               ##
##                                                                               ##
##              PU-DNC                                                           ##
##              Synthesis Test Makefile                                          ##
##                                                                               ##
###################################################################################

###################################################################################
##                                                                               ##
## Copyright (c) 2018-2019 by the author(s)                                      ##
##                                                                               ##
## Permission is hereby granted, free of charge, to any person obtaining a copy  ##
## of this software and associated documentation files (the "Software"), to deal ##
## in the Software without restriction, including without limitation the rights  ##
## to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
## copies of the Software, and to permit persons to whom the Software is         ##
## furnished to do so, subject to the following conditions:                      ##
##                                                                               ##
## The above copyright notice and this permission notice shall be included in    ##
## all copies or substantial portions of the Software.                           ##
##                                                                               ##
## THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
## IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
## FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
## AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
## LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
## OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
## THE SOFTWARE.                                                                 ##
##                                                                               ##
## ============================================================================= ##
## Author(s):                                                                    ##
##   Francisco Javier Reina Campo <pacoreinacampo@queenfield.tech>               ##
##                                                                               ##
###################################################################################

SV2V ?= sv2v
YOSYS ?= yosys
USE_LSTM ?= 0
ifeq ($(USE_LSTM),1)
CONTROLLER := -e 's/USE_LSTM 0/USE_LSTM 1/' -e '/^hierarchy /a select -assert-any t:*accelerator_dnc_lstm_cell*'
else ifneq ($(USE_LSTM),0)
$(error USE_LSTM must be 0 or 1)
endif

SOURCES = ../../../../rtl/verilog/code/pkg/accelerator_arithmetic_verilog_pkg.sv \
          ../../../../rtl/verilog/code/pkg/accelerator_math_verilog_pkg.sv \
          ../../../../rtl/verilog/code/pkg/accelerator_core_verilog_pkg.sv \
          ../../../../rtl/verilog/code/arithmetic/integer/scalar/accelerator_scalar_integer_adder.sv \
          ../../../../rtl/verilog/code/intelligence/modeling/dnc/memory/accelerator_addressing.sv \
          ../../../../rtl/verilog/code/intelligence/modeling/dnc/top/accelerator_top.sv \
          ../../../../rtl/verilog/code/architecture/pu/common/accelerator_pu.sv \
          ../../../../rtl/verilog/code/architecture/pu/interface/ahb4/accelerator_pu_ahb4.sv

.PHONY: all synthesize netlist clean

all: synthesize

system.v: $(SOURCES)
	$(SV2V) $(SOURCES) > $@.tmp && mv $@.tmp $@

synthesize: system.v
	sed $(CONTROLLER) -e '' system.ys | $(YOSYS) -s -

netlist: system.v system.ys
	sed $(CONTROLLER) -e '/^synth_xilinx /,$$d' system.ys | $(YOSYS) -s -

clean:
	rm -f system.v.tmp system.v system_funcsim.v system.edif abc.history
