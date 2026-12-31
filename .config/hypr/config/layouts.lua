-- Per-workspace layouts: carousel or mosaic, one or the other, per desktop.
--
-- The default for everything is general.workspaceLayout in the shell's own
-- config.json (Preferences writes it): "scrolling", the carousel, or
-- "dwindle", the mosaic. A workspace listed in the state file below gets the
-- layout named there instead.
--
-- Why a file and not just a dispatch: matugen re-themes on every wallpaper
-- change and one of its outputs is a file Hyprland sources, so the config
-- is re-parsed every few seconds. A rule applied only at runtime is gone
-- at the next re-parse — this is what survives it, because it is read
-- during the parse.
--
-- Written by ~/.local/share/scripts/hypr/toggle-layout.sh, one
-- "<workspace> <layout>" per line.
local home = os.getenv("HOME")
local shell = io.open(home .. "/.config/quickshell/config/config.json", "r")
if shell then
	local default = shell:read("a"):match('"workspaceLayout"%s*:%s*"(%a+)"')
	shell:close()
	if default == "scrolling" or default == "dwindle" then
		hl.config({ general = { layout = default } })
	end
end

local path = home .. "/.config/hypr/state/workspace_layouts"
local file = io.open(path, "r")

if file then
	for line in file:lines() do
		local workspace, layout = line:match("^(%S+)%s+(%S+)$")
		if workspace and layout then
			hl.workspace_rule({ workspace = workspace, layout = layout })
		end
	end
	file:close()
end
