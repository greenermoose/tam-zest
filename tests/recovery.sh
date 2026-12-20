#!/bin/sh
# Exercise recovery without damaging the actual checkout or using a network.
set -eu
origin=$PWD/build/src
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp pins.mk Makefile "$tmp"
cp -r tools "$tmp"
cd "$tmp"
make check LUA=missing-zest-lua >log 2>&1
grep '\[done\] Check build prerequisites' log
for module in bit ffi; do
    LUA_INIT_5_5="package.preload['$module']=function() error('unavailable') end" \
        make check >log 2>&1
    grep '\[done\] Check build prerequisites' log
done
if make check LUA=missing-zest-lua CC=missing-zest-compiler >log 2>&1; then exit 1; fi
grep 'Missing missing-zest-compiler.*pacman -Syu --needed gcc' log
grep '\[failed (2)\] Check build prerequisites' log
if PKG_CONFIG_LIBDIR="$tmp/empty" make sources >log 2>&1; then exit 1; fi
grep 'Missing egl.*pacman -Syu --needed mesa libglvnd' log
test ! -e build
if make build/src/libtam SOURCE=file://"$tmp"/missing >log 2>&1; then exit 1; fi
grep 'Fetch failed' log
make build/src/libtam SOURCE=file://"$origin"
echo damaged >>build/src/libtam/VERSION
if make build/src/libtam >log 2>&1; then exit 1; fi
grep 'Changed source' log
