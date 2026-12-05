import QtQuick
import QtQuick.Shapes
import "../shapes.js" as Shapes

// One Material 3 Expressive shape (see shapes.js for the names), filled.
Item {
    id: root

    // A name from shapes.names.
    property string kind: "circle"
    property color fill: "transparent"
    property color stroke: "transparent"
    property real strokeWidth: 0

    Shape {
        id: shape

        readonly property real span: Math.max(0, Math.min(root.width, root.height) - root.strokeWidth)

        x: (root.width - shape.span) / 2
        y: (root.height - shape.span) / 2
        width: shape.span
        height: shape.span
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fill
            strokeColor: root.strokeWidth > 0 ? root.stroke : "transparent"
            strokeWidth: root.strokeWidth > 0 ? root.strokeWidth : 0

            PathSvg { path: Shapes.path(root.kind, shape.span) }
        }
    }
}
