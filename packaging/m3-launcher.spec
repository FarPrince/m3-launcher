Name:           m3-launcher
Version:        0.4.5
Release:        1%{?dist}
Summary:        Material 3 Expressive launcher for KDE Plasma, on KRunner's engine
# The QML and C++ are GPL-3.0-or-later; the bundled fonts are OFL-1.1
# (Roboto Flex) and Apache-2.0 (Material Icons).
License:        GPL-3.0-or-later AND OFL-1.1 AND Apache-2.0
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
# gdbus moves Alt+Space from KRunner (m3-launcher shortcut claim|restore).
Requires:       /usr/bin/gdbus
# kwriteconfig6 drops the pre-0.4.0 shortcut entry from kglobalshortcutsrc.
Requires:       /usr/bin/kwriteconfig6
# activation.py owns the launcher's D-Bus name, so the shortcut needs no process.
Requires:       python3-gobject-base
Requires(preun): /usr/sbin/runuser

%global qmldir %{_libdir}/%{name}/qml
# The desktop file's name is a D-Bus name, as DBusActivatable requires.
%global appid io.github.farprince.m3launcher

%description
A Material 3 Expressive search launcher for KDE Plasma 6 on Wayland. It is
drawn by Quickshell in its own process over KRunner's own search engine
(org.kde.milou), so every KRunner runner works: apps, files, System
Settings pages, calculator, unit conversion, web shortcuts and windows.
It never loads into plasmashell, and KRunner stays installed.

The first time the launcher starts for a user, it takes Alt+Space from
KRunner (which keeps Alt+F2 and Search). "m3-launcher shortcut restore"
gives it back, and removing the package does that for logged-in users.

%prep
%autosetup

%build
%set_build_flags
cmake -S native -B build -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build

%install
install -d %{buildroot}%{_datadir}/%{name}
cp -a shell.qml Launcher.qml SettingsPage.qml BlurBinding.qml StayRunning.qml activation.py core assets %{buildroot}%{_datadir}/%{name}/
install -d %{buildroot}%{qmldir}
cp -a build/qml/M3Blur %{buildroot}%{qmldir}/
# Import the native module by its installed path rather than through
# QML_IMPORT_PATH, which every app started from the launcher would inherit.
# Quickshell serves the shell from its own URL scheme, so only a file:// URL
# can load the plugin.
for f in BlurBinding StayRunning; do
    sed -i 's|^import M3Blur$|import "file://%{qmldir}/M3Blur"|' %{buildroot}%{_datadir}/%{name}/$f.qml
    grep -q '^import "file://%{qmldir}/M3Blur"$' %{buildroot}%{_datadir}/%{name}/$f.qml
done
install -Dm755 packaging/m3-launcher %{buildroot}%{_bindir}/%{name}
install -Dm644 packaging/m3-launcher.service %{buildroot}%{_userunitdir}/%{name}.service
# Enabled for every user, so it starts with each Plasma session.
install -Dm644 packaging/80-m3-launcher.preset %{buildroot}%{_userpresetdir}/80-%{name}.preset
install -Dm755 packaging/each-session %{buildroot}%{_libexecdir}/%{name}/each-session
install -Dm644 packaging/%{appid}.desktop %{buildroot}%{_datadir}/applications/%{appid}.desktop
# Listed for KGlobalAccel, so the desktop file's action can hold a global shortcut.
install -d %{buildroot}%{_datadir}/kglobalaccel
ln -s ../applications/%{appid}.desktop %{buildroot}%{_datadir}/kglobalaccel/%{appid}.desktop
# Starts the user service when the shortcut is pressed and nothing owns the name.
install -Dm644 packaging/%{appid}.service %{buildroot}%{_datadir}/dbus-1/services/%{appid}.service

%post
%systemd_user_post %{name}.service
# The macro above applies the preset on first install only; 0.2.0 shipped
# without one, so upgrades apply it too.
if [ $1 -gt 1 ]; then
    systemctl --global preset %{name}.service >/dev/null 2>&1 || :
fi
# Start (or, on upgrade, restart) it in sessions that are already open, so
# Alt+Space works without logging out. Its first start takes Alt+Space.
# The bus reloads too, so it knows the new D-Bus service file at once.
%{_libexecdir}/%{name}/each-session sh -c \
    'systemctl --user daemon-reload && systemctl --user restart %{name}.service;
     gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
         --method org.freedesktop.DBus.ReloadConfig >/dev/null' || :

%preun
%systemd_user_preun %{name}.service
# On removal, give KRunner back Alt+Space and stop the launcher in every
# open session. Users who are not logged in keep Alt+Space on the launcher's
# (now empty) entry until they reassign it in System Settings.
if [ $1 -eq 0 ]; then
    %{_libexecdir}/%{name}/each-session %{_bindir}/%{name} shortcut restore || :
    %{_libexecdir}/%{name}/each-session systemctl --user stop %{name}.service || :
fi

%files
%doc README.md
%license LICENSE
%license assets/fonts/RobotoFlex-OFL.txt
%{_bindir}/%{name}
%{_datadir}/%{name}/
%{_libdir}/%{name}/
%{_userunitdir}/%{name}.service
%{_userpresetdir}/80-%{name}.preset
%{_libexecdir}/%{name}/
%{_datadir}/applications/%{appid}.desktop
%{_datadir}/kglobalaccel/%{appid}.desktop
%{_datadir}/dbus-1/services/%{appid}.service

%changelog
* Thu Dec 31 2026 FarPrince - 0.4.5-1
- The launcher no longer quits after starting an app, which made the next
  shortcut wait for a full start and lose the first letters typed
- The search engine loads with the launcher, so the first open is quicker
- The package includes the GPL licence text

* Thu Dec 31 2026 FarPrince - 0.4.4-1
- Fix a crash while typing: result icons were rendered on a second thread
  while the launcher looked up other icons, which KDE's icon loader can't take

* Mon Dec 14 2026 FarPrince - 0.4.3-1
- The RPM scriptlet helper no longer passes root's XDG folders to users'
  commands, and the D-Bus helper starts from /usr/bin/python3
- Smaller internals: one watched-file component, one shortcut-key lookup in
  the wrapper, and a direct <algorithm> include in the blur module

* Sun Nov 22 2026 FarPrince - 0.4.2-1
- "m3-launcher toggle" and "open" go over D-Bus like the shortcut, about
  four times faster, and the bus starts the launcher when it isn't running
- The D-Bus helper exits with the launcher however it stops, and waits for
  the name instead of restarting every 10 s when another copy holds it
- Moving the shortcut to the new entry can no longer lose it when KDE's
  shortcut service answers slowly
- An Open request opens the launcher instead of toggling it

* Sun Nov 22 2026 FarPrince - 0.4.1-1
- Moving the shortcut to the new entry also removes the old one from
  kglobalshortcutsrc, so the key still works after the next login

* Sun Nov 22 2026 FarPrince - 0.4.0-1
- The shortcut reaches the running launcher over D-Bus instead of starting
  "m3-launcher toggle", so it opens sooner and letters typed right after
  the shortcut land in the search field
- The desktop file is now io.github.farprince.m3launcher.desktop; the
  shortcut you set moves to the new entry on the first start

* Sat Nov 14 2026 FarPrince - 0.3.5-1
- The blur module is imported by its installed path instead of through
  QML_IMPORT_PATH, so launched apps no longer inherit an import path

* Sat Nov 14 2026 FarPrince - 0.3.4-1
- Launched apps get the desktop controls style instead of Quickshell's
  Fusion, so Kirigami apps like KDE Connect and Merkuro look right

* Fri Nov 13 2026 FarPrince - 0.3.3-1
- Auto-complete keeps completing as you type, not only the first time
- Letting go of Shift before Tab stops the Shift+Tab repeat
- "Keep the last search" also keeps a search cleared with Esc before closing
- Shortcut setup runs beside the launcher, so a slow KDE at login can't
  delay it
- The width slider stops where the card would stop fitting the screen
- KDE's settings files are found under $XDG_CONFIG_HOME
- The current activity is watched instead of asked for on every open

* Fri Nov 13 2026 FarPrince - 0.3.2-1
- Dither the blurred card, so soft gradients behind it don't show bands
- The History button opens KRunner's settings (the module was not found)

* Fri Nov 13 2026 FarPrince - 0.3.1-1
- Follow KRunner's history setting: auto-complete or suggest past searches,
  or keep none, from KRunner's own history for the current activity
- A button to reset every setting to its default
- Width, distance from the top and results list height preview live while
  dragging

* Fri Nov 13 2026 FarPrince - 0.3.0-1
- A settings page in the card, opened with the ⋮ button that replaces the
  blur toggle: background, light or dark, tint, corner radius and screen
- The settings page lists every keyboard shortcut, with the global one read
  from KDE and a button to change it in System Settings
- New settings: card width, distance from the top, results list height, the
  most results, keep the last search, close on click away, action buttons,
  and a button to KRunner's search plugin settings

* Fri Nov 13 2026 FarPrince - 0.2.5-1
- The selected result's action buttons ride on the highlight and glide
  between rows with it; new buttons pop in

* Fri Nov 13 2026 FarPrince - 0.2.4-1
- Holding a move key keeps moving after Plasma's repeat delay, even with
  key repeat turned off in Plasma

* Fri Nov 13 2026 FarPrince - 0.2.3-1
- Make the shortcut entry active: one registered mid-session was listed
  but inactive, so its key did nothing until the next login

* Fri Nov 13 2026 FarPrince - 0.2.2-1
- Register the "M3 Launcher" shortcut entry on every start, so it is listed
  in System Settings without logging out; the Alt+Space claim failed
  because KWin ignores keys for an entry it hasn't registered
- A failed claim is retried on the next start instead of being marked done

* Fri Nov 13 2026 FarPrince - 0.2.1-1
- Enable the user service for everyone and start it in open sessions on
  install, so Alt+Space is taken without a manual step or a re-login
- "m3-launcher toggle" starts the launcher when it isn't running

* Fri Nov 13 2026 FarPrince - 0.2.0-1
- Take Alt+Space from KRunner on first start; "m3-launcher shortcut
  restore" gives it back, and removal restores it for logged-in users

* Fri Nov 13 2026 FarPrince - 0.1.0-1
- First packaged release
