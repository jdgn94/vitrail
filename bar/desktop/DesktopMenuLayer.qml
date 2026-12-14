import Quickshell
import Quickshell.Wayland
import QtQuick
import "../kit"

// The desktop's right-click menu on its screen. The whole layer takes the
// pointer while the menu is up, so a click anywhere else closes it; the card
// itself is at the point of the right click, kept inside the monitor.
PanelWindow {
    id: root

    // Not `screen`: PanelWindow already owns that name, and a property of the
    // same name shadows it, leaving the surface on the default output.
    required property var output
    property bool open: false
    property bool dismissOnly: false
    property bool grabbing: false
    property real anchorX: 0
    property real anchorY: 0
    property var strings: ({})
    // The merged preference map and the folder with the video first frames.
    property var prefs: ({})
    property string cacheDir: ""

    signal editRequested()
    signal dismissed()
    signal prefChanged(string key, var value)
    signal wallpaperPicked(string path)
    signal presetApplied(var values)
    signal settingsRequested(string category, string tab)

    onOpenChanged: {
        if (!root.open) {
            grabTimer.stop()
            root.grabbing = false
            return
        }
        root.grabbing = true
        grabTimer.restart()
        menu.reset()
        Qt.callLater(function () { menu.forceActiveFocus() })
    }

    Timer {
        id: grabTimer

        interval: VitrailTokens.duration("fast")
        onTriggered: root.grabbing = false
    }

    readonly property real margin: VitrailTokens.gap("md")

    screen: root.output
    visible: root.open || root.dismissOnly
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vitrail-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    // The menu takes the keyboard while it is up: exclusive for a beat so it
    // gets focus without a click, then on-demand so other monitors stay free.
    WlrLayershell.keyboardFocus: !root.open ? WlrKeyboardFocus.None
                                 : root.grabbing ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.OnDemand
    mask: Region { item: (root.open || root.dismissOnly) ? catcher : null }

    MouseArea {
        id: catcher

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: if (root.dismissOnly) root.dismissed()
        onClicked: if (root.open) root.dismissed()
    }

    DesktopMenu {
        id: menu

        visible: root.open

        x: Math.max(root.margin, Math.min(root.width - menu.width - root.margin, root.anchorX))
        y: Math.max(root.margin, Math.min(root.height - menu.height - root.margin, root.anchorY))
        strings: root.strings
        prefs: root.prefs
        cacheDir: root.cacheDir
        z: 1
        onEditRequested: root.editRequested()
        onDismissed: root.dismissed()
        onPrefChanged: function (key, value) { root.prefChanged(key, value) }
        onWallpaperPicked: function (path) { root.wallpaperPicked(path) }
        onPresetApplied: function (values) { root.presetApplied(values) }
        onSettingsRequested: function (category, tab) { root.settingsRequested(category, tab) }
    }
}
