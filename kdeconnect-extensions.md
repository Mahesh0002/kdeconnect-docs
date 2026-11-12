# KDE Connect Extensions & Add-ons Research

**Date:** 2026-11-12
**System:** Arch Linux (KDE Connect 26.08.2)

---

## Currently Installed (Arch Repo)

### Core Package
- **kdeconnect 26.08.2** - Main package from `extra/kdeconnect`

### Built-in Plugins (29 plugins in `/usr/lib/qt6/plugins/kdeconnect/`)
| Plugin | Description |
|--------|-------------|
| `kdeconnect_battery.so` | Phone battery status |
| `kdeconnect_clipboard.so` | Clipboard sync |
| `kdeconnect_connectivity_report.so` | Network diagnostics |
| `kdeconnect_contacts.so` | Contact access |
| `kdeconnect_digitizer.so` | Use phone as drawing tablet |
| `kdeconnect_findmyphone.so` | Ring phone to find it |
| `kdeconnect_findthisdevice.so` | Ring computer from phone |
| `kdeconnect_lockdevice.so` | Lock computer from phone |
| `kdeconnect_mmtelephony.so` | ModemManager telephony integration |
| `kdeconnect_mousepad.so` | Use phone as touchpad |
| `kdeconnect_mpriscontrol.so` | Control media on computer from phone |
| `kdeconnect_mprisremote.so` | Control media on phone from computer |
| `kdeconnect_notifications.so` | Phone notifications on desktop |
| `kdeconnect_pausemusic.so` | Pause music on call/notification |
| `kdeconnect_ping.so` | Connection test |
| `kdeconnect_presenter.so` | Presentation remote (slides) |
| `kdeconnect_remotecommands.so` | **Run custom commands from phone** |
| `kdeconnect_remotecontrol.so` | Media remote control |
| `kdeconnect_remotekeyboard.so` | Use phone as keyboard |
| `kdeconnect_remotesystemvolume.so` | Control system volume from phone |
| `kdeconnect_runcommand.so` | Execute arbitrary commands (security risk) |
| `kdeconnect_screensaver_inhibit.so` | Prevent sleep during activity |
| `kdeconnect_sendnotifications.so` | Send desktop notifications to phone |
| `kdeconnect_sftp.so` | Browse phone filesystem |
| `kdeconnect_share.so` | Share files/URLs to phone |
| `kdeconnect_shareinputdevices.so` | Share keyboard/mouse with phone |
| `kdeconnect_shareinputdevicesremote.so` | Remote input sharing |
| `kdeconnect_sms.so` | SMS messaging from desktop |
| `kdeconnect_systemvolume.so` | Volume sync |
| `kdeconnect_telephony.so` | Call handling |
| `kdeconnect_virtualmonitor.so` | **Use phone as second monitor** |

### Backends
- **LAN** (enabled) - Local network discovery
- **Bluetooth** (beta, disabled) - Bluetooth pairing

---

## AUR Packages (Install with `yay -S <package>`)

| Package | Description | Status |
|---------|-------------|--------|
| `firefox-extension-kdeconnect` | Firefox browser integration | Orphaned, outdated (2023) |
| `gconnect-git` | Vala/GTK implementation of KDE Connect | Active |
| `kdeconnect-minimal` | Daemon + CLI only (no GUI, KIO, Bluetooth) | Lightweight alternative |
| `kdeconnect-no-mdns` | Build without mDNS (for KDE bug 487719) | Specific use case |
| `hypr-kdeconnect-fix-git` | Fixes remote input on Hyprland | Hyprland users only |
| `kdeconnect-git` | Git development version | Bleeding edge |
| `cosmic-ext-applet-kdeconnect` | COSMIC desktop applet | COSMIC desktop |
| `cosmic-ext-connected-git` | COSMIC KDE Connect extension | COSMIC desktop |
| `musiclib` / `musiclib-cli` | Music library with KDE Connect sync | Music management |

---

## External / Non-Arch Extensions

| Tool | Platform | What it Adds |
|------|----------|--------------|
| **GSConnect** | GNOME Shell | Full KDE Connect integration for GNOME (install from extensions.gnome.org) |
| **KDE Connect Indicator** | Any (included) | System tray indicator (`kdeconnect-indicator`) |
| **KDE Connect + Tasker** | Android | Automation via Tasker/Automate apps |
| **KDE Connect + Termux** | Android | Run Linux commands on phone |
| **Barrier / Input Leap** | Cross-platform | Keyboard/mouse sharing (alternative to shareinputdevices) |

---

## Useful Built-in Features to Explore

### 1. Remote Commands (`kdeconnect_remotecommands.so`)
Create custom commands in `~/.config/kdeconnect/` that appear on your phone.
```bash
# Example: ~/.config/kdeconnect/commands.json
{
  "commands": [
    {"name": "Screenshot", "command": "grim - | wl-copy"},
    {"name": "Update System", "command": "yay -Syu --noconfirm"},
    {"name": "Backup", "command": "rsync -av ~/Documents /mnt/backup/"}
  ]
}
```

### 2. Virtual Monitor (`kdeconnect_virtualmonitor.so`)
Use phone/tablet as a second display - great for monitoring logs, chat, or reference material.

### 3. CLI Automation (`kdeconnect-cli`)
```bash
# List devices
kdeconnect-cli -l

# Send file to phone
kdeconnect-cli --share /path/to/file -d <device_id>

# Send SMS
kdeconnect-cli --send-sms "Hello" --destination "+1234567890" -d <device_id>

# Execute remote command on phone
kdeconnect-cli --execute-command <command_id> -d <device_id>

# Ring phone
kdeconnect-cli --ring -d <device_id>
```

### 4. Run Command (Advanced)
Enable in plugin settings → allows arbitrary command execution from phone (⚠️ security risk).

---

## Configuration Files

| File | Purpose |
|------|---------|
| `~/.config/kdeconnect/` | User config, remote commands |
| `~/.config/kdeconnectrc` | Main settings |
| `/usr/share/kdeconnect/` | System-wide plugin configs |
| `/etc/xdg/autostart/org.kde.kdeconnect.daemon.desktop` | Auto-start daemon |

---

## Next Steps to Investigate

- [ ] Set up **Remote Commands** for common tasks (screenshots, updates, backups)
- [ ] Test **Virtual Monitor** with Android tablet
- [ ] Explore **CLI scripting** for automation (cron + kdeconnect-cli)
- [ ] Check **GSConnect** if using GNOME on other machines
- [ ] Look into **KDE Connect + Tasker** for Android automation
- [ ] Test **Share Input Devices** for using phone as keyboard/mouse

---

## Commands Reference

```bash
# Daemon management
systemctl --user status kdeconnectd
systemctl --user restart kdeconnectd

# GUI settings
kdeconnect-app

# CLI tool
kdeconnect-cli --help

# List paired devices
kdeconnect-cli -l

# List available (reachable) devices
kdeconnect-cli -a

# Refresh device list
kdeconnect-cli --refresh
```

---

## Links

- [KDE Connect Website](https://kdeconnect.kde.org/)
- [KDE Connect GitLab](https://invent.kde.org/network/kdeconnect-kde)
- [GSConnect (GNOME)](https://extensions.gnome.org/extension/1319/gsconnect/)
- [KDE Connect Android App](https://play.google.com/store/apps/details?id=org.kde.kdeconnect_tp)
- [KDE Connect F-Droid](https://f-droid.org/packages/org.kde.kdeconnect_tp/)