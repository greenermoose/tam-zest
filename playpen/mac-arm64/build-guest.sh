#!/bin/sh
# Run inside the disposable Arch Linux ARM guest from the tam-zest checkout.
set -eu
test "$(uname -m)" = aarch64
test "$(id -u)" -ne 0
root=$PWD/build/stage
export LIBTAM_PREFIX="$root" ATOM_PREFIX="$root"
patch=$PWD/playpen/mac-arm64/software-kms.patch

# Remove the exact trial patch before the existing clean-source check so
# this manual build can be retried on the same guest.
if test -d build/src/tam-pane/.git &&
    git -C build/src/tam-pane apply --reverse --check "$patch" 2>/dev/null; then
    git -C build/src/tam-pane apply --reverse "$patch"
fi
make sources
if test "${TAM_ZEST_SOFTWARE_KMS:-0}" = 1; then
    git -C build/src/tam-pane apply "$patch"
fi
make -j4 -C build/src/libtam PREFIX="$root" \
    install-core install-dbus install-wire install-keymap install-kms install-tam-session
make -j4 -C build/src/tam-atom PREFIX="$root" install
# The physical virtual display uses tam-pane's KMS path, without the WSL window wrapper.
make -j4 -C build/src/tam-pane CFLAGS="-O2 -g -I$PWD/src/compat" build/tam-pane
make -j4 -C build/src/tam-last all
make -j4 -C build/src/tam-twig -W VERSION \
    LDFLAGS="-Wl,--wrap=tam_spawn_detached $PWD/src/menu.c" build/tam-dock
make build/tam-zest
make copy-demo
