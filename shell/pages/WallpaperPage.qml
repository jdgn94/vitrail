import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Effects
import Qt.labs.folderlistmodel
import "../../kit"
import "../../kit/base"
import "../../bar/effects.js" as Effects
import "../../bar/wallpapermonitors.js" as Wallpaper
import "../../kit/themes.js" as Themes
import "../../kit/wallpaper.js" as WallpaperTransition
import "../reorder.js" as Reorder

// Wallpaper category: the settings shared by every kind (effect, transition,
// rotation) on top, then one block per output for its own picture
// and effect, then the library with one folder per kind (images, videos). The
// selection holds one kind only: several of it take turns, in the order of the
// strip; picking another kind starts over.
//
// The library is Vitrail's own folder in ~/.config, apart from the user's
// pictures. This window cannot copy or delete files: it writes a request
// (wallpaperImport / wallpaperRemove = "<nonce>|path…") that
// `vitrail wallpaper sync` carries out.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string configDir: ""
    // Where apply-settings leaves the effect previews (the shell's cache).
    property string cacheDir: ""
    property string tab: ""
    property string targetMode: "dark"
    // The three dominant colours of each library picture, keyed by its path,
    // plus cached source_color hexes for instant live scheme previews.
    property var colors: ({})
    property var sources: ({})
    property bool loadingColors: false
    property bool loadingSources: false

    onTabChanged: {
        if (page.tab === "light")
            page.targetMode = "light"
        else if (page.tab === "dark")
            page.targetMode = "dark"
    }
    onTargetModeChanged: page.browse = page.activeKind || "image"
    onCacheDirChanged: if (page.ready) page.loadColorCache()

    function loadJsonAsync(relPath, flagName, assign) {
        if (page[flagName])
            return
        if (page.cacheDir === "") {
            assign(({}))
            return
        }
        page[flagName] = true
        var request = new XMLHttpRequest()
        request.open("GET", "file://" + page.cacheDir + "/" + relPath, true)
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            if (typeof page === "undefined" || !page)
                return
            page[flagName] = false
            try {
                var parsed = request.responseText ? JSON.parse(request.responseText) : ({})
                assign(parsed && typeof parsed === "object" ? parsed : ({}))
            } catch (error) {
                assign(({}))
            }
        }
        request.send()
    }

    function loadColorCache() {
        page.loadJsonAsync("previews/colors.json", "loadingColors", function (doc) { page.colors = doc })
        page.loadJsonAsync("previews/sources.json", "loadingSources", function (doc) { page.sources = doc })
    }

    function swatchesFor(path, isDark) {
        var dark = isDark === undefined ? true : Boolean(isDark)
        var modeKey = dark ? "dark" : "light"
        var scheme = (page.prefs && page.prefs.colorScheme) ? String(page.prefs.colorScheme) : "tonal"
        var contrast = (page.prefs && page.prefs.colorContrast !== undefined) ? Number(page.prefs.colorContrast) : 0
        var themeId = (page.prefs && page.prefs.colorTheme) ? String(page.prefs.colorTheme) : ""
        var sysColor = (page.prefs && page.prefs.systemColor) ? String(page.prefs.systemColor) : ""
        var customList = (page.prefs && page.prefs.customColorThemes) ? Themes.decodeCustom(page.prefs.customColorThemes) : []

        if (themeId !== "") {
            var preset = Themes.findPreset(themeId)
            if (preset)
                return preset[modeKey] || []
            var custom = Themes.findCustom(customList, themeId)
            if (custom)
                return Themes.previewForSeed(custom.seed, custom.scheme, dark)
        }

        var entry = page.colors[path]
        if (sysColor !== "") {
            var sysPrefix = scheme + ":" + contrast + ":" + sysColor + ":"
            if (entry && entry.key && String(entry.key).indexOf(sysPrefix) === 0 && entry[modeKey])
                return entry[modeKey]
            return Themes.previewForSeed(sysColor, scheme, dark)
        }

        var keyPrefix = scheme + ":" + contrast + "::"
        if (entry && entry.key && String(entry.key).indexOf(keyPrefix) === 0 && entry[modeKey])
            return entry[modeKey]

        var srcEntry = page.sources[path]
        if (!srcEntry && page.kindOf(path) === "video" && page.cacheDir !== "") {
            var stem = path.split("/").pop().replace(/\.[^.]+$/, "")
            srcEntry = page.sources[page.cacheDir + "/previews/videos/" + stem + "-palette.png"]
                       || page.sources[page.cacheDir + "/previews/videos/" + stem + ".jpg"]
        }
        if (srcEntry && srcEntry.color)
            return Themes.previewForSeed(srcEntry.color, scheme, dark)

        if (entry && entry[modeKey])
            return entry[modeKey]
        return []
    }
    // Hyprland's outputs as injected at launch; the per-monitor block below
    // only matters when there is more than one.
    property var monitors: ({ available: false, monitors: [] })

    readonly property var live: page.monitors && page.monitors.monitors ? page.monitors.monitors : []

    readonly property string library: page.prefs.wallpaperDir || page.configDir + "/wallpapers"
    readonly property var kinds: [
        { key: "image", folder: "images", icon: "image", filters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"] },
        { key: "video", folder: "videos", icon: "movie", filters: ["*.mp4", "*.webm", "*.mkv", "*.mov", "*.m4v", "*.avi"] }
    ]
    readonly property var browsed: page.kinds.find(function (kind) { return kind.key === page.browse }) || page.kinds[0]
    function parseList(raw, fallback) {
        var list = (raw || "").split("|").filter(function (path) { return path !== "" && !/\.svg$/i.test(path) })
        return list.length === 0 && fallback && !/\.svg$/i.test(fallback) ? [fallback] : list
    }

    readonly property bool splitActive: Boolean(page.prefs && page.prefs.wallpaperSplit === true)
    readonly property bool editingLight: page.splitActive && page.targetMode === "light"
    readonly property var darkSelection: page.parseList(
        page.prefs ? page.prefs.wallpaperSelection : "",
        page.prefs ? page.prefs.wallpaper : ""
    )
    readonly property var lightSelection: page.parseList(
        page.prefs ? page.prefs.wallpaperLightSelection : "",
        page.prefs ? page.prefs.wallpaperLight : ""
    )
    readonly property var selection: page.editingLight ? page.lightSelection : page.darkSelection
    readonly property string activeWallpaper: page.editingLight
        ? ((page.prefs && page.prefs.wallpaperLight) || "")
        : ((page.prefs && page.prefs.wallpaper) || "")
    readonly property var otherSelection: page.editingLight ? page.darkSelection : page.lightSelection
    // The kind on screen; an older single wallpaper still counts as one, and an
    // unknown kind (an old SVG type) reads as none.
    readonly property string activeKind: {
        var rawType = page.editingLight
            ? (page.prefs && page.prefs.wallpaperLightType)
            : (page.prefs && page.prefs.wallpaperType)
        var kind = rawType || page.kindOf(page.activeWallpaper)
        return page.kinds.some(function (entry) { return entry.key === kind }) ? kind : ""
    }
    property string browse: page.activeKind || "image"
    // Minutes between wallpapers; a value from an older slider stays listed.
    readonly property var intervals: [1, 5, 10, 15, 30, 60, 120, 360, 720, 1440]
    readonly property int intervalNow: Number(page.prefs.wallpaperInterval) || 30
    readonly property var intervalOptions: {
        var list = page.intervals.indexOf(page.intervalNow) >= 0
                   ? page.intervals : page.intervals.concat([page.intervalNow]).sort(function (a, b) { return a - b })
        return list.map(function (minutes) {
            return { key: String(minutes), label: page.duration(minutes) }
        })
    }

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    function duration(minutes) {
        return minutes % 60 === 0 ? page.t("wallpaper.interval.hour").replace("%1", minutes / 60)
                                  : page.t("wallpaper.interval.min").replace("%1", minutes)
    }

    function request(paths) {
        return [Date.now()].concat(paths).join("|")
    }

    // Leaves the selection first, so nothing points at the file once it goes.
    function remove(path) {
        var darkList = page.darkSelection.filter(function (item) { return item !== path })
        page.prefs.wallpaperSelection = darkList.join("|")
        if (page.prefs.wallpaper === path)
            page.prefs.wallpaper = darkList.length > 0 ? darkList[0] : ""
        if (darkList.length === 0)
            page.prefs.wallpaperType = ""

        if (page.prefs.wallpaperLightSelection !== undefined) {
            var lightList = page.lightSelection.filter(function (item) { return item !== path })
            page.prefs.wallpaperLightSelection = lightList.join("|")
            if (page.prefs.wallpaperLight === path)
                page.prefs.wallpaperLight = lightList.length > 0 ? lightList[0] : ""
            if (lightList.length === 0)
                page.prefs.wallpaperLightType = ""
        }

        page.prefs.wallpaperRemove = page.request([path])
    }

    function kindOf(path) {
        if (/\.(mp4|webm|mkv|mov|m4v|avi)$/i.test(path || ""))
            return "video"
        return path ? "image" : ""
    }

    // --- one output's own picture -------------------------------------------
    // The library files, images first: an effect only makes sense over a
    // picture, but a video may fill one output.
    property bool ready: false

    function syncPictures() {
        if (!page.ready)
            return
        pictures.clear()
        var models = [imageFiles, videoFiles]
        models.forEach(function (model) {
            for (var i = 0; i < model.count; i++)
                pictures.append({ path: model.get(i, "filePath") })
        })
    }

    function entryOf(name) {
        return Wallpaper.of(page.prefs.wallpaperMonitors || "", name)
    }

    // The picture this output shows: its own, or the global one.
    function pictureOf(name) {
        return page.entryOf(name).wallpaper || page.activeWallpaper || page.prefs.wallpaper || ""
    }

    function canEffect(name) {
        return Effects.isImage(page.pictureOf(name))
    }

    function pictureOptions(name) {
        var out = [{ key: "", label: page.t("wallpaper.monitors.global") }]
        var seen = {}
        var chosen = page.entryOf(name).wallpaper
        for (var i = 0; i < pictures.count; i++) {
            var path = pictures.get(i).path
            seen[path] = true
            out.push({ key: path, label: path.split("/").pop() })
        }
        if (chosen !== "" && !seen[chosen])
            out.push({ key: chosen, label: chosen.split("/").pop() })
        return out
    }

    // Bumped after a picture changes: the previews of the new one land a few
    // seconds later and a new URL is the only way to make QML reload them.
    property int previewRevision: 0

    // The effect previews are rendered from the picture the whole screen
    // shows; apply-settings publishes one per recipe under previews/global.
    // The picker builds its own `file://` URL, so this is a plain path.
    function previewArt(effect) {
        if (page.cacheDir === "")
            return ""
        return page.cacheDir + "/previews/global/" + effect + ".png?v=" + page.previewRevision
    }

    function effectOptions() {
        return Effects.NAMES.map(function (name) {
            return {
                key: name,
                label: page.t("wallpaper.effect." + name),
                icons: [page.previewArt(name)]
            }
        })
    }

    function setWallpaper(monitor, patch) {
        var text = Wallpaper.update(page.prefs.wallpaperMonitors || "", monitor.name, patch)
        if (text === null)
            return
        page.prefs.wallpaperMonitors = text
    }

    FolderListModel {
        id: imageFiles

        folder: "file://" + page.library + "/images"
        nameFilters: page.kinds[0].filters
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: page.syncPictures()
    }

    FolderListModel {
        id: videoFiles

        folder: "file://" + page.library + "/videos"
        nameFilters: page.kinds[1].filters
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: page.syncPictures()
    }

    ListModel {
        id: pictures
    }

    Component.onCompleted: {
        page.ready = true
        page.loadColorCache()
        page.syncPictures()
    }

    // A wallpaper's picture inside a rounded tile: the whole image fits (never
    // cropped), centred on the tile colour, and the corners really clip it.
    // A video shows its first frame; the play placeholder is only while that
    // frame is missing or loading.
    component Thumb: Item {
        id: thumb

        property string path: ""
        property bool thumbFallback: false
        readonly property string kind: page.kindOf(thumb.path)
        readonly property real corner: VitrailTokens.radius
        readonly property string stem: thumb.path.split("/").pop().replace(/\.[^.]+$/, "")
        readonly property string preview: {
            if (thumb.kind === "image") {
                if (page.cacheDir !== "" && !thumb.thumbFallback && thumb.stem !== "")
                    return "file://" + page.cacheDir + "/previews/images/" + thumb.stem + ".jpg"
                return thumb.path !== "" ? "file://" + thumb.path : ""
            }
            if (thumb.kind === "video" && page.cacheDir !== "")
                return "file://" + page.cacheDir + "/previews/videos/" + thumb.stem + ".jpg"
            return ""
        }

        onPathChanged: thumb.thumbFallback = false

        Item {
            id: art

            objectName: "thumbArt"
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                anchors.fill: parent
                color: page.palette.surfaceHigh
            }

            Image {
                id: previewImage

                anchors.fill: parent
                // A visible binding on a child of the hidden layer never
                // updates: fade the frame in instead.
                opacity: thumb.preview !== "" && status === Image.Ready ? 1 : 0
                source: thumb.preview
                sourceSize: Qt.size(320, 200)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                onStatusChanged: {
                    if (status === Image.Error && thumb.kind === "image" && !thumb.thumbFallback)
                        thumb.thumbFallback = true
                }
            }

            Column {
                anchors.centerIn: parent
                opacity: thumb.kind === "video" && previewImage.status !== Image.Ready ? 1 : 0
                spacing: 2

                VitrailIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "play_circle"
                    color: page.palette.foreground
                    pixelSize: 30
                }

                Text {
                    width: thumb.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    text: thumb.path.split("/").pop()
                    color: page.palette.muted
                    elide: Text.ElideMiddle
                    font.pixelSize: 10
                    font.family: VitrailTokens.fontFamily
                }
            }
        }

        MultiEffect {
            id: thumbEffect

            objectName: "thumbEffect"
            anchors.fill: parent
            visible: true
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
                radius: thumb.corner
                color: "black"
            }
        }
    }

    component SelectionStrip: Item {
        id: stripRoot

        property var items: []
        property bool darkMode: true
        property bool showSwatches: true
        signal reordered(var nextOrder)

        readonly property real thumbW: 112
        readonly property real thumbH: 70
        readonly property real gap: VitrailTokens.gap("sm")
        readonly property int columns: Math.max(1, Math.floor((stripRoot.width + stripRoot.gap) / (stripRoot.thumbW + stripRoot.gap)))
        readonly property int rows: Math.max(1, Math.ceil(stripRoot.items.length / stripRoot.columns))
        // The order shown while a chip is being dragged.
        property var dragOrder: null
        readonly property var shown: stripRoot.dragOrder || stripRoot.items

        // The pictures in the strip, by identity: a reorder moves
        // them, only a different selection builds new ones.
        function sync() {
            var have = []
            for (var i = 0; i < stripMembers.count; i++)
                have.push(stripMembers.get(i).path)
            if (have.slice().sort().join("|") === stripRoot.items.slice().sort().join("|"))
                return
            stripMembers.clear()
            stripRoot.items.forEach(function (path) { stripMembers.append({ path: path }) })
        }

        function commit() {
            if (stripRoot.dragOrder && stripRoot.dragOrder.join("|") !== stripRoot.items.join("|"))
                stripRoot.reordered(stripRoot.dragOrder)
            stripRoot.dragOrder = null
        }

        implicitHeight: stripRoot.items.length > 0
            ? stripRoot.rows * (stripRoot.thumbH + stripRoot.gap) - stripRoot.gap
            : 0
        onItemsChanged: stripRoot.sync()
        Component.onCompleted: stripRoot.sync()

        ListModel {
            id: stripMembers
        }

        Repeater {
            model: stripMembers

            delegate: Item {
                id: chip

                required property string path

                readonly property int slot: stripRoot.shown.indexOf(chip.path)
                readonly property real slotX: (chip.slot % stripRoot.columns) * (stripRoot.thumbW + stripRoot.gap)
                readonly property real slotY: Math.floor(chip.slot / stripRoot.columns) * (stripRoot.thumbH + stripRoot.gap)
                readonly property var swatches: stripRoot.showSwatches
                    ? page.swatchesFor(chip.path, stripRoot.darkMode)
                    : []

                objectName: "chip"
                width: stripRoot.thumbW
                height: stripRoot.thumbH
                z: grab.active ? 1 : 0
                scale: grab.active ? 1.06 : 1

                Binding on x { when: !grab.active; value: chip.slotX }
                Binding on y { when: !grab.active; value: chip.slotY }

                Behavior on x { enabled: !grab.active; NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }
                Behavior on y { enabled: !grab.active; NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("fast") } }

                Thumb {
                    anchors.fill: parent
                    path: chip.path
                }

                Rectangle {
                    anchors.fill: parent
                    radius: VitrailTokens.radius * 0.75
                    color: "transparent"
                    border.width: grab.active ? 2 : 0
                    border.color: page.palette.primary
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: VitrailTokens.gap("xs")
                    width: 22
                    height: 22
                    radius: 11
                    color: page.palette.primary

                    Text {
                        anchors.centerIn: parent
                        text: String(chip.slot + 1)
                        color: page.palette.accentForeground
                        font.family: VitrailTokens.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: VitrailTokens.gap("xs")
                    visible: stripRoot.showSwatches && chip.swatches.length > 0
                    implicitWidth: chipSwatchRow.implicitWidth + 8
                    implicitHeight: 16
                    radius: 8
                    color: page.palette.surfaceHigh
                    border.width: 1
                    border.color: page.palette.outline

                    Row {
                        id: chipSwatchRow

                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: 3

                            Rectangle {
                                width: 10
                                height: 10
                                radius: 5
                                color: chip.swatches[index] || page.palette.surfaceHigh
                                border.width: 1
                                border.color: page.palette.muted
                            }
                        }
                    }
                }

                HoverHandler {
                    cursorShape: grab.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                }

                DragHandler {
                    id: grab

                    xAxis.minimum: 0
                    xAxis.maximum: Math.max(0, stripRoot.width - stripRoot.thumbW)
                    yAxis.minimum: 0
                    yAxis.maximum: Math.max(0, stripRoot.height - stripRoot.thumbH)
                    onActiveChanged: if (!grab.active) stripRoot.commit()
                    onTranslationChanged: {
                        if (!grab.active)
                            return
                        var column = Math.floor((chip.x + stripRoot.thumbW / 2) / (stripRoot.thumbW + stripRoot.gap))
                        var row = Math.floor((chip.y + stripRoot.thumbH / 2) / (stripRoot.thumbH + stripRoot.gap))
                        var target = Math.max(0, Math.min(stripRoot.items.length - 1, row * stripRoot.columns + column))
                        stripRoot.dragOrder = Reorder.move(stripRoot.items, stripRoot.items.indexOf(chip.path), target)
                    }
                }
            }
        }
    }

    // Same kind: add or remove it (one always stays). Another kind: it
    // becomes the whole selection.
    function choose(path, kind) {
        var list = page.selection.slice()
        if (page.activeKind !== kind) {
            list = [path]
        } else {
            var at = list.indexOf(path)
            if (at >= 0 && list.length === 1)
                return
            if (at >= 0)
                list.splice(at, 1)
            else
                list.push(path)
        }
        if (page.editingLight) {
            page.prefs.wallpaperLightType = kind
            page.prefs.wallpaperLightSelection = list.join("|")
            if (list.indexOf(path) >= 0)
                page.prefs.wallpaperLight = path
            else if (page.prefs.wallpaperLight === path)
                page.prefs.wallpaperLight = list[0]
        } else {
            page.prefs.wallpaperType = kind
            page.prefs.wallpaperSelection = list.join("|")
            if (list.indexOf(path) >= 0)
                page.prefs.wallpaper = path
            else if (page.prefs.wallpaper === path)
                page.prefs.wallpaper = list[0]
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: column.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: column

                width: parent.width
                spacing: VitrailTokens.gap("xl")

                Section {
                    Layout.fillWidth: true
                    icon: "tune"
                    title: page.t("wallpaper.settings")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "auto_awesome"
                        label: page.t("wallpaper.effect")
                        description: page.canEffect("") ? page.t("wallpaper.effect.help")
                                                         : page.t("wallpaper.effect.imageOnly")
                        enabled: page.canEffect("")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailPicker {
                            objectName: "effectPicker"
                            Layout.preferredWidth: 220
                            label: page.t("wallpaper.effect")
                            triggerPreview: false
                            cellArtWidth: 112
                            cellArtHeight: 64
                            cellWidth: 132
                            cellHeight: 108
                            current: Effects.of(page.prefs.wallpaperEffect)
                            options: page.effectOptions()
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            panel: page.palette.surfaceHigh
                            onSelected: function (key) { page.prefs.wallpaperEffect = key }
                        }
                    }

                    // Only the drawn styles have a detail to choose: how big
                    // the dots are, how many characters span the picture.
                    VitrailSettingRow {
                        objectName: "effectDetailRow"
                        visible: Effects.detailed(page.prefs.wallpaperEffect)
                        icon: "grid_view"
                        label: page.t("wallpaper.effectDetail")
                        description: page.t("wallpaper.effectDetail.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: ["fine", "normal", "bold"].map(function (key) {
                                return { key: key, label: page.t("wallpaper.effectDetail." + key) }
                            })
                            current: Effects.detail(page.prefs.wallpaperEffectDetail)
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.wallpaperEffectDetail = key
                        }
                    }

                    VitrailSettingRow {
                        objectName: "pauseFullscreenRow"
                        icon: "fullscreen"
                        label: page.t("wallpaper.pauseFullscreen")
                        description: page.t("wallpaper.pauseFullscreen.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            objectName: "pauseFullscreenSwitch"
                            checked: page.prefs.wallpaperPauseFullscreen
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) {
                                page.prefs.wallpaperPauseFullscreen = value
                            }
                        }
                    }

                    VitrailSettingRow {
                        objectName: "wallpaperSplitRow"
                        icon: "contrast"
                        label: page.t("wallpaper.split")
                        description: page.t("wallpaper.split.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            objectName: "wallpaperSplitSwitch"
                            checked: page.splitActive
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) {
                                page.prefs.wallpaperSplit = value
                                if (!value)
                                    page.targetMode = "dark"
                            }
                        }
                    }

                    VitrailSettingRow {
                        icon: "auto_awesome"
                        label: page.t("wallpaper.transition")
                        description: page.t("wallpaper.transition.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        RowLayout {
                            spacing: VitrailTokens.gap("xs")

                            VitrailSelect {
                                Layout.preferredWidth: 200
                                current: page.prefs.wallpaperTransition || "random"
                                options: WallpaperTransition.MODES.map(function (name) {
                                    return { key: name, label: page.t("wallpaper.transition." + name) }
                                })
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                panel: page.palette.surfaceHigh
                                onSelected: page.prefs.wallpaperTransition = key
                            }

                            VitrailButton {
                                objectName: "testTransitionButton"
                                variant: "tonal"
                                tone: "primary"
                                size: "md"
                                icon: "play_arrow"
                                text: page.t("wallpaper.transition.test")
                                enabled: (page.prefs.wallpaperTransition || "random") !== "none"
                                onClicked: transitionPreviewPopup.play()
                            }
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("wallpaper.transition.time")
                        suffix: " ms"
                        from: VitrailTokens.ranges.transition.min
                        to: VitrailTokens.ranges.transition.max
                        stepSize: VitrailTokens.ranges.transition.step
                        snap: true
                        value: Number(page.prefs.wallpaperTransitionTime)
                               || VitrailTokens.ranges.transition.value
                        enabled: (page.prefs.wallpaperTransition || "random") !== "none"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.wallpaperTransitionTime = value
                    }

                    VitrailSettingRow {
                        icon: "shuffle"
                        label: page.t("wallpaper.order")
                        description: page.t("wallpaper.order.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: [
                                { key: "sequential", icon: "format_list_numbered", label: page.t("wallpaper.order.sequential") },
                                { key: "random", icon: "shuffle", label: page.t("wallpaper.order.random") }
                            ]
                            current: page.prefs.wallpaperOrder
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.wallpaperOrder = key
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("wallpaper.interval")
                        options: page.intervalOptions
                        current: String(page.intervalNow)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: page.prefs.wallpaperInterval = Number(key)
                    }

                    // The turn of each selected wallpaper: drag to reorder.
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !page.splitActive && page.selection.length > 1
                        spacing: VitrailTokens.gap("sm")

                        VitrailSettingRow {
                            icon: "swap_horiz"
                            label: page.t("wallpaper.sequence")
                            description: page.prefs.wallpaperOrder === "random"
                                         ? page.t("wallpaper.sequence.random") : page.t("wallpaper.sequence.help")
                            foreground: page.palette.foreground
                            muted: page.palette.muted
                        }

                        SelectionStrip {
                            id: strip

                            objectName: "strip"
                            Layout.fillWidth: true
                            items: page.selection
                            darkMode: page.palette.dark
                            onReordered: function (order) { page.prefs.wallpaperSelection = order.join("|") }
                        }
                    }

                }

                Section {
                    objectName: "darkSelectedSection"
                    Layout.fillWidth: true
                    visible: page.splitActive
                    icon: "dark_mode"
                    title: page.t("wallpaper.selected.dark")
                    badge: String(page.darkSelection.length)
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        color: page.palette.muted
                        wrapMode: Text.WordWrap
                        visible: page.darkSelection.length === 0 || page.darkSelection.length > 1
                        text: page.darkSelection.length === 0
                            ? page.t("wallpaper.selected.empty")
                            : (page.prefs.wallpaperOrder === "random"
                                ? page.t("wallpaper.sequence.random")
                                : page.t("wallpaper.sequence.help"))
                    }

                    SelectionStrip {
                        objectName: "darkStrip"
                        Layout.fillWidth: true
                        visible: page.darkSelection.length > 0
                        items: page.darkSelection
                        darkMode: true
                        onReordered: function (order) { page.prefs.wallpaperSelection = order.join("|") }
                    }
                }

                Section {
                    objectName: "lightSelectedSection"
                    Layout.fillWidth: true
                    visible: page.splitActive
                    icon: "light_mode"
                    title: page.t("wallpaper.selected.light")
                    badge: String(page.lightSelection.length)
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        color: page.palette.muted
                        wrapMode: Text.WordWrap
                        visible: page.lightSelection.length === 0 || page.lightSelection.length > 1
                        text: page.lightSelection.length === 0
                            ? page.t("wallpaper.split.lightEmpty")
                            : (page.prefs.wallpaperOrder === "random"
                                ? page.t("wallpaper.sequence.random")
                                : page.t("wallpaper.sequence.help"))
                    }

                    SelectionStrip {
                        objectName: "lightStrip"
                        Layout.fillWidth: true
                        visible: page.lightSelection.length > 0
                        items: page.lightSelection
                        darkMode: false
                        onReordered: function (order) { page.prefs.wallpaperLightSelection = order.join("|") }
                    }
                }

                // One block per output, where a picture belongs: its own
                // picture and effect, with the global choice as the default.
                Repeater {
                    model: page.live

                    delegate: Section {
                        required property var modelData

                        Layout.fillWidth: true
                        visible: page.live.length > 1
                        icon: "monitor"
                        title: modelData.name
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailSettingRow {
                            icon: "wallpaper"
                            label: page.t("wallpaper.monitors.wallpaper")
                            description: page.t("wallpaper.monitors.wallpaper.help")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSelect {
                                Layout.preferredWidth: VitrailTokens.size("display") * 10
                                current: page.entryOf(modelData.name).wallpaper
                                options: page.pictureOptions(modelData.name)
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                panel: page.palette.surfaceHigh
                                onSelected: function (key) {
                                    page.setWallpaper(modelData, { wallpaper: key })
                                }
                            }
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    icon: "photo_library"
                    title: page.t("wallpaper.library")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        visible: page.splitActive
                        icon: page.editingLight ? "light_mode" : "dark_mode"
                        label: page.t("wallpaper.split.target")
                        description: page.editingLight && page.lightSelection.length === 0
                                     ? page.t("wallpaper.split.lightEmpty") : ""
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            objectName: "wallpaperTargetSegmented"
                            options: [
                                { key: "dark", icon: "dark_mode", label: page.t("theme.dark") },
                                { key: "light", icon: "light_mode", label: page.t("theme.light") }
                            ]
                            current: page.targetMode
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: function (key) { page.targetMode = key }
                        }
                    }

                    VitrailTabs {
                        Layout.fillWidth: true
                        tabs: page.kinds.map(function (kind) {
                            return { key: kind.key, icon: kind.icon, label: page.t("wallpaper.kind." + kind.key) }
                        })
                        current: page.browse
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: page.browse = key
                    }

                    VitrailSettingRow {
                        icon: "folder"
                        label: page.t("wallpaper.kindHelp." + page.browse)
                        description: page.library + "/" + page.browsed.folder
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailButton {
                            variant: "tonal"
                            icon: "add_photo_alternate"
                            text: page.t("wallpaper.add")
                            onClicked: picker.open()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: files.count === 0
                        text: page.t("wallpaper.empty")
                        color: page.palette.muted
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        font.family: VitrailTokens.fontFamily
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: FolderListModel {
                                id: files

                                folder: "file://" + page.library + "/" + page.browsed.folder
                                nameFilters: page.browsed.filters
                                showDirs: false
                                sortField: FolderListModel.Name
                            }

                            delegate: Item {
                                id: tile

                                required property string filePath
                                required property string fileName

                                readonly property int darkOrder: page.darkSelection.indexOf(tile.filePath)
                                readonly property int lightOrder: page.lightSelection.indexOf(tile.filePath)
                                readonly property bool darkOnScreen: (page.prefs.wallpaper || "") === tile.filePath
                                readonly property bool lightOnScreen: (page.prefs.wallpaperLight || "") === tile.filePath
                                readonly property int order: page.activeKind === page.browse
                                                             ? page.selection.indexOf(tile.filePath) : -1
                                readonly property bool chosen: tile.order >= 0
                                readonly property bool onScreen: page.activeWallpaper === tile.filePath
                                readonly property bool otherChosen: page.splitActive
                                                                  && page.otherSelection.indexOf(tile.filePath) >= 0
                                readonly property bool tileThemeDark: page.splitActive ? !page.editingLight : page.palette.dark
                                readonly property var swatches: page.swatchesFor(tile.filePath, tile.tileThemeDark)
                                readonly property real pad: VitrailTokens.gap("xs")
                                // First click arms the delete button, the second deletes.
                                property bool confirming: false

                                width: 168
                                height: 130

                                // Every tile is a card; the selected one takes a
                                // soft primary wash and the order badge.
                                Rectangle {
                                    anchors.fill: parent
                                    radius: VitrailTokens.radius
                                    color: tile.chosen
                                           ? Qt.rgba(page.palette.primary.r, page.palette.primary.g,
                                                     page.palette.primary.b, 0.14)
                                           : hover.hovered
                                             ? Qt.rgba(page.palette.primary.r, page.palette.primary.g,
                                                       page.palette.primary.b, 0.07)
                                             : page.palette.surfaceHigh
                                    border.width: 1
                                    border.color: tile.chosen
                                                  ? Qt.rgba(page.palette.primary.r, page.palette.primary.g,
                                                             page.palette.primary.b, 0.5)
                                                  : tile.otherChosen
                                                    ? Qt.rgba(page.palette.primary.r, page.palette.primary.g,
                                                              page.palette.primary.b, 0.28)
                                                    : page.palette.outline
                                }

                                Thumb {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: tile.pad
                                    height: 100
                                    path: tile.filePath
                                }

                                // The picture's three dominant colours, under it.
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: tile.pad
                                    spacing: 6

                                    Repeater {
                                        model: 3

                                        Rectangle {
                                            width: 16
                                            height: 16
                                            radius: 8
                                            color: tile.swatches[index] || page.palette.surfaceHigh
                                            border.width: 1
                                            border.color: page.palette.muted
                                        }
                                    }
                                }

                                // Rotation order; the one on screen shows a filled check.
                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: VitrailTokens.gap("xs")
                                    visible: !page.splitActive && tile.chosen
                                    width: 24
                                    height: 24
                                    radius: 12
                                    color: page.palette.primary

                                    Text {
                                        anchors.centerIn: parent
                                        text: tile.onScreen ? "check" : String(tile.order + 1)
                                        color: page.palette.accentForeground
                                        font.family: tile.onScreen ? VitrailTokens.iconFamily : VitrailTokens.fontFamily
                                        font.pixelSize: tile.onScreen ? 16 : 12
                                        font.weight: Font.DemiBold
                                    }
                                }

                                // Per-theme selection pills when split dark/light wallpapers are active.
                                Row {
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: VitrailTokens.gap("xs")
                                    visible: page.splitActive && (tile.darkOrder >= 0 || tile.lightOrder >= 0)
                                    spacing: 4

                                    Rectangle {
                                        objectName: "tileDarkBadge"
                                        visible: tile.darkOrder >= 0
                                        implicitWidth: darkBadgeRow.implicitWidth + 10
                                        height: 22
                                        radius: 11
                                        color: !page.editingLight
                                            ? page.palette.primary
                                            : VitrailTokens.solid("primary", 0.22, page.palette.surfaceHigh)
                                        border.width: page.editingLight ? 1 : 0
                                        border.color: page.palette.primary

                                        Row {
                                            id: darkBadgeRow

                                            anchors.centerIn: parent
                                            spacing: 3

                                            VitrailIcon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                icon: "dark_mode"
                                                pixelSize: 12
                                                color: !page.editingLight ? page.palette.accentForeground : page.palette.primary
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: tile.darkOnScreen ? "✓" : String(tile.darkOrder + 1)
                                                color: !page.editingLight ? page.palette.accentForeground : page.palette.primary
                                                font.family: VitrailTokens.fontFamily
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }

                                    Rectangle {
                                        objectName: "tileLightBadge"
                                        visible: tile.lightOrder >= 0
                                        implicitWidth: lightBadgeRow.implicitWidth + 10
                                        height: 22
                                        radius: 11
                                        color: page.editingLight
                                            ? page.palette.primary
                                            : VitrailTokens.solid("primary", 0.22, page.palette.surfaceHigh)
                                        border.width: !page.editingLight ? 1 : 0
                                        border.color: page.palette.primary

                                        Row {
                                            id: lightBadgeRow

                                            anchors.centerIn: parent
                                            spacing: 3

                                            VitrailIcon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                icon: "light_mode"
                                                pixelSize: 12
                                                color: page.editingLight ? page.palette.accentForeground : page.palette.primary
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: tile.lightOnScreen ? "✓" : String(tile.lightOrder + 1)
                                                color: page.editingLight ? page.palette.accentForeground : page.palette.primary
                                                font.family: VitrailTokens.fontFamily
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }
                                }

                                HoverHandler {
                                    id: hover

                                    onHoveredChanged: if (!hovered) tile.confirming = false
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: page.choose(tile.filePath, page.browse)
                                }

                                VitrailButton {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.margins: VitrailTokens.gap("xs")
                                    visible: hover.hovered || tile.confirming
                                    size: "sm"
                                    variant: tile.confirming ? "flat" : "tonal"
                                    tone: "error"
                                    icon: tile.confirming ? "delete_forever" : "delete"
                                    text: tile.confirming ? page.t("wallpaper.delete") : ""
                                    onClicked: {
                                        if (tile.confirming)
                                            page.remove(tile.filePath)
                                        tile.confirming = !tile.confirming
                                    }
                                }
                            }
                        }
                    }
                }

            }
        }
    }

    FileDialog {
        id: picker

        title: page.t("wallpaper.add")
        fileMode: FileDialog.OpenFiles
        nameFilters: [page.t("wallpaper.kind." + page.browse) + " (" + page.browsed.filters.join(" ") + ")"]
        onAccepted: page.prefs.wallpaperImport = page.request(picker.selectedFiles.map(function (url) {
            return decodeURIComponent(String(url).replace(/^file:\/\//, ""))
        }))
    }

    // The previews of a new picture land a few seconds after the preference
    // (apply-settings runs magick): a new revision is the only way to make QML
    // reload a picture it already showed.
    Timer {
        id: previewTimer

        interval: 4000
        repeat: true

        property int ticks: 0

        onTriggered: {
            page.previewRevision++
            previewTimer.ticks++
            if (previewTimer.ticks >= 3)
                previewTimer.stop()
        }
    }

    Timer {
        id: colorReloadTimer

        interval: 500
        onTriggered: page.loadColorCache()
    }

    Connections {
        target: page.palette
        ignoreUnknownSignals: true

        function onDataChanged() {
            colorReloadTimer.restart()
        }
    }

    Connections {
        target: page.prefs
        ignoreUnknownSignals: true

        function onWallpaperChanged() {
            previewTimer.ticks = 0
            previewTimer.restart()
        }

        function onWallpaperLightChanged() {
            previewTimer.ticks = 0
            previewTimer.restart()
        }

        function onWallpaperMonitorsChanged() {
            previewTimer.ticks = 0
            previewTimer.restart()
        }

        function onColorSchemeChanged() {
            colorReloadTimer.restart()
        }

        function onColorThemeChanged() {
            colorReloadTimer.restart()
        }

        function onSystemColorChanged() {
            colorReloadTimer.restart()
        }

        function onColorContrastChanged() {
            colorReloadTimer.restart()
        }

        function onWallpaperImportChanged() {
            colorReloadTimer.restart()
        }
    }

    Popup {
        id: transitionPreviewPopup

        objectName: "transitionPreviewPopup"

        property string playingKind: "ink"
        property int playingDuration: 1600
        property real progress: 0
        property real seed: 0.37
        property real originX: 0.45
        property real originY: 0.45
        property int playCount: 0
        property bool flipped: false

        function previewUrlFor(path) {
            if (!path)
                return ""
            var kind = page.kindOf(path)
            if (kind === "image")
                return "file://" + path
            if (kind === "video" && page.cacheDir !== "") {
                var frame = WallpaperTransition.videoFirstFrame(path, page.cacheDir)
                            || WallpaperTransition.videoPreviewFrame(path, page.cacheDir)
                return frame !== "" ? "file://" + frame : ""
            }
            return ""
        }

        function previewPathAt(offset) {
            var urls = []
            var seen = {}
            var current = page.prefs && page.prefs.wallpaper ? previewUrlFor(page.prefs.wallpaper) : ""
            if (current !== "") {
                seen[current] = true
                urls.push(current)
            }
            for (var i = 0; i < pictures.count; i++) {
                var candidate = previewUrlFor(pictures.get(i).path)
                if (candidate !== "" && !seen[candidate]) {
                    seen[candidate] = true
                    urls.push(candidate)
                }
            }
            if (urls.length < 2)
                return ""
            return urls[offset % urls.length]
        }

        function play() {
            var pref = (page.prefs && page.prefs.wallpaperTransition) || "random"
            var time = Number(page.prefs && page.prefs.wallpaperTransitionTime)
                       || VitrailTokens.ranges.transition.value
            var spec = WallpaperTransition.spec(
                "preview-" + (transitionPreviewPopup.playCount + 1) + ".png",
                pref,
                time
            )
            if (spec.kind === "none")
                return
            previewAnim.stop()
            transitionPreviewPopup.playingKind = spec.kind
            transitionPreviewPopup.playingDuration = spec.duration
            transitionPreviewPopup.seed = spec.seed
            transitionPreviewPopup.originX = spec.originX
            transitionPreviewPopup.originY = spec.originY
            transitionPreviewPopup.flipped = !transitionPreviewPopup.flipped
            transitionPreviewPopup.playCount += 1
            transitionPreviewPopup.progress = 0
            if (!transitionPreviewPopup.opened)
                transitionPreviewPopup.open()
            previewAnim.restart()
        }

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        dim: false
        padding: VitrailTokens.gap("lg")
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: previewAnim.stop()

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

        NumberAnimation {
            id: previewAnim

            target: transitionPreviewPopup
            property: "progress"
            from: 0
            to: 1
            duration: transitionPreviewPopup.playingDuration
            easing.type: Easing.InOutCubic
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
                        icon: "auto_awesome"
                        pixelSize: VitrailTokens.size("subtitle")
                        color: page.palette.primary
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "subtitle"
                    font.weight: Font.DemiBold
                    color: page.palette.foreground
                    text: page.t("wallpaper.transition.preview")
                }

                VitrailButton {
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "close"
                    onClicked: transitionPreviewPopup.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: page.palette.outline
            }

            Item {
                id: previewStage

                Layout.preferredWidth: 480
                Layout.preferredHeight: 270

                // Scene A: warm sunset gradient + optional library wallpaper 0.
                Item {
                    id: previewSceneA

                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#2d1e4f" }
                            GradientStop { position: 0.48; color: "#a4385c" }
                            GradientStop { position: 0.82; color: "#f28b50" }
                            GradientStop { position: 1.0; color: "#ffd27d" }
                        }
                    }

                    Rectangle {
                        width: 96
                        height: 96
                        radius: 48
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: -70
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 24
                        color: "#ffe39f"
                        opacity: 0.9
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 76
                        color: "#1b142b"
                    }

                    Image {
                        anchors.fill: parent
                        source: transitionPreviewPopup.previewPathAt(0)
                        sourceSize: Qt.size(previewStage.width * 2, previewStage.height * 2)
                        fillMode: Image.PreserveAspectCrop
                        opacity: status === Image.Ready ? 1 : 0
                        asynchronous: true
                    }
                }

                // Scene B: cool aurora gradient + optional library wallpaper 1.
                Item {
                    id: previewSceneB

                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#0c1428" }
                            GradientStop { position: 0.45; color: "#123b52" }
                            GradientStop { position: 0.78; color: "#1d7a72" }
                            GradientStop { position: 1.0; color: "#68d8b0" }
                        }
                    }

                    Rectangle {
                        width: 140
                        height: 140
                        radius: 70
                        anchors.right: parent.right
                        anchors.rightMargin: 64
                        anchors.top: parent.top
                        anchors.topMargin: 32
                        color: "#a4f0ff"
                        opacity: 0.28
                    }

                    Rectangle {
                        width: 68
                        height: 68
                        radius: 34
                        anchors.right: parent.right
                        anchors.rightMargin: 100
                        anchors.top: parent.top
                        anchors.topMargin: 68
                        color: "#dff8ff"
                        opacity: 0.92
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 76
                        color: "#0b1320"
                    }

                    Image {
                        anchors.fill: parent
                        source: transitionPreviewPopup.previewPathAt(1)
                        sourceSize: Qt.size(previewStage.width * 2, previewStage.height * 2)
                        fillMode: Image.PreserveAspectCrop
                        opacity: status === Image.Ready ? 1 : 0
                        asynchronous: true
                    }
                }

                ShaderEffectSource {
                    id: previewTexA

                    sourceItem: previewSceneA
                    hideSource: true
                    live: transitionPreviewPopup.visible
                    width: previewStage.width
                    height: previewStage.height
                }

                ShaderEffectSource {
                    id: previewTexB

                    sourceItem: previewSceneB
                    hideSource: true
                    live: transitionPreviewPopup.visible
                    width: previewStage.width
                    height: previewStage.height
                }

                ShaderEffect {
                    id: previewShader

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    property var previous: transitionPreviewPopup.flipped ? previewTexB : previewTexA
                    property var incoming: transitionPreviewPopup.flipped ? previewTexA : previewTexB
                    property real progress: transitionPreviewPopup.progress
                    property real mode: WallpaperTransition.modeIndex(transitionPreviewPopup.playingKind)
                    property vector2d origin: Qt.vector2d(transitionPreviewPopup.originX, transitionPreviewPopup.originY)
                    property real seed: transitionPreviewPopup.seed
                    property vector2d texel: Qt.vector2d(1.0 / Math.max(1, width), 1.0 / Math.max(1, height))
                    fragmentShader: "../../kit/shaders/wallpaper-transition.frag.qsb"
                }

                Item {
                    id: previewMask

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        anchors.fill: parent
                        radius: VitrailTokens.radius
                        color: "black"
                    }
                }

                MultiEffect {
                    anchors.fill: parent
                    source: previewShader
                    maskEnabled: true
                    maskSource: previewMask
                }

                Rectangle {
                    anchors.fill: parent
                    radius: VitrailTokens.radius
                    color: "transparent"
                    border.width: 1
                    border.color: page.palette.outline
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    implicitWidth: kindLabel.implicitWidth + 2 * VitrailTokens.gap("md")
                    implicitHeight: kindLabel.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: height / 2
                    color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b,
                                   VitrailTokens.card.pillFillAlpha)

                    VitrailText {
                        id: kindLabel

                        anchors.centerIn: parent
                        variant: "label"
                        font.weight: Font.DemiBold
                        color: page.palette.primary
                        text: page.t("wallpaper.transition." + transitionPreviewPopup.playingKind)
                    }
                }

                VitrailText {
                    variant: "label"
                    color: page.palette.muted
                    text: transitionPreviewPopup.playingDuration + " ms"
                }

                Item { Layout.fillWidth: true }

                VitrailButton {
                    objectName: "replayTransitionButton"
                    variant: "tonal"
                    tone: "primary"
                    size: "sm"
                    icon: "refresh"
                    text: page.t("wallpaper.transition.replay")
                    onClicked: transitionPreviewPopup.play()
                }
            }
        }
    }
}
