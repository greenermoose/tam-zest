# Compile the pinned components for the demo's ARM64 Linux, on this computer,
# and put the demo in one folder. The sources are already in build/src.
# make -f src/demo.mk DEST=/folder SYSROOT=/folder
export ZEST := $(CURDIR)
export SYSROOT
export LIBTAM_PREFIX := $(CURDIR)/build/stage
export ATOM_PREFIX := $(LIBTAM_PREFIX)
export ZEST_PKG_CONFIG := $(shell command -v pkg-config 2>/dev/null)
export PKG_CONFIG := $(CURDIR)/src/cross/bin/pkg-config
export PATH := $(CURDIR)/src/cross/bin:$(PATH)
ifeq ($(shell uname -s),Darwin)
export PATH := $(CURDIR)/src/cross/mac:$(PATH)
endif
cross := $(CURDIR)/src/cross/cc
# -w: the components have their own checks for warnings.
part = $(MAKE) -s -C build/src/$(1) CC="$(cross) -w" MAKE_TIMER="$(CURDIR)/src/cross/timer"
# macOS has make 3.81, which does not know "private". tam-pane uses it to keep
# a setting from other files, and the files built here do not need that.
old_make := sed 's/: private /: /'
flags := -O2 -g -I$(CURDIR)/src/compat
# The other C programs install themselves here, as they would on a computer.
# guest-pack.sh copies this folder into the image.
extra := $(dir $(DEST))extra
programs := tam-moon tam-edit tam-grid tam-view tam-knox tam-keys tam-clif \
            tam-dump tam-file tam-ring tam-math
# tam-stem commands kept for the demo (BD04, see P05). The rest need a
# network, hardware, a package manager, a system service, or a program
# the demo does not have; README names the kinds.
stem_scripts := tam-browser-command tam-cmd-present tam-cmd-terminal-cwd \
  tam-default-editor tam-font-current tam-font-list tam-hook \
  tam-launch-or-focus tam-prompt tam-settings-preserve tam-show-done \
  tam-show-logo tam-system-stats tam-toggle tam-toggle-enabled \
  tam-toggle-idle

.PHONY: all
all:
# make 3.81 takes the first pattern rule that fits, so libtam's render files
# get its core rule, which does not make their folder.
	mkdir -p build/src/libtam/build/render
	+$(call part,libtam) PREFIX=$(LIBTAM_PREFIX) install-core install-dbus install-wire install-keymap install-kms install-tam-session install-render
	+$(call part,tam-atom) PREFIX=$(ATOM_PREFIX) install
	+$(old_make) build/src/tam-pane/Makefile | $(call part,tam-pane) -f - CFLAGS="$(flags)" build/tam-pane
	+$(call part,tam-last) all
	+$(call part,tam-clam) build/tam-clam
	rm -f build/src/tam-twig/build/tam-dock # its Makefile does not know menu.c
	+$(call part,tam-twig) LDFLAGS="-Wl,--wrap=tam_spawn_detached $(CURDIR)/src/menu.c" build/tam-dock
	$(cross) -std=c17 -Wall -Wextra -Wpedantic -O2 src/zest.c -o build/tam-zest
	rm -rf "$(DEST)"
	mkdir -p "$(DEST)/terminfo/t"
	install -m755 build/tam-zest build/src/tam-pane/build/tam-pane build/src/tam-twig/build/tam-dock build/src/tam-last/build/tam-last build/src/tam-clam/build/tam-clam "$(DEST)"
	install -m644 src/init.lua src/layout.json src/menu.jsonc "$(DEST)"
# tic names this folder t on Linux and 74 on macOS.
	install -m644 build/src/tam-last/build/terminfo/*/tam-last* "$(DEST)/terminfo/t"
	rm -rf "$(extra)"
	+set -e; for p in $(programs); do $(call part,$$p) PREFIX=/usr DESTDIR="$(extra)" install; done
# tam (BD02): build the command, assemble tam-alot's pages, install
# the layout. The file targets avoid tam-bud's own sub-makes, which re-read
# its Makefile and would fail on "private" under make 3.81. Leave out what
# installs or updates Tamlinux: tam-upgrade and lib/tamlinux/grow.
	+$(old_make) build/src/tam-bud/Makefile | $(call part,tam-bud) -f - LUA=$(LUA) build/tam
	+$(LUA) build/src/tam-bud/tools/assemble-corpus.lua --alot build/src/tam-alot --output build/src/tam-bud/build/install-guide
	+$(old_make) build/src/tam-bud/Makefile | $(call part,tam-bud) -f - PREFIX=/usr DESTDIR="$(extra)" _install-layout
	rm -f "$(extra)/usr/bin/tam-upgrade"
	rm -rf "$(extra)/usr/lib/tamlinux/grow"
# tam-stem commands (BD04): tam-open is the one native command kept.
# Install only the kept ones: tam-stem's own install-commands would
# build every native command.
	+$(call part,tam-stem) -C src/commands/tam-open install PREFIX=/usr DESTDIR="$(extra)"
	+set -e; for p in $(stem_scripts); do $(MAKE) -s -C build/src/tam-stem/src/commands/$$p install PREFIX=/usr DESTDIR="$(extra)"; done
# The Lua modules the stem scripts require (tam-settings-preserve looks
# in /usr/share/tamlinux/lua), and lua5.5/lua names for their shebangs.
# tam-moon is the demo's Lua.
	+$(call part,libtam) PREFIX=/usr DESTDIR="$(extra)" install-lua
	ln -sf tam-moon "$(extra)/usr/bin/lua"
	ln -sf tam-moon "$(extra)/usr/bin/lua5.5"
