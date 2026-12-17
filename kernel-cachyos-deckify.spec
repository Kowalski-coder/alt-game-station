# CachyOS Deckify kernel for ALT Linux.
# Framework (macros, paths, install, %files) is taken from the reference
#   git.altlinux.org/gears/k/kernel-image-6.12.git  (kernel-image.spec, 6.12.121-alt1)
# Kernel source: CachyOS linux-cachyos-deckify (7.3.9) + handheld patches.
#
# NOTE: this file MUST be pure ASCII. ALT rpmbuild (4.0.4) refuses to parse
# specs containing non-ASCII bytes ("does not appear to be a specfile").
# Keep comments and descriptions in English / transliterated ASCII only.

%define kernel_src_version	7.3
%define kernel_base_version	7.3
%define kernel_sublevel	.9
%define kernel_extra_version	%nil
%define kversion	%kernel_base_version%kernel_sublevel%kernel_extra_version
%define kernel_latest	latest
Version: %kversion
Release: alt

%define flavour		decky
%define base_flavour	decky
%define sub_flavour	def

%define krelease	%release
%define kgcc_version	%__gcc_version_base

%define modules_dir	/lib/modules/%kversion-%flavour-%krelease
%define kheaders_dir	%_prefix/include/linux-%kversion-%flavour
%define kbuild_dir	%_prefix/src/linux-%kversion-%flavour-%krelease
%define old_kbuild_dir	%_prefix/src/linux-%kversion-%flavour

%define cachy_rel	1

# buildhost is provided by the ALT build environment; fall back for local runs.
%{!?buildhost:%global buildhost localhost}

%brp_strip_none /boot/*
%add_verify_elf_skiplist %modules_dir/*
%add_findreq_skiplist %kbuild_dir/*

Name: kernel-image-%flavour
Summary: Linux EEVDF + Cachy patches + handheld (Steam Deck) kernel
License: GPL-2.0-only
Group: System/Kernel and hardware
Url: https://github.com/CachyOS/linux-cachyos
ExclusiveArch: x86_64
ExclusiveOS: Linux

# ------------------------------------------------------------------ sources
Source0: https://github.com/CachyOS/linux/releases/download/cachyos-%kversion-%cachy_rel/cachyos-%kversion-%cachy_rel.tar.gz
Source1: https://github.com/CachyOS/linux/releases/download/cachyos-%kversion-%cachy_rel/cachyos-%kversion-%cachy_rel.tar.gz.asc
# Deckify kernel config
Source20: https://raw.githubusercontent.com/CachyOS/linux-cachyos/master/linux-cachyos-deckify/config
# Handheld patches (required for Steam Deck / ROG Ally / Legion Go)
Source30: https://raw.githubusercontent.com/cachyos/kernel-patches/master/7.3/misc/0001-acpi-call.patch
Source31: https://raw.githubusercontent.com/cachyos/kernel-patches/master/7.3/misc/0001-handheld.patch

Patch0: 0001-acpi-call.patch
Patch1: 0001-handheld.patch

# CachyOS signing keys:
#   E18447AC260021D31F3FF6C4C8A2A4774B8B63C4  Eric Naim <dnaim@cachyos.org>
#   E8B9AA39F054E30E8290D492C3C4820857F654FE  Peter Jung <admin@ptr1337.dev>

# ------------------------------------------------------------------ build deps
BuildRequires(pre): rpm-build-kernel
BuildRequires: banner
BuildRequires: bc
BuildRequires: dwarves >= 1.16
BuildRequires: flex
BuildRequires: gcc%kgcc_version
BuildRequires: gcc%kgcc_version-c++
BuildRequires: gcc%kgcc_version-plugin-devel
BuildRequires: gnupg2
BuildRequires: kmod
BuildRequires: libelf-devel
BuildRequires: libgmp-devel
BuildRequires: libmpc-devel
BuildRequires: libssl-devel
BuildRequires: libxxhash-devel
BuildRequires: openssl
BuildRequires: rsync
BuildRequires: zlib-devel

# Rust toolchain is optional: version may not match 7.3.8.
%if_enabled rust
BuildRequires: rust
BuildRequires: rust-src
BuildRequires: rust-bindgen
%endif

%def_disable check

Provides: kernel = %kversion
Provides: kernel-%kernel_latest = %version-%release
Provides: kernel-image = %version-%release
Provides: kernel-modules = %version-%release
Provides: kernel-image-cachyos = %version-%release
Provides: kernel-image-cachyos-deckify = %version-%release
Provides: kernel-modules-alsa = %version-%release
Obsoletes: kernel-image-cachyos-deckify
Conflicts: kernel-image-6.18
Requires(pre,postun): bootloader-utils
Requires(pre,postun): kmod
Requires(pre,postun): mkinitrd

%define _unpackaged_files_terminate_build 1
%define _stripped_files_terminate_build 1

%description
Linux kernel %kversion with CachyOS patches and handheld support for
portable gaming consoles, primarily Steam Deck.

The config is taken from linux-cachyos-deckify. Aggressive tuning from the
original PKGBUILD (BORE scheduler, -O3, full tickless) is NOT applied:
the upstream config is used as is (EEVDF).

%package -n kernel-modules-drm-%flavour
Summary: The Direct Rendering Infrastructure modules
Group: System/Kernel and hardware
Requires(pre,postun): kmod
Requires(pre,postun): %name = %EVR

%description -n kernel-modules-drm-%flavour
DRI modules (amdgpu, radeon, etc.) for %name.

%package -n kernel-headers-%flavour
Summary: Header files for the Linux kernel
Group: Development/Kernel
Requires: kernel-headers-common
AutoReqProv: nocpp

%description -n kernel-headers-%flavour
Sanitized kernel headers for userspace, matching %kversion.

%package -n kernel-headers-modules-%flavour
Summary: Headers and other files needed for building kernel modules
Group: Development/Kernel
Requires: gcc%kgcc_version
AutoReqProv: nocpp noperl nopython nopython3

%description -n kernel-headers-modules-%flavour
Headers and build files for external kernel modules against %name.

%prep
# CachyOS tarball root name is not guaranteed; -c makes its own directory.
%setup -cT -n linux-%kversion
tar --strip-components=1 -xf %{SOURCE0}
%setup -D -T -n linux-%kversion
%define _default_patch_flags -s

%patch -P 0 -p1
%patch -P 1 -p1

# Kernel config (run mrproper before copying .config)
make ARCH=x86_64 mrproper
cp %{SOURCE20} .config
subst 's/^EXTRAVERSION[[:space:]]*=.*/EXTRAVERSION =/g' Makefile
subst 's/CC.*$(CROSS_COMPILE)gcc/CC         := $(CROSS_COMPILE)gcc-%kgcc_version/g' Makefile

# ALT-specific config fixes: keep ZSTD kernel/modules for compact LiveCD ISO
./scripts/config \
    --set-str LOCALVERSION "-%flavour-%krelease" \
    -d CONFIG_LOCALVERSION_AUTO \
    -e CONFIG_KERNEL_ZSTD \
    -d CONFIG_KERNEL_XZ \
    -e CONFIG_MODULE_COMPRESS \
    -e CONFIG_MODULE_COMPRESS_ZSTD \
    -e CONFIG_MODULE_COMPRESS_ALL \
    -d CONFIG_MODULE_COMPRESS_NONE \
    -m CONFIG_ACPI_CALL \
    -m CONFIG_MFD_STEAMDECK \
    -m CONFIG_SENSORS_STEAMDECK \
    -m CONFIG_LEDS_STEAMDECK \
    -m CONFIG_LEDS_VALVE \
    -m CONFIG_EXTCON_STEAMDECK \
    -m CONFIG_HID_ASUS_ALLY \
    -m CONFIG_ZOTAC_ZONE_HID \
    -m CONFIG_ZOTAC_ZONE_PLATFORM \
    -m CONFIG_SND_SOC_AW87XXX

%if %{?_with_rust:0}%{!?_with_rust:1}
./scripts/config -d RUST -d RUST_FORBID_DISABLE -d RUST_BUILD_ASSERT_ALLOW
%endif

find . -name "*.orig" -delete -or -name "*~" -delete

%build
banner build
export ARCH=x86_64
export KBUILD_BUILD_USER=$(echo %buildhost | sed 's/[-.].*//')
export KBUILD_BUILD_HOST='%{?disttag}%{!?disttag:%buildhost}'
KernelVer=%kversion-%flavour-%krelease
echo "Building Kernel $KernelVer"

%make_build olddefconfig
make -s kernelrelease | grep -Fx '%kversion-%flavour-%krelease'
%make_build -j8 bzImage
%make_build -j8 modules

echo "Kernel built $KernelVer"

%install
banner install
export ARCH=x86_64
KernelVer=%kversion-%flavour-%krelease

install -Dp -m644 System.map %buildroot/boot/System.map-$KernelVer
install -Dp -m644 arch/x86/boot/bzImage %buildroot/boot/vmlinuz-$KernelVer
install -Dp -m644 .config %buildroot/boot/config-$KernelVer

%make_build modules_install INSTALL_MOD_PATH=%buildroot
install -d %buildroot%modules_dir/updates

mkdir -p %buildroot%kbuild_dir/arch/x86
install -d %buildroot%kbuild_dir
cp -a include %buildroot%kbuild_dir/include
cp -a arch/x86/include %buildroot%kbuild_dir/arch/x86
find %buildroot%kbuild_dir/include/config -name '[0-9A-Z]*' -delete
find %buildroot%kbuild_dir -name '*.cmd' -delete

KbuildFiles="
	Makefile
	Module.symvers
	arch/x86/Makefile
	arch/x86/Makefile_32
	arch/x86/Makefile_32.cpu
	arch/x86/Makefile_64
	scripts/mod/modpost
	scripts/module.lds
	scripts/Makefile
	scripts/Kbuild.include
	.config
	.kernelrelease
	System.map
"
for f in $KbuildFiles; do
	[ -e "$f" ] || continue
	if [ -x "$f" ]; then mode=755; else mode=644; fi
	install -Dp -m$mode "$f" %buildroot%kbuild_dir/"$f"
done
cp -a scripts/. %buildroot%kbuild_dir/scripts/
find %buildroot%kbuild_dir/scripts -name '*.cmd' -o -name '*.o' | xargs -r rm -f
if [ -d tools/objtool ]; then
	mkdir -p %buildroot%kbuild_dir/tools
	cp -a tools/objtool %buildroot%kbuild_dir/tools/objtool
	find %buildroot%kbuild_dir/tools/objtool -name '*.cmd' -o -name '*.o' | xargs -r rm -f
fi

rm -f %buildroot%modules_dir/build %buildroot%modules_dir/source
ln -s %kbuild_dir %buildroot%modules_dir/build
ln -s "$(relative %kbuild_dir %old_kbuild_dir)" %buildroot%old_kbuild_dir

%make_build headers_install INSTALL_HDR_PATH=%buildroot%kheaders_dir

truncate -s0 %buildroot%modules_dir/modules.*.bin
truncate -s0 %buildroot/boot/initrd-$KernelVer.img
touch %buildroot%modules_dir/modules.softdep %buildroot%modules_dir/modules.weakdep

%post
KVER=%kversion-%flavour-%krelease
if command -v make-initrd >/dev/null 2>&1; then
	make-initrd -k "$KVER" || :
fi

%triggerin -- make-initrd
KVER=%kversion-%flavour-%krelease
if command -v make-initrd >/dev/null 2>&1; then
	make-initrd -k "$KVER" || :
fi

%files
/boot/vmlinuz-%kversion-%flavour-%krelease
/boot/System.map-%kversion-%flavour-%krelease
/boot/config-%kversion-%flavour-%krelease
%ghost /boot/initrd-%kversion-%flavour-%krelease.img
%dir %modules_dir
%modules_dir/modules.alias
%modules_dir/modules.builtin
%modules_dir/modules.builtin.modinfo
%modules_dir/modules.dep
%modules_dir/modules.devname
%modules_dir/modules.order
%modules_dir/modules.softdep
%modules_dir/modules.symbols
%modules_dir/modules.weakdep
%ghost %modules_dir/modules.*.bin
%modules_dir/updates
%modules_dir/kernel
%exclude %modules_dir/build
%exclude %modules_dir/kernel/drivers/gpu/

%files -n kernel-headers-%flavour
%kheaders_dir

%files -n kernel-headers-modules-%flavour
%kbuild_dir
%old_kbuild_dir
%dir %modules_dir/
%modules_dir/build

%files -n kernel-modules-drm-%flavour
%modules_dir/kernel/drivers/gpu/

%changelog
* Wed Dec 10 2026 Your Name <you@example.org> 7.3.8-alt1
- Initial draft: framework from kernel-image-6.12, source CachyOS 7.3.8 + handheld.
