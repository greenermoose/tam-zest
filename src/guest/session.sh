#!/usr/bin/bash
set -eu
export TAM_ZEST_SOFTWARE_KMS=1
if grep -qw 'zest.test=1' /proc/cmdline; then
    /usr/local/lib/zest/test-desktop > "$HOME/.zest-test-log" 2>&1 &
fi
/usr/local/lib/zest/launch
if grep -qw 'zest.test=1' /proc/cmdline; then
    wait
    exit 0
fi
systemctl poweroff
