%define kver 7.3.8-cachyos-deckify-alt1

Name: kernel-image-cachyos-deckify
Version: 7.3.8
Release: alt1
Summary: CachyOS deckify kernel image and modules for ALT Handheld
License: GPL-2.0-only
Group: System/Kernel and hardware
Packager: ALT Handheld <handheld@altlinux.local>
BuildArch: x86_64
AutoReqProv: no

Provides: kernel-image = %version-%release
Provides: kernel-modules = %version-%release
Provides: kernel-image-cachyos = %version-%release
Conflicts: kernel-image-6.18

%description
Kernel image 7.3.8-cachyos-deckify-alt1 with modules, prebuilt outside ALT
repositories. Packaged so that rpm tracks the files: dependency changes
(make-initrd, bootloader) can regenerate the initramfs instead of leaving
a stale one.

%install
mkdir -p %buildroot
cp -a %{_sourcedir}/stage/. %buildroot/

%post
KVER=%{kver}
if command -v make-initrd >/dev/null 2>&1; then
	make-initrd /boot/initrd-$KVER.img "$KVER" || :
fi

%triggerin -- make-initrd
KVER=%{kver}
if command -v make-initrd >/dev/null 2>&1; then
	make-initrd /boot/initrd-$KVER.img "$KVER" || :
fi

%files
/boot/vmlinuz-%{kver}
/boot/System.map-%{kver}
/boot/config-%{kver}
/boot/initrd-%{kver}.img
/usr/lib/modules/%{kver}

%changelog
* Sat Dec 12 2026 ALT Handheld <handheld@altlinux.local> 7.3.8-alt1
- Package the prebuilt deckify kernel and modules.
