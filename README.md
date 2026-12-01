# KDE Connect Extensions Research

Documentation of KDE Connect plugins, extensions, and related tools for Linux (Arch/KDE).

## Contents

- [`kdeconnect-extensions.md`](kdeconnect-extensions.md) - Comprehensive research on:
  - 29 built-in plugins
  - 9 AUR packages
  - External extensions (GSConnect, Tasker, etc.)
  - Useful features (Remote Commands, Virtual Monitor, CLI automation)
  - Configuration files
  - Command reference

- [`quickshell-system-stats/`](quickshell-system-stats/) - QuickShell system stats widget with KDE Connect integration
  - [README](quickshell-system-stats/README.md) - Setup and usage
  - [PORTABLE-SETUP.md](quickshell-system-stats/PORTABLE-SETUP.md) - Portable installation guide
  - [install.sh](quickshell-system-stats/install.sh) - Automated installer

## Quick Start

```bash
# View the main research document
cat kdeconnect-extensions.md

# Install QuickShell system stats widget
cd quickshell-system-stats
./install.sh
```

## What's Included

### KDE Connect Plugin Research (`kdeconnect-extensions.md`)

A detailed catalog of:
- **Built-in plugins** (29): Battery, Clipboard, Find Device, Keyboard, Media Control, Notifications, Ping, Present Remote, Remote Input, Run Commands, SFTP, SMS, Telephony, etc.
- **AUR packages** (9): `kdeconnect-appimage`, `kdeconnect-git`, `gsconnect`, `kdeconnect-sms-git`, etc.
- **External tools**: GSConnect (GNOME Shell), KDE Connect CLI (`kdeconnect-cli`), Tasker integration (Android), `kdeconnect-send-notifications`
- **Configuration**: `~/.config/kdeconnect/`, device pairing, plugin settings
- **Automation examples**: Shell scripts for battery alerts, clipboard sync, media control via CLI

### QuickShell System Stats Widget (`quickshell-system-stats/`)

A QuickShell widget that displays system statistics (CPU, RAM, GPU, disk, network) with optional KDE Connect notifications for thresholds.

**Features:**
- Real-time system monitoring (CPU, memory, GPU, disks, network)
- Configurable thresholds with KDE Connect push notifications
- Portable setup — no system package installation required
- Works on Wayland (Hyprland, KWin) and X11
- Matugen/Wallust color integration for automatic theming

**Installation:**
```bash
cd quickshell-system-stats
./install.sh
```

Or follow the [portable setup guide](quickshell-system-stats/PORTABLE-SETUP.md) for manual installation.

## Requirements

- **KDE Connect**: `kdeconnect` package (Arch: `extra/kdeconnect`)
- **QuickShell** (for widget): `quickshell` (AUR or from source)
- **Matugen/Wallust** (optional): For automatic color theming from wallpaper
- **jq**, **bc**, **lm_sensors**, **nvidia-smi** (optional): For extended stats

## License

Public domain / CC0 — Feel free to copy, modify, and share.

---

*Research compiled for Arch Linux + KDE Plasma / Hyprland environments*