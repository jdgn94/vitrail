import QtQuick
import QtQuick.Effects
import "../kit"
import "../kit/base"

// One picture of the desktop menu's wallpaper carousel: the active wallpaper is
// a wide hero tile with a check badge, and neighbours peek beside it. Images
// load from their cached thumbnail first, falling back to the original file;
// videos show their published first frame.
Item {
    id: root

    property string path: ""
    property bool current: false
    property string cacheDir: ""
    property bool thumbFallback: false

    readonly property bool isVideo: /\.(mp4|webm|mkv|mov|m4v|avi|gif)$/i.test(root.path)
    readonly property string stem: root.path.split("/").pop().replace(/\.[^.]+$/, "")
    readonly property string preview: {
        if (root.path === "")
            return ""
        if (root.isVideo)
            return root.cacheDir !== "" && root.stem !== ""
                   ? "file://" + root.cacheDir + "/previews/videos/" + root.stem + ".jpg"
                   : ""
        if (root.cacheDir !== "" && !root.thumbFallback && root.stem !== "")
            return "file://" + root.cacheDir + "/previews/images/" + root.stem + ".jpg"
        return "file://" + root.path
    }

    signal picked()

    readonly property var tokens: VitrailTokens.desktopEdit.strip
    readonly property real cornerRadius: Math.min(tokens.radius, root.width / 2)

    onPathChanged: root.thumbFallback = false

    width: root.current ? tokens.activeWidth : tokens.tile
    height: tokens.height

    Behavior on width {
        NumberAnimation {
            duration: VitrailTokens.duration("base")
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: tileHover
    }

    Item {
        id: art

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            color: VitrailTokens.color("surfaceHigh", "#282a2f")
        }

        Image {
            id: previewImage

            anchors.fill: parent
            source: root.preview
            sourceSize: Qt.size(320, 224)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            opacity: status === Image.Ready ? 1 : 0
            onStatusChanged: {
                if (status === Image.Error && !root.isVideo && root.cacheDir !== "" && !root.thumbFallback)
                    root.thumbFallback = true
            }
        }

        // A video whose first frame has not been published yet: the tile
        // still names what it is.
        VitrailIcon {
            anchors.centerIn: parent
            visible: root.isVideo && previewImage.status !== Image.Ready
            icon: "play_circle"
            size: "lg"
            tone: "muted"
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: art
        maskEnabled: true
        maskSource: mask
    }

    Item {
        id: mask

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: "black"
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: "transparent"
        border.width: tileHover.hovered ? 1.5 : 1
        border.color: tileHover.hovered ? VitrailTokens.color("primary", "#a8c7fa")
                                        : Qt.rgba(1, 1, 1, 0.08)
    }

    // The picture on screen: a bottom-left circular check badge.
    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 8
        width: 26
        height: 26
        radius: 13
        visible: root.current
        color: VitrailTokens.solid("primary", 0.88, VitrailTokens.color("surfaceHigh", "#282a2f"))

        VitrailIcon {
            anchors.centerIn: parent
            icon: "check"
            pixelSize: 15
            color: VitrailTokens.color("accentForeground", "#002f65")
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }
}
