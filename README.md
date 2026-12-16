# .dotfiles

Personal configuration files managed with [GNU Stow](https://www.gnu.org/software/stow/), built around a minimal [dwm](https://dwm.suckless.org/) + `rofi` desktop on X11.

## Structure

Configurations are organised into Stow packages:

| Package | Contents |
|---|---|
| `common/` | Shell, terminal, editor, applications and other display-server-independent configurations |
| `x11/` | X11-specific configurations, scripts and utilities |
| `wayland/` | Wayland-specific configurations (work in progress) |

Each package mirrors the structure of `$HOME`, allowing Stow to create the appropriate symlinks.

## Dependencies

### Core

- [dwm](https://github.com/isarker8/dwm) — my customised window manager, built from source.

### Applications

| Tool | Purpose |
|---|---|
| [Alacritty](https://alacritty.org/) | Terminal emulator |
| [Dunst](https://dunst-project.org/) | Notification daemon |
| [mpv](https://mpv.io/) | Media player |
| [Picom](https://github.com/yshui/picom) | X11 compositor |
| `prayer-times` | Prayer time calculation and notifications |
| [Redshift](https://github.com/jonls/redshift) | Screen colour temperature adjustment |
| [pywal16](https://github.com/eylles/pywal16) | Generates colour schemes from wallpapers |
| [Rofi](https://github.com/davatorium/rofi) | Application launcher and window switcher |
| [Waterfox](https://www.waterfox.net/) | Web browser |
| [Yazi](https://yazi-rs.github.io/) | Terminal file manager |
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | Media downloader |

### Arch Linux / Artix

Install the main dependencies with:

```bash
sudo pacman -S stow git git-crypt alacritty dunst mpv picom redshift rofi yazi yt-dlp
```

Additional software:

- **dwm:** Build and install from [my repository](https://github.com/isarker8/dwm).
- **Waterfox:** Install `waterfox-bin` from the AUR.
- **pywal16:** Install from the AUR or [its upstream repository](https://github.com/eylles/pywal16).
- **prayer-times:** Install separately using its upstream project or package source.

Some configurations also rely on utilities such as `pactl`, `playerctl`, `xclip` and `xrandr`. Install these as needed.

## Installation

### 1. Install dependencies

Install GNU Stow, Git, git-crypt and the applications you intend to use.

### 2. Clone the repository

```bash
git clone https://github.com/isarker8/.dotfiles.git ~/.dotfiles
cd ~/.dotfiles
```

### 3. Unlock encrypted files

Some configurations contain personal information and are encrypted using [git-crypt](https://github.com/AGWA/git-crypt).

If you have the exported key:

```bash
git-crypt unlock /path/to/dotfiles.key
```

Unlock the repository **before** running Stow. Without the key, encrypted files remain inaccessible, but the rest of the configurations can still be used.

See [`crypt.md`](crypt.md) for details on encryption and key management.

### 4. Stow the configurations

For an X11 system:

```bash
stow --target="$HOME" common x11
```

For a Wayland system (once its configurations are ready):

```bash
stow --target="$HOME" common wayland
```

Stow creates symlinks from your home directory to the corresponding files in the repository.

If Stow reports conflicts, inspect the existing files before removing or replacing them. Do not blindly overwrite existing configurations.

## Notes

- `redshift` and `prayer-times` require your own latitude and longitude. Configure these locally.
- Wallpaper-based theming is handled by `pywal16`. Run `wal -i /path/to/wallpaper` to generate a colour scheme.
- Generated colours are used by various application and desktop configurations.
- Keep your git-crypt key outside the repository and maintain a secure backup.
