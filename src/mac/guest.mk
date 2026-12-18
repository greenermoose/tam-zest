# The August 2026 generic Arch Linux ARM archive was signature-verified in
# slice 8. A change to the rolling upstream archive requires a new verified pin.
base_url := http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz
base_sha := 42a4eeaa038994ffd31fa173256ef2f0ef511358eeb41b9ea1f8626391b9b319
guest := build/guest
guest_builder := build/guest-builder
guest_sources := $(shell find src/guest playpen/mac-arm64 -type f) pins.mk arch/packages Makefile

$(guest_builder): src/mac/guest.m src/mac/ansi.h src/mac/entitlements.plist | check
	@mkdir -p build
	$(CC) -std=c17 -fobjc-arc -Wall -Wextra -Wpedantic -O2 -mmacosx-version-min=13.0 -framework Foundation -framework Virtualization $< -o $@
	codesign --force --sign - --entitlements src/mac/entitlements.plist $@
	codesign --verify --strict $@

$(guest)/base.tar.gz: | check
	@mkdir -p "$(guest)"
	@echo 'Arch Linux ARM base: 829 MB; signed guest package transaction follows.'
	@curl --fail --location --retry 3 --continue-at - --output "$(guest)/base.partial" '$(base_url)' && \
	  mv "$(guest)/base.partial" "$@" || { echo 'Download interrupted. Retry make to resume.'; exit 1; }

$(guest)/base.verified: $(guest)/base.tar.gz src/mac/guest.mk
	@echo '$(base_sha)  $(guest)/base.tar.gz' | shasum -a256 -c || { echo 'The base archive differs from the verified pin. Check upstream archive availability, then remove the mismatched cached archive and retry.'; exit 1; }
	@touch $@

$(guest)/bootstrap-ready: $(guest)/base.verified src/guest/bootstrap.sh
	@mkdir -p "$(guest)/overlay"
	tar -tf "$(guest)/base.tar.gz" > "$(guest)/base.list"
	@grep -E '^\./(bin|sbin|lib|usr/sbin|etc/mke2fs.conf|usr/lib/[^/]*\.so(\.[^/]*)?|usr/bin/(bash|sh|mount|umount|modprobe|mke2fs|bsdtar|mkdir|sleep|sync|poweroff|reboot|systemctl|chroot|cp|rm|ln|cat|head))$$' "$(guest)/base.list" > "$(guest)/overlay.list"
	tar --no-xattrs --no-acls --no-fflags -xpf "$(guest)/base.tar.gz" -C "$(guest)/overlay" -T "$(guest)/overlay.list"
	tar -xOf "$(guest)/base.tar.gz" ./boot/Image > "$(guest)/Image"
	tar -xOf "$(guest)/base.tar.gz" ./boot/initramfs-linux.img > "$(guest)/initramfs-linux.img"
	install -m755 src/guest/bootstrap.sh "$(guest)/overlay/zest-init"
	(cd "$(guest)/overlay" && find . -print | cpio -o -H newc) > "$(guest)/overlay.cpio"
	@cp "$(guest)/initramfs-linux.img" "$(guest)/bootstrap.img"
	@size=$$(wc -c < "$(guest)/bootstrap.img"); pad=$$(( (4 - size % 4) % 4 )); dd if=/dev/zero bs=1 count="$$pad" 2>/dev/null >> "$(guest)/bootstrap.img"
	cat "$(guest)/overlay.cpio" >> "$(guest)/bootstrap.img"
	@cp -c "$(guest)/base.tar.gz" "$(guest)/base.raw"
	@size=$$(wc -c < "$(guest)/base.raw"); pad=$$(( (512 - size % 512) % 512 )); dd if=/dev/zero bs=1 count="$$pad" 2>/dev/null >> "$(guest)/base.raw"
	@touch $@

$(guest)/source.tar: $(guest_sources) $(shell find src -type f)
	@mkdir -p "$(guest)"
	COPYFILE_DISABLE=1 tar -cf "$@.tmp" Makefile pins.mk arch/packages src playpen/mac-arm64
	mv "$@.tmp" "$@"

$(guest)/bootstrapped: $(guest)/bootstrap-ready $(guest)/source.tar $(guest_builder)
	@rm -f "$(guest)/root.ext4"
	$(guest_builder) bootstrap "$(guest)"
	@touch $@

$(guest)/provisioned: $(guest)/bootstrapped $(guest_builder)
	@rm -f "$(guest)/output.tar"
	$(guest_builder) provision "$(guest)"
	@mkdir -p "$(guest)/final"
	tar -xf "$(guest)/output.tar" -C "$(guest)/final" Image initramfs-linux.img packages.txt pins.mk disk.txt packages-before-trim.txt disk-before-trim.txt network-rx.txt SHA256SUMS
	(cd "$(guest)/final" && shasum -a256 -c SHA256SUMS)
	@touch $@

.PHONY: guest-image
guest-image: $(guest)/provisioned
