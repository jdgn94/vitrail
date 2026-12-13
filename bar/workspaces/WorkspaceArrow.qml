import QtQuick
import "../kit"
import "../kit/base"

// One arrow of the workspace block: the previous or the next page of pills.
// Its tooltip says the direction and where the block sits in the total.
Item {
    id: root

    property string icon: ""
    property string tooltip: ""
    property string tooltipDetail: ""

    signal clicked()

    readonly property alias hovered: hover.hovered
    readonly property real artSize: VitrailTokens.size("subtitle")
    readonly property real pad: VitrailTokens.gap("xs")

    implicitWidth: root.artSize + 2 * root.pad
    implicitHeight: root.artSize + 2 * root.pad

    VitrailIcon {
        anchors.centerIn: parent
        icon: root.icon
        pixelSize: root.artSize
        color: hover.hovered ? VitrailTokens.color("primary", "#a8c7fa")
                             : VitrailTokens.color("muted", "#c4c6d0")
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
