pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../kit"
import "../kit/base"
import "media.js" as Media

// Now playing, in five art styles:
//
//   disc      vinyl record with bouncing mark ring (DiscArt);
//   cassette  tape with cover window and spinning reels (CassetteArt);
//   cover     Material You rounded album art card;
//   backdrop  full-bleed blurred album art with contrast scrim and thumbnail;
//   minimal   compact text + progress + controls without cover art.
//
// Also supports adaptive album-art palette extraction, six progress slider
// styles, idle display modes (show / compact / hide), standalone framed mode
// for desktop/lockscreen widgets, click-to-focus player app, and wheel volume.
Item {
    id: root

    property var player: null
    property var players: []
    property int index: 0
    property var strings: ({})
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
    property bool framed: false
    property bool allowIdleHide: false
    // sm / md / lg: the card's spacing and control sizes. "md" is today's look.
    property string size: "md"
    // The widget's own typography; empty values keep the variant's look.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal playerChosen(int index)
    signal focusPlayerRequested(string desktopEntry, string identity)
    signal volumeStepped(real delta)

    readonly property var current: root.players.length > root.index ? root.players[root.index] : root.player
    readonly property bool playing: root.current ? Media.isPlaying(root.current.playbackState) : false
    readonly property bool looping: root.current ? root.current.loopState !== MprisLoopState.None : false
    readonly property bool shuffled: root.current ? root.current.shuffle : false
    property real position: 0
    readonly property real length: root.current ? root.current.length : 0
    readonly property string trackLabel: root.current ? Media.label(root.current.metadata, root.current.identity) : ""
    readonly property string trackTitleText: root.current ? Media.trackTitle(root.current.metadata, root.current.identity) : ""
    readonly property string trackArtistText: root.current ? (Media.trackArtist(root.current.metadata) || root.current.trackArtist || "") : ""
    readonly property string elapsed: Media.clock(root.position)
    readonly property string total: Media.clock(root.length)
    readonly property string cover: root.current ? (root.current.trackArtUrl || "") : ""

    readonly property string effectiveStyle: Media.normalizeArtStyle(root.style)
    readonly property string effectiveSliderStyle: Media.normalizeSliderStyle(root.sliderStyle)
    readonly property string effectiveIdleMode: Media.normalizeIdleMode(root.idleMode)
    readonly property bool isIdle: root.current === null
    readonly property bool isBackdrop: root.effectiveStyle === "backdrop"
    readonly property bool backdropActive: root.isBackdrop && root.cover !== ""
    readonly property bool compactIdle: root.isIdle && root.effectiveIdleMode === "compact"
    readonly property bool hiddenIdle: root.isIdle && root.effectiveIdleMode === "hide" && root.allowIdleHide
    readonly property bool paddedCard: root.framed || root.backdropActive
    readonly property real cardPad: root.paddedCard && !root.compactIdle ? VitrailTokens.gap("md") : 0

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

    visible: !root.hiddenIdle
    implicitWidth: root.look.panel.width
    implicitHeight: root.compactIdle
                    ? compactRow.implicitHeight + 2 * VitrailTokens.gap("sm")
                    : body.implicitHeight + 2 * root.cardPad

    function appName(item) {
        return item ? (item.identity || item.desktopEntry || "") : ""
    }

    function appIcon(item) {
        var entry = item ? (item.desktopEntry || "") : ""
        return entry !== "" ? Quickshell.iconPath(entry, true) : ""
    }

    // The elapsed time: follow the player when it seeks, count on our own
    // otherwise, so the readout moves every quarter second.
    function advance() {
        if (!root.current)
            return
        var reported = root.current.position
        if (Math.abs(reported - root.position) > 1.5)
            root.position = reported
        else
            root.position = Math.min(root.length, root.position + 0.25)
    }

    onCurrentChanged: root.position = root.current ? root.current.position : 0

    Timer {
        interval: 250
        repeat: true
        running: root.playing && !progressSlider.pressed
        onTriggered: root.advance()
    }

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    // None → Track → Playlist → None.
    function cycleLoop() {
        if (!root.current)
            return
        var next = (Number(root.current.loopState) + 1) % 3
        root.current.loopState = next
    }

    MediaCoverPalette {
        id: coverPalette

        coverUrl: root.cover
        active: root.adaptiveColors
        dark: VitrailTokens.dark
    }

    WheelHandler {
        enabled: !selector.open && root.current !== null
        onWheel: function (event) {
            if (!root.current)
                return
            var deltaY = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y
            if (deltaY === 0)
                return
            var step = (deltaY > 0 ? 1 : -1) * root.look.bar.wheelStep
            if (root.current.volumeSupported)
                root.current.volume = Math.max(0, Math.min(1, Number(root.current.volume || 0) + step))
            root.volumeStepped(step)
        }
    }

    // --- Card surface & adaptive/backdrop layers ----------------------------
    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: root.compactIdle
                ? height / 2
                : ((root.framed || root.backdropActive) ? VitrailTokens.radius : VitrailTokens.radius * 0.85)
        visible: root.framed || root.backdropActive || coverPalette.adapted || root.compactIdle
        opacity: root.backdropActive ? 1.0 : (root.framed ? Math.max(0, Math.min(1, root.bgOpacity)) : 1.0)
        color: {
            if (root.backdropActive)
                return VitrailTokens.color("surface", "#13161a")
            if (root.framed || root.compactIdle) {
                if (coverPalette.adapted)
                    return Qt.tint(VitrailTokens.color("surface", "#13161a"), Qt.alpha(coverPalette.surfaceTint, 0.55))
                return VitrailTokens.color("surface", "#13161a")
            }
            if (coverPalette.adapted)
                return Qt.alpha(coverPalette.surfaceTint, root.look.backdrop.tintAlpha)
            return "transparent"
        }
        border.width: (root.framed || root.compactIdle) ? 1 : 0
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

            MouseArea {
                anchors.fill: parent
                cursorShape: root.current ? Qt.PointingHandCursor : Qt.ArrowCursor
                enabled: root.current !== null
                onClicked: {
                    if (root.current)
                        root.focusPlayerRequested(root.current.desktopEntry || "", root.current.identity || "")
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
                readOnly: !root.current || !root.current.canSeek || root.length <= 0
                seed: root.trackTitleText
                accentColor: root.effectiveAccent
                backdropMode: root.backdropActive
                onMoved: function (v) {
                    root.position = v
                    if (root.current)
                        root.current.position = v
                }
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
                enabled: root.current ? root.current.shuffleSupported : false
                onClicked: if (root.current) root.current.shuffle = !root.current.shuffle
            }

            VitrailButton {
                variant: "text"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                tone: "secondary"
                size: root.scaleBySize.small
                icon: "skip_previous"
                enabled: root.current ? root.current.canGoPrevious : false
                onClicked: if (root.current) root.current.previous()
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
                enabled: root.current ? root.current.canTogglePlaying : false
                onClicked: if (root.current) root.current.togglePlaying()
            }

            // Adaptive album-art play button matching VitrailButton's geometry.
            Item {
                id: adaptivePlayButton

                visible: coverPalette.adapted
                implicitWidth: playButton.implicitWidth
                implicitHeight: playButton.implicitHeight
                opacity: enabled ? 1 : 0.45
                enabled: root.current ? root.current.canTogglePlaying : false
                activeFocusOnTab: enabled
                Keys.onReturnPressed: if (root.current) root.current.togglePlaying()
                Keys.onSpacePressed: if (root.current) root.current.togglePlaying()

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: adaptivePlayArea.pressed
                           ? Qt.darker(root.effectiveAccent, 1.1)
                           : (adaptivePlayArea.containsMouse ? Qt.lighter(root.effectiveAccent, 1.06) : root.effectiveAccent)
                    scale: adaptivePlayArea.pressed ? 0.97 : 1

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.playing ? "pause" : "play_arrow"
                    size: root.scaleBySize.main === "lg" ? "lg" : (root.scaleBySize.main === "sm" ? "sm" : "md")
                    color: root.effectiveAccentFg
                }

                MouseArea {
                    id: adaptivePlayArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: parent.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.current) root.current.togglePlaying()
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: "transparent"
                    border.width: adaptivePlayButton.activeFocus ? 2 : 0
                    border.color: root.effectiveAccent
                    visible: adaptivePlayButton.activeFocus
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
                enabled: root.current ? root.current.canGoNext : false
                onClicked: if (root.current) root.current.next()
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
                enabled: root.current !== null
                onClicked: root.cycleLoop()
            }
        }

        // --- Application chip / player switcher -----------------------------
        Item {
            id: selector

            readonly property var chipLook: root.look.chip
            readonly property bool open: selector.expanded && root.players.length > 1
            property bool expanded: false

            Layout.columnSpan: body.columns
            Layout.alignment: Qt.AlignHCenter
            visible: root.showAppChip && root.current !== null
            implicitWidth: chip.implicitWidth
            implicitHeight: chip.implicitHeight

            activeFocusOnTab: visible
            Keys.onReturnPressed: {
                if (root.players.length > 1)
                    selector.expanded = !selector.expanded
                else if (root.current)
                    root.focusPlayerRequested(root.current.desktopEntry || "", root.current.identity || "")
            }
            Keys.onSpacePressed: {
                if (root.players.length > 1)
                    selector.expanded = !selector.expanded
                else if (root.current)
                    root.focusPlayerRequested(root.current.desktopEntry || "", root.current.identity || "")
            }
            Keys.onDownPressed: {
                if (root.players.length < 2)
                    return
                selector.expanded = true
                var at = choiceList.itemAt(Math.max(0, root.index))
                if (at)
                    at.forceActiveFocus()
            }
            Keys.onEscapePressed: selector.expanded = false

            Rectangle {
                id: chip

                anchors.fill: parent
                implicitWidth: chipRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                implicitHeight: chipRow.implicitHeight + 2 * selector.chipLook.padY
                radius: height / 2
                color: root.backdropActive
                       ? Qt.rgba(1, 1, 1, selector.open ? 0.22 : 0.14)
                       : VitrailTokens.solid("foreground", selector.open ? selector.chipLook.open : selector.chipLook.rest)

                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: "transparent"
                    border.width: selector.activeFocus ? 2 : 0
                    border.color: root.effectiveAccent
                    visible: selector.activeFocus
                }

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: VitrailTokens.gap("xs")

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: selector.chipLook.icon
                        height: selector.chipLook.icon
                        source: root.appIcon(root.current)
                        visible: source !== ""
                        asynchronous: true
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
                        text: root.appName(root.current)
                    }

                    VitrailIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.players.length > 1
                        icon: selector.open ? "expand_less" : "expand_more"
                        size: "sm"
                        color: root.mutedFgColor
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.current ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: root.current !== null
                    onClicked: {
                        if (root.players.length > 1)
                            selector.expanded = !selector.expanded
                        else if (root.current)
                            root.focusPlayerRequested(root.current.desktopEntry || "", root.current.identity || "")
                    }
                }
            }
        }
    }

    // Clicking anywhere else on the card closes the list, and only closes it.
    MouseArea {
        anchors.fill: parent
        z: 1
        enabled: selector.open
        onClicked: selector.expanded = false
    }

    // Floating player switcher menu above the chip.
    Rectangle {
        id: choices

        readonly property real nameRoom: root.width - 2 * root.cardPad - 2 * VitrailTokens.gap("xs") - 2 * VitrailTokens.gap("sm")

        z: 2
        x: Math.max(0, Math.min(root.width - width, root.cardPad + selector.x + (selector.width - width) / 2))
        y: Math.max(0, root.cardPad + selector.y - height - VitrailTokens.gap("xs"))
        width: Math.min(implicitWidth, root.width)
        height: implicitHeight
        visible: selector.open
        implicitWidth: listColumn.implicitWidth + 2 * VitrailTokens.gap("xs")
        implicitHeight: listColumn.implicitHeight + 2 * VitrailTokens.gap("xs")
        radius: VitrailTokens.radius * selector.chipLook.listRadius
        color: VitrailTokens.color("surfaceHigh", "#1d2024")

        ColumnLayout {
            id: listColumn

            anchors.fill: parent
            anchors.margins: VitrailTokens.gap("xs")
            spacing: selector.chipLook.listGap

            Repeater {
                id: choiceList

                model: root.players

                delegate: Item {
                    id: choice

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitWidth: choiceRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    implicitHeight: selector.chipLook.row

                    activeFocusOnTab: choices.visible
                    KeyNavigation.up: choiceList.itemAt(choice.index - 1)
                    KeyNavigation.down: choiceList.itemAt(choice.index + 1)
                    Keys.onReturnPressed: {
                        root.playerChosen(choice.index)
                        selector.expanded = false
                        selector.forceActiveFocus()
                    }
                    Keys.onSpacePressed: {
                        root.playerChosen(choice.index)
                        selector.expanded = false
                        selector.forceActiveFocus()
                    }
                    Keys.onEscapePressed: {
                        selector.expanded = false
                        selector.forceActiveFocus()
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: VitrailTokens.radius * selector.chipLook.rowRadius
                        color: choice.index === root.index
                               ? Qt.alpha(root.effectiveAccent, selector.chipLook.current)
                               : "transparent"
                    }

                    Row {
                        id: choiceRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        Image {
                            id: choiceIcon

                            anchors.verticalCenter: parent.verticalCenter
                            width: selector.chipLook.rowIcon
                            height: selector.chipLook.rowIcon
                            source: root.appIcon(choice.modelData)
                            visible: source !== ""
                            asynchronous: true
                        }

                        VitrailMarquee {
                            id: choiceName

                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(choiceName.textWidth, selector.chipLook.nameMax,
                                            choices.nameRoom - (choiceIcon.visible ? choiceIcon.width + choiceRow.spacing : 0))
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            text: root.appName(choice.modelData)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.playerChosen(choice.index)
                            selector.expanded = false
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: VitrailTokens.radius * selector.chipLook.rowRadius
                        color: "transparent"
                        border.width: choice.activeFocus ? 2 : 0
                        border.color: root.effectiveAccent
                        visible: choice.activeFocus
                    }
                }
            }
        }
    }
}
