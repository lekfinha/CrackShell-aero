#!/bin/sh
# Flips the current workspace between the carousel (scrolling) and the
# mosaic (dwindle), and remembers it.
#
# Two halves on purpose: the dispatch makes it happen now, the state file
# makes it survive the config re-parse that matugen triggers on every
# wallpaper change — without the file the workspace falls back to the
# default within seconds.
set -eu

state="$HOME/.config/hypr/state/workspace_layouts"
mkdir -p "$(dirname "$state")"
touch "$state"

ws=$(hyprctl activeworkspace -j | jq -r '.id')
current=$(hyprctl activeworkspace -j | jq -r '.tiledLayout // "scrolling"')

if [ "$current" = "dwindle" ]; then
	next="scrolling"
else
	next="dwindle"
fi

hyprctl dispatch "function() hl.workspace_rule({ workspace = \"$ws\", layout = \"$next\" }) end" >/dev/null

# Rewrite the line for this workspace, keeping every other one.
tmp=$(mktemp)
grep -v "^$ws " "$state" > "$tmp" || true
printf '%s %s\n' "$ws" "$next" >> "$tmp"
sort -n "$tmp" > "$state"
rm -f "$tmp"

hyprctl notify 1 1500 0 "Espacio $ws: $([ "$next" = dwindle ] && echo mosaico || echo carrusel)" >/dev/null 2>&1 || true
