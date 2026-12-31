#!/usr/bin/env bash
# Junta en una carpeta la shell y lo que no está en el repositorio: la foto de
# perfil, los feeds, los recordatorios y los fondos de pantalla.
#   bash pack.sh [carpeta] [--sin-fondos]
set -euo pipefail
OUT=$HOME/crackshell-mudanza; WALLS=1
for arg; do case $arg in --sin-fondos) WALLS= ;; *) OUT=$arg ;; esac; done
HERE=$(cd "$(dirname "$0")" && pwd); CONFIG=$HERE/.config/quickshell/config/config.json
mkdir -p "$OUT"; cd "$HOME"

git -C "$HERE" bundle create -q "$OUT/dotfiles.bundle" --all
cp "$HERE/install.sh" "$OUT/"
git -C "$HERE" remote get-url origin > "$OUT/origen"

# La foto viaja con nombre fijo: allá su carpeta puede no existir.
photo=$(jq -r '.general.profilePicture // ""' "$CONFIG")
if [ -f "$photo" ]; then mkdir -p .local/share/crackshell; cp "$photo" ".local/share/crackshell/perfil.${photo##*.}"; fi

list=()
for path in .local/share/crackshell .local/state/quickshell/{feeds,reminders}.json; do
    [ ! -e "$path" ] || list+=("$path")
done
[ ${#list[@]} = 0 ] || tar --zstd -cf "$OUT/personal.tar.zst" "${list[@]}"
if [ -n "$WALLS" ] && [ -d Wallpapers ]; then tar -cf "$OUT/fondos.tar" Wallpapers; fi
du -ch "$OUT"/*
