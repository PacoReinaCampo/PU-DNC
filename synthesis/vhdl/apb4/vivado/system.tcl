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

set sources [list \
  ../../../../rtl/vhdl/code/pkg/accelerator_arithmetic_vhdl_pkg.vhd \
  ../../../../rtl/vhdl/code/pkg/accelerator_math_vhdl_pkg.vhd \
  ../../../../rtl/vhdl/code/pkg/accelerator_core_vhdl_pkg.vhd \
  ../../../../rtl/vhdl/code/arithmetic/integer/scalar/accelerator_scalar_integer_adder.vhd \
  ../../../../rtl/vhdl/code/intelligence/modeling/dnc/memory/accelerator_addressing.vhd \
  ../../../../rtl/vhdl/code/intelligence/modeling/dnc/top/accelerator_top.vhd \
  ../../../../rtl/vhdl/code/architecture/pu/common/accelerator_pu.vhd \
  ../../../../rtl/vhdl/code/architecture/pu/interface/apb4/accelerator_pu_apb4.vhd]

read_vhdl -vhdl2008 $sources
read_xdc system.xdc

# Pass USE_LSTM=1 to make to build the shared-weight LSTM controller.
set use_lstm 0
if {[info exists ::env(USE_LSTM)]} {
  set use_lstm $::env(USE_LSTM)
  if {$use_lstm ni {0 1}} { error "USE_LSTM must be 0 or 1" }
}
set controller [expr {$use_lstm ? "true" : "false"}]
synth_design -part xc7z020clg484-1 -mode out_of_context -top accelerator_pu_apb4 -generic [list ENABLE_ACCELERATOR_TOP=true USE_LSTM=$controller]

# Fail if synthesis discarded the recurrent core.
if {![llength [get_cells -quiet -hierarchical -filter {REF_NAME =~ RAMB*}]]} {
  error "Missing DNC weight RAMs"
}

opt_design
place_design
route_design

report_utilization -file utilization.rpt
report_timing_summary -file timing.rpt

write_verilog -force -mode funcsim system_funcsim.v
write_edif -force system.edif
write_checkpoint -force system.dcp

# Keep the reports for diagnosis but never report success on a timing violation.
foreach analysis {min max} {
  set paths [get_timing_paths -delay_type $analysis -max_paths 1]
  if {![llength $paths] || [get_property SLACK $paths] < 0} {
    error "Failed $analysis timing check. See timing.rpt"
  }
}

close_project
