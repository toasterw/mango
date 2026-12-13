import Quickshell.Services.Pipewire
import ".."

PipewirePill {
    node: Pipewire.defaultAudioSource
    mixerCommand: ["pwvucontrol", "-t", "4"]
    osdFlag: "--input-volume"
    mutedIconColor: Theme.red
    iconForState: function(isMuted, pct) {
        return isMuted ? "󰍭" : "󰍬"
    }
}
