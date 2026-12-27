# The browser demo (see README.md). make leaves a folder to serve in
# build/web/site.
include src/web/pins.mk
web := build/web
JOBS ?= $(shell getconf _NPROCESSORS_ONLN)
site := $(web)/site
guest := node src/web/guest-run.mjs $(web)
web_page := $(addprefix $(site)/,index.html demo.js isolate.js unkernel wland xterm addon-fit)
include src/web/try.mk
.PHONY: _build need lock kernel _kernel check _check check-desktop check-speed check-serve check-try check-prerequisites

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

# make kernel: build unkernel's WebAssembly kernel from the source of the
# pinned release, running the same steps its setup.sh runs up to the
# bundle (zig build, the up and SMP kernels, the data disk, the base
# initramfs, the bundle) but not its distro images or guest Vulkan,
# which this demo does not use and whose pinned downloads rot as Alpine
# drops old packages. Linux only (unkernel builds its kernel there),
# and never part of make. The built bundle replaces the downloaded
# unkernel.wasm in the unpacked release folder, so make check and the
# guest runner then use it; make clean restores the download. One
# pinned download does rot already: the base initramfs's busybox-static
# apk, which Alpine deletes when it supersedes it. When the pinned URL
# is gone, the recipe fetches the current busybox-static from the same
# Alpine release and re-pins it in the cloned tree (build/ only).
# Zig 0.16.0 is fetched into build/tools (hash checked), and its caches
# stay in build/ too. The other tools setup.sh needs (cmake, ninja, bc,
# the LLVM tools) are the reader's to install; --check names any missing.
# Clang matters: this release does not compile with clang 23, which
# rejects a static-after-extern declaration in its patched kernel header
# (22 is upstream's tested version), so /usr/lib/llvm22/bin, when present,
# goes first in PATH for the kernel build only.
kernel_tree := build/kernel-src/unkernel
kernel_bundle := $(kernel_tree)/vendor/build/bundle
ifeq ($(shell uname -m),aarch64)
zig_name := zig-aarch64-linux-$(zig_version)
zig_sha256 := $(zig_aarch64_sha256)
else
zig_name := zig-x86_64-linux-$(zig_version)
zig_sha256 := $(zig_x86_64_sha256)
endif
zig_tarball := $(zig_name).tar.xz
zig := build/tools/$(zig_name)/zig
kernel_env = PATH=/usr/lib/llvm22/bin:$$PATH ZIG=$(CURDIR)/$(zig) ZIG_GLOBAL_CACHE_DIR=$(CURDIR)/build/zig-global-cache ZIG_LOCAL_CACHE_DIR=$(CURDIR)/build/zig-local-cache

kernel:
	+@$(RUN_SESSION) "tam-zest: kernel" $(MAKE) --no-print-directory _kernel

_kernel: $(web)/node_modules/unkernel
	@test "$$(uname -s)" = Linux || { echo 'make kernel needs Linux (see README).' >&2; exit 1; }
	@set -e; if test ! -d $(kernel_tree)/.git; then git clone --depth 1 --branch '$(notdir $(unkernel))' $(unkernel_repo) $(kernel_tree); fi; \
	test "`git -C $(kernel_tree) rev-parse HEAD`" = '$(unkernel_commit)' || { echo 'Kernel source is not the pinned release. Run make clean and retry.' >&2; exit 1; }
	@set -e; if test ! -x $(zig); then mkdir -p build/tools; \
	curl -fL --retry 2 -o build/tools/$(zig_tarball) https://ziglang.org/download/$(zig_version)/$(zig_tarball); \
	echo '$(zig_sha256)  build/tools/$(zig_tarball)' | sha256sum --check --status - || { echo 'Zig download does not match its hash in pins.mk.' >&2; exit 1; }; \
	tar -xJf build/tools/$(zig_tarball) -C build/tools; fi
	@mkdir -p build/zig-global-cache build/zig-local-cache
	@$(RUN_STAGE) "Check the kernel build tools" sh -c 'cd $(kernel_tree) && $(kernel_env) ./setup.sh --check'
	@set -e; cd $(kernel_tree); . guest/base/pins.sh; \
	if test -f vendor/downloads/$$BUSYBOX_STATIC_APK && echo "$$BUSYBOX_STATIC_SHA256  vendor/downloads/$$BUSYBOX_STATIC_APK" | sha256sum -c --status 2>/dev/null; then :; \
	elif curl -fsI "$$BUSYBOX_STATIC_URL" >/dev/null 2>&1; then :; \
	else echo "Pinned busybox-static is gone from Alpine; using the current one from v$$BUSYBOX_ALPINE."; \
	v=$$(curl -fs https://dl-cdn.alpinelinux.org/alpine/v$$BUSYBOX_ALPINE/main/aarch64/APKINDEX.tar.gz | tar -xzOf - APKINDEX | awk '$$0=="P:busybox-static"{f=1} f&&/^V:/{print substr($$0,3); exit}'); \
	test -n "$$v"; apk="busybox-static-$$v.apk"; mkdir -p vendor/downloads; \
	curl -fL --retry 3 -o vendor/downloads/$$apk https://dl-cdn.alpinelinux.org/alpine/v$$BUSYBOX_ALPINE/main/aarch64/$$apk; \
	sha=$$(sha256sum vendor/downloads/$$apk | cut -d' ' -f1); \
	sed -i "s/^BUSYBOX_STATIC_APK=.*/BUSYBOX_STATIC_APK=\"$$apk\"/" guest/base/pins.sh; \
	sed -i "s/^BUSYBOX_STATIC_SHA256=.*/BUSYBOX_STATIC_SHA256=$$sha/" guest/base/pins.sh; fi
	@$(RUN_STAGE) "Build the kwemu library" sh -c 'cd $(kernel_tree) && $(kernel_env) $(CURDIR)/$(zig) build -Dkwemu-jit=true'
	@$(RUN_STAGE) "Build the kernel (about 12 minutes)" sh -c 'cd $(kernel_tree) && $(kernel_env) ./kernel/build.sh kernel && $(kernel_env) ./kernel/build.sh smp'
	@$(RUN_STAGE) "Build the data disk template" sh -c 'cd $(kernel_tree) && $(kernel_env) ./kernel/build.sh datadisk || true'
	@$(RUN_STAGE) "Bundle the base initramfs" sh -c 'cd $(kernel_tree) && KW_SMP=1 $(kernel_env) ./kernel/build.sh base'
	@set -e; test -f $(kernel_bundle)/unkernel.wasm; cp $(kernel_bundle)/*.wasm $(web)/node_modules/unkernel/dist/; \
	touch $(web)/node_modules/unkernel; rm -rf $(site)/unkernel
	@$(MAKE) --no-print-directory $(site)/unkernel
	@echo 'Built kernel installed. Try it with: make check'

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
$(web)/out/shaders.tar: $(web)/demo.stamp $(web)/base.stamp $(web)/out/mkfs.erofs src/web/guest-pack.sh | $(web_page) $(server)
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
	+@$(RUN_SESSION) "tam-zest: check" $(MAKE) --no-print-directory -k -j2 _check

_check: check-desktop check-speed check-serve check-try check-prerequisites
check-prerequisites:
	$(LUA) tests/web-check.lua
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
