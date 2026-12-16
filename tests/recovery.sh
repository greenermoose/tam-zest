#!/bin/sh
# Exercise recovery without damaging the actual checkout or using a network.
set -eu
origin=$PWD/build/src
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp pins.mk Makefile "$tmp"
cd "$tmp"
if make check CC=missing-zest-compiler >log 2>&1; then exit 1; fi
grep 'Missing missing-zest-compiler' log
if make build/src/libtam SOURCE=file://"$tmp"/missing >log 2>&1; then exit 1; fi
grep 'Fetch failed' log
make build/src/libtam SOURCE=file://"$origin"
echo damaged >>build/src/libtam/VERSION
if make build/src/libtam >log 2>&1; then exit 1; fi
grep 'Changed source' log
