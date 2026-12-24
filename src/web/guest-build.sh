# Guest: build the pinned sources for ARM64. Argument: the Debian snapshot time.
set -e
. /mnt/web/guest-apt.sh
export DEBIAN_FRONTEND=noninteractive
if ! dpkg -s libinput-dev >/dev/null 2>&1; then
  snapshot "" "$1"
  sudo apt-get update -q
  sudo apt-get install -yq --no-install-recommends gcc libc6-dev make git \
    pkgconf ncurses-bin diffutils libegl-dev libgles-dev libgbm-dev \
    libinput-dev libdbus-1-dev libwayland-dev libwayland-bin libglib2.0-dev \
    libgdk-pixbuf-2.0-dev libdrm-dev linux-libc-dev
fi
rm -rf "$HOME/zest" /tmp/prefix
mkdir -p "$HOME/zest"
tar -C "$HOME/zest" -xf /mnt/src/tam-zest.tar
cd "$HOME/zest"
for r in libtam tam-atom tam-pane tam-last tam-twig; do
  mkdir -p "build/src/$r"
  tar -C "build/src/$r" -xf "/mnt/src/$r.tar"
done
export TIMING=0
make -j8 CC="bash /mnt/web/guest-cc.sh" _desktop-build
make build/tam-zest
make copy-demo PREFIX=/tmp/prefix
tar -C /tmp/prefix/lib -cf /mnt/out/tam-zest-arm64.tar tam-zest
