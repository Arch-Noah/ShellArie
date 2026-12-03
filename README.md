# ShellArie

A [Quickshell](https://quickshell.org) shell for **Hyprland** (Arch Linux): main bar, drop-down dashboard, notifications and a second bar showing your open applications.

![ShellArie on a forest wallpaper](docs/screenshots/screenshot-1.webp)

<p>
  <img src="docs/screenshots/screenshot-2.webp" width="49%" alt="ShellArie, dark monochrome theme">
  <img src="docs/screenshots/screenshot-3.webp" width="49%" alt="ShellArie, warm theme">
</p>

The main bar sits at the top and the application bar is attached right below it. Colors follow the wallpaper.

The dashboard drops down from the bar: overview, media player with synced lyrics, performance and weather.

<p>
  <img src="docs/screenshots/screenshot-5.webp" width="49%" alt="Dashboard overview: weather, calendar, resources and media">
  <img src="docs/screenshots/screenshot-4.webp" width="49%" alt="Dashboard media tab with synced lyrics">
</p>

## Features

- **Main bar**: workspaces (click to switch, drag and drop windows between them), clock, media player, network throughput, Wi-Fi / Bluetooth / Ethernet, battery, volume, brightness, resources (CPU / RAM / disk), Tailscale.
- **Dashboard** below the bar: overview, media (lyrics), performance, weather.
- **Battery panel** below the bar (click the battery widget): large charge gauge with state, remaining time and power draw, system uptime, logout (with confirmation).
- **Sound panel** below the bar (click the volume widget): output and input volume with mute, and default device selection.
- **Bluetooth panel** below the bar (click the Bluetooth icon): connected device (battery, copyable address), paired devices (connect / disconnect, trust, forget), discovery and pairing of new devices, adapter settings (visible, pairable). Arrow keys switch views.
- **Wi-Fi panel** below the bar (click the Wi-Fi icon): connect to a network (with password or hidden SSID), details of the active network (IP, gateway, DNS, MAC, channel), saved networks (auto-connect, forget).
- **Notifications**: popups (bottom left) and a floating notification center on the right (bell in the bar): list with actions, Do Not Disturb, clear all. Notifications with the same title are grouped into one card with a ×N badge that unfolds with an animation.
- **Audio visualiser**: a wave along the bottom of each screen that follows whatever is playing (pulses on the bass, fades out on silence). It sits behind windows, so it shows on empty workspaces, and lets clicks through. Its settings (edge, style, colors, height) are constants at the top of `modules/visualiser/MusicVisualiser.qml`. Needs `cava`.
- **Sticky notes** on the left or right edge of the screen: each note is a small colored tab; hover it for a preview, click it to open the full note (title, text, to-do list, six paper colors). Drag a tab to reorder it or to move it to the other edge. A `+` button shows when hovering the tabs. No new note while an empty one exists (creating one reopens the empty note instead). Every non-empty note is copied as Markdown to `~/Notes/<title>.md` (`SHELLARIE_NOTES_DIR` overrides the folder) and kept up to date; the file is renamed with the title and never deleted. At most 5 notes stay on screen: a 6th one removes the oldest, whose Markdown copy stays in `~/Notes`. Notes show on the first connected screen listed in `preferredScreens` (name or model), otherwise on the first screen. Notes are saved in `~/.local/state/shellarie/notes.json`; layout settings are constants at the top of `services/StickyNotes.qml`.
- **Application bar** attached under the main bar, showing an icon for each open application:
  - click: jump to the application's workspace (launches it if it is closed);
  - right click: pin / unpin the application (kept across reboots);
  - shown with `SUPER + Tab`, automatically while rofi or wofi is open, and when the active workspace is empty.

## Requirements

| Component | Purpose |
|---|---|
| Hyprland ≥ 0.56 | actions use the Lua dispatcher syntax (`hl.dsp.*`) |
| `quickshell-git` (AUR) | the shell runtime |
| **Caelestia** QML module | components, services and configuration (build it from [caelestia-dots/shell](https://github.com/caelestia-dots/shell); it installs into `/usr/lib/qt6/qml/Caelestia`) |
| [`metricd`](https://github.com/Arch-Noah/metricd) | daemon providing CPU / RAM / disk / throughput through `$XDG_RUNTIME_DIR/metricd.sock` |
| `networkmanager`, `bluez`, `bluez-utils`, `wireplumber`, `libpulse`, `brightnessctl`, `upower`, `power-profiles-daemon` | network, Bluetooth, audio, brightness, power |
| `inotify-tools`, `openbsd-netcat` | file watching, access to the metricd socket |
| `rofi` | application launcher |
| `ttf-jetbrains-mono-nerd`, `ttf-material-symbols-variable-git` | icon fonts |

Optional: `ddcutil` (external displays), `tailscale`, `matugen`, `cava` (audio visualiser, media tab), `libqalculate`, `grim`, the `caelestia` CLI (wallpapers, screen recording).

External scripts used when present in `~/.config/hypr/scripts/`:
- `generate_qs_colors.sh`: writes the theme colors to `/tmp/qs_colors.json`.

## Installation

```bash
git clone git@github.com:Arch-Noah/ShellArie.git ~/.config/quickshell/ShellArie
cd ~/.config/quickshell/ShellArie
./install.sh --check   # check dependencies without changing anything
./install.sh           # install missing packages, create the state directory
```

`install.sh --yes` answers yes to every question. The script installs packages from the official repositories; Quickshell, the Caelestia module, the Material Symbols font and metricd must be installed by hand, and the script tells you which ones are missing.

### Hyprland configuration

In your Lua configuration:

```lua
-- start with the session
hl.exec_cmd("~/.config/quickshell/ShellArie/start.sh")

-- show / hide the application bar
hl.bind("SUPER + Tab", hl.dsp.exec_cmd(
    "qs ipc -p " .. os.getenv("HOME") .. "/.config/quickshell/ShellArie/shell.qml call taskbar toggle"))

-- new sticky note
hl.bind("SUPER + N", hl.dsp.global("quickshell:note"))
```

## Usage

`./start.sh` (re)starts the shell and `./start.sh -q` stops it. Quickshell hot-reloads QML files when they change.

IPC commands (`qs ipc -p ~/.config/quickshell/ShellArie/shell.qml call <target> <function>`):

| Target | Function | Effect |
|---|---|---|
| `taskbar` | `toggle` | show / hide the application bar |
| `taskbar` | `togglePin <appId>` | pin / unpin an application |
| `dashboard` | `toggle`, `showTab <n>` | open the dashboard (on tab *n*) |
| `wifi` | `toggle` | open / close the Wi-Fi panel |
| `bluetooth` | `toggle` | open / close the Bluetooth panel |
| `sound` | `toggle` | open / close the Sound panel |
| `battery` | `toggle` | open / close the Battery panel |
| `notifcenter` | `toggle` | open / close the notification center |
| `notes` | `add`, `close` | new sticky note / close the open note |

`qs ipc -p … show` lists every available target (media, volume, brightness, notifications…).

### Data and environment variables

| Item | Location |
|---|---|
| Pinned applications | `~/.local/state/shellarie/taskbar-pins.json` (`$XDG_STATE_HOME`) |
| Theme colors | `/tmp/qs_colors.json`, overridable with `QS_COLORS_FILE` |
| UI scale | `uiScale` in `~/.config/hypr/settings.json` |
| metricd socket | `$XDG_RUNTIME_DIR/metricd.sock` |

## Layout

```
shell.qml        entry point
bar/             main bar, application bar (Taskbar.qml), widgets
modules/         dashboard, notifications
services/        services (network, audio, Hyprland, Metricd, TaskbarPins, VPN…)
components/      reusable UI components
utils/           paths (Paths.qml), icons, JS helpers
commons/         styles and colors
assets/          fonts, images
```

## Credits

The audio visualiser (`modules/visualiser/MusicVisualiser.qml`, `services/MusicVisCava.qml`, `assets/shaders/musicvis.frag`) is adapted from [Nebula](https://github.com/iamSt3el/Nebula) by iamSt3el, licensed under the GNU GPL v3.0.

The sticky notes (`modules/notes/`, `services/StickyNotes.qml`, `assets/shaders/notegoo.frag`) are adapted from [Nebula](https://github.com/iamSt3el/Nebula) by iamSt3el, licensed under the GNU GPL v3.0. The Rubik and Titan One fonts in `assets/fonts/` are under the SIL Open Font License 1.1.

## License

ShellArie is licensed under the [GNU General Public License v3.0](LICENSE). It includes code adapted from Nebula, which is GPL v3.0 too (see Credits).

## Troubleshooting

- **Empty bar or values stuck at 0 (CPU, RAM, throughput)**: check `systemctl --user status metricd`.
- **Clicking workspaces does nothing**: Hyprland < 0.56. The `hyprctl dispatch workspace 2` syntax is gone, actions go through `hl.dsp.*`.
- **Icons replaced by letters** in the application bar: the application has no icon in your icon theme.
- **Logs**: `qs log -p ~/.config/quickshell/ShellArie/shell.qml`.
