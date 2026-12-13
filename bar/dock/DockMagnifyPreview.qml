pragma ComponentBehavior: Bound
import QtQuick
import "../kit"
import "../kit/base"
import "dock.js" as Dock

// A live miniature dock for the Dock settings: demonstrates the real Planet
// wave vs Individual single-icon zoom vs None flat dock on the center tile at
// rest, and immediately follows the pointer across the 5 tiles on hover.
Item {
    id: root

    property string style: "planet"
    property int range: VitrailTokens.dock.magnify.range
    property real factor: VitrailTokens.dock.magnify.scale
    property int hoveredIndex: -1

    readonly property int previewFocusIndex: root.hoveredIndex >= 0
                                             ? root.hoveredIndex
                                             : (root.style !== "none" ? 2 : -1)
    readonly property var glyphs: ["apps", "terminal", "folder", "image", "language"]
    readonly property var roles: ["primary", "info", "warning", "error", "primary"]
    readonly property real tileSize: VitrailTokens.size("title") + 2
    readonly property real pillPadX: VitrailTokens.gap("sm")
    readonly property real pillPadTop: VitrailTokens.gap("xs") + 2
    readonly property real pillPadBottom: VitrailTokens.gap("xs") + 4

    implicitWidth: Math.max(pill.implicitWidth, row.implicitWidth + root.tileSize + 2 * root.pillPadX)
    implicitHeight: Math.ceil(root.tileSize * 2.0) + 14

    Rectangle {
        id: pill

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        implicitWidth: row.implicitWidth + 2 * root.pillPadX
        implicitHeight: root.tileSize + root.pillPadTop + root.pillPadBottom
        radius: Math.round(VitrailTokens.radius * 0.9)
        color: VitrailTokens.solid("surfaceHigh", 0.92)
        border.width: 1
        border.color: VitrailTokens.solid("foreground", 0.14)

        Row {
            id: row

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.pillPadBottom
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.glyphs.length

                delegate: Item {
                    id: preview

                    required property int index

                    readonly property string role: root.roles[preview.index] || "primary"
                    readonly property color roleColor: VitrailTokens.color(preview.role,
                                                                           VitrailTokens.color("primary", "#a8c7fa"))
                    readonly property int distance: root.previewFocusIndex < 0
                                                    ? -1
                                                    : Math.abs(preview.index - root.previewFocusIndex)
                    readonly property var effect: Dock.magnify(root.style,
                                                               preview.distance,
                                                               { range: root.range, scale: root.factor })

                    width: root.tileSize
                    height: root.tileSize
                    z: Math.round(preview.effect.scale * 100)

                    HoverHandler {
                        id: hover

                        onHoveredChanged: {
                            if (hover.hovered)
                                root.hoveredIndex = preview.index
                            else if (root.hoveredIndex === preview.index)
                                root.hoveredIndex = -1
                        }
                    }

                    Rectangle {
                        id: tile

                        width: root.tileSize
                        height: root.tileSize
                        radius: Math.round(root.tileSize * 0.28)
                        color: VitrailTokens.solid(preview.roleColor, 0.22)
                        border.width: 1
                        border.color: VitrailTokens.solid(preview.roleColor, 0.40)
                        transformOrigin: Item.Bottom
                        scale: preview.effect.scale
                        y: -Math.round((preview.effect.scale - 1) * root.tileSize * 0.14)

                        Behavior on scale {
                            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                        }

                        Behavior on y {
                            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: root.glyphs[preview.index]
                            pixelSize: Math.round(root.tileSize * 0.56)
                            color: preview.roleColor
                            container: false
                        }
                    }

                    // Running indicator dot beneath the center tile
                    Rectangle {
                        visible: preview.index === 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.bottom
                        anchors.topMargin: 2
                        width: 4
                        height: 4
                        radius: 2
                        color: VitrailTokens.color("primary", "#a8c7fa")
                    }
                }
            }
        }
    }
}
