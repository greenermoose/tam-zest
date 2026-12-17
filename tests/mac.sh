#!/bin/sh
set -eu
prefix=$(mktemp -d)
trap 'rm -rf "$prefix"' EXIT
app="$prefix/Tam Zest.app"
touch "$prefix/unrelated"
make install PREFIX="$prefix"
codesign --verify --strict "$app"
make install PREFIX="$prefix"
make uninstall PREFIX="$prefix"
test ! -e "$app"
test -f "$prefix/unrelated"
mkdir "$app"
touch "$app/unrelated"
if make uninstall PREFIX="$prefix"; then exit 1; fi
test -f "$app/unrelated"
if make install PREFIX="$prefix"; then exit 1; fi
test -f "$app/unrelated"
