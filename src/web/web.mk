# The browser demo (see README.md). make leaves a folder to serve in
# build/web/site.
include src/web/pins.mk
web := build/web
JOBS ?= $(shell getconf _NPROCESSORS_ONLN)
site := $(web)/site
guest := node src/web/guest-run.mjs $(web)
web_page := $(addprefix $(site)/,index.html demo.js isolate.js unkernel wland xterm addon-fit)
include src/web/try.mk
.PHONY: _build need lock check _check check-desktop check-speed check-serve check-try

_build: need
	@$(RUN_STAGE) "Fetch pinned sources" $(MAKE) --no-print-directory _sources
	@$(RUN_STAGE) "Fetch unkernel, wland and Alpine" $(MAKE) --no-print-directory $(web_page) $(web)/dl/alpine.erofs $(web)/apk.stamp
	@$(RUN_STAGE) "Compile Tamlinux for ARM64" $(MAKE) --no-print-directory -j$(JOBS) $(web)/demo.stamp $(web)/out/mkfs.erofs
	@$(RUN_STAGE) "Add the packages to Alpine" $(MAKE) --no-print-directory $(web)/base.stamp
	@$(RUN_STAGE) "Save compiled drawing code" $(MAKE) --no-print-directory $(web)/out/shaders.tar
	@$(RUN_STAGE) "Write the disk image" $(MAKE) --no-print-directory $(site)/tamlinux.erofs
	@echo "Ready in $(site). Try it with: make serve"

# Apple's ar cannot index Linux object files. Homebrew's lld brings llvm-ar,
# in a folder outside PATH.
ifeq ($(shell uname -s),Darwin)
export AR := $(shell PATH="$$PATH:/opt/homebrew/opt/llvm/bin:/usr/local/opt/llvm/bin"; command -v llvm-ar 2>/dev/null)
endif

need:
	@test -n "$(AR)" || { echo 'Missing llvm-ar (see README).' >&2; exit 1; }
	@for t in git curl tar sha256sum clang ld.lld $(LUA) pkg-config tic node; do command -v "$$t" >/dev/null || { echo "Missing $$t (see README)." >&2; exit 1; }; done
	@node -e 'process.exit(parseInt(process.versions.node) < 24 ? 1 : 0)' || { echo 'Node 24.20 or later is required.' >&2; exit 1; }
	@node src/web/browser.mjs >/dev/null

$(web)/dl/unkernel.tgz: url = $(unkernel)/unkernel.tgz
$(web)/dl/alpine.erofs: url = $(unkernel)/alpine.erofs
$(web)/dl/wlandr.tar.gz: url = $(wlandr)
$(web)/dl/wland.tgz: url = $(wland)
$(web)/dl/erofs-utils.tar.gz: url = $(erofs_utils)
$(web)/dl/wayland.tar.xz: url = $(wayland)
$(web)/dl/xterm.tgz: url = $(xterm)
$(web)/dl/addon-fit.tgz: url = $(addon_fit)
.PRECIOUS: $(web)/dl/%
$(web)/dl/%: src/web/SHA256SUMS
	@mkdir -p $(@D)
	@check() { (cd $(@D) && grep ' $*$$' $(CURDIR)/$< | sha256sum --check --status -); }; \
	if ! check; then curl -fL --retry 2 -o $@ '$(url)' && check || { rm -f $@; echo '$* could not be fetched, or does not match SHA256SUMS.' >&2; exit 1; }; fi
	@touch $@

$(web)/apk.stamp: src/web/image.lock src/web/build.lock
	node src/web/fetch-apks.mjs $(web)/apk src/web/image.lock,src/web/build.lock $(apks) $(apks_kept)
	touch $@

# Move to the newest packages in Alpine's archive.
lock: $(web)/node_modules/unkernel $(web)/dl/alpine.erofs
	GUEST_NET=1 $(guest) src/web/guest-lock.sh lock 1 $(apks) '$(image_packages)' '$(build_packages)'
	node src/web/lock.mjs $(web)/out/image.list $(web)/apk $(apks) src/web/image.lock
	node src/web/lock.mjs $(web)/out/build.list $(web)/apk $(apks) src/web/build.lock

$(web)/node_modules/%: $(web)/dl/%.tgz
	rm -rf $@
	mkdir -p $@
	tar -xzf $< -C $@ --strip-components=1
	touch $@

# Only what the page loads, with the licenses.
$(site)/unkernel $(site)/wland: $(site)/%: $(web)/node_modules/%
	rm -rf $@
	mkdir -p $@
	cp -R $</dist/*.mjs $</dist/*.wasm $(wildcard $</dist/_chunks) $@
	cp $</LICENSE* $@
	if test -f $</THIRD-PARTY.md; then cp $</THIRD-PARTY.md $@; fi
	rm -f $@/cli.mjs $@/node.mjs
	touch $@

$(site)/xterm $(site)/addon-fit: $(site)/%: $(web)/node_modules/%
	rm -rf $@
	mkdir -p $@
	cp $</lib/*.mjs $(wildcard $</css/*.css) $</LICENSE $@
	touch $@

$(site)/index.html $(site)/demo.js $(site)/isolate.js: $(site)/%: src/web/%
	@mkdir -p $(@D)
	cp $< $@

# Alpine's headers and libraries, to compile with.
$(web)/sysroot.stamp: src/web/build.lock $(web)/apk.stamp
	rm -rf $(web)/sysroot
	mkdir -p $(web)/sysroot
	cut -d' ' -f3 $< | while read -r file; do tar -C $(web)/sysroot -xzf "$(web)/apk/$$file" 2>/dev/null || :; done
	@# Where a shared library is missing, the linker would quietly use a static one.
	@test -e $(web)/sysroot/usr/lib/libc.so && test -z "$$(find $(web)/sysroot/usr/lib -maxdepth 1 -name '*.so' -type l ! -exec test -e {} \; -print | tee /dev/stderr)" || { echo 'Libraries are missing. Run make lock.'; exit 1; }
	touch $@

# Homebrew has no wayland-scanner for macOS. Compile it where there is none.
ifeq ($(shell command -v wayland-scanner 2>/dev/null),)
export WAYLAND_SCANNER := $(CURDIR)/$(web)/tools/wayland-scanner
$(web)/demo.stamp: | $(WAYLAND_SCANNER)
endif
$(CURDIR)/$(web)/tools/wayland-scanner: $(web)/dl/wayland.tar.xz
	rm -rf $(web)/wayland
	mkdir -p $(web)/wayland $(@D)
	tar -xJf $< -C $(web)/wayland --strip-components=1
	cd $(web)/wayland && : > config.h && sed 's/@WAYLAND_VERSION[A-Z_]*@/0/' src/wayland-version.h.in > src/wayland-version.h && \
	  cc -O2 -w -I. -Isrc -o $@ src/scanner.c src/wayland-util.c -lexpat

$(web)/demo.stamp: pins.mk src/demo.mk $(wildcard src/*.c src/*.lua src/*.json* src/cross/* src/cross/bin/* src/cross/mac/* src/compat/*/*) $(web)/sysroot.stamp
	$(MAKE) -f src/demo.mk SYSROOT=$(CURDIR)/$(web)/sysroot DEST=$(CURDIR)/$(web)/out/tam-zest
	touch $@

$(web)/out/mkfs.erofs: src/cross/erofs.sh src/cross/cc $(web)/dl/erofs-utils.tar.gz $(web)/sysroot.stamp
	rm -rf $(web)/erofs-utils
	mkdir -p $(web)/erofs-utils $(@D)
	tar -xzf $(web)/dl/erofs-utils.tar.gz -C $(web)/erofs-utils --strip-components=1
	+ZEST=$(CURDIR) SYSROOT=$(CURDIR)/$(web)/sysroot CC=$(CURDIR)/src/cross/cc sh src/cross/erofs.sh $(web)/erofs-utils $(CURDIR)/$@

$(web)/base.stamp: $(addprefix src/web/,guest-base.sh guest-packages.sh pins.mk image.lock) $(web)/apk.stamp $(addprefix $(web)/dl/,alpine.erofs wlandr.tar.gz) | $(web)/node_modules/unkernel
	$(guest) src/web/guest-base.sh image 4 $(image_packages)
	touch $@

# Mesa compiles its drawing code as the demo runs. Run it once and keep the result.
$(web)/out/shaders.tar: $(web)/demo.stamp $(web)/base.stamp $(web)/out/mkfs.erofs | $(web_page) $(server)
	rm -f $@
	$(guest) src/web/guest-pack.sh image 8 draft
	mv $(web)/out/tamlinux.erofs $(site)/tamlinux.erofs
	CHECK_CHROMIUM=1 CHECK_SAVE=$@.new node src/web/check.mjs $(site)
	mv $@.new $@

$(site)/tamlinux.erofs: $(web)/out/shaders.tar $(addprefix src/web/,guest-pack.sh console.sh tam-desktop ready.lua welcome.html chromium-policy.json)
	$(guest) src/web/guest-pack.sh image 8
	mv $(web)/out/packages.txt $(site)/packages.txt
	mv $(web)/out/tamlinux.erofs $@

check:
	+@$(RUN_SESSION) "tam-zest: check" $(MAKE) --no-print-directory -j2 _check

_check: check-desktop check-speed check-serve check-try
check-serve:
	@mkdir -p build
	$(CC) -std=c17 -g -O1 -Wall -Wextra -Wpedantic -Wshadow -fsanitize=address,undefined -o build/serve-test src/web/serve.c
	$(LUA) tests/serve.lua $(CURDIR)/build/serve-test
check-try:
	sh tests/try.sh
check-desktop: $(server)
	CHECK_CHROMIUM=1 node src/web/check.mjs $(site)
check-speed: $(server)
	CHECK_MBIT=50 CHECK_SHOTS=$(web)/shots-50 node src/web/check.mjs $(site)
