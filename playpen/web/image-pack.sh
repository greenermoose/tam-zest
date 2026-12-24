# Guest: add the built demo to the staged root and write the disk image.
set -e
S=/data/stage
sudo rm -rf "$S/opt/tam-zest"
sudo mkdir -p "$S/opt"
sudo tar -C "$S/opt" --no-same-owner -xf /mnt/out/tam-zest-arm64.tar
cat /mnt/web/ready.lua | sudo tee -a "$S/opt/tam-zest/init.lua" >/dev/null
sudo cp /mnt/web/welcome.html "$S/opt/tam-zest/welcome.html"
sudo install -Dm644 /mnt/web/chromium-policy.json "$S/etc/chromium/policies/managed/tamlinux.json"
# Drawing code saved by check.mjs from an earlier run. The demo's user must be able to write here.
sudo mkdir -p "$S/opt/tam-zest/shaders"
[ ! -e /mnt/out/shaders.tar ] || sudo tar -C "$S/opt/tam-zest/shaders" -xf /mnt/out/shaders.tar
sudo chown -R "$(id -u):$(id -g)" "$S/opt/tam-zest/shaders"
sudo chroot "$S" sh -c 'ldd /opt/tam-zest/tam-* | grep "not found"' && exit 1
sudo chroot "$S" sh -c "test -e /usr/share/icons/Adwaita/cursors/default && cat /usr/share/icons/default/index.theme"
sudo rm -f /data/tamlinux.erofs
sudo mkfs.erofs --quiet -zlz4hc,9 -C65536 -L kwroot /data/tamlinux.erofs "$S"
cp /data/tamlinux.erofs /mnt/out/tamlinux.erofs
ls -l /mnt/out/tamlinux.erofs
