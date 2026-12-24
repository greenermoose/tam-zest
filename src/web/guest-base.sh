# Guest: stage the image's root: unkernel's Debian plus what the demo needs.
# Argument: the Debian snapshot time.
set -e
. /mnt/web/guest-apt.sh
S=/data/stage
# adwaita-icon-theme: tam-pane hides the browser's pointer and draws its own, by
# the CSS names (default, text), which older cursor themes lack.
packages="libegl1 libegl-mesa0 libgles2 libgbm1 libinput10 libdbus-1-3
  libglib2.0-0t64 libgdk-pixbuf-2.0-0 libwayland-client0 fonts-dejavu-core
  adwaita-icon-theme chromium"
if [ "$(cat "$S/.ready" 2>/dev/null)" != "$1 $packages" ]; then
  sudo rm -rf --one-file-system "$S"
  sudo mkdir -p /mnt/base "$S"
  sudo mount -o ro /dev/wda /mnt/base
  sudo cp -a /mnt/base/. "$S/"
  snapshot "$S" "$1"
  sudo cp /etc/resolv.conf "$S/etc/resolv.conf"
  for d in proc dev; do sudo mount --bind /$d "$S/$d"; done
  sudo chroot "$S" sh -ec 'export DEBIAN_FRONTEND=noninteractive
    apt-get update -q
    apt-get install -yq --no-install-recommends "$@"
    apt-get clean' sh $packages
  for d in dev proc; do sudo umount "$S/$d"; done
  # Leave the image with Debian's own settings.
  sudo rm -rf "$S/var/lib/apt/lists/"* "$S/etc/dpkg/dpkg.cfg.d/unsafe-io" \
    "$S/etc/apt/apt.conf.d/80retries" "$S/etc/apt/sources.list"
  for f in "$S"/etc/apt/kept/*; do
    [ ! -f "$f" ] || case $f in
      */sources.list) sudo mv "$f" "$S/etc/apt/" ;;
      *) sudo mv "$f" "$S/etc/apt/sources.list.d/" ;;
    esac
  done
  sudo rmdir "$S/etc/apt/kept"
  sudo rm -f "$S/etc/resolv.conf"
  sudo cp -a /mnt/base/etc/resolv.conf "$S/etc/resolv.conf" 2>/dev/null || true
  sudo umount /mnt/base
  echo "$1 $packages" | sudo tee "$S/.ready" >/dev/null
fi
if ! command -v mkfs.erofs >/dev/null; then
  snapshot "" "$1"
  sudo apt-get update -q
  sudo apt-get install -yq --no-install-recommends erofs-utils
fi
sudo du -sm "$S"
