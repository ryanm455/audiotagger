export PATH := $(HOME)/.blood/bin:$(PATH)
BLOOD ?= $(if $(shell command -v blood 2>/dev/null),blood,$(HOME)/.blood/bin/blood)
ENTRY := tagger.main
OUT   := ./tagger
OS    := $(shell uname -s)

define finalize_bin
	@strip $(OUT)
	@if [ "$(OS)" = "Darwin" ]; then codesign -s - -f $(OUT) 2>/dev/null; fi
	@ls -lh $(OUT)
endef

.PHONY: build fast tiny dev check test lint verify run clean

# Balanced build: near-full speed (keeps vectorization) + LTO size savings
build:
	$(BLOOD) build $(ENTRY) --opt s --lto full -o $(OUT)
	$(call finalize_bin)

# Maximum runtime performance (best for decoding large cover art) + LTO dead-stripping
fast:
	$(BLOOD) build $(ENTRY) --release --lto full -o $(OUT)
	$(call finalize_bin)

# Smallest binary size (-Oz + full LTO)
tiny:
	$(BLOOD) build $(ENTRY) --opt z --lto full -o $(OUT)
	$(call finalize_bin)

# Fast incremental dev build
dev:
	$(BLOOD) build $(ENTRY) --dev -o $(OUT)
	@ls -lh $(OUT)

check:
	$(BLOOD) check

test:
	$(BLOOD) test

lint:
	$(BLOOD) lint --dead src/

verify: check test lint build

run: build
	$(OUT)

clean:
	rm -f $(OUT)
