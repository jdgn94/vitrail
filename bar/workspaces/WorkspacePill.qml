import QtQuick
import "../kit"
import "../kit/base"

// One workspace pill: the app icon when the workspace holds a window, the
// workspace number otherwise, an accent fill while it is active and a dot
// while it is occupied. A click asks the shell to switch to it.
Item {
    id: root

    property string label: ""
    property bool active: false
    property bool occupied: false
    property bool attention: false
    property bool urgent: false
    // What the pill draws, chosen by the caller: the app icon, the number, or
    // nothing. An occupied pill may still show the dot and the active fill.
    property bool showNumber: true
    property bool showIcon: true
    // The theme icon the caller resolved from the window's class ("" shows
    // the number instead).
    property string iconSource: ""
    // What the pointer reads (see references/tooltips.md).
    property string tooltip: ""
    property string tooltipDetail: ""

    signal clicked()

    readonly property alias hovered: hover.hovered
    readonly property alias pressed: area.pressed
    readonly property bool blinking: root.attention && !root.active
    property real pulse: 0.28
    readonly property real artSize: VitrailTokens.size("subtitle")
    readonly property real pad: VitrailTokens.gap("xs")
    readonly property real horizontalPad: VitrailTokens.gap("sm")

    SequentialAnimation on pulse {
        running: root.blinking
        loops: Animation.Infinite
        NumberAnimation { to: 0.42; duration: VitrailTokens.duration("slow") * 2; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.12; duration: VitrailTokens.duration("slow") * 2; easing.type: Easing.InOutSine }
    }

    implicitWidth: Math.max(root.artSize, root.showNumber ? number.implicitWidth : 0) + 2 * root.horizontalPad
    implicitHeight: root.artSize + 2 * root.pad

    // The accent fill: the active workspace stays lit, the others only under
    // the pointer.
    VitrailSurface {
        anchors.fill: parent
        radius: height / 2
        tint: root.blinking && root.urgent ? VitrailTokens.color("error", "#ba1a1a")
                                           : VitrailTokens.color("primary", "#a8c7fa")
        opacityLevel: root.active ? 0.24 : (root.blinking ? root.pulse : (root.hovered ? 0.12 : 0))
        visible: root.active || root.hovered || root.blinking
    }

    Image {
        id: appIcon

        anchors.centerIn: parent
        width: root.artSize
        height: root.artSize
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(root.artSize, root.artSize)
        source: root.iconSource
        visible: root.showIcon && source !== "" && status === Image.Ready
    }

    VitrailText {
        id: number

        anchors.centerIn: parent
        visible: root.showNumber && !appIcon.visible
        variant: "label"
        font.weight: Font.DemiBold
        color: root.active ? VitrailTokens.color("primary", "#a8c7fa")
                           : VitrailTokens.color("foreground", "#e3e3e3")
        text: root.label
    }

    // A workspace with no content ("nothing") still marks its slot: one small
    // circle, muted while empty and in the accent while it holds an app, as
    // the dots of a workspace strip do.
    Rectangle {
        id: blankDot

        objectName: "workspaceBlankDot"
        width: VitrailTokens.gap("xs")
        height: width
        radius: width / 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
        visible: !root.showNumber && !root.showIcon
        color: root.active ? VitrailTokens.color("accentForeground", "#002f65")
                           : root.blinking && root.urgent ? VitrailTokens.color("error", "#ba1a1a")
                           : root.occupied ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#c4c6d0")
    }

    // Occupied: a dot under the number (or the app icon), lighter on the
    // active fill so it stays visible. A blank slot carries its own dot.
    Rectangle {
        objectName: "workspaceOccupiedDot"
        width: VitrailTokens.gap("xs")
        height: width
        radius: width / 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
        visible: root.occupied && (root.showNumber || root.showIcon)
        color: root.active ? VitrailTokens.color("accentForeground", "#002f65")
                           : root.blinking && root.urgent ? VitrailTokens.color("error", "#ba1a1a")
                           : VitrailTokens.color("primary", "#a8c7fa")
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: area

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
