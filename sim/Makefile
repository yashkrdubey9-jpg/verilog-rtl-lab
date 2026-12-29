SHELL := /bin/bash
RTL := $(wildcard ../rtl/*.v)
TBS := $(wildcard ../tb/*_tb.v)

.PHONY: lint sim synth clean

lint:
	for f in $(RTL); do verilator --lint-only -Wall -Wno-DECLFILENAME "$$f" || exit 1; done

sim:
	mkdir -p build
	for tb in $(TBS); do \
	base=$$(basename "$$tb" _tb.v); \
	rtl="../rtl/$${base}.v"; \
	echo "=== SIM: $$base ==="; \
	iverilog -g2012 -o "build/$${base}.vvp" "$$rtl" "$$tb" || exit 1; \
	vvp "build/$${base}.vvp" || exit 1; \
	done

synth:
	mkdir -p ../synth/out
	for f in $(RTL); do \
	base=$$(basename "$$f" .v); \
	yosys -q -p "read_verilog -sv $$f; proc; opt; stat" > "../synth/out/$${base}.stat.txt" || exit 1; \
	done
	head -n 50 ../synth/out/*.stat.txt

clean:
	rm -rf build ../synth/out obj_dir *.vcd *.vvp
