# The web server, and the ready-made demo that it can download. make pack
# bundles that demo, and src/web/pins.mk names the file.
PORT ?= 8097
server := build/serve
.PHONY: serve try fetch pack

$(server): src/web/serve.c
	@mkdir -p $(@D)
	$(CC) -std=c17 -O2 -Wall -Wextra -o $@ $<

serve: $(server)
	@$(server) $(site) $(PORT)

try: $(server)
	@$(server) try $(PORT)

fetch: $(server)
	@$(server) fetch

# For whoever publishes the demo. SOURCES.txt names the commit, so everything must be committed.
# The tar file list is sorted by hand: BSD tar on macOS has no --sort=name.
pack:
	@test -z "$$(git status --porcelain)" || { echo 'Commit your changes first.' >&2; exit 1; }
	@test -f $(site)/tamlinux.erofs || { echo 'Run make and make check first.' >&2; exit 1; }
	@{ echo 'Tamlinux browser demo $(shell cat VERSION)'; \
	echo 'Built with make from https://github.com/greenermoose/tam-zest at'; \
	echo '$(shell git describe --always --abbrev=40 --exclude='*' 2>/dev/null)'; \
	echo; echo 'Components, each from https://github.com/greenermoose/NAME:'; \
	sed 's/^/  /' pins.mk; \
	echo; echo 'Other parts:'; grep -E '^(unkernel|wland|wlandr|xterm|addon_fit) = ' src/web/pins.mk | sed 's/^/  /'; \
	echo '  unkernel source: https://github.com/pithings/unkernel'; \
	echo '  wland source: https://github.com/pithings/wland'; \
	echo '  xterm.js source: https://github.com/xtermjs/xterm.js'; \
	echo '  Linux 7.3 source (the kernel in unkernel.wasm, with unkernel'\''s'; \
	echo '  kernel/patches/linux applied): https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.tar.xz'; \
	echo '  BusyBox 1.37.0 source (in the kernel bundle): https://busybox.net/downloads/busybox-1.37.0.tar.bz2'; \
	echo; echo 'Alpine 3.24 packages are listed in packages.txt, with their versions.'; \
	echo 'Their build recipes, which name each source, are at'; \
	echo 'https://gitlab.alpinelinux.org/alpine/aports/-/tree/3.24-stable, and their'; \
	echo 'source archive is at https://distfiles.alpinelinux.org/distfiles/v3.24/'; } > $(site)/SOURCES.txt
	(cd $(site) && find . | LC_ALL=C sort) | tar --no-recursion --owner=0 --group=0 --numeric-owner -cf $(CURDIR)/$(web)/tamlinux-web.tar -C $(site) -T -
	@cd $(web) && sha256sum tamlinux-web.tar && ls -l tamlinux-web.tar
