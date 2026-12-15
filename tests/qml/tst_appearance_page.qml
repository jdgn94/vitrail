import QtQuick
import QtTest
import "../../kit"
import "../../kit/themes.js" as Themes
import "../../shell/pages"

TestCase {
    id: testCase

    name: "AppearancePage"
    when: windowShown
    visible: true
    width: 960
    height: 760

    VitrailPalette {
        id: testPalette
    }

    QtObject {
        id: store

        property string appearance: "dark"
        property string surfaceStyle: "glass"
        property real surfaceOpacity: 0.9
        property bool launchAnimation: true
        property string colorScheme: "tonal"
        property real colorContrast: 0
        property string colorTheme: ""
        property string customColorThemes: "[]"
        property string systemColor: ""
        property string wallpaper: ""
        property string wallpaperDir: ""
        property string lockscreenWallpaper: ""
        property bool lockscreenSyncWallpaper: true
        property string wallpaperLight: ""
        property bool wallpaperSplit: false
        property string wallpaperLightSelection: ""
        property bool screensaverEnabled: false
        property string screensaverStyle: "asciiMorph"
        property bool aodEnabled: false
        property int aodTimeout: 15
        property string activeModeManual: ""
        property string systemModes: ""
    }

    Component {
        id: pageComponent

        AppearancePage {
            width: 960
            height: 760
            palette: testPalette
            prefs: store
            dark: true
            strings: ({
                "palette.source": "From your wallpaper",
                "palette.scheme.tonal": "Tonal spot",
                "palette.scheme.vibrant": "Vibrant",
                "palette.scheme.neutral": "Neutral",
                "palette.scheme.expressive": "Expressive",
                "palette.scheme.rainbow": "Rainbow",
                "wallpaper.systemColor": "System color",
                "wallpaper.systemColor.help": "Color of the whole system.",
                "wallpaper.systemColor.auto": "Automatic",
                "wallpaper.systemColor.custom": "Custom color",
                "palette.contrast": "Contrast",
                "palette.contrast.low": "Low",
                "palette.contrast.standard": "Standard",
                "palette.contrast.high": "High",
                "appearance.applying": "Applying colors…",
                "appearance.lockScreen": "Lock screen",
                "appearance.lockScreen.same": "Same as the desktop. Click to pick another",
                "bar.section.screensaver": "Screensaver",
                "screensaver.style.asciiMorph": "ASCII Morph",
                "screensaver.style.aurora": "Aurora",
                "desktop.edit.tab.aod": "Always-On",
                "section.modes": "Modes",
                "fonts.design.off": "Off",
                "modes.default.gaming": "Gaming"
            })
        }
    }

    SignalSpy {
        id: categorySpy
        signalName: "openCategory"
    }

    SignalSpy {
        id: lockSpy
        signalName: "openLockscreen"
    }

    SignalSpy {
        id: screensaverSpy
        signalName: "openScreensaver"
    }

    SignalSpy {
        id: aodSpy
        signalName: "openAod"
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: testPalette.surface,
            surfaceHigh: testPalette.surfaceHigh,
            foreground: testPalette.foreground,
            muted: testPalette.muted,
            primary: testPalette.primary,
            accentForeground: testPalette.accentForeground,
            info: testPalette.info,
            infoForeground: testPalette.infoForeground,
            error: testPalette.error,
            errorForeground: testPalette.errorForeground
        }, true, "glass", ({}))
    }

    function resetStore() {
        store.appearance = "dark"
        store.surfaceStyle = "glass"
        store.surfaceOpacity = 0.9
        store.launchAnimation = true
        store.colorScheme = "tonal"
        store.colorContrast = 0
        store.colorTheme = ""
        store.customColorThemes = "[]"
        store.systemColor = ""
        store.wallpaper = ""
        store.wallpaperDir = ""
        store.lockscreenWallpaper = ""
        store.lockscreenSyncWallpaper = true
        store.wallpaperLight = ""
        store.wallpaperSplit = false
        store.wallpaperLightSelection = ""
        store.screensaverEnabled = false
        store.screensaverStyle = "asciiMorph"
        store.aodEnabled = false
        store.aodTimeout = 15
        store.activeModeManual = ""
        store.systemModes = ""
    }

    function makePage(props) {
        resetStore()
        testPalette.data = ({})
        var page = createTemporaryObject(pageComponent, testCase, props || ({}))
        verify(page !== null)
        waitForRendering(page)
        return page
    }

    function test_clicking_wallpaper_scheme_updates_prefs_and_clears_theme() {
        var page = makePage()
        store.colorTheme = "nord"
        store.systemColor = "#88c0d0"

        var tile = findChild(page, "wallpaperSchemeTile_vibrant")
        verify(tile !== null)
        mouseClick(tile)

        compare(store.colorScheme, "vibrant")
        compare(store.colorTheme, "")
        compare(store.systemColor, "")
        compare(page.summary.kind, "wallpaper")
        compare(page.summary.name, "Vibrant")

        var subtitle = findChild(page, "schemeSubtitle")
        verify(subtitle !== null)
        compare(subtitle.text, "Vibrant · From your wallpaper")
    }

    function test_clicking_preset_theme_updates_prefs_and_summary() {
        var page = makePage()
        var themesPill = findChild(page, "filterPill_themes")
        verify(themesPill !== null)
        mouseClick(themesPill)
        waitForRendering(page)
        compare(page.activeTab, "themes")

        var tile = findChild(page, "presetThemeTile_nord")
        verify(tile !== null)
        mouseClick(tile)

        compare(store.colorTheme, "nord")
        compare(store.systemColor, "#88c0d0")
        compare(store.colorScheme, "neutral")
        compare(page.summary.kind, "theme")
        compare(page.summary.name, "Nord")

        var subtitle = findChild(page, "schemeSubtitle")
        compare(subtitle.text, "Nord · Neutral")
    }

    function test_custom_theme_selection_updates_summary() {
        var page = makePage()
        store.customColorThemes = Themes.encodeCustom([
            { id: "c1", name: "Ocean Breeze", seed: "#2288cc", scheme: "expressive", contrast: 0.5 }
        ])

        var customPill = findChild(page, "filterPill_custom")
        verify(customPill !== null)
        mouseClick(customPill)
        waitForRendering(page)
        compare(page.activeTab, "custom")

        var tile = findChild(page, "customThemeTile_c1")
        verify(tile !== null)
        mouseClick(tile)

        compare(store.colorTheme, "c1")
        compare(store.systemColor, "#2288cc")
        compare(store.colorScheme, "expressive")
        compare(store.colorContrast, 0.5)
        compare(page.summary.kind, "custom")
        compare(page.summary.name, "Ocean Breeze")

        var subtitle = findChild(page, "schemeSubtitle")
        compare(subtitle.text, "Ocean Breeze · Expressive")
    }

    function test_legacy_tab_names_map_to_new_tabs() {
        var page = makePage()
        page.tab = "surface"
        compare(page.activeTab, "customize")
        compare(page.tab, "customize")

        page.tab = "theme"
        compare(page.activeTab, "wallpaper")
        compare(page.tab, "wallpaper")
    }

    function test_change_wallpaper_button_emits_open_category() {
        var page = makePage()
        categorySpy.target = page
        categorySpy.clear()

        var button = findChild(page, "changeWallpaperButton")
        verify(button !== null)
        mouseClick(button)

        compare(categorySpy.count, 1)
        compare(categorySpy.signalArguments[0][0], "wallpaper")
    }

    function test_wallpaper_scheme_labels_always_visible_and_schemes_doc_colors_used() {
        var page = makePage()
        page.schemesDoc = {
            "rainbow": {
                "dark": ["#123456", "#654321", "#abcdef"],
                "light": ["#fedcba", "#010203", "#040506"]
            }
        }
        waitForRendering(page)

        var tonalLabel = findChild(page, "wallpaperSchemeLabel_tonal")
        verify(tonalLabel !== null)
        verify(tonalLabel.visible)
        compare(tonalLabel.text, "Tonal spot")

        var rainbowLabel = findChild(page, "wallpaperSchemeLabel_rainbow")
        verify(rainbowLabel !== null)
        verify(rainbowLabel.visible)
        compare(rainbowLabel.text, "Rainbow")

        var rainbowTile = findChild(page, "wallpaperSchemeTile_rainbow")
        verify(rainbowTile !== null)
        compare(rainbowTile.modelData.colors, ["#123456", "#654321", "#abcdef"])
    }

    function scrollToBottom(page) {
        for (var i = 0; i < page.children.length; i++) {
            var child = page.children[i]
            if (child.contentY !== undefined && child.contentHeight > child.height) {
                child.contentY = child.contentHeight - child.height
                waitForRendering(page)
                return
            }
        }
    }

    function test_system_color_swatches_and_auto_chip() {
        var page = makePage()
        store.colorTheme = "nord"
        scrollToBottom(page)

        var swatch0 = findChild(page, "systemColorSwatch_0")
        verify(swatch0 !== null)
        mouseClick(swatch0)

        compare(store.systemColor, "#f44336")
        compare(store.colorTheme, "")

        var autoChip = findChild(page, "autoColor")
        verify(autoChip !== null)
        mouseClick(autoChip)

        compare(store.systemColor, "")
        compare(store.colorTheme, "")
    }

    function findSwatch(item) {
        if (!item)
            return null
        if (item.primaryColor !== undefined && item.selected !== undefined)
            return item
        var list = item.children || []
        for (var i = 0; i < list.length; i++) {
            var found = findSwatch(list[i])
            if (found)
                return found
        }
        return null
    }

    function test_selection_border_is_on_outer_tile_not_inner_swatch() {
        var page = makePage()
        var rainbowTile = findChild(page, "wallpaperSchemeTile_rainbow")
        var tonalTile = findChild(page, "wallpaperSchemeTile_tonal")
        verify(rainbowTile !== null)
        verify(tonalTile !== null)

        verify(tonalTile.border.width > 0)
        compare(rainbowTile.border.width, 0)

        mouseClick(rainbowTile)
        verify(rainbowTile.border.width > 0)
        compare(tonalTile.border.width, 0)

        var rainbowSwatch = findSwatch(rainbowTile)
        verify(rainbowSwatch !== null)
        compare(rainbowSwatch.selected, false)

        var themesPill = findChild(page, "filterPill_themes")
        verify(themesPill !== null)
        mouseClick(themesPill)
        waitForRendering(page)

        var nordTile = findChild(page, "presetThemeTile_nord")
        var mochaTile = findChild(page, "presetThemeTile_catppuccin-mocha")
        verify(nordTile !== null)
        verify(mochaTile !== null)

        mouseClick(nordTile)
        verify(nordTile.border.width > 0)
        compare(mochaTile.border.width, 0)

        var nordSwatch = findSwatch(nordTile)
        verify(nordSwatch !== null)
        compare(nordSwatch.selected, false)
    }

    function test_contrast_segmented_updates_pref() {
        var page = makePage()
        scrollToBottom(page)

        var seg = findChild(page, "contrastSegmented")
        verify(seg !== null)

        mouseClick(seg, seg.width * 0.85, seg.height / 2)
        compare(store.colorContrast, 1)

        mouseClick(seg, seg.width * 0.15, seg.height / 2)
        compare(store.colorContrast, -1)
    }

    function scrollToTop(page) {
        for (var i = 0; i < page.children.length; i++) {
            var child = page.children[i]
            if (child.contentY !== undefined) {
                child.contentY = 0
                waitForRendering(page)
                return
            }
        }
    }

    function test_color_selection_locks_while_applying_and_unlocks_when_done() {
        var page = makePage({ colorLockEnabled: true })
        compare(page.colorApplying, false)

        var vibrantTile = findChild(page, "wallpaperSchemeTile_vibrant")
        var rainbowTile = findChild(page, "wallpaperSchemeTile_rainbow")
        var lightPill = findChild(page, "modePill_light")
        var badge = findChild(page, "colorApplyingBadge")
        verify(vibrantTile !== null)
        verify(rainbowTile !== null)
        verify(lightPill !== null)
        verify(badge !== null)
        compare(badge.visible, false)

        mouseClick(vibrantTile)
        compare(store.colorScheme, "vibrant")
        compare(page.colorApplying, true)
        compare(badge.visible, true)

        // Blocked while applying.
        mouseClick(rainbowTile)
        compare(store.colorScheme, "vibrant")

        mouseClick(lightPill)
        compare(store.appearance, "dark")

        scrollToBottom(page)
        var swatch0 = findChild(page, "systemColorSwatch_0")
        var seg = findChild(page, "contrastSegmented")
        verify(swatch0 !== null)
        verify(seg !== null)

        mouseClick(swatch0)
        compare(store.systemColor, "")

        mouseClick(seg, seg.width * 0.85, seg.height / 2)
        compare(store.colorContrast, 0)

        // Explicit unlock re-enables interactions.
        scrollToTop(page)
        page.finishColorApply()
        compare(page.colorApplying, false)
        compare(badge.visible, false)

        mouseClick(rainbowTile)
        compare(store.colorScheme, "rainbow")
        compare(page.colorApplying, true)

        // Palette update unlocks automatically when no cacheDir stamp is present.
        testPalette.data = ({ primary: "#123456" })
        compare(page.colorApplying, false)
        waitForRendering(page)

        var tonalTile = findChild(page, "wallpaperSchemeTile_tonal")
        verify(tonalTile !== null)
        mouseClick(tonalTile)
        compare(store.colorScheme, "tonal")
    }

    function test_clicking_already_selected_option_does_not_lock() {
        var page = makePage({ colorLockEnabled: true })

        var tonalTile = findChild(page, "wallpaperSchemeTile_tonal")
        var darkPill = findChild(page, "modePill_dark")
        verify(tonalTile !== null)
        verify(darkPill !== null)

        mouseClick(tonalTile)
        compare(page.colorApplying, false)

        mouseClick(darkPill)
        compare(page.colorApplying, false)
    }

    function test_color_apply_timeout_unlocks_automatically() {
        var page = makePage({ colorLockEnabled: true, colorApplyTimeoutMs: 60 })
        var vibrantTile = findChild(page, "wallpaperSchemeTile_vibrant")
        verify(vibrantTile !== null)

        mouseClick(vibrantTile)
        compare(page.colorApplying, true)
        tryCompare(page, "colorApplying", false, 500)
    }

    function test_light_mode_card_removed() {
        var page = makePage()
        compare(findChild(page, "lightModeCard"), null)
    }

    function test_quick_access_grid_equal_tiles_and_no_overlap() {
        var page = makePage()
        var lockCard = findChild(page, "lockscreenCard")
        var ssCard = findChild(page, "screensaverCard")
        var aodCard = findChild(page, "aodCard")
        var modesCard = findChild(page, "modesCard")
        verify(lockCard !== null)
        verify(ssCard !== null)
        verify(aodCard !== null)
        verify(modesCard !== null)

        verify(lockCard.width > 0 && lockCard.height > 0)
        verify(Math.abs(lockCard.width - ssCard.width) <= 1)
        verify(Math.abs(lockCard.width - aodCard.width) <= 1)
        verify(Math.abs(lockCard.width - modesCard.width) <= 1)
        verify(Math.abs(lockCard.height - ssCard.height) <= 1)
        verify(Math.abs(lockCard.height - aodCard.height) <= 1)
        verify(Math.abs(lockCard.height - modesCard.height) <= 1)

        var pLock = lockCard.mapToItem(page, 0, 0)
        var pSs = ssCard.mapToItem(page, 0, 0)
        var pAod = aodCard.mapToItem(page, 0, 0)
        var pModes = modesCard.mapToItem(page, 0, 0)

        verify(pLock.x + lockCard.width <= pSs.x)
        verify(pAod.x + aodCard.width <= pModes.x)
        verify(pLock.y + lockCard.height <= pAod.y)
        verify(pSs.y + ssCard.height <= pModes.y)
    }

    function test_lockscreen_card_emits_open_lockscreen() {
        var page = makePage()
        lockSpy.target = page
        lockSpy.clear()

        var card = findChild(page, "lockscreenCard")
        verify(card !== null)
        mouseClick(card)

        compare(lockSpy.count, 1)
    }

    function test_lockscreen_card_subtitle_respects_sync_wallpaper() {
        var page = makePage()
        var card = findChild(page, "lockscreenCard")
        var subtitle = findChild(page, "lockscreenSubtitle")
        verify(card !== null)
        verify(subtitle !== null)

        compare(card.lockActive, false)
        compare(subtitle.text, "Same as the desktop. Click to pick another")

        store.lockscreenWallpaper = "/tmp/lock.png"
        compare(card.lockActive, false)
        compare(subtitle.text, "Same as the desktop. Click to pick another")

        store.lockscreenSyncWallpaper = false
        compare(card.lockActive, true)
        compare(subtitle.text, "lock.png")

        store.lockscreenWallpaper = ""
        compare(card.lockActive, false)
        compare(subtitle.text, "Same as the desktop. Click to pick another")
    }

    function test_screensaver_card_emits_and_reflects_state() {
        var page = makePage()
        screensaverSpy.target = page
        screensaverSpy.clear()

        var card = findChild(page, "screensaverCard")
        var subtitle = findChild(page, "screensaverSubtitle")
        verify(card !== null)
        verify(subtitle !== null)

        compare(card.tileActive, false)
        compare(subtitle.text, "Off")

        store.screensaverEnabled = true
        compare(card.tileActive, true)
        compare(subtitle.text, "ASCII Morph")

        store.screensaverStyle = "aurora"
        compare(subtitle.text, "Aurora")

        mouseClick(card)
        compare(screensaverSpy.count, 1)
    }

    function test_aod_card_emits_and_reflects_state() {
        var page = makePage()
        aodSpy.target = page
        aodSpy.clear()

        var card = findChild(page, "aodCard")
        var subtitle = findChild(page, "aodSubtitle")
        verify(card !== null)
        verify(subtitle !== null)

        compare(card.tileActive, false)
        compare(subtitle.text, "Off")

        store.aodEnabled = true
        compare(card.tileActive, true)
        compare(subtitle.text, "15 s")

        store.aodTimeout = 120
        compare(subtitle.text, "2 min")

        mouseClick(card)
        compare(aodSpy.count, 1)
    }

    function test_modes_card_emits_and_reflects_state() {
        var page = makePage()
        categorySpy.target = page
        categorySpy.clear()

        var card = findChild(page, "modesCard")
        var subtitle = findChild(page, "modesSubtitle")
        verify(card !== null)
        verify(subtitle !== null)

        compare(card.tileActive, false)
        compare(subtitle.text, "Automatic")

        store.activeModeManual = "gaming"
        compare(card.tileActive, true)
        compare(subtitle.text, "Gaming")

        store.systemModes = JSON.stringify([
            { id: "focus", name: "Deep Focus", icon: "bolt", enabled: true }
        ])
        store.activeModeManual = "focus"
        compare(card.tileActive, true)
        compare(subtitle.text, "Deep Focus")

        mouseClick(card)
        compare(categorySpy.count, 1)
        compare(categorySpy.signalArguments[0][0], "modes")
    }
}
