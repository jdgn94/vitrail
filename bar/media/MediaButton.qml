pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "media.js" as Media

// Bar media element with four selectable styles:
//   icon      compact square-ish indicator (mini cover art or play/pause glyph)
//   pill      scrolling track pill with optional mini cover art
//   controls  track pill with inline previous / play-pause / next buttons
//   nowbar    Samsung One UI Now Bar capsule with adaptive fill & equalizer
Item {
    id: root

    property var player: null
    property var strings: ({})
    property bool vertical: false
    property string barStyle: "icon"
    property bool showArt: true
    property bool showArtist: false
    property int maxWidth: 200
    property string scrollAction: "volume"
    property bool adaptiveColors: true

    signal clicked()
    signal volumeStepped(real delta)

    readonly property alias hovered: hover.hovered
    readonly property var barLook: VitrailTokens.media.bar
    readonly property string effectiveStyle: root.vertical ? "icon" : Media.normalizeBarStyle(root.barStyle)
    readonly property bool playing: root.player ? Media.isPlaying(root.player.playbackState) : false
    readonly property string cover: root.player ? (root.player.trackArtUrl || "") : ""
    readonly property string trackLabel: root.player ? Media.label(root.player.metadata, root.player.identity) : ""
    readonly property string displayText: root.player
        ? (root.showArtist
           ? Media.label(root.player.metadata, root.player.identity)
           : Media.trackTitle(root.player.metadata, root.player.identity))
        : root.t("media.nothing")

    property string tooltip: root.trackLabel !== "" ? root.trackLabel : root.t("media.nothing")
    property string tooltipDetail: root.player
        ? ((root.playing ? root.t("media.playing") : root.t("media.paused"))
           + (root.scrollAction === "volume" ? " · " + root.t("bar.media.wheelHint") : ""))
        : root.t("media.paused")

    property real eqPhase: 0

    readonly property real padX: VitrailTokens.gap("sm")
    readonly property real baseHeight: VitrailTokens.size("title") + VitrailTokens.gap("xs")
    readonly property bool isNowbar: root.effectiveStyle === "nowbar"
    readonly property color textColor: root.isNowbar && coverPalette.adapted
                                       ? coverPalette.accentForeground
                                       : VitrailTokens.color("foreground", "#e2e2e9")

    implicitWidth: {
        if (root.effectiveStyle === "icon")
            return VitrailTokens.size("title") + VitrailTokens.gap("sm")
        var cap = root.effectiveStyle === "controls"
                  ? root.maxWidth + 72
                  : (root.isNowbar ? root.maxWidth + 32 : root.maxWidth)
        return Math.min(cap, Math.max(root.baseHeight, contentRow.implicitWidth + 2 * root.padX))
    }
    implicitHeight: root.isNowbar
                    ? Math.max(root.baseHeight, root.barLook.nowbarHeight)
                    : root.baseHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    MediaCoverPalette {
        id: coverPalette

        coverUrl: root.cover
        active: root.adaptiveColors && root.effectiveStyle !== "icon"
        dark: VitrailTokens.dark
    }

    FrameAnimation {
        running: root.playing && root.isNowbar
        onTriggered: root.eqPhase = (root.eqPhase + frameTime * 1000 / root.barLook.eqPeriod) % 1
    }

    Timer {
        id: trackWheelCooldown

        interval: 260
        repeat: false
    }

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: root.isNowbar ? height / 2 : VitrailTokens.radius / 2
        visible: !!root.player || root.effectiveStyle !== "icon"
        color: {
            if (root.isNowbar)
                return coverPalette.adapted ? coverPalette.accent : VitrailTokens.solid("primary", 0.22)
            if (root.effectiveStyle !== "icon" && coverPalette.adapted)
                return Qt.tint(VitrailTokens.color("surface", "#13161a"), Qt.alpha(coverPalette.accent, 0.20))
            return VitrailTokens.solid("primary", 0.14)
        }

        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("base") } }

        // Subtle glossy top highlight for Now Bar capsule.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            visible: root.isNowbar
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.16) }
                GradientStop { position: 0.55; color: "transparent" }
            }
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        z: 0
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function (mouse) {
            if (mouse.button === Qt.MiddleButton) {
                if (root.player && root.player.canTogglePlaying)
                    root.player.togglePlaying()
                return
            }
            root.clicked()
        }
    }

    WheelHandler {
        enabled: root.scrollAction !== "none" && root.player !== null
        onWheel: function (event) {
            if (!root.player)
                return
            var deltaY = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y
            if (deltaY === 0)
                return
            if (root.scrollAction === "track") {
                if (trackWheelCooldown.running)
                    return
                trackWheelCooldown.restart()
                if (deltaY > 0 && root.player.canGoPrevious)
                    root.player.previous()
                else if (deltaY < 0 && root.player.canGoNext)
                    root.player.next()
                return
            }
            var step = (deltaY > 0 ? 1 : -1) * root.barLook.wheelStep
            if (root.player.volumeSupported)
                root.player.volume = Math.max(0, Math.min(1, Number(root.player.volume || 0) + step))
            root.volumeStepped(step)
        }
    }

    RowLayout {
        id: contentRow

        z: 1
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.effectiveStyle === "icon" ? 0 : root.padX
        anchors.rightMargin: root.effectiveStyle === "icon" ? 0 : root.padX
        spacing: VitrailTokens.gap("xs")

        // Leading art thumbnail or status icon.
        Item {
            id: artSlot

            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
            Layout.fillWidth: root.effectiveStyle === "icon"
            visible: root.effectiveStyle === "icon" || root.isNowbar || root.showArt
            implicitWidth: root.barLook.artSize
            implicitHeight: root.barLook.artSize

            Item {
                anchors.centerIn: parent
                width: root.barLook.artSize
                height: root.barLook.artSize

                Image {
                    id: barArt

                    anchors.fill: parent
                    visible: false
                    asynchronous: true
                    sourceSize: Qt.size(root.barLook.artSize * 2, root.barLook.artSize * 2)
                    source: root.showArt && root.cover !== "" ? root.cover : ""
                    fillMode: Image.PreserveAspectCrop
                    layer.enabled: true
                }

                Item {
                    id: barArtMask

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        anchors.fill: parent
                        radius: root.isNowbar ? width / 2 : VitrailTokens.radius / 3
                        color: "black"
                    }
                }

                MultiEffect {
                    anchors.fill: parent
                    source: barArt
                    visible: root.showArt && barArt.status === Image.Ready
                    maskEnabled: true
                    maskSource: barArtMask
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    visible: !(root.showArt && barArt.status === Image.Ready)
                    icon: root.isNowbar ? "music_note" : (root.playing ? "pause" : "play_arrow")
                    size: root.effectiveStyle === "icon" ? "md" : "sm"
                    container: root.effectiveStyle === "icon" ? VitrailTokens.iconContainer : false
                    color: root.isNowbar && coverPalette.adapted
                           ? coverPalette.accentForeground
                           : (root.player ? VitrailTokens.color("primary", "#a8c7fa") : VitrailTokens.color("muted", "#8e9199"))
                }
            }
        }

        // Scrolling track text.
        VitrailMarquee {
            id: trackMarquee

            Layout.fillWidth: true
            Layout.preferredWidth: trackMarquee.textWidth
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            visible: root.effectiveStyle !== "icon"
            variant: "label"
            color: root.textColor
            text: root.displayText
        }

        // Inline mini controls ("controls" style).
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
                    color: Qt.alpha(root.textColor, prevMouse.containsMouse ? 0.14 : 0)
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: "skip_previous"
                    size: "sm"
                    container: false
                    color: root.textColor
                    opacity: root.player && root.player.canGoPrevious ? 1 : 0.45
                }

                MouseArea {
                    id: prevMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.player ? root.player.canGoPrevious : false
                    onClicked: if (root.player) root.player.previous()
                }
            }

            Item {
                implicitWidth: 20
                implicitHeight: 20

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(root.textColor, playMouse.containsMouse ? 0.14 : 0)
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.playing ? "pause" : "play_arrow"
                    size: "sm"
                    container: false
                    color: root.textColor
                    opacity: root.player && root.player.canTogglePlaying ? 1 : 0.45
                }

                MouseArea {
                    id: playMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.player ? root.player.canTogglePlaying : false
                    onClicked: if (root.player) root.player.togglePlaying()
                }
            }

            Item {
                implicitWidth: 20
                implicitHeight: 20

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(root.textColor, nextMouse.containsMouse ? 0.14 : 0)
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: "skip_next"
                    size: "sm"
                    container: false
                    color: root.textColor
                    opacity: root.player && root.player.canGoNext ? 1 : 0.45
                }

                MouseArea {
                    id: nextMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.player ? root.player.canGoNext : false
                    onClicked: if (root.player) root.player.next()
                }
            }
        }

        // Animated mini equalizer bars ("nowbar" style).
        Row {
            Layout.alignment: Qt.AlignVCenter
            visible: root.isNowbar
            spacing: root.barLook.eqGap

            Repeater {
                model: root.barLook.eqBars

                delegate: Item {
                    id: eqBar

                    required property int index

                    width: root.barLook.eqWidth
                    height: Math.round(root.barLook.artSize * 0.7)

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: Math.max(3, Math.round(parent.height * Media.equalizerHeight(root.eqPhase, eqBar.index, root.playing)))
                        radius: width / 2
                        color: coverPalette.adapted ? coverPalette.accentForeground : VitrailTokens.color("primary", "#a8c7fa")
                    }
                }
            }
        }
    }
}
