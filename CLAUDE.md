# CLAUDE.md

Material 3 Expressive launcher for KDE Plasma 6 (Wayland). Quickshell (`qs`) draws a layer-shell card over KRunner's engine (`org.kde.milou` `ResultsModel`). It runs in its own process and never loads into `plasmashell`.

## Commands

```bash
cmake -S native -B native/build -G Ninja && cmake --build native/build   # build the M3Blur QML module
test/render.sh out.png "query" [config.json]                             # headless render to PNG
M3_RENDER_RUNNER=calculator test/render.sh out.png "2+2"                 # one runner only (no personal files)
M3_RENDER_SETTINGS=1 test/render.sh out.png ""                          # the settings page
qmllint -I native/build/qml shell.qml Launcher.qml SettingsPage.qml core/*.qml           # lint
scripts/run.sh -d                                                        # live run (background)
qs -p ~/Downloads/m3-launcher ipc call launcher toggle                   # open/close a live instance
packaging/build-rpm.sh                                                   # RPM + SRPM from HEAD into dist/
```

There are no unit tests. Check changes with `test/render.sh` and read the PNG. It runs offscreen with the software renderer (`QT_QUICK_BACKEND=software`), so `Theme.effects` is false and shader effects (EdgeFade) are off there.

## Safety rules

- Never restart or reload `plasmashell`, and never install anything that replaces Plasma's shell package or theme. Not crashing the desktop matters more than any feature.
- Prefer headless checks. Ask before a live run, before `systemctl --user` changes, and before changing anyone's global shortcuts.
- `sudo` needs a password, so the user installs system packages themselves.
- Fix problems inside this project. Don't change global KWin or compositor settings as a fix.
- Keep personal data out of committed screenshots: render with `M3_RENDER_RUNNER` set.

## Architecture

- `shell.qml` holds the open state, IPC (`launcher` target: `toggle`/`open`/`close`), and a `LazyLoader` window that exists only while open. The `ResultsModel` is created on first use and then kept, with its query cleared on close. Destroying it while runners are busy can crash, so don't make it per-open.
- `Launcher.qml` is the card. Its `wantedHeight` drives the window's height, so the layer-shell surface is only as big as the card and nothing around it is covered or blurred.
- `SettingsPage.qml` is loaded into the card (in place of the results) by the ⋮ button in the empty search field. Typing or Escape closes it; the move keys scroll it. Its controls write through `Config.set`. It lists every shortcut: the global one is read from KGlobalAccel with `gdbus` and decoded from Qt key codes; the in-launcher keys are written out by hand, so **when you change a key in `Launcher.qml`, change its row there and in the README's keys table too**. `core/Segmented.qml`, `core/Slider.qml` and `core/Switch.qml` are its M3 Expressive controls. Sliders apply live. The width slider sits on a card that grows both ways, so it moves on screen as it changes: it sets `drift: 0.5` and `shift` to half the page width, and `Slider.pick` solves for the value that puts the handle under the pointer. Its range stops where the card would stop fitting the screen, since past that the card no longer moves and the solve would be wrong. The settings page's height is capped by `listHeight`, so that slider previews live too. `Config.reset()` empties the launcher's config file.
- The blurred card gets a dither (`assets/shaders/dither.frag`, a `ShaderEffect` under the card's content) because KWin's 8-bit blur bands in soft gradients at low tint. The compiled `dither.frag.qsb` is committed; run `scripts/build-shaders.sh` after editing the shader. Shaders don't run on the software renderer, so `test/render.sh` can't show it: render inside a nested `kwin_wayland --virtual` (see the packaging test recipe) with `QT_QPA_PLATFORM=wayland` to see it.
- KRunner's own settings module is `kcm_krunnersettings` in `plasma/kcms/desktop`, which `kcmshell6` only finds by that full path; its own `.desktop` entry (`kcmshell6 kcm_krunnersettings`) fails.
- History follows KRunner: `Launcher.qml` reads `krunnerrc [General] historyBehavior` (Disabled / CompletionSuggestion / ImmediateCompletion), sets `runnerManager.historyEnabled`, and completes from `runnerManager.getHistorySuggestion()`. `shell.qml` asks for the current activity once, follows changes with a long-running `gdbus monitor` (asking again whenever the activity manager gets a new owner), and calls `setHistoryEnvironmentIdentifier`, so the history is KRunner's own (`~/.local/share/krunnerstaterc`). Setting `historyEnabled` doesn't write any config file. Buttons that open System Settings also close the launcher, which would otherwise cover it. `shell.qml` keeps `Launcher.keptQuery` for `keepSearch` (the field, or what Escape last cleared, since Escape, Escape is the usual close), because the card is rebuilt on every open. New top-level QML files must also be added to the spec's `cp -a` line.
- `BlurBinding.qml` is loaded through a `Loader` so the launcher still starts (solid) when `native/` isn't built. `native/blurbehind.cpp` turns `{x, y, width, height, radius}` rects into a `QRegion` for `KWindowEffects::enableBlurBehind`. `scripts/run.sh` adds `native/build/qml` to `QML_IMPORT_PATH`; the RPM instead rewrites `import M3Blur` in the installed `BlurBinding.qml` to the module's `file://` path, so launched apps don't inherit an import path.
- `core/Config.qml` merges defaults (paths under `Config.configDir`, which honours `$XDG_CONFIG_HOME`; use it for any KDE config file read), then the `theme` section of `~/.config/m3-widgets/config.json`, then `~/.config/m3-launcher/config.json` (or `$M3_LAUNCHER_CONFIG`). `merge()` only keeps keys present in `defaults`, so **a new setting must get a default there**. `Config.set(section, values)` writes back after 400 ms.
- `core/Theme.qml` builds the M3 palette in OKLCH from Plasma's accent colour in `~/.config/kdeglobals`, and follows its light/dark scheme unless `theme.mode` overrides it. `palette()` runs on every frame of an accent blend, so it only computes roles that are used. Add a role there and as a property when you need one.
- The accent only ever comes from Plasma (user decision, 2026-11-13). Don't add wallpaper, album-art or fixed-colour accents back. The widgets' `theme.accent` is deliberately ignored.

- `packaging/` holds the RPM: the spec, the `/usr/bin/m3-launcher` wrapper (it runs `qs -p /usr/share/m3-launcher` and handles `toggle`/`open`/`close`), a user unit and a desktop entry. The blur module installs to `%{_libdir}/m3-launcher/qml`, never the system QML path. Bump `Version` and `%changelog` together, and `git archive` only packs committed files, so commit before building.
- The installed `m3-launcher` takes Alt+Space from KRunner on its first start (KGlobalAccel `setForeignShortcutKeys` through `gdbus`). It saves KRunner's old keys in `~/.local/state/m3-launcher/krunner-keys` and writes `done` once it succeeds, so it never claims twice. Registering and claiming run in a background job beside `qs`, never before it, so a slow KGlobalAccel at login (5 s per call) can't delay the launcher. `m3-launcher shortcut restore` undoes it, and `%preun` runs that restore for logged-in users on removal. Scriptlets reach user sessions through `/usr/libexec/m3-launcher/each-session` (it runs a command as each user with a Wayland session, via `runuser`; `M3_LAUNCHER_BUSES` overrides the buses for tests). `%post` uses it to restart the service, and the preset `80-m3-launcher.preset` enables the service for everyone. KWin's shortcut service only reads `/usr/share/kglobalaccel` at startup, and it silently ignores `setForeignShortcutKeys` for an entry it doesn't know. So the wrapper calls `doRegister` on every start (this is what lists "M3 Launcher" in System Settings mid-session) and before claiming. An entry made by `doRegister` is inactive (`/component/m3_launcher_desktop` `isActive` false), so its key does nothing. The wrapper sets the launcher's keys with `setShortcutKeys(..., flags 6)` (SetPresent|NoAutoloading), which activates the entry and stays active after the caller exits. Check `isActive` in tests: a listed entry that holds a key is not proof that the key works. State markers: `done` (claim succeeded) and `declined` (user ran restore); either one stops further claims. When testing late registration, use a component name the system has never installed, because a nested KWin also reads the real `/usr/share/kglobalaccel`. `m3-launcher toggle` starts the service when no instance answers. The launcher's action is `m3-launcher.desktop` / `_launch`, listed via the symlink in `/usr/share/kglobalaccel/`. It has no default key on purpose, so both apps never hold Alt+Space at once.
- Never run the claim or restore on the live session. Test them in a nested headless KWin on a private bus, which has its own KGlobalAccel: `dbus-run-session` + `kwin_wayland --virtual --socket <name>`, with throwaway `HOME`/`XDG_CONFIG_HOME`/`XDG_DATA_HOME` and `XDG_RUNTIME_DIR` set to a short private dir such as `/run/user/$UID/<name>` (the socket path must stay under 108 bytes).

## Conventions

- Material's `onX` colour roles are named `fgX`. QML treats a property named `on` + capital letter as a signal handler.
- Use `Label` with a type-scale `role` (or `Theme.font(role)`) for text, `Spatial` for size/position/shape animation and `Fade` for colour, with the timing tokens from `Motion`.
- Tell results apart by `matchId` prefix (`exec:`, `file:`, `calculator`, `unitconverter`, `krunner_*`). Never compare `category`: it is translated, and the English names change between Plasma versions.
- Comments explain why, in plain sentences. Keep the existing style: short files, no dead code carried over from the widgets project.
- Commits are only made when the user asks.

## Related repos

- `~/Downloads/widgets` (`FarPrince/m3-widgets`): the desktop widgets. They share the `theme` config section and much of `core/`. A fix in a shared component may belong in both.
- `FarPrince/material-3-expressive-qt`: notes on M3 Expressive in Qt/QML. Styling lessons go in its `docs/`.
