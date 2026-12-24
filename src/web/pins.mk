# What the browser demo is built from, besides the sources in ../../pins.mk.
unkernel = https://github.com/pithings/unkernel/releases/download/v0.3.0-261211-8c60aa6
wland = https://registry.npmjs.org/wland/-/wland-0.1.0-261208-e72f4c9.tgz
# wland's relay for the guest. Keep it at the same version as wland.
wlandr = https://github.com/pithings/wland/releases/download/v0.1.0-261208-e72f4c9/wlandr-link-linux-arm64.tar.gz
# The page's text console.
xterm = https://registry.npmjs.org/@xterm/xterm/-/xterm-6.0.0.tgz
addon_fit = https://registry.npmjs.org/@xterm/addon-fit/-/addon-fit-0.11.0.tgz
# mkfs.erofs, which writes the disk image in the guest.
erofs_utils = https://git.kernel.org/pub/scm/linux/kernel/git/xiang/erofs-utils.git/snapshot/erofs-utils-1.9.tar.gz

# wayland-scanner, compiled only on computers that have none.
wayland = https://gitlab.freedesktop.org/wayland/wayland/-/releases/1.26.0/downloads/wayland-1.26.0.tar.xz

# Alpine packages. Alpine deletes a package when a newer version replaces it.
# image.lock and build.lock name the exact files, and make lock renews them.
# apks_kept is a second place to look, for files that Alpine has deleted.
apks = https://dl-cdn.alpinelinux.org/alpine/v3.24
apks_kept =
# In the demo.
image_packages = bash mesa-egl mesa-gles mesa-gbm mesa-dri-gallium \
  libinput-libs dbus-libs glib gdk-pixbuf wayland-libs-client font-dejavu \
  adwaita-icon-theme chromium
# Headers and libraries to compile with. Nothing in these packages is run.
# gcc has the start-up code that clang links into every program.
build_packages = gcc musl-dev linux-headers mesa-dev libinput-dev dbus-dev \
  wayland-dev glib-dev gdk-pixbuf-dev libdrm-dev zstd-dev zstd-static \
  zlib-dev zlib-static file-dev

# The ready-made demo for make try. Fill in both once the file is published.
ready =
ready_sha256 =
