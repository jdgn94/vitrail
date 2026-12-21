import QtQuick
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../../bar/media"

// Plugins category: the player's look, then every plugin found by
// `vitrail plugins index`, rendered inside a card. Plugins are trusted code:
// they run in this process.
Item {
    id: page

    property var palette
    property var prefs
    property var plugins: []
    property var strings
    property string tab: "media"

    onTabChanged: scroller.contentY = 0

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    function optionList(keys, prefix) {
        return keys.map(function (k) {
            return { key: k, label: page.t(prefix + k) }
        })
    }

    VitrailTabs {
        id: tabBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        variant: "pills"
        tabs: [
            { key: "media", icon: "music_note", label: page.t("plugins.section.media") },
            { key: "installed", icon: "extension", label: page.t("plugins.section.installed") }
        ]
        current: page.tab
        foreground: page.palette.foreground
        accent: page.palette.primary
        onSelected: page.tab = key
    }

    Flickable {
        id: scroller

        anchors.top: tabBar.bottom
        anchors.topMargin: VitrailTokens.gap("lg")
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: column

            width: parent.width
            spacing: VitrailTokens.gap("xl")

            Section {
                Layout.fillWidth: true
                visible: page.tab === "media"
                icon: "music_note"
                title: page.t("plugins.section.media")
                foreground: page.palette.foreground
                accent: page.palette.primary

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailIcon {
                        Layout.preferredWidth: 24
                        icon: "album"
                        color: page.palette.muted
                        pixelSize: 20
                    }

                    Text {
                        Layout.fillWidth: true
                        text: page.t("plugins.mediaStyle")
                        color: page.palette.foreground
                        wrapMode: Text.WordWrap
                        font.pixelSize: 14
                        font.family: VitrailTokens.fontFamily
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: page.width < 460 ? 2 : 3
                    columnSpacing: VitrailTokens.gap("sm")
                    rowSpacing: VitrailTokens.gap("sm")

                    Repeater {
                        model: [
                            { key: "disc", label: page.t("plugins.mediaStyle.disc") },
                            { key: "cassette", label: page.t("plugins.mediaStyle.cassette") },
                            { key: "cover", label: page.t("plugins.mediaStyle.cover") },
                            { key: "backdrop", label: page.t("plugins.mediaStyle.backdrop") },
                            { key: "minimal", label: page.t("plugins.mediaStyle.minimal") }
                        ]

                        delegate: Rectangle {
                            id: tile

                            required property var modelData

                            readonly property bool chosen: (page.prefs.mediaStyle || "disc") === tile.modelData.key

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: look.implicitHeight + 2 * VitrailTokens.gap("sm")
                            radius: VitrailTokens.radius * 0.6
                            color: tile.chosen
                                   ? Qt.rgba(page.palette.primary.r, page.palette.primary.g,
                                             page.palette.primary.b, 0.18)
                                   : "transparent"
                            border.width: 1
                            border.color: tile.chosen
                                          ? page.palette.primary
                                          : Qt.rgba(page.palette.foreground.r, page.palette.foreground.g,
                                                     page.palette.foreground.b, 0.18)

                            ColumnLayout {
                                id: look

                                anchors.centerIn: parent
                                width: parent.width - 2 * VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: VitrailTokens.media.preview.width
                                    implicitHeight: VitrailTokens.media.preview.height

                                    DiscArt {
                                        anchors.centerIn: parent
                                        dark: page.palette.dark
                                        primary: page.palette.primary
                                        accentForeground: page.palette.accentForeground
                                        foreground: page.palette.foreground
                                        surface: page.palette.surface
                                        surfaceHigh: page.palette.surfaceHigh
                                        scale: VitrailTokens.media.preview.disc
                                        visible: tile.modelData.key === "disc"
                                    }

                                    CassetteArt {
                                        anchors.centerIn: parent
                                        dark: page.palette.dark
                                        foreground: page.palette.foreground
                                        surface: page.palette.surface
                                        surfaceHigh: page.palette.surfaceHigh
                                        primary: page.palette.primary
                                        info: page.palette.info
                                        scale: VitrailTokens.media.preview.cassette
                                        visible: tile.modelData.key === "cassette"
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 44
                                        height: 44
                                        radius: 10
                                        visible: tile.modelData.key === "cover"
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.34) }
                                            GradientStop { position: 1.0; color: Qt.rgba(page.palette.surfaceHigh.r, page.palette.surfaceHigh.g, page.palette.surfaceHigh.b, 0.9) }
                                        }
                                        border.width: 1
                                        border.color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.4)

                                        VitrailIcon {
                                            anchors.centerIn: parent
                                            icon: "music_note"
                                            pixelSize: 22
                                            color: page.palette.primary
                                        }
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 60
                                        height: 42
                                        radius: 8
                                        visible: tile.modelData.key === "backdrop"
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.45) }
                                            GradientStop { position: 1.0; color: Qt.rgba(page.palette.surfaceHigh.r, page.palette.surfaceHigh.g, page.palette.surfaceHigh.b, 0.95) }
                                        }
                                        border.width: 1
                                        border.color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.16)

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            Rectangle {
                                                width: 20
                                                height: 20
                                                radius: 5
                                                color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.72)
                                            }

                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 4

                                                Rectangle {
                                                    width: 22
                                                    height: 4
                                                    radius: 2
                                                    color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.85)
                                                }

                                                Rectangle {
                                                    width: 14
                                                    height: 3
                                                    radius: 1.5
                                                    color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.45)
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 60
                                        height: 38
                                        radius: 8
                                        visible: tile.modelData.key === "minimal"
                                        color: Qt.rgba(page.palette.surfaceHigh.r, page.palette.surfaceHigh.g, page.palette.surfaceHigh.b, 0.75)
                                        border.width: 1
                                        border.color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.16)

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            Rectangle {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 34
                                                height: 4
                                                radius: 2
                                                color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.82)
                                            }

                                            Rectangle {
                                                width: 46
                                                height: 3
                                                radius: 1.5
                                                color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.2)

                                                Rectangle {
                                                    width: 26
                                                    height: parent.height
                                                    radius: parent.radius
                                                    color: page.palette.primary
                                                }
                                            }

                                            Rectangle {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 10
                                                height: 10
                                                radius: 5
                                                color: page.palette.primary
                                            }
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: tile.modelData.label
                                    color: tile.chosen ? page.palette.primary : page.palette.foreground
                                    font.pixelSize: VitrailTokens.size("label")
                                    font.family: VitrailTokens.fontFamily
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.prefs.mediaStyle = tile.modelData.key
                            }
                        }
                    }
                }

                VitrailSettingRow {
                    icon: "tune"
                    label: page.t("media.sliderStyle")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSelect {
                        Layout.preferredWidth: Math.min(220, Math.max(150, Math.round(page.width * 0.4)))
                        options: page.optionList(["wave", "bar", "bars", "dots", "glow", "oneui"], "media.sliderStyle.")
                        current: page.prefs.mediaSliderStyle || "wave"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.mediaSliderStyle = key }
                    }
                }

                VitrailSettingRow {
                    icon: "palette"
                    label: page.t("media.adaptiveColors")
                    description: page.t("media.adaptiveColors.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaAdaptiveColors === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaAdaptiveColors = value }
                    }
                }

                VitrailSettingRow {
                    icon: "visibility"
                    label: page.t("media.idleMode")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        Layout.maximumWidth: Math.max(180, Math.round(page.width * 0.52))
                        options: page.optionList(["show", "compact", "hide"], "media.idleMode.")
                        current: page.prefs.mediaIdleMode || "show"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.mediaIdleMode = key }
                    }
                }

                VitrailSettingRow {
                    icon: "opacity"
                    label: page.t("media.bgOpacity")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSlider {
                        Layout.preferredWidth: Math.min(220, Math.max(150, Math.round(page.width * 0.4)))
                        from: 0
                        to: 100
                        stepSize: 5
                        snap: true
                        suffix: "%"
                        value: Math.round((page.prefs.mediaBgOpacity !== undefined ? Number(page.prefs.mediaBgOpacity) : 1) * 100)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.mediaBgOpacity = Math.round(value) / 100 }
                    }
                }

                VitrailSettingRow {
                    icon: "person"
                    label: page.t("media.showArtist")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaShowArtist !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaShowArtist = value }
                    }
                }

                VitrailSettingRow {
                    icon: "schedule"
                    label: page.t("media.showTime")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaShowTime !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaShowTime = value }
                    }
                }

                VitrailSettingRow {
                    icon: "shuffle"
                    label: page.t("media.showShuffleLoop")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaShowShuffleLoop !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaShowShuffleLoop = value }
                    }
                }

                VitrailSettingRow {
                    icon: "apps"
                    label: page.t("media.showAppChip")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaShowAppChip !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaShowAppChip = value }
                    }
                }

                VitrailSettingRow {
                    icon: "auto_awesome"
                    label: page.t("media.animateArt")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaAnimateArt !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaAnimateArt = value }
                    }
                }

                VitrailSettingRow {
                    icon: "text_fields"
                    label: page.t("media.marquee")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaMarquee !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaMarquee = value }
                    }
                }
            }

            Section {
                Layout.fillWidth: true
                visible: page.tab === "media"
                icon: "play_circle"
                title: page.t("media.section.bar")
                foreground: page.palette.foreground
                accent: page.palette.primary

                VitrailSettingRow {
                    icon: "style"
                    label: page.t("bar.media.style")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        Layout.maximumWidth: Math.max(200, Math.round(page.width * 0.55))
                        options: page.optionList(["icon", "pill", "controls", "nowbar"], "bar.media.style.")
                        current: page.prefs.mediaBarStyle || "icon"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.mediaBarStyle = key }
                    }
                }

                VitrailSettingRow {
                    visible: (page.prefs.mediaBarStyle || "icon") !== "icon"
                    icon: "aspect_ratio"
                    label: page.t("bar.media.maxWidth")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSlider {
                        Layout.preferredWidth: Math.min(220, Math.max(150, Math.round(page.width * 0.4)))
                        from: VitrailTokens.ranges.mediaBarMaxWidth.min
                        to: VitrailTokens.ranges.mediaBarMaxWidth.max
                        stepSize: VitrailTokens.ranges.mediaBarMaxWidth.step
                        snap: true
                        suffix: " px"
                        value: Number(page.prefs.mediaBarMaxWidth || VitrailTokens.ranges.mediaBarMaxWidth.value)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.mediaBarMaxWidth = Math.round(value) }
                    }
                }

                VitrailSettingRow {
                    icon: "album"
                    label: page.t("bar.media.showArt")
                    description: page.t("bar.media.showArt.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaBarShowArt !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaBarShowArt = value }
                    }
                }

                VitrailSettingRow {
                    visible: (page.prefs.mediaBarStyle || "icon") !== "icon"
                    icon: "person"
                    label: page.t("bar.media.showArtist")
                    description: page.t("bar.media.showArtist.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaBarShowArtist === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaBarShowArtist = value }
                    }
                }

                VitrailSettingRow {
                    icon: "palette"
                    label: page.t("bar.media.adaptive")
                    description: page.t("bar.media.adaptive.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.mediaBarAdaptive !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.mediaBarAdaptive = value }
                    }
                }

                VitrailSettingRow {
                    icon: "mouse"
                    label: page.t("bar.media.scrollAction")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        Layout.maximumWidth: Math.max(200, Math.round(page.width * 0.55))
                        options: page.optionList(["volume", "track", "none"], "bar.media.scrollAction.")
                        current: page.prefs.mediaBarScrollAction || "volume"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.mediaBarScrollAction = key }
                    }
                }
            }

            Section {
                Layout.fillWidth: true
                visible: page.tab === "installed"
                icon: "extension"
                title: page.t("plugins.section.installed")
                foreground: page.palette.foreground
                accent: page.palette.primary

                Text {
                    Layout.fillWidth: true
                    text: page.t("plugins.help")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                    wrapMode: Text.WordWrap
                }

                VitrailSettingRow {
                    visible: page.plugins.length === 0
                    icon: "extension_off"
                    label: page.t("plugins.empty")
                    foreground: page.palette.foreground
                    muted: page.palette.muted
                }

                Repeater {
                    model: page.plugins

                    delegate: Rectangle {
                        id: card

                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: body.implicitHeight + 2 * VitrailTokens.gap("md")
                        radius: VitrailTokens.radius
                        color: Qt.rgba(page.palette.surfaceHigh.r, page.palette.surfaceHigh.g, page.palette.surfaceHigh.b, 0.55)
                        border.width: 1
                        border.color: page.palette.outline

                        ColumnLayout {
                            id: body

                            x: VitrailTokens.gap("md")
                            y: VitrailTokens.gap("md")
                            width: card.width - 2 * VitrailTokens.gap("md")
                            spacing: VitrailTokens.gap("sm")

                            VitrailSettingRow {
                                icon: "extension"
                                label: card.modelData.name + "  " + card.modelData.version
                                description: card.modelData.description
                                foreground: page.palette.foreground
                                muted: page.palette.muted
                            }

                            Loader {
                                Layout.fillWidth: true
                                source: "file://" + card.modelData.entry
                            }
                        }
                    }
                }
            }
        }
    }
}
