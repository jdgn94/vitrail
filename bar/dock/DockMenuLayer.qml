import Quickshell
import Quickshell.Wayland
import QtQuick
import "../kit"
import "dock.js" as Dock

// The dock app's right-click menu on one screen. An outside click closes it;
// the card anchors beside the clicked dock tile and stays inside the output.
PanelWindow {
    id: root

    // Not `screen`: PanelWindow already owns that name, and a property of the
    // same name shadows it, leaving the surface on the default output.
    required property var output
    property bool open: false
    property bool dismissOnly: false
    property bool grabbing: false
    property string edge: "bottom"
    property rect anchorRect: Qt.rect(0, 0, 0, 0)
    property var app: null
    property bool pinned: !!(root.app && root.app.kind === "pinned")
    property bool canLaunch: true
    property string iconSource: ""
    property int activeWorkspace: 1
    property int maxWorkspaces: 10
    property var workspaces: []
    property string numerals: "arabic"
    property var strings: ({})

    signal openRequested(var app)
    signal focusRequested(var app)
    signal openToWorkspaceRequested(var app, int workspaceId)
    signal togglePinRequested(var app)
    signal closeRequested(var app)
    signal editDockRequested()
    signal moveWidgetRequested(string id, string position)
    signal removeWidgetRequested(string id)
    signal dismissed()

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

    DockMenu {
        id: menu

        readonly property var placement: Dock.menuAnchor(
            root.edge,
            root.anchorRect,
            menu.width,
            menu.height,
            root.width,
            root.height,
            root.margin,
            VitrailTokens.gap("sm")
        )

        x: placement.x
        y: placement.y
        z: 1
        visible: root.open
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.96
        transformOrigin: root.edge === "top" ? Item.Top
                         : root.edge === "left" ? Item.Left
                         : root.edge === "right" ? Item.Right
                         : Item.Bottom
        app: root.app
        pinned: root.pinned
        canLaunch: root.canLaunch
        iconSource: root.iconSource
        activeWorkspace: root.activeWorkspace
        maxWorkspaces: root.maxWorkspaces
        workspaces: root.workspaces
        numerals: root.numerals
        strings: root.strings

        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        onOpenRequested: function (app) { root.openRequested(app) }
        onFocusRequested: function (app) { root.focusRequested(app) }
        onOpenToWorkspaceRequested: function (app, workspaceId) { root.openToWorkspaceRequested(app, workspaceId) }
        onTogglePinRequested: function (app) { root.togglePinRequested(app) }
        onCloseRequested: function (app) { root.closeRequested(app) }
        onEditDockRequested: root.editDockRequested()
        onMoveWidgetRequested: function (id, position) { root.moveWidgetRequested(id, position) }
        onRemoveWidgetRequested: function (id) { root.removeWidgetRequested(id) }
        onDismissed: root.dismissed()
    }
}
