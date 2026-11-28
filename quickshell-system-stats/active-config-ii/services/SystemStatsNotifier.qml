pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

/**
 * Sends a compact system dashboard to the phone through KDE Connect's stock
 * notification bridge. Two notifications are used, both with fixed
 * replacesIds, so they update in place instead of flooding the drawer:
 *
 *   424242 - live status, refreshed every interval
 *   424243 - spike alert, refreshed only when a metric jumps
 *
 * Android renders these with NotificationCompat.BigTextStyle, so the body is
 * plain multi-line text (no custom layout/HTML), but it stays readable and
 * can include top RAM consumers and ActivityWatch context.
 */
Singleton {
    id: root

    property bool enabled: Config.options?.systemStatsNotifier?.enabled ?? false
    property int intervalMs: (Config.options?.systemStatsNotifier?.intervalSeconds ?? 60) * 1000
    property bool spikeAlerts: Config.options?.systemStatsNotifier?.spikeAlerts ?? true
    property real cpuThreshold: Config.options?.systemStatsNotifier?.cpuThreshold ?? 0.85
    property real cpuJump: Config.options?.systemStatsNotifier?.cpuJump ?? 0.20
    property real memoryThreshold: Config.options?.systemStatsNotifier?.memoryThreshold ?? 0.90
    property real gpuThreshold: Config.options?.systemStatsNotifier?.gpuThreshold ?? 0.90
    property real temperatureThreshold: Config.options?.systemStatsNotifier?.temperatureThreshold ?? 85
    property int cooldownMs: (Config.options?.systemStatsNotifier?.cooldownMinutes ?? 5) * 60000

    readonly property int statusId: 424242
    readonly property int alertId: 424243
    readonly property string appName: "System Stats"

    property real prevCpu: -1
    property real prevMemory: -1
    property real prevGpu: -1
    property real prevTemp: -1
    property var lastAlert: ({})

    property int lastCpuPct: 0
    property int lastGpuPct: 0
    property int lastMemPct: 0
    property int lastTempC: 0
    property string lastTempText: "N/A"

    Timer {
        interval: root.intervalMs
        running: root.enabled && Config.ready
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    // The dashboard body is assembled by a small shell helper so QML does not
    // have to spawn one process per data source. It is called once per tick.
    Process {
        id: payloadProc
        stdout: StdioCollector {
            onStreamFinished: {
                const body = text.trim();
                root.sendNotification(root.statusId, root.statusSummary(), body);
            }
        }
    }

    function statusSummary() {
        return `CPU ${lastCpuPct}% · GPU ${lastGpuPct}% · RAM ${lastMemPct}% · ${lastTempText}`;
    }

    function sendNotification(id, summary, body) {
        // replaces_id is forwarded by KDE Connect as the packet id, so the
        // phone keeps updating the same notification. expire_timeout=-1 keeps
        // the desktop copy alive too, which KDE Connect requires here because
        // generalPersistent=true drops notifications with a positive timeout.
        const text = body === undefined ? "" : body;
        Quickshell.execDetached(["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify", "--",
            root.appName, String(id), "", summary, text, "[]", "{}", "-1"])
    }

    function load() {
        return root.enabled;
    }

    function sendTestNotification() {
        root.sendNotification(root.statusId, "System Stats test",
            "CPU ████░░░░░░ 42% · GPU ░░░░░░░░░░ 0%\n" +
            "RAM ██████░░░░ 58% · TEMP 44°C\n" +
            "────────────────────\nTOP 5 RAM\n" +
            "1  qs          927M\n2  opencode    628M\n" +
            "────────────────────\nACTIVITYWATCH\nNOW  kitty — test")
        root.sendNotification(root.alertId, "⚠ Spike alert test", "CPU 94% (was 31%)")
    }

    function sample() {
        const cpu = ResourceUsage.cpuUsage
        const memory = ResourceUsage.memoryUsedPercentage
        const gpu = ResourceUsage.gpuUsage
        const temp = ResourceUsage.cpuTemp

        const cpuPct = Math.round(cpu * 100)
        const memPct = Math.round(memory * 100)
        const gpuPct = Math.round(gpu * 100)
        const tempText = temp > 0 ? `${Math.round(temp)}°C` : "N/A"

        root.lastCpuPct = cpuPct
        root.lastMemPct = memPct
        root.lastGpuPct = gpuPct
        root.lastTempC = temp > 0 ? Math.round(temp) : 0
        root.lastTempText = tempText

        if (!payloadProc.running) {
            payloadProc.exec(["bash", Quickshell.shellPath("scripts/system-stats-payload.sh"),
                String(root.lastCpuPct), String(root.lastGpuPct),
                String(root.lastMemPct), String(root.lastTempC)])
        }

        root.checkSpikes(cpu, memory, gpu, temp, cpuPct, memPct, gpuPct)

        root.prevCpu = cpu
        root.prevMemory = memory
        root.prevGpu = gpu
        root.prevTemp = temp
    }

    function checkSpikes(cpu, memory, gpu, temp, cpuPct, memPct, gpuPct) {
        if (!root.spikeAlerts) return

        const now = Date.now()
        const alerts = []
        const last = root.lastAlert

        if (cpu >= root.cpuThreshold && root.prevCpu >= 0 &&
            cpu - root.prevCpu >= root.cpuJump &&
            now - (last.cpu ?? 0) > root.cooldownMs) {
            alerts.push(`CPU spike ${cpuPct}% (was ${Math.round(root.prevCpu * 100)}%)`)
            last.cpu = now
        }

        if (memory >= root.memoryThreshold && now - (last.memory ?? 0) > root.cooldownMs) {
            alerts.push(`RAM ${memPct}%`)
            last.memory = now
        }

        if (gpu >= root.gpuThreshold && root.prevGpu >= 0 &&
            gpu - root.prevGpu >= root.cpuJump &&
            now - (last.gpu ?? 0) > root.cooldownMs) {
            alerts.push(`GPU spike ${gpuPct}% (was ${Math.round(root.prevGpu * 100)}%)`)
            last.gpu = now
        }

        if (temp > 0 && temp >= root.temperatureThreshold &&
            now - (last.temp ?? 0) > root.cooldownMs) {
            alerts.push(`CPU temp ${Math.round(temp)}°C`)
            last.temp = now
        }

        root.lastAlert = last
        if (alerts.length > 0) root.sendNotification(root.alertId, "⚠ Spike detected", alerts.join(" | "))
    }
}
