//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland

ShellRoot {
    id: root

    // Shell-wide active popup state (at most one popup open across all monitors)
    property string activePopup: ""
    property var activePopupScreen: null

    function togglePopup(name, screen) {
        if (activePopup === name && activePopupScreen === screen) {
            activePopup = ""
            activePopupScreen = null
        } else {
            activePopup = name
            activePopupScreen = screen
        }
    }

    function closePopup(name, screen) {
        if ((!name || activePopup === name) && (!screen || activePopupScreen === screen)) {
            activePopup = ""
            activePopupScreen = null
        }
    }

    // Single shared PipeWire tracker for default sink and source across all monitors
    PwObjectTracker {
        objects: {
            var list = []
            if (Pipewire.defaultAudioSink)
                list.push(Pipewire.defaultAudioSink)
            if (Pipewire.defaultAudioSource)
                list.push(Pipewire.defaultAudioSource)
            return list
        }
    }

    // Single shared minute-precision clock across all monitors
    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
            activePopup: root.activePopup
            activePopupScreen: root.activePopupScreen
            clockDate: systemClock.date
            onTogglePopupRequested: function(name) { root.togglePopup(name, modelData) }
            onClosePopupRequested: function(name) { root.closePopup(name, name ? modelData : null) }
        }
    }

    // Lazy full-screen dismiss backdrops across ALL monitors whenever any popup is open
    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: backdropLoader
            required property var modelData
            active: root.activePopup !== ""

            component: PanelWindow {
                screen: backdropLoader.modelData
                visible: root.activePopup !== ""
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "quickshell-popup-backdrop"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                margins.top: Theme.barHeight

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.closePopup("", null)
                }
            }
        }
    }
}
