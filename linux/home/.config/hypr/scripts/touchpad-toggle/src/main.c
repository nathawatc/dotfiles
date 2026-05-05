#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/types.h>
#include <stdbool.h>
#include <fcntl.h>
#include <errno.h>

#define HYPRLAND_DEVICE "elan06fa:00-04f3:327e-touchpad"
#define HYPRLAND_VARIABLE "device[" HYPRLAND_DEVICE "]:enabled"

void set_touchpad_state(const char *status_file, bool enable) {
    int fd = open(status_file, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd >= 0) {
        write(fd, enable ? "true" : "false", enable ? 4 : 5);
        close(fd);
    }

    if (fork() == 0) {
        execlp("sh", "sh", "-c",
            enable
                ? "hyprctl keyword '" HYPRLAND_VARIABLE "' 'true' -r >/dev/null 2>&1; notify-send -u low -a 'Touchpad Toggle' 'Touchpad Enabled'"
                : "hyprctl keyword '" HYPRLAND_VARIABLE "' 'false' -r >/dev/null 2>&1; notify-send -u normal -a 'Touchpad Toggle' 'Touchpad Disabled'",
            (char *)NULL);
        _exit(127);
    }
}

int main(void) {
    const char *xdg_runtime_dir = getenv("XDG_RUNTIME_DIR");
    char status_file[256];

    if (!xdg_runtime_dir || !xdg_runtime_dir[0]) {
        snprintf(status_file, sizeof(status_file), "/run/user/%u", getuid());
        setenv("XDG_RUNTIME_DIR", status_file, 1);
    } else {
        memcpy(status_file, xdg_runtime_dir, strlen(xdg_runtime_dir) + 1);
    }
    strcat(status_file, "/touchpad.status");

    int fd = open(status_file, O_RDONLY);
    bool is_true = false;
    if (fd >= 0) {
        char c;
        is_true = (read(fd, &c, 1) == 1 && c == 't');
        close(fd);
    }

    set_touchpad_state(status_file, !is_true);
    return 0;
}
