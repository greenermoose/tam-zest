#!/usr/bin/bash
# PID 1 for the disposable image builder. The Mac supplies three file-backed
# virtual disks: an empty root, the verified base archive and the source tar.
set -eu
export PATH=/usr/bin:/bin:/sbin
mount -t devtmpfs devtmpfs /dev
exec </dev/null >/dev/console 2>&1
mount -t proc proc /proc
mount -t sysfs sysfs /sys
trap 'echo "ZEST: bootstrap failed"; sync; reboot -f; sleep 5' ERR
modprobe virtio_mmio || true
modprobe virtio_blk || true
modprobe ext4 || true
for attempt in {1..30}; do
    test -b /dev/vda && test -b /dev/vdb && test -b /dev/vdc && break
    sleep 1
done
test -b /dev/vda && test -b /dev/vdb && test -b /dev/vdc
echo 'ZEST: creating guest filesystem'
mke2fs -F -t ext4 -L zest /dev/vda
mkdir -p /mnt
mount /dev/vda /mnt
bsdtar -xpf /dev/vdb -C /mnt
mkdir -p /mnt/opt/zest-source
bsdtar -xpf /dev/vdc -C /mnt/opt/zest-source

# Never bring the stock image's default login or SSH service online.
chroot /mnt /usr/bin/passwd -l root
chroot /mnt /usr/bin/passwd -l alarm
rm -f /mnt/etc/systemd/system/multi-user.target.wants/sshd.service
ln -sfn /dev/null /mnt/etc/systemd/system/sshd.service
ln -sfn /dev/null /mnt/etc/systemd/system/sshd.socket
cp /mnt/opt/zest-source/src/guest/provision.service /mnt/etc/systemd/system/zest-provision.service
ln -sfn ../zest-provision.service /mnt/etc/systemd/system/multi-user.target.wants/zest-provision.service
sync
umount /mnt
echo 'ZEST: bootstrap complete'
poweroff -f
sleep 10
