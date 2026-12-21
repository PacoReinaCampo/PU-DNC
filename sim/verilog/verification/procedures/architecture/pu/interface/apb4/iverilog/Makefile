TOP := dnc_accelerator_pu_apb4_procedures_testbench
USE_LSTM ?= 0
ifeq ($(USE_LSTM),1)
CONTROLLER := -DDNC_LSTM
else ifneq ($(USE_LSTM),0)
$(error USE_LSTM must be 0 or 1)
endif

.PHONY: all build simulate test check post-synthesis clean
all: simulate
test: simulate

check:
	@set -eu; set -f; \
	paths=$$(awk '/^[[:space:]]*(#|\/\/|$$)/ {next} \
	  {p=$$NF; sub(/^\+incdir\+/, "", p); if (p !~ /^\.\.\//) {if (p ~ /[.](vhd|sv)$$/) exit 1; next} \
	   root=p; sub(/^(\.\.\/)+/, "", root); if (root ~ /\/\.\.\//) exit 1; sub(/\/.*/, "", root); \
	   if (root != "rtl" && root != "verification" || seen[p]++) exit 1; \
	   roots[root]++; if (p ~ "/$(TOP)[.](sv|vhd)$$") found=1; print p} \
	  END {if (!roots["rtl"] || !roots["verification"] || !found) exit 1}' system.s); \
	for path in $$paths; do test -e "$$path" || { echo "Missing source: $$path"; exit 1; }; done
	@echo "OK verification -> rtl $(TOP) (iverilog)"

test: DUMP_FLAGS := -DDNC_DUMP
build: check
	iverilog -g2012 $(CONTROLLER) -s $(TOP) $(DUMP_FLAGS) -o system.vvp -c system.s

SYNTHESIS := ../../../../../../../../../synthesis/verilog/apb4/yosys

post-synthesis: check
	$(MAKE) -C $(SYNTHESIS) netlist
	iverilog -g2012 $(CONTROLLER) -DDNC_NETLIST -s $(TOP) -o system_post.vvp $(SYNTHESIS)/system_funcsim.v $$(grep '/verification/' system.s)
	vvp system_post.vvp > system_post.log || { cat system_post.log; exit 1; }
	@grep 'PASS ' system_post.log

simulate: build
	vvp system.vvp > system.log || { cat system.log; exit 1; }
	@cat system.log
	@grep -q 'PASS ' system.log && ! grep -Eq 'Fatal:|Failure:|FATAL_ERROR|ERROR:|assertion failure|UVM_(FATAL|ERROR) +: +[1-9]' system.log

clean:
	rm -f system.vvp system.log system.vcd system_post.vvp system_post.log
