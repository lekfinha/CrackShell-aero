-- Hand-written defaults. These are the fallback for an output that the
-- display manager has never been used on.
hl.monitor({ output = "eDP-1", mode = "highres", position = "0x0", scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "highres", position = "auto", scale = 1 })

-- Layout chosen in the shell's display manager (SHIFT+F8), loaded LAST so it
-- overrides the defaults above. Without this, every config reload — and
-- matugen triggers one on each wallpaper change — would undo whatever was
-- picked there.
--
-- dofile, not require: require caches the module, and this file has to be
-- re-read on every reload, which is exactly when it matters.
local generated = os.getenv("HOME") .. "/.config/hypr/config/monitors-generated.lua"
local handle = io.open(generated, "r")
if handle then
    handle:close()
    dofile(generated)
end
