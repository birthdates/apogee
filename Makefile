.PHONY: all build wasm test sim run clean

all: build wasm

build:
	zig build

wasm:
	zig build wasm

test:
	zig build test

sim:
	zig build run

run: wasm
	python3 web/serve.py

clean:
	rm -rf .zig-cache zig-out web/apogee.wasm
