# The browser demo (see README.md). make web leaves a folder to serve in
# build/web/site.
include src/web/pins.mk
web := build/web
site := $(web)/site
guest := node src/web/guest-run.mjs $(web)
web_page := $(addprefix $(site)/,index.html demo.js isolate.js unkernel wland)
.PHONY: web _web web-need web-parts web-check _web-check web-serve

web:
	+@$(RUN_SESSION) "tam-zest: web" $(MAKE) --no-print-directory _web

_web: web-need
	@$(RUN_STAGE) "Fetch pinned sources" $(MAKE) --no-print-directory _sources-run
	@$(RUN_STAGE) "Fetch unkernel, wland and Debian" $(MAKE) --no-print-directory $(web_page) $(web)/dl/debian.erofs
	@$(RUN_STAGE) "Build for ARM64 and stage Debian" $(MAKE) --no-print-directory -j2 $(web)/out/tam-zest-arm64.tar $(web)/base.stamp
	@$(RUN_STAGE) "Save compiled drawing code" $(MAKE) --no-print-directory $(web)/out/shaders.tar
	@$(RUN_STAGE) "Write the disk image" $(MAKE) --no-print-directory $(site)/tamlinux.erofs
	@echo "Ready in $(site). Try it with: make web-serve"

web-need:
	@for t in git curl tar sha256sum node chromium; do command -v "$$t" >/dev/null || { echo "Missing $$t (see src/web/README.md)." >&2; exit 1; }; done
	@node -e 'process.exit(parseInt(process.versions.node) < 24 ? 1 : 0)' || { echo 'Node 24.20 or later is required.' >&2; exit 1; }

$(web)/dl/unkernel.tgz: url = $(unkernel)/unkernel.tgz
$(web)/dl/debian.erofs: url = $(unkernel)/debian.erofs
$(web)/dl/wland.tgz: url = $(wland)
$(web)/dl/%: src/web/SHA256SUMS
	@mkdir -p $(@D)
	@check() { (cd $(@D) && grep ' $*$$' $(CURDIR)/$< | sha256sum --check --status -); }; \
	if ! check; then curl -fL --retry 2 -o $@ '$(url)' && check || { rm -f $@; echo '$* could not be fetched, or does not match SHA256SUMS.' >&2; exit 1; }; fi
	@touch $@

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

$(site)/index.html $(site)/demo.js $(site)/isolate.js: $(site)/%: src/web/%
	@mkdir -p $(@D)
	cp $< $@

# The guest reads sources as tar files: five components at their pins, and this one.
$(web)/src/%.tar: pins.mk
	@mkdir -p $(@D)
	git -C build/src/$* archive -o $(CURDIR)/$@.new $($*)
	mv $@.new $@
$(web)/src/tam-zest.tar: Makefile pins.mk VERSION $(wildcard src/*.* src/compat/*/*)
	@mkdir -p $(@D)
	tar -cf $@ --exclude=src/web --exclude=src/mac Makefile pins.mk VERSION src tools

$(web)/out/tam-zest-arm64.tar: src/web/guest-build.sh src/web/guest-cc.sh $(patsubst %,$(web)/src/%.tar,tam-zest $(repos)) | $(web)/node_modules/unkernel $(web)/dl/debian.erofs
	$(guest) src/web/guest-build.sh build 8 $(debian)

$(web)/base.stamp: src/web/guest-base.sh src/web/pins.mk $(web)/dl/debian.erofs | $(web)/node_modules/unkernel
	$(guest) src/web/guest-base.sh image 4 $(debian)
	touch $@

# Mesa compiles its drawing code as the demo runs. Run it once and keep the result.
$(web)/out/shaders.tar: $(web)/out/tam-zest-arm64.tar $(web)/base.stamp | $(web_page)
	rm -f $@
	$(guest) src/web/guest-pack.sh image 8 draft
	mv $(web)/out/tamlinux.erofs $(site)/tamlinux.erofs
	CHECK_CHROMIUM=1 CHECK_SAVE=$@.new node src/web/check.mjs $(site)
	mv $@.new $@

$(site)/tamlinux.erofs: $(web)/out/shaders.tar $(addprefix src/web/,guest-pack.sh ready.lua welcome.html chromium-policy.json)
	$(guest) src/web/guest-pack.sh image 8
	mv $(web)/out/packages.txt $(site)/packages.txt
	mv $(web)/out/tamlinux.erofs $@

web-check:
	+@$(RUN_SESSION) "tam-zest: web-check" $(MAKE) --no-print-directory -j2 _web-check

.PHONY: web-check-desktop web-check-speed web-check-try
_web-check: web-check-desktop web-check-speed web-check-try
web-check-try:
	sh tests/web-try.sh
web-check-desktop:
	CHECK_CHROMIUM=1 node src/web/check.mjs $(site)
web-check-speed:
	CHECK_MBIT=50 CHECK_SHOTS=$(web)/shots-50 node src/web/check.mjs $(site)

web-serve:
	@node src/web/serve.mjs $(site) $(PORT)

include src/web/try.mk
