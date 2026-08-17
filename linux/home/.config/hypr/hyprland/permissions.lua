hl.config({
	ecosystem = {
		no_donation_nag = true,
		enforce_permissions = true,
	},
})

hl.permission("/usr/(bin|local/bin)/wayshot", "screencopy", "allow")
hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
