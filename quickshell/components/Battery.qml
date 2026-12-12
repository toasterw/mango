import QtQuick
import Quickshell.Services.UPower
import ".."

BarPill {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool hasBattery: Boolean(device && device.ready && device.isLaptopBattery && device.isPresent)
    readonly property int pct: hasBattery ? Math.max(0, Math.min(100, Math.round(device.percentage * 100))) : 0
    readonly property bool charging: hasBattery && (
        device.state === UPowerDeviceState.Charging ||
        device.state === UPowerDeviceState.FullyCharged ||
        device.state === UPowerDeviceState.PendingCharge
    )

    readonly property string iconText: {
        if (charging) return "󰂄"
        if (pct >= 90) return "󰁹"
        if (pct >= 70) return "󰂀"
        if (pct >= 50) return "󰁾"
        if (pct >= 30) return "󰁼"
        if (pct >= 15) return "󰁻"
        return "󰂃"
    }

    readonly property color statusColor: {
        if (charging) return Theme.green
        if (pct <= 15) return Theme.red
        if (pct <= 30) return Theme.yellow
        return Theme.accent
    }

    visible: hasBattery
    interactive: false

    StyledText {
        text: root.iconText
        font.pixelSize: Theme.iconSize
        color: root.statusColor
    }

    StyledText {
        text: root.pct + "%"
        color: (root.pct <= 15 && !root.charging) ? Theme.red : Theme.fg
    }
}
