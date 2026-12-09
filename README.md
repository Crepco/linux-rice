# shizuku-dots

**Shizuku** — an Arch + Hyprland desktop that recolours itself from whatever wallpaper you pick. The whole shell is hand-written in [Quickshell](https://quickshell.org/) (QML): no separate bar, launcher, notification or wallpaper daemon.

![Desktop](screenshots/desktop.jpg)

| Dashboard | Wallpaper picker |
| --- | --- |
| ![Dashboard](screenshots/dashboard.jpg) | ![Picker](screenshots/picker.jpg) |
| **Terminal and Neovim** | **Login screen** |
| ![Terminal](screenshots/terminal.jpg) | ![Login](screenshots/login.jpg) |

<p align="center"><img src="screenshots/hover.png" alt="Hover card" width="480"></p>

## Features

- **Colours from the wallpaper** (built in OKLCH), in dark and light mode, pushed live (switching light/dark ripples out from the cursor) to the shell, Hyprland borders, kitty, Neovim, GTK, the mouse cursor, Spotify (spicetify), starship, fastfetch, [sylla](https://github.com/caioax/sylla) and the login screen
- **Login entrance**: the screen fades up from black, the bar islands drop in one by one and the clock spins onto the time
- **Live wallpapers** (images, gifs, video) with a slanted carousel picker and wipe transition; paused under fullscreen apps and the lock screen
- **Dynamic island bar**: hover the clock for now playing, a visualiser, skip and volume; click for the dashboard, media, performance and controls
- **Workspace overview** (`Super` + `Tab`): every workspace with live window previews; click to jump, drag a window to move it
- **Admin password prompts** (pamac, gparted, pkexec…) drawn by the shell, styled like the lock screen; every password field has a show-password eye
- **Launcher, notifications, OSD, lock screen** and **clipboard history**
- **Settings window** (`Super` + `I`): wallpapers and slideshow, dark/light and palette, window gaps/rounding/blur/animations, sound, network, mouse and keyboard, editable keybinds, default and startup apps, battery saver, displays, lock and sleep timers
- **Idle handling**: dim, lock, screen off, and suspend on battery

## Keys

| Key | Action |
| --- | --- |
| `Super` + `R` | App launcher |
| `Super` + `I` | Settings (lists every shortcut) |
| `Super` + `Shift` + `W` | Wallpaper picker |
| `Super` + `V` | Clipboard history |
| `Super` + `N` | Quick notes on paper (saved to `~/Documents/Notes`) |
| `Super` + `Tab` | Workspace overview |
| `Super` + `L` | Lock |
| `Super` + `T` / `B` / `E` | Terminal / browser / files |
| `Super` + `Shift` + `S` | Screenshot an area |

## Install

```bash
sudo pacman -S --needed hyprland quickshell kitty fastfetch btop yazi neovim starship \
    brightnessctl wireplumber playerctl networkmanager bluez bluez-utils hyprpolkitagent \
    grim slurp wl-clipboard cliphist hypridle hyprpicker hyprsunset cava libnotify \
    python imagemagick ffmpeg qt6-multimedia ttf-jetbrains-mono-nerd ttf-nunito noto-fonts-cjk papirus-icon-theme \
    nautilus nm-connection-editor mpv zenity
```

```bash
git clone https://github.com/Crepco/shizuku-dots.git && cd shizuku-dots && ./install.sh
```

[install.sh](install.sh) symlinks each folder into `~/.config/`, backing up anything already there (`hyprland/` links to `~/.config/hypr/`). Put wallpapers in `~/Pictures/wallpapers` and pick one with `Super` + `Shift` + `W`.

### Login screen (optional)

```bash
sudo pacman -S --needed sddm && ./sddm/install.sh
```

Preview it, and only then switch it on:

```bash
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/shizuku
```

```bash
sudo systemctl enable sddm
```

If it ever fails to appear, press `Ctrl` + `Alt` + `F3`, log in, and run `sudo systemctl disable sddm`.

## Notes

- Made for a laptop panel (`eDP-1`); change the monitor block in [hyprland/hyprland.lua](hyprland/hyprland.lua) for other screens.
- The Quickshell autostart line there pins it to an AMD iGPU on a hybrid AMD + NVIDIA laptop. On other hardware, replace it with plain `quickshell`.
- Spotify recolours live on every wallpaper change if it runs with a local debug port: copy [spotify/spotify-launcher.conf](spotify/spotify-launcher.conf) to `~/.config/`. Without it, the new colours show the next time Spotify starts. Spotify updates (spotify-launcher) wipe spicetify; the units in [systemd/](systemd/) re-apply it automatically: copy them to `~/.config/systemd/user/` and run `systemctl --user enable --now spicetify-reapply.path`. The port only listens on 127.0.0.1, but any program running as you can use it to control Spotify.
- Clipboard history keeps the last 200 copies on disk. Use *Clear all* after copying anything secret.
- Quick notes save by themselves as you type. Each one is a Markdown file in `~/Documents/Notes`: Ctrl+N new, Ctrl+↑/↓ switch, Esc close. Deleting a note moves it to the Trash.
