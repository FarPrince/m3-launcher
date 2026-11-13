Name:           m3-launcher
Version:        0.1.0
Release:        1%{?dist}
Summary:        Material 3 Expressive launcher for KDE Plasma, on KRunner's engine
# The QML and C++ carry no licence yet; the bundled fonts are OFL-1.1
# (Roboto Flex) and Apache-2.0 (Material Icons).
License:        LicenseRef-Not-Licensed AND OFL-1.1 AND Apache-2.0
URL:            https://github.com/FarPrince/m3-launcher
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  cmake >= 3.21
BuildRequires:  ninja-build
BuildRequires:  gcc-c++
BuildRequires:  qt6-qtbase-devel >= 6.8
BuildRequires:  qt6-qtdeclarative-devel >= 6.8
# Headers are optional: without them CMake links the runtime library directly.
BuildRequires:  (kf6-kwindowsystem-devel or kf6-kwindowsystem)

Requires:       quickshell
Requires:       plasma-milou
Requires:       kf6-kwindowsystem
Requires:       qt6-qt5compat
Requires:       qt6-qtdeclarative

%global qmldir %{_libdir}/%{name}/qml

%description
A Material 3 Expressive search launcher for KDE Plasma 6 on Wayland. It is
drawn by Quickshell in its own process over KRunner's own search engine
(org.kde.milou), so every KRunner runner works: apps, files, System
Settings pages, calculator, unit conversion, web shortcuts and windows.
It never loads into plasmashell, and KRunner stays installed.

%prep
%autosetup

%build
%set_build_flags
cmake -S native -B build -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build

%install
install -d %{buildroot}%{_datadir}/%{name}
cp -a shell.qml Launcher.qml BlurBinding.qml core assets %{buildroot}%{_datadir}/%{name}/
install -d %{buildroot}%{qmldir}
cp -a build/qml/M3Blur %{buildroot}%{qmldir}/
sed 's|@QMLDIR@|%{qmldir}|' packaging/m3-launcher > m3-launcher.wrapper
install -Dm755 m3-launcher.wrapper %{buildroot}%{_bindir}/%{name}
install -Dm644 packaging/m3-launcher.service %{buildroot}%{_userunitdir}/%{name}.service
install -Dm644 packaging/m3-launcher.desktop %{buildroot}%{_datadir}/applications/%{name}.desktop

%post
%systemd_user_post %{name}.service

%preun
%systemd_user_preun %{name}.service

%files
%doc README.md
%license assets/fonts/RobotoFlex-OFL.txt
%{_bindir}/%{name}
%{_datadir}/%{name}/
%{_libdir}/%{name}/
%{_userunitdir}/%{name}.service
%{_datadir}/applications/%{name}.desktop

%changelog
* Fri Nov 13 2026 FarPrince - 0.1.0-1
- First packaged release
