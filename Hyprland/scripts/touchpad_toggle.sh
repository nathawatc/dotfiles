#!/bin/sh

HYPRLAND_DEVICE="elan06fa:00-04f3:327e-touchpad"
HYPRLAND_VARIABLE="device[$HYPRLAND_DEVICE]:enabled"

if [ -z "$XDG_RUNTIME_DIR" ]; then
  export XDG_RUNTIME_DIR=/run/user/$(id -u)
fi

export STATUS_FILE="$XDG_RUNTIME_DIR/touchpad.status"

enable_touchpad() {
	printf "true" >"$STATUS_FILE"
	hyprctl keyword $HYPRLAND_VARIABLE "true" -r
	notify-send -a "Touchpad Toggle" "Touchpad Enabled"
}

disable_touchpad() {
	printf "false" >"$STATUS_FILE"
	hyprctl keyword $HYPRLAND_VARIABLE "false" -r
	notify-send -a "Touchpad Toggle" "Touchpad Disable"
}

if ! [ -f "$STATUS_FILE" ]; then
	enable_touchpad
else
	if [ $(cat "$STATUS_FILE") = "true" ]; then
		disable_touchpad
	elif [ $(cat "$STATUS_FILE") = "false" ]; then
		enable_touchpad
	fi
fi
