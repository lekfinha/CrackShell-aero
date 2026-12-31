#!/usr/bin/env bash
# Instala CrackShell Aero sobre Hyprland.
#   bash install.sh          pregunta si el escritorio completo o sólo la shell
#   bash install.sh completo la shell y la configuración de Hyprland, terminal, etc.
#   bash install.sh shell    sólo la shell: tu Hyprland y tus programas quedan como están
#   bash install.sh actualizar   baja lo nuevo (y sube lo tuyo, si el repositorio es tuyo)
#   bash install.sh arte     vuelve a buscar el arte original en sus sitios
#   bash install.sh milkdrop el motor, los presets y las texturas de las visualizaciones
#   bash install.sh iconos   el tema de iconos de Windows 7, para Dolphin y los programas
#   bash install.sh grub     sólo los temas de GRUB
#   bash install.sh sddm     sólo el inicio de sesión: tema, foto y fondo al azar
# Con -y no pregunta. El paquete de arte (crackshell-aero-pack.tar.zst) se toma
# solo si está junto a esta carpeta, dentro de ella o en Descargas; o PACK=ruta.
# Se puede repetir. Lo que ya hubiera en su lugar se guarda, no se borra.
set -Eeuo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
# Desde un clon, se instala ese mismo; desde la mudanza, en ~/dotfiles.
[ ! -d "$HERE/.config/quickshell" ] || DOTS=$HERE
DOTS=${DOTS:-$HOME/dotfiles}
# El público: de ahí se baja, y nunca se sube nada automáticamente.
PUBLIC=lekfinha/crackshell-aero
UPSTREAM=https://github.com/CaldeCrack/CrackShell.git
SAVED=$HOME/crackshell-respaldo-$(date +%Y%m%d-%H%M%S)
YES=; ONLY=; MODE=
KEPT=~/.local/state/quickshell/instalacion
for arg; do case $arg in -y) YES=1 ;; completo | shell) MODE=$arg ;; grub | sddm | actualizar | arte | milkdrop | iconos | _bajado) ONLY=$arg ;; *) sed -n '2,15p' "$0"; exit 1 ;; esac; done

say()  { printf '\n\e[1;36m== %s\e[0m\n' "$*"; }
warn() { printf '\e[1;33m!! %s\e[0m\n' "$*"; }
trap 'warn "Se detuvo en la línea $LINENO: $BASH_COMMAND. Se puede volver a correr."' ERR
ask()  { # ask <pregunta> <por defecto>
    local answer=
    [ -n "$YES" ] || read -erp "$1 [$2]: " answer </dev/tty
    printf '%s' "${answer:-$2}"
}
yes()  { [[ $(ask "$1 (s/n)" s) == [sSyY]* ]]; }
# Lo que es a gusto se pregunta una vez; actualizar respeta la respuesta.
once() { # once <nombre> <pregunta>
    local kept=~/.local/state/quickshell/quiero-$1
    if [ -n "$ONLY" ] && [ "$ONLY" != _bajado ]; then echo s > "$kept"; fi  # lo pidió por su nombre
    if [ ! -s "$kept" ]; then
        mkdir -p "$(dirname "$kept")"
        if yes "$2"; then echo s > "$kept"; else echo n > "$kept"; fi
    fi
    [ "$(cat "$kept")" = s ]
}

[ "$(id -u)" != 0 ] || { warn "Córrelo como tu usuario, no como root: pide sudo cuando hace falta."; exit 1; }

PACKAGES=(
    # la shell y Hyprland
    hyprland quickshell matugen hyprlock hyprpaper hyprsunset hyprpicker hyprshot
    xdg-desktop-portal-hyprland qt6-5compat qt6-multimedia qt6-svg qt6-wayland
    # lo que llaman sus paneles
    networkmanager bluez bluez-utils upower brightnessctl playerctl
    pipewire pipewire-pulse wireplumber cava cliphist wl-clipboard libqalculate jq curl
    grim slurp wf-recorder ffmpeg tesseract tesseract-data-eng tesseract-data-spa imagemagick
    qrencode zbar zenity libnotify xdg-utils libwacom python python-pillow uv
    # iconos, sonidos y fuentes
    oxygen-icons oxygen-sounds noto-fonts noto-fonts-emoji ttf-jetbrains-mono-nerd
    # este instalador
    git stow zstd
)
# Sólo para el escritorio completo.
DESKTOP=(
    uwsm xdg-desktop-portal-gtk xdg-desktop-portal-kde polkit-kde-agent qt6ct network-manager-applet udiskie
    ocean-sound-theme sound-theme-freedesktop breeze breeze-icons adw-gtk-theme dolphin kitty kconfig
)

choose_mode() {
    [ -z "$MODE" ] || return 0
    MODE=$(cat "$KEPT" 2>/dev/null || true)
    [ -z "$MODE" ] || { echo "Como la vez anterior: $MODE."; return 0; }
    cat <<'TXT'

  completo  la shell y la configuración de Hyprland, kitty, zsh, nvim, colores de GTK y Qt…
  shell     sólo la shell: tu Hyprland y tus programas quedan como están
TXT
    while [[ $MODE != completo && $MODE != shell ]]; do MODE=$(ask "¿Qué instalo?" completo); done
}

packages() {
    say "Paquetes"
    if command -v pacman >/dev/null; then
        [ "$MODE" = shell ] || PACKAGES+=("${DESKTOP[@]}")
        sudo pacman -Syu --needed "${PACKAGES[@]}"
    else
        # En otra distribución cada paquete se llama distinto: digo qué falta,
        # no adivino cómo se instala.
        requirements
    fi
}

requirements() {
    local program module missing=() optional=()
    for program in hyprctl qs matugen hyprpaper git python3 jq zstd curl; do
        command -v "$program" >/dev/null || missing+=("$program")
    done
    [ "$MODE" = shell ] || command -v stow >/dev/null || missing+=(stow)
    for program in hyprlock hyprsunset hyprpicker hyprshot nmcli bluetoothctl upower brightnessctl playerctl wpctl cava \
        cliphist wl-copy qalc grim slurp wf-recorder ffmpeg tesseract magick qrencode zbarimg zenity notify-send uv; do
        command -v "$program" >/dev/null || optional+=("$program")
    done
    for module in Qt5Compat/GraphicalEffects QtMultimedia; do
        compgen -G "/usr/lib*/qt6/qml/$module" >/dev/null || compgen -G "/usr/lib/*/qt6/qml/$module" >/dev/null || optional+=("módulo de Qt 6 $module")
    done
    [ -d /usr/share/icons/oxygen/base ] || optional+=("iconos Oxygen")
    [ -d /usr/share/sounds/oxygen ] || optional+=("sonidos Oxygen")
    python3 -c 'import PIL' 2>/dev/null || optional+=("Pillow para Python")
    echo "Esto no es Arch, así que los paquetes los instalas tú. Sólo está probado en Arch."
    [ ${#optional[@]} -eq 0 ] || { warn "No encontré esto; sin ello alguna parte no va a funcionar:"; printf '   %s\n' "${optional[@]}"; }
    if [ ${#missing[@]} -gt 0 ]; then
        warn "Esto es imprescindible y falta: ${missing[*]}. Instálalo y vuelve a correrme."
        exit 1
    fi
}

repo() {
    say "Dotfiles en $DOTS"
    if [ -d "$DOTS/.config/quickshell" ]; then
        echo "Ya estaban."
    elif [ -e "$DOTS" ]; then
        warn "$DOTS existe y es otra cosa. Muévelo, o elige otro lugar: DOTS=~/otro bash install.sh"
        exit 1
    else
        git clone -q -o upstream -b main "$HERE/dotfiles.bundle" "$DOTS"
        git -C "$DOTS" remote set-url upstream "$UPSTREAM"
        # Es el proyecto original: de ahí se baja, no se sube.
        git -C "$DOTS" remote set-url --push upstream no-se-sube-aqui
        if [ -s "$HERE/origen" ]; then  # lo anota pack.sh
            git -C "$DOTS" remote add origin "$(cat "$HERE/origen")"
            git -C "$DOTS" config branch.main.remote origin
        fi
    fi
}

# El arte de terceros, que viaja aparte: ver pack.txt. Trae las mismas rutas
# del repositorio, así que basta con ponerlo encima.
pack() {
    say "Paquete de arte"
    local mark=extras/iconos-win7.tar.zst dir file=${PACK:-} name=crackshell-aero-pack.tar.zst
    if git -C "$DOTS" ls-files --error-unmatch "$mark" &>/dev/null; then
        echo "Este repositorio ya lo trae."
        return
    fi
    if [ -z "$file" ]; then
        for dir in "$HERE" "$HERE/.." "$DOTS" "$DOTS/.." "$(xdg-user-dir DOWNLOAD 2>/dev/null || true)" ~/Downloads ~/Descargas; do
            [ ! -f "$dir/$name" ] || { file=$dir/$name; break; }
        done
    fi
    if [ -z "$file" ]; then
        [ ! -f "$DOTS/$mark" ] || { echo "Ya estaba puesto."; return; }
        fetch_art
        return
    fi
    # Sólo las rutas de pack.txt: con otra cosa, no es este paquete.
    if zstd -dcq --long=27 "$file" | tar -tf - | grep -v '/$' | grep -vE "^($(paste -sd'|' "$DOTS/pack.txt" | sed 's/\./\\./g'))(/|$)" | grep -q .; then
        warn "$file trae archivos que no son arte de la shell. No lo uso."
        exit 1
    fi
    zstd -dcq --long=27 "$file" | tar -C "$DOTS" -xf -
    python3 "$DOTS/assets.py" partes
    echo "Puesto desde $file"
}

# Sin el paquete: lo que se puede bajar de los sitios originales, comprobando
# que cada archivo sea el de siempre. Lo que falte queda con su versión libre.
fetch_art() {
    local heavy=(--sin-grub)
    [ ! -f /boot/grub/grub.cfg ] || [ "$MODE" = shell ] || heavy=()
    echo "El arte de Windows 7 y de los reproductores clásicos es de sus autores y no viene aquí."
    if once arte "¿Bajarlo ahora de los sitios originales (archive.org, win7gadgets, GitHub, KDE Store)? Sin él, la shell usa iconos y sonidos libres."; then
        python3 "$DOTS/assets.py" "${heavy[@]}" || warn "No se pudo bajar; la shell funciona igual. Se puede repetir después."
    fi
}

milkdrop() {
    say "Visualizaciones de MilkDrop"
    once milkdrop "¿Poner MilkDrop? Son el motor lactea, de AUR, y 14.500 presets de projectM (18 MB)." || return 0
    python3 "$DOTS/assets.py" milkdrop || warn "No se pudieron bajar los presets. Se puede repetir con: install.sh milkdrop"
    if command -v lactea >/dev/null; then
        echo "  lactea: ya estaba"
    elif [ -n "${SIN_PAQUETES:-}" ]; then
        :
    elif ! command -v pacman >/dev/null; then
        warn "Falta el motor: baja lactea de https://github.com/M0Rf30/lactea/releases y déjalo en tu PATH."
    else
        local helper dir
        helper=$(command -v paru || command -v yay || true)
        if [ -n "$helper" ]; then
            "$helper" -S --needed lactea-bin || warn "Sin MilkDrop: no se pudo instalar lactea-bin."
        else  # lo mismo a mano, sin instalar un ayudante de AUR
            dir=$(mktemp -d)
            { sudo pacman -S --needed base-devel && git clone -q https://aur.archlinux.org/lactea-bin.git "$dir" && (cd "$dir" && makepkg -si); } \
                || warn "Sin MilkDrop: no se pudo instalar lactea-bin desde AUR."
            rm -rf "$dir"
        fi
    fi
}

app_icons() {
    say "Iconos de Windows 7 para los programas"
    once iconos "¿Bajar el tema de iconos de Windows 7 para Dolphin y los demás programas? Son 190 MB, y 520 ya puesto." || return 0
    python3 "$DOTS/assets.py" iconos || warn "No se pudo bajar. Se puede repetir con: install.sh iconos"
}

# Dos archivos llevan escrita la carpeta personal (ver .gitattributes): aquí
# la de este equipo, y en el repositorio ninguna.
home_paths() {
    git -C "$DOTS" config filter.carpeta.clean "sed 's#$HOME/#/home/USUARIO/#g'"
    git -C "$DOTS" config filter.carpeta.smudge "sed 's#/home/USUARIO/#$HOME/#g'"
    local -a files=(.config/matugen/templates/qt-aero.qss .config/qt6ct/qt6ct.conf)
    (cd "$DOTS"; sed -i "s#/home/USUARIO/#$HOME/#g" "${files[@]}"
        git add "${files[@]}")  # o los da por cambiados, por el tamaño
}

# Aparta lo que estorbe a un enlace. Si es una carpeta enlazada a otra parte
# se aparta el enlace, no lo que hay dentro.
set_aside() {
    local path=$HOME part
    local -a parts
    IFS=/ read -ra parts <<<"$1"
    for part in "${parts[@]}"; do
        path+=/$part
        if [ -L "$path" ]; then
            [[ $(readlink -f "$path") == "$(readlink -f "$DOTS")"/* ]] || break
            # Un enlace nuestro con la ruta completa: stow no lo reconoce como
            # suyo y se detiene. Con la relativa, sí.
            [[ $(readlink "$path") != /* ]] || ln -sfnr "$DOTS/${path#"$HOME"/}" "$path"
            return 0
        fi
        [ -e "$path" ] || return 0
        [ -d "$path" ] || break
    done
    [ -L "$path" ] || [ ! -d "$path" ] || return 0
    mkdir -p "$SAVED/$(dirname "${path#"$HOME"/}")"
    mv "$path" "$SAVED/${path#"$HOME"/}"
    # El enlace, ya: hay programas (kitty) que al no ver su archivo crean otro.
    [ "$path" != "$HOME/$1" ] || ln -sr "$DOTS/$1" "$path"
}

# Sólo la shell: sus carpetas, y a matugen se le agrega su plantilla.
shell_links() {
    say "Enlaces"
    local dir matugen=~/.config/matugen/config.toml
    for dir in .config/quickshell .config/shared-assets .local/share/scripts/bg_carousel .local/share/icons/CrackShell-Aero .local/share/icons/Windows7-Aero-Cursors; do
        [ -d "$DOTS/$dir" ] || continue
        [ "$(readlink -f "$HOME/$dir")" != "$(readlink -f "$DOTS/$dir")" ] || continue
        if [ -e "$HOME/$dir" ] || [ -L "$HOME/$dir" ]; then
            mkdir -p "$SAVED/$(dirname "$dir")"
            mv "$HOME/$dir" "$SAVED/$dir"
        fi
        mkdir -p "$(dirname "$HOME/$dir")"
        ln -sr "$DOTS/$dir" "$HOME/$dir"
    done
    mkdir -p ~/.config/{hypr/state,matugen} ~/.local/state/quickshell ~/.cache/matugen
    [ -s "$matugen" ] || echo '[config]' > "$matugen"
    grep -q '^\[templates\.quickshell\]' "$matugen" || cat >> "$matugen" <<TOML

# CrackShell Aero
[templates.quickshell]
input_path = '$DOTS/.config/matugen/templates/quickshell.json'
output_path = '~/.local/state/quickshell/generated/colors.json'
TOML
    [ ! -d "$SAVED" ] || echo "Lo que había quedó en $SAVED"
}

links() {
    say "Enlaces"
    local file
    while IFS= read -r -d '' file; do set_aside "$file"; done \
        < <(git -C "$DOTS" ls-files -z .config .local ':!.config/zen')
    mkdir -p ~/.config/hypr/state ~/.local/share/{icons,scripts,fonts} ~/.local/state/quickshell ~/.cache/matugen
    # Los de zsh no: allá mandan los de allá.
    stow -d "$DOTS" -t "$HOME" --ignore='\.z(shrc|shenv|profile)' --ignore='\.p10k\.zsh' .
    [ ! -d "$SAVED" ] || echo "Lo que había quedó en $SAVED"
}

extras() {
    say "Iconos, visualizaciones y fuentes"
    local file now seen=~/.local/state/quickshell/extras
    [ ! -d "$DOTS/extras" ] || now=$(cat "$DOTS"/extras/*.tar.zst | sha1sum)
    if [ ! -d "$DOTS/extras" ]; then
        milkdrop
        app_icons
    elif [ "$(cat "$seen" 2>/dev/null)" = "$now" ]; then
        echo "Al día."
    else
        # Sin pisar lo que ya exista: puede ser más nuevo.
        for file in "$DOTS"/extras/*.tar.zst; do
            [[ $file == *.pkg.tar.zst ]] || zstd -dcq --long=27 "$file" | tar -C "$HOME" --skip-old-files -xf -
        done
        fc-cache -f
        echo "$now" > "$seen"
    fi
    if [ -d "$DOTS/extras" ] && [ -z "${SIN_PAQUETES:-}" ] && command -v pacman >/dev/null && ! pacman -Q lactea-bin &>/dev/null; then
        sudo pacman -U --needed "$DOTS"/extras/lactea-bin-*.pkg.tar.zst || warn "Sin MilkDrop: no se pudo instalar lactea-bin. También está en AUR."
    fi
    # Lo personal sólo viene en la carpeta de pack.sh.
    [ ! -f "$HERE/personal.tar.zst" ] || tar -C "$HOME" --skip-old-files -xf "$HERE/personal.tar.zst"
    if [ -f "$HERE/fondos.tar" ] && yes "¿Copiar los fondos de pantalla?"; then
        tar -C "$HOME" --skip-old-files -xf "$HERE/fondos.tar"
    fi
}

settings() {
    say "Preferencias"
    local walls photo fixed=
    # Lo que ya esté elegido en este equipo es la respuesta por defecto.
    local current=$DOTS/.config/quickshell/config/config.json shared=$HOME/.config/shared-assets
    if [ -f "$current" ]; then
        walls=$(jq -r '.general.wallpaperDir // ""' "$current")
        photo=$(jq -r '.general.profilePicture // ""' "$current")
        [ "$(jq -r '.wallpaper.slideshow' "$current")" != false ] || walls=$(sed -n 's/^\$current_wallpaper = //p' ~/.config/hypr/state/current_wallpaper.conf 2>/dev/null || true)
    fi
    [ -n "${walls:-}" ] || walls=$([ -d ~/Wallpapers ] && echo ~/Wallpapers || echo "$shared/wallpapers/lago-del-toro.jpg")
    [ -n "${photo:-}" ] || photo=$(ls -d ~/.local/share/crackshell/perfil.* 2>/dev/null | head -1 || true)
    walls=$(ask "Fondo: una imagen que quede fija, o una carpeta para la presentación" "$walls")
    photo=$(ask "Foto de perfil" "${photo:-$shared/pfps/default.png}")
    walls=${walls/#\~/$HOME}; photo=${photo/#\~/$HOME}
    if [ -f "$walls" ]; then fixed=$(readlink -f "$walls"); walls=$(dirname "$fixed"); fi
    [ -d "$walls" ] || { warn "$walls no existe; uso el de la shell."; walls=$shared/wallpapers; fixed=$(readlink -f "$walls/lago-del-toro.jpg"); }
    [ -f "$photo" ] || photo=$shared/pfps/default.png
    if [ "$MODE" != shell ]; then
        local keys kept_keys=~/.config/hypr/state/keyboard
        keys=$(cat "$kept_keys" 2>/dev/null || sed -n 's/^XKBLAYOUT="\?\([^"]*\)"\?$/\1/p' /etc/vconsole.conf 2>/dev/null || true)
        keys=$(ask "Teclado (us, es, latam, de, fr…)" "${keys:-us}")
        [[ $keys =~ ^[a-z_,]+$ ]] || { warn "«$keys» no parece un teclado; dejo us."; keys=us; }
        mkdir -p "$(dirname "$kept_keys")"
        echo "$keys" > "$kept_keys"
    fi

    # Las preferencias son de cada equipo; de aquí en adelante, las de éste.
    local config=$DOTS/.config/quickshell/config
    local new=
    [ -f "$config/config.json" ] || { new=1; cp "$config/config.default.json" "$config/config.json"; }
    python3 -I - "$config/config.json" "$walls" "$photo" "$fixed" "$new" "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" <<'PY'
import datetime, json, sys
path, walls, photo, fixed, new, lang = sys.argv[1:]
config = json.load(open(path, encoding="utf8"))
config.setdefault("general", {}).update(wallpaperDir=walls, profilePicture=photo)
config.setdefault("wallpaper", {})["slideshow"] = not fixed
if new:
    spanish = lang.startswith("es")
    config["general"]["language"] = "es" if spanish else "en"
    config["countdown"] = {"label": "Año nuevo" if spanish else "New year", "target": f"{datetime.date.today().year + 1}-01-01"}
json.dump(config, open(path, "w", encoding="utf8"), indent=4, ensure_ascii=False)
PY

    # Los colores salen de un fondo, y Hyprland no parte sin ellos.
    local first
    first=$fixed
    [ -n "$first" ] || first=$(find -L "$walls" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort | sed -n 1p)
    [ -n "$first" ] || first=$shared/wallpapers/lago-del-toro.jpg
    printf '$current_wallpaper = %s\n' "$first" > ~/.config/hypr/state/current_wallpaper.conf
    # Se queja de cada programa que no esté; sólo importa si no hay colores.
    local log=~/.cache/matugen/install.log
    matugen image "$first" --source-color-index 0 -q &>"$log" || true
    [ -s ~/.local/state/quickshell/generated/colors.json ] || { cat "$log"; warn "matugen no generó los colores de la shell."; exit 1; }
    [ "$MODE" != shell ] || return 0
    [ -s ~/.config/hypr/colors.lua ] || { cat "$log"; warn "matugen no generó los colores; Hyprland no va a partir sin ellos."; exit 1; }

    local v
    for v in 3 4; do
        mkdir -p ~/.config/gtk-$v.0
        grep -qs "colors.css" ~/.config/gtk-$v.0/gtk.css || printf "@import 'colors.css';\n" >> ~/.config/gtk-$v.0/gtk.css
    done
}

grub() {
    say "GRUB"
    local from=$DOTS/grub now
    [ -d "$from" ] || from=$HERE
    [ -d "$from/themes" ] || { echo "Los temas vienen con el arte (install.sh arte); lo dejo como está."; return; }
    if ! command -v grub-mkconfig >/dev/null || [ ! -f /boot/grub/grub.cfg ]; then
        echo "Este equipo no arranca con GRUB (o su configuración no está en /boot/grub): lo dejo como está."
        return
    fi
    yes "¿Instalar los temas de GRUB y que cambien en cada arranque?" || return 0
    now=$(date +%Y%m%d-%H%M%S)
    sudo cp /etc/default/grub "/etc/default/grub.$now"
    sudo cp /boot/grub/grub.cfg "/boot/grub/grub.cfg.$now"
    sudo mkdir -p /boot/grub/themes
    sudo cp -r --no-preserve=mode,ownership "$from"/themes/. /boot/grub/themes/
    sudo install -m755 "$from/grub-theme-rotate" /usr/local/bin/
    sudo install -m755 "$from/99_cybergrub_title" /etc/grub.d/
    sudo install -m644 "$from/grub-theme-rotate.service" /etc/systemd/system/
    # En modo texto GRUB no dibuja ningún tema.
    sudo sed -i -E 's/^(GRUB_TERMINAL(_OUTPUT)?=.*console.*)/#\1/' /etc/default/grub
    grep -q '^GRUB_GFXMODE=' /etc/default/grub || echo 'GRUB_GFXMODE=auto' | sudo tee -a /etc/default/grub >/dev/null
    if sudo /usr/local/bin/grub-theme-rotate; then
        sudo systemctl enable grub-theme-rotate.service
    else
        sudo cp "/etc/default/grub.$now" /etc/default/grub
        sudo cp "/boot/grub/grub.cfg.$now" /boot/grub/grub.cfg
        warn "GRUB no aceptó el cambio: lo dejé como estaba."
    fi
}

login() {
    say "Inicio de sesión"
    if ! command -v sddm >/dev/null; then
        echo "Este equipo no usa SDDM: lo dejo como está."
        return
    fi
    [ -f "$DOTS/sddm/win7welcome/Main.qml" ] || { echo "El tema viene con el arte (install.sh arte); lo dejo como está."; return; }
    yes "¿Poner el inicio de sesión de Windows 7, con tu foto y un fondo distinto cada vez?" || return 0
    local theme=/usr/share/sddm/themes/win7welcome setup=/usr/share/sddm/scripts/Xsetup
    local shell=$DOTS/.config/quickshell run=/usr/local/bin/sddm-random-bg.sh walls picture file
    walls=$(python3 -I -c 'import json, os, sys; print(os.path.expanduser(json.load(open(sys.argv[1]))["general"]["wallpaperDir"]))' "$shell/config/config.json")
    # El tema es de Qt 5.
    command -v pacman >/dev/null || warn "El tema necesita Qt 5 con QuickControls 1 y 2, GraphicalEffects y SVG."
    ! command -v pacman >/dev/null || pacman -T qt5-quickcontrols qt5-quickcontrols2 qt5-graphicaleffects qt5-svg >/dev/null ||
        sudo pacman -S --needed qt5-quickcontrols qt5-quickcontrols2 qt5-graphicaleffects qt5-svg
    sudo mkdir -p "$theme"
    sudo cp -r --no-preserve=mode,ownership "$DOTS/sddm/win7welcome/." "$theme/"
    # Nuestros cambios al tema: el fondo se recorta en vez de estirarse.
    sudo sed -i 's/fillMode : Image.Stretch/fillMode : Image.PreserveAspectCrop/' "$theme/Main.qml"
    printf '[General]\nbackground=current-bg.jpg\n' | sudo tee "$theme/theme.conf" >/dev/null
    picture=$(mktemp --suffix=.png)
    if python3 -I "$DOTS/sddm/picture.py" "$shell/config/config.json" "$shell/assets/icons/frames" "$picture"; then
        sudo install -m644 "$picture" "$theme/assets/users.png"
    else
        warn "No hay foto de perfil elegida en Preferencias: queda la flor del tema."
    fi
    rm -f "$picture"

    sudo install -m755 "$DOTS/sddm/sddm-random-bg.sh" "$run"
    [ -f "$setup" ] || printf '#!/bin/sh\n' | sudo install -m755 /dev/stdin "$setup"
    sudo sed -i -e '\|sddm-random-bg\.sh|d' -e '$a\' "$setup"
    printf '%s %q\n' "$run" "$walls" | sudo tee -a "$setup" >/dev/null
    sudo "$run" "$walls"

    # El tema se elige donde ya estuviera elegido (Preferencias del sistema
    # de Plasma escribe ahí), o en un archivo propio.
    local -a chosen
    mapfile -t chosen < <(grep -ls '^Current=' /etc/sddm.conf /etc/sddm.conf.d/* || true)
    if [ ${#chosen[@]} -eq 0 ]; then
        printf '[Theme]\nCurrent=win7welcome\n' | sudo install -Dm644 /dev/stdin /etc/sddm.conf.d/crackshell.conf
    fi
    for file in "${chosen[@]}"; do
        grep -q '^Current=win7welcome$' "$file" && continue
        # La copia va fuera de sddm.conf.d: SDDM lee todo lo que haya ahí.
        sudo cp "$file" "/etc/sddm-$(basename "$file").antes"
        sudo sed -i 's/^Current=.*/Current=win7welcome/' "$file"
    done
    echo "Se ve al cerrar sesión. Para probarlo ahora: sddm-greeter --test-mode --theme $theme"
}

# Primero lo de aquí, después lo de allá encima, y se sube el resultado; salvo
# al público, donde lo de cada quien queda sólo en su equipo.
sync() {
    cd "$DOTS"
    local mine=1 from
    from=$(git remote get-url origin)
    [[ ! ${from,,} =~ [:/]"$PUBLIC"(\.git)?/?$ ]] || mine=
    [ "$(git branch --show-current)" = main ] || { warn "Estás en la rama $(git branch --show-current); esto es para main."; exit 1; }
    say "Cambios de este equipo"
    git add -A
    if git diff --cached --quiet; then
        echo "Ninguno."
    else
        git diff --cached --stat
        yes "¿Guardarlos${mine:+ y subirlos}?" || { git reset -q; echo "Quedaron sin guardar. No seguí."; exit 1; }
        git config user.name >/dev/null || git config user.name "$USER"
        git config user.email >/dev/null || git config user.email "$USER@$HOSTNAME"
        git commit -qm "Cambios desde $HOSTNAME"
    fi
    say "Cambios nuevos"
    git fetch -q origin main
    git log --oneline HEAD..FETCH_HEAD
    if ! git rebase -q FETCH_HEAD; then
        git diff --name-only --diff-filter=U
        git rebase --abort
        warn "Aquí y en el repositorio cambió lo mismo en esos archivos. No toqué nada: tus cambios están guardados aquí, sin subir."
        exit 1
    fi
    if [ -n "$mine" ] && [ -n "$(git log --oneline FETCH_HEAD..HEAD)" ]; then
        git push -q origin main || warn "No se pudo subir: ¿este equipo tiene permiso para escribir en el repositorio? Tus cambios quedaron guardados aquí."
    fi
    # Este archivo puede haber cambiado: sigue el nuevo.
    exec bash "$DOTS/install.sh" ${YES:+-y} _bajado
}

# Cada archivo en su lugar, según lo que se haya elegido.
place() {
    pack
    if [ "$MODE" = shell ]; then
        shell_links
    else
        home_paths
        links
    fi
    extras
}

downloaded() {
    # Las instalaciones de antes de que hubiera que elegir son completas.
    MODE=$(cat "$KEPT" 2>/dev/null || echo completo)
    place
    [ "$MODE" = shell ] || PACKAGES+=("${DESKTOP[@]}")
    local -a missing=()
    ! command -v pacman >/dev/null || mapfile -t missing < <(pacman -T "${PACKAGES[@]}")
    if [ ${#missing[@]} -gt 0 ] && [ -z "${SIN_PAQUETES:-}" ]; then
        say "Paquetes nuevos: ${missing[*]}"
        sudo pacman -S --needed "${missing[@]}"
    fi
    say "Listo"
    echo "Si algo no cambió, reinicia la shell: SUPER + Q, o pkill qs; qs"
}

case $ONLY in
arte) mkdir -p "$(dirname "$KEPT")"; MODE=$(cat "$KEPT" 2>/dev/null || echo completo); fetch_art; exit ;;
milkdrop) mkdir -p "$(dirname "$KEPT")"; milkdrop; exit ;;
iconos) mkdir -p "$(dirname "$KEPT")"; app_icons; echo "Se elige en tu escritorio con el nombre CrackShell Aero; la instalación completa ya lo hace."; exit ;;
grub) grub; exit ;;
sddm) login; exit ;;
actualizar) sync ;;
_bajado) downloaded; exit ;;
esac
choose_mode
mkdir -p "$(dirname "$KEPT")"
echo "$MODE" > "$KEPT"
[ -n "${SIN_PAQUETES:-}" ] || packages
repo
place
settings
if [ "$MODE" = shell ]; then
    say "Listo"
    cat <<'TXT'
Falta que tu Hyprland la abra. Agrega a tu configuración que al partir ejecute
hyprpaper y qs, y los atajos que quieras; por ejemplo:

   qs ipc call launcher toggle            el lanzador
   qs ipc call infoPanel open Wallpaper   el panel, en una pestaña
   qs ipc call power toggle               apagar

El README trae la lista y las líneas listas para copiar. Para verla ahora: qs
TXT
    exit
fi
[ -n "${SIN_PAQUETES:-}" ] || { grub; login; }
say "Listo"
echo "Cierra sesión y entra eligiendo Hyprland, o escribe start-hyprland en una consola."
