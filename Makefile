# Tamlinux in a browser tab. README explains each command.
#   make        build the demo from source
#   make serve  show it at http://localhost:8097
#   make try    download a ready-made demo and show it
#   make check  test the demo in a private headless browser
#   make kernel build the browser kernel from source (Linux only)
#   make clean  remove build/, with all downloads
# Linux rootstocks all provide lua5.5; macOS/Windows toolchains often provide lua.
ifeq ($(origin LUA),undefined)
  LUA := $(if $(shell command -v lua5.5 2>/dev/null),lua5.5,lua)
endif
TIMING ?= 1
export TIMING

MAKE_TIMER  := $(if $(shell $(LUA) "$(CURDIR)/tools/make-timer.lua" session probe true >/dev/null 2>&1 && echo yes),$(LUA) "$(CURDIR)/tools/make-timer.lua",)
RUN_SESSION  = $(if $(MAKE_TIMER),$(MAKE_TIMER) session,sh -c 'shift; exec "$$@"' _)
RUN_STAGE    = $(if $(MAKE_TIMER),$(MAKE_TIMER) run,sh -c 'label=$$1; shift; echo "==> [start] $$label"; "$$@"; status=$$?; if test $$status -eq 0; then echo "==> [done] $$label"; else echo "==> [failed ($$status)] $$label"; fi; exit $$status' _)
RUN_EACH     = $(if $(MAKE_TIMER),$(MAKE_TIMER) each,sh -c 'shift; for c; do sh -c "$$c" || exit 1; done' _)
# Build stages use every CPU, or share the jobs of an outer "make -j".
JOBS        ?= $(shell nproc)
PAR          = $(if $(findstring jobserver,$(MAKEFLAGS)),,-j$(JOBS))

SOURCE ?= https://github.com/greenermoose
repos := libtam tam-atom tam-pane tam-last tam-twig tam-clam \
         tam-moon tam-edit tam-grid tam-view tam-knox tam-keys tam-clif \
         tam-dump tam-file tam-ring tam-math tam-bud tam-alot tam-stem

.PHONY: all clean _clean _sources $(addprefix build/src/,$(repos))
all:
	+@$(RUN_SESSION) "tam-zest: all" $(MAKE) --no-print-directory _build

include pins.mk
include src/web/web.mk

_sources: $(addprefix build/src/,$(repos))
$(addprefix build/src/,$(repos)):
	@set -e; mkdir -p $@; cd $@; test -d .git || git init -q; \
	if ! git cat-file -e '$($(@F))^{commit}' 2>/dev/null; then \
	  git -c maintenance.auto=false -c gc.auto=0 fetch --depth=1 --no-tags '$(SOURCE)/$(@F)' '$($(@F))' || { echo 'Fetch failed. Check connection and retry make.'; exit 1; }; fi; \
	git checkout -q --detach '$($(@F))'; git fsck --no-dangling || { echo 'Damaged source. Run make clean and retry.'; exit 1; }; \
	test -z "$$(git status --porcelain --untracked-files=no)" || { echo 'Changed source. Run make clean and retry.'; exit 1; }

clean:
	+@$(RUN_SESSION) "tam-zest: clean" $(MAKE) --no-print-directory _clean

_clean:
	@$(RUN_STAGE) "Remove build output" rm -rf build
