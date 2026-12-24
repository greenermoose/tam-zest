# Guest: packages LOCK ROOT installs the files that a lock names, without a network.
# apk checks Alpine's signature on each file.
packages() {
  apk --root "$2" --repositories-file /dev/null add -q --no-network --no-cache $(sed 's|^[0-9a-f]*  |/mnt/apk/|' "$1")
}
