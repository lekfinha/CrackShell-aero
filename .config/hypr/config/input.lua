local cfg = require("config.programs")

-- Toggle touch screen
local touchable = true
local function toggle_touchscreen()
	return function()
		touchable = not touchable
		hl.config({
			input = {
				touchdevice = {
					enabled = touchable,
				},
			},
		})

		hl.device({
			name = "synps/2-synaptics-touchpad",
			enabled = touchable,
		})
	end
end

hl.bind("SHIFT + F4", toggle_touchscreen())

-- Zoom bindings
local zoom = 1.0
local MIN_ZOOM = 1.0
local MAX_ZOOM = 5.0
local STEP = 0.2

local function set_zoom(delta)
	return function()
		zoom = math.max(MIN_ZOOM, math.min(MAX_ZOOM, zoom + delta))
		hl.config({
			cursor = {
				zoom_factor = zoom,
			},
		})
	end
end

hl.bind(cfg.mainMod .. " + PLUS", set_zoom(STEP), {
	repeating = true,
})
hl.bind(cfg.mainMod .. " + MINUS", set_zoom(-STEP), {
	repeating = true,
})

-- The keyboard: what install.sh asked for, or else the system's own.
local function first_match(path, pattern)
	local file = io.open(path, "r")
	if not file then
		return nil
	end
	local found = file:read("a"):match(pattern)
	file:close()
	return found
end
local keyboard = first_match(os.getenv("HOME") .. "/.config/hypr/state/keyboard", "[%w_,-]+")
	or first_match("/etc/vconsole.conf", 'XKBLAYOUT="?([%w_,-]+)')
	or "latam"

-- General input settings
hl.config({
	cursor = {
		no_warps = true,
	},

	input = {
		kb_layout = keyboard,
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",

		repeat_delay = 250,
		repeat_rate = 40,

		follow_mouse = 0,
		sensitivity = 0.2,

		touchpad = {
			natural_scroll = true,
			scroll_factor = 0.45,
		},

		touchdevice = {
			enabled = true,
		},
	},
})

hl.device({
	name = "logitech-wireless-mouse-1",
	sensitivity = -0.1,
})

-- Touchpad Gestures
hl.gesture({
	fingers = 3,
	direction = "vertical",
	action = "workspace",
})

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "scroll_move",
})

-- The drawing tablet's mapping, written by the shell's tablet window. dofile
-- for the same reason as in monitors.lua: it has to be re-read every time.
local tablet = os.getenv("HOME") .. "/.config/hypr/config/tablet-generated.lua"
local handle = io.open(tablet, "r")
if handle then
	handle:close()
	dofile(tablet)
end
