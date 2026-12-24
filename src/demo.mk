# Compile the pinned components for the demo's ARM64 Linux, on this computer,
# and put the demo in one folder. The sources are already in build/src.
# make -f src/demo.mk DEST=/folder SYSROOT=/folder
export ZEST := $(CURDIR)
export SYSROOT
export LIBTAM_PREFIX := $(CURDIR)/build/stage
export ATOM_PREFIX := $(LIBTAM_PREFIX)
export PKG_CONFIG := $(CURDIR)/src/cross/pkg-config
cross := $(CURDIR)/src/cross/cc
# -w: the components have their own checks for warnings.
part = $(MAKE) -s -C build/src/$(1) CC="$(cross) -w" MAKE_TIMER="$(CURDIR)/src/cross/timer"
flags := -O2 -g -I$(CURDIR)/src/compat

.PHONY: all
all:
	+$(call part,libtam) PREFIX=$(LIBTAM_PREFIX) install-core install-dbus install-wire install-keymap install-kms install-tam-session
	+$(call part,tam-atom) PREFIX=$(ATOM_PREFIX) install
	+$(call part,tam-pane) CFLAGS="$(flags)" build/tam-pane
	+$(call part,tam-last) all
	+$(call part,tam-clam) build/tam-clam
	rm -f build/src/tam-twig/build/tam-dock # its Makefile does not know menu.c
	+$(call part,tam-twig) LDFLAGS="-Wl,--wrap=tam_spawn_detached $(CURDIR)/src/menu.c" build/tam-dock
	$(cross) -std=c17 -Wall -Wextra -Wpedantic -O2 src/zest.c -o build/tam-zest
	rm -rf "$(DEST)"
	mkdir -p "$(DEST)/terminfo/t"
	install -m755 build/tam-zest build/src/tam-pane/build/tam-pane build/src/tam-twig/build/tam-dock build/src/tam-last/build/tam-last build/src/tam-clam/build/tam-clam "$(DEST)"
	install -m644 src/init.lua src/layout.json src/menu.jsonc "$(DEST)"
	install -m644 build/src/tam-last/build/terminfo/t/tam-last* "$(DEST)/terminfo/t"
