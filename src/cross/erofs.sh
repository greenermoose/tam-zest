#!/bin/sh
# Compile mkfs.erofs for the guest, with zstd, which Alpine's package leaves
# out. Its configure script cannot run a program for another processor, so
# this names what Alpine has. erofs.sh SOURCES OUTPUT
set -e
cd "$1"
: > config.h
flags='-DPACKAGE_VERSION=\"1.9\" -DEROFS_MAX_BLOCK_SIZE=4096 -DEROFS_MT_ENABLED=1 -DOS_LINUX -D_GNU_SOURCE -D_FILE_OFFSET_BITS=64'
for have in LIBZSTD ZLIB PTHREAD_H UNISTD_H ENDIAN_H LINUX_TYPES_H LINUX_FS_H LINUX_FALLOC_H \
  LINUX_XATTR_H SYS_IOCTL_H SYS_RESOURCE_H SYS_STATFS_H SYS_SYSMACROS_H SYS_XATTR_H SYS_RANDOM_H \
  FALLOCATE FSTATFS LGETXATTR LLISTXATTR LSETXATTR MEMRCHR PREAD64 PWRITE64 STRUCT_STAT_ST_ATIM \
  SYSCONF POSIX_FADVISE GETRLIMIT GETRANDOM ZSTD_GETFRAMECONTENTSIZE; do flags="$flags -DHAVE_$have=1"; done
objects=$(ls lib/*.c mkfs/main.c | grep -vE 'lz4|lzma|libdeflate|qpl' | sed 's/c$/o/')
printf '%s\n' "FLAGS = $flags" '%.o: %.c' '	$(CC) -O2 -w $(FLAGS) -I. -Iinclude -Ilib -c -o $@ $<' \
  "$2: $(echo $objects)" '	$(CC) -static -o $@ $^ -lzstd -lz -lpthread' > build.mk
"${MAKE:-make}" -s -f build.mk "$2"
