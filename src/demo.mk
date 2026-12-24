# Runs inside the demo's Linux guest: compile the pinned components and put
# the demo in one folder. The sources are already in build/src.
# make -f src/demo.mk DEST=/folder
ROOT := $(CURDIR)/build/stage
export LIBTAM_PREFIX := $(ROOT)
export ATOM_PREFIX := $(ROOT)
flags := -O2 -g -I$(CURDIR)/src/compat

.PHONY: all
all:
	$(MAKE) -C build/src/libtam PREFIX=$(ROOT) install-core install-dbus install-wire install-keymap install-kms install-tam-session
	$(MAKE) -C build/src/tam-atom PREFIX=$(ROOT) install
	$(MAKE) -C build/src/tam-pane CFLAGS="$(flags)" build/tam-pane
	$(MAKE) -C build/src/tam-last all
	$(MAKE) -C build/src/tam-twig LDFLAGS="-Wl,--wrap=tam_spawn_detached $(CURDIR)/src/menu.c" build/tam-dock
	$(CC) -std=c17 -Wall -Wextra -Wpedantic -O2 src/zest.c -o build/tam-zest
	install -d "$(DEST)/terminfo/t"
	install -m755 build/tam-zest build/src/tam-pane/build/tam-pane build/src/tam-twig/build/tam-dock build/src/tam-last/build/tam-last "$(DEST)"
	install -m644 src/init.lua src/layout.json src/menu.jsonc "$(DEST)"
	install -m644 build/src/tam-last/build/terminfo/t/tam-last* "$(DEST)/terminfo/t"
