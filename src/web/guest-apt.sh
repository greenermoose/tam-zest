# Guest: snapshot ROOT TIME points a Debian root at the archive of that time.
snapshot() {
  sudo mkdir -p "$1/etc/apt/sources.list.d" "$1/etc/apt/kept"
  for f in "$1"/etc/apt/sources.list "$1"/etc/apt/sources.list.d/*; do
    [ ! -f "$f" ] || sudo mv "$f" "$1/etc/apt/kept/"
  done
  for line in "debian/$2 trixie" "debian/$2 trixie-updates" "debian-security/$2 trixie-security"; do
    echo "deb [check-valid-until=no] http://snapshot.debian.org/archive/$line main"
  done | sudo tee "$1/etc/apt/sources.list" >/dev/null
  echo 'Acquire::Retries "3";' | sudo tee "$1/etc/apt/apt.conf.d/80retries" >/dev/null
  echo force-unsafe-io | sudo tee "$1/etc/dpkg/dpkg.cfg.d/unsafe-io" >/dev/null
}
