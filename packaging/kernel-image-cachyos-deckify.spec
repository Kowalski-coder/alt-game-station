Name: kernel-image-cachyos-deckify
Version: 7.3.8
Release: alt1
Summary: CachyOS Deckify kernel for ALT Handheld (prebuilt repack)
License: GPL-2.0
Group: System/Kernel and hardware
Url: https://github.com/CachyOS/linux-cachyos
BuildArch: x86_64
Requires: make-initrd
Provides: kernel-image = %version
Provides: kernel-modules = %version
Provides: kernel-image-%version = %version
Conflicts: kernel-image
Source0: %name-%version.tar.zst

%description
Prebuilt CachyOS Deckify kernel packaged for ALT Handheld.
Files are taken from the kernel build done with kernel-cachyos-deckify.spec;
this package only makes them owned, so package managers and initrd
regeneration see the kernel as a normal ALT kernel package.

%prep
%setup -q -n kernel-cachyos-deckify-%version

%build

%install
mkdir -p %buildroot/boot %buildroot/lib/modules
cp -a boot/vmlinuz-%version-cachyos-deckify-alt1 boot/System.map-%version-cachyos-deckify-alt1 \
      boot/config-%version-cachyos-deckify-alt1 %buildroot/boot/
cp -a modules/%version-cachyos-deckify-alt1 %buildroot/lib/modules/

%post
if command -v make-initrd >/dev/null 2>&1; then
	make-initrd || :
fi

%files
/boot/vmlinuz-%version-cachyos-deckify-alt1
/boot/System.map-%version-cachyos-deckify-alt1
/boot/config-%version-cachyos-deckify-alt1
/lib/modules/%version-cachyos-deckify-alt1

%changelog
* Sat Dec 12 2026 ALT Handheld <noreply@altlinux.org> 7.3.8-alt1
- repack of prebuilt deckify kernel
