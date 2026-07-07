#!/usr/bin/env bash
#
# ═══════════════════════════════════════════════════════════════════════════
#   Heraberg desktop base — Fedora installer
#
#   Reproduces a working SDDM + Hyprland + Heraberg setup on a FRESH Fedora
#   Workstation install (GNOME base kept as fallback). No AUR, no makepkg —
#   Fedora repos, the ashbuk COPR, pip, and upstream-git source builds only.
#
#   Heraberg is a fork of Caelestia (github.com/caelestia-dots), rebranded and
#   adapted for a Fedora-native install path. Credit to the Caelestia authors
#   and to Quickshell (outfoxxed). Built from github.com/Hera-Berg/heraberg
#   and github.com/Hera-Berg/heraberg-cli.
#
#   Reconstructed from a known-working install on:
#     Fedora 44 Workstation, ASUS Zenbook UX5304M (Intel Meteor Lake, 2.8K OLED)
#
#   Run as your normal user from a fresh Fedora + GNOME session. sudo is called
#   where needed. Do NOT run as root. After it finishes, log out and pick the
#   "Hyprland" session at the SDDM login.
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

log()  { printf '\033[1;36m::\033[0m \033[1m%s\033[0m\n' "$*"; }
ok()   { printf '\033[1;32m ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m ✗ %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] && die "Do not run as root. Run as your user; sudo is called where needed."
command -v dnf >/dev/null || die "This installer is for Fedora (dnf not found)."

SRC="$HOME/.local/src/heraberg"
mkdir -p "$SRC"

# Resolve the repo root ONCE, up front, before any stage cd's elsewhere.
# (Computing this inside Stage 10 broke because earlier stages change directory.)
REPO_ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
DOTS="$REPO_ROOT/config"

log "Heraberg desktop base installer (SDDM + Hyprland + Heraberg)"
echo "Installs system packages (sudo), builds several components from source,"
echo "and switches your login manager to SDDM. GDM stays installed as fallback."
read -rp "Continue? [y/N] " a; [[ "${a,,}" == "y" ]] || exit 0

# ============================================================================
# STAGE 1 — COPR + build toolchain + base desktop packages
# ============================================================================
# The ashbuk COPR must be enabled FIRST: xdg-desktop-portal-hyprland (and
# Hyprland itself in Stage 2) live there. --skip-unavailable keeps the run
# going if a package is already installed or momentarily unavailable.
log "Stage 1/11 — COPR + toolchain and base packages"
sudo dnf copr enable -y ashbuk/Hyprland-Fedora
sudo dnf install -y --skip-unavailable \
  git cmake meson ninja-build gcc gcc-c++ \
  python3 python3-pip python3-build python3-installer \
  jq bc unzip curl \
  kitty wofi swaybg \
  grim slurp swappy \
  brightnessctl playerctl pavucontrol wireplumber \
  network-manager-applet mate-polkit \
  nautilus \
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
  qt6ct papirus-icon-theme
ok "Base packages installed"

# ============================================================================
# STAGE 2 — Hyprland (ashbuk COPR)
# ============================================================================
# The solopasha COPR failed on a libdisplay-info .so.2/.so.3 mismatch; ashbuk
# builds cleanly. hyprland-qtutils is NOT in this COPR (built from source in
# Stage 7). hyprlock/hypridle come from the same COPR.
log "Stage 2/11 — Hyprland (ashbuk COPR)"
sudo dnf install -y --skip-unavailable hyprland hyprlock hypridle
ok "Hyprland installed ($(hyprctl version 2>/dev/null | head -1 || echo installed))"

# ============================================================================
# STAGE 3 — Quickshell (from source)
# ============================================================================
# Fedora's repo quickshell (0.2.1) is TOO OLD for current Heraberg/Caelestia — it chokes
# on the `DefaultEnv` QML pragma. We build 0.3.x from source. If the repo
# package is present it is removed after our build installs, to avoid a stale
# /usr/bin/qs shadowing /usr/local/bin/qs.
#
# Deps discovered the hard way: the Qt6 *private*-devel packages (Quickshell
# needs QuickPrivate/CorePrivate), and pam-devel (the PAM auth service needs
# security/_pam_types.h). CRASH_HANDLER=OFF avoids needing breakpad.
log "Stage 3/11 — Quickshell (from source)"
sudo dnf install -y \
  qt6-qtbase-devel qt6-qtbase-private-devel \
  qt6-qtdeclarative-devel qt6-qtdeclarative-private-devel \
  qt6-qtsvg-devel qt6-qtwayland-devel qt6-qtshadertools-devel \
  qt6-qtmultimedia-devel \
  wayland-devel wayland-protocols-devel \
  pipewire-devel libdrm-devel mesa-libgbm-devel \
  polkit-devel cli11-devel jemalloc-devel \
  pam-devel

if [ ! -d "$SRC/quickshell/.git" ]; then
  git clone https://git.outfoxxed.me/quickshell/quickshell.git "$SRC/quickshell"
fi
cd "$SRC/quickshell"
git pull --ff-only || true
rm -rf build
cmake -GNinja -B build -DCMAKE_BUILD_TYPE=Release \
  -DCRASH_HANDLER=OFF \
  -DINSTALL_QML_PREFIX=lib64/qt6/qml
cmake --build build
sudo cmake --install build

# Remove the too-old repo package if it got pulled in, so our source qs wins.
if rpm -q quickshell >/dev/null 2>&1; then
  sudo dnf remove -y quickshell || true
fi
hash -r
ok "Quickshell installed ($(qs --version 2>/dev/null | head -1 || echo built))"

# ============================================================================
# STAGE 4 — libcava (linkable library, from source)
# ============================================================================
# Fedora's `cava` is the standalone PROGRAM, not the linkable library Heraberg (ex-Caelestia)
# links against. Build the LukashonakV fork into /usr/local/lib64 and register
# that path so libcava.so.0 resolves at runtime (the ldconfig step is essential).
log "Stage 4/11 — libcava (from source)"
sudo dnf install -y --skip-unavailable fftw-devel alsa-lib-devel pulseaudio-libs-devel \
  iniparser-devel SDL2-devel ncurses-devel portaudio-devel

if [ ! -d "$SRC/libcava/.git" ]; then
  git clone https://github.com/LukashonakV/cava.git "$SRC/libcava"
fi
cd "$SRC/libcava"
git pull --ff-only || true
rm -rf build
meson setup build --prefix=/usr/local --libdir=lib64
ninja -C build
sudo ninja -C build install
echo "/usr/local/lib64" | sudo tee /etc/ld.so.conf.d/heraberg-local-lib64.conf >/dev/null
sudo ldconfig
sudo ldconfig   # run twice; the cache occasionally needs a second pass
if ldconfig -p | grep -q libcava; then
  ok "libcava installed and linker cache updated"
elif [ -e /usr/local/lib64/libcava.so.0 ]; then
  warn "libcava installed to /usr/local/lib64 but not yet in ldconfig cache — continuing (run 'sudo ldconfig' if the shell fails to start)"
else
  die "libcava build/install appears to have failed (no libcava.so.0 present)"
fi

# ============================================================================
# STAGE 5 — Heraberg CLI (from source)
# ============================================================================
# Provides the `heraberg` command the shell + keybinds call (from Hera-Berg/heraberg-cli). Runtime python
# deps use --break-system-packages (Fedora Python is externally managed).
# NOTE: `python -m installer` here does NOT accept --overwrite-existing.
log "Stage 5/11 — Heraberg CLI (from source)"
if [ ! -d "$SRC/heraberg-cli/.git" ]; then
  git clone https://github.com/Hera-Berg/heraberg-cli.git "$SRC/heraberg-cli"
fi
cd "$SRC/heraberg-cli"
git pull --ff-only || true
pip install --break-system-packages materialyoucolor pillow numpy
rm -f dist/*.whl   # remove any stale wheels so the glob below matches exactly one
python -m build --wheel
# installer won't overwrite existing files — fully remove any prior install first
# (binary, package dir, and metadata) so re-runs don't hit FileExistsError.
sudo rm -f /usr/local/bin/heraberg
sudo rm -rf /usr/local/lib/python*/site-packages/heraberg
sudo rm -rf /usr/local/lib/python*/site-packages/heraberg-*.dist-info
sudo python -m installer dist/*.whl
hash -r
command -v heraberg >/dev/null && ok "CLI installed ($(command -v heraberg))" \
  || warn "CLI installed but 'heraberg' not on PATH (try a new shell)"

# ============================================================================
# STAGE 6 — Heraberg shell (from source)
# ============================================================================
# PKG_CONFIG_PATH must include /usr/local/lib64/pkgconfig so cmake finds the
# libcava from Stage 4. Installs into / so QML lands in /usr/lib/qt6/qml.
log "Stage 6/11 — Heraberg shell (from source)"
sudo dnf install -y --skip-unavailable libqalculate-devel aubio-devel lm_sensors-devel

SHELL_DIR="$HOME/.config/quickshell/heraberg"
mkdir -p "$HOME/.config/quickshell"
if [ ! -d "$SHELL_DIR/.git" ]; then
  git clone https://github.com/Hera-Berg/heraberg.git "$SHELL_DIR"
fi
cd "$SHELL_DIR"
git pull --ff-only || true
export PKG_CONFIG_PATH="/usr/local/lib64/pkgconfig:/usr/local/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
rm -rf build
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/ -DVERSION="${HERABERG_SHELL_VERSION:-2.1.0}"
cmake --build build
sudo cmake --install build
ok "Heraberg shell built and installed"

# ============================================================================
# STAGE 7 — hyprland-qtutils (from source)
# ============================================================================
# Not in the ashbuk COPR and no config key exists in 0.55.4 to suppress the
# "qtutils not found" popup — so we build it (and its hyprland-qt-support dep)
# from source. Also gives Hyprland working GUI dialogs.
log "Stage 7/11 — hyprland-qtutils (from source)"
sudo dnf install -y hyprutils-devel hyprlang-devel || \
  warn "hyprutils-devel/hyprlang-devel not found — qtutils build may fail (popup stays, harmless)"

if [ ! -d "$SRC/hyprland-qt-support/.git" ]; then
  git clone https://github.com/hyprwm/hyprland-qt-support.git "$SRC/hyprland-qt-support"
fi
cd "$SRC/hyprland-qt-support"
git pull --ff-only || true
rm -rf build
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DINSTALL_QML_PREFIX=lib64/qt6/qml
cmake --build build && sudo cmake --install build || warn "hyprland-qt-support build failed"

if [ ! -d "$SRC/hyprland-qtutils/.git" ]; then
  git clone https://github.com/hyprwm/hyprland-qtutils.git "$SRC/hyprland-qtutils"
fi
cd "$SRC/hyprland-qtutils"
git pull --ff-only || true
rm -rf build
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build && sudo cmake --install build || warn "hyprland-qtutils build failed (popup stays, harmless)"
command -v hyprland-dialog >/dev/null && ok "qtutils installed" || warn "qtutils not confirmed"

# ============================================================================
# STAGE 8 — Fonts
# ============================================================================
# Repo fonts + Material Symbols Rounded (Heraberg icon font, fixes icon boxes)
# + CaskaydiaCove Nerd Font.
log "Stage 8/11 — Fonts"
sudo dnf install -y --skip-unavailable rsms-inter-fonts google-rubik-fonts \
  fontawesome-fonts-all jetbrains-mono-fonts-all

mkdir -p "$HOME/.local/share/fonts"
cd "$HOME/.local/share/fonts"
[ -f "MaterialSymbolsRounded.ttf" ] || \
  curl -fsSL -o "MaterialSymbolsRounded.ttf" \
  "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf" \
  || warn "Material Symbols font fetch failed"
if [ ! -d "CascadiaCode" ]; then
  curl -fsSL -o CascadiaCode.zip \
    "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaCode.zip" \
    && unzip -o CascadiaCode.zip -d CascadiaCode && rm -f CascadiaCode.zip \
    || warn "Nerd Font fetch failed"
fi
fc-cache -f >/dev/null 2>&1 || true
ok "Fonts installed"

# ============================================================================
# STAGE 9 — Configs (Hyprland + SDDM) and switch to SDDM
# ============================================================================
log "Stage 9/11 — Writing configs and switching to SDDM"

# ---- Hyprland config (the exact working config) ----
# (no mkdir here — Stage 10 symlinks ~/.config/hypr from the repo)
# (Hyprland config is provided by the dotfiles symlink in Stage 10 — not written here)

# ---- SDDM: astronaut theme + the HiDPI/x11-cursor fixes ----
sudo dnf install -y --skip-unavailable sddm qt6-qtsvg qt6-qtvirtualkeyboard qt6-qtmultimedia \
  breeze-cursor-theme xorg-x11-server-Xorg xorg-x11-server-common

if [ ! -d /usr/share/sddm/themes/sddm-astronaut-theme ]; then
  sudo git clone -b master --depth 1 \
    https://github.com/keyitdev/sddm-astronaut-theme.git \
    /usr/share/sddm/themes/sddm-astronaut-theme
fi
sudo sed -i 's|^ConfigFile=.*|ConfigFile=Themes/japanese_aesthetic.conf|' \
  /usr/share/sddm/themes/sddm-astronaut-theme/metadata.desktop

sudo mkdir -p /etc/sddm.conf.d
sudo tee /etc/sddm.conf.d/theme.conf >/dev/null <<'EOF'
[Theme]
Current=sddm-astronaut-theme
EOF
# x11 greeter fixes the invisible cursor on this hardware; breeze_cursors +
# QT_SCREEN_SCALE_FACTORS=2 give a visible cursor at correct HiDPI size.
sudo tee /etc/sddm.conf.d/hidpi.conf >/dev/null <<'EOF'
[General]
DisplayServer=x11
GreeterEnvironment=QT_SCREEN_SCALE_FACTORS=2,QT_FONT_DPI=192

[Theme]
CursorTheme=breeze_cursors
CursorSize=48
EOF
ok "SDDM configured"

# Switch GDM -> SDDM
sudo systemctl disable gdm 2>/dev/null || true
sudo systemctl enable sddm
ok "Login manager set to SDDM"


# ============================================================================
# STAGE 10 — Dotfiles (symlink configs into ~/.config)
# ============================================================================
# Symlinks the tracked configs from this repo's config/ dir into ~/.config so
# that editing a live config edits the repo file directly (git tracks it).
# Any existing config is backed up to ~/.config/<name>.bak first.
log "Stage 10/11 — Dotfiles (symlinking configs)"
# REPO_ROOT and DOTS are computed at the top of the script (before any cd).

link_config() { # src_name  dest_path
  local src="$DOTS/$1"
  local dest="$2"
  [ -e "$src" ] || { warn "missing $src — skipping"; return; }
  # If dest is already the correct symlink, nothing to do
  if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then
    ok "$1 already linked"
    return
  fi
  # Back up an existing real file/dir (timestamped so repeated runs never collide),
  # then remove whatever is at dest (file, dir, or stale symlink) so ln can't fail.
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    mv "$dest" "$dest.bak.$(date +%s)"
    warn "backed up existing $dest"
  fi
  rm -rf "$dest"                      # handles dirs and stale symlinks
  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  ok "linked $1 -> $dest"
}

link_config hypr        "$HOME/.config/hypr"
link_config kitty       "$HOME/.config/kitty"
link_config nvim        "$HOME/.config/nvim"
link_config starship.toml "$HOME/.config/starship.toml"

# Verify the symlinks actually took — fail loudly rather than silently booting a
# default Hyprland config later.
for pair in "hypr:$HOME/.config/hypr" "kitty:$HOME/.config/kitty" \
            "nvim:$HOME/.config/nvim" "starship.toml:$HOME/.config/starship.toml"; do
  name="${pair%%:*}"; path="${pair#*:}"
  if [ -L "$path" ]; then
    ok "verified symlink: $name"
  else
    warn "SYMLINK FAILED for $name ($path is not a symlink) — fixing now"
    rm -rf "$path"
    ln -s "$DOTS/$name" "$path"
    [ -L "$path" ] && ok "re-linked $name" || die "could not symlink $name"
  fi
done

# ============================================================================
# STAGE 11 — Extras (Miku cursor, terminal niceties, bashrc)
# ============================================================================
log "Stage 11/11 — Cursor, starship, pokemon, bashrc"

# --- Starship prompt ---
if ! command -v starship >/dev/null; then
  curl -sS https://starship.rs/install.sh | sh -s -- -y
fi

# --- Miku cursor (cloned from source, Option B) ---
mkdir -p "$HOME/.local/share/icons"
if [ ! -d "$HOME/.local/share/icons/miku-cursor-linux" ]; then
  git clone --depth 1 https://github.com/supermariofps/hatsune-miku-windows-linux-cursors.git "$SRC/miku-cursors"
  cp -r "$SRC/miku-cursors/miku-cursor-linux" "$HOME/.local/share/icons/"
  ok "Miku cursor installed"
else
  ok "Miku cursor already present"
fi

# --- pokemon-colorscripts ---
if ! command -v pokemon-colorscripts >/dev/null; then
  git clone --depth 1 https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$SRC/pokemon-colorscripts"
  (cd "$SRC/pokemon-colorscripts" && sudo ./install.sh)
  ok "pokemon-colorscripts installed"
fi

# --- bashrc additions (idempotent: only append if our marker isn't present) ---
if ! grep -q "# ---- Heraberg dots ----" "$HOME/.bashrc"; then
  cat "$REPO_ROOT/bashrc.append" >> "$HOME/.bashrc"
  ok "bashrc additions appended"
else
  ok "bashrc additions already present"
fi

# ============================================================================
# Done (full)
# ============================================================================
echo
ok "Heraberg desktop + dotfiles fully installed."
echo
cat <<'EOF'
Next steps:
  1. Reboot:  systemctl reboot -i
  2. At the SDDM login, pick the "Hyprland" session, then log in.
  3. Open a terminal (Super+Return): you should see a Pokémon, the starship
     prompt, and the Miku cursor.

Your configs are now SYMLINKED from this repo into ~/.config — editing e.g.
~/.config/hypr/hyprland.conf edits the repo file, so `git commit` here tracks it.
EOF
