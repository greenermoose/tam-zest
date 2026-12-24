# Try the browser demo without building it: make try downloads a build
# that make pack bundled. src/web/pins.mk names the file.
PORT ?= 8097
ready_site := $(web)/ready/$(ready_sha256)
.PHONY: try ready-site pack

try: ready-site
	@echo 'Press Ctrl+C here to stop.'
	@node src/web/serve.mjs $(ready_site) $(PORT)

ready-site:
	@for t in curl tar sha256sum node; do command -v "$$t" >/dev/null || { echo "Missing $$t (see src/web/README.md)." >&2; exit 1; }; done
	@test -n '$(ready_sha256)' || { echo 'No ready-made demo has been published yet. To build it, run: make' >&2; exit 1; }
	@$(MAKE) -s --no-print-directory $(ready_site)/index.html

# The folder is named after the checksum, so a new one is never mixed with an old one.
$(ready_site)/index.html:
	@set -e; rm -rf $(web)/ready; mkdir -p $(web)/ready/new; \
	echo 'Downloading the ready-made demo (about 350 MB).'; \
	file=$(web)/ready/download.tar; \
	curl -fL --retry 2 -o "$$file" '$(ready)' || { echo 'The download failed. Check the connection and run make try again.' >&2; exit 1; }; \
	echo '$(ready_sha256)  '"$$file" | sha256sum --check --status - || { rm -f "$$file"; echo 'The download does not match its checksum, so it was deleted. Run make try again.' >&2; exit 1; }; \
	tar -xf "$$file" -C $(web)/ready/new; rm -f "$$file"; \
	touch $(web)/ready/new/index.html; mv $(web)/ready/new $(ready_site)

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
