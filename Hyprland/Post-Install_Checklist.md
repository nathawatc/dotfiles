# Config List

- Remove `plymouth` and leftover file.
- Add custom edid to `sdboot-manage.conf`.
- Add edid `FILES` to `/etc/mkinitcpio.conf`.
- Run `sudo mkinitcpio -P`
- Uninstall `linux-kernel-lts` `linux-kernel-lts-headers` and clean leftover.
- Regenerate `xdg-user-dirs`.
- Config TTY in `.bash_profile`.
- Config basic `hyprland.conf`.
- Post-config from CachyOS.
- Add startup from "/etc/xdg/autostart" to `hyprland.conf`.
- Install `kio-admin`.
- Config `~/.config/kdeglobals` by add:

  ```config
  [General]
  TerminalApplication=alacritty
  TerminalService=Alacritty.desktop
  ```

- Add waybar startup to `hyprland.conf`.
- Config `exec-once = easyeffects --hide-window --service-mode`.
- Install `archlinux-xdg-menu`.
- Add env `env = XDG_MENU_PREFIX,arch-`.

## Fix systemctl error

- Edid `/etc/vconsole.conf` by change `KEYMAP` from `th` to `us`.
- Run `sudo mkinitcpio -P`

## Config Dark Mode

- Add `hyprland.conf`:

  ```config
  exec = gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"

  env = QT_QPA_PLATFORMTHEME,qt6ct
  ```

- Install `xdg-desktop-portal-gtk`

## Mapped leftover Fn Keys

- Touchpad key with config

```config
# Touchpad keys
bind = , XF86TouchpadToggle, exec, ~/.config/hypr/scripts/touchpad_toggle.sh
```

- Debounce F4 key with config

```config
bindl = ,XF86AudioMicMute, exec, flock -n /tmp/micmute.lock -c "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle && sleep 0.2"
```

- Copilot key to duck.ai with config

```config
bindi = , code:201, exec, firefox duck.ai
```

- Display mode with config

```config
bind = $mainMod SHIFT, P, exec, ~/.config/hypr/scripts/monitor_switch.sh
```

## Final Configs

- Read Hyprland wiki and config.
- Config BrightStay on L22i-40.
- Install and config Hyprlock.
- Install and config Hypridle.
- Config Rofi.
- Install Mako and add `exec-once` to `hyprland.conf`
- Config Mako in `~/.config/mako/config`
- Full config waybar and TLP
- Install and config fprintd
- Install and config howdy-git
- Create new wallet in KWallet
- Config cups
- Config betterfox
- Install `usbmuxd` for iOS
- Install application and config
- Install `bpftune` and enable using systemctl
- Cleanup
