-- It comes with the art pack; without it, the system's own.
local aero = io.open(os.getenv("HOME") .. "/.local/share/icons/Windows7-Aero-Cursors/index.theme", "r")
if aero then
	aero:close()
	hl.env("XCURSOR_THEME", "Windows7-Aero-Cursors")
end
-- The only size the Windows 7 arrow comes in.
hl.env("XCURSOR_SIZE", "32")
hl.env("HYPRCURSOR_SIZE", "32")
hl.env("HYPRSHOT_DIR", os.getenv("HOME") .. "/Pictures/Screenshots")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
