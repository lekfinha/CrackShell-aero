#!/bin/sh
# Un fondo al azar para el inicio de sesión. SDDM lo llama como root desde
# Xsetup, cada vez que va a mostrarse: sddm-random-bg.sh <carpeta de fondos>
pick=$(find "$1/" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) 2>/dev/null | shuf -n1)
[ -z "$pick" ] || cp "$pick" "${2:-/usr/share/sddm/themes/win7welcome}/current-bg.jpg"
