# Guest: stage the runtime root (Debian plus the desktop's libraries).
set -e
S=/data/stage
sudo mkdir -p /mnt/base "$S"
mountpoint -q /mnt/base || sudo mount -o ro /dev/wda /mnt/base
# adwaita-icon-theme: tam-pane hides the browser pointer and draws its own, by
# the CSS names (default, text), which older cursor themes lack.
packages="libegl1 libegl-mesa0 libgles2 libgbm1 libinput10 libdbus-1-3
  libglib2.0-0t64 libgdk-pixbuf-2.0-0 libwayland-client0 fonts-dejavu-core
  adwaita-icon-theme chromium"
if [ "$(cat "$S/.ready" 2>/dev/null)" != "$packages" ]; then
  [ -e "$S/.ready" ] || sudo cp -a /mnt/base/. "$S/"
  echo force-unsafe-io | sudo tee /etc/dpkg/dpkg.cfg.d/unsafe-io "$S/etc/dpkg/dpkg.cfg.d/unsafe-io" >/dev/null
  sudo cp /etc/resolv.conf "$S/etc/resolv.conf"
  for d in proc dev; do sudo mount --bind /$d "$S/$d"; done
  sudo chroot "$S" sh -ec 'export DEBIAN_FRONTEND=noninteractive
    apt-get update -q
    apt-get install -yq --no-install-recommends "$@"
    apt-get purge -yq dmz-cursor-theme 2>/dev/null || true
    apt-get clean' sh $packages
  for d in dev proc; do sudo umount "$S/$d"; done
  sudo rm -rf "$S/var/lib/apt/lists/"* "$S/etc/dpkg/dpkg.cfg.d/unsafe-io"
  sudo cp -a /mnt/base/etc/resolv.conf "$S/etc/resolv.conf" 2>/dev/null || true
  echo "$packages" | sudo tee "$S/.ready" >/dev/null
fi
command -v mkfs.erofs >/dev/null || { sudo apt-get update -q; sudo apt-get install -yq --no-install-recommends erofs-utils; }
sudo du -sm "$S"
