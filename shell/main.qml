import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../kit/args.js" as Args
import "../kit/wallpaper.js" as WallpaperTransition
import "search.js" as Search
import "palette.js" as Palette
import "pages"

// Vitrail settings window: category rail on the left, category screens on the
// right, each with its own subcategory tabs.
Window {
    id: app

    width: 1040
    height: 680
    minimumWidth: 760
    minimumHeight: 540
    visible: true
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint
    title: app.t("app.title")

    // The folder with one preference file per area (see Prefs.qml).
    readonly property string configDir: Args.value("--config", ".")
    // The bar's small state folder: the Monitors page leaves the output it is
    // configuring at <cache>/system/monitor-edit.ini.
    readonly property string cacheDir: Args.value("--cache", "")
    // The translations, in a file the launcher writes: every language in one
    // argument passes the kernel's 128 KiB limit as the strings grow.
    // `--i18n` still serves a caller with a small bundle.
    readonly property var i18n: Args.jsonFile("--i18n-file", "--i18n",
                                              ({ languages: [], strings: {} }))
    readonly property var languages: app.i18n.languages || []
    readonly property var strings: (app.i18n.strings || {})[prefs.language] || ({})
    // The palette both modes use, watched in `--palette-file`: a scheme or
    // contrast change rewrites it and the window recolours without a restart.
    // `--palette` stays the fallback for a caller with a small bundle.
    property var palettes: Args.jsonFile("--palette-file", "--palette", ({}))
    readonly property string paletteFile: Args.value("--palette-file", "")
    property bool readingPalette: false
    // The palette waits for the wallpaper's change animation (see
    // kit/wallpaper.js), exactly like the bar.
    property double paletteHoldUntil: 0
    property string palettePending: ""
    property bool paletteSeen: false
    readonly property string paletteWallpaper: !app.dark && prefs.wallpaperSplit && prefs.wallpaperLight
                                               ? prefs.wallpaperLight : prefs.wallpaper
    readonly property string paletteEffect: prefs.wallpaperEffect
    onPaletteWallpaperChanged: app.armPaletteHold()
    onPaletteEffectChanged: app.armEffectHold()
    readonly property var plugins: Args.json("--plugins", ([]))
    // Read once at startup (the window cannot run commands): every time zone,
    // the system's zone, and whether it syncs its clock over the network.
    readonly property var zones: Args.json("--zones", ([]))
    readonly property string systemZone: Args.value("--timezone", "")
    readonly property bool systemNtp: Args.value("--ntp", "yes") === "yes"
    // The Connection page: Ethernet, Wi-Fi, VPN and Bluetooth as they were at launch.
    readonly property var network: Args.json("--network", ({}))
    // The Monitors page: Hyprland's outputs as they were at launch.
    readonly property var monitors: Args.json("--monitors", ({ available: false, monitors: [] }))
    // The Fonts page: the families, icon packs and cursors found at launch,
    // with the preview file of each pack and cursor. A file: the previews
    // make the document larger than one comfortable argument.
    readonly property var fonts: Args.jsonFile("--fonts-file", "--fonts",
                                               ({ fonts: [], monospace: [], iconThemes: [],
                                                  cursorThemes: [], iconPreviews: {},
                                                  cursorPreviews: {} }))
    // $XDG_RUNTIME_DIR: a private folder where a password may be left for the helper.
    readonly property string runtimeDir: Args.value("--runtime", "")
    // The VPN's private folder (~/.config/vitrail-vpn): its document lives there.
    readonly property string vpnDir: Args.value("--vpn", app.configDir + "/../vitrail-vpn")
    readonly property bool daytime: {
        var hour = new Date().getHours()
        return hour >= 7 && hour < 19
    }
    // The column fraction is derived from the screen: N columns fill its width.
    readonly property int screenWidth: app.screen ? app.screen.width : 1920
    readonly property real columnWidth: prefs.visibleColumns > 0
                                        ? 1.0 / prefs.visibleColumns
                                        : 0.5
    readonly property bool dark: prefs.appearance === "dark"
                                  || (prefs.appearance === "auto" && !app.daytime)
    // A font the machine no longer has (a copied config) is shown on the
    // Fonts page but never handed to the tokens: the shell keeps its own.
    readonly property bool fontSystemInstalled: (app.fonts.fonts || []).indexOf(prefs.fontSystem) >= 0

    // What the pages bind to. A page declares properties named `prefs`,
    // `palette` and `draft`, so `prefs: prefs` would read the page's own.
    readonly property var store: prefs
    readonly property var theme: palette
    readonly property var pending: draft

    property string category: Args.value("--category", "appearance")
    property bool sidebarCollapsed: false
    // The search box: its text, the entries it reaches and the one the arrows
    // have highlighted. A jump leaves its target tab here until the sidebar
    // takes the user elsewhere.
    property string searchText: ""
    readonly property var searchResults: app.searchText.trim() === ""
                                          ? [] : Search.matches(app.searchText)
    property int searchChoice: -1
    property string jumpTab: ""

    Prefs {
        id: prefs

        directory: app.configDir
    }

    // Settings that are not applied live: edited here, written on Save.
    QtObject {
        id: draft

        property string language: prefs.language
    }

    VitrailPalette {
        id: palette
        dark: app.dark
        data: app.paletteData
    }

    readonly property var paletteData: (app.dark ? app.palettes.dark : app.palettes.light) || ({})

    // Grouped from what the user sees most to how the system behaves.
    readonly property var categories: [
        { key: "appearance", group: "look", glyph: "palette", label: app.t("nav.appearance"), badge: app.t("badge.live") },
        { key: "wallpaper", group: "look", glyph: "wallpaper", label: app.t("section.wallpaper"), badge: app.t("badge.live") },
        { key: "fonts", group: "look", glyph: "font_download", label: app.t("section.fonts"), badge: app.t("badge.live") },
        { key: "design", group: "look", glyph: "design_services", label: app.t("section.design"), badge: app.t("badge.live") },
        { key: "presets", group: "look", glyph: "auto_awesome", label: app.t("section.presets"), badge: app.t("badge.live") },
        { key: "bar", group: "desktop", glyph: "toolbar", label: app.t("section.bar"), badge: app.t("badge.live") },
        { key: "windows", group: "desktop", glyph: "view_quilt", label: app.t("section.windows"), badge: app.t("badge.live") },
        { key: "launcher", group: "desktop", glyph: "apps", label: app.t("section.launcher"), badge: app.t("badge.live") },
        { key: "terminal", group: "desktop", glyph: "terminal", label: app.t("section.terminal"), badge: app.t("badge.live") },
        { key: "modes", group: "desktop", glyph: "bolt", label: app.t("section.modes"), badge: app.t("badge.live") },
        { key: "monitors", group: "power", glyph: "monitor", label: app.t("section.monitors"), badge: app.t("badge.live") },
        { key: "lockscreen", group: "power", glyph: "lock", label: app.t("section.lockscreen"), badge: app.t("badge.live") },
        { key: "connection", group: "system", glyph: "settings_ethernet", label: app.t("section.connection"), badge: "" },
        { key: "sound", group: "system", glyph: "graphic_eq", label: app.t("section.sound"), badge: app.t("badge.live") },
        { key: "input", group: "system", glyph: "keyboard", label: app.t("section.input"), badge: app.t("badge.live") },
        { key: "datetime", group: "system", glyph: "schedule", label: app.t("section.datetime"), badge: "" },
        { key: "language", group: "system", glyph: "translate", label: app.t("section.language"), badge: app.t("badge.saved") },
        { key: "apps", group: "system", glyph: "apps", label: app.t("section.apps"), badge: "" },
        { key: "plugins", group: "system", glyph: "extension", label: app.t("section.plugins"), badge: "" }
    ]
    readonly property var groups: ({
        look: app.t("nav.group.look"),
        desktop: app.t("nav.group.desktop"),
        power: app.t("nav.group.power"),
        system: app.t("nav.group.system")
    })
    readonly property var currentCategory: app.categories.find(function (category) {
        return category.key === app.category
    }) || app.categories[0]

    // Tokens drive every default in kit/. Reconfigure them whenever the
    // palette, the surface mode or a user-tuned value changes.
    readonly property var tokenValues: ({
        spacing: prefs.spacing,
        radius: prefs.radius,
        blur: prefs.blurStrength,
        opacity: prefs.surfaceOpacity,
        fontBase: prefs.fontBase,
        fontFamily: app.fontSystemInstalled ? prefs.fontSystem : VitrailTokens.font.family,
        iconContainer: prefs.uiIconFill === "container",
        frame: prefs.frameSize,
        bar: prefs.barSize,
        panel: prefs.panelSize
    })

    // The icon family is its own token, bound straight to the preference: a
    // declarative Binding cannot be missed by a page, a loader or a `var`
    // token snapshot, so the window (header, tabs, buttons) follows Rounded /
    // Sharp / Outlined the moment the choice changes.
    Binding {
        target: VitrailTokens
        property: "iconVariant"
        value: VitrailTokens.font.iconVariantOf(prefs.uiIcons)
    }

    onTokenValuesChanged: app.syncTokens()
    onDarkChanged: app.syncTokens()
    onPaletteDataChanged: app.syncTokens()

    function syncTokens() {
        VitrailTokens.configure(palette, app.dark, prefs.surfaceStyle, app.tokenValues)
    }

    // Re-reads the watched palette file. A file caught mid-write parses to
    // null, and a poll that finds the same document changes nothing: the
    // window only repaints when the colours really moved.
    function reloadPalette() {
        if (app.readingPalette)
            return
        app.readingPalette = true
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            app.readingPalette = false
            if (!Palette.changed(app.palettes, request.responseText))
                return
            app.offerPalette(request.responseText)
        }
        request.open("GET", "file://" + app.paletteFile + "?_=" + Date.now())
        request.send()
    }

    function armPaletteHold() {
        if (!app.paletteSeen)
            return
        var spec = WallpaperTransition.spec(
            app.paletteWallpaper || "",
            prefs.wallpaperTransition || "random",
            Number(prefs.wallpaperTransitionTime) || VitrailTokens.ranges.transition.value)
        app.paletteHoldUntil = spec.kind === "none" ? 0 : Date.now() + spec.duration + 300
    }

    // The effect is derived and a new palette written before the bar's stamp:
    // keep the palette until the picture it belongs to has arrived.
    function armEffectHold() {
        if (!app.paletteSeen)
            return
        app.paletteHoldUntil = Date.now() + 8000
    }

    function offerPalette(text) {
        app.palettePending = text
        var wait = app.paletteHoldUntil - Date.now()
        if (wait > 0) {
            paletteHold.interval = wait
            paletteHold.restart()
            return
        }
        app.applyPalette(text)
    }

    function applyPalette(text) {
        if (!Palette.changed(app.palettes, text))
            return
        app.palettes = Palette.read(text)
        app.paletteSeen = true
    }

    Timer {
        id: paletteHold

        onTriggered: {
            var wait = app.paletteHoldUntil - Date.now()
            if (wait > 0) {
                paletteHold.interval = wait
                paletteHold.restart()
                return
            }
            app.applyPalette(app.palettePending)
        }
    }

    function t(key) {
        var value = app.strings[key]
        return value === undefined ? key : value
    }

    function categoryOf(key) {
        return app.categories.find(function (category) {
            return category.key === key
        }) || app.categories[0]
    }

    // The arrows move the highlight and wrap at both ends.
    function moveSearch(delta) {
        var count = app.searchResults.length
        if (count === 0) {
            app.searchChoice = -1
            return
        }
        app.searchChoice = app.searchChoice < 0
                           ? (delta > 0 ? 0 : count - 1)
                           : (app.searchChoice + delta + count) % count
        searchPopup.open()
    }

    // Enter, or a click on a result: the category changes and, when the
    // result names one, so does the page's tab (through LazyPage.jumpTab).
    function jumpTo(hit) {
        if (!hit)
            return
        // Clearing first makes a repeated jump to the same tab a change the
        // page still hears, and keeps the old tab off the new category.
        app.jumpTab = ""
        app.category = hit.category
        var tab = hit.tab
        if (tab !== "")
            Qt.callLater(function () { app.jumpTab = tab })
        app.clearSearch()
    }

    function clearSearch() {
        app.searchText = ""
        app.searchChoice = -1
        searchField.text = ""
    }

    Component.onCompleted: {
        app.syncTokens()
        if (Qt.application.arguments.indexOf("--selftest") !== -1) {
            prefs.selftest = new Date().toISOString()
            selftestTimer.start()
        }
    }

    Timer {
        id: selftestTimer

        interval: 600
        onTriggered: {
            frame.grabToImage(function (result) {
                result.saveToFile(app.configDir + "/selftest.png")
                Qt.quit()
            })
        }
    }

    // Only while the window is open, and only when a file was injected.
    Timer {
        id: paletteTimer

        interval: 250
        repeat: true
        running: app.paletteFile !== "" && app.visible
        onTriggered: app.reloadPalette()
    }

    VitrailSurface {
        id: frame

        anchors.fill: parent
        style: prefs.surfaceStyle
        radius: prefs.radius
        tint: palette.surface
        opacityLevel: prefs.surfaceOpacity

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: VitrailTokens.gap("md")
            spacing: VitrailTokens.gap("sm")

            // Title bar: drag to move, title centred, search and close on the
            // right.
            Item {
                id: header

                Layout.fillWidth: true
                Layout.preferredHeight: 40

                DragHandler {
                    target: null
                    onActiveChanged: if (active) app.startSystemMove()
                }

                Text {
                    anchors.centerIn: parent
                    text: app.t("app.title")
                    color: palette.foreground
                    font.pixelSize: 20
                    font.family: VitrailTokens.fontFamily
                    font.weight: Font.Medium
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: VitrailTokens.gap("sm")
                    anchors.verticalCenter: parent.verticalCenter
                    text: app.t("status.saved")
                    color: palette.muted
                    font.pixelSize: 11
                    font.family: VitrailTokens.fontFamily
                }

                VitrailField {
                    id: searchField

                    objectName: "search"
                    anchors.right: closeButton.left
                    anchors.rightMargin: VitrailTokens.gap("sm")
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(260, Math.max(180, parent.width * 0.28))
                    size: "sm"
                    placeholder: app.t("search.placeholder")
                    leadingIcon: "search"

                    onTextChanged: {
                        app.searchText = searchField.text
                        app.searchChoice = Search.matches(searchField.text).length > 0 ? 0 : -1
                        if (app.searchText.trim() === "")
                            searchPopup.close()
                        else
                            searchPopup.open()
                    }

                    onKeyPressed: function (event) {
                        if (event.key === Qt.Key_Down) {
                            app.moveSearch(1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            app.moveSearch(-1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (app.searchResults.length > 0)
                                app.jumpTo(app.searchResults[app.searchChoice < 0 ? 0 : app.searchChoice])
                            event.accepted = true
                        }
                    }

                    // VitrailField maps Escape to this signal (Keys.onEscapePressed
                    // runs instead of keyPressed), so the query clears here.
                    onEscaped: app.clearSearch()
                }

                // The results hang under the field: icon, translated label,
                // and the category they live in on the right.
                Popup {
                    id: searchPopup

                    objectName: "searchResults"
                    parent: header
                    x: Math.min(searchField.x, header.width - width)
                    y: header.height + VitrailTokens.gap("xs")
                    width: Math.max(searchField.width, VitrailTokens.size("display") * 6)
                    padding: VitrailTokens.gap("xs")
                    focus: false
                    // Escape belongs to the field, which clears the query.
                    closePolicy: Popup.CloseOnPressOutside

                    onClosed: app.searchChoice = -1

                    background: Rectangle {
                        radius: VitrailTokens.radius
                        color: app.theme.surfaceHigh
                        border.width: 1
                        border.color: Qt.rgba(app.theme.foreground.r, app.theme.foreground.g,
                                              app.theme.foreground.b, 0.16)
                    }

                    contentItem: Column {
                        spacing: 0

                        Repeater {
                            model: app.searchResults

                            delegate: Item {
                                id: result

                                required property var modelData
                                required property int index

                                readonly property bool highlighted: result.index === app.searchChoice

                                width: searchPopup.width - 2 * VitrailTokens.gap("xs")
                                height: 46

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: height / 2
                                    color: Qt.rgba(app.theme.primary.r, app.theme.primary.g,
                                                   app.theme.primary.b,
                                                   result.highlighted ? 0.18 : resultHover.hovered ? 0.08 : 0)
                                }

                                HoverHandler {
                                    id: resultHover

                                    onHoveredChanged: if (hovered) app.searchChoice = result.index
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: VitrailTokens.gap("md")
                                    anchors.rightMargin: VitrailTokens.gap("md")
                                    spacing: VitrailTokens.gap("sm")

                                    VitrailIcon {
                                        pixelSize: VitrailTokens.size("subtitle")
                                        icon: app.categoryOf(result.modelData.category).glyph
                                        color: result.highlighted ? app.theme.primary : app.theme.muted
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        text: app.t(result.modelData.key)
                                        color: result.highlighted ? app.theme.primary : app.theme.foreground
                                        font.weight: result.highlighted ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                    }

                                    VitrailText {
                                        visible: result.modelData.tab !== ""
                                        variant: "label"
                                        text: app.categoryOf(result.modelData.category).label
                                        color: app.theme.muted
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: app.jumpTo(result.modelData)
                                }
                            }
                        }

                        Item {
                            visible: app.searchResults.length === 0
                            width: searchPopup.width - 2 * VitrailTokens.gap("xs")
                            height: 46

                            VitrailText {
                                anchors.fill: parent
                                anchors.leftMargin: VitrailTokens.gap("md")
                                verticalAlignment: Text.AlignVCenter
                                text: app.t("search.empty")
                                color: app.theme.muted
                            }
                        }
                    }
                }

                VitrailButton {
                    id: closeButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    variant: "plain"
                    tone: "secondary"
                    icon: "close"
                    onClicked: app.close()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: VitrailTokens.gap("md")

                VitrailSidebar {
                    Layout.fillHeight: true
                    items: app.categories
                    groups: app.groups
                    current: app.category
                    collapsed: app.sidebarCollapsed
                    foreground: palette.foreground
                    accent: palette.primary
                    onSelected: {
                        app.jumpTab = ""
                        app.category = key
                    }
                    onCollapsedChanged: app.sidebarCollapsed = collapsed
                }

                // Content card: the category's icon and name, then its page.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: prefs.radius
                    color: Qt.rgba(palette.surfaceHigh.r, palette.surfaceHigh.g, palette.surfaceHigh.b, 0.55)
                    border.width: 1
                    border.color: palette.outline

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: VitrailTokens.gap("lg")
                        spacing: VitrailTokens.gap("md")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            Item {
                                Layout.preferredWidth: VitrailTokens.card.headerBadge
                                Layout.preferredHeight: VitrailTokens.card.headerBadge

                                VitrailShape {
                                    anchors.fill: parent
                                    kind: "cookie9"
                                    fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, palette.surfaceHigh)
                                }

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: app.currentCategory.glyph
                                    color: palette.primary
                                    pixelSize: 20
                                }
                            }

                            Text {
                                text: app.currentCategory.label
                                color: palette.foreground
                                font.pixelSize: 22
                                font.family: VitrailTokens.fontFamily
                                font.weight: Font.Medium
                            }

                            Rectangle {
                                visible: app.currentCategory.badge !== ""
                                implicitWidth: badgeText.implicitWidth + 14
                                implicitHeight: 20
                                radius: height / 2
                                color: Qt.rgba(palette.primary.r, palette.primary.g, palette.primary.b, 0.18)
                                border.width: 1
                                border.color: Qt.rgba(palette.primary.r, palette.primary.g, palette.primary.b, 0.30)

                                Text {
                                    id: badgeText
                                    anchors.centerIn: parent
                                    text: app.currentCategory.badge
                                    color: palette.primary
                                    font.pixelSize: 10
                                    font.family: VitrailTokens.fontFamily
                                }
                            }

                            Item { Layout.fillWidth: true }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                                LazyPage {
                                    shown: app.category === "appearance"
                                    jumpTab: app.category === "appearance" ? app.jumpTab : ""

                                    AppearancePage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        configDir: app.configDir
                                        cacheDir: app.cacheDir
                                        dark: app.dark
                                        onRefreshPalette: app.reloadPalette()
                                        onOpenCategory: function (key) {
                                            app.jumpTab = ""
                                            app.category = key
                                        }
                                        onOpenLockscreen: {
                                            app.jumpTab = "lock"
                                            app.category = "lockscreen"
                                        }
                                        onOpenScreensaver: {
                                            app.jumpTab = "screensaver"
                                            app.category = "lockscreen"
                                        }
                                        onOpenAod: {
                                            app.jumpTab = "power"
                                            app.category = "lockscreen"
                                        }
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "fonts"
                                    jumpTab: app.category === "fonts" ? app.jumpTab : ""

                                    FontsPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        fonts: app.fonts
                                        fontsFile: Args.value("--fonts-file", "")
                                        tab: Args.value("--tab", "text")
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "bar"
                                    jumpTab: app.category === "bar" ? app.jumpTab : ""

                                    BarPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        tab: Args.value("--tab", "frame")
                                        monitors: app.monitors
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "lockscreen"
                                    jumpTab: app.category === "lockscreen" ? app.jumpTab : ""

                                    LockPowerPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        tab: Args.value("--tab", "lock")
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "windows"
                                    jumpTab: app.category === "windows" ? app.jumpTab : ""

                                    WindowsPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        screenWidth: app.screenWidth
                                        tab: Args.value("--tab", "border")
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "monitors"

                                    MonitorsPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        configDir: app.configDir
                                        cacheDir: app.cacheDir
                                        monitors: app.monitors
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "input"
                                    jumpTab: app.category === "input" ? app.jumpTab : ""

                                    InputPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "design"
                                    jumpTab: app.category === "design" ? app.jumpTab : ""

                                    DesignPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "presets"

                                    PresetsPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "modes"

                                    ModesPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "wallpaper"
                                    jumpTab: app.category === "wallpaper" ? app.jumpTab : ""

                                    WallpaperPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        configDir: app.configDir
                                        cacheDir: app.cacheDir
                                        monitors: app.monitors
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "sound"
                                    jumpTab: app.category === "sound" ? app.jumpTab : ""

                                    SoundPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        tab: Args.value("--tab", "output")
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "language"

                                    LanguagePage {
                                        palette: app.theme
                                        prefs: app.store
                                        draft: app.pending
                                        strings: app.strings
                                        languages: app.languages
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "datetime"
                                    jumpTab: app.category === "datetime" ? app.jumpTab : ""

                                    DateTimePage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        zones: app.zones
                                        systemZone: app.systemZone
                                        systemNtp: app.systemNtp
                                        fonts: app.fonts.fonts || []
                                        language: prefs.language || "en"
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "terminal"
                                    jumpTab: app.category === "terminal" ? app.jumpTab : ""

                                    TerminalPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "launcher"
                                    jumpTab: app.category === "launcher" ? app.jumpTab : ""

                                    LauncherPage {
                                        tab: Args.value("--tab", "general")
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "connection"
                                    jumpTab: app.category === "connection" ? app.jumpTab : ""

                                    ConnectionPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        network: app.network
                                        configDir: app.configDir
                                        runtime: app.runtimeDir
                                        vpnDirectory: app.vpnDir
                                        tab: Args.value("--tab", "internet")
                                        view: Args.value("--view", "")
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "apps"
                                    jumpTab: app.category === "apps" ? app.jumpTab : ""

                                    AppsPage {
                                        palette: app.theme
                                        prefs: app.store
                                        strings: app.strings
                                        configDir: app.configDir
                                        tab: Args.value("--tab", "installed")
                                    }
                                }

                                LazyPage {
                                    shown: app.category === "plugins"
                                    jumpTab: app.category === "plugins" ? app.jumpTab : ""

                                    PluginsPage {
                                        palette: app.theme
                                        prefs: app.store
                                        plugins: app.plugins
                                        strings: app.strings
                                    }
                                }

                        }
                    }
                }
            }
        }
    }
}
