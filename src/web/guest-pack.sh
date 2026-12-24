# Guest: add the built demo to the staged root and write the disk image.
# With the argument "draft", do not compress it or add saved drawing code.
set -e
S=/data/stage
D=$S/opt/tam-zest
sudo rm -rf "$D"
sudo mkdir -p "$S/opt"
sudo tar -C "$S/opt" --no-same-owner -xf /mnt/out/tam-zest-arm64.tar
cat /mnt/web/ready.lua | sudo tee -a "$D/init.lua" >/dev/null
sudo cp /mnt/web/welcome.html "$D/welcome.html"
sudo install -Dm644 /mnt/web/chromium-policy.json "$S/etc/chromium/policies/managed/tamlinux.json"
# The demo's user must be able to write the drawing code.
sudo mkdir "$D/shaders"
[ "$1" = draft ] || sudo tar -C "$D/shaders" -xf /mnt/out/shaders.tar
sudo chown -R "$(id -u):$(id -g)" "$D/shaders"
if sudo chroot "$S" sh -c 'ldd /opt/tam-zest/tam-* | grep "not found"'; then exit 1; fi
sudo test -e "$S/usr/share/icons/Adwaita/cursors/default"
sudo chroot "$S" dpkg-query -W > /mnt/out/packages.txt
# Higher levels take many minutes in the guest and save little.
sudo rm -f /data/tamlinux.erofs
[ "$1" = draft ] && compress= || compress=-zzstd,level=3
# Not lz4: unkernel needs one unbroken block of memory to unpack it, and when
# there is none the program that needed the file crashes.
sudo mkfs.erofs --quiet ${compress:+$compress -C65536} -L kwroot /data/tamlinux.erofs "$S"
cp /data/tamlinux.erofs /mnt/out/tamlinux.erofs
ls -l /mnt/out/tamlinux.erofs
