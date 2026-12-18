#!/bin/sh
# Start the manual trial on a logged-in guest VT, with no parent compositor.
set -eu
test "$(id -u)" -ne 0
root=$HOME/.local/lib/tam-zest
runtime=${XDG_RUNTIME_DIR:?Log into the guest console first}
export ZEST_ROOT="$root"
export PATH="$root:/usr/bin:/bin"
export TERMINFO="$root/terminfo"
export TAMLINUX_BAR_LAYOUT="$root/layout.json"
export TAMLINUX_MENU_DEFAULT="$root/menu.jsonc"
export TAMLINUX_CLOCK_OFFLINE=1 LIBGL_ALWAYS_SOFTWARE=1
export ATOM_FONT_SANS=/usr/share/fonts/TTF/DejaVuSans.ttf
export ATOM_FONT_SANS_BOLD=/usr/share/fonts/TTF/DejaVuSans-Bold.ttf
export ATOM_FONT_MONO=/usr/share/fonts/TTF/DejaVuSansMono.ttf
export TAM_LAST_FONT="$ATOM_FONT_MONO"
unset WAYLAND_DISPLAY DISPLAY WAYLAND_SOCKET WLR_BACKENDS TAM_PANE_SOCKET TAMLINUX_MENU_EXTENSION
export XDG_RUNTIME_DIR="$runtime"
exec tam-pane -c "$root/init.lua"
