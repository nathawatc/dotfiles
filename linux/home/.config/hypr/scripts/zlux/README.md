# ZLux

Zig tool. Set AMD GPU backlight (`/sys/class/backlight/amdgpu_bl1/brightness`).
20 steps (5%).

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

## Permissions

Need write access to `brightness` file. Add udev rule (`/etc/udev/rules.d/backlight.rules`):

```udev
ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl1", RUN+="/usr/bin/chgrp video /sys/class/backlight/amdgpu_bl1/brightness"
ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl1", RUN+="/usr/bin/chmod g+w /sys/class/backlight/amdgpu_bl1/brightness"
```

Add user to `video` group.

## Hyprland Bind

```lua
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd(home .. "/.config/hypr/scripts/zlux u"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(home .. "/.config/hypr/scripts/zlux d"), { locked = true, repeating = true })
```

## Hypridle Bind

```conf
on-timeout = ~/.config/hypr/scripts/zlux s
on-resume  = ~/.config/hypr/scripts/zlux r
```
