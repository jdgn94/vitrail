import Quickshell
import Quickshell.Wayland
import QtQuick
import "../kit"

// Multi-monitor Wayland overlay host for WorkspaceOverview.
// Never declare a `screen` property here — bar/shell.qml binds `screen: monitor.modelData`
// directly to PanelWindow.screen.
PanelWindow {
    id: root

    property bool open: false
    property bool focused: false
    property bool allMonitors: true
    property var strings: ({})
    property var workspaces: []
    property var windows: []
    property int activeWorkspaceId: 1
    property string monitorName: ""
    property int maxWorkspaces: 50
    property string numerals: "arabic"
    property bool showEmpty: true
    property var iconProvider: null

    signal workspaceActivated(int id)
    signal windowActivated(string address, int workspaceId)
    signal windowMoved(string address, int workspaceId)
    signal windowClosed(string address)
    signal dismissed()

    readonly property bool shown: root.open && (root.allMonitors || root.focused)
    readonly property bool dismissOnly: root.open && !root.shown
    readonly property bool takeFocus: root.shown && root.focused
    property bool grabbing: false

    onTakeFocusChanged: {
        if (root.takeFocus) {
            root.grabbing = true
            grabTimer.restart()
        } else {
            grabTimer.stop()
            root.grabbing = false
        }
    }

    Timer {
        id: grabTimer

        interval: VitrailTokens.duration("fast")
        onTriggered: root.grabbing = false
    }

    visible: root.shown || overview.opacity > 0 || root.dismissOnly
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vitrail-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !root.takeFocus ? WlrKeyboardFocus.None
                                 : root.grabbing ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.OnDemand

    MouseArea {
        visible: root.dismissOnly
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: root.dismissed()
    }

    WorkspaceOverview {
        id: overview

        visible: root.shown || overview.opacity > 0
        anchors.fill: parent
        open: root.shown
        strings: root.strings
        workspaces: root.workspaces
        windows: root.windows
        activeWorkspaceId: root.activeWorkspaceId
        monitorName: root.monitorName
        maxWorkspaces: root.maxWorkspaces
        numerals: root.numerals
        showEmpty: root.showEmpty
        iconProvider: root.iconProvider
        onWorkspaceActivated: function (id) { root.workspaceActivated(id) }
        onWindowActivated: function (address, workspaceId) { root.windowActivated(address, workspaceId) }
        onWindowMoved: function (address, workspaceId) { root.windowMoved(address, workspaceId) }
        onWindowClosed: function (address) { root.windowClosed(address) }
        onDismissed: root.dismissed()
    }
}
