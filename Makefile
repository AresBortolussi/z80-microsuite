MINIOS ?= ../z80-minios
SJASMPLUS ?= sjasmplus
PYTHON ?= python3
export MINIOS SJASMPLUS

.DELETE_ON_ERROR:
.PHONY: all test image clean minios
all: build/cal.com

build:
	mkdir -p $@

build/%.com: apps/%.asm $(MINIOS)/include/minios.inc | build
	$(SJASMPLUS) -i$(MINIOS)/include --raw=$@ $<

minios:
	$(MAKE) -C $(MINIOS) all

test: all minios
	$(PYTHON) -m unittest discover -s tests -v

# A CompactFlash image with MiniOS, its programs and the suite.
image: all minios
	$(PYTHON) $(MINIOS)/tools/disk_image.py $(MINIOS)/build/kernel.bin build/cf.img \
	  $(MINIOS)/build/ed.com $(MINIOS)/build/info.com $(MINIOS)/build/forth.com \
	  build/cal.com forth/cal.fth

clean:
	rm -rf build
