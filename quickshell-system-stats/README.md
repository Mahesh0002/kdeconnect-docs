# System Stats → Phone (KDE Connect) — Quickshell snapshot

This folder is a **reference copy** of every file changed for the “System Stats to Phone” feature. Edit them here if you want, then copy them back to the live Quickshell config and reload the shell.

For setting this up on another machine that already has Quickshell and the `ii` config, see [PORTABLE-SETUP.md](PORTABLE-SETUP.md). The installer there checks dependencies, backs up before writing, copies the files, and patches `config.json`.

## Active config

Your running shell is:

```
qs -c ii
```

So the live QML directory is:

```
~/.config/quickshell/ii/
```

The JSON options file is **not** inside that folder; it is:

```
~/.config/illogical-impulse/config.json
```

The older `~/.config/quickshell/end4-pC/` copy is **not running** and is now stale.

## Files in this snapshot

| Snapshot file | Live destination | What changed |
|---|---|---|
| `active-config-ii/services/SystemStatsNotifier.qml` | `~/.config/quickshell/ii/services/SystemStatsNotifier.qml` | New singleton service. Sends heartbeat + spike notifications through KDE Connect using stable IDs. |
| `active-config-ii/scripts/system-stats-payload.sh` | `~/.config/quickshell/ii/scripts/system-stats-payload.sh` | Builds the multi-line dashboard body: bar meters, top 5 RAM consumers, and ActivityWatch context. |
| `active-config-ii/modules/common/Config.qml` | `~/.config/quickshell/ii/modules/common/Config.qml` | Added `systemStatsNotifier` JSON options block. |
| `active-config-ii/modules/settings/ServicesConfig.qml` | `~/.config/quickshell/ii/modules/settings/ServicesConfig.qml` | Replaced old “Phone Notifications” UI with “System Stats to Phone” UI. |
| `active-config-ii/shell.qml` | `~/.config/quickshell/ii/shell.qml` | Added `SystemStatsNotifier.load()` so the timer starts at shell boot, not only when Settings is opened. |

## How it works

- App name on the phone: **`System Stats`**
- Heartbeat notification ID: **`424242`** — updates in place every 60s by default.
- Spike notification ID: **`424243`** — only on threshold crossings, 5-minute cooldown per metric.
- The service uses `gdbus` to call `org.freedesktop.Notifications.Notify` with a constant `replaces_id`, so Android replaces one notification instead of stacking new ones.
- `expire_timeout` is **`-1`** (persistent). This is required because your KDE Connect plugin config has:

```ini
# ~/.config/kdeconnect/<device-id>/kdeconnect_sendnotifications/config
[General]
generalPersistent=true
```

With `generalPersistent=true`, KDE Connect drops any `Notify` call whose timeout is greater than 0. Our earlier `expire_timeout=1` was therefore filtered out and never reached the phone.

## Notification appearance (what is and isn't possible)

Stock KDE Connect Android renders desktop notifications with Android's standard
`NotificationCompat.BigTextStyle`:

- The notification **title is always the app name** (`System Stats`). It cannot
  be replaced by a custom view.
- The `summary` and `body` are concatenated into the big text, and **newlines
  are preserved**. That is what we use for the dashboard layout.
- HTML tags, custom colors, progress bars, buttons, and images are **not**
  forwarded to a fixed-ID notification. The desktop plugin only sends an icon
  on the very first notify (`replaces_id == 0`), which would break our stable
  ID, so we intentionally don't use it.

So the current body is a plain-text dashboard:

```
CPU ████░░░░░░ 42%  GPU ░░░░░░░░░░ 0%
RAM ██████░░░░ 58%  TEMP 44°C
────────────────────
TOP 5 RAM
1  qs                927M
2  opencode          628M
...
────────────────────
ACTIVITYWATCH
NOW  kitty — OC | ... [261s]
ACTIVE 19m
INPUT 0 clicks/keys (5m)
```

ActivityWatch is read from the local API at `http://127.0.0.1:5600/api/0/`:
the `currentwindow`, `afkstatus`, and `os.hid.input` buckets are discovered by
type, so the hostname-specific bucket IDs don't matter. If the API is down, the
body simply says `ACTIVITYWATCH offline`.

If you ever want a true custom Android panel (graphs, colors, tappable
buttons), that would require a separate phone app or an automation app such as
Tasker/MacroDroid — it cannot be done through the stock KDE Connect bridge.

## Current option values

From `~/.config/illogical-impulse/config.json`:

```json
"systemStatsNotifier": {
  "enabled": true,
  "intervalSeconds": 60,
  "spikeAlerts": true,
  "cpuThreshold": 0.8,
  "cpuJump": 0.2,
  "memoryThreshold": 0.65,
  "gpuThreshold": 0.9,
  "temperatureThreshold": 85,
  "cooldownMinutes": 5
}
```

## Manual test command

The `--` is required so `gdbus` does not treat `-1` as an option:

```bash
gdbus call --session \
  --dest org.freedesktop.Notifications \
  --object-path /org/freedesktop/Notifications \
  --method org.freedesktop.Notifications.Notify -- \
  "System Stats" 424242 "" \
  "Stats persistent probe OK" "expire -1" "[]" "{}" -1
```

## Reload

After copying files back, reload with:

**Super+N → right sidebar → “Reload Hyprland & Quickshell”**

The timer has `triggeredOnStart: true`, so you get one immediate update on reload, then one every `intervalSeconds`.

If the phone keeps showing the old test notification, the service did not load
the latest QML. Reload once more after the `Process.exec()` fix; the dashboard
helper is started with `payloadProc.exec([...])`, not `start()`, because
Quickshell's `Process` is driven by `exec()`/`running`.

## Persistence across reboot

Nothing about this feature lives only in a running process. All of it is on disk:

1. `~/.config/quickshell/ii/services/SystemStatsNotifier.qml`,
   `modules/common/Config.qml`, `modules/settings/ServicesConfig.qml`, and
   `shell.qml` are ordinary config files under your home directory.
2. `enabled: true` and the other options are stored in
   `~/.config/illogical-impulse/config.json`.
3. `shell.qml` calls `SystemStatsNotifier.load()` at shell boot, so the timer
   starts whenever Quickshell starts — no need to open Settings first.
4. `~/.config/hypr/hyprland/execs.lua` runs on the `hyprland.start` hook and
   launches `flock -n /tmp/qs.lock -c 'qs -c $qsConfig'` (with `qsConfig = ii`),
   so the correct config comes back after a reboot/login.
5. The same hook launches `kdeconnect-indicator`, and KDE Connect also has an
   XDG autostart unit, so the notification bridge comes back too.

Caveats after a cold boot:

- The first heartbeat can be sent before KDE Connect has reconnected to the
  phone. It is not lost permanently — the next 60s tick replaces the same
  fixed-ID notification once the device is reachable again.
- The phone must still be paired and reachable on the same network (or via the
  configured connection method) for KDE Connect to forward the notification.
- `~/.config/kdeconnect/<device-id>/kdeconnect_sendnotifications/config`
  with `generalPersistent=true` is also on disk, so the `-1` timeout remains
  the correct setting after reboot.
- The disabled `quickshell.service` systemd unit is intentionally not enabled:
  Hyprland already starts Quickshell, and enabling the unit would risk a second
  `qs` instance.

## MPRIS/media path findings

If you later want a true “now playing” style panel instead of a notification:

- KDE Connect’s `kdeconnect_mpriscontrol` plugin watches D-Bus services named `org.mpris.MediaPlayer2.*`.
- It reads `Identity`, `Metadata`, and `PlaybackStatus` and sends `kdeconnect.mpris` packets.
- Android renders those as a MediaSession.
- It skips `org.mpris.MediaPlayer2.kdeconnect.*` and `org.mpris.MediaPlayer2.playerctld`.
- Using this for stats would require exporting a small fake MPRIS player from a helper process. The fixed-ID notification approach is much simpler and already gives one persistent, updating notification.
