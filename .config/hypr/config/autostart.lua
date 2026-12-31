local cfg = require("config.programs")

hl.on("hyprland.start", function()
	hl.exec_cmd("qs")
	hl.exec_cmd("nm-applet")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("wl-paste --watch cliphist store")
	-- Automounts removable drives and puts a mount/unmount menu in the bar's
	-- tray. Hyprland has no automounter of its own, and KDE's lives in kded,
	-- which isn't running outside a Plasma session.
	hl.exec_cmd("udiskie --tray --automount --notify")
	hl.exec_cmd("mpc add / && mpc play && mpc pause && sleep 1 && " .. cfg.bar)
	hl.exec_cmd("squeekboard")
	hl.exec_cmd("hyprsunset")
	-- GTK 3 asks gsettings for the cursor, not XCURSOR_THEME.
	hl.exec_cmd("[ -d ~/.local/share/icons/Windows7-Aero-Cursors ] && gsettings set org.gnome.desktop.interface cursor-theme Windows7-Aero-Cursors")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 32")
end)
