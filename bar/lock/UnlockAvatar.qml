import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../kit"
import "../kit/base"
import "../kit/shapes.js" as Shapes
import "lock.js" as Lock

// User profile avatar for the lockscreen unlock widget and its previews.
// Shows the configured or system (~/.face) image masked to an M3E container
// shape; falls back to the `person` icon on `primary` with `accentForeground`.
Item {
    id: root

    property string avatarPath: ""
    property string systemAvatarPath: ""
    property string shape: "circle"
    property string sizeKey: "md"
    property real sizeOverride: 0
    property bool ringVisible: true
    property color primary: VitrailTokens.color("primary", "#a8c7fa")
    property color accentForeground: VitrailTokens.color("accentForeground", "#111318")

    readonly property real px: root.sizeOverride > 0 ? root.sizeOverride : Lock.avatarPixelSize(root.sizeKey)
    readonly property string shapeKey: Lock.avatarShapeKey(root.shape)
    readonly property real cornerRadius: Math.round(root.px * 0.28)
    readonly property string resolvedUrl: Lock.avatarUrl(root.avatarPath, root.systemAvatarPath)
    readonly property bool hasImage: root.resolvedUrl !== "" && photo.status === Image.Ready
    readonly property bool usingFallback: !root.hasImage

    implicitWidth: root.px
    implicitHeight: root.px
    width: root.px
    height: root.px

    Item {
        id: sourceLayer

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent
            color: root.primary
        }

        VitrailIcon {
            anchors.centerIn: parent
            visible: !root.hasImage
            icon: "person"
            pixelSize: Math.max(18, Math.round(root.px * 0.56))
            color: root.accentForeground
        }

        Image {
            id: photo

            anchors.fill: parent
            visible: root.hasImage
            source: root.resolvedUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
    }

    Item {
        id: maskLayer

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Shape {
            anchors.fill: parent
            visible: root.shapeKey !== ""
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "white"
                strokeColor: "transparent"

                PathSvg {
                    path: root.shapeKey !== "" && maskLayer.width > 0 && maskLayer.height > 0
                          ? Shapes.path(root.shapeKey, Math.min(maskLayer.width, maskLayer.height))
                          : ""
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: root.shapeKey === ""
            radius: root.cornerRadius
            color: "white"
        }
    }

    MultiEffect {
        objectName: "unlockAvatarMasked"
        anchors.fill: sourceLayer
        source: sourceLayer
        maskEnabled: true
        maskSource: maskLayer
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    // Subtle crisp contour matching the active container shape.
    Shape {
        id: contourShape

        anchors.fill: parent
        visible: root.ringVisible && root.shapeKey !== ""
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeWidth: 2
            strokeColor: Qt.rgba(root.primary.r, root.primary.g, root.primary.b, root.hasImage ? 0.65 : 0.35)

            PathSvg {
                path: root.shapeKey !== "" && contourShape.width > 0 && contourShape.height > 0
                      ? Shapes.path(root.shapeKey, Math.min(contourShape.width, contourShape.height))
                      : ""
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.ringVisible && root.shapeKey === ""
        radius: root.cornerRadius
        color: "transparent"
        border.width: 2
        border.color: Qt.rgba(root.primary.r, root.primary.g, root.primary.b, root.hasImage ? 0.65 : 0.35)
    }
}
