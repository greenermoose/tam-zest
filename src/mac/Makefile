PREFIX ?= $(HOME)/Applications
app := build/Tam Zest.app
guest_data := build/.tam-zest-guest
installed := $(PREFIX)/Tam Zest.app
installed_guest := $(PREFIX)/.tam-zest-guest
image := $(guest_data)/guest.iso
.DEFAULT_GOAL := all
.PHONY: all check install uninstall clean test
include src/mac/guest.mk

check:
	@for t in $(firstword $(CC)) codesign xcrun shasum ditto plutil curl tar cpio; do command -v "$$t" >/dev/null || { echo "Missing $$t. Install Apple's Command Line Tools."; exit 1; }; done
	@sdk=$$(xcrun --show-sdk-version) && test "$${sdk%%.*}" -ge 13 || { echo 'macOS SDK 13 or newer required. Update Apple Command Line Tools.'; exit 1; }
	@test "$$(uname -m)" = arm64 || { echo 'The Mac trial requires an Apple silicon Mac.'; exit 1; }

ifneq ($(strip $(IMAGE)$(ISO)),)
all: check stock-image
else
all: check guest-image
	@mkdir -p "$(app)/Contents/MacOS" "$(app)/Contents/Resources" "$(guest_data)"
	@rm -f "$(image)" "$(app)/Contents/Resources/guest.iso" "$(app)/Contents/Resources/root.ext4" "$(app)/Contents/Resources/Image" "$(app)/Contents/Resources/initramfs-linux.img"
	@cp -c "$(guest)/root.ext4" "$(guest_data)/root.ext4.tmp"
	@mv "$(guest_data)/root.ext4.tmp" "$(guest_data)/root.ext4"
	@cp "$(guest)/final/"* "$(guest_data)/"
	@printf 'org.tamlinux.zest\n' > "$(guest_data)/.tam-zest-marker"
endif

	$(CC) -std=c17 -fobjc-arc -Wall -Wextra -Wpedantic -O2 -mmacosx-version-min=13.0 -framework AppKit -framework Virtualization src/mac/main.m -o "$(app)/Contents/MacOS/tam-zest"
	cp src/mac/Info.plist "$(app)/Contents/Info.plist"
	codesign --force --sign - --entitlements src/mac/entitlements.plist "$(app)"
	codesign --verify --strict "$(app)"

.PHONY: stock-image
stock-image:
	@mkdir -p "$(app)/Contents/MacOS" "$(app)/Contents/Resources" "$(guest_data)"
	@if test -n "$(IMAGE)"; then \
	  test -f "$(IMAGE)" && test -n "$(IMAGE_SHA256)" || { echo 'Supply IMAGE and its verified IMAGE_SHA256 (see README).'; exit 1; }; \
	  actual=$$(shasum -a 256 < "$(IMAGE)") && test "$${actual%% *}" = "$(IMAGE_SHA256)" || { echo 'Guest image checksum mismatch.'; exit 1; }; \
	  cp "$(IMAGE)" "$(image).tmp" && mv "$(image).tmp" "$(image)" || exit 1; \
	elif ! test -f "$(image)"; then echo 'Supply IMAGE and IMAGE_SHA256 for the stock ARM64 live ISO (see README).'; exit 1; fi
	@rm -f "$(guest_data)/root.ext4" "$(guest_data)/Image" "$(guest_data)/initramfs-linux.img" "$(guest_data)/packages.txt" "$(guest_data)/pins.mk" "$(guest_data)/disk.txt" "$(guest_data)/packages-before-trim.txt" "$(guest_data)/disk-before-trim.txt" "$(guest_data)/network-rx.txt" "$(guest_data)/SHA256SUMS" "$(app)/Contents/Resources/guest.iso"
	@printf 'org.tamlinux.zest\n' > "$(guest_data)/.tam-zest-marker"

install: all
	@$(MAKE) --no-print-directory copy-mac

.PHONY: copy-mac
copy-mac:
	@mkdir -p "$(PREFIX)"
	@set -e; target="$(installed)"; gtarget="$(installed_guest)"; \
	if test -e "$$target" || test -L "$$target"; then \
	  test ! -L "$$target" && test "$$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$$target/Contents/Info.plist")" = org.tamlinux.zest && codesign --verify --strict "$$target" || { echo "Preserving existing $$target"; exit 1; }; \
	fi; \
	if test -e "$$gtarget" || test -L "$$gtarget"; then \
	  test ! -L "$$gtarget" && test -f "$$gtarget/.tam-zest-marker" && test "$$(cat "$$gtarget/.tam-zest-marker")" = org.tamlinux.zest || { echo "Preserving existing $$gtarget"; exit 1; }; \
	fi; \
	stage=$$(mktemp -d "$(PREFIX)/.tam-zest.XXXXXX"); \
	trap 'if test -e "$$stage/old.app" || test -e "$$stage/old.guest"; then echo "Previous install retained in $$stage"; else rm -rf "$$stage"; fi' EXIT; \
	cp -cRp "$(app)" "$$stage/new.app"; codesign --verify --strict "$$stage/new.app"; \
	cp -cRp "$(guest_data)" "$$stage/new.guest"; \
	if test -e "$$target"; then mv "$$target" "$$stage/old.app"; fi; \
	if test -e "$$gtarget"; then mv "$$gtarget" "$$stage/old.guest"; fi; \
	if ! mv "$$stage/new.guest" "$$gtarget" || ! mv "$$stage/new.app" "$$target"; then \
	  if test -e "$$stage/old.guest" && test ! -e "$$gtarget"; then mv "$$stage/old.guest" "$$gtarget" || true; fi; \
	  if test -e "$$stage/old.app" && test ! -e "$$target"; then mv "$$stage/old.app" "$$target" || true; fi; \
	  exit 1; fi; \
	rm -rf "$$stage/old.app" "$$stage/old.guest"
	@echo 'Open $(installed) in Finder.'

uninstall:
	@set -e; target="$(installed)"; gtarget="$(installed_guest)"; \
	if test -e "$$target" || test -L "$$target"; then \
	  test ! -L "$$target" && test "$$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$$target/Contents/Info.plist")" = org.tamlinux.zest && codesign --verify --strict "$$target" || { echo "Preserving existing or modified $$target"; exit 1; }; \
	fi; \
	if test -e "$$gtarget" || test -L "$$gtarget"; then \
	  test ! -L "$$gtarget" && test -f "$$gtarget/.tam-zest-marker" && test "$$(cat "$$gtarget/.tam-zest-marker")" = org.tamlinux.zest || { echo "Preserving existing or modified $$gtarget"; exit 1; }; \
	fi; \
	if test -e "$$target"; then rm -rf "$$target"; fi; \
	if test -e "$$gtarget"; then rm -rf "$$gtarget"; fi
	@echo 'Source and build/ remain. Run make clean to remove the build files.'

test: all
	sh tests/mac.sh

clean:
	rm -rf build
