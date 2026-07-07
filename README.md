# heraberg-dots

My personal Fedora desktop — a from-scratch **Hyprland + Heraberg** setup on
Fedora Workstation, with a themed SDDM login, from-source shell stack, and a
full Neovim config. One clone, one script, whole environment.

> **Heraberg** is my fork of [Caelestia](https://github.com/caelestia-dots),
> rebranded and adapted for a Fedora-native install path. The shell and CLI live
> in separate repos ([heraberg](https://github.com/Hera-Berg/heraberg),
> [heraberg-cli](https://github.com/Hera-Berg/heraberg-cli)); this repo is the
> dotfiles + the installer that ties everything together.

## Install

On a fresh Fedora Workstation (GNOME kept as fallback):

```bash
git clone https://github.com/Hera-Berg/heraberg-dots.git
cd heraberg-dots
./install.sh
```

Then reboot and pick the **Hyprland** session at the SDDM login.

## What's in it

- **Compositor:** Hyprland (ashbuk COPR), HiDPI scale 2, flat pointer accel,
  black background, blur/rounding/animations
- **Shell:** Heraberg (Quickshell 0.3.x built from source) — bar, launcher,
  notifications, dynamic color theming
- **Login:** SDDM with the astronaut theme (x11 greeter for a visible cursor on
  this hardware, HiDPI-scaled)
- **Terminal:** kitty (CaskaydiaCove Nerd Font, transparency) + starship prompt
  + pokemon-colorscripts on launch
- **Editor:** Neovim (lazy.nvim) — Catppuccin, Treesitter, Telescope, Neo-tree,
  indent guides, a custom dashboard
- **Cursor:** Hatsune Miku XCursor theme

## How it's structured

```
heraberg-dots/
├── install.sh          one script: builds the desktop + symlinks these configs
├── config/
│   ├── hypr/           → ~/.config/hypr
│   ├── kitty/          → ~/.config/kitty
│   ├── nvim/           → ~/.config/nvim
│   └── starship.toml   → ~/.config/starship.toml
└── bashrc.append       starship + pokemon lines added to ~/.bashrc
```

Configs are **symlinked** into `~/.config`, so editing a live config edits the
tracked file here — `git commit` captures changes with no copying.

## Hardware

Built and tested on an ASUS Zenbook UX5304M (Intel Meteor Lake, 2.8K OLED).
Other Fedora 44+ machines should work; hardware-specific bits (HiDPI scale,
brightness keycodes) are noted in the configs.

## Credits

Forked from **Caelestia** (caelestia-dots). Built on **Quickshell** (outfoxxed).
Cursor theme by supermariofps. Fedora install path and Heraberg branding are my
own contribution.
