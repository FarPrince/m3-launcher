<h1 align="center">M3 Launcher for Plasma</h1>

<p align="center">
  <b>A Material 3 Expressive search launcher for KDE Plasma.</b><br>
  Press a shortcut, type, hit Return.
</p>

<p align="center">
  <img src="docs/images/results.png" width="600" alt="The launcher showing System Settings results for the query 'display'">
</p>

It isn't a new search engine. Under the card it runs **KRunner's own engine** (`org.kde.milou`), so everything KRunner finds, this finds too: apps, files, System Settings pages, the calculator, unit and currency conversion, web shortcuts, open windows and any runner plugin you've installed. KRunner stays installed, so you can go back to it any time.

## Features

- **Instant.** The global shortcut reaches the running launcher over D-Bus without starting a process, so letters typed right after the key land in the search box.
- **Safe.** It runs in its own [Quickshell](https://quickshell.org) process and never loads into `plasmashell`. If the launcher crashes, your panels and desktop don't.
- **Follows Plasma.** Colours come from your accent colour and follow light or dark mode.
- **Blur or solid.** KWin blurs whatever is behind the card under a tint of your accent colour, or pick a solid background.
- **Shares KRunner's history** (per activity), with auto-complete or greyed suggestions.
- **Settings in the card.** The ⋮ button opens them, and changes apply as you make them.

## Screenshots

Calculator and unit converter answers are shown large, with a copy button.

<p align="center">
  <img src="docs/images/calculator.png" width="420" alt="Calculator result for sqrt(2)*pi">
  <img src="docs/images/units.png" width="420" alt="Unit conversion of 100 km to miles">
</p>

Before you type, the card is just the search field. The settings page opens in place of the results.

<p align="center">
  <img src="docs/images/empty.png" width="420" alt="The empty launcher with the settings button at the end of the search field">
  <img src="docs/images/settings.png" width="420" alt="The settings page: background, light or dark, tint, corner radius, width, distance from the top and results list height">
</p>

<p align="center">
  <img src="docs/images/light-solid.png" width="600" alt="The launcher in light mode with a solid background">
</p>

*Screenshots are rendered headlessly over a stand-in gradient, so the real blur isn't shown. On your desktop the card blurs your actual windows and wallpaper.*

## Install (Fedora RPM)

You need KDE Plasma 6 on Wayland (tested on 6.8), [Quickshell](https://quickshell.org) with `qs` on your `PATH` (it isn't in Fedora's repositories, so install it first, for example from a COPR) and `plasma-workspace`.

Download the `.x86_64.rpm` from the [latest release](https://github.com/FarPrince/m3-launcher/releases/latest), then:

```bash
sudo dnf install ./m3-launcher-*.x86_64.rpm
```

That's all. The package enables the launcher for every user and starts it right away in sessions that are already open.

**Alt+Space opens it.** The first time it starts, the launcher takes Alt+Space from KRunner. KRunner keeps Alt+F2 and the Search key. You can pick another key under **System Settings → Keyboard → Shortcuts → M3 Launcher**.

```bash
m3-launcher shortcut status    # who has which keys
m3-launcher shortcut restore   # give Alt+Space back to KRunner
m3-launcher shortcut claim     # take it again
```

<details>
<summary><b>More about the package and the shortcut</b></summary>

The package puts the launcher in `/usr/share/m3-launcher`, its native module in `/usr/lib64/m3-launcher` (outside the system QML path, so `plasmashell` never loads it) and an `m3-launcher` command in `/usr/bin`.

The claim happens once: if you later give Alt+Space to something else, the launcher leaves it alone. If the launcher isn't running when you press the key, it starts it. To keep it from starting with your session, run `systemctl --user disable m3-launcher`. Removing the package gives Alt+Space back to KRunner for anyone logged in at the time.

If you also installed from source with the user service, remove `~/.config/systemd/user/m3-launcher.service` first. A unit in your home folder hides the packaged one.

Build the RPM yourself with `packaging/build-rpm.sh`. It builds from the last commit and leaves the binary and source RPMs in `dist/`.

</details>

<details>
<summary><b>Install from source</b></summary>

For the blur you also need CMake, Ninja, Qt 6.8 development headers and KF6 WindowSystem.

1. **Get the code.** The service file expects `~/Downloads/m3-launcher`. If you put it elsewhere, edit `ExecStart` in `scripts/m3-launcher.service`.

   ```bash
   git clone https://github.com/FarPrince/m3-launcher ~/Downloads/m3-launcher
   cd ~/Downloads/m3-launcher
   ```

2. **Build the native module** (once). It draws the blur and keeps the launcher running. Skip it and you get the solid background only, and the launcher quits after starting an app, so the next open is slow.

   ```bash
   cmake -S native -B native/build -G Ninja && cmake --build native/build
   ```

3. **Start it with your session.** The user service restarts the launcher if it crashes, and gives up after five crashes in a minute.

   ```bash
   mkdir -p ~/.config/systemd/user
   sed "s|@CHECKOUT@|$PWD|" scripts/m3-launcher.service > ~/.config/systemd/user/m3-launcher.service
   systemctl --user daemon-reload && systemctl --user enable --now m3-launcher
   ```

   Or start it by hand with `scripts/run.sh -d`.

4. **Give it a shortcut.** Under **System Settings → Keyboard → Shortcuts → Add New → Command or Script**, use this command with your own home folder. Alt+Space belongs to KRunner, so remove it there first.

   ```bash
   qs -p /home/<you>/Downloads/m3-launcher ipc call launcher toggle
   ```

To remove it, run `systemctl --user disable --now m3-launcher` and delete `~/.config/systemd/user/m3-launcher.service`.

</details>

## Using it

Start typing. Results fill in as each runner answers, grouped by where they came from. The selected row shows its extra actions as buttons.

| Key | What it does |
|---|---|
| Return | Run the selected result |
| Shift+Return | Run the result's first extra action, such as "Open containing folder" |
| Ctrl+1 … Ctrl+9 | Run the first to ninth extra action |
| Up/Down, Tab/Shift+Tab, Ctrl+N/Ctrl+P | Move the selection (hold to repeat) |
| Page Up/Page Down | Move six rows at a time |
| → or End | Take the greyed past search (when KRunner's history is set to suggestions) |
| Escape | Clear the query. Press again to close (or leave the settings page). |

Held keys repeat with your Plasma keyboard repeat delay and rate, even if key repeat is off in System Settings. The launcher closes when you click into another window (unless you turn that off), press Escape on an empty field, or press the shortcut again.

## Settings

The **⋮** button changes all of these. They're saved in `~/.config/m3-launcher/config.json`, which you can also edit by hand (add only the keys you want to change; edits apply as soon as you save):

```json
{
  "launcher": { "background": "solid", "radius": 28, "screen": "DP-1" },
  "theme": { "mode": "dark" }
}
```

| Key | What it does | Default |
|---|---|---|
| `launcher.background` | `blur` or `solid` | `blur` |
| `launcher.radius` | The card's corner radius, in pixels | `36` |
| `launcher.screen` | Monitor to open on, by output name such as `DP-1` (`kscreen-doctor -o` lists yours). Empty means the first screen. | `""` |
| `launcher.width` | The card's width, in pixels | `680` |
| `launcher.top` | How far down the screen the card opens, as a fraction of the screen's height | `0.14` |
| `launcher.listHeight` | How tall the results list grows before it scrolls, in pixels | `470` |
| `launcher.limit` | The most results to show | `30` |
| `launcher.keepSearch` | Reopen with the last search, selected so typing replaces it | `false` |
| `launcher.closeOnClickAway` | Close when you click another window | `true` |
| `launcher.actionButtons` | Show the selected result's extra actions as buttons. Shift+Return and Ctrl+1 … 9 work either way. | `true` |
| `theme.mode` | `auto` (follow Plasma), `dark` or `light` | `auto` |
| `theme.tintOpacity` | How opaque the tint over the blur is, from 0 to 1 | `0.55` |

The settings page also opens KRunner's own plugin settings (**Search plugins**) and lists every keyboard shortcut. **Reset** (press it twice) puts every setting back to its default.

If you also use the [M3 widgets](https://github.com/FarPrince/m3-widgets), the launcher reads their `theme` section (`mode`, `tintOpacity`) from `~/.config/m3-widgets/config.json` first, so the two match. A `theme` in the launcher's own file wins. Their `accent` setting is ignored: the launcher always uses Plasma's.

## Troubleshooting

- **No blur, only a solid background.** Either the native module isn't built, or the launcher wasn't started through `scripts/run.sh`, which puts `native/build/qml` on the QML import path.
- **It quits after starting an app.** The native module isn't built or wasn't found, for the same reasons.
- **It opens on the wrong monitor.** Set `launcher.screen`. KWin doesn't tell apps which screen has focus, so the launcher can't follow your cursor.
- **Logs:** `journalctl --user -u m3-launcher -f`

## How it's put together

| Path | What's in it |
|---|---|
| `shell.qml` | The entry point: the layer-shell window (namespace `m3-launcher`), the runner model and the IPC handler |
| `activation.py` | Owns the launcher's D-Bus name, so the global shortcut opens it without starting a process |
| `Launcher.qml` | The card: search field, results list, keyboard handling |
| `SettingsPage.qml` | The settings and the keyboard shortcut list, shown in the card |
| `BlurBinding.qml`, `StayRunning.qml`, `native/` | A small C++ QML module (`M3Blur`) that asks KWin to blur behind the card's rounded shape, and stops Qt from quitting the launcher when a KDE job ends |
| `core/` | Settings, the colour scheme (`Theme.qml`), motion tokens and small shared components |
| `assets/shaders/` | The dither drawn over the blur, so soft gradients don't band. `scripts/build-shaders.sh` recompiles it. |
| `scripts/` | `run.sh` and the systemd unit |
| `test/render.sh`, `render-test.qml` | Renders the launcher to a PNG with no display. The screenshots above were made this way. |

To render your own screenshot without anything appearing on screen:

```bash
test/render.sh out.png "your query" [config.json]
```

Set `M3_RENDER_RUNNER` to limit results to one runner (for example `krunner_services` or `calculator`), which keeps your own files out of the picture. Set `M3_RENDER_SETTINGS=1` to render the settings page.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE). Bundled fonts are OFL-1.1 and Apache-2.0.
