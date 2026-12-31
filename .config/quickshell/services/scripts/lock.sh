#!/bin/sh
# Locks the screen: hyprlock, with the profile picture set in the frame picked
# in Preferences. The picture is only made again when one of the two changed.
pidof hyprlock >/dev/null && exit 0

shell=$(cd "$(dirname "$0")/../.." && pwd)
frames="$shell/assets/icons/frames"
out="$HOME/.cache/crackshell/lock-avatar.png"

make() {
	photo=$(jq -r '.general.profilePicture // "~/.config/shared-assets/pfps/default.png"' "$shell/config/config.json")
	frame=$(jq -r '.general.profileFrame // "none"' "$shell/config/config.json")
	[ "$frame" = none ] || [ -f "$frames/$frame.png" ] || frame=crackshell
	case $photo in "~"*) photo="$HOME${photo#\~}" ;; esac
	key="$photo|$frame|$(stat -c %Y "$photo")"
	[ -f "$out" ] && [ "$(cat "$out.key" 2>/dev/null)" = "$key" ] && return
	mkdir -p "${out%/*}"
	if [ -f "$frames/$frame.png" ]; then
		box=$(jq -r --arg f "$frame" '.frames[$f] | "\(.w) \(.h) \(.x) \(.y)"' "$frames/frames.json")
		set -- $box
		# Twice the frame's own 190 px, so it isn't scaled up on screen.
		magick -size 380x380 xc:none \
			\( "$photo" -auto-orient -resize "$(($1 * 2))x$(($2 * 2))^" -gravity center -extent "$(($1 * 2))x$(($2 * 2))" \) \
			-gravity northwest -geometry "+$(($3 * 2))+$(($4 * 2))" -composite \
			\( "$frames/$frame.png" -resize 380x380 \) -geometry +0+0 -composite "$out"
	else
		magick "$photo" -auto-orient -resize 380x380^ -gravity center -extent 380x380 "$out"
	fi && printf %s "$key" >"$out.key"
}

# Whatever goes wrong with the picture, the lock comes first.
make 2>/dev/null
exec hyprlock
