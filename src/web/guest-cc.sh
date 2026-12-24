#!/bin/bash
# A C compiler command that compiles several source files at once.
# tam-dock is built by one command with over 30 files, which uses one
# processor and takes most of the build in an emulated guest.
sources=0 split=1
for arg; do
  case $arg in -c | -E | -S) split= ;; *.c) sources=$((sources + 1)) ;; esac
done
[ -n "$split" ] && [ "$sources" -gt 1 ] || exec cc "$@"

export objects
objects=$(mktemp -d) || exit 1
trap 'rm -rf "$objects"' EXIT
files=() flags=() link=()
while [ $# -gt 0 ]; do
  case $1 in
    -o) link+=("$1" "$2"); shift ;;
    *.c) link+=("$objects/${#files[@]}.o"); files+=("$1") ;;
    *.o | *.a | -l* | -L* | -Wl,*) link+=("$1") ;;
    *) flags+=("$1"); link+=("$1") ;;
  esac
  shift
done
for i in "${!files[@]}"; do printf '%s\0%s\0' "$i" "${files[i]}"; done |
  xargs -0 -n 2 -P "$(nproc)" bash -c \
    'n=$#; exec cc "${@:1:n-2}" -c "${@:n}" -o "$objects/${@:n-1:1}.o"' _ "${flags[@]}" || exit 1
cc "${link[@]}"
