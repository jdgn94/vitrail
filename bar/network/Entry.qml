import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// One choice of the OSD's device list (bar/osd/DeviceCard.qml): icon and name,
// the whole row picks it. The active one is tinted; the others light up under
// the pointer. Popup lists use bar/PopupCard.qml instead.
Item {
    id: entry

    // The device's kind (a monitor, a headset...), leading.
    property string icon: ""
    property string title: ""
    // The row's state (the radio), trailing.
    property string trailingIcon: ""
    property bool active: false

    signal triggered()
    // The pointer entered or left the row (a host may show the full name).
    signal hovered(bool on)

    Layout.fillWidth: true
    implicitHeight: line.implicitHeight + 2 * VitrailTokens.gap("xs")

    Rectangle {
        anchors.fill: parent
        radius: VitrailTokens.radius / 2
        visible: entry.active || hover.hovered
        color: entry.active ? VitrailTokens.solid("primary", 0.14) : VitrailTokens.solid("foreground", 0.06)

        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
    }

    HoverHandler {
        id: hover

        onHoveredChanged: entry.hovered(hover.hovered)
    }

    // A rebuilt list takes the row away under the pointer: tell the host, or
    // its tooltip would stay.
    Component.onDestruction: entry.hovered(false)

    // Keyboard: the row is reached with Tab and picked with Enter or Space.
    activeFocusOnTab: true
    Keys.onReturnPressed: entry.triggered()
    Keys.onSpacePressed: entry.triggered()

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: entry.triggered()
    }

    // Where the keyboard is.
    Rectangle {
        anchors.fill: parent
        radius: VitrailTokens.radius / 2
        color: "transparent"
        border.width: entry.activeFocus ? 2 : 0
        border.color: VitrailTokens.color("primary")
        visible: entry.activeFocus
    }

    // The name is longer than its row: a tooltip can show it whole.
    // (Text.contentWidth is already cut by `elide`; implicitWidth is the
    // whole name, so it is what tells whether anything was hidden.)
    readonly property bool elided: titleText.implicitWidth > titleText.width + 1

    RowLayout {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        x: VitrailTokens.gap("sm")
        width: parent.width - 2 * VitrailTokens.gap("sm")
        spacing: VitrailTokens.gap("sm")

        VitrailIcon {
            // Glyphs differ in width; a fixed slot keeps the names aligned.
            Layout.preferredWidth: VitrailTokens.size("display")
            icon: entry.icon
            color: entry.active ? VitrailTokens.color("primary") : VitrailTokens.color("muted")
        }

        VitrailText {
            id: titleText

            Layout.fillWidth: true
            variant: "body"
            font.weight: entry.active ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
            text: entry.title
        }

        VitrailIcon {
            visible: entry.trailingIcon !== ""
            Layout.preferredWidth: VitrailTokens.size("display")
            icon: entry.trailingIcon
            color: entry.active ? VitrailTokens.color("primary") : VitrailTokens.color("muted")
        }
    }
}
