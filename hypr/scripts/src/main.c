#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/types.h>
#include <stdbool.h>
#include <limits.h>

// Fallback in case PATH_MAX isn't defined on a specific POSIX system
#ifndef PATH_MAX
#define PATH_MAX 4096
#endif

#define HYPRLAND_DEVICE "elan06fa:00-04f3:327e-touchpad"
#define HYPRLAND_VARIABLE "device[" HYPRLAND_DEVICE "]:enabled"

void set_touchpad_state(const char *status_file, bool enable) {
    FILE *fp = fopen(status_file, "w");
    if (fp != NULL) {
        fprintf(fp, "%s", enable ? "true" : "false");
        fclose(fp);
    } else {
        perror("Error opening status file for writing");
    }

    char command[1024];

    // Single quotes prevent the shell from interpreting '[' and ']' as glob patterns
    snprintf(command, sizeof(command), "hyprctl keyword '%s' '%s' -r > /dev/null 2>&1",
             HYPRLAND_VARIABLE, enable ? "true" : "false");
    system(command);

    snprintf(command, sizeof(command), "notify-send -u %s -a 'Touchpad Toggle' 'Touchpad %s'",
             enable ? "low" : "normal",
             enable ? "Enabled" : "Disabled");
    system(command);
}

int main(void) {
    const char *xdg_runtime_dir = getenv("XDG_RUNTIME_DIR");
    char status_file[PATH_MAX];

    // Check if XDG_RUNTIME_DIR is NULL or an empty string
    if (xdg_runtime_dir == NULL || xdg_runtime_dir[0] == '\0') {
        uid_t uid = getuid();
        char temp_dir[PATH_MAX];
        snprintf(temp_dir, sizeof(temp_dir), "/run/user/%u", (unsigned int)uid);
        
        // Emulate the bash 'export' so hyprctl and notify-send inherit it correctly
        setenv("XDG_RUNTIME_DIR", temp_dir, 1);
        
        snprintf(status_file, sizeof(status_file), "%s/touchpad.status", temp_dir);
    } else {
        snprintf(status_file, sizeof(status_file), "%s/touchpad.status", xdg_runtime_dir);
    }

    FILE *fp = fopen(status_file, "r");
    if (fp == NULL) {
        set_touchpad_state(status_file, false);
    } else {
        char buffer[16] = {0};
        bool is_true = false;

        if (fgets(buffer, sizeof(buffer), fp) != NULL) {
            buffer[strcspn(buffer, "\r\n")] = '\0';
            
            if (strcmp(buffer, "true") == 0) {
                is_true = true;
            }
        }
        fclose(fp);

        // If current status is true, set to false. Otherwise (false, empty, or invalid), set to true.
        set_touchpad_state(status_file, !is_true);
    }

    return 0;
}
