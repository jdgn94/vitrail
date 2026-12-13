import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Shapes
import Qt.labs.folderlistmodel
import "../../kit"
import "../../kit/base"
import "../../kit/composed"
import "../../kit/shapes.js" as Shapes
import "../../kit/themes.js" as Themes

// Colors & themes category: desktop, lock screen & light mode wallpapers at top,
// colour schemes, curated themes, custom themes, system color & contrast, and surface tuning below.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string configDir: ""
    property string cacheDir: ""
    property bool dark: true
    property string tab: "wallpaper"
    property var schemesDoc: ({})
    property bool colorApplying: false
    property bool colorLockEnabled: page.cacheDir !== ""
    property int colorApplyTimeoutMs: 6000
    property string colorStampBefore: ""
    property bool colorApplyReading: false

    signal openCategory(string key)
    signal openWallpaperLight()
    signal refreshPalette()

    readonly property string activeTab: {
        if (page.tab === "theme")
            return "wallpaper"
        if (page.tab === "surface")
            return "customize"
        return page.tab
    }
    readonly property var customThemes: Themes.decodeCustom(page.prefs ? page.prefs.customColorThemes : "[]")
    readonly property var wallpaperSchemeList: Themes.wallpaperPreviews(
        page.schemesDoc,
        page.palette && page.palette.data ? page.palette.data : ({}),
        page.dark
    )
    readonly property var summary: Themes.activeSummary(page.prefs, page.customThemes, page.t)
    readonly property string library: (page.prefs && page.prefs.wallpaperDir)
                                      || (page.configDir !== "" ? page.configDir + "/wallpapers" : "")
    readonly property var materialColors: [
        "#f44336", "#e91e63", "#9c27b0", "#673ab7", "#3f51b5", "#2196f3",
        "#03a9f4", "#00bcd4", "#009688", "#4caf50", "#8bc34a", "#cddc39",
        "#ffeb3b", "#ffc107", "#ff9800", "#ff5722", "#795548", "#9e9e9e", "#607d8b"
    ]
    readonly property bool customSystemColor: Boolean(page.prefs && page.prefs.colorTheme === ""
                                              && page.prefs.systemColor !== ""
                                              && page.materialColors.indexOf(String(page.prefs.systemColor).toLowerCase()) < 0)

    onTabChanged: {
        if (page.tab === "theme")
            page.tab = "wallpaper"
        else if (page.tab === "surface")
            page.tab = "customize"
        scroller.contentY = 0
    }

    onCacheDirChanged: page.loadSchemes()
    Component.onCompleted: page.loadSchemes()

    function t(key) {
        var value = page.strings ? page.strings[key] : undefined
        return value === undefined ? key : value
    }

    function loadSchemes() {
        if (page.cacheDir === "") {
            page.schemesDoc = ({})
            return
        }
        try {
            var request = new XMLHttpRequest()
            request.open("GET", "file://" + page.cacheDir + "/generated/schemes.json?_=" + Date.now(), false)
            request.send()
            page.schemesDoc = request.responseText ? JSON.parse(request.responseText) : ({})
        } catch (error) {
            page.schemesDoc = ({})
        }
    }

    function basename(path) {
        var text = String(path || "")
        if (text === "")
            return ""
        var parts = text.split("/")
        return parts[parts.length - 1] || ""
    }

    function stemOf(path) {
        var name = page.basename(path)
        var dot = name.lastIndexOf(".")
        return dot > 0 ? name.slice(0, dot) : name
    }

    function isVideo(path) {
        return /\.(mp4|webm|mkv|mov|m4v|avi)$/i.test(String(path || ""))
    }

    function previewUrlOf(path) {
        var text = String(path || "")
        if (text === "")
            return ""
        if (page.isVideo(text))
            return page.cacheDir !== "" ? "file://" + page.cacheDir + "/previews/videos/" + page.stemOf(text) + ".jpg" : ""
        return "file://" + text
    }

    function applyWallpaperScheme(key) {
        if (page.colorApplying || !page.prefs)
            return
        if (page.prefs.colorTheme === "" && page.prefs.systemColor === "" && (page.prefs.colorScheme || "tonal") === key)
            return
        page.prefs.systemColor = ""
        page.prefs.colorTheme = ""
        page.prefs.colorScheme = key
        page.beginColorApply()
    }

    function applyPresetTheme(entry) {
        if (page.colorApplying || !page.prefs || !entry)
            return
        if (page.prefs.colorTheme === entry.id
            && String(page.prefs.systemColor).toLowerCase() === String(entry.seed).toLowerCase()
            && page.prefs.colorScheme === entry.scheme)
            return
        page.prefs.systemColor = entry.seed
        page.prefs.colorScheme = entry.scheme
        page.prefs.colorTheme = entry.id
        page.beginColorApply()
    }

    function applyCustomTheme(entry) {
        if (page.colorApplying || !page.prefs || !entry)
            return
        if (page.prefs.colorTheme === entry.id)
            return
        page.prefs.systemColor = entry.seed
        page.prefs.colorScheme = entry.scheme
        page.prefs.colorContrast = entry.contrast
        page.prefs.colorTheme = entry.id
        page.beginColorApply()
    }

    function applySystemColor(hex) {
        if (page.colorApplying || !page.prefs)
            return
        var target = String(hex || "")
        if (page.prefs.colorTheme === "" && String(page.prefs.systemColor || "").toLowerCase() === target.toLowerCase())
            return
        page.prefs.colorTheme = ""
        page.prefs.systemColor = target
        page.beginColorApply()
    }

    function applyContrast(value) {
        if (page.colorApplying || !page.prefs)
            return
        if (Math.abs(Number(page.prefs.colorContrast) - Number(value)) < 0.01)
            return
        page.prefs.colorContrast = Number(value)
        page.beginColorApply()
    }

    function applyAppearanceMode(mode) {
        if (page.colorApplying || !page.prefs)
            return
        if (page.prefs.appearance === mode)
            return
        page.prefs.appearance = mode
        page.beginColorApply()
    }

    function deleteCustomTheme(id) {
        if (page.colorApplying || !page.prefs)
            return
        var next = Themes.removeCustom(page.customThemes, id)
        page.prefs.customColorThemes = Themes.encodeCustom(next)
        if (page.prefs.colorTheme === id) {
            page.prefs.colorTheme = ""
            page.prefs.systemColor = ""
            page.beginColorApply()
        }
    }

    function readAppliedStampSync() {
        if (page.cacheDir === "")
            return ""
        try {
            var request = new XMLHttpRequest()
            request.open("GET", "file://" + page.cacheDir + "/generated/color-applied.stamp?_=" + Date.now(), false)
            request.send()
            return request.responseText ? request.responseText.trim() : ""
        } catch (error) {
            return ""
        }
    }

    function beginColorApply() {
        if (!page.colorLockEnabled)
            return
        page.colorStampBefore = page.readAppliedStampSync()
        page.colorApplying = true
        colorApplyTimeout.restart()
        if (page.cacheDir !== "")
            colorApplyPoll.restart()
    }

    function finishColorApply() {
        colorApplyPoll.stop()
        colorApplyTimeout.stop()
        colorApplyGrace.stop()
        if (!page.colorApplying)
            return
        page.colorApplying = false
        page.colorApplyReading = false
        page.loadSchemes()
        page.refreshPalette()
    }

    function pollAppliedStamp() {
        if (page.colorApplyReading || page.cacheDir === "")
            return
        page.colorApplyReading = true
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            page.colorApplyReading = false
            var stamp = request.responseText ? request.responseText.trim() : ""
            if (stamp !== "" && stamp !== page.colorStampBefore)
                page.finishColorApply()
        }
        request.open("GET", "file://" + page.cacheDir + "/generated/color-applied.stamp?_=" + Date.now())
        request.send()
    }

    Timer {
        id: colorApplyPoll

        interval: 200
        repeat: true
        onTriggered: page.pollAppliedStamp()
    }

    Timer {
        id: colorApplyTimeout

        interval: page.colorApplyTimeoutMs
        repeat: false
        onTriggered: page.finishColorApply()
    }

    Timer {
        id: colorApplyGrace

        interval: 450
        repeat: false
        onTriggered: page.finishColorApply()
    }

    Connections {
        target: page.prefs

        function onWallpaperChanged() {
            page.loadSchemes()
        }

        function onWallpaperLightChanged() {
            page.loadSchemes()
        }

        function onWallpaperSplitChanged() {
            page.loadSchemes()
        }

        function onColorContrastChanged() {
            page.loadSchemes()
        }
    }

    Connections {
        target: page.palette

        function onDataChanged() {
            page.loadSchemes()
            if (page.colorApplying) {
                if (page.cacheDir === "")
                    page.finishColorApply()
                else if (page.readAppliedStampSync() === "")
                    colorApplyGrace.restart()
            }
        }
    }

    FolderListModel {
        id: libraryImages

        folder: page.library !== "" ? "file://" + page.library + "/images" : ""
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    Flickable {
        id: scroller

        anchors.fill: parent
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: column

            width: scroller.width
            spacing: VitrailTokens.gap("md")

            // Top hero row: desktop wallpaper showcase (left) + companion cards (right).
            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("md")

                Item {
                    id: heroCard

                    readonly property string heroWallpaperPath: !page.dark && page.prefs && page.prefs.wallpaperSplit
                                                                && page.prefs.wallpaperLight
                                                                ? page.prefs.wallpaperLight
                                                                : (page.prefs ? page.prefs.wallpaper : "")
                    readonly property string heroUrl: page.previewUrlOf(heroCard.heroWallpaperPath)
                    readonly property real cornerRadius: VitrailTokens.radius * VitrailTokens.card.radiusFactor

                    Layout.fillWidth: true
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: VitrailTokens.swatch.heroHeight

                    // Fallback / under-layer polished diagonal surface gradient.
                    Rectangle {
                        anchors.fill: parent
                        radius: heroCard.cornerRadius
                        border.width: 1
                        border.color: page.palette.outline
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: VitrailTokens.solid("primary", 0.20, page.palette.surfaceHigh) }
                            GradientStop { position: 0.55; color: VitrailTokens.solid("info", 0.14, page.palette.surfaceHigh) }
                            GradientStop { position: 1.0; color: VitrailTokens.solid("surface", 0.90, page.palette.surfaceHigh) }
                        }
                    }

                    Item {
                        id: heroArt

                        anchors.fill: parent
                        visible: false
                        layer.enabled: true

                        Rectangle {
                            anchors.fill: parent
                            color: page.palette.surfaceHigh
                        }

                        Image {
                            id: heroImage

                            anchors.fill: parent
                            source: heroCard.heroUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(heroCard.width * 2, heroCard.height * 2)
                            opacity: heroCard.heroUrl !== "" && status === Image.Ready ? 1 : 0
                        }

                        // Subtle bottom scrim so pills stay readable on bright wallpapers.
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: parent.height * 0.55
                            opacity: heroCard.heroUrl !== "" && heroImage.status === Image.Ready ? 1 : 0
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
                            }
                        }
                    }

                    MultiEffect {
                        anchors.fill: parent
                        visible: heroCard.heroUrl !== "" && heroImage.status === Image.Ready
                        source: heroArt
                        maskEnabled: true
                        maskSource: heroMask
                    }

                    Item {
                        id: heroMask

                        anchors.fill: parent
                        visible: false
                        layer.enabled: true

                        Rectangle {
                            anchors.fill: parent
                            radius: heroCard.cornerRadius
                            color: "black"
                        }
                    }

                    // Top-right 4-dot palette pill.
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: VitrailTokens.gap("md")
                        width: paletteDotsRow.implicitWidth + 16
                        height: paletteDotsRow.implicitHeight + 10
                        radius: height / 2
                        color: Qt.rgba(0, 0, 0, 0.48)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.14)

                        Row {
                            id: paletteDotsRow

                            anchors.centerIn: parent
                            spacing: 5

                            Rectangle {
                                width: VitrailTokens.swatch.dot
                                height: VitrailTokens.swatch.dot
                                radius: width / 2
                                color: page.palette.primary
                            }

                            Rectangle {
                                width: VitrailTokens.swatch.dot
                                height: VitrailTokens.swatch.dot
                                radius: width / 2
                                color: (page.palette.data && page.palette.data.secondary)
                                       || VitrailTokens.solid("primary", 0.55, page.palette.surfaceHigh)
                            }

                            Rectangle {
                                width: VitrailTokens.swatch.dot
                                height: VitrailTokens.swatch.dot
                                radius: width / 2
                                color: page.palette.info
                            }

                            Rectangle {
                                width: VitrailTokens.swatch.dot
                                height: VitrailTokens.swatch.dot
                                radius: width / 2
                                color: (page.palette.data && page.palette.data.primary_container)
                                       || VitrailTokens.solid("primary", 0.3, page.palette.surface)
                            }
                        }
                    }

                    // Bottom-left Desktop label pill.
                    Rectangle {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: VitrailTokens.gap("md")
                        width: desktopPillRow.implicitWidth + 2 * VitrailTokens.gap("md")
                        height: desktopPillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                        radius: height / 2
                        color: Qt.rgba(0, 0, 0, 0.54)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)

                        Row {
                            id: desktopPillRow

                            anchors.centerIn: parent
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "desktop_windows"
                                pixelSize: VitrailTokens.size("body")
                                color: (page.palette.data && page.palette.data.primary_fixed)
                                       || (page.dark ? page.palette.primary : "#ffffff")
                            }

                            VitrailText {
                                anchors.verticalCenter: parent.verticalCenter
                                variant: "label"
                                font.weight: Font.DemiBold
                                color: "#ffffff"
                                text: page.t("appearance.desktop")
                            }

                            VitrailText {
                                anchors.verticalCenter: parent.verticalCenter
                                variant: "label"
                                color: Qt.rgba(1, 1, 1, 0.74)
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, 160)
                                text: page.basename(heroCard.heroWallpaperPath) || page.t("appearance.wallpaperNone")
                            }
                        }
                    }

                    // Bottom-right CTA button.
                    VitrailButton {
                        objectName: "changeWallpaperButton"

                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: VitrailTokens.gap("md")
                        variant: "elevated"
                        tone: "primary"
                        size: "md"
                        icon: "image"
                        text: page.t("appearance.changeWallpaper")
                        onClicked: page.openCategory("wallpaper")
                    }
                }

                // Right companion cards panel: Lock screen + Light mode wallpaper.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 10
                    Layout.preferredHeight: VitrailTokens.swatch.heroHeight
                    radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                    color: VitrailTokens.solid("foreground", VitrailTokens.card.fillAlpha, page.palette.surfaceHigh)
                    border.width: 1
                    border.color: page.palette.outline

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        Item {
                            id: lockscreenCard

                            objectName: "lockscreenCard"
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            HoverHandler { id: lockHover }

                            Rectangle {
                                anchors.fill: parent
                                topLeftRadius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                                topRightRadius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                                color: VitrailTokens.solid("primary", 0.08, page.palette.surfaceHigh)
                                opacity: lockHover.hovered ? 1 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: VitrailTokens.duration("fast")
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 2 * VitrailTokens.gap("md")
                                spacing: VitrailTokens.gap("xs")

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: VitrailTokens.card.sectionBadge
                                    height: VitrailTokens.card.sectionBadge

                                    VitrailShape {
                                        anchors.fill: parent
                                        kind: "cookie9"
                                        fill: VitrailTokens.solid(
                                            "primary",
                                            page.prefs && page.prefs.lockscreenWallpaper ? 0.28 : VitrailTokens.card.badgeAlpha,
                                            page.palette.surfaceHigh
                                        )
                                    }

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        icon: "lock"
                                        pixelSize: VitrailTokens.size("subtitle")
                                        color: page.palette.primary
                                    }
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "body"
                                    font.weight: Font.Medium
                                    color: page.palette.foreground
                                    text: page.t("appearance.lockScreen")
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "label"
                                    color: page.palette.muted
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    text: page.prefs && page.prefs.lockscreenWallpaper
                                          ? page.basename(page.prefs.lockscreenWallpaper)
                                          : page.t("appearance.lockScreen.same")
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: wallpaperPickPopup.open()
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: VitrailTokens.gap("md")
                            Layout.rightMargin: VitrailTokens.gap("md")
                            Layout.preferredHeight: 1
                            color: page.palette.outline
                        }

                        Item {
                            id: lightModeCard

                            readonly property var lightList: page.prefs && page.prefs.wallpaperLightSelection
                                ? String(page.prefs.wallpaperLightSelection).split("|").filter(function (p) { return p !== "" })
                                : []
                            readonly property bool lightActive: Boolean(
                                page.prefs && page.prefs.wallpaperSplit
                                && (page.prefs.wallpaperLight || lightModeCard.lightList.length > 0)
                            )

                            objectName: "lightModeCard"
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            HoverHandler { id: lightHover }

                            Rectangle {
                                anchors.fill: parent
                                bottomLeftRadius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                                bottomRightRadius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                                color: VitrailTokens.solid("primary", 0.08, page.palette.surfaceHigh)
                                opacity: lightHover.hovered ? 1 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: VitrailTokens.duration("fast")
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 2 * VitrailTokens.gap("md")
                                spacing: VitrailTokens.gap("xs")

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: VitrailTokens.card.sectionBadge
                                    height: VitrailTokens.card.sectionBadge

                                    VitrailShape {
                                        anchors.fill: parent
                                        kind: "cookie9"
                                        fill: VitrailTokens.solid(
                                            "primary",
                                            lightModeCard.lightActive ? 0.28 : VitrailTokens.card.badgeAlpha,
                                            page.palette.surfaceHigh
                                        )
                                    }

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        icon: "light_mode"
                                        pixelSize: VitrailTokens.size("subtitle")
                                        color: page.palette.primary
                                    }
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "body"
                                    font.weight: Font.Medium
                                    color: page.palette.foreground
                                    text: page.t("appearance.lightMode")
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "label"
                                    color: page.palette.muted
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    text: page.prefs && page.prefs.wallpaperSplit && lightModeCard.lightList.length > 1
                                          ? page.t("appearance.lightMode.count").replace("%1", lightModeCard.lightList.length)
                                          : (page.prefs && page.prefs.wallpaperSplit && page.prefs.wallpaperLight
                                             ? page.basename(page.prefs.wallpaperLight)
                                             : page.t("appearance.lightMode.same"))
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (page.prefs)
                                        page.prefs.wallpaperSplit = true
                                    page.openWallpaperLight()
                                }
                            }
                        }
                    }
                }
            }

            // Bottom Color Scheme Card.
            Rectangle {
                Layout.fillWidth: true
                radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                color: VitrailTokens.solid("foreground", VitrailTokens.card.fillAlpha, page.palette.surfaceHigh)
                border.width: 1
                border.color: page.palette.outline
                implicitHeight: schemeCol.implicitHeight + 2 * VitrailTokens.gap("lg")

                ColumnLayout {
                    id: schemeCol

                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("lg")
                    spacing: VitrailTokens.gap("md")

                    // Header row: scalloped palette badge + title/subtitle + busy pill + mode pills.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("md")

                        Item {
                            width: VitrailTokens.card.sectionBadge
                            height: VitrailTokens.card.sectionBadge

                            VitrailShape {
                                anchors.fill: parent
                                kind: "cookie9"
                                fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                icon: "palette"
                                pixelSize: VitrailTokens.size("subtitle")
                                color: page.palette.primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            VitrailText {
                                variant: "subtitle"
                                font.weight: Font.DemiBold
                                color: page.palette.foreground
                                text: page.t("appearance.colorScheme")
                            }

                            VitrailText {
                                objectName: "schemeSubtitle"
                                Layout.fillWidth: true
                                variant: "label"
                                color: page.palette.muted
                                elide: Text.ElideRight
                                text: page.summary.name + " · " + page.summary.source
                            }
                        }

                        Rectangle {
                            objectName: "colorApplyingBadge"
                            visible: page.colorApplying
                            implicitWidth: applyingRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                            implicitHeight: applyingRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                            radius: height / 2
                            color: VitrailTokens.solid("primary", 0.16, page.palette.surfaceHigh)
                            border.width: 1
                            border.color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.30)

                            Row {
                                id: applyingRow

                                anchors.centerIn: parent
                                spacing: VitrailTokens.gap("xs")

                                VitrailBusy {
                                    anchors.verticalCenter: parent.verticalCenter
                                    running: page.colorApplying
                                    size: 14
                                    color: page.palette.primary
                                }

                                VitrailText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    variant: "label"
                                    font.weight: Font.Medium
                                    color: page.palette.primary
                                    text: page.t("appearance.applying")
                                }
                            }
                        }

                        Rectangle {
                            enabled: !page.colorApplying
                            opacity: page.colorApplying ? 0.55 : 1.0
                            implicitWidth: modePillsRow.implicitWidth + 6
                            implicitHeight: modePillsRow.implicitHeight + 6
                            radius: height / 2
                            color: VitrailTokens.solid("foreground", 0.06, page.palette.surfaceHigh)
                            border.width: 1
                            border.color: page.palette.outline

                            Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }

                            Row {
                                id: modePillsRow

                                anchors.centerIn: parent
                                spacing: VitrailTokens.gap("xs")

                                Repeater {
                                    model: [
                                        { key: "auto", icon: "contrast", label: page.t("theme.auto") },
                                        { key: "light", icon: "light_mode", label: page.t("theme.light") },
                                        { key: "dark", icon: "dark_mode", label: page.t("theme.dark") }
                                    ]

                                    delegate: Rectangle {
                                        id: modePill

                                        required property var modelData
                                        readonly property bool active: page.prefs && page.prefs.appearance === modePill.modelData.key

                                        objectName: "modePill_" + modePill.modelData.key
                                        implicitWidth: modeRow.implicitWidth + 2 * VitrailTokens.gap("md")
                                        implicitHeight: VitrailTokens.swatch.modePill
                                        radius: height / 2
                                        color: modePill.active
                                               ? page.palette.primary
                                               : (modeHover.hovered
                                                  ? VitrailTokens.solid("foreground", 0.08, page.palette.surfaceHigh)
                                                  : "transparent")

                                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                        HoverHandler { id: modeHover }

                                        Row {
                                            id: modeRow

                                            anchors.centerIn: parent
                                            spacing: VitrailTokens.gap("xs")

                                            Item {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: VitrailTokens.size("subtitle") + 6
                                                height: VitrailTokens.size("subtitle") + 6

                                                VitrailShape {
                                                    anchors.fill: parent
                                                    visible: modePill.active
                                                    kind: "cookie9"
                                                    fill: Qt.rgba(page.palette.accentForeground.r,
                                                                  page.palette.accentForeground.g,
                                                                  page.palette.accentForeground.b, 0.16)
                                                }

                                                VitrailIcon {
                                                    anchors.centerIn: parent
                                                    icon: modePill.modelData.icon
                                                    pixelSize: VitrailTokens.size("body")
                                                    color: modePill.active ? page.palette.accentForeground : page.palette.foreground
                                                }
                                            }

                                            VitrailText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                variant: "label"
                                                font.weight: modePill.active ? Font.DemiBold : Font.Medium
                                                color: modePill.active ? page.palette.accentForeground : page.palette.foreground
                                                text: modePill.modelData.label
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                            onClicked: page.applyAppearanceMode(modePill.modelData.key)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: page.palette.outline
                    }

                    // Filter / category pills row.
                    Flow {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: [
                                { key: "wallpaper", icon: "wallpaper", labelKey: "appearance.tab.wallpaper" },
                                { key: "themes", icon: "format_paint", labelKey: "appearance.tab.themes" },
                                { key: "custom", icon: "edit", labelKey: "appearance.tab.custom" },
                                { key: "customize", icon: "tune", labelKey: "appearance.tab.customize" }
                            ]

                            delegate: Rectangle {
                                id: filterPill

                                required property var modelData
                                readonly property bool active: page.activeTab === filterPill.modelData.key
                                readonly property string badgeCount: {
                                    if (filterPill.modelData.key === "wallpaper")
                                        return String(page.wallpaperSchemeList.length)
                                    if (filterPill.modelData.key === "themes")
                                        return String(Themes.PRESET_THEMES.length)
                                    if (filterPill.modelData.key === "custom")
                                        return String(page.customThemes.length)
                                    return ""
                                }

                                objectName: "filterPill_" + filterPill.modelData.key
                                width: filterRow.implicitWidth + 2 * VitrailTokens.gap("md")
                                height: VitrailTokens.swatch.filterPill
                                radius: height / 2
                                color: filterPill.active
                                       ? VitrailTokens.solid("primary", VitrailTokens.card.pillFillAlpha, page.palette.surfaceHigh)
                                       : (filterHover.hovered
                                          ? VitrailTokens.solid("foreground", VitrailTokens.card.pillHoverAlpha, page.palette.surfaceHigh)
                                          : "transparent")
                                border.width: filterPill.active ? 1 : 0
                                border.color: filterPill.active
                                              ? Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.35)
                                              : "transparent"

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                HoverHandler { id: filterHover }

                                Shape {
                                    anchors.fill: parent
                                    visible: !filterPill.active
                                    preferredRendererType: Shape.CurveRenderer

                                    ShapePath {
                                        fillColor: "transparent"
                                        strokeWidth: 1
                                        strokeStyle: ShapePath.DashLine
                                        dashPattern: [3, 3]
                                        strokeColor: Qt.rgba(page.palette.foreground.r,
                                                             page.palette.foreground.g,
                                                             page.palette.foreground.b, VitrailTokens.card.dashAlpha)

                                        PathSvg { path: Shapes.outlinePath(filterPill.width, filterPill.height, filterPill.height / 2, 0, 0) }
                                    }
                                }

                                Row {
                                    id: filterRow

                                    anchors.centerIn: parent
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        icon: filterPill.active && filterPill.modelData.key !== "customize"
                                              ? "check" : filterPill.modelData.icon
                                        pixelSize: VitrailTokens.size("body")
                                        color: filterPill.active ? page.palette.foreground : page.palette.muted
                                    }

                                    VitrailText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        variant: "label"
                                        font.weight: filterPill.active ? Font.DemiBold : Font.Medium
                                        color: filterPill.active ? page.palette.foreground : page.palette.muted
                                        text: page.t(filterPill.modelData.labelKey)
                                    }

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: filterPill.badgeCount !== ""
                                        width: countText.implicitWidth + 10
                                        height: countText.implicitHeight + 4
                                        radius: height / 2
                                        color: filterPill.active
                                               ? VitrailTokens.solid("foreground", 0.14, page.palette.surfaceHigh)
                                               : VitrailTokens.solid("foreground", 0.08, page.palette.surfaceHigh)

                                        VitrailText {
                                            id: countText

                                            anchors.centerIn: parent
                                            variant: "label"
                                            font.pixelSize: Math.max(9, VitrailTokens.size("label") - 1)
                                            color: filterPill.active ? page.palette.foreground : page.palette.muted
                                            text: filterPill.badgeCount
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: page.tab = filterPill.modelData.key
                                }
                            }
                        }
                    }

                    // Tab 1: Wallpaper Colors Swatch Grid.
                    GridLayout {
                        visible: page.activeTab === "wallpaper"
                        enabled: !page.colorApplying
                        opacity: page.colorApplying ? 0.55 : 1.0
                        Layout.fillWidth: true
                        columns: Math.max(4, Math.floor((schemeCol.width + VitrailTokens.gap("sm"))
                                                         / (VitrailTokens.swatch.tileWidth + VitrailTokens.gap("sm"))))
                        rowSpacing: VitrailTokens.gap("sm")
                        columnSpacing: VitrailTokens.gap("sm")

                        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }

                        Repeater {
                            model: page.wallpaperSchemeList

                            delegate: Rectangle {
                                id: wallTile

                                required property var modelData
                                readonly property bool selected: page.prefs
                                                                 && page.prefs.colorTheme === ""
                                                                 && page.prefs.systemColor === ""
                                                                 && (page.prefs.colorScheme || "tonal") === wallTile.modelData.key

                                objectName: "wallpaperSchemeTile_" + wallTile.modelData.key
                                Layout.fillWidth: true
                                Layout.preferredHeight: VitrailTokens.swatch.namedTileHeight
                                radius: VitrailTokens.radius
                                color: wallTile.selected
                                       ? VitrailTokens.solid("primary", 0.24, page.palette.surfaceHigh)
                                       : VitrailTokens.solid("foreground", wallTileHover.hovered ? 0.12 : 0.07, page.palette.surfaceHigh)
                                border.width: wallTile.selected ? VitrailTokens.swatch.ring : 0
                                border.color: wallTile.selected ? page.palette.primary : "transparent"

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                HoverHandler { id: wallTileHover }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 2 * VitrailTokens.gap("xs")
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailColorSwatch {
                                        Layout.alignment: Qt.AlignHCenter
                                        diameter: VitrailTokens.swatch.diameter
                                        primaryColor: wallTile.modelData.colors[0]
                                        secondaryColor: wallTile.modelData.colors[1]
                                        tertiaryColor: wallTile.modelData.colors[2]
                                        selected: false
                                    }

                                    VitrailText {
                                        objectName: "wallpaperSchemeLabel_" + wallTile.modelData.key
                                        Layout.fillWidth: true
                                        variant: "label"
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        color: wallTile.selected ? page.palette.foreground : page.palette.muted
                                        font.weight: wallTile.selected ? Font.DemiBold : Font.Normal
                                        text: page.t("palette.scheme." + wallTile.modelData.key)
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                    onClicked: page.applyWallpaperScheme(wallTile.modelData.key)
                                }
                            }
                        }
                    }

                    // Tab 2: 32 Curated Preset Themes Grid.
                    GridLayout {
                        visible: page.activeTab === "themes"
                        enabled: !page.colorApplying
                        opacity: page.colorApplying ? 0.55 : 1.0
                        Layout.fillWidth: true
                        columns: Math.max(4, Math.floor((schemeCol.width + VitrailTokens.gap("sm"))
                                                         / (VitrailTokens.swatch.tileWidth + VitrailTokens.gap("sm"))))
                        rowSpacing: VitrailTokens.gap("sm")
                        columnSpacing: VitrailTokens.gap("sm")

                        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }

                        Repeater {
                            model: Themes.PRESET_THEMES

                            delegate: Rectangle {
                                id: presetTile

                                required property var modelData
                                readonly property bool selected: page.prefs && page.prefs.colorTheme === presetTile.modelData.id
                                readonly property var cols: page.dark ? presetTile.modelData.dark : presetTile.modelData.light

                                objectName: "presetThemeTile_" + presetTile.modelData.id
                                Layout.fillWidth: true
                                Layout.preferredHeight: VitrailTokens.swatch.namedTileHeight
                                radius: VitrailTokens.radius
                                color: presetTile.selected
                                       ? VitrailTokens.solid("primary", 0.24, page.palette.surfaceHigh)
                                       : VitrailTokens.solid("foreground", presetHover.hovered ? 0.12 : 0.07, page.palette.surfaceHigh)
                                border.width: presetTile.selected ? VitrailTokens.swatch.ring : 0
                                border.color: presetTile.selected ? page.palette.primary : "transparent"

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                HoverHandler { id: presetHover }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 2 * VitrailTokens.gap("xs")
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailColorSwatch {
                                        Layout.alignment: Qt.AlignHCenter
                                        diameter: VitrailTokens.swatch.diameter
                                        primaryColor: presetTile.cols[0]
                                        secondaryColor: presetTile.cols[1]
                                        tertiaryColor: presetTile.cols[2]
                                        selected: false
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "label"
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        color: presetTile.selected ? page.palette.foreground : page.palette.muted
                                        font.weight: presetTile.selected ? Font.DemiBold : Font.Normal
                                        text: presetTile.modelData.name
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                    onClicked: page.applyPresetTheme(presetTile.modelData)
                                }
                            }
                        }
                    }

                    // Tab 3: Custom Themes Grid + Add Card.
                    ColumnLayout {
                        visible: page.activeTab === "custom"
                        enabled: !page.colorApplying
                        opacity: page.colorApplying ? 0.55 : 1.0
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("md")

                        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }

                        VitrailText {
                            visible: page.customThemes.length === 0
                            Layout.fillWidth: true
                            variant: "content"
                            color: page.palette.muted
                            wrapMode: Text.WordWrap
                            text: page.t("appearance.custom.empty")
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: Math.max(4, Math.floor((schemeCol.width + VitrailTokens.gap("sm"))
                                                             / (VitrailTokens.swatch.tileWidth + VitrailTokens.gap("sm"))))
                            rowSpacing: VitrailTokens.gap("sm")
                            columnSpacing: VitrailTokens.gap("sm")

                            Repeater {
                                model: page.customThemes

                                delegate: Rectangle {
                                    id: customTile

                                    required property var modelData
                                    readonly property bool selected: page.prefs && page.prefs.colorTheme === customTile.modelData.id
                                    readonly property var cols: Themes.previewForSeed(
                                        customTile.modelData.seed,
                                        customTile.modelData.scheme,
                                        page.dark
                                    )

                                    objectName: "customThemeTile_" + customTile.modelData.id
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: VitrailTokens.swatch.namedTileHeight
                                    radius: VitrailTokens.radius
                                    color: customTile.selected
                                           ? VitrailTokens.solid("primary", 0.24, page.palette.surfaceHigh)
                                           : VitrailTokens.solid("foreground", customHover.hovered ? 0.12 : 0.07, page.palette.surfaceHigh)
                                    border.width: customTile.selected ? VitrailTokens.swatch.ring : 0
                                    border.color: customTile.selected ? page.palette.primary : "transparent"

                                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                    HoverHandler { id: customHover }

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        width: parent.width - 2 * VitrailTokens.gap("xs")
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailColorSwatch {
                                            Layout.alignment: Qt.AlignHCenter
                                            diameter: VitrailTokens.swatch.diameter
                                            primaryColor: customTile.cols[0]
                                            secondaryColor: customTile.cols[1]
                                            tertiaryColor: customTile.cols[2]
                                            selected: false
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "label"
                                            elide: Text.ElideRight
                                            horizontalAlignment: Text.AlignHCenter
                                            color: customTile.selected ? page.palette.foreground : page.palette.muted
                                            font.weight: customTile.selected ? Font.DemiBold : Font.Normal
                                            text: customTile.modelData.name
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                        onClicked: page.applyCustomTheme(customTile.modelData)
                                    }

                                    VitrailButton {
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 2
                                        visible: customHover.hovered && !page.colorApplying
                                        variant: "plain"
                                        tone: "error"
                                        size: "sm"
                                        icon: "close"
                                        onClicked: page.deleteCustomTheme(customTile.modelData.id)
                                    }
                                }
                            }

                            Item {
                                id: addCustomCard

                                Layout.fillWidth: page.customThemes.length > 0
                                Layout.preferredWidth: VitrailTokens.swatch.tileWidth
                                Layout.minimumWidth: VitrailTokens.swatch.tileWidth
                                Layout.preferredHeight: VitrailTokens.swatch.namedTileHeight

                                HoverHandler { id: addCustomHover }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: VitrailTokens.radius
                                    color: addCustomHover.hovered
                                           ? VitrailTokens.solid("foreground", 0.06, page.palette.surfaceHigh)
                                           : "transparent"
                                }

                                Shape {
                                    anchors.fill: parent
                                    preferredRendererType: Shape.CurveRenderer

                                    ShapePath {
                                        fillColor: "transparent"
                                        strokeWidth: 1
                                        strokeStyle: ShapePath.DashLine
                                        dashPattern: [3, 3]
                                        strokeColor: Qt.rgba(page.palette.foreground.r,
                                                             page.palette.foreground.g,
                                                             page.palette.foreground.b, VitrailTokens.card.dashAlpha)

                                        PathSvg { path: Shapes.outlinePath(addCustomCard.width, addCustomCard.height, VitrailTokens.radius, 0, 0) }
                                    }
                                }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 2 * VitrailTokens.gap("xs")
                                    spacing: VitrailTokens.gap("xs")

                                    Item {
                                        Layout.alignment: Qt.AlignHCenter
                                        width: VitrailTokens.card.sectionBadge
                                        height: VitrailTokens.card.sectionBadge

                                        VitrailShape {
                                            anchors.fill: parent
                                            kind: "cookie9"
                                            fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                                        }

                                        VitrailIcon {
                                            anchors.centerIn: parent
                                            icon: "add"
                                            pixelSize: VitrailTokens.size("subtitle")
                                            color: page.palette.primary
                                        }
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "label"
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        color: page.palette.foreground
                                        text: page.t("appearance.custom.add")
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                    onClicked: customThemeDialog.show()
                                }
                            }
                        }
                    }

                    // Tab 4: Customize (Surface material, Opacity, Launch animation).
                    ColumnLayout {
                        visible: page.activeTab === "customize"
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("md")

                        VitrailSettingRow {
                            icon: "blur_on"
                            label: page.t("surface.material")
                            description: page.t("surface.help")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSegmented {
                                options: [
                                    { key: "solid", icon: "square", label: page.t("surface.solid") },
                                    { key: "glass", icon: "blur_on", label: page.t("surface.glass") }
                                ]
                                current: page.prefs ? page.prefs.surfaceStyle : "glass"
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onSelected: function (key) {
                                    if (page.prefs)
                                        page.prefs.surfaceStyle = key
                                }
                            }
                        }

                        VitrailSlider {
                            Layout.fillWidth: true
                            label: page.t("surface.opacity")
                            suffix: "%"
                            from: 20
                            to: 100
                            stepSize: 1
                            value: (page.prefs ? page.prefs.surfaceOpacity : 0.9) * 100
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onMoved: function (value) {
                                if (page.prefs)
                                    page.prefs.surfaceOpacity = value / 100
                            }
                        }

                        VitrailSettingRow {
                            icon: "water_drop"
                            label: page.t("appearance.launchAnimation")
                            description: page.t("appearance.launchAnimation.help")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSwitch {
                                objectName: "appearanceLaunchAnimation"

                                checked: page.prefs ? page.prefs.launchAnimation === true : true
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onToggled: function (value) {
                                    if (page.prefs)
                                        page.prefs.launchAnimation = value
                                }
                            }
                        }
                    }
                }
            }

            // System Color & Contrast Card.
            Rectangle {
                Layout.fillWidth: true
                radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
                color: VitrailTokens.solid("foreground", VitrailTokens.card.fillAlpha, page.palette.surfaceHigh)
                border.width: 1
                border.color: page.palette.outline
                implicitHeight: systemColorCol.implicitHeight + 2 * VitrailTokens.gap("lg")

                ColumnLayout {
                    id: systemColorCol

                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("lg")
                    spacing: VitrailTokens.gap("md")

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("md")

                        Item {
                            width: VitrailTokens.card.sectionBadge
                            height: VitrailTokens.card.sectionBadge

                            VitrailShape {
                                anchors.fill: parent
                                kind: "cookie9"
                                fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                icon: "colorize"
                                pixelSize: VitrailTokens.size("subtitle")
                                color: page.palette.primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            VitrailText {
                                variant: "subtitle"
                                font.weight: Font.DemiBold
                                color: page.palette.foreground
                                text: page.t("wallpaper.systemColor")
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: page.palette.muted
                                wrapMode: Text.WordWrap
                                text: page.t("wallpaper.systemColor.help")
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: page.palette.outline
                    }

                    Flow {
                        id: swatchFlow

                        Layout.fillWidth: true
                        enabled: !page.colorApplying
                        opacity: page.colorApplying ? 0.55 : 1.0
                        spacing: VitrailTokens.gap("xs")

                        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }

                        Item {
                            id: autoColorChip

                            readonly property bool chosen: Boolean(page.prefs
                                                                   && page.prefs.systemColor === ""
                                                                   && page.prefs.colorTheme === "")

                            objectName: "autoColor"
                            width: 30
                            height: 30

                            Rectangle {
                                anchors.fill: parent
                                radius: 15
                                color: "transparent"
                                border.width: autoColorChip.chosen ? 2.5 : 0
                                border.color: page.palette.primary
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: autoColorChip.chosen ? 4.5 : 1
                                radius: width / 2
                                color: page.palette.surfaceHigh
                                border.width: autoColorChip.chosen ? 0 : 1
                                border.color: page.palette.outline
                            }

                            VitrailText {
                                anchors.centerIn: parent
                                variant: "label"
                                font.weight: Font.DemiBold
                                color: page.palette.foreground
                                text: page.t("wallpaper.systemColor.auto").charAt(0)
                            }

                            HoverHandler { cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                onClicked: page.applySystemColor("")
                            }
                        }

                        Repeater {
                            model: page.materialColors

                            delegate: Item {
                                id: colorSwatch

                                required property string modelData
                                required property int index
                                readonly property bool chosen: Boolean(page.prefs
                                                                       && page.prefs.colorTheme === ""
                                                                       && page.prefs.systemColor !== ""
                                                                       && String(page.prefs.systemColor).toLowerCase() === colorSwatch.modelData.toLowerCase())

                                objectName: "systemColorSwatch_" + colorSwatch.index
                                width: 30
                                height: 30

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 15
                                    color: "transparent"
                                    border.width: colorSwatch.chosen ? 2.5 : 0
                                    border.color: page.palette.primary
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: colorSwatch.chosen ? 4.5 : 1
                                    radius: width / 2
                                    color: colorSwatch.modelData
                                }

                                HoverHandler { cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                    onClicked: page.applySystemColor(colorSwatch.modelData)
                                }
                            }
                        }

                        Item {
                            objectName: "customColor"
                            width: 30
                            height: 30

                            Rectangle {
                                anchors.fill: parent
                                radius: 15
                                color: "transparent"
                                border.width: page.customSystemColor ? 2.5 : 0
                                border.color: page.palette.primary
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: page.customSystemColor ? 4.5 : 1
                                radius: width / 2
                                color: page.customSystemColor ? String(page.prefs.systemColor) : page.palette.surfaceHigh
                                border.width: page.customSystemColor ? 0 : 1
                                border.color: page.palette.outline
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: !page.customSystemColor
                                icon: "palette"
                                color: page.palette.foreground
                                pixelSize: 15
                            }

                            HoverHandler { cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: page.colorApplying ? Qt.BusyCursor : Qt.PointingHandCursor
                                onClicked: accentColorDialog.show()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: page.palette.outline
                    }

                    VitrailSettingRow {
                        objectName: "contrastRow"
                        icon: "contrast"
                        label: page.t("palette.contrast")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            objectName: "contrastSegmented"
                            enabled: !page.colorApplying
                            opacity: page.colorApplying ? 0.55 : 1.0
                            options: [
                                { key: "-1", icon: "tonality", label: page.t("palette.contrast.low") },
                                { key: "0", icon: "contrast", label: page.t("palette.contrast.standard") },
                                { key: "1", icon: "brightness_high", label: page.t("palette.contrast.high") }
                            ]
                            current: {
                                var c = page.prefs ? Number(page.prefs.colorContrast) : 0
                                return c <= -0.5 ? "-1" : c >= 0.5 ? "1" : "0"
                            }
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: function (key) {
                                page.applyContrast(Number(key))
                            }

                            Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }
                        }
                    }
                }
            }
        }
    }

    // Wallpaper picker popup for Lock screen.
    Popup {
        id: wallpaperPickPopup

        function assignPath(path) {
            if (!page.prefs)
                return
            page.prefs.lockscreenWallpaper = path
            wallpaperPickPopup.close()
        }

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        dim: false
        padding: VitrailTokens.gap("lg")
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: Math.min(540, page.width - 2 * VitrailTokens.gap("lg"))
        height: Math.min(460, contentItem.implicitHeight + 2 * wallpaperPickPopup.padding)

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: VitrailTokens.motion.smooth.scale; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
        }

        background: Rectangle {
            radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
            color: page.palette.surfaceHigh
            border.width: 1
            border.color: page.palette.outline
        }

        contentItem: ColumnLayout {
            spacing: VitrailTokens.gap("md")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("md")

                Item {
                    width: VitrailTokens.card.sectionBadge
                    height: VitrailTokens.card.sectionBadge

                    VitrailShape {
                        anchors.fill: parent
                        kind: "cookie9"
                        fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        icon: "lock"
                        pixelSize: VitrailTokens.size("subtitle")
                        color: page.palette.primary
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "subtitle"
                    font.weight: Font.DemiBold
                    color: page.palette.foreground
                    text: page.t("appearance.lockScreen")
                }

                VitrailButton {
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "close"
                    onClicked: wallpaperPickPopup.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: page.palette.outline
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                VitrailButton {
                    variant: "outlined"
                    tone: "secondary"
                    size: "sm"
                    icon: "restart_alt"
                    text: page.t("appearance.pick.useDesktop")
                    onClicked: wallpaperPickPopup.assignPath("")
                }

                Item { Layout.fillWidth: true }

                VitrailButton {
                    variant: "tonal"
                    tone: "primary"
                    size: "sm"
                    icon: "folder_open"
                    text: page.t("appearance.pick.browse")
                    onClicked: wallpaperFileDialog.open()
                }
            }

            VitrailText {
                visible: libraryImages.count === 0
                Layout.fillWidth: true
                Layout.preferredHeight: 120
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                variant: "content"
                color: page.palette.muted
                wrapMode: Text.WordWrap
                text: page.t("appearance.pick.empty")
            }

            GridView {
                visible: libraryImages.count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 260
                clip: true
                cellWidth: Math.floor(width / 3)
                cellHeight: 96
                model: libraryImages

                delegate: Item {
                    id: pickCell

                    required property string filePath
                    required property string fileName

                    readonly property bool chosen: Boolean(page.prefs
                                                   && page.prefs.lockscreenWallpaper === pickCell.filePath)

                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: VitrailTokens.radius * 0.7
                        color: page.palette.surface
                        border.width: pickCell.chosen ? 2 : 1
                        border.color: pickCell.chosen ? page.palette.primary : page.palette.outline

                        Item {
                            id: pickArt

                            anchors.fill: parent
                            anchors.margins: 2
                            visible: false
                            layer.enabled: true

                            Image {
                                anchors.fill: parent
                                source: "file://" + pickCell.filePath
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(220, 140)
                            }
                        }

                        MultiEffect {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: pickArt
                            maskEnabled: true
                            maskSource: pickMask
                        }

                        Item {
                            id: pickMask

                            anchors.fill: parent
                            anchors.margins: 2
                            visible: false
                            layer.enabled: true

                            Rectangle {
                                anchors.fill: parent
                                radius: VitrailTokens.radius * 0.6
                                color: "black"
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: wallpaperPickPopup.assignPath(pickCell.filePath)
                        }
                    }
                }
            }
        }
    }

    FileDialog {
        id: wallpaperFileDialog

        title: page.t("appearance.pick.browse")
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp)"]
        onAccepted: {
            var local = decodeURIComponent(String(wallpaperFileDialog.selectedFile).replace(/^file:\/\//, ""))
            if (local !== "")
                wallpaperPickPopup.assignPath(local)
        }
    }

    // New custom theme dialog.
    Popup {
        id: customThemeDialog

        property string scheme: "tonal"

        function show() {
            if (page.colorApplying)
                return
            customNameField.text = ""
            customThemeDialog.scheme = page.prefs && page.prefs.colorScheme ? page.prefs.colorScheme : "tonal"
            var initial = page.prefs && page.prefs.systemColor !== ""
                          ? String(page.prefs.systemColor)
                          : String(page.palette.primary)
            customColorPicker.adopt(initial)
            customThemeDialog.open()
        }

        function saveTheme() {
            if (page.colorApplying)
                return
            var trimmed = customNameField.text.trim()
            if (trimmed === "" || !customColorPicker.valid || !page.prefs)
                return
            var contrast = Number(page.prefs.colorContrast) || 0
            var next = Themes.addCustom(
                page.customThemes,
                trimmed,
                customColorPicker.hex,
                customThemeDialog.scheme,
                contrast
            )
            page.prefs.customColorThemes = Themes.encodeCustom(next)
            if (next.length > 0)
                page.applyCustomTheme(next[next.length - 1])
            customThemeDialog.close()
        }

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        dim: false
        padding: VitrailTokens.gap("lg")
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: VitrailTokens.colorPicker.dialog + 2 * customThemeDialog.padding
        height: contentItem.implicitHeight + 2 * customThemeDialog.padding

        onOpened: customNameField.forceActiveFocus()

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: VitrailTokens.motion.smooth.scale; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
        }

        background: Rectangle {
            radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
            color: page.palette.surfaceHigh
            border.width: 1
            border.color: page.palette.outline
        }

        contentItem: ColumnLayout {
            spacing: VitrailTokens.gap("md")

            Keys.onReturnPressed: customThemeDialog.saveTheme()
            Keys.onEnterPressed: customThemeDialog.saveTheme()

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("md")

                Item {
                    width: VitrailTokens.card.sectionBadge
                    height: VitrailTokens.card.sectionBadge

                    VitrailShape {
                        anchors.fill: parent
                        kind: "cookie9"
                        fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        icon: "edit"
                        pixelSize: VitrailTokens.size("subtitle")
                        color: page.palette.primary
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "subtitle"
                    font.weight: Font.DemiBold
                    color: page.palette.foreground
                    text: page.t("appearance.custom.add")
                }

                VitrailButton {
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "close"
                    onClicked: customThemeDialog.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: page.palette.outline
            }

            VitrailField {
                id: customNameField

                Layout.fillWidth: true
                size: "sm"
                label: page.t("appearance.custom.name")
                placeholder: page.t("appearance.custom.namePlaceholder")
                onEscaped: customThemeDialog.close()
            }

            VitrailColorPicker {
                id: customColorPicker

                Layout.fillWidth: true
                size: "sm"
                placeholder: page.t("wallpaper.systemColor.hex")
                onEscaped: customThemeDialog.close()
            }

            VitrailSelect {
                Layout.fillWidth: true
                label: page.t("appearance.colorScheme")
                current: customThemeDialog.scheme
                options: Themes.WALLPAPER_SCHEMES.map(function (key) {
                    return { key: key, label: page.t("palette.scheme." + key) }
                })
                foreground: page.palette.foreground
                accent: page.palette.primary
                panel: page.palette.surfaceHigh
                onSelected: function (key) { customThemeDialog.scheme = key }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Item { Layout.fillWidth: true }

                VitrailButton {
                    variant: "outlined"
                    tone: "secondary"
                    size: "sm"
                    text: page.t("appearance.custom.cancel")
                    onClicked: customThemeDialog.close()
                }

                VitrailButton {
                    variant: "flat"
                    tone: "primary"
                    size: "sm"
                    enabled: customNameField.text.trim() !== "" && customColorPicker.valid
                    text: page.t("appearance.custom.create")
                    onClicked: customThemeDialog.saveTheme()
                }
            }
        }
    }

    // Accent color picker dialog (Customize tab).
    Popup {
        id: accentColorDialog

        function show() {
            if (page.colorApplying)
                return
            var initial = page.prefs && page.prefs.systemColor !== ""
                          ? String(page.prefs.systemColor)
                          : String(page.palette.primary)
            accentColorPicker.adopt(initial)
            accentColorDialog.open()
        }

        function accept() {
            if (page.colorApplying || !accentColorPicker.valid || !page.prefs)
                return
            page.applySystemColor(accentColorPicker.hex)
            accentColorDialog.close()
        }

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        dim: false
        padding: VitrailTokens.gap("lg")
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: VitrailTokens.colorPicker.dialog + 2 * accentColorDialog.padding
        height: contentItem.implicitHeight + 2 * accentColorDialog.padding

        onOpened: accentColorPicker.focusCode()

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: VitrailTokens.motion.smooth.scale; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
        }

        background: Rectangle {
            radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
            color: page.palette.surfaceHigh
            border.width: 1
            border.color: page.palette.outline
        }

        contentItem: ColumnLayout {
            spacing: VitrailTokens.gap("md")

            Keys.onReturnPressed: accentColorDialog.accept()
            Keys.onEnterPressed: accentColorDialog.accept()

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("md")

                Item {
                    width: VitrailTokens.card.sectionBadge
                    height: VitrailTokens.card.sectionBadge

                    VitrailShape {
                        anchors.fill: parent
                        kind: "cookie9"
                        fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        icon: "colorize"
                        pixelSize: VitrailTokens.size("subtitle")
                        color: page.palette.primary
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "subtitle"
                    font.weight: Font.DemiBold
                    color: page.palette.foreground
                    text: page.t("wallpaper.systemColor.custom")
                }

                VitrailButton {
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "close"
                    onClicked: accentColorDialog.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: page.palette.outline
            }

            VitrailColorPicker {
                id: accentColorPicker

                Layout.fillWidth: true
                size: "md"
                placeholder: page.t("wallpaper.systemColor.hex")
                onEscaped: accentColorDialog.close()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Item { Layout.fillWidth: true }

                VitrailButton {
                    variant: "outlined"
                    tone: "secondary"
                    size: "sm"
                    text: page.t("dialog.cancel")
                    onClicked: accentColorDialog.close()
                }

                VitrailButton {
                    variant: "flat"
                    tone: "primary"
                    size: "sm"
                    enabled: accentColorPicker.valid
                    text: page.t("wallpaper.systemColor.use")
                    onClicked: accentColorDialog.accept()
                }
            }
        }
    }
}
