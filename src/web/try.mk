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
	echo; echo 'Alpine 3.24 packages are listed in packages.txt. Their build recipes, which'; \
	echo 'name the sources, are at'; \
	echo 'https://gitlab.alpinelinux.org/alpine/aports/-/tree/3.24-stable'; } > $(site)/SOURCES.txt
	tar --sort=name --owner=0 --group=0 --numeric-owner -cf $(web)/tamlinux-web.tar -C $(site) .
	@cd $(web) && sha256sum tamlinux-web.tar && ls -l tamlinux-web.tar
