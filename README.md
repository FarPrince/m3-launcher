# M3 Launcher for Plasma

A Material 3 Expressive search launcher for KDE Plasma. Press a shortcut, type, hit Return.

<p align="center">
  <img src="docs/images/results.png" width="600" alt="The launcher showing System Settings results for the query 'display'">
</p>

It isn't a new search engine. Under the card it runs **KRunner's own engine** (`org.kde.milou`), so everything KRunner finds, this finds too: apps, files, System Settings pages, the calculator, unit and currency conversion, web shortcuts, open windows, and any runner plugin you've installed. KRunner stays installed and keeps working, so you can go back to it at any time.

The launcher runs in its own [Quickshell](https://quickshell.org) process. Nothing here touches `plasmashell`, so if the launcher crashes, your panels and desktop don't.

## What it looks like

Answers from the calculator and unit converter are the result, so they're shown large. Copy them with the button on the right.

<p align="center">
  <img src="docs/images/calculator.png" width="420" alt="Calculator result for sqrt(2)*pi">
  <img src="docs/images/units.png" width="420" alt="Unit conversion of 100 km to miles">
</p>

Before you type, the card is just the search field. The button at its end switches between a **blurred** background (KWin blurs whatever is behind the card, under a tint of your accent colour) and a **solid** one.

<p align="center">
  <img src="docs/images/empty.png" width="600" alt="The empty launcher with the blur toggle at the end of the search field">
</p>

Colours always come from your Plasma accent colour and follow Plasma's light or dark mode. Change the accent in System Settings and the launcher follows.

<p align="center">
  <img src="docs/images/light-solid.png" width="600" alt="The launcher in light mode with a solid background">
</p>

*The screenshots are rendered headlessly over a stand-in gradient, so the real blur isn't shown. On your desktop the card blurs your actual windows and wallpaper.*

## What you need

- KDE Plasma 6 on Wayland (tested on Plasma 6.8)
- [Quickshell](https://quickshell.org), with `qs` on your `PATH`
- `plasma-workspace`, which provides KRunner's `org.kde.milou` QML module
- For the blur: CMake, Ninja, Qt 6.8 development headers and KF6 WindowSystem (its `-devel` package is optional)

## Install from the RPM (Fedora)

Download the `.x86_64.rpm` from the [latest release](https://github.com/FarPrince/m3-launcher/releases/latest). Quickshell isn't in Fedora's own repositories, so install it first (for example from a COPR). Then:

```bash
sudo dnf install ./m3-launcher-*.x86_64.rpm
```

That's all. The package enables the launcher for every user, so it starts with each Plasma session. It also starts it right away in any session that's already open, so there's no need to log out.

The package puts the launcher in `/usr/share/m3-launcher`, its blur module in `/usr/lib64/m3-launcher` (outside the system QML path, so `plasmashell` never loads it), and a `m3-launcher` command in `/usr/bin`.

**Alt+Space opens it.** Whenever the launcher runs, it's listed as **M3 Launcher** in **System Settings → Keyboard → Shortcuts**, where you can give it any key. The first time it starts, it also takes Alt+Space from KRunner. KRunner keeps Alt+F2 and the Search key, so it's still there when you want it. This happens once: if you later give Alt+Space to something else in System Settings, the launcher leaves it alone.

```bash
m3-launcher shortcut status    # who has which keys
m3-launcher shortcut restore   # give Alt+Space back to KRunner
m3-launcher shortcut claim     # take it again
```

If the launcher isn't running when you press the key, it starts it. To keep it from starting with your session, run `systemctl --user disable m3-launcher`. Removing the package gives Alt+Space back to KRunner for anyone who's logged in at the time. To pick a different key, change **M3 Launcher** under **System Settings → Keyboard → Shortcuts**.

If you also installed it from source with the user service below, remove that copy's `~/.config/systemd/user/m3-launcher.service` first. A unit in your home folder hides the packaged one.

To build the RPM yourself, run `packaging/build-rpm.sh`. It builds from the last commit and leaves the binary and source RPMs in `dist/`.

## Install from source

1. **Get the code.** The service file expects `~/Downloads/m3-launcher`. If you put it somewhere else, edit `ExecStart` in `scripts/m3-launcher.service`.

   ```bash
   git clone https://github.com/FarPrince/m3-launcher ~/Downloads/m3-launcher
   cd ~/Downloads/m3-launcher
   ```

2. **Build the blur module.** You only do this once. Skip it and the launcher still works, but only with the solid background.

   ```bash
   cmake -S native -B native/build -G Ninja && cmake --build native/build
   ```

3. **Start it with your session.** The user service restarts the launcher if it crashes, and gives up after five crashes in a minute.

   ```bash
   cp scripts/m3-launcher.service ~/.config/systemd/user/
   systemctl --user daemon-reload && systemctl --user enable --now m3-launcher
   ```

   If you'd rather start it by hand, `scripts/run.sh -d` runs it in the background.

4. **Give it a shortcut.** Open **System Settings → Keyboard → Shortcuts → Add New → Command or Script** and use this command, with your own home folder:

   ```bash
   qs -p /home/<you>/Downloads/m3-launcher ipc call launcher toggle
   ```

   Alt+Space belongs to KRunner. To use it here, remove it from KRunner first.

To remove the launcher, run `systemctl --user disable --now m3-launcher` and delete `~/.config/systemd/user/m3-launcher.service`.

## Using it

Start typing. Results fill in as each runner answers, grouped by where they came from.

| Key | What it does |
|---|---|
| Return | Run the selected result |
| Shift+Return | Run the result's first extra action, such as "Open containing folder" or "Run in terminal" |
| Ctrl+1 … Ctrl+9 | Run the result's first to ninth extra action |
| Up/Down, Tab/Shift+Tab, Ctrl+N/Ctrl+P | Move the selection. Hold to keep moving after a short delay. |
| Page Up/Page Down | Move six rows at a time |
| Escape | Clear the query. Press it again to close. |

Held keys repeat with your Plasma keyboard repeat delay and rate (600 ms, then 25 rows a second, unless you've changed them). This works even if key repeat is turned off in System Settings.

The selected row also shows its extra actions as buttons. The launcher closes when you click into another window, press Escape on an empty field, or press the shortcut again.

## Settings

Settings live in `~/.config/m3-launcher/config.json`. Only add the keys you want to change. The launcher picks up edits as soon as you save. For example:

```json
{
  "launcher": { "background": "solid", "radius": 28, "screen": "DP-1" },
  "theme": { "mode": "dark" }
}
```

| Key | What it does | Default |
|---|---|---|
| `launcher.background` | `blur` or `solid`. The button in the empty search field changes this for you. | `blur` |
| `launcher.radius` | The card's corner radius, in pixels | `36` |
| `launcher.screen` | Which monitor to open on, by output name such as `DP-1` (`kscreen-doctor -o` lists yours). Empty means the first screen. | `""` |
| `theme.mode` | `auto` (follow Plasma), `dark` or `light` | `auto` |
| `theme.tintOpacity` | How opaque the tint over the blur is, from 0 to 1 | `0.55` |

If you also use the [M3 widgets](https://github.com/FarPrince/m3-widgets), the launcher reads their `theme` section (`mode`, `tintOpacity`) from `~/.config/m3-widgets/config.json` first, so the two match. A `theme` in the launcher's own file wins. Their `accent` setting is ignored here: the launcher always uses Plasma's.

## Troubleshooting

- **No blur, only a solid background.** Either the native module isn't built, or the launcher wasn't started through `scripts/run.sh`, which is what puts `native/build/qml` on the QML import path.
- **It opens on the wrong monitor.** Set `launcher.screen`. KWin doesn't tell apps which screen has focus, so the launcher can't follow your cursor.
- **Logs:** `journalctl --user -u m3-launcher -f`

## How it's put together

| Path | What's in it |
|---|---|
| `shell.qml` | The entry point: the layer-shell window (namespace `m3-launcher`), the runner model and the IPC handler |
| `Launcher.qml` | The card: search field, results list, keyboard handling |
| `BlurBinding.qml`, `native/` | A small C++ QML module (`M3Blur`) that asks KWin to blur behind the card's rounded shape |
| `core/` | Settings, the colour scheme (`Theme.qml`), motion tokens and small shared components |
| `scripts/` | `run.sh` and the systemd unit |
| `test/render.sh`, `render-test.qml` | Renders the launcher to a PNG with no display connection. The screenshots above were made this way. |

To render your own screenshot without anything appearing on screen:

```bash
test/render.sh out.png "your query" [config.json]
```

Set `M3_RENDER_RUNNER` to limit results to one runner, for example `krunner_services` for apps or `calculator`. That keeps your own files out of the picture.
