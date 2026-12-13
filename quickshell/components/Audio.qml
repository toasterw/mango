import Quickshell.Services.Pipewire
import ".."

PipewirePill {
    node: Pipewire.defaultAudioSink
    mixerCommand: ["pwvucontrol"]
    osdFlag: "--output-volume"
    mutedIconColor: Theme.fgMuted
    iconForState: function(isMuted, pct) {
        if (isMuted || pct === 0) return "󰖁"
        if (pct < 35) return "󰕿"
        if (pct < 70) return "󰖀"
        return "󰕾"
    }
}
