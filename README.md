# M3 launcher for Plasma

A Material 3 Expressive launcher over KRunner's own search engine (`org.kde.milou`), so every KRunner plugin works: apps, files, System Settings pages, calculator, unit conversion, web shortcuts, windows. Drawn by Quickshell in its own process; KRunner stays installed.

## Run

```
cmake -S native -B native/build -G Ninja && cmake --build native/build    # the blur module, once
scripts/run.sh -d                                                         # start it in the background
qs -p ~/Downloads/m3-launcher ipc call launcher toggle                    # open or close it
test/render.sh out.png [query] [config.json]                              # render to a PNG with no display connection
```

Without the native module it still runs, with a solid background only.

To open it with a key, add a custom shortcut in **System Settings → Keyboard → Shortcuts → Add New → Command or Script** with the command `qs -p /home/<you>/Downloads/m3-launcher ipc call launcher toggle`. Alt+Space belongs to KRunner until you give it to this.

`scripts/m3-launcher.service` starts it with the session and restarts it after a crash:

```
cp scripts/m3-launcher.service ~/.config/systemd/user/
systemctl --user daemon-reload && systemctl --user enable --now m3-launcher
```

## Use

- Return runs the selected result, Shift+Return its first extra action (open containing folder, run in terminal, …), Ctrl+1–9 the others. Up/Down, Tab/Shift+Tab, Ctrl+N/P and Page Up/Down move. Escape clears the query, then closes.
- It takes the keyboard when it opens and closes as soon as focus moves elsewhere, or on Escape or the shortcut.
- The button at the end of the empty search field switches the background between **blur** (KWin blurs whatever is behind the card, under a tint) and **solid**.

## Settings

`~/.config/m3-launcher/config.json`. Only keys that differ from the defaults in `core/Config.qml` are needed. The `theme` section of the M3 widgets (`~/.config/m3-widgets/config.json`) is read first, so the launcher matches them; a `theme` here overrides it.

| Key | Values |
|---|---|
| `launcher.background` | `blur` or `solid` |
| `theme.accent` | `auto` (Plasma's accent), `wallpaper`, `album` (the playing track's cover; Plasma's accent while nothing plays), or `#rrggbb` |
| `theme.mode` | `auto`, `dark`, `light` |
| `theme.tintOpacity` | Opacity of the tint over the blur, 0 to 1 |

## Layout

- `shell.qml`: the window (a layer-shell surface named `m3-launcher`), the runner model, IPC.
- `Launcher.qml`: the card, search field and results.
- `BlurBinding.qml`, `native/`: asks KWin to blur behind the card's rounded shape.
- `core/`: settings, theme, motion, shared components. `scripts/`: accent colour and wallpaper readers, the service file.
