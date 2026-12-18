PREFIX ?= $(HOME)/Applications
app := build/Tam Zest.app
installed := $(PREFIX)/Tam Zest.app
image := $(app)/Contents/Resources/guest.iso
.DEFAULT_GOAL := all
.PHONY: all check install uninstall clean test

check:
	@for t in $(firstword $(CC)) codesign xcrun shasum ditto plutil; do command -v "$$t" >/dev/null || { echo "Missing $$t. Install Apple's Command Line Tools."; exit 1; }; done
	@sdk=$$(xcrun --show-sdk-version) && test "$${sdk%%.*}" -ge 13 || { echo 'macOS SDK 13 or newer required. Update Apple Command Line Tools.'; exit 1; }
	@test "$$(uname -m)" = arm64 || { echo 'Slice 7 requires an Apple silicon Mac.'; exit 1; }

all: check
	@mkdir -p "$(app)/Contents/MacOS" "$(app)/Contents/Resources"
	@if test -n "$(IMAGE)"; then \
	  test -f "$(IMAGE)" && test -n "$(IMAGE_SHA256)" || { echo 'Supply IMAGE and its verified IMAGE_SHA256 (see README).'; exit 1; }; \
	  actual=$$(shasum -a 256 < "$(IMAGE)") && test "$${actual%% *}" = "$(IMAGE_SHA256)" || { echo 'Guest image checksum mismatch.'; exit 1; }; \
	  cp "$(IMAGE)" "$(image).tmp" && mv "$(image).tmp" "$(image)" || exit 1; \
	elif ! test -f "$(image)"; then echo 'Supply IMAGE and IMAGE_SHA256 for the stock ARM64 live ISO (see README).'; exit 1; fi
	$(CC) -std=c17 -fobjc-arc -Wall -Wextra -Wpedantic -O2 -mmacosx-version-min=13.0 -framework AppKit -framework Virtualization src/mac/main.m -o "$(app)/Contents/MacOS/tam-zest"
	cp src/mac/Info.plist "$(app)/Contents/Info.plist"
	codesign --force --sign - --entitlements src/mac/entitlements.plist "$(app)"
	codesign --verify --strict "$(app)"

install: all
	@mkdir -p "$(PREFIX)"
	@set -e; target="$(installed)"; \
	if test -e "$$target" || test -L "$$target"; then \
	  test ! -L "$$target" && test "$$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$$target/Contents/Info.plist")" = org.tamlinux.zest && codesign --verify --strict "$$target" || { echo "Preserving existing $$target"; exit 1; }; \
	fi; \
	stage=$$(mktemp -d "$(PREFIX)/.tam-zest.XXXXXX"); \
	trap 'if test -e "$$stage/old.app"; then echo "Previous app retained at $$stage/old.app"; else rm -rf "$$stage"; fi' EXIT; \
	ditto "$(app)" "$$stage/new.app"; codesign --verify --strict "$$stage/new.app"; \
	if test -e "$$target"; then mv "$$target" "$$stage/old.app"; fi; \
	if ! mv "$$stage/new.app" "$$target"; then \
	  if test -e "$$stage/old.app"; then mv "$$stage/old.app" "$$target" || { trap - EXIT; echo "Previous app retained at $$stage/old.app"; }; fi; exit 1; fi; \
	rm -rf "$$stage/old.app"
	@echo 'Open $(installed) in Finder.'

uninstall:
	@set -e; target="$(installed)"; \
	if test -e "$$target" || test -L "$$target"; then \
	  test ! -L "$$target" && test "$$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$$target/Contents/Info.plist")" = org.tamlinux.zest && codesign --verify --strict "$$target" || { echo "Preserving existing or modified $$target"; exit 1; }; \
	  rm -rf "$$target"; fi
	@echo 'Source, original ISO and build/ remain.'

test: all
	sh tests/mac.sh

clean:
	rm -rf build
