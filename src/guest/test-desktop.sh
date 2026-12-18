#!/usr/bin/bash
set -eu
trap 'touch "$HOME/.zest-test-failed"' ERR
bin=$HOME/.local/lib/tam-zest
export PATH="$bin:/usr/bin:/bin"
socket=
for attempt in {1..60}; do
    socket=$(find "$XDG_RUNTIME_DIR/tam-pane" -type s 2>/dev/null | head -1 || true)
    test -n "$socket" && break
    sleep 1
done
test -n "$socket"
export TAM_PANE_SOCKET="$socket"
for attempt in {1..30}; do
    if tam-pane msg windows | grep -q 'tam-last'; then break; fi
    sleep 1
done
tam-pane msg windows | grep tam-last
tam-pane msg monitors | grep 'usable_y=[1-9]'
echo 'Guest uptime and idle memory at desktop:'
cat /proc/uptime
free -m
vmstat 1 5
tam-pane msg dispatch spawn tam-zest browser
for attempt in {1..30}; do
    if tam-pane msg windows | grep -q 'app_id=chromium'; then break; fi
    sleep 1
done
tam-pane msg windows | grep 'app_id=chromium'
if tam-pane msg windows | grep -q 'Local notes'; then exit 1; fi
tam-pane msg dispatch spawn env ZEST_TEST_FORM=1 tam-zest browser
for attempt in {1..30}; do
    if tam-pane msg windows | grep -q 'Local notes'; then break; fi
    sleep 1
done
tam-pane msg windows | grep 'Local notes'
id=$(tam-pane msg focused | cut -f3 | cut -d= -f2)
for key in z e s t; do tam-pane msg dispatch send_key_if_focused "$id" "$key"; done
sleep 2
tam-pane msg windows | grep '4 characters'
tam-pane msg dispatch focus next
tam-pane msg focused | grep tam-last
tam-pane msg dispatch tag view 2
tam-pane msg tags | grep -w view=2
tam-pane msg dispatch tag view 1
tam-pane msg tags | grep -w view=1
renderer=
for pid in $(pgrep -u "$USER" chromium); do
    if tr '\0' ' ' < "/proc/$pid/cmdline" | grep -q -- '--type=renderer'; then
        renderer=$pid
        break
    fi
done
test -n "$renderer"
grep -E '^Seccomp:[[:space:]]*2$' "/proc/$renderer/status"
grep -E '^NoNewPrivs:[[:space:]]*1$' "/proc/$renderer/status"
touch "$HOME/.zest-test-passed"
# Wait for the test service to report the result before leaving the desktop.
for attempt in {1..10}; do
    test -f /run/zest-test-reported && break
    sleep 1
done
test -f /run/zest-test-reported
tam-pane msg dispatch quit
