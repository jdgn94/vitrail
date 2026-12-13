import QtQuick
import QtQuick.Shapes
import ".."
import "../shapes.js" as Shapes

// Material You 3-slice colour swatch (primary top half, secondary bottom-left,
// tertiary bottom-right) with an animated circular selection ring.
Item {
    id: root

    property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")
    property color secondaryColor: VitrailTokens.color("info", "#c4c6d0")
    property color tertiaryColor: VitrailTokens.color("surfaceHigh", "#282a2f")
    property real diameter: VitrailTokens.swatch.diameter
    property bool selected: false
    property color ringColor: VitrailTokens.color("primary", "#a8c7fa")

    implicitWidth: root.diameter + 2 * (VitrailTokens.swatch.ringGap + VitrailTokens.swatch.ring)
    implicitHeight: root.diameter + 2 * (VitrailTokens.swatch.ringGap + VitrailTokens.swatch.ring)

    Rectangle {
        anchors.centerIn: parent
        width: root.diameter + 2 * (VitrailTokens.swatch.ringGap + VitrailTokens.swatch.ring)
        height: width
        radius: width / 2
        color: "transparent"
        border.width: VitrailTokens.swatch.ring
        border.color: root.ringColor
        opacity: root.selected ? 1 : 0
        scale: root.selected ? 1 : 0.88

        Behavior on opacity {
            NumberAnimation {
                duration: VitrailTokens.duration("fast")
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: VitrailTokens.duration("fast")
                easing.type: Easing.OutCubic
            }
        }
    }

    Shape {
        anchors.centerIn: parent
        width: root.diameter
        height: root.diameter
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.primaryColor
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg { path: Shapes.pieTopPath(root.diameter) }
        }

        ShapePath {
            fillColor: root.secondaryColor
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg { path: Shapes.pieBottomLeftPath(root.diameter) }
        }

        ShapePath {
            fillColor: root.tertiaryColor
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg { path: Shapes.pieBottomRightPath(root.diameter) }
        }
    }
}
