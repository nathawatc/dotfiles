# ZLux

Zig tool. Save/restore AMD GPU backlight (`/sys/class/backlight/amdgpu_bl1/brightness`).
Direct brightness up/down control is optional.

## Why

`brightnessctl` overhead high. Process spawn lag on key repeat. Zlux uses raw
POSIX syscalls (`open`, `pread`, `pwrite`) direct to `sysfs`. Static binary.
Zero dependency. Sub-millisecond execution. No keybind lag.

### Benchmark

```bash
$ time brightnessctl set 5%+
real	0m0.012s

$ time ./zlux up
real	0m0.001s
```

## Build

```bash
zig build --release=fast
```

Default commands:

```bash
zlux s
zlux r
```

Brightness control build:

```bash
zig build --release=fast -Dbrightness-control=true
```

Commands with feature enabled:

```bash
zlux u
zlux d
```

## Permissions

Need write access to `brightness` file. Add udev rule (`/etc/udev/rules.d/backlight.rules`):

```udev
ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl1", RUN+="/usr/bin/chgrp video /sys/class/backlight/amdgpu_bl1/brightness"
ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl1", RUN+="/usr/bin/chmod g+w /sys/class/backlight/amdgpu_bl1/brightness"
```

Add user to `video` group.

## Hyprland Bind (Optional)

Requires `-Dbrightness-control=true`. Optional since AShell 0.9.0
can handle brightness control and OSD itself.

### Direct Bind

```lua
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd(home .. "/.config/hypr/scripts/zlux u"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(home .. "/.config/hypr/scripts/zlux d"), { locked = true, repeating = true })
```

### AShell 0.9.0 Fallback

```lua
local function ashell_cmd(command, fallback)
    return "ashell msg " .. command .. "; " ..
        "status=$?; " ..
        "if [ \"$status\" -eq 111 ]; then " .. fallback .. "; else exit \"$status\"; fi"
end

hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd(ashell_cmd("brightness-up", home .. "/.config/hypr/scripts/zlux u")), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(ashell_cmd("brightness-down", home .. "/.config/hypr/scripts/zlux d")), { locked = true, repeating = true })
```

## Hypridle Bind

```conf
on-timeout = ~/.config/hypr/scripts/zlux s
on-resume  = ~/.config/hypr/scripts/zlux r
```
