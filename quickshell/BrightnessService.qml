pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: service

    property bool initialized: false
    readonly property bool busy: detectProc.running || _refreshQueued
    property string primaryConnector: ""
    property int barBrightness: -1
    property int monitorCount: 0
    property string backlightDevice: ""
    property int backlightMax: 0

    // Internal mutable state
    property bool _refreshQueued: false
    property string _activeWriteId: ""
    property var _pendingWrites: ({})

    readonly property ListModel monitors: ListModel {}

    function hasPendingWrites() {
        return Object.keys(_pendingWrites).length > 0
    }

    function updateBarState() {
        monitorCount = monitors.count
        if (monitors.count === 0) {
            barBrightness = -1
            return
        }
        if (primaryConnector !== "") {
            for (var i = 0; i < monitors.count; i++) {
                var item = monitors.get(i)
                if (item.connector === primaryConnector) {
                    barBrightness = item.brightness
                    return
                }
            }
        }
        barBrightness = monitors.get(0).brightness
    }

    function refreshBacklight() {
        if (backlightFile.path !== "")
            backlightFile.reload()
    }

    function refresh() {
        refreshBacklight()
        if (detectProc.running)
            return
        if (writeProc.running || hasPendingWrites() || applyDebounce.running) {
            _refreshQueued = true
            return
        }
        _refreshQueued = false
        if (!primaryProc.running)
            primaryProc.running = true
        detectProc.running = true
    }

    function syncBacklightFromSysfs(rawText) {
        if (backlightDevice === "" || backlightMax <= 0)
            return
        if (_activeWriteId === backlightDevice || Object.prototype.hasOwnProperty.call(_pendingWrites, backlightDevice))
            return
        var cur = parseInt((rawText || "").trim(), 10)
        if (isNaN(cur))
            return
        var pct = Math.max(0, Math.min(100, Math.round(cur * 100 / backlightMax)))
        for (var i = 0; i < monitors.count; i++) {
            var m = monitors.get(i)
            if (m.monType === "backlight" && m.monId === backlightDevice) {
                if (m.brightness !== pct) {
                    monitors.setProperty(i, "brightness", pct)
                    updateBarState()
                }
                return
            }
        }
    }

    function emitBrightnessOsd(pct) {
        var clamped = Math.max(0, Math.min(100, Math.round(pct)))
        Quickshell.execDetached([
            "swayosd-client",
            "--custom-icon", "display-brightness-symbolic",
            "--custom-progress", (clamped / 100.0).toFixed(2),
            "--custom-progress-text", clamped + "%"
        ])
    }

    function setMonitorBrightness(id, pct) {
        var clamped = Math.max(0, Math.min(100, Math.round(pct)))
        for (var i = 0; i < monitors.count; i++) {
            var m = monitors.get(i)
            if (m.monId === id) {
                if (m.brightness === clamped)
                    return
                monitors.setProperty(i, "brightness", clamped)
                updateBarState()
                _pendingWrites[id] = clamped
                applyDebounce.restart()
                return
            }
        }
    }

    function adjustAll(delta, emitOsd) {
        if (monitors.count === 0)
            return
        var anyChanged = false
        for (var i = 0; i < monitors.count; i++) {
            var m = monitors.get(i)
            var clamped = Math.max(0, Math.min(100, Math.round(m.brightness + delta)))
            if (clamped !== m.brightness) {
                monitors.setProperty(i, "brightness", clamped)
                _pendingWrites[m.monId] = clamped
                anyChanged = true
            }
        }
        if (anyChanged) {
            updateBarState()
            applyDebounce.restart()
        }
        if (emitOsd !== false && barBrightness >= 0)
            emitBrightnessOsd(barBrightness)
    }

    function findMonitor(id) {
        for (var i = 0; i < monitors.count; i++) {
            var m = monitors.get(i)
            if (m.monId === id)
                return m
        }
        return null
    }

    function flushNextWrite() {
        if (writeProc.running || detectProc.running)
            return
        var keys = Object.keys(_pendingWrites)
        if (keys.length === 0) {
            if (_refreshQueued) {
                _refreshQueued = false
                refresh()
            }
            return
        }
        var id = keys[0]
        var pct = _pendingWrites[id]
        delete _pendingWrites[id]

        var mon = findMonitor(id)
        if (!mon) {
            flushNextWrite()
            return
        }

        if (mon.monType === "backlight") {
            writeProc.command = ["brightnessctl", "-c", "backlight", "-d", mon.monId, "set", pct + "%"]
        } else {
            var raw = Math.max(0, Math.min(mon.maxValue, Math.round(pct * mon.maxValue / 100)))
            writeProc.command = ["ddcutil", "--bus", mon.monId, "setvcp", "10", String(raw)]
        }
        _activeWriteId = mon.monId
        writeProc.running = true
    }

    function applyPrimaryOrdering() {
        if (monitors.count === 0) {
            updateBarState()
            return
        }
        var primaryIdx = -1
        for (var i = 0; i < monitors.count; i++) {
            var isPri = (primaryIdx === -1 && primaryConnector !== "" && monitors.get(i).connector === primaryConnector)
            if (monitors.get(i).isPrimary !== isPri)
                monitors.setProperty(i, "isPrimary", isPri)
            if (isPri)
                primaryIdx = i
        }
        if (primaryIdx > 0)
            monitors.move(primaryIdx, 0, 1)
        updateBarState()
    }

    function reconcileMonitors(parsed) {
        var byId = {}
        for (var i = 0; i < parsed.length; i++)
            byId[parsed[i].monId] = parsed[i]

        // Remove disappeared monitors
        for (var r = monitors.count - 1; r >= 0; r--) {
            if (!Object.prototype.hasOwnProperty.call(byId, monitors.get(r).monId))
                monitors.remove(r, 1)
        }

        // Update existing rows in-place and append newly discovered monitors
        for (var j = 0; j < parsed.length; j++) {
            var entry = parsed[j]
            var existingIdx = -1
            for (var k = 0; k < monitors.count; k++) {
                if (monitors.get(k).monId === entry.monId) {
                    existingIdx = k
                    break
                }
            }
            if (existingIdx >= 0) {
                var cur = monitors.get(existingIdx)
                if (cur.monType !== entry.monType) monitors.setProperty(existingIdx, "monType", entry.monType)
                if (cur.connector !== entry.connector) monitors.setProperty(existingIdx, "connector", entry.connector)
                if (cur.model !== entry.model) monitors.setProperty(existingIdx, "model", entry.model)
                if (cur.label !== entry.label) monitors.setProperty(existingIdx, "label", entry.label)
                if (cur.brightness !== entry.brightness) monitors.setProperty(existingIdx, "brightness", entry.brightness)
                if (cur.maxValue !== entry.maxValue) monitors.setProperty(existingIdx, "maxValue", entry.maxValue)
            } else {
                monitors.append(entry)
            }
        }
        applyPrimaryOrdering()
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            hotplugDebounce.restart()
        }
    }

    Timer {
        id: hotplugDebounce
        interval: 500
        repeat: false
        onTriggered: service.refresh()
    }

    FileView {
        id: backlightFile
        path: service.backlightDevice !== ""
            ? ("/sys/class/backlight/" + service.backlightDevice + "/brightness")
            : ""
        watchChanges: path !== ""
        preload: path !== ""
        printErrors: false
        onFileChanged: reload()
        onLoaded: service.syncBacklightFromSysfs(text())
    }

    Process {
        id: primaryProc
        running: true
        command: ["mmsg", "get", "all-monitors"]

        stdout: StdioCollector {
            onStreamFinished: {
                var detected = ""
                var raw = text.trim()
                if (raw.length > 0) {
                    try {
                        var parsed = JSON.parse(raw)
                        var list = Array.isArray(parsed) ? parsed : (parsed && Array.isArray(parsed.monitors) ? parsed.monitors : [])
                        for (var i = 0; i < list.length; i++) {
                            if (list[i].primary === true || list[i].is_primary === true) {
                                detected = list[i].name || ""
                                break
                            }
                        }
                        if (detected === "" && list.length > 0 && list[0].name)
                            detected = list[0].name
                    } catch (e) {
                        // Ignore non-JSON output and fall back to Quickshell.screens
                    }
                }
                if (detected === "" && Quickshell.screens.length > 0)
                    detected = Quickshell.screens[0].name
                if (detected !== "" && detected !== service.primaryConnector) {
                    service.primaryConnector = detected
                    service.applyPrimaryOrdering()
                }
            }
        }
    }

    Process {
        id: detectProc
        running: true
        command: [
            "sh", "-c",
            "if command -v brightnessctl >/dev/null 2>&1; then " +
            "  edp=''; " +
            "  for s in /sys/class/drm/card*-eDP-*/status /sys/class/drm/card*-LVDS-*/status /sys/class/drm/card*-DSI-*/status; do " +
            "    [ -r \"$s\" ] || continue; " +
            "    if [ \"$(cat \"$s\" 2>/dev/null)\" = 'connected' ]; then " +
            "      edp=$(printf '%s' \"$s\" | sed 's|.*/card[0-9]*-||; s|/status$||'); " +
            "      break; " +
            "    fi; " +
            "  done; " +
            "  if [ -z \"$edp\" ]; then " +
            "    edp=$(ls -d /sys/class/drm/card*-eDP-* 2>/dev/null | head -n 1 | sed 's|.*/card[0-9]*-||'); " +
            "  fi; " +
            "  [ -n \"$edp\" ] || edp='eDP-1'; " +
            "  brightnessctl -m -c backlight 2>/dev/null | awk -F, -v edp=\"$edp\" '" +
            "    NF >= 5 && $1 != \"\" { " +
            "      pct = $4; sub(/%$/, \"\", pct); " +
            "      if (pct == \"\" || $5 + 0 <= 0) next; " +
            "      is_acpi = ($1 ~ /^acpi_video/); " +
            "      if (!found || (best_acpi && !is_acpi)) { " +
            "        found = 1; best_acpi = is_acpi; " +
            "        best_dev = $1; best_pct = pct; best_max = $5; " +
            "      } " +
            "    } " +
            "    END { " +
            "      if (found) printf \"backlight|%s|%s|Built-in Display|%s|%s\\n\", best_dev, edp, best_pct, best_max; " +
            "    } " +
            "  '; " +
            "fi; " +
            "if command -v ddcutil >/dev/null 2>&1; then " +
            "  ddcutil detect 2>/dev/null | awk '" +
            "    function flush() { if (valid && bus != \"\") printf \"%s|%s|%s\\n\", bus, conn, model; valid=0; bus=\"\"; conn=\"\"; model=\"\"; } " +
            "    /^Display [0-9]+/ { flush(); valid=1; next } " +
            "    /^Invalid display/ { flush(); valid=0; next } " +
            "    valid && /I2C bus:/ { sub(/.*\\/dev\\/i2c-/, \"\"); gsub(/[^0-9].*/, \"\"); bus=$0; next } " +
            "    valid && /DRM connector:/ { sub(/.*DRM connector:[[:space:]]*/, \"\"); sub(/^card[0-9]+-/, \"\"); gsub(/[[:space:]]+$/, \"\"); gsub(/\\|/, \" \"); conn=$0; next } " +
            "    valid && /Model:/ { sub(/.*Model:[[:space:]]*/, \"\"); gsub(/[[:space:]]+$/, \"\"); gsub(/\\|/, \" \"); model=$0; next } " +
            "    END { flush() } " +
            "  ' | while IFS='|' read -r bus conn model; do " +
            "    vcp=$(ddcutil --bus \"$bus\" getvcp 10 --terse 2>/dev/null || true); " +
            "    case \"$vcp\" in " +
            "      'VCP 10 C '*) " +
            "        set -- $vcp; cur=$4; max=$5; " +
            "        if [ -n \"$cur\" ] && [ -n \"$max\" ] && [ \"$max\" -gt 0 ]; then " +
            "          pct=$(( (cur * 100 + max / 2) / max )); " +
            "          printf 'ddc|%s|%s|%s|%s|%s\\n' \"$bus\" \"$conn\" \"$model\" \"$pct\" \"$max\"; " +
            "        fi ;; " +
            "    esac; " +
            "  done; " +
            "fi"
        ]

        onRunningChanged: {
            if (!running) {
                service.initialized = true
                if (service.hasPendingWrites() && !applyDebounce.running)
                    service.flushNextWrite()
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                var parsed = []
                var detectedBlDev = ""
                var detectedBlMax = 0
                var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim()
                    if (line.length === 0)
                        continue
                    var parts = line.split("|")
                    if (parts.length < 6)
                        continue
                    var monType = parts[0]
                    var monId = parts[1]
                    var connector = parts[2]
                    var model = parts[3]
                    var pct = parseInt(parts[4], 10)
                    var maxVal = parseInt(parts[5], 10)
                    if (isNaN(pct) || isNaN(maxVal) || maxVal <= 0)
                        continue
                    var brightness = Math.max(0, Math.min(100, pct))
                    if (Object.prototype.hasOwnProperty.call(service._pendingWrites, monId))
                        brightness = service._pendingWrites[monId]
                    if (monType === "backlight" && detectedBlDev === "") {
                        detectedBlDev = monId
                        detectedBlMax = maxVal
                    }
                    var label = model.length > 0 && connector.length > 0
                        ? (model + " (" + connector + ")")
                        : (connector.length > 0 ? connector : (model.length > 0 ? model : ("Display " + monId)))
                    parsed.push({
                        monType: monType,
                        monId: monId,
                        connector: connector,
                        model: model,
                        label: label,
                        brightness: brightness,
                        maxValue: maxVal,
                        isPrimary: false
                    })
                }
                service.backlightMax = detectedBlMax
                service.backlightDevice = detectedBlDev
                service.reconcileMonitors(parsed)
                service.initialized = true
            }
        }
    }

    Process {
        id: writeProc
        onRunningChanged: {
            if (!running) {
                service._activeWriteId = ""
                service.flushNextWrite()
            }
        }
    }

    Timer {
        id: applyDebounce
        interval: 120
        repeat: false
        onTriggered: service.flushNextWrite()
    }
}
