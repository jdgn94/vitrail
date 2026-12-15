pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import "../kit"

// Multi-monitor screensaver overlay surface.
// Never declares a `screen` property (bound externally via `screen: monitor.modelData`),
// and keeps WlrKeyboardFocus.None in per-monitor static mode so active monitors stay focused.
PanelWindow {
    id: root

    property bool active: false
    property bool allMonitorsMode: false
    property string style: "asciiMorph"
    property int seed: 1
    property string paletteMode: "theme"
    property real speed: 1.0
    property bool showClock: true
    property string snapshotPath: ""
    property string wallpaperPath: ""
    property string monoFont: "monospace"
    property var strings: ({})

    signal wakeRequested()

    onActiveChanged: {
        if (root.active && root.allMonitorsMode)
            view.forceActiveFocus()
    }

    visible: root.active || view.opacity > 0.001
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vitrail-screensaver"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !root.active
                                 ? WlrKeyboardFocus.None
                                 : (root.allMonitorsMode ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)
    mask: Region {
        item: root.active ? view : null
    }

    ScreensaverView {
        id: view

        anchors.fill: parent
        active: root.active
        interactive: true
        style: root.style
        seed: root.seed
        paletteMode: root.paletteMode
        speed: root.speed
        showClock: root.showClock
        snapshotPath: root.snapshotPath
        wallpaperPath: root.wallpaperPath
        monoFont: root.monoFont
        strings: root.strings
        opacity: root.active ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: VitrailTokens.duration("slow")
                easing.type: Easing.OutCubic
            }
        }

        onWakeRequested: root.wakeRequested()
    }
}
