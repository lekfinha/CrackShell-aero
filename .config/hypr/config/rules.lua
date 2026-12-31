-- Special workspace rules
hl.window_rule({
	name = "scratchpad-aspect",
	match = {
		workspace = "special:scratchpad",
	},
	maximize = false,
	fullscreen = false,
	float = true,
	size = { 400, 400 },
	move = {
		"(monitor_w - 400 - 10)",
		"(monitor_h - 400 - 10)",
	},
	content = "photo",
	render_unfocused = true,
})

-- Allow RetroArch to render while unfocused
hl.window_rule({
	name = "retroarch-render-unfocused",
	match = { class = "com.libretro.RetroArch" },
	render_unfocused = true,
})

-- Ignore maximize requests from all apps
hl.window_rule({
	name = "suppress-maximize-events",
	match = { class = ".*" },
	suppress_event = "maximize",
})

-- Fix some dragging issues with XWayland
hl.window_rule({
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},
	no_focus = true,
})

-- Frosted glass for the shell's own surfaces. The translucency is painted in
-- QML, but the blur behind it is the compositor's job — without this rule the
-- bar is just a semi-transparent rectangle over the wallpaper, with none of
-- the Aero depth.
--
-- ignore_alpha keeps fully transparent regions (the gaps around the bar, the
-- empty area of a popup's shadow) from being blurred as if they were glass.
hl.layer_rule({
	name = "blur-quickshell",
	match = { namespace = "^quickshell(-private)?$" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.1,
})

-- Notifications, while the screen is being shared: painted black for whoever
-- is watching. The shell sets this the moment sharing starts and leaves the
-- file for the next time these rules are read (services/Sharing.qml).
local sharing = io.open((os.getenv("XDG_RUNTIME_DIR") or "") .. "/crackshell-sharing", "r")
if sharing then
	sharing:close()
end
hl.layer_rule({
	name = "private-when-sharing",
	match = { namespace = "^quickshell-private$" },
	no_screen_share = sharing ~= nil,
})

-- The shell's own windows (task manager, power options...): a dialog floats
-- in the middle, it doesn't take a column. Their frame is translucent, so
-- decoration.blur (appearance.lua) is what frosts it.
hl.window_rule({
	name = "shell-windows",
	match = { class = "^org\\.quickshell$" },
	float = true,
	center = true,
})

-- The MilkDrop visualiser for the shell's media tab. It lives on a hidden
-- workspace and is never meant to be looked at directly — the shell
-- captures it with ScreencopyView and paints it behind the player.
--
-- render_unfocused is the whole trick: without it a window nobody is
-- looking at stops producing frames, and the capture freezes on whatever
-- it last drew.
--
-- "silent" is the other half: assigning a window to a special workspace
-- otherwise pulls that workspace into view, so launching the engine threw
-- 960x540 of blobs over whatever was on screen. no_initial_focus alone
-- doesn't stop that — it only keeps the keyboard where it was.
hl.window_rule({
	name = "milkdrop-visualiser",
	match = { class = "lactea" },
	workspace = "special:visualiser silent",
	render_unfocused = true,
	no_initial_focus = true,
	float = true,
	-- No size here on purpose: the shell starts the engine at the
	-- monitor's aspect (960 wide, height to match), and a rule forcing
	-- 960x540 would stretch its window back to 16:9 — which is exactly
	-- what put pillarboxes on the full-screen view on this ultrawide.
})
