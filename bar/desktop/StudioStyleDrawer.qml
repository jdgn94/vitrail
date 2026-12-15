pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../kit/presets.js" as Presets
import "../lock/lock.js" as Lock

// Right-side floating rounded M3E drawer for the Studio Editor's visual style:
// presets, wallpapers, colors and surface for Desktop; wallpaper sync and
// privacy/blur/dim for Lockscreen; and monochrome pure-black controls for AOD.
Rectangle {
    id: root

    property var strings: ({})
    property var prefs: ({})
    property string cacheDir: ""
    property string surface: "desktop"
    property bool busy: false
    property var lastPresetBackup: null
    property string lastPresetName: ""
    property bool savingPreset: false
    property string draftPresetName: ""

    property var pending: ({})

    signal prefChanged(string key, var value)
    signal wallpaperPicked(string path)
    signal lockscreenWallpaperPicked(string path)
    signal presetApplied(var preset)
    signal presetUndoRequested()
    signal closeRequested()

    readonly property bool usingLightQueue: String(root.current("wallpaperSplit", "")).toLowerCase() === "true"
                                            && !VitrailTokens.dark
                                            && (String(root.current("wallpaperLightSelection", "")) !== ""
                                                || String(root.current("wallpaperLight", "")) !== "")
    readonly property string activeWallpaper: root.usingLightQueue
                                              ? String(root.current("wallpaperLight", ""))
                                              : String(root.current("wallpaper", ""))
    readonly property var selection: {
        var raw = root.usingLightQueue ? root.current("wallpaperLightSelection", "")
                                       : root.current("wallpaperSelection", "")
        var list = String(raw || "").split("|").filter(function (path) {
            return path !== "" && !/\.svg$/i.test(path)
        })
        return list.length === 0 && root.activeWallpaper && !/\.svg$/i.test(root.activeWallpaper)
               ? [root.activeWallpaper] : list
    }
    readonly property string activeLockWallpaper: String(root.current("lockscreenWallpaper", ""))
    readonly property var lockSelection: {
        var list = root.selection.slice()
        if (root.activeLockWallpaper !== "" && !/\.svg$/i.test(root.activeLockWallpaper)
                && list.indexOf(root.activeLockWallpaper) < 0)
            list.unshift(root.activeLockWallpaper)
        return list
    }
    readonly property var factory: Presets.factory()
    readonly property var saved: Presets.decode(root.current("lookPresets", "[]"))
    readonly property var allPresets: root.factory.map(function (item) {
        return {
            id: item.id,
            label: root.t(item.nameKey),
            builtin: true,
            raw: item,
            values: item.values || ({})
        }
    }).concat(root.saved.map(function (item) {
        return {
            id: item.id,
            label: item.name,
            builtin: false,
            raw: item,
            values: item.values || ({})
        }
    }))

    readonly property bool lockSyncWallpaper: root.boolPref("lockscreenSyncWallpaper", true)
    readonly property bool lockVideoPause: root.boolPref("lockscreenVideoPause", true)
    readonly property bool lockPrivacy: root.boolPref("lockscreenPrivacy", false)
    readonly property bool lockAutoLock: root.boolPref("lockscreenAutoLock", false)
    readonly property bool aodEnabled: root.boolPref("aodEnabled", false)
    readonly property bool aodPrivacy: root.boolPref("aodPrivacy", true)

    readonly property string headerIcon: root.surface === "lockscreen" ? "lock"
                                       : (root.surface === "aod" ? "bedtime" : "palette")
    readonly property string headerTitle: root.surface === "lockscreen" ? root.t("studio.style.title.lockscreen")
                                        : (root.surface === "aod" ? root.t("studio.style.title.aod")
                                                                  : root.t("studio.style.title.desktop"))
    readonly property string headerSubtitle: root.surface === "lockscreen" ? root.t("studio.style.subtitle.lockscreen")
                                           : (root.surface === "aod" ? root.t("studio.style.subtitle.aod")
                                                                     : root.t("studio.style.subtitle.desktop"))

    implicitWidth: 344
    implicitHeight: Math.min(720, header.implicitHeight + contentCol.implicitHeight + 3 * VitrailTokens.gap("md"))
    radius: Math.round(VitrailTokens.radius * 1.25)
    color: VitrailTokens.solid("surface", 0.96)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", 0.14)
    clip: true

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function current(key, fallback) {
        if (root.pending[key] !== undefined)
            return root.pending[key]
        var value = root.prefs ? root.prefs[key] : undefined
        return value === undefined || value === "" ? fallback : value
    }

    function boolPref(key, fallback) {
        var value = root.current(key, undefined)
        if (value === undefined)
            return fallback
        if (typeof value === "boolean")
            return value
        return String(value).toLowerCase() === "true"
    }

    function numPref(key, fallback) {
        var value = Number(root.current(key, fallback))
        return isFinite(value) ? value : fallback
    }

    function choose(key, value) {
        var next = Object.assign({}, root.pending)
        next[key] = value
        root.pending = next
        root.prefChanged(key, value)
    }

    function saveLook() {
        var next = Presets.add(root.saved, root.draftPresetName, Presets.capture(root.prefs))
        if (next === root.saved)
            return
        var encoded = Presets.encode(next)
        root.choose("lookPresets", encoded)
        root.savingPreset = false
        root.draftPresetName = ""
    }

    function previewForWallpaper(path) {
        var raw = String(path || "")
        if (raw === "")
            return ""
        if (/\.(mp4|webm|mkv|mov|m4v|avi|gif)$/i.test(raw)) {
            var vStem = raw.split("/").pop().replace(/\.[^.]+$/, "")
            return root.cacheDir !== "" && vStem !== ""
                   ? "file://" + root.cacheDir + "/previews/videos/" + vStem + ".jpg"
                   : ""
        }
        return "file://" + raw
    }

    onPrefsChanged: {
        var next = Object.assign({}, root.pending)
        var changed = false
        for (var key in next) {
            if (root.prefs && String(next[key]) === String(root.prefs[key])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pending = next
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            id: header

            icon: root.headerIcon
            title: root.headerTitle
            subtitle: root.headerSubtitle

            VitrailButton {
                objectName: "studioStyleClose"
                variant: "plain"
                size: "sm"
                icon: "close"
                enabled: !root.busy
                onClicked: root.closeRequested()
            }
        }

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: contentCol

                width: scroller.width > 0 ? scroller.width : root.implicitWidth - 2 * VitrailTokens.gap("md")
                spacing: VitrailTokens.gap("md")

                // --- DESKTOP SURFACE -----------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.surface === "desktop"
                    spacing: VitrailTokens.gap("md")

                    // 1. Presets block
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "auto_awesome"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.style.presets")
                            }

                            Rectangle {
                                implicitHeight: VitrailTokens.popup.pillHeight
                                implicitWidth: presetCountText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                                radius: height / 2
                                color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                                VitrailText {
                                    id: presetCountText

                                    anchors.centerIn: parent
                                    variant: "label"
                                    fontWeight: "demibold"
                                    color: VitrailTokens.color("primary")
                                    text: String(root.allPresets.length)
                                }
                            }
                        }

                        // Save current look card
                        Rectangle {
                            id: savePresetCard

                            objectName: "studioSavePresetCard"
                            Layout.fillWidth: true
                            Layout.preferredHeight: saveCardCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                            implicitHeight: saveCardCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                            color: VitrailTokens.solid("foreground",
                                                       saveCardHover.hovered && !root.savingPreset
                                                       ? VitrailTokens.popup.cardHoverAlpha
                                                       : VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: saveCardHover.hovered && !root.savingPreset
                                          ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                          : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                            HoverHandler {
                                id: saveCardHover
                                enabled: !root.savingPreset && !root.busy
                                cursorShape: Qt.PointingHandCursor
                            }

                            ColumnLayout {
                                id: saveCardCol

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.leftMargin: VitrailTokens.gap("md")
                                anchors.rightMargin: VitrailTokens.gap("md")
                                anchors.topMargin: VitrailTokens.popup.cardPadY
                                spacing: VitrailTokens.gap("sm")

                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: saveHeaderRow.implicitHeight

                                    RowLayout {
                                        id: saveHeaderRow

                                        anchors.fill: parent
                                        spacing: VitrailTokens.gap("sm")

                                        Rectangle {
                                            Layout.preferredWidth: VitrailTokens.popup.cardBadge
                                            Layout.preferredHeight: VitrailTokens.popup.cardBadge
                                            radius: width / 2
                                            color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                                            VitrailIcon {
                                                anchors.centerIn: parent
                                                icon: "save"
                                                pixelSize: VitrailTokens.popup.cardIcon
                                                tone: "primary"
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            VitrailText {
                                                Layout.fillWidth: true
                                                variant: "body"
                                                fontWeight: "demibold"
                                                elide: Text.ElideRight
                                                text: root.t("studio.preset.save")
                                            }

                                            VitrailText {
                                                Layout.fillWidth: true
                                                variant: "label"
                                                opacity: 0.72
                                                elide: Text.ElideRight
                                                text: root.t("studio.preset.saveHint")
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.savingPreset && !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.savingPreset = true
                                            Qt.callLater(function () { presetNameField.forceActiveFocus() })
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    visible: root.savingPreset
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailField {
                                        id: presetNameField

                                        objectName: "studioPresetNameField"
                                        Layout.fillWidth: true
                                        variant: "outline"
                                        size: "sm"
                                        label: root.t("studio.preset.namePlaceholder")
                                        text: root.draftPresetName
                                        onTextChanged: root.draftPresetName = text
                                        onAccepted: root.saveLook()
                                        onEscaped: {
                                            root.savingPreset = false
                                            root.draftPresetName = ""
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailButton {
                                            objectName: "studioPresetSaveBtn"
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            variant: "tonal"
                                            size: "sm"
                                            icon: "save"
                                            text: root.t("presets.save")
                                            enabled: !root.busy && root.draftPresetName.trim() !== ""
                                            onClicked: root.saveLook()
                                        }

                                        VitrailButton {
                                            objectName: "studioPresetCancelBtn"
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            variant: "text"
                                            size: "sm"
                                            text: root.t("dialog.cancel")
                                            enabled: !root.busy
                                            onClicked: {
                                                root.savingPreset = false
                                                root.draftPresetName = ""
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 2-column preset thumbnail grid
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: VitrailTokens.gap("sm")
                            rowSpacing: VitrailTokens.gap("sm")

                            Repeater {
                                model: root.allPresets

                                delegate: Rectangle {
                                    id: presetCard

                                    required property var modelData
                                    required property int index

                                    readonly property bool active: Presets.matches(modelData.raw, root.prefs)
                                    readonly property string thumbSource: root.previewForWallpaper(modelData.values.wallpaper)
                                    readonly property string appearanceMode: String(modelData.values.appearance || "auto")
                                    readonly property string swatchHex: modelData.values.systemColor ? String(modelData.values.systemColor) : ""

                                    objectName: "studioPresetCard-" + modelData.id
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: presetInner.implicitHeight + 2 * VitrailTokens.gap("xs")
                                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                                    color: presetCard.active
                                           ? VitrailTokens.solid("primary", presetHover.hovered
                                                                            ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                            : VitrailTokens.popup.cardActiveAlpha)
                                           : VitrailTokens.solid("foreground", presetHover.hovered
                                                                               ? VitrailTokens.popup.cardHoverAlpha
                                                                               : VitrailTokens.popup.cardFillAlpha)
                                    border.width: 1
                                    border.color: presetCard.active
                                                  ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                                  : (presetHover.hovered
                                                     ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                                     : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                    HoverHandler {
                                        id: presetHover
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                    }

                                    ColumnLayout {
                                        id: presetInner

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: VitrailTokens.gap("xs")
                                        spacing: VitrailTokens.gap("xs")

                                        Item {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 62

                                            Item {
                                                id: presetArt

                                                anchors.fill: parent
                                                visible: false
                                                layer.enabled: true

                                                Rectangle {
                                                    anchors.fill: parent
                                                    color: presetCard.swatchHex !== ""
                                                           ? presetCard.swatchHex
                                                           : VitrailTokens.solid("primary",
                                                                                 presetCard.appearanceMode === "dark" ? 0.24 : 0.34,
                                                                                 VitrailTokens.color("surfaceHigh"))
                                                }

                                                Image {
                                                    id: presetThumb

                                                    anchors.fill: parent
                                                    visible: presetCard.thumbSource !== ""
                                                    source: presetCard.thumbSource
                                                    sourceSize: Qt.size(240, 140)
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true
                                                    cache: true
                                                }

                                                VitrailIcon {
                                                    anchors.centerIn: parent
                                                    visible: presetCard.thumbSource === "" || presetThumb.status !== Image.Ready
                                                    icon: presetCard.appearanceMode === "light" ? "light_mode"
                                                        : (presetCard.appearanceMode === "dark" ? "dark_mode" : "contrast")
                                                    size: "md"
                                                    tone: presetCard.active ? "primary" : "muted"
                                                }
                                            }

                                            Item {
                                                id: presetMask

                                                anchors.fill: parent
                                                visible: false
                                                layer.enabled: true

                                                Rectangle {
                                                    anchors.fill: parent
                                                    radius: Math.max(4, Math.round(VitrailTokens.radius * 0.6))
                                                    color: VitrailTokens.color("foreground")
                                                }
                                            }

                                            MultiEffect {
                                                anchors.fill: parent
                                                source: presetArt
                                                maskEnabled: true
                                                maskSource: presetMask
                                            }

                                            Rectangle {
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                anchors.margins: 5
                                                width: 22
                                                height: 22
                                                radius: 11
                                                visible: presetCard.active
                                                color: VitrailTokens.solid("primary", 0.92)

                                                VitrailIcon {
                                                    anchors.centerIn: parent
                                                    icon: "check"
                                                    pixelSize: 13
                                                    color: VitrailTokens.color("accentForeground")
                                                }
                                            }
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 2
                                            Layout.rightMargin: 2
                                            variant: "label"
                                            fontWeight: "medium"
                                            elide: Text.ElideRight
                                            text: presetCard.modelData.label
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.presetApplied(presetCard.modelData.raw)
                                    }
                                }
                            }
                        }

                        // Undo preset card (when backup exists)
                        PopupCard {
                            objectName: "studioUndoPresetCard"
                            visible: root.lastPresetBackup !== null
                            clickable: !root.busy
                            icon: "undo"
                            tone: "info"
                            title: root.t("studio.preset.undo")
                            caption: root.lastPresetName !== ""
                                     ? root.lastPresetName
                                     : root.t("studio.preset.undoDetail")
                            onChosen: root.presetUndoRequested()
                        }
                    }

                    // Hairline divider
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    // 2. Wallpapers block
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "wallpaper"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.style.wallpapers")
                            }

                            Rectangle {
                                implicitHeight: VitrailTokens.popup.pillHeight
                                implicitWidth: wallpaperCountText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                                radius: height / 2
                                color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                                VitrailText {
                                    id: wallpaperCountText

                                    anchors.centerIn: parent
                                    variant: "label"
                                    fontWeight: "demibold"
                                    color: VitrailTokens.color("primary")
                                    text: String(root.selection.length)
                                }
                            }
                        }

                        Flickable {
                            id: wallpaperStrip

                            objectName: "studioWallpaperStrip"
                            Layout.fillWidth: true
                            Layout.preferredHeight: VitrailTokens.desktopEdit.strip.height
                            visible: root.selection.length > 0
                            contentWidth: wallpaperRow.width
                            contentHeight: height
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            Row {
                                id: wallpaperRow

                                height: parent.height
                                spacing: VitrailTokens.desktopEdit.strip.gap

                                Repeater {
                                    model: root.selection

                                    delegate: DesktopWallpaperTile {
                                        required property string modelData
                                        required property int index

                                        objectName: "studioWallpaperTile-" + index
                                        path: modelData
                                        cacheDir: root.cacheDir
                                        current: modelData === root.activeWallpaper
                                        onPicked: if (!root.busy) root.wallpaperPicked(modelData)
                                    }
                                }
                            }

                            WheelHandler {
                                acceptedDevices: PointerDevice.Mouse
                                onWheel: (event) => {
                                    wallpaperStrip.contentX = Math.max(0, Math.min(
                                        Math.max(0, wallpaperStrip.contentWidth - wallpaperStrip.width),
                                        wallpaperStrip.contentX - event.angleDelta.y))
                                }
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            visible: root.selection.length === 0
                            variant: "label"
                            opacity: 0.65
                            wrapMode: Text.WordWrap
                            text: root.t("appearance.pick.empty")
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    // 3. Theme, Colors & Surface
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "palette"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.style.colorsAndSurface")
                            }
                        }

                        VitrailSegmented {
                            objectName: "studioAppearanceSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: [
                                { key: "light", icon: "light_mode", label: root.t("theme.light") },
                                { key: "dark", icon: "dark_mode", label: root.t("theme.dark") },
                                { key: "auto", icon: "contrast", label: root.t("theme.auto") }
                            ]
                            current: String(root.current("appearance", "auto"))
                            onSelected: (key) => root.choose("appearance", key)
                        }

                        VitrailSegmented {
                            objectName: "studioSurfaceSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: [
                                { key: "glass", icon: "blur_on", label: root.t("surface.glass") },
                                { key: "solid", icon: "square", label: root.t("surface.solid") }
                            ]
                            current: String(root.current("surfaceStyle", "glass"))
                            onSelected: (key) => root.choose("surfaceStyle", key)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            opacity: 0.72
                            text: root.t("studio.style.colorMood")
                        }

                        VitrailSegmented {
                            objectName: "studioColorSchemeSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: ["tonal", "vibrant", "neutral", "expressive"].map(function (key) {
                                return { key: key, label: root.t("palette.scheme." + key) }
                            })
                            current: String(root.current("colorScheme", "tonal"))
                            onSelected: (key) => root.choose("colorScheme", key)
                        }

                        VitrailSlider {
                            objectName: "studioRadiusSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("studio.style.roundness")
                            suffix: " px"
                            from: VitrailTokens.ranges.radius.min
                            to: VitrailTokens.ranges.radius.max
                            stepSize: VitrailTokens.ranges.radius.step
                            value: root.numPref("radius", VitrailTokens.ranges.radius.value)
                            onMoved: (value) => root.choose("radius", value)
                        }

                        VitrailSlider {
                            objectName: "studioOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("studio.style.transparency")
                            suffix: "%"
                            from: Math.round(VitrailTokens.ranges.opacity.min * 100)
                            to: Math.round(VitrailTokens.ranges.opacity.max * 100)
                            stepSize: Math.round(VitrailTokens.ranges.opacity.step * 100)
                            value: Math.round(root.numPref("surfaceOpacity", VitrailTokens.ranges.opacity.value) * 100)
                            onMoved: (value) => root.choose("surfaceOpacity", Math.round(value) / 100)
                        }
                    }
                }

                // --- LOCKSCREEN SURFACE --------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.surface === "lockscreen"
                    spacing: VitrailTokens.gap("md")

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "wallpaper"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.lock.wallpaper")
                            }
                        }

                        PopupCard {
                            icon: "sync"
                            active: root.lockSyncWallpaper
                            title: root.t("bar.lockscreen.syncWallpaper")
                            caption: root.t("bar.lockscreen.syncWallpaper.help")

                            trailing: VitrailSwitch {
                                objectName: "studioLockSyncWall"
                                enabled: !root.busy
                                checked: root.lockSyncWallpaper
                                onToggled: (value) => root.choose("lockscreenSyncWallpaper", value)
                            }
                        }

                        Flickable {
                            id: lockWallpaperStrip

                            objectName: "studioLockWallpaperStrip"
                            Layout.fillWidth: true
                            Layout.preferredHeight: VitrailTokens.desktopEdit.strip.height
                            visible: !root.lockSyncWallpaper && root.lockSelection.length > 0
                            contentWidth: lockWallpaperRow.width
                            contentHeight: height
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            Row {
                                id: lockWallpaperRow

                                height: parent.height
                                spacing: VitrailTokens.desktopEdit.strip.gap

                                Repeater {
                                    model: root.lockSelection

                                    delegate: DesktopWallpaperTile {
                                        required property string modelData
                                        required property int index

                                        objectName: "studioLockWallpaperTile-" + index
                                        path: modelData
                                        cacheDir: root.cacheDir
                                        current: modelData === root.activeLockWallpaper
                                        onPicked: if (!root.busy) root.lockscreenWallpaperPicked(modelData)
                                    }
                                }
                            }
                        }

                        PopupCard {
                            icon: "pause"
                            active: root.lockVideoPause
                            title: root.t("bar.lockscreen.videoPause")
                            caption: root.t("bar.lockscreen.videoPause.help")

                            trailing: VitrailSwitch {
                                objectName: "studioLockVideoPause"
                                enabled: !root.busy
                                checked: root.lockVideoPause
                                onToggled: (value) => root.choose("lockscreenVideoPause", value)
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "shield_lock"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.lock.lookPrivacy")
                            }
                        }

                        PopupCard {
                            icon: "visibility_off"
                            active: root.lockPrivacy
                            title: root.t("bar.lockscreen.privacy")
                            caption: root.t("bar.lockscreen.privacy.help")

                            trailing: VitrailSwitch {
                                objectName: "studioLockPrivacy"
                                enabled: !root.busy
                                checked: root.lockPrivacy
                                onToggled: (value) => root.choose("lockscreenPrivacy", value)
                            }
                        }

                        VitrailSlider {
                            objectName: "studioLockBlurSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.lockscreen.blur")
                            suffix: " px"
                            from: VitrailTokens.ranges.lockscreenBlur.min
                            to: VitrailTokens.ranges.lockscreenBlur.max
                            stepSize: VitrailTokens.ranges.lockscreenBlur.step
                            value: root.numPref("lockscreenBlur", VitrailTokens.ranges.lockscreenBlur.value)
                            onMoved: (value) => root.choose("lockscreenBlur", value)
                        }

                        VitrailSlider {
                            objectName: "studioLockDimSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.lockscreen.dim")
                            suffix: "%"
                            from: Math.round(VitrailTokens.ranges.lockscreenDim.min * 100)
                            to: Math.round(VitrailTokens.ranges.lockscreenDim.max * 100)
                            stepSize: Math.round(VitrailTokens.ranges.lockscreenDim.step * 100)
                            value: Math.round(root.numPref("lockscreenDim", VitrailTokens.ranges.lockscreenDim.value) * 100)
                            onMoved: (value) => root.choose("lockscreenDim", Math.round(value) / 100)
                        }

                        PopupCard {
                            icon: "schedule"
                            active: root.lockAutoLock
                            title: root.t("bar.lockscreen.autoLock")
                            caption: root.t("bar.lockscreen.autoLock.help")

                            trailing: VitrailSwitch {
                                objectName: "studioLockAutoLock"
                                enabled: !root.busy
                                checked: root.lockAutoLock
                                onToggled: (value) => root.choose("lockscreenAutoLock", value)
                            }
                        }

                        VitrailSelect {
                            objectName: "studioLockTimeout"
                            Layout.fillWidth: true
                            enabled: root.lockAutoLock && !root.busy
                            label: root.t("bar.lockscreen.timeout")
                            options: Lock.timerOptions(Lock.LOCK_TIMEOUTS)
                            current: Lock.nearestPresetKey(
                                         root.numPref("lockscreenTimeout", VitrailTokens.ranges.lockscreenTimeout.value),
                                         Lock.LOCK_TIMEOUTS)
                            onSelected: (key) => root.choose("lockscreenTimeout", Number(key))
                        }
                    }
                }

                // --- AOD SURFACE ---------------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.surface === "aod"
                    spacing: VitrailTokens.gap("md")

                    PopupCard {
                        icon: "bedtime"
                        active: root.aodEnabled
                        title: root.t("bar.aod.enabled")
                        caption: root.t("bar.aod.enabled.help")

                        trailing: VitrailSwitch {
                            objectName: "studioAodEnabled"
                            enabled: !root.busy
                            checked: root.aodEnabled
                            onToggled: (value) => root.choose("aodEnabled", value)
                        }
                    }

                    PopupCard {
                        icon: "info"
                        tone: "info"
                        title: root.t("studio.style.title.aod")

                        trailing: Rectangle {
                            width: 24
                            height: 16
                            radius: 8
                            color: "#000000"
                            border.width: 1
                            border.color: VitrailTokens.solid("foreground", 0.25)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            opacity: 0.78
                            wrapMode: Text.WordWrap
                            text: root.t("studio.aod.monochromeInfo")
                        }
                    }

                    PopupCard {
                        icon: "visibility_off"
                        active: root.aodPrivacy
                        title: root.t("bar.aod.privacy")
                        caption: root.t("bar.aod.privacy.help")

                        trailing: VitrailSwitch {
                            objectName: "studioAodPrivacy"
                            enabled: !root.busy
                            checked: root.aodPrivacy
                            onToggled: (value) => root.choose("aodPrivacy", value)
                        }
                    }

                    VitrailSlider {
                        objectName: "studioAodBrightness"
                        Layout.fillWidth: true
                        size: "sm"
                        enabled: !root.busy
                        label: root.t("bar.aod.brightness")
                        suffix: "%"
                        from: Math.round(VitrailTokens.ranges.aodBrightness.min * 100)
                        to: Math.round(VitrailTokens.ranges.aodBrightness.max * 100)
                        stepSize: Math.round(VitrailTokens.ranges.aodBrightness.step * 100)
                        value: Math.round(root.numPref("aodBrightness", VitrailTokens.ranges.aodBrightness.value) * 100)
                        onMoved: (value) => root.choose("aodBrightness", Math.round(value) / 100)
                    }

                    VitrailSelect {
                        objectName: "studioAodTimeout"
                        Layout.fillWidth: true
                        enabled: root.aodEnabled && !root.busy
                        label: root.t("bar.aod.timeout")
                        options: Lock.timerOptions(Lock.AOD_TIMEOUTS)
                        current: Lock.nearestPresetKey(
                                     root.numPref("aodTimeout", VitrailTokens.ranges.aodTimeout.value),
                                     Lock.AOD_TIMEOUTS)
                        onSelected: (key) => root.choose("aodTimeout", Number(key))
                    }
                }
            }
        }
    }

    // Global busy lock overlay
    Item {
        id: busyOverlay

        objectName: "studioStyleBusyOverlay"
        anchors.fill: parent
        z: 50
        visible: root.busy

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: Qt.alpha(VitrailTokens.color("surface"), 0.72)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
        }

        VitrailBusy {
            anchors.centerIn: parent
            running: root.busy
            contained: true
        }
    }
}
