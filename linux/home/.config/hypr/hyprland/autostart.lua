hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start hyprland-session.target")
	hl.exec_cmd("sleep 3 && /usr/bin/hyprmt -i eDP-1 -e HDMI-A-1 brightstay")
	hl.exec_cmd("ashell")
end)

hl.on("hyprland.shutdown", function()
	os.execute("systemctl --user stop hyprland-session.target")
end)
