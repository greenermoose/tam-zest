# Manual Apple silicon guest trial

This is the slice 8 development setup. It uses the existing native Mac
window, a disposable Arch Linux ARM disk and the normal guest build tools.
The automatic guest recipe is slice 9. The stock ISO app remains available.

## Prepare the guest

Use the generic aarch64 archive and detached signature from the
[Arch Linux ARM downloads](https://archlinuxarm.org/about/downloads).
Verify the signature against the full fingerprint on the project's
[signing page](https://archlinuxarm.org/about/package-signing) before
extracting the image. Record the archive digest for the trial.

On a Linux development system with e2fsprogs 1.47.4 and libarchive
support, create a **new regular file** in a private scratch directory.
`mke2fs -d` accepts the tar archive directly and preserves guest file
ownership without needing a privileged host mount.

```sh
bsdtar -xf guest.tar.gz ./boot/Image ./boot/initramfs-linux.img
truncate -s 16G root.ext4
mke2fs -t ext4 -L zest-arm64 -d guest.tar.gz root.ext4
debugfs -w -R 'unlink /etc/systemd/system/multi-user.target.wants/sshd.service' root.ext4
```

Copy the disk, `Image` and `initramfs-linux.img` into a private trial
directory on the Mac. Keep the verified original base for recovery.
The runner masks the guest's SSH service, and uses a private local FIFO
for serial input. There is no shared host directory or inbound SSH port.

## Build the development window

From a source checkout on the Mac, compile `runner.m` with the existing
AppKit and Virtualization frameworks. In the private trial directory,
create `ARM Trial.app/Contents/MacOS`, copy `src/mac/Info.plist` into
`Contents`, and set its bundle identifier to `org.tamlinux.zest.armtrial`.
Place the binary at `Contents/MacOS/tam-zest`. Sign the app ad hoc with
`src/mac/entitlements.plist` and verify the signature.

```sh
clang -std=c17 -fobjc-arc -Wall -Wextra -Wpedantic -O2 \
    -mmacosx-version-min=13.0 -framework AppKit -framework Virtualization \
    playpen/mac-arm64/runner.m -o 'ARM Trial.app/Contents/MacOS/tam-zest'
codesign --force --sign - --entitlements src/mac/entitlements.plist 'ARM Trial.app'
codesign --verify --strict 'ARM Trial.app'
mkfifo -m 600 console.in
open 'ARM Trial.app'
```

The disk and kernel must be alongside the app. `console.log` shows
guest boot and serial output, and `console.in` accepts input in that
private directory. Shut down from the guest before closing the window
when the disk has pending writes. A guest kernel package update requires
copying its matching kernel and initramfs back alongside the app.

## Build the demo inside the guest

Initialize the official Arch Linux ARM package keyring and install the
normal `arch/packages` dependencies, with `base-devel` for development.
Use a full system upgrade with package verification enabled. Clone
tam-zest inside the guest and run the manual build from its root as an
ordinary Linux user. The first test built all five demo pins unchanged,
but the pinned compositor explicitly rejected software EGL on the DRM
device. The opt-in `software-kms.patch` allows that combination for the
trial while retaining the default renderer policy. The build omits the
nested-window wrapper used by WSL and installs into the guest user's
home directory.

```sh
TAM_ZEST_SOFTWARE_KMS=1 sh playpen/mac-arm64/build-guest.sh
```

Log in on the guest's graphical console (tty1) as that same user. Run
the launch script there with the same opt-in. The launcher uses the
logind session and native KMS backend, requests software EGL rendering,
and retains the demo's layout, menu, terminal and ordinary Chromium
launch action with sandboxing enabled.

```sh
TAM_ZEST_SOFTWARE_KMS=1 sh playpen/mac-arm64/launch-guest.sh
```

The manual trial uses a dedicated guest account whose files persist on
the disposable disk. Slice 9 will automate the demo account and image.
