#!/usr/bin/env bash

# Directory with the files — overridable via -d so the shell can pass its
# configured general.wallpaperDir instead of duplicating that path here.
DIR="$HOME/.config/shared-assets/wallpapers"

# Directory for state files
THIS_DIR=~/.local/share/scripts/bg_carousel
STATE_FILE=$THIS_DIR/.carousel_state

# Wallpaper state shared with Hyprland configs
WALLPAPER_STATE=~/.config/hypr/state/current_wallpaper.conf

CMD1=(matugen image)
CMD2=(hyprctl hyprpaper wallpaper)

# Default direction: forward
DIRECTION="forward"
# Explicit file, set via -w — when present, skips the carousel index math
# and applies this file directly (the case the InfoPanel wallpaper tab
# uses; -f/-b remain for the existing keybind-driven carousel).
EXPLICIT_FILE=""
# -n swaps the wallpaper without re-running matugen. Re-theming is the
# expensive half of this script (it rewrites every app's colors AND makes
# Hyprland reload its config, since one of matugen's outputs is a file
# Hyprland sources), so the auto-rotation only asks for it occasionally.
SKIP_COLORS=0

while getopts "fbnw:d:" opt; do
  case "$opt" in
    f) DIRECTION="forward" ;;
    b) DIRECTION="backward" ;;
    n) SKIP_COLORS=1 ;;
    w) EXPLICIT_FILE="$OPTARG" ;;
    d) DIR="$OPTARG" ;;
    *) echo "Usage: $0 [-f | -b] [-n] [-w <file>] [-d <dir>]"; exit 1 ;;
  esac
done

mkdir -p "$THIS_DIR"

# Get sorted list of files — still needed in explicit mode too, so we can
# locate the picked file's index and keep the carousel in sync for any
# later -f/-b call.
mapfile -t FILES < <(find "$DIR" -maxdepth 1 -type f \
    -iregex '.*\.\(png\|jpe?g\|webp\|bmp\)' | sort)

FILE_AMOUNT=${#FILES[@]}

# A picked file may live in a subfolder of a directory with none of its own.
if [ "$FILE_AMOUNT" -eq 0 ] && [ -z "$EXPLICIT_FILE" ]; then
    echo "No files found in $DIR"
    exit 1
fi

if [ -n "$EXPLICIT_FILE" ]; then
    FILE="$EXPLICIT_FILE"
    INDEX=0
    for i in "${!FILES[@]}"; do
        if [ "${FILES[$i]}" = "$FILE" ]; then
            INDEX=$i
            break
        fi
    done
else
    # Read previous index, default to 0
    if [ -f "$STATE_FILE" ]; then
        INDEX=$(<"$STATE_FILE")
    else
        INDEX=0
    fi

    # Ensure index is valid
    if [ "$INDEX" -ge "$FILE_AMOUNT" ] || [ "$INDEX" -lt 0 ]; then
        INDEX=0
    fi

    FILE="${FILES[$INDEX]}"
fi

# Apply wallpaper. An empty monitor field means "every output" — the names
# used to be hardcoded here, which silently left any other monitor (and the
# external one, once its port stopped being HDMI-A-1) without a wallpaper.
"${CMD2[@]}" ",$FILE"

if [ "$SKIP_COLORS" -eq 0 ]; then
    "${CMD1[@]}" "$FILE" --source-color-index 0
fi

# Update the shared wallpaper state
mkdir -p "$(dirname "$WALLPAPER_STATE")"
printf '$current_wallpaper = %s\n' "$FILE" > "$WALLPAPER_STATE"

# Update index for next time
[ "$FILE_AMOUNT" -gt 0 ] || exit 0
if [ "$DIRECTION" = "forward" ]; then
    NEXT_INDEX=$(( (INDEX + 1) % FILE_AMOUNT ))
else
    NEXT_INDEX=$(( (INDEX - 1 + FILE_AMOUNT) % FILE_AMOUNT ))
fi

echo "$NEXT_INDEX" > "$STATE_FILE"
