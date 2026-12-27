# Guest: stage the image's root: unkernel's Alpine plus what the demo needs.
# Arguments: the packages that the demo asks for by name.
set -e
. /mnt/web/guest-packages.sh
S=/data/stage
rm -rf "$S"
mkdir -p /mnt/base "$S"
mount -o ro /dev/wda /mnt/base
cp -a /mnt/base/. "$S/"
umount /mnt/base
for d in proc dev; do mount --bind /$d "$S/$d"; done
packages /mnt/web/image.lock "$S"
for d in dev proc; do umount "$S/$d"; done
# apk noted every file by its checksum. Ask for the packages by name instead.
sed -i '/></d' "$S/etc/apk/world"
printf '%s\n' "$@" >> "$S/etc/apk/world"
# The relay that shows the desktop's window in the page.
mkdir -p "$S/usr/lib/kw"
tar -xzOf /mnt/dl/wlandr.tar.gz wlandr > "$S/usr/lib/kw/wlandr"
test -s "$S/usr/lib/kw/wlandr"
chown 0:0 "$S/usr/lib/kw/wlandr"
chmod 755 "$S/usr/lib/kw/wlandr"
# Alpine names no default pointer theme.
mkdir -p "$S/usr/share/icons/default"
printf '[Icon Theme]\nInherits=Adwaita\n' > "$S/usr/share/icons/default/index.theme"
du -sm "$S"
# The next stage opens the disk in a new guest. Finish pending writes
# before the host stops this kernel.
sync
