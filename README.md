# Dotfiles

Personal configuration repository, organized for modularity and clarity.

## Repository Structure

The repository is divided into platform-specific and cross-platform configurations:

- **`linux/`**: Linux-specific configurations.
- **`common/`**: Cross-platform application settings.
- **`deprecate/`**: Legacy configurations and experiments kept for reference.

## Custom Tools

### checkorphan

Located in `linux/usr/local/bin/checkorphan`. A C++ utility for Arch Linux
that manually verifies package dependencies using `pacman -Qi`. It identifies.
[See more](linux/usr/local/bin/checkorphan/README.md)

### zlux

Located in `linux/home/.config/hypr/scripts/zlux`. Zig tool for AMD GPU
backlight control. [See more](linux/home/.config/hypr/scripts/zlux/README.md).

### Submodules

This repository manages several external dependencies via git submodules:

- `linux/home/.config/fontconfig`: Thai Noto font configurations.
- `linux/usr/lib/pipewire-dolby`: Dolby filter chain for PipeWire.
- `linux/etc/udev/hwdb.d`: Media key fixes for ThinkBook G7.

## License

Dotfiles files, and small snippets are under CC0-1.0 unless otherwise stated.

Standalone tools and source-code use their own license.
See the `LICENSE` file inside each tool/source-code directory.
