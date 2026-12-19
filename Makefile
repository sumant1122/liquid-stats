.PHONY: all build run stop clean test benchmark

SDK_PATH := $(shell xcrun --show-sdk-path 2>/dev/null)

all: build

build:
	@./GlassHUD/build.sh

test:
	@mkdir -p /tmp/clang-cache
	@swiftc -sdk "$(SDK_PATH)" -module-cache-path /tmp/clang-cache \
		-framework Foundation -framework SwiftUI -framework IOKit -framework CoreWLAN \
		GlassHUD/Sources/Metrics/*.swift Scripts/test_metrics.swift -o /tmp/liquid-tests \
		&& /tmp/liquid-tests && rm -f /tmp/liquid-tests

run: build
	@./run.sh

stop:
	@pkill -x GlassHUD 2>/dev/null && echo "GlassHUD stopped." || echo "GlassHUD is not running."

clean:
	@rm -rf build/ /tmp/clang-cache
	@echo "Cleaned build artifacts."

benchmark:
	@mkdir -p /tmp/clang-cache
	@swiftc -sdk "$(SDK_PATH)" -module-cache-path /tmp/clang-cache -O Scripts/benchmark.swift -o /tmp/liquid-bench && /tmp/liquid-bench && rm -f /tmp/liquid-bench
