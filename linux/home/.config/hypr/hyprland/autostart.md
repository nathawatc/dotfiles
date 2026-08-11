# Autostart

## Systemd

Since Arch Linux `pambase` include `pam_systemd.so`,
logging into a TTY automatically spawns a dedicated
`systemctl --user` manager instance for user account.

Allows to offload background daemons—which were previously executed in Hyprland
autostart.

### Checking Enabled User Services

```bash
systemctl --user list-unit-files --type=service --state=enabled
```

### What I Enable

These services come with standard `.service` unit files provided by upstream
packages and feature the `ConditionEnvironment=WAYLAND_DISPLAY`
directive—meaning they will safely remain idle during TTY login and will only
activate once the Hyprland graphical environment is initialized.

To mirror this configuration, enable these services once in your terminal:

```bash
systemctl --user enable hypridle.service
systemctl --user enable xfce-polkit.service
systemctl --user enable pipewire-dolby.service
systemctl --user enable ashell.service
```

## Hyprland

The Hyprland initialization workflow only needs to act as a "master power
switch" to handle session transitions.

See [autostart.lua](https://codeberg.org/nathawat/dotfiles/raw/branch/main/linux/home/.config/hypr/hyprland/autostart.lua)

### What happens inside

#### On Start

It fires `systemctl --user start hyprland-session.target`. This single command
triggers `graphical-session.target`, which safely wakes up both `hypridle` and
`xfce-polkit` after the Wayland display environment is fully ready.

#### On Shutdown

It fires `systemctl --user stop hyprland-session.target`. This ensures Systemd
cleanly pulls the plug on all bound services instantly, preventing any zombie or
orphaned processes from leaking back to the TTY.

> [!NOTE]
> Since `graphical-session.target` is never reached natively when
> booting directly from a TTY, starting `hyprland-session.target` explicitly to
> resolve the issue.
