#!/usr/bin/bash
set -eu
for attempt in {1..180}; do
    if test -f /home/zest/.zest-test-failed; then break; fi
    if test -f /home/zest/.zest-test-passed; then
        cat /home/zest/.zest-test-log
        echo 'ZEST: desktop test complete'
        touch /run/zest-test-reported
        exit 0
    fi
    sleep 1
done
cat /home/zest/.zest-test-log || true
echo 'ZEST: desktop test failed'
systemctl poweroff
exit 1
