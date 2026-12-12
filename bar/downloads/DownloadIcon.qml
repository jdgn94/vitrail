import QtQuick
import Quickshell
import Quickshell.Widgets
import "../kit"
import "../kit/base"

// The app doing a download, in the small 10 % foreground circle a notification
// uses for its app icon; a download glyph when the theme has no icon for it.
// The downloader's entry carries the icon name (`icon`), so this file only
// resolves it and never guesses from the display name.
Item {
    id: root

    property string icon: ""
    // The glyph when the theme has no icon for the app; a seed falls back to
    // the upload glyph instead of a download one.
    property string fallback: "download"

    objectName: "appIcon"

    implicitWidth: VitrailTokens.size("title") + VitrailTokens.gap("xs")
    implicitHeight: implicitWidth

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: VitrailTokens.solid("foreground", 0.1)
    }

    IconImage {
        id: image

        anchors.centerIn: parent
        implicitSize: parent.width * 0.62
        source: root.icon === "" ? "" : Quickshell.iconPath(root.icon, true)
        asynchronous: true
    }

    VitrailIcon {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        icon: root.fallback
    }
}
