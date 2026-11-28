# Portable setup: System Stats → Phone

Short answer: **yes — if the target system already has Quickshell and the same Illogical Impulse `ii` config tree**, this repo is enough to reproduce the feature.

This feature is an **integration into an existing Quickshell config**, not a standalone app. It cannot create a working desktop shell from nothing.

## Required on the target system

| Requirement | Why it is needed | Quick check |
|---|---|---|
| Quickshell installed | Runs `qs -c ii` | `command -v qs` |
| The `ii` config installed | Provides all other QML modules | `test -d ~/.config/quickshell/ii` |
| `services/ResourceUsage.qml` | Supplies CPU/GPU/RAM/temp values | `test -f ~/.config/quickshell/ii/services/ResourceUsage.qml` |
| `~/.config/illogical-impulse/config.json` | Stores the `systemStatsNotifier` options | `test -f ~/.config/illogical-impulse/config.json` |
| KDE Connect paired + `sendnotifications` enabled | Forwards the D-Bus notification to Android | phone appears in KDE Connect |
| `generalPersistent=true` in the KDE Connect plugin config | Otherwise notifications with timeout `-1` are dropped | see `kdeconnect-sendnotifications.example` |
| `gdbus`, `bash`, `ps`, `awk`, `head`, `date`, `python3` | Used by the notifier and helper | `command -v gdbus jq curl` |
| `curl` + `jq` | Only needed for the ActivityWatch section | optional; script degrades gracefully |
| ActivityWatch on `127.0.0.1:5600` | Provides current-window/AFK/input context | optional; shows `ACTIVITYWATCH offline` otherwise |

## Install

From this folder:

```bash
./install.sh --dry-run
./install.sh
```

The script:

1. Checks that the target really looks like the `ii` Quickshell config.
2. Backs up every file it touches into `~/.config/quickshell/ii/.system-stats-backup-<timestamp>/`.
3. Copies the five snapshot files into place.
4. Patches `~/.config/illogical-impulse/config.json` with the `systemStatsNotifier` block, filling in only missing keys.
5. Verifies the copied files and the JSON.

If your paths are different:

```bash
QS_II_CONFIG=/path/to/ii \
II_CONFIG_JSON=/path/to/config.json \
./install.sh
```

## Important limitation

The installer copies **full files**, not small patches. That is safe when the target has the same `ii` version as the snapshot. If the target has a different `ii` version, do **not** blindly copy these files — merge only these parts instead:

- `services/SystemStatsNotifier.qml` — new file, copy as-is.
- `scripts/system-stats-payload.sh` — new file, copy as-is.
- `modules/common/Config.qml` — add only the `systemStatsNotifier` options block.
- `modules/settings/ServicesConfig.qml` — replace only the old “Phone Notifications” section with “System Stats to Phone”.
- `shell.qml` — add only `SystemStatsNotifier.load()` inside `Component.onCompleted`.

## After install

1. Reload Quickshell: **Super+N → right sidebar → “Reload Hyprland & Quickshell”**.
2. Make sure the phone is paired and reachable in KDE Connect.
3. Confirm the plugin config contains `generalPersistent=true` (template: `kdeconnect-sendnotifications.example`).
4. Optional: start ActivityWatch so the dashboard includes `NOW`, `ACTIVE`, and `INPUT` lines.

You should get one **`System Stats`** notification on the phone that updates in place. The first heartbeat can be missed if KDE Connect has not reconnected yet; the next 60-second tick replaces the same notification.

## Verify

```bash
# Quickshell memory/process
ps -o pid,rss,args -p "$(pgrep -x qs)"

# The JSON block
python3 -c 'import json; print(json.load(open("$HOME/.config/illogical-impulse/config.json"))["systemStatsNotifier"])'

# Manual D-Bus probe (same ID, so it replaces the heartbeat)
gdbus call --session \
  --dest org.freedesktop.Notifications \
  --object-path /org/freedesktop/Notifications \
  --method org.freedesktop.Notifications.Notify -- \
  "System Stats" 424242 "" \
  "Stats persistent probe OK" "expire -1" "[]" "{}" -1
```

## If you lose the live files

- The installer’s backup directory contains the exact pre-install versions.
- The snapshot in `active-config-ii/` contains the working versions.
- `SHA256SUMS` verifies the snapshot has not been altered:

```bash
sha256sum -c SHA256SUMS
```

## What this repo does not do

- It does not pair KDE Connect for you.
- It does not install or enable a systemd unit; Hyprland is expected to start `qs`.
- It does not install ActivityWatch.
- It does not guarantee compatibility with a different `ii` version.
