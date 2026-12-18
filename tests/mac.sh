#!/bin/sh
set -eu
mkdir -p build
"${CC:-cc}" -std=c17 -Wall -Wextra -Wpedantic -O2 tests/ansi.c -o build/test-ansi
build/test-ansi
prefix=$(mktemp -d)
trap 'rm -rf "$prefix"' EXIT
app="$prefix/Tam Zest.app"
touch "$prefix/unrelated"
make copy-mac PREFIX="$prefix"
codesign --verify --strict "$app"
if test -f "$prefix/.tam-zest-guest/root.ext4"; then
    "$app/Contents/MacOS/tam-zest" --test
fi
make copy-mac PREFIX="$prefix"
if test -f "$prefix/.tam-zest-guest/root.ext4"; then
    "$app/Contents/MacOS/tam-zest" --test
fi
make uninstall PREFIX="$prefix"
test ! -e "$app"
test ! -e "$prefix/.tam-zest-guest"
test -f "$prefix/unrelated"
mkdir "$app"
touch "$app/unrelated"
if make uninstall PREFIX="$prefix"; then exit 1; fi
test -f "$app/unrelated"
if make copy-mac PREFIX="$prefix"; then exit 1; fi
test -f "$app/unrelated"
