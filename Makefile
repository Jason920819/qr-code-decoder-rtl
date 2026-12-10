PYTHON ?= python3
IVERILOG ?= iverilog
VVP ?= vvp
IMAGE_RTL := $(wildcard rtl/*.v)

.PHONY: test images symbols
test: images symbols build/image.vvp build/payload.vvp
	$(VVP) build/image.vvp
	$(VVP) build/payload.vvp

images:
	$(PYTHON) tb/generate_images.py

symbols:
	$(PYTHON) tb/generate_symbols.py

build/image.vvp: $(IMAGE_RTL) tb/image_decoder_tb.sv
	mkdir -p build
	$(IVERILOG) -g2012 -s image_decoder_tb -o $@ $^

build/payload.vvp: rtl/qr_v2l_payload.sv tb/payload_tb.sv
	mkdir -p build
	$(IVERILOG) -g2012 -s payload_tb -o $@ $^
