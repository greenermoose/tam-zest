#!/bin/sh
set -eu
bin=$1
parent=$(mktemp -d)
export XDG_RUNTIME_DIR=$parent HOME=$parent XDG_CONFIG_HOME=$parent/config XDG_STATE_HOME=$parent/state
unset WAYLAND_DISPLAY DISPLAY TAM_PANE_SOCKET WAYLAND_SOCKET
cleanup() {
    if [ -n "${demo:-}" ]; then kill "$demo" 2>/dev/null || true; wait "$demo" || true; fi
    kill "$host" 2>/dev/null || true
    wait "$host" || true
    rm -rf "$parent"
}
touch "$parent/init.lua"
if command -v grim >/dev/null; then
export ZEST_SHOTS="$PWD/build"
cat > "$parent/init.lua" <<'END'
tp.on("startup", function()
    tp.capture{"sh","-c","sleep 2; exec grim \"$ZEST_SHOTS\"/welcome.png"}
    tp.capture{"sh","-c","sleep 4; exec grim \"$ZEST_SHOTS\"/menu.png"}
    tp.capture{"sh","-c","sleep 6; exec grim \"$ZEST_SHOTS\"/pair.png"}
    tp.capture{"sh","-c","sleep 12; exec grim \"$ZEST_SHOTS\"/browser.png"}
end)
END
fi
(cd "$parent" && exec env LIBGL_ALWAYS_SOFTWARE=1 WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 "$OLDPWD/build/parent" -c "$parent/init.lua") >build/host.log 2>&1 &
host=$!
trap cleanup EXIT
sleep 1
export WAYLAND_DISPLAY=$(find "$parent" -maxdepth 1 -type s -name 'wayland-*' | head -1)
test -n "$WAYLAND_DISPLAY"
"$bin/tam-zest" >build/demo.log 2>&1 &
demo=$!
sleep 2
child=$(readlink "/proc/$demo/cwd")
case "$child" in /tmp/tam-zest-*) ;; *) exit 1;; esac
socket=$(find "$child/tam-pane" -type s |head -1)
test -n "$socket"
msg() { TAM_PANE_SOCKET="$socket" "$bin/tam-pane" msg "$@"; }
msg windows
msg windows | grep tam-last
msg monitors | grep "usable_y=[1-9]"

input() { touch "$parent/$1"; sleep 0.5; }
input go
sleep 1
input terminal
sleep 1
msg windows

test "$(msg windows |grep -c tam-last)" = 2
msg dispatch close
sleep 0.2
outer=$(find "$parent/tam-pane" -type s | head -1)
input tag2
msg tags | grep -w view=2
input tag1
msg tags | grep -w view=1
host_key() { TAM_PANE_SOCKET="$outer" "$bin/tam-pane" msg dispatch send_key "$1"; sleep 0.3; }
host_key Alt+2
msg tags | grep -w view=1
host_key Meta+2
msg tags | grep -w view=2
host_key Meta+1
msg tags | grep -w view=1
before=$(msg monitors)
TAM_PANE_SOCKET="$outer" "$bin/tam-pane" msg dispatch toggle_fullscreen
sleep 0.4
test "$(msg monitors)" != "$before"
if [ "${BROWSER_TEST:-}" = 1 ]; then
    msg dispatch spawn tam-zest browser
    sleep 3
    msg windows | grep app_id=chromium
    if msg windows | grep -q "Local notes"; then exit 1; fi
    msg dispatch spawn env ZEST_TEST_FORM=1 tam-zest browser
    sleep 1
    msg windows | grep "Local notes"
    id=$(msg focused | cut -f3 | cut -d= -f2)
    for key in z e s t; do msg dispatch send_key_if_focused "$id" "$key"; done
    sleep 3
    msg windows | grep "4 characters"
    msg dispatch focus next
    msg focused | grep tam-last
fi
TAM_PANE_SOCKET=$(find "$parent/tam-pane" -type s|head -1)
export TAM_PANE_SOCKET
"$bin/tam-pane" msg dispatch close
sleep 1
test ! -d "$child"
wait "$demo"
demo=
kill -0 "$host"
