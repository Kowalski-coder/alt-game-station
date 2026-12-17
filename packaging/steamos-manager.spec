Name: steamos-manager
Version: %{!?pkg_version:26.4.1}%{?pkg_version}
Release: %{!?pkg_release:alt1}%{?pkg_release}
Summary: SteamOS Manager system/user D-Bus daemon
License: MIT
Group: System/Configuration/Hardware
Url: https://gitlab.steamos.cloud/holo/steamos-manager

%description
Valve's SteamOS Manager D-Bus daemon providing hardware profiles, TDP limits,
GPU performance controls, and Low-Power Download Mode for Steam Gaming Mode.

%install
rm -rf %{buildroot}
make -C %{_sourcedir}/steamos-manager DESTDIR=%{buildroot} install
rm -f %{buildroot}/usr/lib/systemd/system/sddm.service.d/reset-oneshot-boot.conf
rm -f %{buildroot}/usr/lib/systemd/user/orca.service

%post
/bin/systemctl daemon-reload >/dev/null 2>&1 || :
/bin/systemctl enable steamos-manager.service >/dev/null 2>&1 || :
/bin/systemctl --global enable steamos-manager.service >/dev/null 2>&1 || :

%files
%defattr(-,root,root,-)
/usr/bin/steamosctl
/usr/lib/steamos-manager
/usr/share/steamos-manager/*
/usr/share/dbus-1/interfaces/*
/usr/share/dbus-1/services/*
/usr/share/dbus-1/system-services/*
/usr/share/dbus-1/system.d/*
/usr/lib/systemd/system/steamos-manager.service
/usr/lib/systemd/user/*
%dir /etc/steamos-manager
%dir /etc/steamos-manager/remotes.d
/usr/share/licenses/steamos-manager/LICENSE
