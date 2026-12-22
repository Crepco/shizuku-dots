#!/usr/bin/env bash
# Shizuku on Ubuntu: installs everything the rice needs, then links the
# configs (./install.sh). Needs Ubuntu 26.10 or newer: older releases ship a
# Hyprland without the Lua config (0.55+) and no Quickshell.
#
#   ./install-ubuntu.sh          ask before installing
#   ./install-ubuntu.sh --yes    don't ask
#
# Uses sudo only for apt. The JetBrainsMono Nerd Font and yazi aren't in
# Ubuntu's archive, so they come from their official GitHub releases into
# ~/.local (fonts in ~/.local/share/fonts, yazi in ~/.local/bin).
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
yes=""
[ "${1:-}" = "--yes" ] || [ "${1:-}" = "-y" ] && yes="-y"

say()  { printf '\033[1;35m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m  %s\n' "$*"; }
die()  { printf '\033[1;31mxx\033[0m  %s\n' "$*" >&2; exit 1; }

# ── is this a new enough Ubuntu? ─────────────────────────────────────────
[ -r /etc/os-release ] || die "can't read /etc/os-release"
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
    *" ubuntu "*) ;;
    *) die "this installer is for Ubuntu (found: ${PRETTY_NAME:-unknown}). On Arch, follow the README." ;;
esac

say "Checking what ${PRETTY_NAME} offers…"
sudo apt-get update -qq

version_of() { apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ {print $2}'; }
hypr="$(version_of hyprland)"; qs="$(version_of quickshell)"
hypr_num="$(printf '%s' "$hypr" | grep -oE '^[0-9]+\.[0-9]+' || true)"
if [ -z "$hypr" ] || [ "$hypr" = "(none)" ] || [ -z "$qs" ] || [ "$qs" = "(none)" ] \
    || [ "$(printf '%s\n0.55\n' "$hypr_num" | sort -V | head -1)" != "0.55" ]; then
    die "Ubuntu ${VERSION_ID:-?} ships Hyprland ${hypr:-none} and Quickshell ${qs:-none}.
    Shizuku needs Hyprland 0.55+ (its Lua config) and Quickshell 0.3+, which Ubuntu has from 26.10 on.
    Upgrade to Ubuntu 26.10 or newer, then run this again."
fi
say "Hyprland ${hypr} and Quickshell ${qs} are available."
case "$hypr_num" in
    0.55|0.56) warn "Shizuku is made on Hyprland 0.57; ${hypr_num} should work, but if something looks off, a newer Ubuntu has 0.57." ;;
esac

# ── packages ─────────────────────────────────────────────────────────────
pkgs=(
    # desktop
    hyprland uwsm quickshell qml6-module-qtmultimedia xdg-desktop-portal-hyprland xdg-desktop-portal-gnome
    hypridle hyprpicker hyprsunset hyprpolkitagent
    # what the shell drives
    brightnessctl wireplumber playerctl network-manager nm-connection-editor bluez libnotify-bin
    grim slurp wf-recorder wl-clipboard cliphist cava
    # the wallpaper colours / icons script
    python3 imagemagick ffmpeg libgtk-3-bin libsecret-tools
    # apps the rice themes
    kitty fastfetch btop starship neovim nautilus mpv zenity
    # fonts and icons
    fonts-nunito fonts-noto-cjk fonts-noto-color-emoji papirus-icon-theme
    # for the downloads below
    curl unzip xz-utils fontconfig git
)
say "Installing ${#pkgs[@]} packages with apt"
sudo apt-get install $yes --no-install-recommends "${pkgs[@]}"

# ── JetBrainsMono Nerd Font (icons in the bar, terminal, fastfetch) ──────
if fc-list : family | grep -qi "JetBrainsMono Nerd Font"; then
    say "JetBrainsMono Nerd Font is already installed"
else
    say "Downloading JetBrainsMono Nerd Font (github.com/ryanoasis/nerd-fonts)"
    tmp="$(mktemp -d)"
    curl -fL --retry 3 -o "$tmp/font.tar.xz" \
        https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
    mkdir -p "$HOME/.local/share/fonts/JetBrainsMonoNerd"
    tar -xJf "$tmp/font.tar.xz" -C "$HOME/.local/share/fonts/JetBrainsMonoNerd" --wildcards '*.ttf'
    rm -rf "$tmp"
    fc-cache -f >/dev/null
fi

# ── yazi (terminal file manager) ─────────────────────────────────────────
if command -v yazi >/dev/null; then
    say "yazi is already installed"
else
    arch="$(uname -m)"
    case "$arch" in
        x86_64|aarch64) ;;
        *) arch="" ;;
    esac
    if [ -n "$arch" ]; then
        say "Downloading yazi (github.com/sxyazi/yazi) into ~/.local/bin"
        tmp="$(mktemp -d)"
        curl -fL --retry 3 -o "$tmp/yazi.zip" \
            "https://github.com/sxyazi/yazi/releases/latest/download/yazi-${arch}-unknown-linux-gnu.zip"
        unzip -q "$tmp/yazi.zip" -d "$tmp"
        mkdir -p "$HOME/.local/bin"
        install -m755 "$tmp"/yazi-*/yazi "$tmp"/yazi-*/ya "$HOME/.local/bin/"
        rm -rf "$tmp"
    else
        warn "no yazi build for $(uname -m); skipping it"
    fi
fi

# ── link the configs ─────────────────────────────────────────────────────
say "Linking the configs (existing ones are backed up)"
"$dir/install.sh"

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) warn "~/.local/bin isn't on your PATH yet; log out and back in (Ubuntu adds it when it exists)." ;;
esac

cat <<EOF

$(printf '\033[1;35m')Shizuku is installed.$(printf '\033[0m')
  1. Log out, and at the login screen pick "Hyprland (uwsm-managed)" from the session menu.
  2. Super+/ shows every shortcut. Super+Shift+W picks a wallpaper
     (put images, gifs or videos in ~/Pictures/wallpapers first).
  3. Optional, the Shizuku login screen: sudo apt install sddm && ./sddm/install.sh
EOF
