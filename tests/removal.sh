#!/bin/sh
# Every failed removal must preserve the launcher and all installed files.
set -eu
prefix=$1
demo=$prefix/lib/tam-zest
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp "$demo/manifest" "$tmp/manifest"
cp "$demo/tam-zest" "$tmp/tam-zest"

expect_failure() {
    cp -a "$prefix" "$tmp/before"
    if make uninstall PREFIX="$prefix" >"$tmp/log" 2>&1; then
        cat "$tmp/log"
        exit 1
    fi
    grep 'Cannot uninstall:' "$tmp/log"
    diff -r --no-dereference "$tmp/before" "$prefix"
    test "$(readlink "$prefix/bin/tam-zest")" = "$demo/tam-zest"
    rm -rf "$tmp/before"
}

rm "$demo/manifest"
expect_failure
printf 'malformed\n' > "$demo/manifest"
expect_failure
sed '/  layout\.json$/d' "$tmp/manifest" > "$demo/manifest"
expect_failure
sed '$d' "$tmp/manifest" > "$demo/manifest"
expect_failure
cp "$tmp/manifest" "$demo/manifest"
printf 'extra\n' >> "$demo/manifest"
expect_failure
cp "$tmp/manifest" "$demo/manifest"
printf 'changed\n' >> "$demo/tam-zest"
expect_failure
cp "$tmp/tam-zest" "$demo/tam-zest"
mv "$demo/tam-pane" "$tmp/tam-pane"
expect_failure
mv "$tmp/tam-pane" "$demo/tam-pane"
touch "$prefix/bin/unrelated" "$demo/unrelated"
make uninstall PREFIX="$prefix"
test -f "$prefix/bin/unrelated"
test -f "$demo/unrelated"
test ! -L "$prefix/bin/tam-zest"
test "$(find "$demo" -type f | wc -l)" -eq 1
rm "$demo/unrelated"
rmdir "$demo"

# Older installs did not include layout.json. Remove them too.
make copy-demo PREFIX="$prefix"
rm "$demo/layout.json"
sed -i '/  layout\.json$/d' "$demo/manifest"
make uninstall PREFIX="$prefix"
test ! -e "$demo"
test ! -L "$prefix/bin/tam-zest"
test -f "$prefix/bin/unrelated"
make uninstall PREFIX="$prefix"
