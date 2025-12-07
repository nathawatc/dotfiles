#!/bin/bash

# PATHS
ACPI_PATH="/sys/firmware/acpi/platform_profile"
TLP_BIN="/usr/bin/tlp"

# READ HARDWARE STATE
if [ ! -f "$ACPI_PATH" ]; then
    notify-send "TLP Sync" "Error: ACPI path not found" -u critical
    exit 1
fi

HW_MODE=$(cat "$ACPI_PATH")

# MAP HARDWARE -> TLP
case "$HW_MODE" in
    "low-power") TLP_TARGET="power-saver" ;;
    "balanced")  TLP_TARGET="balanced" ;;
    "performance") TLP_TARGET="performance" ;;
    *)
        notify-send "TLP Sync" "Unknown Profile: $HW_MODE" -u critical
        exit 1
        ;;
esac

# EXECUTE WITH POLKIT DIALOG
# We use 'pkexec bash -c' because pkexec cannot run scripts directly on some distros.
if pkexec bash -c "$TLP_BIN $TLP_TARGET"; then
    # Success Notification
    notify-send "TLP Sync" "Synced to: $TLP_TARGET" -i power-profile-$TLP_TARGET
else
    # Failure/Cancel Notification
    notify-send "TLP Sync" "Sync Cancelled or Failed" -u low
fi
