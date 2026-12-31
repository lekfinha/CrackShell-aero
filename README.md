<div align="center">

<img src="./assets/logo.png" alt="Logo: a cracked egg" width="140" />

# CrackShell Aero

Bar, panels, launcher, notifications and control center for [Hyprland](https://hyprland.org), with the Frutiger Aero look of Windows 7. Built with [Quickshell](https://quickshell.org); the colors come from your wallpaper.

<img src="./assets/captura.jpg" alt="The date and time panel over a Windows 7 wallpaper" width="900" />

</div>

> [!NOTE]
> The screenshots use [Windows 7 art](#the-windows-7-art) that isn't in this repository: the installer offers to download most of it from its original sites. Without it the shell works just the same, with free icons and sounds.

**English** · [Español](README.es.md)

**Go to:** [Features](#features) · [Install](#install) · [Windows 7 art](#the-windows-7-art) · [MilkDrop and Dolphin icons](#milkdrop-and-the-dolphin-icons) · [Your own Hyprland](#with-your-own-hyprland) · [First steps](#first-steps) · [Shortcuts](#shortcuts) · [Update](#update) · [Troubleshooting](#troubleshooting) · [Uninstall](#uninstall)

## Features

| | |
| --- | --- |
| <img src="./assets/musica.jpg" alt="The player with the Headspace skin" /><br>**Music** with classic player skins, MilkDrop, equalizer and lyrics | <img src="./assets/lanzador.jpg" alt="The application launcher" /><br>**Launcher** that also calculates and finds files and shortcuts |
| <img src="./assets/atajos.jpg" alt="The shortcut sheet" /><br>**Shortcut sheet** always at hand, with `SUPER + ENTER` | <img src="./assets/inicio-de-sesion.jpg" alt="The Windows 7 login screen" /><br>**Login screen** with your picture and a different background every time |

- **Bar and panels:** date and calendar (including a Chilean one, with saints' days and holidays), weather, notifications, news, Wi-Fi, Bluetooth, volume and brightness.
- **Gauges:** CPU, memory, disk, GPU and network usage, and a task manager of its own.
- **Tools:** calculator, converters, clipboard, emoji, screenshots, screen recording, on-screen text recognition, QR codes, pomodoro, YouTube transcription, and Setlist, which builds Tidal playlists.
- **Workspaces** as a carousel or a mosaic, each one on its own.
- **Look:** glass frames tinted by the wallpaper, and skins for clocks, gauges and tools.

The shell comes in English and Spanish.

## Install

### Before you start

- **Arch Linux** or a derivative, already installed and up to date. A minimal install without a desktop is fine: the installer adds Hyprland and everything else. On other distributions, [read this first](#distributions).
- A **normal user with `sudo`**. Don't run the installer as root.
- An **internet connection** and about **5 GB of free disk space** on a minimal system; much less if you already have a desktop.
- **Hyprland 0.57 or later**, the kind that is configured in Lua. Arch's repositories have it.

If you already use Hyprland and like your setup, choose `shell` when asked: your configuration stays as it is.

### Step by step

**1. Open a terminal and get the shell:**

```bash
sudo pacman -Syu --needed git
git clone https://github.com/lekfinha/crackshell-aero.git ~/dotfiles
```

**2. Run the installer** and answer its questions. Pressing Enter accepts the suggested answer, shown in brackets:

```bash
bash ~/dotfiles/install.sh
```

**3. Log out** and choose Hyprland on the login screen. If you don't have a login screen, type `start-hyprland` in the console.

**4. You're in.** `SUPER` is the Windows key: `SUPER + SPACE` opens the launcher, `SUPER + T` a terminal, and `SUPER + ENTER` the list of shortcuts. Continue with the [first steps](#first-steps).

If something stops halfway, run the installer again: it picks up where it left off. See also [Troubleshooting](#troubleshooting).

The folder can be a different one, but it has to stay where it is: the installation is made of links to it.

> [!IMPORTANT]
> The installer's messages are in Spanish. [This table](#what-the-installer-asks) explains each question; `s` (or `y`) means yes and `n` means no. The shell itself starts in English unless your system is in Spanish.

### Full or shell only

The first question is how much to install:

| | `completo` (full) | `shell` (shell only) |
| --- | --- | --- |
| The shell, its fonts and its icons | Yes | Yes |
| Hyprland, kitty, nvim and yazi configuration, GTK and Qt colors | CrackShell's | Yours, untouched |
| What's left to do | Log out and log in choosing Hyprland | [Start it from your Hyprland](#with-your-own-hyprland) |

Nothing is deleted: whatever was in a file's place is kept in `~/crackshell-respaldo-<date>`.

### Distributions

- **Arch and derivatives:** the installer takes care of the packages. This is the only thing that has been tested.
- **Others:** it checks which programs are missing and names them, but you install them. It only stops if something essential is missing: Hyprland, Quickshell, matugen, hyprpaper, git, Python, jq, zstd, curl and, for the full install, GNU Stow. You also need the Oxygen icons and the Qt 6 modules `Qt5Compat` and `Multimedia`.

### The Windows 7 art

The Windows 7 and Windows Media Player icons, sounds, cursors and skins, the gadgets and the GRUB themes belong to their authors, so they are not in this repository. The installer offers to **download them from the sites where they are published** (archive.org, win7gadgets.com, GitHub and the KDE Store) and checks that every file is the expected one. Whatever the shell uses cropped or retouched is rebuilt on your computer from those originals. If you say no, or if a site doesn't answer, that part uses its free version. To try again:

```bash
bash ~/dotfiles/install.sh arte
```

| | Without it | With it |
| --- | --- | --- |
| Icons, sounds and cursor | Oxygen and your system's | Windows 7's |
| Player | Cover art and seek bars | Also Headspace, Cerulean, Half-Life 2, Goo, Need for Speed, Optik and Nature |
| Clocks, notes and gauges | Drawn by the shell | Also Windows 7 gadgets |
| GRUB and login screen | As you have them | Optional themes |

Some things have to be downloaded by hand. For the first three, get the zip, leave it in your Downloads folder without renaming it, and run `install.sh arte` again:

- **Nyan Cats:** the six built-in ones (Nyan Cat, Apple, Aurora, Black & White, Disco and Lovely) are at [nyancatcollection.com](https://nyancatcollection.com/). Any other zip from there that you leave in Downloads is imported too; to import just one, go to Media → gear → "Import a Nyan…".
- **Frames for your picture:** ["Account User Frames"](https://www.deviantart.com/tekwiz/art/Account-User-Frames-184965948), by tekwiz, on DeviantArt. You need to sign in to download it.
- **Need for Speed Most Wanted gauges:** the ["NFSMW HD Custom Gauges" v1.1](https://nfsmods.xyz/mod/1423) mod.
- **Full pack:** if someone gave you `crackshell-aero-pack.tar.zst`, leave it in Downloads or next to the shell's folder before installing and it will be used instead. Make sure you trust them, because it also installs programs.

### MilkDrop and the Dolphin icons

The installer offers these two as well, and you can ask for them later:

```bash
bash ~/dotfiles/install.sh milkdrop   # the engine, over 14,500 presets and their textures (18 MB)
bash ~/dotfiles/install.sh iconos     # the Windows 7 icon theme (190 MB; 520 MB once installed)
```

- **MilkDrop:** the presets are [projectM](https://github.com/projectM-visualizer)'s collections. The engine is [`lactea-bin`](https://aur.archlinux.org/packages/lactea-bin), from the AUR, installed with `paru` or `yay` if you have them, or with `makepkg`. On other distributions, download [lactea](https://github.com/M0Rf30/lactea/releases) and put it in your `PATH`. The visualization shows up in Media while something is playing.
- **Icons:** this is [Win7SVG](https://store.kde.org/p/2094078), by blackysgate.de. The full install selects it for you; with the shell-only one, choose "CrackShell Aero" in your desktop's icon settings.

### With your own Hyprland

If you chose `shell`, add this to your configuration. In Lua:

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

-- The blur behind the glass
hl.layer_rule({
	name = "blur-quickshell",
	match = { namespace = "^quickshell(-private)?$" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.1,
})
```

- First close any other bar or notification daemon you have, such as Waybar or Dunst.
- `qs ipc show` lists everything that can be called. The rest of the shortcuts are in `.config/hypr/config/keybinds/`.
- The shortcut sheet shows CrackShell's shortcuts, not yours: edit it in `.config/quickshell/config/keybinds.json`.
- Monitor positions and the tablet mapping are saved in `~/.config/hypr/config/`. To keep them after a restart, load them with `pcall(require, "config.monitors-generated")` and `pcall(require, "config.tablet-generated")`.

### What the installer asks

| Question | What to answer |
| --- | --- |
| `completo` or `shell` | See the table above. It remembers next time |
| `pacman` packages | Review the list and accept |
| Windows 7 art (*¿Bajarlo ahora de los sitios originales…?*) | Whether to download it from its original sites |
| MilkDrop (*¿Poner MilkDrop?*) | Whether you want visualizations in the player |
| Windows 7 icons (*¿Bajar el tema de iconos…?*) | Whether you want them in Dolphin and other programs too |
| Keyboard (*Teclado*, full install only) | Your layout: `us`, `gb`, `es`, `de`… It suggests your system's. To change it later, edit `~/.config/hypr/state/keyboard` and log in again |
| Wallpaper (*Fondo*) | An **image** to keep it fixed, or a **folder** to rotate through |
| Profile picture (*Foto de perfil*) | The path to an image, or Enter to use the built-in silhouette |
| GRUB themes (if you downloaded the art) | Whether the boot menu should change theme on every start. It backs up your configuration first |
| Login screen (if you downloaded the art) | Whether you want the Windows 7 one. Only shown if you use SDDM |

The art, MilkDrop and icons questions are asked only once. You can run it again as many times as you need. Other ways to use it:

```bash
bash ~/dotfiles/install.sh -y       # no questions, default answers
bash ~/dotfiles/install.sh shell    # don't ask how much; or completo
bash ~/dotfiles/install.sh grub     # only the GRUB themes
bash ~/dotfiles/install.sh milkdrop # only the visualizations; or iconos, or arte
bash ~/dotfiles/install.sh sddm     # only the login screen; run again if you change your picture
```

### On a fresh Arch install

The installer doesn't enable services, because it can't know what your computer uses. The Wi-Fi and Bluetooth panels need these:

```bash
sudo systemctl enable --now bluetooth
sudo systemctl enable --now NetworkManager   # only if you don't use another network manager
```

### Optional: the terminal

`bat` replaces `cat`, `lsd` replaces `ls`, and `atuin` searches your history with the up arrow:

```bash
sudo pacman -S --needed bat lsd atuin
```

And at the end of `~/.bashrc`:

```bash
eval "$(atuin init bash)"
alias cat="bat"
alias ls="lsd"
```

## First steps

1. **Preferences**: open the panel with `SUPER + W` and press the button in the corner. There you'll find the language, your picture and its frame, the clock and the bar position, sounds, terminal transparency and power options.
2. **Wallpaper**: in the Wallpaper tab, the gear at the bottom switches between a fixed image and a slideshow.
3. **Weather**: type your city in the Weather tab.
4. **Monitors**: `SHIFT + F8` opens the manager, if you use more than one.
5. **Lock and suspend**: they are set to "Never". Change them in Preferences → Power options.
6. **Setlist** (Tidal playlists from setlist.fm): the first time, it asks for a free setlist.fm key and for you to authorize Tidal in the browser.

## Shortcuts

`SUPER + ENTER` shows the full list.

| Shortcut | What it does |
| --- | --- |
| `SUPER + SPACE` | Launcher |
| `SUPER + T` / `E` / `Z` | Terminal / files / browser |
| `SUPER + C` | Close the window |
| `SUPER + W` / `M` | Panel, on Wallpaper / on Media |
| `SUPER + V` | Clipboard |
| `SUPER + N` | Notifications |
| `SUPER + TAB` | Workspace overview |
| `SUPER + G` | Switch the workspace between carousel and mosaic |
| `SUPER + L` | Lock |
| `SUPER + ESC` | Shut down, restart or log out |
| `CTRL + SHIFT + ESC` | Task manager |
| `SUPER + Q` | Restart the shell |

These come with the full install. It includes the terminal (kitty) and the file manager (Dolphin), but not the browser, chat, office suite or volume mixer: until you install Zen, Vesktop, OnlyOffice and Pavucontrol, or choose your own, those shortcuts do nothing. Change the program behind each shortcut in `~/.config/hypr/config/programs.lua`.

## Update

```bash
bash ~/dotfiles/install.sh actualizar
```

It saves whatever you changed in the shell, downloads what's new, puts your changes on top and links anything missing. If the same lines changed, it tells you in which files and touches nothing. If something doesn't show up afterwards, restart the shell with `SUPER + Q`.

### Several computers

With a repository of your own, the same command also uploads your changes, so your computers stay in sync. Make it **private** if you are going to put the art in it:

```bash
git -C ~/dotfiles remote set-url origin git@github.com:YOUR_USER/YOUR_REPO.git
```

To also take your picture, notes and wallpapers with you, `bash ~/dotfiles/pack.sh` gathers them in `~/crackshell-mudanza` along with the shell and its installer. With `--sin-fondos` (no wallpapers) it is much smaller.

Preferences, monitors and colors are not uploaded: each computer keeps its own.

## Troubleshooting

| What happens | What to do |
| --- | --- |
| The installer stops | It says on which line. Fix it and run it again |
| `No se pudo subir` when updating | Your account can't write to that repository. Your changes are saved on the computer |
| The bar doesn't show up | `SUPER + Q`. If it's still missing, `qs log` shows why |
| The keyboard types the wrong characters | Put your layout, such as `us`, in `~/.config/hypr/state/keyboard` and log in again |
| Hyprland reports an error | `hyprctl configerrors` says which one |
| Hyprland starts without colors | Generate them from a wallpaper: `matugen image PATH --source-color-index 0` |
| Media shows no visualization | `bash ~/dotfiles/install.sh milkdrop` |
| Old cursor or icons | Log out and back in |
| The GRUB menu is broken | The backups are `/etc/default/grub.<date>` and `/boot/grub/grub.cfg.<date>` |
| The login screen is broken | `CTRL + ALT + F3` opens a console. There, use the commands in [Uninstall](#uninstall) to go back to the previous theme |

## Uninstall

From another desktop or a console, remove the links:

```bash
stow -d ~/dotfiles -t ~ -D .                              # if it was the full install
find ~/.config ~/.local/share -maxdepth 3 -type l -lname '*dotfiles/*' -delete   # if it was only the shell
```

If it was only the shell, also delete `[templates.quickshell]` from `~/.config/matugen/config.toml`.

Then restore whatever you want from `~/crackshell-respaldo-<date>`. Packages, `~/dotfiles`, the GRUB themes and the colors already applied to GTK and KDE are left alone. To stop GRUB from changing theme: `sudo systemctl disable grub-theme-rotate.service`.

To go back to the login screen you had:

```bash
ls /etc/sddm-*.antes                                          # the backup of your configuration
sudo cp /etc/sddm-kde_settings.conf.antes /etc/sddm.conf.d/kde_settings.conf
sudo sed -i '/sddm-random-bg/d' /usr/share/sddm/scripts/Xsetup
```

The backup's name depends on the file where you had chosen the theme. If there is none, delete `/etc/sddm.conf.d/crackshell.conf`.

## Development

The shell lives in `.config/quickshell` and reloads when you save. `grub/` and `sddm/` hold what isn't linked, `pack.txt` lists which paths are third-party art, and `assets.json` says where each file comes from. Anything that uses that art needs an alternative: `Skins.has("part")` tells whether it is there. The installation is a set of links to `~/dotfiles`, made with [GNU Stow](https://www.gnu.org/software/stow/).

| Folder | Contents |
| --- | --- |
| `config/` | Preferences, colors, strings in both languages and skin selection |
| `services/` | What you don't see: audio, network, weather, music, notifications |
| `modules/` | Every visible part: bar, panels, launcher, tools |
| `widgets/` | Shared pieces: buttons, glass, clocks, gauges |
| `checks/` | Checks that run on their own |

## Credits and license

Based on [CrackShell](https://github.com/CaldeCrack/CrackShell), by CaldeCrack, under the [CC BY-NC-SA 4.0 license](https://creativecommons.org/licenses/by-nc-sa/4.0/): you may use and modify it giving credit, under the same license and for non-commercial purposes.

CrackShell thanks [Noctalia](https://github.com/noctalia-dev/noctalia-shell), [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell), [Caelestia](https://github.com/caelestia-dots/shell), [dots-hyprland](https://github.com/end-4/dots-hyprland) and [Marble Shell](https://github.com/vladimir-kraus/marble-shell), and the [Lucide](https://lucide.dev/icons/) and [Tabler](https://tabler.io/icons) icons.

The default wallpaper is [Lago del Toro and the Paine massif, in Chilean Patagonia](https://commons.wikimedia.org/wiki/File:Mountains_by_a_large_lake_%28Unsplash%29.jpg), by Peter Winckler ([CC0](https://creativecommons.org/publicdomain/zero/1.0/)). The default profile picture was drawn for this project and is [CC0](https://creativecommons.org/publicdomain/zero/1.0/).

The art the installer downloads belongs to its authors (Microsoft and whoever made each skin and gadget) and is not covered by that license.
