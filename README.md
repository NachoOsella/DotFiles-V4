<div align="center">

<img src="assets/screenshots/desktop.png" width="100%" alt="Hyprland desktop with the Bloodshell bar" style="border-radius: 10px; margin-bottom: 20px;">

# Hyprland dotfiles

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793d1?style=for-the-badge&logo=arch-linux&logoColor=white)](https://archlinux.org/)
[![Hyprland](https://img.shields.io/badge/Hyprland-00b4d8?style=for-the-badge&logo=hyprland&logoColor=white)](https://wiki.hyprland.org/)
[![Neovim](https://img.shields.io/badge/Neovim-57a143?style=for-the-badge&logo=neovim&logoColor=white)](https://neovim.io/)
[![Gruvbox](https://img.shields.io/badge/Gruvbox_Material-a89984?style=for-the-badge&logoColor=white)](https://github.com/sainnhe/gruvbox-material)

Arch + Hyprland the way I actually use it. Warm Gruvbox Material Dark Hard, tight 3 px corners, minimal margins, no animations I did not ask for, and everything reachable without leaving the keyboard.

Kitty · Fish · Starship · Bloodshell · Neovim · Yazi · Fastfetch

</div>

---

## Stack

I keep it simple. One tool per job, all tied together with Gruvbox Material Dark Hard.

| Area | What I use |
| --- | --- |
| Window manager | Hyprland with Hypridle |
| Shell | Fish + Starship |
| Terminal | Kitty |
| Editor | Neovim on top of LazyVim |
| Bar, launcher, and widgets | Bloodshell |
| File management | Yazi (terminal & file chooser via `xdg-desktop-portal-termfilechooser`), pcmanfm-qt |
| System | PipeWire, iwd with systemd-networkd, power-profiles-daemon, greetd with a Bloodshell greeter, [blood-top](https://github.com/NachoOsella/blood-top) as the task manager, Fastfetch, zathura, KeePassXC |

Wallpapers live in `assets/wallpapers`. The Death Star one in the header is the default.

## Design: Tint

Bloodshell, Hyprland and Kitty share one small design system called Tint.

- State is a tinted fill with colored text: green tint for on and selected, yellow for warnings, red for critical. No accent borders or underlines.
- 3 px corners everywhere. Depth comes from surface tones and 1 px frames, not shadows.
- Compact sizes: a 30 px bar with 22 px chips, 420 px popups 4 px below it, Hyprland gaps 3/5 with a 2 px border, Kitty padding 6, a 540 px launcher that shows each app's own icon.
- One control center (Super + C) summarizes Wi-Fi, Bluetooth, sound, display, media, CPU and memory telemetry, and battery. Every chevron drills into that area's own menu in place: Network, Sound, Bluetooth, Energy, System, Media, Notifications, Session. Back or Escape returns. The same menus also open from their own bar chip.

## Preview

<div align="center">

### Launcher
<img src="assets/screenshots/launcher.png" width="90%" alt="Bloodshell launcher with app icons" style="border-radius: 8px; margin-bottom: 24px;">

### Control center
<img src="assets/screenshots/control-center.png" width="90%" alt="Bloodshell control center" style="border-radius: 8px; margin-bottom: 24px;">

### Development
<img src="assets/screenshots/nvim-yazi.png" width="90%" alt="Neovim and Yazi" style="border-radius: 8px; margin-bottom: 24px;">

### Pi + Fastfetch
<img src="assets/screenshots/pi-fastfetch.png" width="90%" alt="Fish terminal with Fastfetch and Pi" style="border-radius: 8px;">

</div>

---

## Getting started

> [!WARNING]
> These are my personal dotfiles. The full bootstrap can install packages, link configs with GNU Stow, and enable or mask systemd services. System files under `/etc` are not versioned here. Skim the scripts first and run with `--dry-run` if you are not on my machine.

### Prerequisites

- Arch Linux. The bootstrap assumes `pacman` and `yay`.
- GNU Stow for the safe path. `sudo pacman -S stow`.
- Git.

If you just want a few configs, you do not need Arch. Stow works on any distro.

### 1. Clone

```bash
git clone https://github.com/NachoOsella/DotFiles-V4.git ~/dotfiles
cd ~/dotfiles
```

### 2. Pick how far you want to go

**A. Just the dotfiles. This is the safe default.**

Best if you want to steal an app or two without touching your system.

```bash
# every user config in the repo
./scripts/install-user.sh

# or pick what you need
./scripts/stow.sh install kitty nvim bloodshell
./scripts/stow.sh list
```

Preview before you link:

```bash
stow -n -v kitty nvim bloodshell
```

This path never installs packages, never writes to `/etc`, and never touches services.

**B. Full system bootstrap. Arch only, and mostly for me.**

This reproduces my whole machine. Run a dry run first. It shows exactly what would change and asks for nothing.

```bash
./scripts/bootstrap.sh --dry-run
./scripts/bootstrap.sh --yes
reboot
```

Without `--yes`, the script asks you to type `bootstrap` by hand. That pause is on purpose.

Useful flags:

```bash
./scripts/bootstrap.sh --dry-run --skip-packages   # skip pacman and AUR
./scripts/bootstrap.sh --skip-services             # skip systemd changes
./scripts/bootstrap.sh --host archlinux            # force a host overlay
```

> [!TIP]
> Start small. Even on Arch, I recommend linking a couple of Stow packages first and living with them for a day before you run the full bootstrap.

## How the repo is organized

Everything is a Stow package. Each folder at the root maps to `~/.config` or similar.

```
dotfiles/
├── assets/               # screenshots/ and wallpapers/
├── hypr/                 # Hyprland, Hypridle, keybinds in hypr/.config/hypr/hypr/binds.lua
├── bloodshell/           # bar, control center with drill-down menus, notifications, OSD, launcher, clipboard, calculator, screenshots
├── xdg-desktop-portal/   # Hyprland portal routing and Yazi terminal file chooser
├── kitty/ fish/ starship/# terminal stack
├── nvim/                 # LazyVim setup, plugins in lua/plugins/
├── yazi/ blood-top/ btop/ fastfetch/ lsd/ zathura/ gtk/ qt/ ...
├── packages/
│   ├── pacman.txt        # official packages
│   └── aur.txt           # AUR packages
├── hosts/archlinux/      # per-host overlays for packages and services
└── scripts/
    ├── bootstrap.sh      # full setup. packages + stow + services
    ├── install-user.sh   # safe alias for stow.sh install
    ├── stow.sh           # conflict-aware wrapper around GNU Stow
    ├── install-packages.sh / enable-services.sh
    └── preflight.sh / check.sh
```

Host-specific things live under `hosts/<host>`. If your hostname matches, the scripts layer those files on top of the defaults.

## What the bootstrap does when you let it

No surprises. Each step is a separate script you can run on its own.

- Installs packages from `packages/pacman.txt` and `packages/aur.txt` (plus any `hosts/<host>/packages` overlay) and installs [Bloodshell](https://github.com/NachoOsella/bloodshell) via its install script (`curl -fsSL https://raw.githubusercontent.com/NachoOsella/bloodshell/main/install.sh | bash`) and blood-top the same way, into `~/.local/bin`.
- Links user configs with GNU Stow. It checks for conflicts first and will not overwrite your files silently.
- Enables services listed in `hosts/<host>/services/system.txt` and `user.txt`, and masks units in `system-disable.txt` when a host defines it. On this host that means docker, iwd, systemd-networkd, greetd, power-profiles-daemon, sshd, and the PipeWire/WirePlumber user services.

Prefer the smaller scripts when you only want part of it:

```bash
./scripts/preflight.sh --dry-run
./scripts/install-packages.sh --dry-run
./scripts/enable-services.sh --dry-run
```

## A few notes

I use this setup every day, so I optimize for speed over novelty. Super + Return opens Kitty. Super + D opens the launcher. Super + C opens the control center, Super + Shift + N the notifications, Super + Shift + V the clipboard and Super + M the session menu. Super + h j k l moves focus, add Shift to move windows, add Ctrl to resize. Workspaces are Super + 1..0. The rest is in `hypr/.config/hypr/hypr/binds.lua`.

If the login screen fails or loops, follow [docs/greeter-recovery.md](docs/greeter-recovery.md) from another TTY.

If something looks off after stowing, run `stow -R` on that package or `scripts/check.sh` to see what the bootstrap expects.

Steal what you like, ignore the rest. If you fork it, make it yours. That is the whole point of dotfiles.
