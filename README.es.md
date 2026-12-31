<div align="center">

<img src="./assets/logo.png" alt="Logo: un huevo trizado" width="140" />

# CrackShell Aero

Barra, paneles, lanzador, notificaciones y centro de control para [Hyprland](https://hyprland.org), con el aspecto Frutiger Aero de Windows 7. Hecho en [Quickshell](https://quickshell.org); los colores salen del fondo de pantalla.

<img src="./assets/captura.jpg" alt="El panel de fecha y hora sobre un fondo de Windows 7" width="900" />

</div>

> [!NOTE]
> Las capturas llevan [arte de Windows 7](#el-arte-de-windows-7) que no viene en el repositorio: el instalador ofrece bajar casi todo de sus sitios originales. Sin él la shell funciona igual, con iconos y sonidos libres.

[English](README.md) · **Español**

**Ir a:** [Qué trae](#qué-trae) · [Instalar](#instalar) · [Arte de Windows 7](#el-arte-de-windows-7) · [Tu propio Hyprland](#con-tu-propio-hyprland) · [Primeros pasos](#primeros-pasos) · [Atajos](#atajos) · [Actualizar](#actualizar) · [Problemas](#si-algo-falla) · [Desinstalar](#desinstalar)

## Qué trae

| | |
| --- | --- |
| <img src="./assets/musica.jpg" alt="El reproductor con la skin Headspace" /><br>**Música** con skins de reproductores clásicos, MilkDrop, ecualizador y letras | <img src="./assets/lanzador.jpg" alt="El lanzador de aplicaciones" /><br>**Lanzador** que también calcula y busca archivos y atajos |
| <img src="./assets/atajos.jpg" alt="La hoja de atajos" /><br>**Hoja de atajos** siempre a mano, con `SUPER + ENTER` | <img src="./assets/inicio-de-sesion.jpg" alt="El inicio de sesión de Windows 7" /><br>**Inicio de sesión** con tu foto y un fondo distinto cada vez |

- **Barra y paneles:** fecha y calendario (también uno chileno, con santoral y feriados), clima, notificaciones, noticias, Wi-Fi, Bluetooth, volumen y brillo.
- **Medidores:** uso de CPU, memoria, disco, GPU y red, y un administrador de tareas propio.
- **Herramientas:** calculadora, conversores, portapapeles, emojis, captura, grabación, lectura de texto en pantalla, códigos QR, pomodoro, transcripción de YouTube y Setlist, que crea listas de Tidal.
- **Espacios de trabajo** en carrusel o en mosaico, cada uno por separado.
- **Aspecto:** marcos de vidrio que toman el color del fondo, y skins para relojes, medidores y herramientas.

La shell está en español y en inglés.

## Instalar

### Antes de empezar

- **Arch Linux** o una derivada, ya instalada y al día. Sirve una instalación mínima sin escritorio: el instalador pone Hyprland y todo lo demás. En otras distribuciones, [lee esto antes](#en-qué-distribuciones).
- Un **usuario normal con `sudo`**. No ejecutes el instalador como root.
- **Internet** y unos **5 GB libres en disco** en un sistema mínimo; mucho menos si ya tienes un escritorio.
- **Hyprland 0.57 o posterior**, de los que se configuran en Lua. Es el que está en los repositorios de Arch.

Si ya usas Hyprland y te gusta como lo tienes, responde `shell` cuando pregunte: tu configuración queda igual.

### Paso a paso

**1. Abre una terminal y baja la shell:**

```bash
sudo pacman -Syu --needed git
git clone https://github.com/lekfinha/crackshell-aero.git ~/dotfiles
```

**2. Ejecuta el instalador** y responde sus preguntas. Con Enter aceptas la respuesta sugerida, que va entre corchetes:

```bash
bash ~/dotfiles/install.sh
```

**3. Cierra la sesión** y elige Hyprland en la pantalla de inicio. Si no tienes una, escribe `start-hyprland` en la consola.

**4. Listo.** `SUPER` es la tecla de Windows: `SUPER + ESPACIO` abre el lanzador, `SUPER + T` una terminal y `SUPER + ENTER` la lista de atajos. Sigue con los [primeros pasos](#primeros-pasos).

Si algo se detiene a la mitad, vuelve a ejecutar el instalador: sigue donde quedó. Mira también [Si algo falla](#si-algo-falla).

La carpeta puede ser otra, pero tiene que quedarse donde esté: la instalación son enlaces hacia ella.

### Completo o sólo la shell

Lo primero que pregunta es cuánto instalar:

| | `completo` | `shell` |
| --- | --- | --- |
| La shell, sus fuentes y sus iconos | Sí | Sí |
| Configuración de Hyprland, kitty, nvim, yazi, colores de GTK y Qt | La de CrackShell | La tuya, sin tocar |
| Qué queda por hacer | Cerrar la sesión y entrar eligiendo Hyprland | [Abrirla desde tu Hyprland](#con-tu-propio-hyprland) |

Nada se borra: lo que ya hubiera en el lugar de un archivo queda en `~/crackshell-respaldo-<fecha>`.

### En qué distribuciones

- **Arch y derivadas:** el instalador pone los paquetes. Es lo único probado.
- **Otras:** revisa qué programas faltan y te los nombra, pero los instalas tú. Se detiene sólo si falta algo imprescindible: Hyprland, Quickshell, matugen, hyprpaper, git, Python, jq, zstd, curl y, para el completo, GNU Stow. También necesitas los iconos Oxygen y los módulos de Qt 6 `Qt5Compat` y `Multimedia`.

### El arte de Windows 7

Los iconos, sonidos, cursores y skins de Windows 7 y Windows Media Player, los gadgets y los temas de GRUB son de sus autores, así que no están en este repositorio. El instalador ofrece **bajarlos de los sitios donde están publicados** (archive.org, win7gadgets.com, GitHub y KDE Store) y comprueba que cada archivo sea el esperado. Lo que la shell usa recortado o retocado se rehace en tu equipo desde esos originales. Si dices que no, o si un sitio no responde, esa parte usa su versión libre. Para intentarlo otra vez:

```bash
bash ~/dotfiles/install.sh arte
```

| | Sin bajarlo | Al bajarlo |
| --- | --- | --- |
| Iconos, sonidos y cursor | Oxygen y los de tu sistema | Los de Windows 7 |
| Reproductor | Carátula y barras de tiempo | Además Headspace, Cerulean, Half-Life 2, Goo, Need for Speed, Optik y Nature |
| Relojes, notas y medidores | Dibujados por la shell | También gadgets de Windows 7 |
| GRUB e inicio de sesión | Como los tengas | Temas opcionales |

Algunas cosas van a mano. Para las tres primeras, baja el zip, déjalo en Descargas sin cambiarle el nombre y repite `install.sh arte`:

- **Gatos Nyan:** los seis incluidos (Nyan Cat, Apple, Aurora, Black & White, Disco y Lovely) están en [nyancatcollection.com](https://nyancatcollection.com/). Cualquier otro zip de ahí que dejes en Descargas también se importa; de a uno, en Música → engranaje → «Importar un Nyan…».
- **Marcos para tu foto:** [«Account User Frames»](https://www.deviantart.com/tekwiz/art/Account-User-Frames-184965948), de tekwiz, en DeviantArt. Para descargarlo hay que iniciar sesión.
- **Medidores de Need for Speed Most Wanted:** el mod [«NFSMW HD Custom Gauges» v1.1](https://nfsmods.xyz/mod/1423).
- **Paquete completo:** si alguien te pasó `crackshell-aero-pack.tar.zst`, déjalo en Descargas o junto a la carpeta de la shell antes de instalar y se usa ése. Que sea alguien en quien confíes, porque también instala programas.

### MilkDrop y los iconos de Dolphin

El instalador también ofrece estas dos cosas, y se pueden pedir después por separado:

```bash
bash ~/dotfiles/install.sh milkdrop   # el motor, más de 14.500 presets y sus texturas (18 MB)
bash ~/dotfiles/install.sh iconos     # el tema de iconos de Windows 7 (190 MB; 520 MB ya puesto)
```

- **MilkDrop:** los presets son las colecciones de [projectM](https://github.com/projectM-visualizer). El motor es [`lactea-bin`](https://aur.archlinux.org/packages/lactea-bin), de AUR, y se instala con `paru` o `yay` si los tienes, o con `makepkg`. En otras distribuciones, baja [lactea](https://github.com/M0Rf30/lactea/releases) y déjalo en tu `PATH`. La visualización aparece en Música cuando algo suena.
- **Iconos:** es [Win7SVG](https://store.kde.org/p/2094078), de blackysgate.de. Con la instalación completa queda elegido; con la de sólo la shell, elige «CrackShell Aero» en las opciones de iconos de tu escritorio.

### Con tu propio Hyprland

Si elegiste `shell`, agrega esto a tu configuración. En Lua:

```lua
hl.on("hyprland.start", function()
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("qs")
	hl.exec_cmd("wl-paste --watch cliphist store")
end)

hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("qs ipc call infoPanel open Wallpaper"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc call notifications toggleCenter"))
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs ipc call miscApps clipboard"))
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("qs ipc call workspaceOverlay toggle"))
hl.bind("SUPER + ESCAPE", hl.dsp.exec_cmd("qs ipc call power toggle"))

-- El desenfoque detrás del vidrio
hl.layer_rule({
	name = "blur-quickshell",
	match = { namespace = "^quickshell(-private)?$" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.1,
})
```

- Cierra antes otra barra o demonio de notificaciones que tengas, como Waybar o Dunst.
- `qs ipc show` lista todo lo que se puede llamar. Los demás atajos están en `.config/hypr/config/keybinds/`.
- La hoja de atajos muestra los de CrackShell, no los tuyos: se edita en `.config/quickshell/config/keybinds.json`.
- La posición de las pantallas y el mapa de la tableta se guardan en `~/.config/hypr/config/`. Para que sobrevivan al reinicio, cárgalos con `pcall(require, "config.monitors-generated")` y `pcall(require, "config.tablet-generated")`.

### Qué pregunta el instalador

| Pregunta | Qué responder |
| --- | --- |
| Completo o sólo la shell | Ver la tabla de arriba. La próxima vez lo recuerda |
| Paquetes de `pacman` | Revisar la lista y aceptar |
| Arte de Windows 7 | Si quieres bajarlo de sus sitios originales |
| MilkDrop | Si quieres las visualizaciones en el reproductor |
| Iconos de Windows 7 | Si los quieres también en Dolphin y los demás programas |
| Teclado (sólo en el completo) | Tu distribución: `latam`, `es`, `us`… Propone la del sistema. Para cambiarla después, edita `~/.config/hypr/state/keyboard` y vuelve a entrar |
| Fondo | Una **imagen** para dejarla fija, o una **carpeta** para que vayan cambiando |
| Foto de perfil | La ruta de una imagen, o Enter para usar la silueta incluida |
| Temas de GRUB (si bajaste el arte) | Si quieres que el menú de arranque cambie de tema en cada inicio. Antes guarda una copia de tu configuración |
| Inicio de sesión (si bajaste el arte) | Si quieres el de Windows 7. Sólo aparece si usas SDDM |

Lo de Windows 7, MilkDrop y los iconos se pregunta una sola vez. Se puede ejecutar de nuevo las veces que haga falta. Otras formas de usarlo:

```bash
bash ~/dotfiles/install.sh -y       # sin preguntas, con las respuestas por defecto
bash ~/dotfiles/install.sh shell    # sin preguntar cuánto; o completo
bash ~/dotfiles/install.sh grub     # sólo los temas de GRUB
bash ~/dotfiles/install.sh milkdrop # sólo las visualizaciones; o iconos, o arte
bash ~/dotfiles/install.sh sddm     # sólo el inicio de sesión; repetir si cambias de foto
```

### Si es un Arch recién instalado

El instalador no enciende servicios, porque no sabe qué usa tu equipo. Los paneles de Wi-Fi y Bluetooth necesitan estos:

```bash
sudo systemctl enable --now bluetooth
sudo systemctl enable --now NetworkManager   # sólo si no usas otro gestor de red
```

### Opcional: la terminal

`bat` reemplaza a `cat`, `lsd` a `ls`, y `atuin` busca en el historial con la flecha hacia arriba:

```bash
sudo pacman -S --needed bat lsd atuin
```

Y al final de `~/.bashrc`:

```bash
eval "$(atuin init bash)"
alias cat="bat"
alias ls="lsd"
```

## Primeros pasos

1. **Preferencias**: abre el panel con `SUPER + W` y pulsa el botón de la esquina. Ahí están el idioma, la foto y su marco, el reloj y la posición de la barra, los sonidos, la transparencia de la terminal y la energía.
2. **Fondo**: en la pestaña Fondo, el engranaje de abajo cambia entre imagen fija y presentación.
3. **Clima**: escribe tu ciudad en la pestaña Clima.
4. **Pantallas**: `SHIFT + F8` abre el administrador, si usas más de una.
5. **Bloqueo y suspensión**: vienen en «Nunca». Se eligen en Preferencias → Opciones de energía.
6. **Setlist** (listas de Tidal desde setlist.fm): la primera vez pide una clave gratuita de setlist.fm y autorizar Tidal en el navegador.

## Atajos

`SUPER + ENTER` muestra la lista completa.

| Atajo | Qué hace |
| --- | --- |
| `SUPER + ESPACIO` | Lanzador |
| `SUPER + T` / `E` / `Z` | Terminal / archivos / navegador |
| `SUPER + C` | Cerrar la ventana |
| `SUPER + W` / `M` | Panel, en Fondo / en Música |
| `SUPER + V` | Portapapeles |
| `SUPER + N` | Notificaciones |
| `SUPER + TAB` | Vista de los espacios de trabajo |
| `SUPER + G` | Cambiar el espacio entre carrusel y mosaico |
| `SUPER + L` | Bloquear |
| `SUPER + ESC` | Apagar, reiniciar o cerrar sesión |
| `CTRL + SHIFT + ESC` | Administrador de tareas |
| `SUPER + Q` | Reiniciar la shell |

Son los de la instalación completa. Incluye la terminal (kitty) y los archivos (Dolphin), pero no el navegador, el chat, la oficina ni el mezclador de volumen: mientras no instales Zen, Vesktop, OnlyOffice y Pavucontrol, o elijas otros, esos atajos no hacen nada. Los programas de cada atajo se cambian en `~/.config/hypr/config/programs.lua`.

## Actualizar

```bash
bash ~/dotfiles/install.sh actualizar
```

Guarda lo que hayas cambiado en la shell, baja lo nuevo, pone lo tuyo encima y enlaza lo que falte. Si cambiaron las mismas líneas, avisa en qué archivos y no toca nada. Si algo no se ve al terminar, reinicia la shell con `SUPER + Q`.

### Varios equipos

Con un repositorio propio, el mismo comando también sube tus cambios, y así los equipos quedan iguales. Que sea **privado** si le vas a poner el arte:

```bash
git -C ~/dotfiles remote set-url origin git@github.com:TU_USUARIO/TU_REPO.git
```

Para llevar además tu foto, tus notas y tus fondos, `bash ~/dotfiles/pack.sh` los junta en `~/crackshell-mudanza` con la shell y su instalador. Con `--sin-fondos` pesa mucho menos.

Las preferencias, las pantallas y los colores no se suben: cada equipo conserva los suyos.

## Si algo falla

| Qué pasa | Qué hacer |
| --- | --- |
| El instalador se detiene | Dice en qué línea fue. Se corrige y se ejecuta de nuevo |
| `No se pudo subir` al actualizar | Tu cuenta no puede escribir en ese repositorio. Tus cambios quedaron guardados en el equipo |
| No aparece la barra | `SUPER + Q`. Si sigue igual, `qs log` muestra el motivo |
| El teclado escribe otros caracteres | Pon tu distribución, por ejemplo `es`, en `~/.config/hypr/state/keyboard` y vuelve a entrar |
| Hyprland avisa de un error | `hyprctl configerrors` dice cuál es |
| Hyprland parte sin colores | Genera los de un fondo: `matugen image RUTA --source-color-index 0` |
| La música no muestra visualización | `bash ~/dotfiles/install.sh milkdrop` |
| Cursor o iconos viejos | Cerrar sesión y volver a entrar |
| El menú de GRUB quedó mal | Las copias están en `/etc/default/grub.<fecha>` y `/boot/grub/grub.cfg.<fecha>` |
| El inicio de sesión quedó mal | `CTRL + ALT + F3` abre una consola. Ahí, los comandos de [Desinstalar](#desinstalar) para volver al tema anterior |

## Desinstalar

Desde otro escritorio o una consola, quita los enlaces:

```bash
stow -d ~/dotfiles -t ~ -D .                              # si fue completo
find ~/.config ~/.local/share -maxdepth 3 -type l -lname '*dotfiles/*' -delete   # si fue sólo la shell
```

Si fue sólo la shell, borra también `[templates.quickshell]` de `~/.config/matugen/config.toml`.

Después devuelve lo que quieras desde `~/crackshell-respaldo-<fecha>`. Los paquetes, `~/dotfiles`, los temas de GRUB y los colores que ya se aplicaron a GTK y KDE no se tocan. Para que GRUB deje de cambiar de tema: `sudo systemctl disable grub-theme-rotate.service`.

Para volver al inicio de sesión que tenías:

```bash
ls /etc/sddm-*.antes                                          # la copia de tu configuración
sudo cp /etc/sddm-kde_settings.conf.antes /etc/sddm.conf.d/kde_settings.conf
sudo sed -i '/sddm-random-bg/d' /usr/share/sddm/scripts/Xsetup
```

El nombre de la copia depende del archivo donde tenías elegido el tema. Si no hay ninguna, borra `/etc/sddm.conf.d/crackshell.conf`.

## Para desarrollar

La shell está en `.config/quickshell` y se recarga al guardar. `grub/` y `sddm/` guardan lo que no va enlazado, `pack.txt` dice qué rutas son arte de terceros y `assets.json` de dónde sale cada archivo. Todo lo que use ese arte necesita una alternativa: `Skins.has("parte")` dice si está. La instalación son enlaces hacia `~/dotfiles`, hechos con [GNU Stow](https://www.gnu.org/software/stow/).

| Carpeta | Contenido |
| --- | --- |
| `config/` | Preferencias, colores, textos en los dos idiomas y selección de skins |
| `services/` | Lo que no se ve: audio, red, clima, música, notificaciones |
| `modules/` | Cada parte visible: barra, paneles, lanzador, herramientas |
| `widgets/` | Piezas compartidas: botones, vidrio, relojes, medidores |
| `checks/` | Comprobaciones que se ejecutan sueltas |

## Créditos y licencia

Basado en [CrackShell](https://github.com/CaldeCrack/CrackShell), de CaldeCrack, con [licencia CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/): se puede usar y modificar dando crédito, con la misma licencia y sin fines comerciales.

CrackShell agradece a [Noctalia](https://github.com/noctalia-dev/noctalia-shell), [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell), [Caelestia](https://github.com/caelestia-dots/shell), [dots-hyprland](https://github.com/end-4/dots-hyprland) y [Marble Shell](https://github.com/vladimir-kraus/marble-shell), y a los iconos de [Lucide](https://lucide.dev/icons/) y [Tabler](https://tabler.io/icons).

El fondo por defecto es [el lago Del Toro y el macizo del Paine, en la Patagonia chilena](https://commons.wikimedia.org/wiki/File:Mountains_by_a_large_lake_%28Unsplash%29.jpg), de Peter Winckler ([CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.es)). La foto de perfil por defecto se dibujó para este proyecto y es [CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.es).

El arte que baja el instalador es de sus autores (Microsoft y quienes hicieron cada skin y cada gadget) y no lo cubre esa licencia.
