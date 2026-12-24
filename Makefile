export PATH := $(HOME)/.blood/bin:$(PATH)
BLOOD ?= $(if $(shell command -v blood 2>/dev/null),blood,$(HOME)/.blood/bin/blood)
ENTRY := tagger.main
OUT   := ./tagger
APP   := Audio Tagger.app
VER   := 1.0.0
OS    := $(shell uname -s)

define finalize_bin
	@strip $(OUT)
	@if [ "$(OS)" = "Darwin" ]; then codesign -s - -f $(OUT) 2>/dev/null; fi
	@ls -lh $(OUT)
endef

.PHONY: build fast tiny dev app install-app release check test lint verify run clean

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

# Build native macOS .app bundle with Info.plist (Finder "Open With" support) & AppIcon.icns
app: build
	@chmod +x scripts/make_app_bundle.sh
	@VERSION=$(VER) sh scripts/make_app_bundle.sh "$(OUT)" "$(APP)"

# Install into /Applications and register with LaunchServices for Finder "Open With"
install-app: app
	@rm -rf "/Applications/$(APP)"
	@cp -R "$(APP)" "/Applications/$(APP)"
	@/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/$(APP)"
	@echo "ok: installed /Applications/$(APP) (ready in Finder Open With)"

# Build distributable release archive in dist/
release: verify app
	@mkdir -p dist
	@rm -f "dist/AudioTagger-v$(VER)-macos-arm64.zip"
	@ditto -c -k --sequesterRsrc --keepParent "$(APP)" "dist/AudioTagger-v$(VER)-macos-arm64.zip"
	@ls -lh "dist/AudioTagger-v$(VER)-macos-arm64.zip"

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
	rm -rf "$(OUT)" "$(APP)" dist
