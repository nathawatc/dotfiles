# Dotfiles

Personal configuration repository, organized for modularity and clarity.

## Repository Structure

The repository is divided into platform-specific and cross-platform configurations:

- **`linux/`**: Linux-specific configurations.
- **`common/`**: Cross-platform application settings.
- **`deprecate/`**: Legacy configurations and experiments kept for reference.

## Custom Tools

### checkorphan

Located in `linux/bin/checkorphan`. A multi-threaded C++ utility for Arch Linux
that manually verifies package dependencies using `pacman -Qi`. It identifies
"orphaned" packages that are not required by any other installed package.

**To build:**

```bash
cd linux/bin/checkorphan/src
mkdir build && cd build
cmake ..
make
```

### Submodules

This repository manages several external dependencies via git submodules:

- `linux/home/.config/fontconfig`: Thai Noto font configurations.
- `linux/usr/lib/pipewire-dolby`: Dolby filter chain for PipeWire.
- `linux/etc/udev/hwdb.d`: Media key fixes for ThinkBook G7.

## License

Unless otherwise specified in individual files, the contents of this repository
are provided "as-is".
