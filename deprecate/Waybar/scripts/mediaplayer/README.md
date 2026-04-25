# Media Player

A lightweight Waybar custom module that displays the currently playing media track via [playerctl](https://github.com/altdesktop/playerctl). Outputs JSON consumed directly by Waybar's `custom/` module type.

> [!NOTE]
> Ported to C++ from the [original Python](https://github.com/Alexays/Waybar/blob/master/resources/custom_modules/mediaplayer.py) by SibrenVasse.

## Features

- Shows artist and track title from any MPRIS-compatible player (Spotify, Firefox, mpv, VLC, etc.)
- Detects and suppresses Spotify ad display
- Supports multiple simultaneous players — prioritises the actively playing one
- Handles player connect/disconnect events at runtime without restarting
- Filter to a specific player or exclude unwanted ones by name
- Optional debug logging

## Requirements

| Dependency             | Version        |
| ---------------------- | -------------- |
| C++ compiler           | C++17 or later |
| CMake                  | 3.10 or later  |
| glib-2.0 / gobject-2.0 | —              |
| playerctl              | —              |
| pkg-config             | —              |

On Arch Linux:

```bash
sudo pacman -S cmake playerctl glib2 pkgconf
```

On Debian/Ubuntu:

```bash
sudo apt install cmake libplayerctl-dev libglib2.0-dev pkg-config
```

## Building

```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
```

The compiled binary will be at `build/mediaplayer`.

To install system-wide:

```bash
sudo cmake --install build
```

### Usage

```
mediaplayer [OPTIONS]
```

| Flag                      | Description                                                              |
| ------------------------- | ------------------------------------------------------------------------ |
| `-v`, `--verbose`         | Increase log verbosity (repeat for more: `-vv`, `-vvv`)                  |
| `-x`, `--exclude <names>` | Comma-separated list of player names to ignore (e.g. `firefox,chromium`) |
| `--player <name>`         | Only track a specific player by name (e.g. `spotify`)                    |
| `--enable-logging`        | Write log output to `/tmp/waybar-media-player.log`                       |

### Waybar Integration

Add the following to your Waybar `config`:

```json
"custom/mediaplayer": {
    "exec": "/usr/local/bin/mediaplayer",
    "return-type": "json",
    "on-click": "playerctl play-pause",
    "on-scroll-up": "playerctl next",
    "on-scroll-down": "playerctl previous",
    "smooth-scrolling-threshold": 5
}
```

To exclude players or filter to one, pass arguments via `exec`:

```json
"exec": "/usr/local/bin/mediaplayer --player spotify",
"exec": "/usr/local/bin/mediaplayer --exclude firefox,chromium",
```

### Styling

The module emits a `custom-<playername>` CSS class, allowing per-player styling in `style.css`:

```css
#custom-mediaplayer {
  color: @text;
  padding: 0 8px;
}

#custom-mediaplayer.custom-spotify {
  color: #1db954;
}

#custom-mediaplayer.custom-firefox {
  color: #ff7139;
}
```

#### Output Format

Each line written to stdout is a Waybar-compatible JSON object:

```json
{ "text": " Artist - Track Title", "class": "custom-spotify", "alt": "spotify" }
```

- `text` — the display string; prefixed with `▶` when playing, `⏸` when paused
- `class` — CSS class for per-player theming
- `alt` — player name, usable in Waybar format strings via `{alt}`

#### Logging

Enable with `--enable-logging`. Logs are written to `/tmp/waybar-media-player.log`.

Verbosity levels controlled by `-v` flags:

| Flags    | Level |
| -------- | ----- |
| _(none)_ | WARN  |
| `-v`     | INFO  |
| `-vv`    | DEBUG |

---

## License

This project is licensed under the **GNU General Public License v3.0**.

The original Python implementation is by [SibrenVasse](https://github.com/Alexays/Waybar/blob/master/resources/custom_modules/mediaplayer.py), licensed under MIT (Copyright © 2025 Alex).
