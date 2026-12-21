TOP := dnc_accelerator_pu_axi4_tasks_testbench
USE_LSTM ?= 0
ifeq ($(USE_LSTM),1)
CONTROLLER := -d DNC_LSTM
else ifneq ($(USE_LSTM),0)
$(error USE_LSTM must be 0 or 1)
endif
SETTINGS := ../../../../../../../../../settings64_vivado.sh
ifdef XILINX_VIVADO
export PATH := $(XILINX_VIVADO)/bin:$(PATH)
else
export PATH := $(shell . "$(SETTINGS)" && printf '%s' "$$PATH")
endif

.PHONY: all build simulate test check post-route clean
all: simulate
test: simulate

check:
	@set -eu; set -f; \
	paths=$$(awk '/^[[:space:]]*(#|\/\/|$$)/ {next} \
	  {p=$$NF; sub(/^\+incdir\+/, "", p); if (p !~ /^\.\.\//) {if (p ~ /[.](vhd|sv)$$/) exit 1; next} \
	   root=p; sub(/^(\.\.\/)+/, "", root); if (root ~ /\/\.\.\//) exit 1; sub(/\/.*/, "", root); \
	   if (root != "rtl" && root != "verification" || seen[p]++) exit 1; \
	   roots[root]++; if (p ~ "/$(TOP)[.](sv|vhd)$$") found=1; print p} \
	  END {if (!roots["rtl"] || !roots["verification"] || !found) exit 1}' system.prj); \
	for path in $$paths; do test -e "$$path" || { echo "Missing source: $$path"; exit 1; }; done
	@echo "OK verification -> rtl $(TOP) (vivado)"

build: check
	xvlog -sv $(CONTROLLER) -prj system.prj
	xelab --timescale 1ns/1ps -s system work.$(TOP)

# Both Vivado flows export a functional Verilog netlist after routing.
RTL_LANGUAGE ?= verilog
NETLIST := ../../../../../../../../../synthesis/$(RTL_LANGUAGE)/axi4/vivado/system_funcsim.v

post-route: check
	test -s $(NETLIST)
	xvlog -work routed $(NETLIST)
	xvlog -work routed -sv $(CONTROLLER) -d DNC_NETLIST -d DNC_POST_ROUTE $$(awk '/\/verification\// {print $$NF}' system.prj)
	xelab --timescale 1ns/1ps -L unisims_ver -L unimacro_ver -L secureip -s routed routed.$(TOP) routed.glbl
	xsim routed -runall -log routed.log
	@grep 'PASS ' routed.log && ! grep -Eq 'Fatal:|Failure:|FATAL_ERROR|ERROR:' routed.log

simulate: build
	xsim system -runall -log system.log
	@grep -q 'PASS ' system.log && ! grep -Eq 'Fatal:|Failure:|FATAL_ERROR|ERROR:|assertion failure|UVM_(FATAL|ERROR) +: +[1-9]' system.log

clean:
	rm -rf xsim.dir .Xil
	rm -f routed.wdb routed.log system.wdb xsim*.jou system.log xsim*.log xvlog*.log xvhdl*.log xelab*.log xvlog.pb xvhdl.pb xelab.pb tr_db.log
