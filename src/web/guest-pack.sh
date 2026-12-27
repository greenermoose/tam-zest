# Guest: add the built demo to the staged root and write the disk image.
# With the argument "draft", do not compress it or add saved drawing code.
set -e
S=/data/stage
test -s "$S/usr/lib/kw/wlandr" || { echo "Missing desktop relay. Rebuild base.stamp." >&2; exit 1; }
D=$S/opt/tam-zest
rm -rf "$D"
mkdir -p "$S/opt"
cp -R /mnt/out/tam-zest "$D"
chown -R 0:0 "$D"
# The other programs, installed under /usr as their own make install left them.
cp -R /mnt/out/extra/. "$S/"
(cd /mnt/out/extra && find . -type f) | (cd "$S" && xargs chown 0:0)
cat /mnt/web/ready.lua >> "$D/init.lua"
cp /mnt/web/welcome.html "$D/welcome.html"
install -Dm644 /mnt/web/chromium-policy.json "$S/etc/chromium/policies/managed/tamlinux.json"
# The console: a tam-clam prompt that says how to start the desktop.
install -Dm755 /mnt/web/tam-desktop "$S/usr/local/bin/tam-desktop"
ln -sfn /opt/tam-zest/tam-clam "$S/usr/local/bin/tam-clam"
# tam-cmd-terminal-cwd trusts only shells listed in /etc/shells.
grep -qx /opt/tam-zest/tam-clam "$S/etc/shells" || echo /opt/tam-zest/tam-clam >> "$S/etc/shells"
install -m644 /mnt/web/console.sh "$S/etc/profile.d/zz-tamlinux.sh"
sed -i '\|/usr/lib/kw/welcome|d' "$S/etc/inittab"
echo tamlinux > "$S/etc/hostname"
# The demo's user must be able to write the drawing code.
mkdir "$D/shaders"
[ "$1" = draft ] || tar -C "$D/shaders" -xf /mnt/out/shaders.tar
chown -R 1000:1000 "$D/shaders"
if chroot "$S" sh -c 'for f in /opt/tam-zest/tam-* /usr/bin/tam-*; do ldd $f; done 2>&1 | grep -iE "not found|error loading|error relocating"'; then exit 1; fi
test -e "$S/usr/share/icons/Adwaita/cursors/default"
apk --root "$S" --no-network list -I 2>/dev/null | cut -d' ' -f1 | sort > /mnt/out/packages.txt
# Higher levels take many minutes in the guest and save little.
rm -f /data/tamlinux.erofs
[ "$1" = draft ] && compress= || compress=-zzstd,level=3
# Not lz4: unkernel needs one unbroken block of memory to unpack it, and when
# there is none the program that needed the file crashes.
/mnt/out/mkfs.erofs --quiet ${compress:+$compress -C65536} -L kwroot /data/tamlinux.erofs "$S"
cp /data/tamlinux.erofs /mnt/out/tamlinux.erofs
ls -l /mnt/out/tamlinux.erofs
