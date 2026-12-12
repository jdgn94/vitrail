import QtQuick
import QtTest
import "../../kit"
import "../../kit/wallpaper.js" as WallpaperTransition
import "../../shell/pages"

TestCase {
    id: testCase

    name: "WallpaperTransitionPreview"
    when: windowShown
    visible: true
    width: 960
    height: 720

    VitrailPalette {
        id: testPalette
    }

    QtObject {
        id: store

        property string wallpaper: ""
        property string wallpaperDir: ""
        property string wallpaperType: "image"
        property string wallpaperSelection: ""
        property int wallpaperInterval: 30
        property string wallpaperOrder: "sequential"
        property string wallpaperEffect: "none"
        property string wallpaperEffectDetail: "normal"
        property bool wallpaperPauseFullscreen: true
        property string wallpaperTransition: "random"
        property int wallpaperTransitionTime: 1600
        property string wallpaperMonitors: ""
        property string wallpaperImport: ""
        property string wallpaperRemove: ""
        property string systemColor: ""
    }

    Component {
        id: pageComponent

        WallpaperPage {
            width: 920
            height: 680
            palette: testPalette
            prefs: store
            strings: ({})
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

    function makePage() {
        store.wallpaperTransition = "random"
        store.wallpaperTransitionTime = 1600
        var page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        waitForRendering(page)
        return page
    }

    function test_test_button_enabled_unless_transition_none() {
        var page = makePage()
        var testBtn = findChild(page, "testTransitionButton")
        verify(testBtn !== null)
        compare(testBtn.enabled, true)

        store.wallpaperTransition = "none"
        compare(testBtn.enabled, false)

        store.wallpaperTransition = "stained"
        compare(testBtn.enabled, true)
    }

    function test_clicking_test_opens_preview_and_replay_cycles_random() {
        var page = makePage()
        store.wallpaperTransition = "stained"
        store.wallpaperTransitionTime = 200

        var testBtn = findChild(page, "testTransitionButton")
        var popup = findChild(page, "transitionPreviewPopup")
        verify(testBtn !== null)
        verify(popup !== null)
        compare(popup.opened, false)

        mouseClick(testBtn)
        tryCompare(popup, "opened", true)
        compare(popup.playingKind, "stained")
        var initialCount = popup.playCount
        verify(initialCount >= 1)

        waitForRendering(popup.contentItem)
        var replayBtn = findChild(popup.contentItem, "replayTransitionButton")
        verify(replayBtn !== null)

        store.wallpaperTransition = "random"
        mouseClick(replayBtn)
        tryCompare(popup, "playCount", initialCount + 1)
        verify(WallpaperTransition.RANDOM_POOL.indexOf(popup.playingKind) >= 0)
    }
}
