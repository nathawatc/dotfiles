#!/bin/bash

# --- Configuration ---
# Your specific descriptions from hyprland.conf
INTERNAL_DESC="Lenovo Group Limited 0x9159"
EXTERNAL_DESC="Lenovo Group Limited L22i-40 UNW0YL8L"

# specific configs from your hyprland.conf
# Internal: preferred,192x0,1.2,vrr,1
# External: 1920x1080@74.97,auto-up,auto,vrr,1

# --- Resolution of Names ---
# We use hyprctl to find the real interface names (e.g., eDP-1, HDMI-A-1)
# based on the descriptions provided above. This makes the script robust.
INTERNAL_NAME=$(hyprctl monitors all -j | jq -r ".[] | select(.description | contains(\"$INTERNAL_DESC\")) | .name")
EXTERNAL_NAME=$(hyprctl monitors all -j | jq -r ".[] | select(.description | contains(\"$EXTERNAL_DESC\")) | .name")

# Fallback just in case detection fails
if [ -z "$INTERNAL_NAME" ]; then INTERNAL_NAME="eDP-1"; fi
if [ -z "$EXTERNAL_NAME" ]; then EXTERNAL_NAME="HDMI-A-1"; fi

# --- Menu ---
options="Laptop Only\nExternal Only\nExtend\nMirror"

# Use rofi or wofi (uncomment your choice)
# choice=$(echo -e "$options" | wofi --dmenu --prompt "Monitor Setup")
choice=$(echo -e "$options" | rofi -dmenu -i -p "Monitor Setup")

case "$choice" in
    "Laptop Only")
        # Disable External, Restore Internal to your specific config
        hyprctl keyword monitor "$EXTERNAL_NAME, disable"
        hyprctl keyword monitor "$INTERNAL_NAME, preferred, 192x0, 1.2, vrr, 1"
        ;;
    "External Only")
        # Disable Internal, Set External to 0x0 (primary view)
        hyprctl keyword monitor "$INTERNAL_NAME, disable"
        hyprctl keyword monitor "$EXTERNAL_NAME, 1920x1080@74.97, 0x0, 1, vrr, 1"
        ;;
    "Extend")
        # Restore your exact default hyprland.conf settings
        hyprctl reload
        ;;
    "Mirror")
        # Set Internal
        hyprctl keyword monitor "$INTERNAL_NAME, preferred, 192x0, 1.2, vrr, 1"
        # Mirror External to Internal (Note: Scale set to 1 to avoid blur, no VRR on mirror usually)
        hyprctl keyword monitor "$EXTERNAL_NAME, preferred, auto, 1, mirror, $INTERNAL_NAME"
        ;;
    *)
        ;;
esac
