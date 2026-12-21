pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../kit"
import "../kit/base"
import "media.js" as Media

// Pure QtQuick non-interactive media widget preview for Studio Edit Mode
// (and offscreen qmltestrunner): matches MediaPanel's visual styles without
// importing Quickshell, falling back to Media.samplePlayer() when idle.
Item {
    id: root

    property var player: null
    property bool previewSample: true
    property string style: "disc"
    property string sliderStyle: "wave"
    property bool adaptiveColors: false
    property string idleMode: "show"
    property bool showShuffleLoop: true
    property bool showTime: true
    property bool showAppChip: true
    property bool showArtist: true
    property bool animateArt: true
    property bool marquee: true
    property real bgOpacity: 1.0
    property string size: "md"
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property var strings: ({})

    readonly property var sampleFallback: Media.samplePlayer()
    readonly property var current: root.player !== null
                                   ? root.player
                                   : (root.previewSample ? root.sampleFallback : null)
    readonly property bool playing: root.current ? Media.isPlaying(root.current.playbackState) : false
    readonly property bool looping: root.current ? Number(root.current.loopState || 0) !== 0 : false
    readonly property bool shuffled: root.current ? Boolean(root.current.shuffle) : false
    readonly property real position: root.current ? Math.max(0, Number(root.current.position || 0)) : 0
    readonly property real length: root.current ? Math.max(0, Number(root.current.length || 0)) : 0
    readonly property string trackLabel: root.current ? Media.label(root.current.metadata || root.current, root.current.identity) : ""
    readonly property string trackTitleText: root.current ? Media.trackTitle(root.current.metadata || root.current, root.current.identity) : ""
    readonly property string trackArtistText: root.current ? (Media.trackArtist(root.current.metadata || root.current) || root.current.artist || root.current.trackArtist || "") : ""
    readonly property string elapsed: Media.clock(root.position)
    readonly property string total: Media.clock(root.length)
    readonly property string cover: root.current ? (root.current.trackArtUrl || "") : ""
    readonly property string appNameText: root.current ? (root.current.identity || root.current.desktopEntry || "") : ""

    readonly property string effectiveStyle: Media.normalizeArtStyle(root.style)
    readonly property string effectiveSliderStyle: Media.normalizeSliderStyle(root.sliderStyle)
    readonly property string effectiveIdleMode: Media.normalizeIdleMode(root.idleMode)
    readonly property bool isIdle: root.current === null
    readonly property bool isBackdrop: root.effectiveStyle === "backdrop"
    readonly property bool backdropActive: root.isBackdrop && root.cover !== ""
    readonly property bool compactIdle: root.isIdle && root.effectiveIdleMode === "compact"
    readonly property real cardPad: root.compactIdle ? 0 : VitrailTokens.gap("md")

    readonly property color effectiveAccent: coverPalette.accent
    readonly property color effectiveAccentFg: coverPalette.accentForeground
    readonly property color effectiveSecondary: coverPalette.secondary
    readonly property color fgColor: root.backdropActive ? Qt.rgba(1, 1, 1, 0.96) : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedFgColor: root.backdropActive ? Qt.rgba(1, 1, 1, 0.74) : Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.7)

    readonly property var look: VitrailTokens.media
    readonly property var scaleBySize: ({
        sm: { small: "sm", main: "sm", unit: "sm" },
        md: { small: "sm", main: "md", unit: "md" },
        lg: { small: "md", main: "lg", unit: "lg" }
    })[root.size] || ({ small: "sm", main: "md", unit: "md" })
    readonly property real unit: VitrailTokens.gap(root.scaleBySize.unit)

    implicitWidth: root.look.panel.width
    implicitHeight: root.compactIdle
                    ? compactRow.implicitHeight + 2 * VitrailTokens.gap("sm")
                    : body.implicitHeight + 2 * VitrailTokens.gap("md")

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    MediaCoverPalette {
        id: coverPalette

        coverUrl: root.cover
        active: root.adaptiveColors
        dark: VitrailTokens.dark
    }

    // --- Card surface & adaptive/backdrop layers ----------------------------
    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: root.compactIdle ? height / 2 : VitrailTokens.radius
        opacity: root.backdropActive ? 1.0 : Math.max(0, Math.min(1, root.bgOpacity))
        color: {
            if (root.backdropActive)
                return VitrailTokens.color("surface", "#13161a")
            if (coverPalette.adapted)
                return Qt.tint(VitrailTokens.color("surface", "#13161a"), Qt.alpha(coverPalette.surfaceTint, 0.55))
            return VitrailTokens.color("surface", "#13161a")
        }
        border.width: 1
        border.color: root.backdropActive
                      ? Qt.rgba(1, 1, 1, 0.14)
                      : VitrailTokens.solid("foreground", 0.12)

        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("base") } }
    }

    Item {
        id: backdropLayer

        anchors.fill: cardBg
        visible: root.backdropActive && !root.compactIdle

        Image {
            id: backdropImg

            anchors.fill: parent
            source: root.backdropActive ? root.cover : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
            layer.enabled: true
        }

        Item {
            id: backdropMask

            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                anchors.fill: parent
                radius: cardBg.radius
                color: "black"
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: backdropImg
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.look.backdrop.blur
            blurMax: 32
            maskEnabled: true
            maskSource: backdropMask
        }

        Rectangle {
            anchors.fill: parent
            radius: cardBg.radius
            color: Qt.rgba(0.05, 0.05, 0.08,
                           VitrailTokens.dark ? root.look.backdrop.scrimDark
                                              : root.look.backdrop.scrimLight)
        }

        Rectangle {
            anchors.fill: parent
            radius: cardBg.radius
            color: Qt.alpha(coverPalette.accent, 0.14)
        }
    }

    // --- Compact idle pill --------------------------------------------------
    RowLayout {
        id: compactRow

        anchors.centerIn: parent
        width: Math.max(0, parent.width - 2 * VitrailTokens.gap("md"))
        visible: root.compactIdle
        spacing: VitrailTokens.gap("sm")

        VitrailIcon {
            icon: "music_note"
            size: "sm"
            color: root.mutedFgColor
        }

        VitrailText {
            Layout.fillWidth: true
            variant: "label"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            color: root.mutedFgColor
            elide: Text.ElideRight
            text: root.t("media.nothing")
        }
    }

    // --- Main player layout -------------------------------------------------
    GridLayout {
        id: body

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.cardPad
        visible: !root.compactIdle
        columns: root.effectiveStyle === "minimal" ? 1 : 2
        columnSpacing: root.unit
        rowSpacing: root.unit

        // --- Artwork cell (disc, cassette, rounded cover, or backdrop thumb) -
        Item {
            id: art

            readonly property real backdropThumbSize: 56

            Layout.alignment: Qt.AlignVCenter
            visible: root.effectiveStyle !== "minimal"
            implicitWidth: root.effectiveStyle === "backdrop"
                           ? backdropThumbSize
                           : (root.effectiveStyle === "cover"
                              ? root.look.cover.size
                              : Math.max(disc.implicitWidth, cassette.implicitWidth))
            implicitHeight: root.effectiveStyle === "backdrop"
                            ? backdropThumbSize
                            : (root.effectiveStyle === "cover"
                               ? root.look.cover.size
                               : Math.max(disc.implicitHeight, cassette.implicitHeight))

            DiscArt {
                id: disc

                anchors.centerIn: parent
                visible: root.effectiveStyle === "disc"
                playing: root.playing && visible
                animateArt: root.animateArt
                cover: root.cover
                label: root.trackLabel
                primary: root.effectiveAccent
                accentForeground: root.effectiveAccentFg
            }

            CassetteArt {
                id: cassette

                anchors.centerIn: parent
                visible: root.effectiveStyle === "cassette"
                playing: root.playing && visible
                animateArt: root.animateArt
                cover: root.cover
                label: root.trackLabel
                primary: root.effectiveAccent
                info: root.effectiveSecondary
            }

            Item {
                id: coverCard

                readonly property real cardRadius: root.effectiveStyle === "backdrop"
                                                   ? root.look.cover.radius * 0.75
                                                   : root.look.cover.radius

                anchors.centerIn: parent
                width: root.effectiveStyle === "backdrop" ? art.backdropThumbSize : root.look.cover.size
                height: width
                visible: root.effectiveStyle === "cover" || root.effectiveStyle === "backdrop"

                Rectangle {
                    anchors.fill: parent
                    radius: coverCard.cardRadius
                    color: Qt.alpha(root.effectiveAccent, 0.16)
                    border.width: 1
                    border.color: Qt.alpha(root.fgColor, 0.12)

                    VitrailIcon {
                        anchors.centerIn: parent
                        visible: coverArtImg.status !== Image.Ready
                        icon: "music_note"
                        size: root.effectiveStyle === "backdrop" ? "md" : "lg"
                        color: root.effectiveAccent
                    }
                }

                Image {
                    id: coverArtImg

                    anchors.fill: parent
                    source: coverCard.visible ? root.cover : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                    layer.enabled: true
                }

                Item {
                    id: coverArtMask

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        anchors.fill: parent
                        radius: coverCard.cardRadius
                        color: "black"
                    }
                }

                MultiEffect {
                    anchors.fill: parent
                    source: coverArtImg
                    visible: coverArtImg.status === Image.Ready
                    maskEnabled: true
                    maskSource: coverArtMask
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: VitrailTokens.gap("xs")

            VitrailMarquee {
                Layout.fillWidth: true
                visible: root.marquee
                variant: "body"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.fgColor
                text: root.trackTitleText !== "" ? root.trackTitleText : root.t("media.nothing")
            }

            VitrailText {
                Layout.fillWidth: true
                visible: !root.marquee
                variant: "body"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.fgColor
                elide: Text.ElideRight
                text: root.trackTitleText !== "" ? root.trackTitleText : root.t("media.nothing")
            }

            VitrailMarquee {
                Layout.fillWidth: true
                visible: root.marquee && root.showArtist && root.trackArtistText !== ""
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.mutedFgColor
                text: root.trackArtistText
            }

            VitrailText {
                Layout.fillWidth: true
                visible: !root.marquee && root.showArtist && root.trackArtistText !== ""
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.mutedFgColor
                elide: Text.ElideRight
                text: root.trackArtistText
            }

            MediaProgressSlider {
                id: progressSlider

                Layout.fillWidth: true
                Layout.minimumWidth: 120
                implicitWidth: 0
                sliderStyle: root.effectiveSliderStyle
                from: 0
                to: Math.max(root.length, 0)
                value: root.position
                playing: root.playing
                readOnly: true
                enabled: false
                seed: root.trackTitleText
                accentColor: root.effectiveAccent
                backdropMode: root.backdropActive
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.showTime

                VitrailText {
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: root.mutedFgColor
                    text: root.elapsed
                }

                Item { Layout.fillWidth: true }

                VitrailText {
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: root.mutedFgColor
                    text: root.total
                }
            }
        }

        // --- Controls row ---------------------------------------------------
        RowLayout {
            Layout.columnSpan: body.columns
            Layout.alignment: Qt.AlignHCenter
            spacing: VitrailTokens.gap("sm")

            VitrailButton {
                visible: root.showShuffleLoop
                variant: "plain"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                tone: root.shuffled ? "primary" : "secondary"
                size: root.scaleBySize.small
                icon: "shuffle"
                enabled: false
                opacity: root.current ? 1 : 0.45
            }

            VitrailButton {
                variant: "text"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                tone: "secondary"
                size: root.scaleBySize.small
                icon: "skip_previous"
                enabled: false
                opacity: root.current ? 1 : 0.45
            }

            VitrailButton {
                id: playButton

                visible: !coverPalette.adapted
                variant: "filled"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                size: root.scaleBySize.main
                icon: root.playing ? "pause" : "play_arrow"
                enabled: false
                opacity: root.current ? 1 : 0.45
            }

            // Adaptive album-art play button matching VitrailButton's geometry.
            Item {
                id: adaptivePlayButton

                visible: coverPalette.adapted
                implicitWidth: playButton.implicitWidth
                implicitHeight: playButton.implicitHeight
                opacity: root.current ? 1 : 0.45

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: root.effectiveAccent
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.playing ? "pause" : "play_arrow"
                    size: root.scaleBySize.main === "lg" ? "lg" : (root.scaleBySize.main === "sm" ? "sm" : "md")
                    color: root.effectiveAccentFg
                }
            }

            VitrailButton {
                variant: "text"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                tone: "secondary"
                size: root.scaleBySize.small
                icon: "skip_next"
                enabled: false
                opacity: root.current ? 1 : 0.45
            }

            VitrailButton {
                visible: root.showShuffleLoop
                variant: "plain"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                tone: root.looping ? "primary" : "secondary"
                size: root.scaleBySize.small
                icon: "repeat"
                enabled: false
                opacity: root.current ? 1 : 0.45
            }
        }

        // --- Application chip -----------------------------------------------
        Item {
            id: selector

            readonly property var chipLook: root.look.chip

            Layout.columnSpan: body.columns
            Layout.alignment: Qt.AlignHCenter
            visible: root.showAppChip && root.current !== null && root.appNameText !== ""
            implicitWidth: chip.implicitWidth
            implicitHeight: chip.implicitHeight

            Rectangle {
                id: chip

                anchors.fill: parent
                implicitWidth: chipRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                implicitHeight: chipRow.implicitHeight + 2 * selector.chipLook.padY
                radius: height / 2
                color: root.backdropActive
                       ? Qt.rgba(1, 1, 1, 0.14)
                       : VitrailTokens.solid("foreground", selector.chipLook.rest)

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "music_note"
                        size: "sm"
                        color: root.mutedFgColor
                    }

                    VitrailMarquee {
                        id: chipName

                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(chipName.textWidth, selector.chipLook.nameMax)
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: root.fgColor
                        text: root.appNameText
                    }
                }
            }
        }
    }
}
