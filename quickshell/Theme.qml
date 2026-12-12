pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // Rosé Pine palette (Pine primary) matching MangoWC, rofi, swaync, hyprlock, and swayosd
    // (GTK uses upstream Rosé Pine Iris)
    readonly property color bg: "#191724"
    readonly property color surface: "#1f1d2e"
    readonly property color surfaceHover: "#26233a"
    readonly property color border: "#524f67"
    readonly property color fg: "#e0def4"
    readonly property color fgMuted: "#908caa"
    readonly property color accent: "#31748f"
    readonly property color accentLight: "#9ccfd8"
    readonly property color accentDark: "#403d52"
    readonly property color green: "#9ccfd8"
    readonly property color yellow: "#f6c177"
    readonly property color red: "#eb6f92"

    // Typography & geometry (bar keeps JetBrainsMono Nerd Font)
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 12
    readonly property int iconSize: 14
    readonly property int barHeight: 34
    readonly property int radius: 7
    readonly property int popupRadius: 10
}
