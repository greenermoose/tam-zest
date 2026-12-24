# Guest: list the files that apk needs for each set of packages: the image's
# on unkernel's Alpine, and the compiler's in an empty folder.
# Arguments: the archive's address, the image's packages, the build's.
set -e
echo "$1/main
$1/community" > /tmp/repositories
apk="apk --repositories-file /tmp/repositories"
$apk update -q
$apk add --simulate $2 | grep '^(' > /mnt/out/image.list
mkdir -p /tmp/empty/etc/apk
cp -r /etc/apk/keys /etc/apk/arch /tmp/empty/etc/apk/
$apk --root /tmp/empty --initdb add -q
$apk --root /tmp/empty update -q
$apk --root /tmp/empty add --simulate $3 | grep '^(' > /mnt/out/build.list
