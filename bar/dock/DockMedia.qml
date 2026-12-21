pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../kit"
import "../kit/base"
import "../media"
import "../media/media.js" as Media

// Media player widget for the dock: adapts between a compact square tile
// (vertical dock, "icon" style, or idle) and a horizontal capsule ("nowbar",
// "pill", or "controls") tinted from the album art palette.
Item {
    id: root

    property var player: null
    property var mediaOptions: ({})
    property string barStyle: "nowbar"
    property var strings: ({})
    property real cellSize: VitrailTokens.dock.icon + 2 * VitrailTokens.gap("xs")
    property bool vertical: false
    property bool previewMode: false
    property real tooltipOriginX: 0
    property real tooltipOriginY: 0

    readonly property var activePlayer: root.player ? root.player : (root.previewMode ? Media.samplePlayer() : null)
    readonly property bool playing: root.activePlayer ? Media.isPlaying(root.activePlayer.playbackState) : false
    readonly property string titleText: root.activePlayer ? Media.trackTitle(root.activePlayer.metadata, root.activePlayer.identity) : ""
    readonly property string artistText: root.activePlayer ? Media.trackArtist(root.activePlayer.metadata) : ""
    readonly property string cover: root.activePlayer ? (root.activePlayer.trackArtUrl || "") : ""
    readonly property string effectiveStyle: Media.normalizeBarStyle(root.barStyle || "nowbar")
    readonly property bool compact: root.vertical || root.effectiveStyle === "icon" || !root.activePlayer
    readonly property color inkColor: !root.compact && coverPalette.adapted
                                      ? coverPalette.accentForeground
                                      : VitrailTokens.color("foreground", "#e2e2e9")

    property string tooltip: root.titleText !== ""
                           ? (root.artistText !== "" ? (root.titleText + " — " + root.artistText) : root.titleText)
                           : root.t("media.nothing")
    property string tooltipDetail: root.activePlayer
                                 ? (root.playing ? root.t("media.playing") : root.t("media.paused"))
                                 : ""

    property real eqPhase: 0

    signal hoverChanged(bool on)
    signal clicked()
    signal contextMenuRequested()
    signal togglePlayRequested()

    implicitWidth: root.compact
                   ? root.cellSize
                   : Math.min(220, Math.max(root.cellSize * 2.8,
                                            capsuleRow.implicitWidth + 2 * VitrailTokens.gap("sm")))
    implicitHeight: root.cellSize

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    MediaCoverPalette {
        id: coverPalette

        coverUrl: root.cover
        active: !!(root.mediaOptions && root.mediaOptions.adaptiveColors !== false)
        dark: VitrailTokens.dark
    }

    FrameAnimation {
        running: root.playing && !root.compact && root.effectiveStyle === "nowbar"
        onTriggered: root.eqPhase = (root.eqPhase + frameTime * 1000 / VitrailTokens.media.bar.eqPeriod) % 1
    }

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: root.compact
                ? Math.round(width * 0.28)
                : (root.effectiveStyle === "nowbar" ? height / 2 : VitrailTokens.radius * 0.75)
        color: {
            if (root.compact)
                return VitrailTokens.solid("primary", root.activePlayer ? 0.16 : 0.10)
            return coverPalette.adapted ? coverPalette.accent : VitrailTokens.solid("primary", 0.16)
        }

        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("base") } }
    }

    HoverHandler {
        onHoveredChanged: root.hoverChanged(hovered)
    }

    MouseArea {
        z: 0
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function (mouse) {
            if (mouse.button === Qt.RightButton) {
                root.contextMenuRequested()
                return
            }
            if (mouse.button === Qt.MiddleButton) {
                if (root.player && root.player.canTogglePlaying)
                    root.player.togglePlaying()
                root.togglePlayRequested()
                return
            }
            root.clicked()
        }
    }

    WheelHandler {
        enabled: root.player !== null && !!root.player.volumeSupported
        onWheel: function (event) {
            if (!root.player || !root.player.volumeSupported)
                return
            var deltaY = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y
            if (deltaY === 0)
                return
            var step = (deltaY > 0 ? 1 : -1) * VitrailTokens.media.bar.wheelStep
            root.player.volume = Math.max(0, Math.min(1, Number(root.player.volume || 0) + step))
        }
    }

    // Compact tile mode (vertical dock, "icon" style, or idle)
    Item {
        anchors.fill: parent
        visible: root.compact
        z: 1

        Item {
            readonly property real artEdge: Math.max(16, root.cellSize - 10)

            anchors.centerIn: parent
            width: artEdge
            height: artEdge

            Image {
                id: compactArt

                anchors.fill: parent
                visible: false
                asynchronous: true
                sourceSize: Qt.size(parent.width * 2, parent.height * 2)
                source: root.compact && root.cover !== "" ? root.cover : ""
                fillMode: Image.PreserveAspectCrop
                layer.enabled: true
            }

            Item {
                id: compactArtMask

                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    anchors.fill: parent
                    radius: Math.round(width * 0.24)
                    color: "black"
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: compactArt
                visible: root.cover !== "" && compactArt.status === Image.Ready
                maskEnabled: true
                maskSource: compactArtMask
            }

            VitrailIcon {
                anchors.centerIn: parent
                visible: !(root.cover !== "" && compactArt.status === Image.Ready)
                icon: root.activePlayer ? (root.playing ? "pause" : "play_arrow") : "music_note"
                size: "md"
                container: false
                color: root.activePlayer
                       ? VitrailTokens.color("primary", "#a8c7fa")
                       : VitrailTokens.color("muted", "#8e9199")
            }
        }
    }

    // Expanded horizontal capsule mode
    RowLayout {
        id: capsuleRow

        z: 1
        visible: !root.compact
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: VitrailTokens.gap("sm")
        anchors.rightMargin: VitrailTokens.gap("sm")
        spacing: VitrailTokens.gap("xs")

        Item {
            id: thumbCell

            readonly property real thumbSize: Math.max(16, root.cellSize - 10)

            Layout.alignment: Qt.AlignVCenter
            implicitWidth: thumbSize
            implicitHeight: thumbSize

            Image {
                id: capsuleArt

                anchors.fill: parent
                visible: false
                asynchronous: true
                sourceSize: Qt.size(thumbCell.thumbSize * 2, thumbCell.thumbSize * 2)
                source: !root.compact && root.cover !== "" ? root.cover : ""
                fillMode: Image.PreserveAspectCrop
                layer.enabled: true
            }

            Item {
                id: capsuleArtMask

                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    anchors.fill: parent
                    radius: root.effectiveStyle === "nowbar" ? width / 2 : Math.round(width * 0.24)
                    color: "black"
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: capsuleArt
                visible: root.cover !== "" && capsuleArt.status === Image.Ready
                maskEnabled: true
                maskSource: capsuleArtMask
            }

            VitrailIcon {
                anchors.centerIn: parent
                visible: !(root.cover !== "" && capsuleArt.status === Image.Ready)
                icon: "music_note"
                size: "sm"
                container: false
                color: root.inkColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: Math.max(titleMarquee.textWidth, artistTextItem.implicitWidth)
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            VitrailMarquee {
                id: titleMarquee

                Layout.fillWidth: true
                visible: root.playing
                variant: "label"
                fontWeight: "demibold"
                color: root.inkColor
                text: root.titleText
            }

            VitrailText {
                id: titleStatic

                Layout.fillWidth: true
                visible: !root.playing
                variant: "label"
                fontWeight: "demibold"
                elide: Text.ElideRight
                color: root.inkColor
                text: root.titleText
            }

            VitrailText {
                id: artistTextItem

                Layout.fillWidth: true
                visible: root.artistText !== ""
                variant: "label"
                opacity: 0.78
                elide: Text.ElideRight
                color: root.inkColor
                text: root.artistText
            }
        }

        // Inline controls ("controls" style)
        Row {
            Layout.alignment: Qt.AlignVCenter
            visible: root.effectiveStyle === "controls"
            spacing: 2

            Item {
                implicitWidth: 20
                implicitHeight: 20

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(root.inkColor, prevMouse.containsMouse ? 0.14 : 0)
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: "skip_previous"
                    size: "sm"
                    container: false
                    color: root.inkColor
                    opacity: root.player && root.player.canGoPrevious ? 1 : 0.45
                }

                MouseArea {
                    id: prevMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.player ? !!root.player.canGoPrevious : false
                    onClicked: if (root.player) root.player.previous()
                }
            }

            Item {
                implicitWidth: 20
                implicitHeight: 20

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(root.inkColor, playMouse.containsMouse ? 0.14 : 0)
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.playing ? "pause" : "play_arrow"
                    size: "sm"
                    container: false
                    color: root.inkColor
                    opacity: root.player && root.player.canTogglePlaying ? 1 : 0.45
                }

                MouseArea {
                    id: playMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.player ? !!root.player.canTogglePlaying : false
                    onClicked: {
                        if (root.player && root.player.canTogglePlaying)
                            root.player.togglePlaying()
                        root.togglePlayRequested()
                    }
                }
            }

            Item {
                implicitWidth: 20
                implicitHeight: 20

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(root.inkColor, nextMouse.containsMouse ? 0.14 : 0)
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: "skip_next"
                    size: "sm"
                    container: false
                    color: root.inkColor
                    opacity: root.player && root.player.canGoNext ? 1 : 0.45
                }

                MouseArea {
                    id: nextMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.player ? !!root.player.canGoNext : false
                    onClicked: if (root.player) root.player.next()
                }
            }
        }

        // Animated mini equalizer bars ("nowbar" style)
        Row {
            Layout.alignment: Qt.AlignVCenter
            visible: root.effectiveStyle === "nowbar"
            spacing: VitrailTokens.media.bar.eqGap

            Repeater {
                model: VitrailTokens.media.bar.eqBars

                delegate: Item {
                    id: eqBar

                    required property int index

                    width: VitrailTokens.media.bar.eqWidth
                    height: Math.round(VitrailTokens.media.bar.artSize * 0.7)

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: Math.max(3, Math.round(parent.height * Media.equalizerHeight(root.eqPhase, eqBar.index, root.playing)))
                        radius: width / 2
                        color: root.inkColor
                    }
                }
            }
        }

        // Compact play/pause indicator ("pill" style)
        VitrailIcon {
            Layout.alignment: Qt.AlignVCenter
            visible: root.effectiveStyle === "pill"
            icon: root.playing ? "pause" : "play_arrow"
            size: "sm"
            container: false
            color: root.inkColor
        }
    }
}
