ifeq ($(shell uname -s),Darwin)
include src/mac/Makefile
else
include pins.mk
PREFIX ?= $(HOME)/.local
ROOT := $(CURDIR)/build/stage
SOURCE ?= https://github.com/greenermoose
repos := libtam tam-atom tam-pane tam-last tam-twig
flags := -std=c17 -Wall -Wextra -Wpedantic -O2
window_flags := -D_POSIX_C_SOURCE=200809L -DTP_NATIVE_PRODUCTION -Ibuild/stage/include -Ibuild/src/tam-pane/include -Ibuild/src/tam-pane/src/backend
export LIBTAM_PREFIX := $(ROOT)
export ATOM_PREFIX := $(ROOT)
.PHONY: all check sources desktop install test uninstall clean
all: desktop build/tam-zest

check:
	@for t in git make $(firstword $(CC)) pkg-config tic wayland-scanner; do command -v "$$t" >/dev/null || { echo "Missing $$t. See README setup."; exit 1; }; done
	@pkg-config --print-errors --exists egl glesv2 gbm libinput dbus-1 wayland-client gio-unix-2.0 gdk-pixbuf-2.0 || { echo 'Install development packages listed in README.'; exit 1; }
	@echo 'Checking five Tamlinux sources (about 5 MB of Git data, plus distro packages installed separately).'

sources: $(addprefix build/src/,$(repos))
.PHONY: $(addprefix build/src/,$(repos))
$(addprefix build/src/,$(repos)): check
	@set -e; mkdir -p $@; cd $@; test -d .git || git init -q; \
	if ! git cat-file -e '$($(@F))^{commit}' 2>/dev/null; then \
	  git fetch --depth=1 --no-tags '$(SOURCE)/$(@F)' '$($(@F))' || { echo 'Fetch failed. Check connection and retry make.'; exit 1; }; fi; \
	git checkout -q --detach '$($(@F))'; git fsck --no-dangling || { echo 'Damaged source. Run make clean and retry.'; exit 1; }; \
	test -z "$$(git status --porcelain --untracked-files=no)" || { echo 'Changed source. Run make clean and retry.'; exit 1; }

desktop: build/desktop.stamp

build/desktop.stamp: src/window.c src/menu.c pins.mk src/compat/drm/drm_fourcc.h | sources
	$(MAKE) -C build/src/libtam PREFIX=$(ROOT) install-core install-dbus install-wire install-keymap install-kms install-tam-session
	$(MAKE) -C build/src/tam-atom PREFIX=$(ROOT) install
	$(CC) $(flags) $(window_flags) -c src/window.c -o build/window.o
	$(MAKE) -C build/src/tam-pane -W src/main.c LDFLAGS="-Wl,--wrap=tp_nested_seat_event,--wrap=tp_nested_backend_create $(CURDIR)/build/window.o" CFLAGS="-O2 -g -I$(CURDIR)/src/compat" build/tam-pane
	$(MAKE) -C build/src/tam-last all
	$(MAKE) -C build/src/tam-twig -W VERSION LDFLAGS="-Wl,--wrap=tam_spawn_detached $(CURDIR)/src/menu.c" build/tam-dock
	touch $@

build/tam-zest: src/zest.c
	mkdir -p build
	$(CC) $(flags) $< -o $@

clean:
	rm -rf build

demo := $(PREFIX)/lib/tam-zest
link := $(PREFIX)/bin/tam-zest
install: all
	@$(MAKE) --no-print-directory copy-demo

.PHONY: copy-demo
copy-demo:
	@test ! -L "$(demo)" && { test ! -e "$(demo)" || test -f "$(demo)/manifest"; } || { echo "Existing directory at $(demo)"; exit 1; }
	@test "$$(readlink "$(link)")" = "$(demo)/tam-zest" || { test ! -e "$(link)" && test ! -L "$(link)"; }
	install -d "$(PREFIX)/bin" "$(demo)/terminfo/t"
	install -m755 build/tam-zest build/src/tam-pane/build/tam-pane build/src/tam-twig/build/tam-dock build/src/tam-last/build/tam-last "$(demo)"
	install -m644 src/init.lua src/layout.json src/form.html src/menu.jsonc "$(demo)"
	install -m644 build/src/tam-last/build/terminfo/t/tam-last* "$(demo)/terminfo/t"
	cd "$(demo)" && sha256sum tam-zest tam-pane tam-last tam-dock init.lua layout.json form.html menu.jsonc terminfo/t/tam-last terminfo/t/tam-last-direct > manifest
	ln -sfn "$(demo)/tam-zest" "$(link)"
	@echo "Start with $(link)"

uninstall:
	@if test "$$(readlink "$(link)")" = "$(demo)/tam-zest"; then unlink "$(link)"; fi
	@if test ! -L "$(demo)" && test -f "$(demo)/manifest"; then \
	cd "$(demo)" && sha256sum -c --quiet manifest && \
	if grep -Fq "  layout.json" manifest; then rm layout.json; fi && \
	rm tam-zest tam-pane tam-last tam-dock init.lua form.html menu.jsonc terminfo/t/tam-last terminfo/t/tam-last-direct manifest && \
	{ rmdir terminfo/t terminfo && rmdir "$(demo)" || echo "Additional files remain in $(demo)"; }; fi
	@echo 'Distro packages and build/ remain. Run make clean to remove build/.'

test: all
	$(CC) $(flags) $(window_flags) tests/window.c build/stage/lib/libtam-wire.a build/stage/lib/libtam.a -o build/test-window
	build/test-window
	sh tests/recovery.sh
	$(MAKE) -C build/src/tam-pane CFLAGS="-O2 -g -I$(CURDIR)/src/compat" -f ../../../tests/parent.mk ../../parent
	@set -e; prefix=$$(mktemp -d); trap 'rm -rf "$$prefix"' EXIT; \
	$(MAKE) copy-demo PREFIX="$$prefix"; $(MAKE) copy-demo PREFIX="$$prefix"; \
	if env WAYLAND_DISPLAY=/no/such/zest-socket "$$prefix/bin/tam-zest"; then exit 1; fi; \
	timeout 40 sh tests/nested.sh "$$prefix/lib/tam-zest"; \
	touch "$$prefix/bin/unrelated"; $(MAKE) uninstall PREFIX="$$prefix"; \
	test -f "$$prefix/bin/unrelated" && test ! -e "$$prefix/lib/tam-zest" && test ! -L "$$prefix/bin/tam-zest"

endif
