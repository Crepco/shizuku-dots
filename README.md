# shizuku-dots

**Shizuku** — an Arch + Hyprland desktop that recolours itself from whatever wallpaper you pick. The whole shell is hand-written in [Quickshell](https://quickshell.org/) (QML): no separate bar, launcher, notification or wallpaper daemon.

![Desktop](screenshots/desktop.jpg)

| Dashboard | Wallpaper picker |
| --- | --- |
| ![Dashboard](screenshots/dashboard.jpg) | ![Picker](screenshots/picker.jpg) |
| **Terminal and Neovim** | **Login screen** |
| ![Terminal](screenshots/terminal.jpg) | ![Login](screenshots/login.jpg) |

<p align="center"><img src="screenshots/hover.png" alt="Hover card" width="480"></p>

## Three rices

`Super+D` chooses between them, `Super+Shift+D` goes to the next one. Each remembers its own wallpaper, light or dark and colour flavour, and only the one in use is loaded.

- **Shizuku**: three islands along the top, slanted cuts, a desktop clock. Everything below describes this one.
- **Sora**: a frame around the whole screen with a bar down the left side. Panels are not windows; the frame's own edge moves in to make them. The look is inspired by [Caelestia](https://github.com/caelestia-dots/shell); the code is written from scratch.
- **Tsukue** (机, a desk): a thin strip of icons on the right that opens into a column when the pointer rests on it. Time, search, open windows by name, today's list, music and every control live in it.

![Sora](screenshots/sora.jpg)

In Sora: rest the pointer on the top edge for the dashboard, or on an icon in the bar for its panel (the window title shows a live preview). Scroll the right edge for volume (upper half) and brightness (lower half), and click it for the side sheet. In the launcher `>` lists commands, `>wallpaper` and `>colours` choose those, and `:` finds an emoji. All other shortcuts are the same in every rice.

| Tsukue at rest | Open, under the pointer |
| --- | --- |
| ![Tsukue](screenshots/tsukue.jpg) | ![Tsukue, open](screenshots/tsukue-open.jpg) |

In Tsukue: rest the pointer on the strip and it opens over the windows; on the Wi-Fi, sound, battery or bell icon it opens with that page. `Super+C` keeps the column open, and windows make room for it. Click a window's name to go there, drag it onto another to move it to that workspace, middle-click to close it. Search shows its results in the column and also looks through your files and today's list; `+ milk` adds to that list. `Super+Shift+T` writes on it directly: `call the bank 11:30` rings at 11:30. Scroll the speaker for volume, right-click it to mute. Messages wait in the column, with a reply line for apps that take answers.

## Features

- **Colours from the wallpaper** (built in OKLCH), in dark and light mode, pushed live (switching light/dark ripples out from the cursor) to the shell, Hyprland borders, kitty, Neovim, GTK, the mouse cursor (a dot that opens into a ring over links; style, colour and size in Settings → Cursor), Spotify (spicetify), starship, fastfetch, btop, yazi, soft file and folder icons drawn for the rice and the login screen
- **Login entrance**: the screen fades up from black, the bar islands drop in one by one and the clock spins onto the time
- **Live wallpapers** (images, gifs, video) with a slanted carousel picker and wipe transition; paused under fullscreen apps and the lock screen
- **Dynamic island bar**: hover the clock for now playing, a visualiser, skip and volume; click for the dashboard, media, performance and controls
- **Live island**: while music plays the clock island shows the spinning record, title and live bars; volume, brightness and the charger appear in it too
- **Desktop clock**: an empty workspace shows a large clock, the weather, the lyric being sung and a visualiser on the wallpaper (Settings → Desktop: five clocks, and rain, snow, petals or fireflies in the air; by default the air follows the real weather)
- **Colour flavours**: the wallpaper's palette worn eight ways (soft, deep, rich, mono, duo, swapped, tonal, earthy) in Settings → Appearance
- **Now playing, full screen** (`Super+Y`): the cover cut on a slant, the record half out of it and the lyrics running down the slope; `Space`, `←` `→`, `N`, `P`, `Esc`
- **Dashboard**: clock, a living sky and the record in three slanted panes with the week underneath; its own **weather** page with the next 24 hours as a curve and the week below
- **Inbox and timers** (`Super+A`, or the bell): notifications by app, and timers you write as `10m tea` or `5:30pm call mom`; the next one counts down in the island
- **Song colours**: bars, rings and the player take a soft tone from the album art
- **Launcher**: apps, open windows, files (`/`), emoji (`:`) and kaomoji, shell actions, a calculator (`12*4.5`), conversions (`5 km in miles`), colours (`#e3a4ae`), timers (`10m tea`), terminal commands (`> htop`) and web search in one box
- **Power menu** cut from the wallpaper, and a **workspace overview** the screen zooms in and out of
- **Controls**: battery on a strip of wallpaper, live Wi-Fi and Bluetooth cards, light / dark cut from the wallpaper, focus lengths
- **Shortcuts** (`Super+/`) printed on a drawn keyboard; hold Shift or Ctrl to see that layer
- **Clipboard** (`Super+V`) with previews, by kind: pictures, links, text
- **Tiny dancers**: fourteen little characters who dance in the island, launcher, overview, power menu and dashboard, hopping to the music. Add your own with `quickshell/scripts/dancer.py add some.gif`. They are fan-made emotes from [7TV](https://7tv.app); the characters belong to their owners
- **Window switcher** (`Alt` + `Tab`): every window as a slanted slice with its live picture; a quick tap swaps back to the last one
- **Capture screen**: the screen freezes, windows snap, a loupe hits edges to the pixel. The shot slides in as an instant print you can pin above your windows, open or bin. The same screen records video (with or without sound, stop from the island) and copies colours
- **Wallpaper drift**: the wallpaper slides a little as you move between workspaces
- **Workspace overview** (`Super` + `Tab`): every workspace with live window previews; click to jump, drag a window to move it, middle-click to close it
- **Window layouts** (`Super+G`, or the small diagram in the overview): spiral, main and side, scrolling or one at a time, remembered per workspace
- **Admin password prompts** (pamac, gparted, pkexec…) drawn by the shell, styled like the lock screen; every password field has a show-password eye
- **Launcher, notifications, OSD, lock screen** and **clipboard history**
- **Settings window** (`Super` + `I`): wallpapers and slideshow, dark/light and palette, window gaps/rounding/blur/animations, sound, network, mouse and keyboard, editable keybinds, default and startup apps, battery saver, displays, lock and sleep timers
- **Idle handling**: dim, lock, screen off, and suspend on battery

## Keys

| Key | Action |
| --- | --- |
| `Super` + `R` | App launcher |
| `Super` + `D` | Choose a rice (`Shift`: the next one) |
| `Super` + `C` | Keep the column open, or fold it to the strip (Tsukue) |
| `Super` + `Shift` + `T` | Add something to today's list (Tsukue) |
| `Super` + `I` | Settings (lists every shortcut) |
| `Super` + `Shift` + `W` | Wallpaper picker |
| `Super` + `V` | Clipboard history |
| `Super` + `N` | Quick notes on paper (saved to `~/Documents/Notes`) |
| `Super` + `Z` | Focus mode: hides the bar, silences popups, dims the wallpaper for 25 min |
| `Super` + `/` | Every shortcut on one searchable sheet |
| `Super` + `Tab` | Workspace overview |
| `Super` + `G` | Change this workspace's window layout |
| `Super` + `A` | Inbox and timers |
| `Super` + `Y` | Now playing, full screen |
| `Super` + `L` | Lock |
| `Super` + `T` / `B` / `E` | Terminal / browser / files |
| `Super` + `Shift` + `S` | Screenshot a window or an area (`Print`: the whole screen) |
| `Super` + `Shift` + `R` | Record a window, an area or everything; again to stop |
| `Super` + `Shift` + `C` | Copy a colour from the screen |
| `Alt` + `Tab` | Window switcher |

## Install

### Arch

```bash
sudo pacman -S --needed hyprland quickshell kitty fastfetch btop yazi neovim starship \
    brightnessctl wireplumber playerctl networkmanager bluez bluez-utils hyprpolkitagent \
    grim slurp wf-recorder wl-clipboard cliphist hypridle hyprpicker hyprsunset cava libnotify \
    python imagemagick ffmpeg qt6-multimedia ttf-jetbrains-mono-nerd ttf-nunito noto-fonts-cjk papirus-icon-theme \
    nautilus xdg-desktop-portal-gnome nm-connection-editor mpv zenity
```

```bash
git clone https://github.com/Crepco/shizuku-dots.git && cd shizuku-dots && ./install.sh
```

[install.sh](install.sh) symlinks each folder into `~/.config/`, backing up anything already there (`hyprland/` links to `~/.config/hypr/`). Put wallpapers in `~/Pictures/wallpapers` and pick one with `Super` + `Shift` + `W`.

### Ubuntu

Needs **Ubuntu 26.10 or newer**. Older releases, 26.04 LTS included, ship a Hyprland without the Lua config this rice uses (0.55+) and no Quickshell.

```bash
sudo apt install git && git clone https://github.com/Crepco/shizuku-dots.git && cd shizuku-dots && ./install-ubuntu.sh
```

[install-ubuntu.sh](install-ubuntu.sh) checks your Ubuntu version, installs everything with apt, adds the two things Ubuntu doesn't package (the JetBrainsMono Nerd Font and yazi, from their GitHub releases into `~/.local`), then runs `install.sh`. Log out and pick **Hyprland (uwsm-managed)** at the login screen. Add `--yes` to skip apt's confirmation. The bar logo and lock screen show your distro's name and logo.

### Login screen (optional)

```bash
sudo pacman -S --needed sddm && ./sddm/install.sh      # Ubuntu: sudo apt install sddm && ./sddm/install.sh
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
- Focus mode (Super+Z or the Focus tile) ends by itself with a "take a break" notification; hover the timer at the top and click to end early. Other lengths: `qs ipc call focus start 50`.
- From a script: `qs ipc call rice set sora`, `qs ipc call desk face Words`, `qs ipc call desk mood petals`, `qs ipc call layout set scrolling`, `qs ipc call timers add "10m tea"`, `qs ipc call today add "call the bank 11:30"`.
- `lyrics` in a terminal shows synced lyrics for whatever is playing, one big word at a time with the whole line underneath: +/- make the word bigger or smaller (remembered), ←/→ nudge the timing, q quits. They come from a `.lrc` file next to local music, else [lrclib.net](https://lrclib.net) (the artist, title, album and length of the song are sent there), and are cached in `~/.cache/shizuku/lyrics`.
