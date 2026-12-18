# Arch guest dependency audit for tam-zest 0.1.1

Measured on 2026-12-16 for the x86_64 Bear Swamp 0.8.5 trial in
[P01](../plans/P01-guest-image.md). All sizes are bytes, largest first.

The signed base contained 153 packages. The bootstrap upgraded krb5,
pcre2 and shadow and added 38 packages. Desktop setup added another 163.
The 204 fetched archives total 447,163,797 bytes. A zero download means
the package came inside the image. Installed sizes are pacman's nominal
sizes before compression and translation trimming. Metapackages without
a recorded size count as zero. Tamlinux itself was built from source.

Keep means part of the running guest or its Arch maintenance tools.
Drop means removed after compilation in 0.1.1. Bootstrap includes the
toolchain's dependencies, even tools the build may never invoke directly.
The reason gives the direct use or one installed dependency path.
English manuals and catalogs remain. Other language directories under
share/locale and share/man were stripped across packages for this trial.
Keep Chromium and its dependencies so people can use web applications
during the trial.

| Package | Version | Download | Installed | Stage | Verdict | Use or dependent |
| --- | --- | ---: | ---: | --- | --- | --- |
| chromium | 159.0.8154.58-1 | 151654537 | 468272476 | Desktop | Keep | Desktop browser for web applications |
| gcc | 16.2.1+r23+gd564253eb6c8-1 | 60743018 | 231619683 | Bootstrap | Drop | Needed by base-devel |
| llvm-libs | 23.1.7-1 | 43456452 | 172879541 | Desktop | Keep | Mesa llvmpipe drawing |
| linux | 7.3.8.arch1-1 | 0 | 159116022 | Base | Keep | guest kernel and virtio |
| python | 3.14.10-1 | 14256813 | 77615457 | Bootstrap | Drop | Needed by gdb, gdb-common |
| perl | 5.44.0-1 | 22001771 | 75815345 | Bootstrap | Keep | Needed by groff |
| guile | 3.0.12-1 | 8969021 | 58217694 | Bootstrap | Drop | Needed by gdb, gdb-common, make |
| mesa | 1:26.3.2-1 | 14405636 | 57278088 | Desktop | Keep | software EGL and GLES |
| gtk3 | 1:3.24.52-2 | 9365862 | 55806938 | Desktop | Keep | Needed by chromium, xdg-desktop-portal-gtk |
| boost-libs | 1.92.0-2 | 6460135 | 53579991 | Bootstrap | Drop | Needed by gdb, source-highlight |
| glibc | 2.44+r95+ga19add984c22-1 | 0 | 53126500 | Base | Keep | Needed by abseil-cpp, acl, alsa-lib |
| binutils | 2.47-4 | 0 | 45888135 | Base | Keep | Needed by libmakepkg-dropins, mkinitcpio |
| icu | 78.3-1 | 0 | 45330098 | Base | Keep | Needed by libxml2, tinysparql |
| grub | 2:2.16-1 | 0 | 45252539 | Base | Keep | boots guest |
| systemd | 262.2-1 | 0 | 42620976 | Base | Keep | Needed by base, chromium, mkinitcpio |
| glib2 | 2.90.2-1 | 0 | 40269961 | Base | Keep | Needed by at-spi2-core, avahi, cairo |
| git | 2.56.1-1 | 7762123 | 35172677 | Bootstrap | Drop | pinned source checkout |
| gdb | 18.1-2 | 8576365 | 33751421 | Bootstrap | Drop | Needed by debugedit |
| iso-codes | 4.20.1-1 | 3777898 | 23380644 | Desktop | Keep | Needed by gst-plugins-base-libs, gtk3 |
| gettext | 1.0-2 | 0 | 21804039 | Base | Keep | Needed by base, grub, pacman |
| util-linux | 2.42.4-1 | 0 | 20929372 | Base | Keep | Needed by base, mkinitcpio, systemd |
| glycin | 2.2.6-2 | 4271231 | 20057526 | Desktop | Keep | Needed by gdk-pixbuf2 |
| coreutils | 9.12-3 | 0 | 18513845 | Base | Keep | Needed by base, ca-certificates-utils, gzip |
| sqlite | 3.55.0-1 | 0 | 16502731 | Base | Keep | Needed by gnupg, libsoup3, nss |
| gst-plugins-base-libs | 1.28.10-2 | 2578964 | 13487389 | Desktop | Keep | Needed by xdg-desktop-portal |
| texinfo | 7.3-3 | 2231729 | 13301523 | Bootstrap | Drop | Needed by base-devel |
| openssl | 4.1.1-1 | 0 | 13230175 | Base | Keep | Needed by coreutils, cryptsetup, curl |
| gstreamer | 1.28.10-2 | 2213885 | 12492269 | Desktop | Keep | Needed by gst-plugins-base-libs, xdg-desktop-portal |
| adwaita-cursors | 51.0-1 | 368330 | 11963936 | Desktop | Keep | pointer checked by Grow |
| file | 5.48-1 | 0 | 11041442 | Base | Keep | Grow libmagic check |
| gnupg | 2.4.9-4 | 0 | 10912940 | Base | Keep | Needed by gpgme, pacman |
| xkeyboard-config | 2.49-1 | 919325 | 10876546 | Desktop | Keep | Needed by libxkbcommon |
| librsvg | 2:2.63.5-1 | 2464236 | 10786945 | Desktop | Keep | Needed by glycin, gtk-update-icon-cache, gtk3 |
| hwdata | 0.412-1 | 0 | 10565629 | Base | Keep | Needed by pciutils, systemd |
| highway | 1.4.0-1 | 1245399 | 10525816 | Desktop | Keep | Needed by chromium, libjxl |
| libx11 | 1.8.14-1 | 2120220 | 10322928 | Desktop | Keep | Needed by at-spi2-core, cairo, chromium |
| bash | 5.3.20-1 | 0 | 10055840 | Base | Keep | Needed by at-spi2-core, audit, avahi |
| groff | 1.24.2-1 | 2549540 | 9551868 | Bootstrap | Keep | Needed by man-db |
| fftw | 3.3.11-1 | 2799340 | 9253687 | Desktop | Keep | Needed by pipewire-audio |
| openssl-3 | 3.5.10-1 | 2604344 | 8950868 | Bootstrap | Drop | Needed by python |
| pcre2 | 10.50-1 | 1881295 | 8747090 | Base | Keep | Needed by glib2, grep, less |
| gnutls | 3.8.14-1 | 0 | 8699431 | Base | Keep | Needed by glib-networking, gnupg, libcups |
| spirv-tools | 1:1.4.370.0-1 | 2242372 | 8560130 | Desktop | Keep | Needed by mesa |
| sudo | 1.9.17.p2-7 | 0 | 8232381 | Base | Keep | guest administration |
| ttf-jetbrains-mono | 2.304-2 | 834412 | 7801607 | Desktop | Keep | terminal font checked by Grow |
| adwaita-fonts | 51.0-2 | 2276345 | 7627210 | Desktop | Keep | Needed by gsettings-desktop-schemas, gtk3 |
| abseil-cpp | 20260817.0-2 | 1414389 | 7497607 | Desktop | Keep | Needed by webrtc-audio-processing-1 |
| linux-api-headers | 7.3-1 | 0 | 7410915 | Base | Keep | Needed by glibc, libbpf |
| leancrypto | 1.9.1-1 | 0 | 7348859 | Base | Keep | Needed by gnutls |
| libjxl | 0.13.0-1 | 1957900 | 7194253 | Desktop | Keep | Needed by glycin |
| btrfs-progs | 7.3-1 | 0 | 7104901 | Base | Keep | root filesystem maintenance |
| openssh | 10.6p2-1 | 0 | 7092155 | Base | Drop | serial console suffices |
| gsettings-desktop-schemas | 51.0-1 | 907739 | 6975440 | Desktop | Keep | Needed by at-spi2-core, xdg-desktop-portal-gtk |
| db5.3 | 5.3.28-7 | 1320537 | 6792639 | Bootstrap | Keep | Needed by perl |
| libisl | 0.28-1 | 980886 | 6191080 | Bootstrap | Drop | Needed by gcc |
| shared-mime-info | 2.5.1-2 | 783722 | 6111615 | Desktop | Keep | Needed by gdk-pixbuf2, gtk3 |
| libpipewire | 1:1.6.12-1 | 1562082 | 6061874 | Desktop | Keep | Needed by libwireplumber, pipewire, pipewire-audio |
| harfbuzz | 15.2.0-1 | 1625347 | 5988636 | Desktop | Keep | Needed by chromium, gtk3, librsvg |
| nss | 3.135-1 | 1821369 | 5749980 | Desktop | Keep | Needed by chromium |
| e2fsprogs | 1.47.4-1 | 0 | 5541430 | Base | Keep | Needed by krb5 |
| pacman | 7.1.0.r9.g54d9411-4 | 0 | 5284716 | Base | Keep | Needed by archlinux-keyring, base |
| krb5 | 1.22.4-1 | 1409844 | 4950429 | Base | Keep | Needed by audit, curl, libsoup3 |
| elfutils | 0.197-1 | 738476 | 4713700 | Bootstrap | Drop | Needed by debugedit |
| pipewire-audio | 1:1.6.12-1 | 1368783 | 4663719 | Desktop | Keep | Needed by pipewire-alsa, pipewire-pulse |
| ttf-liberation | 2.1.5-2 | 1603926 | 4364854 | Desktop | Keep | Needed by chromium |
| opus | 1.6.1-1 | 3451036 | 4357129 | Desktop | Keep | Needed by chromium, libsndfile, pipewire-audio |
| ncurses | 6.6-2 | 0 | 4289967 | Base | Keep | Needed by bash, gettext, lame |
| gawk | 5.4.1-1 | 0 | 4285308 | Base | Keep | Needed by base, libmakepkg-dropins, mkinitcpio |
| at-spi2-core | 2.62.2-1 | 607352 | 4240164 | Desktop | Keep | Needed by chromium, gtk3 |
| iana-etc | 20260617-1 | 0 | 4213221 | Base | Keep | Needed by filesystem |
| tinysparql | 3.12.0-1 | 1113070 | 4115278 | Desktop | Keep | Needed by gtk3 |
| libxcb | 1.17.0-1 | 1019918 | 4055289 | Desktop | Keep | Needed by cairo, chromium, gst-plugins-base-libs |
| systemd-libs | 262.2-1 | 0 | 3964991 | Base | Keep | Needed by at-spi2-core, avahi, brightnessctl |
| cryptsetup | 2.8.9-1 | 0 | 3941259 | Base | Keep | Needed by systemd |
| tpm2-tss | 4.2.2s-2 | 0 | 3827444 | Base | Keep | Needed by gnupg, libsecret |
| shadow | 4.20.5.arch1-1 | 1230761 | 3768239 | Base | Keep | Needed by base, util-linux |
| libgfortran | 16.2.1+r23+gd564253eb6c8-1 | 0 | 3684588 | Base | Keep | Needed by gcc-libs |
| libglvnd | 1.7.1-1 | 337807 | 3545731 | Desktop | Keep | GL dispatch |
| libp11-kit | 0.26.6-1 | 0 | 3500444 | Base | Keep | Needed by gnutls, p11-kit |
| libelf | 0.197-1 | 0 | 3494644 | Base | Keep | Needed by binutils, gstreamer, iproute2 |
| kbd | 2.10.0-1 | 0 | 3449841 | Base | Keep | Needed by systemd |
| source-highlight | 3.1.9-19 | 723615 | 3427175 | Bootstrap | Drop | Needed by gdb |
| iproute2 | 7.3.0-1 | 0 | 3262545 | Base | Keep | Needed by base |
| libxml2 | 2.15.4-1 | 0 | 3216638 | Base | Keep | Needed by chromium, gettext, libarchive |
| gdk-pixbuf2 | 2.44.8-1 | 509116 | 3153954 | Desktop | Keep | Needed by gtk-update-icon-cache, gtk3, librsvg |
| xz | 5.8.5-1 | 0 | 3153017 | Base | Keep | Needed by base, file, grub |
| pam | 1.7.3-1 | 0 | 3081792 | Base | Keep | Needed by kbd, libcap, shadow |
| libfdk-aac | 3.0.0-1 | 1360737 | 2947565 | Desktop | Keep | Needed by pipewire-audio |
| libstdc++ | 16.2.1+r23+gd564253eb6c8-1 | 0 | 2944139 | Base | Keep | Needed by abseil-cpp, binutils, chromium |
| tar | 1.35-5 | 0 | 2936350 | Base | Keep | Needed by base |
| libunistring | 1.5-1 | 0 | 2909182 | Base | Keep | Needed by gettext, gnutls, libidn2 |
| procps-ng | 4.0.8-1 | 0 | 2875246 | Base | Keep | Needed by base |
| libjpeg-turbo | 3.2.1-1 | 617802 | 2786543 | Desktop | Keep | Needed by chromium, grim, gst-plugins-base-libs |
| libepoxy | 1.5.10-3 | 312656 | 2766939 | Desktop | Keep | Needed by gtk3 |
| man-db | 2.13.3-1 | 1283233 | 2645676 | Desktop | Keep | Grow manual index check |
| bison | 3.8.2-8 | 784715 | 2644706 | Bootstrap | Drop | Needed by base-devel |
| ttf-nerd-fonts-symbols-mono | 3.5.1-1 | 1457769 | 2610012 | Desktop | Keep | symbols checked by Grow |
| pango | 1:1.59.0-1 | 463693 | 2522047 | Desktop | Keep | Needed by chromium, gtk3, librsvg |
| iptables | 1:1.8.13-1 | 0 | 2465703 | Base | Keep | Needed by iproute2 |
| libtool | 2.6.2-5 | 439406 | 2452271 | Bootstrap | Drop | Needed by base-devel |
| curl | 8.24.0-1 | 0 | 2412900 | Base | Keep | Needed by gettext, libelf, libproxy |
| openh264 | 2.7.0-1 | 697090 | 2397408 | Desktop | Keep | Needed by chromium |
| gperftools | 2.19.3-1 | 580095 | 2386755 | Desktop | Keep | Needed by libjxl |
| autoconf | 2.73-1 | 668651 | 2359671 | Bootstrap | Drop | Needed by base-devel |
| adwaita-icon-theme-legacy | 46.2-4 | 2275878 | 2339026 | Desktop | Keep | Needed by adwaita-icon-theme |
| libnl | 3.12.0-1 | 0 | 2222797 | Base | Keep | Needed by libpcap |
| libcap | 2.78-1 | 0 | 2177888 | Base | Keep | Needed by avahi, bubblewrap, coreutils |
| libsoup3 | 3.8.2-1 | 436907 | 2155478 | Desktop | Keep | Needed by tinysparql |
| spandsp | 3.1.2-1 | 543252 | 2144984 | Desktop | Keep | Needed by pipewire-audio |
| libgcrypt | 1.12.5-1 | 0 | 2070616 | Base | Keep | Needed by btrfs-progs, chromium, gnupg |
| simdutf | 9.3.3-1 | 346593 | 2005416 | Desktop | Keep | Needed by chromium |
| avahi | 1:0.9rc5-2 | 435520 | 1975366 | Desktop | Keep | Needed by libcups, pipewire-pulse, tinysparql |
| libasan | 16.2.1+r23+gd564253eb6c8-1 | 0 | 1974116 | Base | Keep | Needed by gcc-libs |
| findutils | 4.11.0-1 | 0 | 1965172 | Base | Keep | Needed by base, ca-certificates-utils, libmakepkg-dropins |
| dav1d | 1.5.5-1 | 690625 | 1944318 | Desktop | Keep | Needed by chromium, librsvg |
| xdg-desktop-portal | 1.22.2-1 | 462615 | 1931593 | Desktop | Keep | desktop portals |
| cairo | 1.18.6-1 | 712052 | 1858947 | Desktop | Keep | Needed by chromium, glycin, grim |
| alsa-lib | 1.2.16.1-1 | 540042 | 1839539 | Desktop | Keep | Needed by chromium, mpg123, pipewire-audio |
| freetype2 | 2.15.0-1 | 593190 | 1825748 | Desktop | Keep | Needed by cairo, chromium, fontconfig |
| archlinux-keyring | 20261204-1 | 0 | 1817333 | Base | Keep | Needed by base |
| libwireplumber | 0.5.21-1 | 320489 | 1809254 | Desktop | Keep | Needed by wireplumber |
| automake | 1.20-1 | 669806 | 1770197 | Bootstrap | Drop | Needed by base-devel |
| gtest | 1.18.0-1 | 408829 | 1748074 | Desktop | Keep | Needed by abseil-cpp, highway |
| tzdata | 2026f-1 | 0 | 1742467 | Base | Keep | Needed by glibc |
| make | 4.4.1-3 | 529562 | 1741499 | Bootstrap | Drop | Needed by base-devel |
| libwacom | 2.20.1-1 | 191300 | 1692048 | Desktop | Keep | Needed by libinput |
| lua | 5.5.1-1 | 400516 | 1670806 | Desktop | Keep | Needed by libinput, wireplumber |
| licenses | 20240728-1 | 0 | 1617309 | Base | Keep | Needed by base |
| diffutils | 3.12-2 | 0 | 1576440 | Base | Keep | Needed by mkinitcpio |
| readline | 8.3.6-1 | 0 | 1573521 | Base | Keep | Needed by bash, gdbm, gnupg |
| libpulse | 17.0+r134+g77d25a1e6-2 | 424299 | 1560058 | Desktop | Keep | Needed by chromium, pipewire-pulse |
| webrtc-audio-processing-1 | 1.3-6 | 560285 | 1548999 | Desktop | Keep | Needed by pipewire-audio |
| xorgproto | 2026.1-1 | 249666 | 1541082 | Desktop | Keep | Needed by libx11, libxau, libxcomposite |
| libtsan | 16.2.1+r23+gd564253eb6c8-1 | 0 | 1527644 | Base | Keep | Needed by gcc-libs |
| orc | 0.4.44-1 | 357190 | 1518117 | Desktop | Keep | Needed by gst-plugins-base-libs |
| zstd | 1.6.0-1 | 0 | 1460672 | Base | Keep | Needed by binutils, btrfs-progs, chromium |
| util-linux-libs | 2.42.4-1 | 0 | 1459403 | Base | Keep | Needed by btrfs-progs, cryptsetup, e2fsprogs |
| fontconfig | 2:2.18.4-1 | 420360 | 1403626 | Desktop | Keep | Needed by cairo, chromium, glycin |
| wireplumber | 0.5.21-1 | 325321 | 1389188 | Desktop | Keep | audio session manager |
| libtiff | 4.7.2-2 | 422932 | 1387341 | Desktop | Keep | Needed by lcms2, spandsp |
| pipewire | 1:1.6.12-1 | 286594 | 1361016 | Desktop | Keep | Needed by pipewire-alsa, pipewire-audio, pipewire-pulse |
| libarchive | 3.8.11-2 | 0 | 1342541 | Base | Keep | Needed by mkinitcpio, pacman |
| libdrm | 2.4.134-1 | 367774 | 1341788 | Desktop | Keep | Needed by chromium, gst-plugins-base-libs, libva |
| libmysofa | 1.3.5-1 | 1166594 | 1329362 | Desktop | Keep | Needed by pipewire-audio |
| flex | 2.7.20-1 | 381917 | 1315687 | Bootstrap | Drop | Needed by base-devel |
| libthai | 0.1.30-1 | 276504 | 1304396 | Desktop | Keep | Needed by pango |
| libcolord | 1.4.8-2 | 190198 | 1299722 | Desktop | Keep | Needed by gtk3 |
| p11-kit | 0.26.6-1 | 0 | 1293448 | Base | Keep | Needed by ca-certificates-utils, nss |
| libevent | 2.1.13-3 | 0 | 1272722 | Base | Keep | Needed by libverto |
| mpg123 | 1.34.1-1 | 473587 | 1256249 | Desktop | Keep | Needed by lame, libsndfile |
| gdb-common | 18.1-2 | 125695 | 1218329 | Bootstrap | Drop | Needed by gdb |
| nftables | 1:1.1.7-3 | 0 | 1210499 | Base | Keep | Needed by iptables |
| libgpg-error | 1.62-1 | 0 | 1204047 | Base | Keep | Needed by gnupg, gpgme, libassuan |
| flac | 1.5.0-1 | 343225 | 1195836 | Desktop | Keep | Needed by chromium, libsndfile |
| lame | 4.0-1 | 319710 | 1155547 | Desktop | Keep | Needed by libsndfile |
| libsecret | 0.21.8.2-1 | 0 | 1140809 | Base | Keep | Needed by pinentry |
| audit | 4.2.2-1 | 0 | 1117917 | Base | Keep | Needed by dbus, dbus-broker, pam |
| libxkbcommon | 1.13.3-1 | 290443 | 1109712 | Desktop | Keep | Needed by chromium, gtk3, slurp |
| brotli | 1.2.1-1 | 0 | 1107045 | Base | Keep | Needed by chromium, curl, freetype2 |
| qemu-guest-agent | 11.1.4-1 | 0 | 1101657 | Base | Drop | no guest agent channel |
| libwebp | 1.6.0-2 | 339664 | 1085357 | Desktop | Keep | Needed by chromium, libtiff |
| nettle | 4.0-1 | 0 | 1083098 | Base | Keep | Needed by gnutls |
| xcb-proto | 1.17.0-4 | 133206 | 1076752 | Desktop | Keep | Needed by libxcb |
| json-glib | 1.10.8-1 | 177781 | 1063459 | Desktop | Keep | Needed by tinysparql, xdg-desktop-portal |
| gmp | 6.3.0-3 | 0 | 1061616 | Base | Keep | Needed by coreutils, gnutls, mpfr |
| mpfr | 4.2.2-1 | 0 | 1060163 | Base | Keep | Needed by gawk |
| dbus | 1.16.6-1 | 0 | 1059365 | Base | Keep | Needed by at-spi2-core, avahi, chromium |
| libva | 2.24.1-1 | 210646 | 1043980 | Desktop | Keep | Needed by chromium |
| cpio | 2.15-3 | 234991 | 1030201 | Bootstrap | Drop | Needed by debugedit |
| ca-certificates-mozilla | 3.135-1 | 0 | 1029619 | Base | Keep | Needed by ca-certificates |
| graphene | 1.10.8-2 | 108568 | 1025528 | Desktop | Keep | Needed by gst-plugins-base-libs |
| lv2 | 1.18.10-2 | 158049 | 1025520 | Desktop | Keep | Needed by lilv, sratom |
| libsndfile | 1.2.2-4 | 321153 | 977515 | Desktop | Keep | Needed by libpulse, pipewire-audio |
| adwaita-icon-theme | 51.0-1 | 202148 | 964678 | Desktop | Keep | Needed by gtk3 |
| libbpf | 1.8.0-1 | 0 | 929654 | Base | Keep | Needed by iproute2 |
| grep | 3.12-2 | 0 | 920241 | Base | Keep | Needed by base, libmakepkg-dropins, mkinitcpio |
| oniguruma | 6.9.10-3 | 226706 | 915574 | Desktop | Keep | Needed by jq |
| wayland | 1.26.0-1 | 153145 | 897135 | Desktop | Keep | scanner and client libraries |
| libvorbis | 1.3.7-4 | 186353 | 874147 | Desktop | Keep | Needed by libsndfile |
| device-mapper | 2.03.44-1 | 0 | 873603 | Base | Keep | Needed by cryptsetup, grub |
| luajit | 2.1.1795877850+b82d612-1 | 350482 | 872067 | Bootstrap | Drop | Retired under Plan 73; replaced by `lua` (Lua 5.5) |
| libinput | 1.33.0-1 | 245209 | 862793 | Desktop | Keep | keyboard and mouse |
| libxslt | 1.1.45-5 | 219745 | 829989 | Desktop | Keep | Needed by chromium |
| libcups | 2:2.4.21-1 | 291672 | 828340 | Desktop | Keep | Needed by chromium, gtk3 |
| duktape | 2.7.0-7 | 180479 | 822248 | Desktop | Keep | Needed by libproxy |
| gpgme | 2.3.1-1 | 0 | 809620 | Base | Keep | Needed by pacman |
| gc | 8.2.12-1 | 241204 | 800003 | Bootstrap | Drop | Needed by guile |
| psmisc | 23.7-2 | 0 | 799377 | Base | Keep | Needed by base |
| libngtcp2 | 1.26.0-2 | 0 | 789170 | Base | Keep | Needed by curl |
| pixman | 0.46.4-1 | 291455 | 774270 | Desktop | Keep | Needed by cairo |
| libhwasan | 16.2.1+r23+gd564253eb6c8-1 | 0 | 757548 | Base | Keep | Needed by gcc-libs |
| nspr | 4.41-1 | 206689 | 752865 | Desktop | Keep | Needed by chromium, nss |
| gdbm | 1.26-2 | 0 | 752748 | Base | Keep | Needed by avahi, libsasl, man-db |
| glib-networking | 1:2.90.1-1 | 156027 | 747615 | Desktop | Keep | Needed by libsoup3 |
| sed | 4.10-2 | 0 | 745601 | Base | Keep | Needed by base, gzip, libmakepkg-dropins |
| m4 | 1.4.21-2 | 281037 | 743983 | Bootstrap | Drop | Needed by autoconf, base-devel, bison |
| lcms2 | 2.20-1 | 238748 | 730447 | Desktop | Keep | Needed by glycin, libcolord |
| libpcap | 1.11.1-1 | 0 | 721918 | Base | Keep | Needed by iptables |
| alsa-ucm-conf | 1.2.16.1-1 | 134369 | 709032 | Desktop | Keep | Needed by alsa-lib |
| pinentry | 1.3.3-1 | 0 | 692067 | Base | Keep | Needed by gnupg |
| iputils | 20250605-1 | 0 | 681015 | Base | Keep | Needed by base |
| libldap | 2.7.2-3 | 0 | 677346 | Base | Keep | Needed by gnupg, krb5, sudo |
| gnulib-l10n | 20241231-1 | 0 | 644166 | Base | Keep | Needed by gettext |
| libpng | 1.6.59-1 | 265171 | 611925 | Desktop | Keep | Needed by cairo, freetype2, gst-plugins-base-libs |
| fuse3 | 3.18.3-1 | 146742 | 585136 | Desktop | Keep | Needed by xdg-desktop-portal |
| expat | 2.11.0-1 | 0 | 581997 | Base | Keep | Needed by avahi, chromium, dbus |
| pipewire-pulse | 1:1.6.12-1 | 223674 | 579652 | Desktop | Keep | Pulse audio compatibility |
| liblsan | 16.2.1+r23+gd564253eb6c8-1 | 0 | 573212 | Base | Keep | Needed by gcc-libs |
| efivar | 39-2 | 0 | 559232 | Base | Keep | Needed by efibootmgr |
| libsasl | 2.1.28-6 | 0 | 553387 | Base | Keep | Needed by libldap |
| lz4 | 1:1.11.1-1 | 0 | 550000 | Base | Keep | Needed by libarchive, systemd, systemd-libs |
| mkinitcpio-busybox | 1.36.1-1 | 0 | 536952 | Base | Keep | Needed by mkinitcpio |
| libubsan | 16.2.1+r23+gd564253eb6c8-1 | 0 | 520076 | Base | Keep | Needed by gcc-libs |
| libssh2 | 1.11.1-8 | 0 | 514626 | Base | Keep | Needed by curl |
| libdatrie | 0.2.14-1 | 112102 | 509877 | Desktop | Keep | Needed by libthai |
| lm_sensors | 1:3.6.2-1 | 136777 | 498326 | Desktop | Keep | Needed by mesa |
| jq | 1.8.2-1 | 213086 | 492406 | Desktop | Keep | Grow JSON command |
| liburing | 2.15-1 | 0 | 489708 | Base | Keep | Needed by fuse3 |
| dconf | 51.0-1 | 114086 | 481506 | Desktop | Keep | Needed by gsettings-desktop-schemas, gsettings-system-schemas, gtk3 |
| libstemmer | 3.2.1-1 | 145352 | 461658 | Desktop | Keep | Needed by tinysparql |
| libogg | 1.3.6-1 | 202092 | 460025 | Desktop | Keep | Needed by flac, libsndfile, libvorbis |
| libtirpc | 1.3.8-1 | 0 | 449916 | Base | Keep | Needed by libnsl, pam |
| libgomp | 16.2.1+r23+gd564253eb6c8-1 | 0 | 447361 | Base | Keep | Needed by fftw, gcc-libs, gettext |
| xxhash | 0.8.4-1 | 108215 | 443052 | Bootstrap | Drop | Needed by debugedit, gdb |
| xdg-desktop-portal-gtk | 1.15.3-2 | 109595 | 438182 | Desktop | Keep | desktop file chooser |
| libxi | 1.8.4-1 | 75634 | 432364 | Desktop | Keep | Needed by at-spi2-core, gst-plugins-base-libs, gtk3 |
| pciutils | 3.15.0-1 | 0 | 428006 | Base | Keep | Needed by base, chromium |
| lmdb | 0.9.35-1 | 0 | 422913 | Base | Keep | Needed by krb5 |
| dosfstools | 4.2-5 | 0 | 419037 | Base | Keep | Arch boot volume maintenance |
| libnghttp2 | 1.71.0-1 | 0 | 413479 | Base | Keep | Needed by curl, libsoup3 |
| lzo | 2.10-5 | 0 | 395669 | Base | Keep | Needed by btrfs-progs, cairo |
| libidn2 | 2.3.8-1 | 0 | 384496 | Base | Keep | Needed by curl, gnutls, iputils |
| dbus-broker | 37-3 | 0 | 366227 | Base | Keep | Needed by dbus-broker-units |
| pkgconf | 3.0.11-1 | 125199 | 361592 | Bootstrap | Drop | build library discovery |
| kmod | 34.4-1 | 0 | 355236 | Base | Keep | Needed by linux, mkinitcpio, pciutils |
| giflib | 6.1.3-2 | 103824 | 353525 | Desktop | Keep | Needed by libjxl |
| acl | 2.4.0-1 | 0 | 353496 | Base | Keep | Needed by coreutils, gettext, libarchive |
| libksba | 1.8.1-1 | 0 | 351565 | Base | Keep | Needed by gnupg |
| less | 1:710-1 | 172837 | 345770 | Desktop | Keep | Needed by man-db |
| alsa-topology-conf | 1.2.5.1-4 | 13830 | 343788 | Desktop | Keep | Needed by alsa-lib |
| mpdecimal | 4.0.1-3 | 105687 | 338863 | Bootstrap | Drop | Needed by python |
| libcloudproviders | 0.4.2-1 | 48969 | 335892 | Desktop | Keep | Needed by gtk3 |
| bluez-libs | 5.88-1 | 95223 | 324809 | Desktop | Keep | Needed by pipewire-audio |
| libseccomp | 2.6.2-1 | 0 | 320933 | Base | Keep | Needed by file, glycin, man-db |
| xdg-utils | 1.2.1-2 | 61249 | 318148 | Desktop | Keep | Needed by chromium |
| libquadmath | 16.2.1+r23+gd564253eb6c8-1 | 0 | 316008 | Base | Keep | Needed by fftw, gcc-libs |
| libxext | 1.3.7-1 | 107586 | 315129 | Desktop | Keep | Needed by cairo, chromium, gst-plugins-base-libs |
| libunwind | 1.8.3-1 | 134569 | 309837 | Desktop | Keep | Needed by gperftools, gstreamer |
| liblc3 | 1.1.3-2 | 122066 | 297164 | Desktop | Keep | Needed by pipewire-audio |
| zlib-ng | 2.3.3-1 | 114796 | 289867 | Bootstrap | Drop | Needed by git |
| libsysprof-capture | 51.0-1 | 0 | 288998 | Base | Keep | Needed by glib2, libsoup3, pango |
| jansson | 2.15.1-1 | 0 | 287251 | Base | Keep | Needed by binutils, nftables |
| libnghttp3 | 1.19.0-1 | 0 | 286699 | Base | Keep | Needed by curl |
| libtasn1 | 4.21.0-1 | 0 | 284533 | Base | Keep | Needed by gnutls, libp11-kit, p11-kit |
| libedit | 20260512_3.1-1 | 0 | 280288 | Base | Keep | Needed by llvm-libs |
| libnftnl | 1.3.2-1 | 0 | 271507 | Base | Keep | Needed by iptables, nftables |
| fribidi | 1.0.18-1 | 76764 | 269686 | Desktop | Keep | Needed by gtk3, pango |
| numactl | 2.0.19-1 | 0 | 246970 | Base | Keep | Needed by fuse3 |
| libassuan | 3.0.0-1 | 0 | 245206 | Base | Keep | Needed by gnupg, gpgme, pinentry |
| popt | 1.19-2 | 0 | 241164 | Base | Keep | Needed by cryptsetup, efibootmgr |
| attr | 2.6.0-1 | 0 | 240294 | Base | Keep | Needed by coreutils, gettext |
| libusb | 1.0.30-1 | 0 | 238616 | Base | Keep | Needed by gnupg, pipewire-audio |
| zlib | 1:1.4-1 | 0 | 234054 | Base | Keep | Needed by binutils, btrfs-progs, cairo |
| libevdev | 1.14.0-1 | 61733 | 230305 | Desktop | Keep | Needed by libinput, libwacom |
| libpsl | 0.21.5-2 | 0 | 228063 | Base | Keep | Needed by curl, libsoup3 |
| mkinitcpio | 42.2-1 | 0 | 224249 | Base | Keep | Needed by linux |
| sbc | 2.2-1 | 51117 | 216562 | Desktop | Keep | Needed by pipewire-audio |
| keyutils | 1.6.3-4 | 0 | 211289 | Base | Keep | Needed by krb5 |
| lilv | 0.28.0-1 | 66412 | 210525 | Desktop | Keep | Needed by pipewire-audio |
| graphite | 1:1.3.15-1 | 86864 | 206818 | Desktop | Keep | Needed by harfbuzz |
| alsa-card-profiles | 1:1.6.12-1 | 28969 | 203568 | Desktop | Keep | Needed by pipewire-audio |
| json-c | 0.19-1 | 0 | 203194 | Base | Keep | Needed by cryptsetup, gettext, libelf |
| double-conversion | 3.4.0-1 | 59483 | 199847 | Desktop | Keep | Needed by chromium |
| libxcrypt | 4.5.2-1 | 0 | 199801 | Base | Keep | Needed by mkinitcpio-busybox, pam, perl |
| libmpc | 1.4.1-1 | 94077 | 196392 | Bootstrap | Drop | Needed by gcc |
| desktop-file-utils | 0.29-1 | 48999 | 193580 | Desktop | Keep | Needed by gtk3 |
| libcap-ng | 1.0-1 | 0 | 186165 | Base | Keep | Needed by audit, dbus, dbus-broker |
| libgcc | 16.2.1+r23+gd564253eb6c8-1 | 0 | 185836 | Base | Keep | Needed by abseil-cpp, at-spi2-core, binutils |
| libgudev | 238-4 | 29422 | 182148 | Desktop | Keep | Needed by gst-plugins-base-libs, libwacom, xdg-desktop-portal |
| serd | 0.32.10-1 | 66547 | 176257 | Desktop | Keep | Needed by lilv, sord, sratom |
| jbigkit | 2.2-1 | 56852 | 175730 | Desktop | Keep | Needed by libtiff |
| gzip | 1.15-1 | 0 | 174659 | Base | Keep | Needed by base, kbd, mkinitcpio |
| perl-timedate | 2.38-1 | 69907 | 174267 | Bootstrap | Drop | Needed by perl-mailtools |
| patch | 2.8.1-1 | 88043 | 173875 | Bootstrap | Drop | Needed by base-devel |
| libnetfilter_conntrack | 1.1.1-1 | 0 | 164057 | Base | Keep | Needed by iptables |
| bzip2 | 1.0.8-6 | 0 | 148479 | Base | Keep | Needed by base, file, freetype2 |
| libdeflate | 1.26-1 | 65298 | 146456 | Desktop | Keep | Needed by libtiff |
| fakeroot | 2:1.37.2-1 | 79170 | 145090 | Bootstrap | Drop | Needed by base-devel |
| debugedit | 5.4-1 | 53225 | 138892 | Bootstrap | Drop | Needed by base-devel |
| zix | 0.8.2-1 | 45532 | 137996 | Desktop | Keep | Needed by lilv, sord |
| libxdmcp | 1.1.5-2 | 27949 | 135580 | Desktop | Keep | Needed by libxcb |
| libxft | 2.3.9-1 | 61873 | 134018 | Desktop | Keep | Needed by pango |
| libffi | 3.8.3-1 | 0 | 131277 | Base | Keep | Needed by chromium, glib2, libp11-kit |
| sord | 0.16.22-1 | 37647 | 123244 | Desktop | Keep | Needed by lilv, sratom |
| argon2 | 20190702-7 | 35344 | 112732 | Desktop | Keep | tam-hide password hashing |
| libxtst | 1.2.6-1 | 27132 | 111656 | Desktop | Keep | Needed by at-spi2-core |
| perl-mailtools | 2.22-3 | 59900 | 106745 | Bootstrap | Drop | Needed by git |
| libproxy | 0.5.12-1 | 30478 | 103264 | Desktop | Keep | Needed by glib-networking |
| libxrender | 0.9.13-1 | 30862 | 100754 | Desktop | Keep | Needed by cairo, gtk3, libxcursor |
| libldac | 2.0.2.6-1 | 37955 | 100262 | Desktop | Keep | Needed by pipewire-audio |
| bubblewrap | 0.13.1-1 | 41315 | 99750 | Desktop | Keep | Needed by glycin |
| minizip | 1:1.4-1 | 33007 | 98437 | Desktop | Keep | Needed by chromium |
| libpipeline | 1.5.8-1 | 41723 | 94453 | Desktop | Keep | Needed by man-db |
| libobjc | 16.2.1+r23+gd564253eb6c8-1 | 0 | 94212 | Base | Keep | Needed by gcc-libs |
| npth | 1.8-1 | 0 | 88201 | Base | Keep | Needed by gnupg |
| efibootmgr | 18-4 | 0 | 85863 | Base | Keep | Arch EFI maintenance |
| libxrandr | 1.5.5-1 | 28139 | 73087 | Desktop | Keep | Needed by chromium, gtk3 |
| libnsl | 2.0.1-2 | 0 | 71818 | Base | Keep | Needed by pam |
| libxcursor | 1.2.3-1 | 33749 | 71422 | Desktop | Keep | Needed by gtk3 |
| libverto | 0.3.2-6 | 0 | 70030 | Base | Keep | Needed by krb5 |
| libxv | 1.0.13-1 | 35784 | 61659 | Desktop | Keep | Needed by gst-plugins-base-libs |
| libdaemon | 0.14-6 | 19660 | 59932 | Desktop | Keep | Needed by avahi |
| libpciaccess | 0.19.1-1 | 23448 | 59562 | Desktop | Keep | Needed by libdrm |
| ttf-nerd-fonts-symbols-common | 3.5.1-1 | 7784 | 58456 | Desktop | Keep | Needed by ttf-nerd-fonts-symbols-mono |
| libfreeaptx | 0.2.2-1 | 19485 | 57863 | Desktop | Keep | Needed by pipewire-audio |
| hicolor-icon-theme | 0.18-1 | 13337 | 55627 | Desktop | Keep | Needed by adwaita-icon-theme, adwaita-icon-theme-legacy, chromium |
| sratom | 0.6.22-1 | 20953 | 54504 | Desktop | Keep | Needed by lilv |
| xorg-xprop | 1.2.8-1 | 26380 | 53454 | Desktop | Keep | Needed by at-spi2-core |
| mtdev | 1.1.7-1 | 17246 | 52737 | Desktop | Keep | Needed by libinput |
| libasyncns | 1:0.8+r3+g68cd5af-3 | 17309 | 49043 | Desktop | Keep | Needed by libpulse |
| libebur128 | 1.2.6-2 | 17895 | 47464 | Desktop | Keep | Needed by pipewire-audio |
| libnfnetlink | 1.0.2-2 | 0 | 47204 | Base | Keep | Needed by iptables, libnetfilter_conntrack |
| grim | 1.5.0-2 | 19381 | 47077 | Desktop | Keep | capture command checked by Grow |
| perl-error | 0.17032-1 | 22053 | 43402 | Bootstrap | Drop | Needed by git |
| gtk-update-icon-cache | 1:4.24.2-1 | 18119 | 41088 | Desktop | Keep | Needed by gtk3 |
| slurp | 1.5.0-2 | 18788 | 39477 | Desktop | Keep | capture selection checked by Grow |
| libxfixes | 6.0.2-1 | 14237 | 38139 | Desktop | Keep | Needed by chromium, gtk3, libva |
| libatomic | 16.2.1+r23+gd564253eb6c8-1 | 0 | 38092 | Base | Keep | Needed by gcc-libs |
| libxxf86vm | 1.1.7-1 | 16030 | 36266 | Desktop | Keep | Needed by mesa |
| libmnl | 1.0.5-2 | 0 | 35012 | Base | Keep | Needed by iptables, libnetfilter_conntrack, libnftnl |
| which | 2.25-1 | 16798 | 31290 | Bootstrap | Drop | Needed by base-devel |
| brightnessctl | 0.5.1-3 | 11331 | 29066 | Desktop | Keep | declared brightness command |
| pacman-mirrorlist | 20260610-1 | 0 | 27292 | Base | Keep | Needed by pacman |
| libxss | 1.2.5-1 | 14444 | 27118 | Desktop | Keep | Needed by chromium |
| libxinerama | 1.1.6-1 | 10229 | 25196 | Desktop | Keep | Needed by gtk3 |
| libxcomposite | 0.4.7-1 | 11961 | 24653 | Desktop | Keep | Needed by chromium, gtk3 |
| filesystem | 2025.10.12-1 | 0 | 24551 | Base | Keep | Needed by base, glibc, mkinitcpio |
| libxau | 1.0.12-1 | 11633 | 23152 | Desktop | Keep | Needed by libxcb |
| libxdamage | 1.1.7-1 | 7465 | 17973 | Desktop | Keep | Needed by chromium, gtk3 |
| libxshmfence | 1.3.3-1 | 6113 | 17293 | Desktop | Keep | Needed by mesa |
| gsettings-system-schemas | 51.0-1 | 6242 | 16204 | Desktop | Keep | Needed by glib-networking, gsettings-desktop-schemas |
| ca-certificates-utils | 20240618-1 | 0 | 13960 | Base | Keep | Needed by ca-certificates-mozilla |
| libmakepkg-dropins | 20-2 | 0 | 11493 | Base | Keep | Needed by pacman |
| systemd-sysvcompat | 262.2-1 | 0 | 2913 | Base | Keep | Needed by base |
| pambase | 20260616-1 | 0 | 2794 | Base | Keep | Needed by pam |
| pipewire-alsa | 1:1.6.12-1 | 5419 | 1218 | Desktop | Keep | ALSA audio routing |
| fuse-common | 3.18.3-1 | 2837 | 725 | Desktop | Keep | Needed by fuse3 |
| default-cursors | 3-1 | 2372 | 30 | Desktop | Keep | Needed by libxcursor, wayland |
| base | 3-3 | 0 | 0 | Base | Keep | Arch base contract |
| base-devel | 1-2 | 2100 | 0 | Bootstrap | Drop | bootstrap build group |
| ca-certificates | 20240618-1 | 0 | 0 | Base | Keep | Needed by curl |
| dbus-broker-units | 37-3 | 0 | 0 | Base | Keep | Needed by dbus-units |
| dbus-units | 37-3 | 0 | 0 | Base | Keep | Needed by systemd |
| gcc-libs | 16.2.1+r23+gd564253eb6c8-1 | 0 | 0 | Base | Keep | Needed by base, double-conversion, flac |

## Nested Linux desktop in 0.2.0

The VM audit above is a reference. The WSL trial uses the current
distribution's libraries. [Arch package list](packages) is the one-time
setup. Git, Make, GCC and pkgconf build the pinned sources. ncurses
provides tic for the terminal. Mesa and libglvnd supply software rendering
and graphics interfaces. libinput is linked by tam-pane even when input
comes from the parent compositor. The dock uses D-Bus, Wayland, GLib and
GdkPixbuf. DejaVu supplies readable fonts and Chromium runs the local form.

[pins.mk](../pins.mk) selects five public 0.8.5 commits. libtam and
tam-atom are linked into the programs. tam-pane embeds its own Lua.
tam-twig supplies tam-dock and tam-last supplies the terminal and terminfo.
No bootloader, guest kernel, VM, system desktop services or Grow installation
are involved. The test can use grim for optional screenshots.

## Mac guest dependency audit

[P03](../plans/P03-mac-app.md) tests Apple's Command Line Tools,
AppKit and Virtualization with a stock ARM64 guest. Recheck the five
demo pins, guest kernel, virtual graphics and input, fonts and Chromium
on the selected ARM64 base. Record measured package versions and sizes
separately from the x86_64 figures above.

## First Mac VM trial, 2026-12-17

M1 MacBook Pro, 16 GB, macOS 27.2.1. Command Line Tools SDK 11.3 was
too old; SDK 27.3 with Apple clang 21.0.0 compiled the corrected app.
The app uses the system AppKit and Virtualization frameworks and local
codesign. Fedora Workstation 45 aarch64 live ISO (2.8 GiB) matched its
verified checksum and booted. No extra Mac packages or developer
signing account were used. The guest is read-only with no host sharing
or network device. ARM64 Tamlinux package selection remains slice 8.

## Arch Linux ARM trial, 2026-12-17

The [generic AArch64 release](https://archlinuxarm.org/platforms/armv8/generic)
was 829,367,415 bytes (791 MiB, dated 2026-08-05). Its detached signature
verified against the full [published signing fingerprint](https://archlinuxarm.org/about/package-signing)
`68B3537F39A313B3E574D06777193F152BDBE6A6`. The SHA-256 was
`42a4eeaa038994ffd31fa173256ef2f0ef511358eeb41b9ea1f8626391b9b319`.
The project documents an HTTP archive URL; its HTTPS certificate did
not match the download hostname. The public key was retrieved over
HTTPS and independently checked against the published fingerprint.

The base contained 165 packages, kernel 7.1.6-1-aarch64-ARCH,
systemd 261.2-1 and pacman 7.1.0.r9.g54d9411-2. A 16 GiB sparse ext4
guest disk was prepared from the signed tarball using `mke2fs -d`.
The kernel and initramfs occupied 44,100,096 and 15,371,767 bytes.
The initial sparse disk occupied 2.1 GiB on Linux and 9.7 GiB on the
Mac after transfer. This is a development image, to be reduced in
slice 9.

On Apple silicon, the separately signed development runner booted
the image using `VZLinuxBootLoader`. It exposed the virtual DRM card,
render node and input devices. NAT networking reached GitHub over
HTTPS. The guest's SSH service was masked and had no TCP SSH listener.
The package keyring initialized and repository resolution succeeded
with required package signatures and optional database signatures.

The initial full upgrade and desktop/toolchain dependency transaction
resolved 251 packages and 813,204,408 download bytes, before package
signature and repository metadata overhead. The base and this
transaction total 1,642,571,823 bytes, above the 1.5 GB working target.

| Package | Resolved version | Download bytes |
| --- | --- | ---: |
| chromium | 159.0.8154.58-1 | 133799264 |
| linux-aarch64 | 7.3.8-2 | 70045456 |
| gcc | 16.1.1+r12+g301eb08fa2c5-1 | 46558316 |
| mesa | 1:26.3.2-1 | 12888792 |

The signed transaction completed successfully. Installed versions matched
the table; libinput 1.33.0-1 and Wayland 1.26.0-1 were also installed.
All five pinned Tamlinux sources then built successfully inside the
guest as its ordinary user, and the native demo files passed installation.
The initial unmodified compositor refused software EGL on a DRM device.
An opt-in development patch allowed EGL 1.5 and llvmpipe (LLVM 23.1.7)
on the virtual card, using GBM and the native KMS and input backends.
Fred verified Chromium browsing and tag switching on the Mac.
The development disk occupied 11 GiB after the successful trial.
See [P03 slice 8](../plans/P03-mac-app.md#slice-8--first-tamlinux-desktop-031)
for acceptance and resource samples.

## Automatic ARM64 guest, 2026-12-18

The verified generic archive and the same five component pins worked in
three independent clean builds. The initial signed Arch Linux ARM
transaction still fetched 775.53 MiB of packages. The final run's guest
network interface received 867,112,868 bytes, including protocol overhead
and Git data. Combined with the 829,367,415-byte base, measured traffic
was 1,696,480,283 bytes, about 1.70 GB. The working 1.5 GB target remains
open. Host toolchain installation is outside this measurement.

The recipe removed base-devel, Git, GCC, Make, pkgconf, OpenSSH and their
unused dependencies after verifying the private desktop install. Package
count fell from 322 to 284; pacman reported 637.19 MiB of removed packages.
The compiler libraries required by runtime packages remain. Source
trees, build caches and package archives were deleted inside the guest.
The final `fstrim` succeeded and released free blocks to the host.

| Final clean build measurement | Bytes |
| --- | ---: |
| Guest filesystem used before trimming | 5,073,022,976 |
| Guest filesystem used after trimming | 3,555,409,920 |
| Guest virtual disk capacity | 10,737,418,240 |
| Guest disk allocated on the Mac (`du -k`) | 3,641,622,528 |
| Signed app allocated on the Mac (`du -k`) | 3,708,669,952 |

APFS clone sharing affects total host storage. The app and guest disk
measurements describe each file tree's reported allocation and should
not be added as physical disk consumption. The manifest includes the
package lists before and after trimming, pinned components, matching boot
file checksums and filesystem and network samples. Chromium 159.0.8154.58-1,
linux-aarch64 7.3.8-2 and Mesa 1:26.3.2-1 remain installed. The
[slice 9 acceptance record](../plans/P03-mac-app.md#slice-9--automatic-guest-build-032)
records the unattended browser and runtime checks.
