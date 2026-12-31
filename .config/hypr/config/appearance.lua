local colors = require("colors")

-- Matugen's "0xffRRGGBB" as a pane of glass: same colour, see-through.
local function glass(color, alpha)
	return "rgba(" .. color:sub(-6) .. alpha .. ")"
end

-- Appearance
hl.config({
	general = {
		gaps_in = 2,
		gaps_out = 4,
		border_size = 3,

		col = {
			-- An Aero frame, kept thin: the wallpaper's colour, see-through,
			-- with one streak of light across it.
			active_border = {
				colors = { glass(colors.primary, "c0"), "rgba(ffffffa0)", glass(colors.primary, "70"), glass(colors.primary, "c0") },
				angle = 70,
			},
			inactive_border = { colors = { glass(colors.primary, "50"), "rgba(ffffff38)", glass(colors.primary, "40") }, angle = 70 },
		},

		resize_on_border = false,
		allow_tearing = false,
		layout = "scrolling",
	},

	decoration = {
		rounding = 10,
		rounding_power = 2,

		active_opacity = 1.0,

		shadow = {
			enabled = false,
		},

		-- Passes, not size, is what turns a faint smear into frosted glass —
		-- one pass barely reads as blur behind a translucent panel, and the
		-- reference Aero setups run three. new_optimizations keeps that
		-- affordable by caching the blurred backdrop between frames.
		blur = {
			enabled = true,
			size = 4,
			passes = 3,
			new_optimizations = true,
			vibrancy = 0.1696,
		},
	},

	animations = {
		enabled = true,
	},
	scrolling = {
		explicit_column_widths = "0.9, 1",
		column_width = 0.9,
		focus_fit_method = 0,
	},
	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		-- For the MilkDrop visualiser: it lives on a hidden workspace with
		-- render_unfocused, and this is the rate those windows are drawn at.
		-- The default is 15, which is what the capture in the media tab was
		-- showing — the engine was fine, nobody was asking it for frames.
		-- The cost is real: this is a 960x540 window rendering all the time.
		render_unfocused_fps = 60,
	},
	debug = {
		vfr = true,
	},
})

-- Bezier curves
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

-- Animations
hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "easeInOutCubic", style = "slide" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 2, bezier = "easeInOutCubic", style = "slidevert" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 2.4, bezier = "easeInOutCubic", style = "slidevert" })
