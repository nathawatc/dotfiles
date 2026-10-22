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

$ time ./zig-out/bin/zlux u
real	0m0.001s
```

## Build

```bash
zig build --release=fast
```

The binary lands in `zig-out/bin/zlux`. This directory is a source tree, so
`/usr/local/bin/zlux` is a folder and cannot hold the binary. Pick a prefix
instead:

```bash
zig build --release=fast --prefix ~/.local   # -> ~/.local/bin/zlux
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

## Keybinds (Optional)

Requires `-Dbrightness-control=true`. Skip it if the bar already handles
brightness and the OSD.

```conf
bindsym --locked XF86MonBrightnessUp   exec ~/.local/bin/zlux u
bindsym --locked XF86MonBrightnessDown exec ~/.local/bin/zlux d
```

## Idle Hook

```conf
timeout 600 '~/.local/bin/zlux s' resume '~/.local/bin/zlux r'
```
