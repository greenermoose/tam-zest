#!/usr/bin/bash
set -euo pipefail
cd /opt/zest-source
test "$(uname -m)" = aarch64
test -b /dev/vdb
trap 'echo "ZEST: provisioning failed; retry make to resume"; sync; systemctl poweroff' ERR

if ! test -f /var/lib/zest-packages; then
    echo 'ZEST: resolving signed Arch Linux ARM packages'
    # network-online.target can precede the virtual DHCP resolver update.
    for attempt in {1..60}; do
        if getent ahostsv4 mirror.archlinuxarm.org >/dev/null; then break; fi
        sleep 1
    done
    if ! getent ahostsv4 mirror.archlinuxarm.org >/dev/null; then
        networkctl status --no-pager || true
        resolvectl status || true
        echo 'ZEST: waiting for the guest network failed; retry make when connected'
        false
    fi
    pacman-key --init
    pacman-key --populate archlinuxarm
    pacman -Syu --needed --noconfirm base-devel $(cat arch/packages)
    touch /var/lib/zest-packages
fi
if ! id zest >/dev/null 2>&1; then
    useradd -m -s /bin/bash zest
fi
if ! test -f /var/lib/zest-desktop; then
    echo 'ZEST: building pinned Tamlinux desktop sources'
    chown -R zest:zest /opt/zest-source
    runuser -u zest -- env HOME=/home/zest TAM_ZEST_SOFTWARE_KMS=1 \
        sh playpen/mac-arm64/build-guest.sh
    (cd /home/zest/.local/lib/tam-zest && sha256sum -c manifest)
    touch /var/lib/zest-desktop
fi

install -d /etc/systemd/system/getty@tty1.service.d /usr/local/lib/zest
install -m755 playpen/mac-arm64/launch-guest.sh /usr/local/lib/zest/launch
install -m755 src/guest/session.sh /usr/local/lib/zest/session
install -m755 src/guest/test-desktop.sh /usr/local/lib/zest/test-desktop
install -m755 src/guest/test-result.sh /usr/local/lib/zest/test-result
install -m644 src/guest/test.service /etc/systemd/system/zest-test.service
install -m644 src/guest/autologin.conf /etc/systemd/system/getty@tty1.service.d/zest.conf
printf '%s\n' 'if [[ $(tty) = /dev/tty1 ]]; then exec /usr/local/lib/zest/session; fi' > /home/zest/.bash_profile
chown zest:zest /home/zest/.bash_profile
systemctl enable getty@tty1.service
systemctl enable zest-test.service
systemctl mask sshd.service sshd.socket

# The desktop has verified. Discard its build-only packages and caches.
if ! test -f /var/lib/zest-trimmed; then
    pacman -Q > /var/lib/zest-packages-before-trim
    df -B1 / > /var/lib/zest-disk-before-trim
    pacman -Rns --noconfirm base-devel git gcc make pkgconf openssh
    rm -rf /opt/zest-source/build
    rm -f /var/cache/pacman/pkg/*
    touch /var/lib/zest-trimmed
fi

# Export the running image's matching boot pair. The output disk is a tar
# transport, not a filesystem; the host reads only after guest shutdown.
mkdir -p /var/lib/zest-export
cp /boot/Image /boot/initramfs-linux.img /var/lib/zest-export/
pacman -Q > /var/lib/zest-export/packages.txt
cp pins.mk /var/lib/zest-export/pins.mk
cp /var/lib/zest-packages-before-trim /var/lib/zest-export/packages-before-trim.txt
cp /var/lib/zest-disk-before-trim /var/lib/zest-export/disk-before-trim.txt
df -B1 / > /var/lib/zest-export/disk.txt
for interface in /sys/class/net/*; do
    if test "${interface##*/}" != lo; then
        printf '%s ' "${interface##*/}"
        cat "$interface/statistics/rx_bytes"
    fi
done > /var/lib/zest-export/network-rx.txt
(cd /var/lib/zest-export && sha256sum Image initramfs-linux.img > SHA256SUMS)
tar -cf /dev/vdb -C /var/lib/zest-export Image initramfs-linux.img packages.txt pins.mk disk.txt packages-before-trim.txt disk-before-trim.txt network-rx.txt SHA256SUMS
: > /etc/machine-id
if test -f /var/lib/dbus/machine-id && ! test -L /var/lib/dbus/machine-id; then
    rm /var/lib/dbus/machine-id
fi
sync
fstrim -v / || echo 'ZEST: the virtual disk does not support discarding free blocks'
echo 'ZEST: provisioning complete'
systemctl poweroff
