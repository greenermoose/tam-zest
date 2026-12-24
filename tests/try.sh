#!/bin/sh
# make try with a small stand-in for the demo: a good download, no second
# download, a damaged file, a missing file and no published checksum.
set -eu
d=$(mktemp -d)
trap 'rm -rf "${d:?}"' EXIT
mkdir -p "$d/tree/src" "$d/site"
cp Makefile pins.mk VERSION "$d/tree/"
cp -R src/web "$d/tree/src/"
echo demo > "$d/site/index.html"
tar -cf "$d/demo.tar" -C "$d/site" .
sum=$(sha256sum "$d/demo.tar" | cut -d' ' -f1)
# Nobody who runs make try should need Node, so notice if anything calls it.
mkdir "$d/bin"
printf '#!/bin/sh\ntouch "%s/node-ran"\nexit 1\n' "$d" > "$d/bin/node"
chmod +x "$d/bin/node"
try() { TIMING=0 PATH="$d/bin:$PATH" make --no-print-directory -C "$d/tree" fetch "$@" > "$d/log" 2>&1; }
fail() { echo "try: $1" >&2; cat "$d/log" >&2; exit 1; }
page=$d/tree/build/web/ready/$sum/index.html

try "ready=file://$d/demo.tar" "ready_sha256=$sum" || fail 'a good file was refused'
test "$(cat "$page")" = demo || fail 'the page is missing'
try 'ready=file:///no/such/file' "ready_sha256=$sum" || fail 'it downloaded the same file twice'

rm -rf "$d/tree/build"
echo damaged >> "$d/demo.tar"
if try "ready=file://$d/demo.tar" "ready_sha256=$sum"; then fail 'a damaged file was accepted'; fi
grep -q 'does not match its checksum' "$d/log" || fail 'no message about the checksum'
test ! -e "$page" || fail 'a damaged file was unpacked'
if try 'ready=file:///no/such/file' "ready_sha256=$sum"; then fail 'a missing file was accepted'; fi
grep -q 'The download failed' "$d/log" || fail 'no message about the download'
if try ready_sha256=; then fail 'it ran without a checksum'; fi
grep -q 'run: make' "$d/log" || fail 'no advice when nothing is published'
test ! -e "$d/node-ran" || fail 'it ran Node'
echo 'try passed'
