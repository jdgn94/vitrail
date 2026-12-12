import QtQuick
import QtTest
import "../../kit"
import "../../kit/themes.js" as Themes
import "../../shell/pages"

TestCase {
    id: testCase

    name: "WallpaperSplit"
    when: windowShown
    visible: true
    width: 960
    height: 760

    VitrailPalette {
        id: testPalette
    }

    QtObject {
        id: store

        property string wallpaper: "/tmp/night.png"
        property string wallpaperDir: ""
        property string wallpaperType: "image"
        property string wallpaperSelection: "/tmp/night.png"
        property int wallpaperInterval: 30
        property string wallpaperOrder: "sequential"
        property string wallpaperEffect: "none"
        property string wallpaperEffectDetail: "normal"
        property bool wallpaperPauseFullscreen: true
        property string wallpaperTransition: "random"
        property int wallpaperTransitionTime: 1600
        property string wallpaperMonitors: "{}"
        property string wallpaperImport: ""
        property string wallpaperRemove: ""
        property string systemColor: ""
        property bool wallpaperSplit: false
        property string wallpaperLight: ""
        property string wallpaperLightType: ""
        property string wallpaperLightSelection: ""
        property string colorScheme: "tonal"
        property real colorContrast: 0
        property string colorTheme: ""
        property string customColorThemes: "[]"
    }

    Component {
        id: pageComponent

        WallpaperPage {
            width: 920
            height: 720
            palette: testPalette
            prefs: store
            strings: ({
                "theme.dark": "Dark",
                "theme.light": "Light",
                "wallpaper.split": "Separate wallpapers for dark and light",
                "wallpaper.split.help": "Keep one wallpaper or queue for dark mode and another for light mode.",
                "wallpaper.split.target": "Editing wallpapers for",
                "wallpaper.split.lightEmpty": "No light-mode wallpaper picked yet.",
                "wallpaper.selected.dark": "Dark mode wallpapers",
                "wallpaper.selected.light": "Light mode wallpapers",
                "wallpaper.selected.empty": "No wallpapers selected yet. Pick images or videos from the library below."
            })
            configDir: "/nonexistent"
        }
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
        store.wallpaper = "/tmp/night.png"
        store.wallpaperType = "image"
        store.wallpaperSelection = "/tmp/night.png"
        store.wallpaperSplit = false
        store.wallpaperLight = ""
        store.wallpaperLightType = ""
        store.wallpaperLightSelection = ""
        store.wallpaperRemove = ""
        store.wallpaperImport = ""
        store.systemColor = ""
        store.colorScheme = "tonal"
        store.colorContrast = 0
        store.colorTheme = ""
        store.customColorThemes = "[]"
    }

    function makePage(props) {
        resetStore()
        var page = createTemporaryObject(pageComponent, testCase, props || ({}))
        verify(page !== null)
        waitForRendering(page)
        return page
    }

    function test_unsplit_hides_target_selector_and_writes_dark_prefs() {
        var page = makePage()
        var seg = findChild(page, "wallpaperTargetSegmented")
        verify(seg !== null)
        compare(seg.visible, false)

        page.choose("/tmp/night2.png", "image")
        compare(store.wallpaper, "/tmp/night2.png")
        compare(store.wallpaperSelection, "/tmp/night.png|/tmp/night2.png")
        compare(store.wallpaperLight, "")
        compare(store.wallpaperLightSelection, "")
    }

    function test_toggling_split_switch_reveals_target_selector() {
        var page = makePage()
        var sw = findChild(page, "wallpaperSplitSwitch")
        var seg = findChild(page, "wallpaperTargetSegmented")
        verify(sw !== null)
        verify(seg !== null)
        compare(store.wallpaperSplit, false)
        compare(seg.visible, false)

        mouseClick(sw)
        compare(store.wallpaperSplit, true)
        compare(seg.visible, true)
    }

    function test_light_target_choose_leaves_dark_untouched() {
        var page = makePage()
        store.wallpaperSplit = true
        page.targetMode = "light"
        waitForRendering(page)

        page.choose("/tmp/day.png", "image")
        compare(store.wallpaperLight, "/tmp/day.png")
        compare(store.wallpaperLightSelection, "/tmp/day.png")
        compare(store.wallpaperLightType, "image")
        compare(store.wallpaper, "/tmp/night.png")
        compare(store.wallpaperSelection, "/tmp/night.png")
    }

    function test_remove_prunes_from_both_dark_and_light_selections() {
        var page = makePage()
        store.wallpaperSplit = true
        store.wallpaper = "/tmp/shared.png"
        store.wallpaperSelection = "/tmp/shared.png|/tmp/night.png"
        store.wallpaperLight = "/tmp/shared.png"
        store.wallpaperLightSelection = "/tmp/shared.png|/tmp/day.png"

        page.remove("/tmp/shared.png")
        compare(store.wallpaperSelection, "/tmp/night.png")
        compare(store.wallpaper, "/tmp/night.png")
        compare(store.wallpaperLightSelection, "/tmp/day.png")
        compare(store.wallpaperLight, "/tmp/day.png")
    }

    function test_tab_light_switches_target_mode_to_light() {
        var page = makePage()
        store.wallpaperSplit = true
        page.tab = "light"
        compare(page.targetMode, "light")

        page.tab = "dark"
        compare(page.targetMode, "dark")
    }

    function stripChips(stripItem) {
        return stripItem.children.filter(function (child) { return child.objectName === "chip" })
    }

    function dragChip(page, stripItem, fromPath, toSlot) {
        var flick = page.children[0].children[0]
        var pos = stripItem.mapToItem(flick.contentItem, 0, 0)
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, pos.y - 40))
        waitForRendering(page)

        var list = stripChips(stripItem)
        var first = list.filter(function (chip) { return chip.path === fromPath })[0]
        var target = list.filter(function (chip) { return chip.slot === toSlot })[0]
        verify(first !== undefined && target !== undefined)
        tryVerify(function () {
            return Math.abs(first.x - first.slotX) < 1 && Math.abs(target.x - target.slotX) < 1
        })
        var from = first.mapToItem(testCase, first.width / 2, first.height / 2)
        var to = target.mapToItem(testCase, target.width / 2, target.height / 2)
        mousePress(testCase, from.x, from.y)
        for (var step = 1; step <= 24; step++)
            mouseMove(testCase, from.x + (to.x - from.x) * step / 24, from.y + (to.y - from.y) * step / 24)
        mouseRelease(testCase, to.x, to.y)
    }

    function test_split_shows_separate_dark_and_light_sections_with_independent_reorder() {
        var page = makePage()
        var darkSec = findChild(page, "darkSelectedSection")
        var lightSec = findChild(page, "lightSelectedSection")
        var sharedStrip = findChild(page, "strip")
        verify(darkSec !== null)
        verify(lightSec !== null)
        verify(sharedStrip !== null)

        compare(darkSec.visible, false)
        compare(lightSec.visible, false)

        store.wallpaperSelection = "/tmp/d1.png|/tmp/d2.png|/tmp/d3.png"
        store.wallpaper = "/tmp/d1.png"
        store.wallpaperLightSelection = "/tmp/l1.png|/tmp/l2.png|/tmp/l3.png"
        store.wallpaperLight = "/tmp/l1.png"
        store.wallpaperSplit = true
        waitForRendering(page)

        compare(darkSec.visible, true)
        compare(lightSec.visible, true)
        compare(sharedStrip.visible, false)

        var darkStrip = findChild(page, "darkStrip")
        var lightStrip = findChild(page, "lightStrip")
        verify(darkStrip !== null)
        verify(lightStrip !== null)
        tryVerify(function () { return stripChips(darkStrip).length === 3 && stripChips(lightStrip).length === 3 })
        tryVerify(function () { return darkStrip.columns >= 3 && lightStrip.columns >= 3 })

        var darkOrder = stripChips(darkStrip).slice().sort(function (a, b) { return a.slot - b.slot }).map(function (c) { return c.path })
        compare(darkOrder, ["/tmp/d1.png", "/tmp/d2.png", "/tmp/d3.png"])

        dragChip(page, darkStrip, "/tmp/d1.png", 2)
        tryCompare(store, "wallpaperSelection", "/tmp/d2.png|/tmp/d3.png|/tmp/d1.png")
        compare(store.wallpaperLightSelection, "/tmp/l1.png|/tmp/l2.png|/tmp/l3.png")

        var lightOrder = stripChips(lightStrip).slice().sort(function (a, b) { return a.slot - b.slot }).map(function (c) { return c.path })
        compare(lightOrder, ["/tmp/l1.png", "/tmp/l2.png", "/tmp/l3.png"])

        dragChip(page, lightStrip, "/tmp/l1.png", 2)
        tryCompare(store, "wallpaperLightSelection", "/tmp/l2.png|/tmp/l3.png|/tmp/l1.png")
        compare(store.wallpaperSelection, "/tmp/d2.png|/tmp/d3.png|/tmp/d1.png")
    }

    function test_swatches_match_selected_theme_and_scheme_instantly() {
        var page = makePage()
        page.sources = ({ "/tmp/a.png": { "key": "1", "color": "#2196f3" } })
        page.colors = ({
            "/tmp/a.png": {
                "key": "tonal:0::1:1",
                "dark": ["#111111", "#222222", "#333333"],
                "light": ["#eeeeee", "#dddddd", "#cccccc"]
            }
        })

        // Matching tonal key returns colors.json's exact dark/light arrays.
        compare(page.swatchesFor("/tmp/a.png", true), ["#111111", "#222222", "#333333"])
        compare(page.swatchesFor("/tmp/a.png", false), ["#eeeeee", "#dddddd", "#cccccc"])

        // Switching to monochrome immediately falls back to live synthetic preview from sources.
        store.colorScheme = "monochrome"
        compare(page.swatchesFor("/tmp/a.png", true), Themes.previewForSeed("#2196f3", "monochrome", true))

        // Vibrant dark vs light differ.
        store.colorScheme = "vibrant"
        verify(JSON.stringify(page.swatchesFor("/tmp/a.png", true)) !== JSON.stringify(page.swatchesFor("/tmp/a.png", false)))

        // Preset theme overrides wallpaper swatches with preset dark/light colors.
        store.colorTheme = "nord"
        compare(page.swatchesFor("/tmp/a.png", true), Themes.findPreset("nord").dark)
        compare(page.swatchesFor("/tmp/a.png", false), Themes.findPreset("nord").light)
    }

    function test_thumb_keeps_layer_enabled_so_async_images_load() {
        var page = makePage()
        store.wallpaperSelection = "/tmp/nonexistent-thumb-1.png|/tmp/nonexistent-thumb-2.png"
        store.wallpaper = "/tmp/nonexistent-thumb-1.png"
        var strip = findChild(page, "strip")
        verify(strip !== null)
        tryVerify(function () { return stripChips(strip).length === 2 })
        var chip = stripChips(strip)[0]
        var art = findChild(chip, "thumbArt")
        var effect = findChild(chip, "thumbEffect")
        verify(art !== null)
        verify(effect !== null)
        compare(effect.visible, true)
        compare(art.layer.enabled, true)
    }
}
