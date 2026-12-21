import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import "../kit"
import "../kit/base"
import "../kit/shapes.js" as Shapes
import "../image/photoframe.js" as PhotoFrame

// Photo frame widget: displays a chosen image, folder slideshow, or the active
// wallpaper masked into one of five Material 3 Expressive frame shapes.
Item {
    id: root

    objectName: "desktopImage"

    property string source: ""
    property string size: "md"
    property string variant: ""
    property var strings: ({})

    property string photoPath: ""
    property var photoFiles: []
    property string fitMode: "cover"
    property int rotationSeconds: 0
    property string caption: ""
    property real bgOpacity: 1.0
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property int currentIndex: 0

    readonly property string effectiveStyle: PhotoFrame.normalizeStyle(root.variant)
    readonly property string shapeKey: PhotoFrame.shapeOf(root.effectiveStyle)
    readonly property bool squareShape: PhotoFrame.isSquareShape(root.effectiveStyle)
    readonly property string effectiveFit: (root.variant === "contain" || root.fitMode === "contain")
                                           ? "contain" : "cover"
    readonly property real effectiveBgOpacity: root.bgOpacity < 0
                                               ? 1.0
                                               : Math.max(0, Math.min(1, root.bgOpacity))
    readonly property var playlist: {
        if (root.photoFiles && root.photoFiles.length > 0) {
            const list = []
            for (let i = 0; i < root.photoFiles.length; i++) {
                const item = String(root.photoFiles[i] || "")
                if (PhotoFrame.isImagePath(item))
                    list.push(item)
            }
            return list
        }
        if (root.photoPath !== "" && PhotoFrame.isImagePath(root.photoPath))
            return [root.photoPath]
        if (root.source !== "" && PhotoFrame.isImagePath(root.source))
            return [root.source]
        return []
    }
    readonly property int clampedIndex: root.playlist.length > 0
                                        ? Math.max(0, Math.min(root.playlist.length - 1, root.currentIndex))
                                        : 0
    readonly property string activePath: root.playlist.length > 0
                                         ? String(root.playlist[root.clampedIndex])
                                         : ""
    readonly property url url: root.activePath !== ""
                               ? PhotoFrame.toImageUrl(root.activePath)
                               : (root.previewSample ? PhotoFrame.sampleSvgDataUrl() : "")
    readonly property bool ready: loader.status === Image.Ready
    readonly property bool hasSlideshow: root.playlist.length > 1
    readonly property bool showArrows: root.interactive && root.hasSlideshow && frameHover.hovered
    readonly property string resolvedCaption: {
        var cap = PhotoFrame.captionOf(root.activePath, root.caption)
        if (cap !== "")
            return cap
        return (root.activePath === "" && root.previewSample && root.effectiveStyle === "polaroid")
               ? root.t("image.sampleCaption")
               : ""
    }
    readonly property real aspectRatio: root.squareShape
                                        ? 1.0
                                        : (root.effectiveStyle === "polaroid" ? 1.14 : 0.68)

    implicitWidth: root.squareShape ? 260 : (root.effectiveStyle === "polaroid" ? 280 : 340)
    implicitHeight: Math.round(root.implicitWidth * root.aspectRatio)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function step(delta) {
        if (root.playlist.length > 1)
            root.currentIndex = PhotoFrame.nextIndex(root.clampedIndex, root.playlist.length, delta)
    }

    onPlaylistChanged: {
        if (root.playlist.length === 0)
            root.currentIndex = 0
        else if (root.currentIndex >= root.playlist.length)
            root.currentIndex = root.playlist.length - 1
        else if (root.currentIndex < 0)
            root.currentIndex = 0
    }

    Timer {
        id: rotationTimer

        interval: Math.max(10, PhotoFrame.cleanInterval(root.rotationSeconds)) * 1000
        repeat: true
        running: root.hasSlideshow && PhotoFrame.cleanInterval(root.rotationSeconds) > 0
        onTriggered: root.step(1)
    }

    HoverHandler {
        id: frameHover

        enabled: root.interactive && root.hasSlideshow
        blocking: false
    }

    // Outer matte frame for the Polaroid style.
    Rectangle {
        id: polaroidFrame

        anchors.fill: parent
        visible: root.effectiveStyle === "polaroid"
        radius: VitrailTokens.radius
        opacity: root.effectiveBgOpacity
        color: VitrailTokens.color("surfaceHigh", "#282a2f")
        border.width: 1
        border.color: VitrailTokens.solid("foreground", 0.14)
    }

    // Photo viewport (square for M3E organic shapes, inset for Polaroid, full for rounded).
    Item {
        id: photoBox

        readonly property real squareSide: Math.min(root.width, root.height)

        anchors.centerIn: root.squareShape ? parent : undefined
        anchors.fill: root.squareShape ? undefined : parent
        anchors.leftMargin: root.effectiveStyle === "polaroid" ? 12 : 0
        anchors.rightMargin: root.effectiveStyle === "polaroid" ? 12 : 0
        anchors.topMargin: root.effectiveStyle === "polaroid" ? 12 : 0
        anchors.bottomMargin: root.effectiveStyle === "polaroid" ? 42 : 0
        width: root.squareShape ? photoBox.squareSide : 0
        height: root.squareShape ? photoBox.squareSide : 0

        Item {
            id: photoSource

            anchors.fill: parent
            layer.enabled: true
            visible: false

            Rectangle {
                anchors.fill: parent
                color: VitrailTokens.color("surfaceHigh", "#282a2f")
            }

            Image {
                id: loader

                anchors.fill: parent
                source: root.url
                asynchronous: true
                fillMode: root.effectiveFit === "contain"
                          ? Image.PreserveAspectFit
                          : Image.PreserveAspectCrop
                visible: String(root.url) !== ""
            }
        }

        Item {
            id: shapeMask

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
                        path: root.shapeKey !== "" && shapeMask.width > 0 && shapeMask.height > 0
                              ? Shapes.path(root.shapeKey, Math.min(shapeMask.width, shapeMask.height))
                              : ""
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.shapeKey === ""
                radius: root.effectiveStyle === "polaroid"
                        ? Math.round(VitrailTokens.radius * 0.45)
                        : VitrailTokens.radius
                color: "white"
            }
        }

        MultiEffect {
            anchors.fill: photoSource
            source: photoSource
            maskEnabled: true
            maskSource: shapeMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Column {
            objectName: "photoFrameEmpty"
            anchors.centerIn: parent
            visible: !root.ready && String(root.url) === ""
            spacing: VitrailTokens.gap("xs")

            VitrailIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                icon: "image"
                size: root.size === "lg" ? "xl" : "lg"
                tone: "muted"
            }

            VitrailText {
                anchors.horizontalCenter: parent.horizontalCenter
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                text: root.t("panel.widget.image")
            }
        }

        // Crisp hairline border overlay for M3E shapes.
        Shape {
            id: shapeBorder

            anchors.fill: parent
            visible: root.shapeKey !== ""
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeWidth: 1.5
                strokeColor: VitrailTokens.solid("foreground", 0.22)

                PathSvg {
                    path: root.shapeKey !== "" && shapeBorder.width > 0 && shapeBorder.height > 0
                          ? Shapes.path(root.shapeKey, Math.min(shapeBorder.width, shapeBorder.height))
                          : ""
                }
            }
        }

        // Subtle hairline border for rounded style.
        Rectangle {
            anchors.fill: parent
            visible: root.effectiveStyle === "rounded"
            radius: VitrailTokens.radius
            color: "transparent"
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.16)
        }

        // Optional bottom caption pill for the rounded style.
        Rectangle {
            id: roundedCaptionPill

            visible: root.effectiveStyle === "rounded" && root.caption.trim() !== ""
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: VitrailTokens.gap("sm")
            width: Math.min(parent.width - 2 * VitrailTokens.gap("sm"),
                            roundedCaptionText.implicitWidth + 2 * VitrailTokens.gap("sm"))
            height: roundedCaptionText.implicitHeight + 2 * VitrailTokens.gap("xs")
            radius: height / 2
            color: VitrailTokens.solid("surface", 0.85)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)

            VitrailText {
                id: roundedCaptionText

                anchors.centerIn: parent
                width: Math.min(implicitWidth, roundedCaptionPill.width - 2 * VitrailTokens.gap("sm"))
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                elide: Text.ElideRight
                text: root.caption.trim()
            }
        }

        // Interactive slideshow navigation arrows (hover-only).
        Rectangle {
            anchors.centerIn: photoFramePrev
            width: photoFramePrev.width
            height: photoFramePrev.height
            radius: height / 2
            z: 9
            visible: root.interactive && root.hasSlideshow
            opacity: root.showArrows ? 1 : 0
            color: VitrailTokens.solid("surface", 0.82)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.18)

            Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }
        }

        VitrailButton {
            id: photoFramePrev

            objectName: "photoFramePrev"
            z: 10
            visible: root.interactive && root.hasSlideshow
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: VitrailTokens.gap("xs")
            opacity: root.showArrows ? 1 : 0
            enabled: root.showArrows
            variant: "tonal"
            size: "sm"
            icon: "chevron_left"
            onClicked: {
                root.step(-1)
                if (rotationTimer.running)
                    rotationTimer.restart()
            }

            Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }
        }

        Rectangle {
            anchors.centerIn: photoFrameNext
            width: photoFrameNext.width
            height: photoFrameNext.height
            radius: height / 2
            z: 9
            visible: root.interactive && root.hasSlideshow
            opacity: root.showArrows ? 1 : 0
            color: VitrailTokens.solid("surface", 0.82)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.18)

            Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }
        }

        VitrailButton {
            id: photoFrameNext

            objectName: "photoFrameNext"
            z: 10
            visible: root.interactive && root.hasSlideshow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: VitrailTokens.gap("xs")
            opacity: root.showArrows ? 1 : 0
            enabled: root.showArrows
            variant: "tonal"
            size: "sm"
            icon: "chevron_right"
            onClicked: {
                root.step(1)
                if (rotationTimer.running)
                    rotationTimer.restart()
            }

            Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }
        }
    }

    // Polaroid bottom caption strip & slideshow counter.
    RowLayout {
        visible: root.effectiveStyle === "polaroid"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.bottomMargin: 8
        height: 26
        spacing: VitrailTokens.gap("xs")

        VitrailText {
            objectName: "photoFrameCaption"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "polaroid"
            variant: "body"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            elide: Text.ElideRight
            text: root.resolvedCaption
        }

        VitrailText {
            objectName: "photoFrameCounter"
            visible: root.effectiveStyle === "polaroid" && root.hasSlideshow
            variant: "label"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            color: VitrailTokens.color("muted", "#9aa0a6")
            text: (root.clampedIndex + 1) + "/" + root.playlist.length
        }
    }
}
