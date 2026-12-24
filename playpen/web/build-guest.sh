# Runs inside the guest as the ordinary user, through guest-run.mjs.
set -e
echo "guest: $(uname -m), $(. /etc/os-release; echo "$PRETTY_NAME"), $(nproc) CPUs"
export DEBIAN_FRONTEND=noninteractive
if ! dpkg -s libinput-dev >/dev/null 2>&1; then
  sudo apt-get update -q
  sudo apt-get install -yq --no-install-recommends gcc libc6-dev make git \
    pkgconf ncurses-bin diffutils libegl-dev libgles-dev libgbm-dev \
    libinput-dev libdbus-1-dev libwayland-dev libwayland-bin libglib2.0-dev \
    libgdk-pixbuf-2.0-dev libdrm-dev linux-libc-dev
fi
mkdir -p "$HOME/zest"
tar -C "$HOME/zest" -xf /mnt/src/tam-zest.tar
cd "$HOME/zest"
for r in libtam tam-atom tam-pane tam-last tam-twig; do
  mkdir -p "build/src/$r"
  tar -C "build/src/$r" -xf "/mnt/src/$r.tar"
done
TIMING=0 make -j8 _desktop-build
make build/tam-zest
rm -rf /tmp/prefix
make copy-demo PREFIX=/tmp/prefix
tar -C /tmp/prefix/lib -cf /mnt/out/tam-zest-arm64.tar tam-zest
ldd /tmp/prefix/lib/tam-zest/tam-* | grep '=>' | awk '{print $1}' | sort -u > /mnt/out/libs.txt
file /tmp/prefix/lib/tam-zest/tam-pane 2>/dev/null || true
