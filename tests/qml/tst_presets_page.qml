import QtQuick
import QtTest
import "../../kit"
import "../../kit/presets.js" as Presets
import "../../shell/pages"

// The Presets page writes the look through the same preference keys the rest
// of the window owns, and keeps the saved document in `lookPresets`.
TestCase {
    id: testCase

    name: "PresetsPage"
    when: windowShown
    width: 960
    height: 720

    VitrailPalette {
        id: testPalette
    }

    QtObject {
        id: store

        property string appearance: "dark"
        property string surfaceStyle: "glass"
        property real surfaceOpacity: 0.9
        property int radius: 14
        property int blurStrength: 6
        property int spacing: 12
        property int fontBase: 13
        property string colorScheme: "tonal"
        property real colorContrast: 0
        property string colorTheme: ""
        property string customColorThemes: "[]"
        property string systemColor: ""
        property string wallpaperEffect: "none"
        property string wallpaperTransition: "random"
        property int wallpaperTransitionTime: 1600
        property string wallpaper: "/tmp/picture.png"
        property string wallpaperType: "image"
        property string lockscreenWallpaper: ""
        property string wallpaperLight: ""
        property string lookPresets: "[]"
    }

    Component {
        id: pageComponent

        PresetsPage {
            width: 960
            height: 720
            palette: testPalette
            prefs: store
            strings: ({})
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

    function makePage() {
        var page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        return page
    }

    function test_saving_keeps_the_look_and_the_picture() {
        store.lookPresets = "[]"
        store.appearance = "dark"
        store.radius = 14
        store.wallpaper = "/tmp/picture.png"
        var page = makePage()
        page.draftName = "  Night glass  "
        page.save()
        var saved = Presets.decode(store.lookPresets)
        compare(saved.length, 1)
        compare(saved[0].name, "Night glass")
        compare(saved[0].values.appearance, "dark")
        compare(saved[0].values.radius, 14)
        compare(saved[0].values.wallpaper, "/tmp/picture.png")
        compare(page.draftName, "")
    }

    function test_applying_a_look_writes_every_stored_field() {
        store.lookPresets = "[{\"id\":\"u1\",\"name\":\"Light\",\"values\":{\"appearance\":\"light\",\"radius\":20}}]"
        var page = makePage()
        page.apply(page.saved[0].values)
        compare(store.appearance, "light")
        compare(store.radius, 20)
    }

    function test_renaming_and_removing_a_saved_look() {
        store.lookPresets = "[{\"id\":\"u1\",\"name\":\"Mine\",\"values\":{\"radius\":18}}]"
        var page = makePage()
        page.renaming = "u1"
        page.renameDraft = "Yours"
        page.commitRename()
        var saved = Presets.decode(store.lookPresets)
        compare(saved[0].name, "Yours")
        page.remove("u1")
        compare(Presets.decode(store.lookPresets).length, 0)
    }

    function test_saving_and_applying_preserves_theme_and_transition() {
        store.lookPresets = "[]"
        store.colorTheme = "nord"
        store.wallpaperTransition = "stained"
        store.wallpaperTransitionTime = 2400
        var page = makePage()
        page.draftName = "Nord Stained"
        page.save()

        store.colorTheme = "dracula"
        store.wallpaperTransition = "fade"
        store.wallpaperTransitionTime = 800

        var saved = Presets.decode(store.lookPresets)
        compare(saved.length, 1)
        page.apply(saved[0].values)
        compare(store.colorTheme, "nord")
        compare(store.wallpaperTransition, "stained")
        compare(store.wallpaperTransitionTime, 2400)

        page.apply(page.factory[0].values)
        compare(store.colorTheme, "")
    }
}
