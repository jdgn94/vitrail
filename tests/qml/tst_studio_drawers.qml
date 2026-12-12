import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/layouts.js" as Layouts
import "../../bar/kit"
import "../../bar/kit/presets.js" as Presets

TestCase {
    id: testCase

    name: "StudioDrawers"
    when: windowShown
    visible: true
    width: 1100
    height: 820

    VitrailPalette {
        id: palette
    }

    Component {
        id: styleDrawerComponent

        StudioStyleDrawer {
            height: 760
            strings: ({})
            cacheDir: "/tmp"
            prefs: ({
                wallpaper: "/tmp/one.png",
                wallpaperSelection: "/tmp/one.png|/tmp/two.png",
                lockscreenWallpaper: "/tmp/lock.png",
                appearance: "dark",
                surfaceStyle: "glass",
                colorScheme: "tonal",
                radius: 14,
                surfaceOpacity: 0.9,
                lookPresets: "[]",
                lockscreenSyncWallpaper: true,
                lockscreenVideoPause: true,
                lockscreenPrivacy: false,
                lockscreenBlur: 6,
                lockscreenDim: 0.3,
                aodEnabled: false,
                aodPrivacy: true,
                aodBrightness: 0.7
            })
        }
    }

    Component {
        id: notifDrawerComponent

        StudioNotifOsdDrawer {
            height: 760
            strings: ({})
            monitorName: "DP-1"
            positionsText: "{}"
            panelText: ""
            prefs: ({
                notificationPosition: "top-right",
                notificationMax: 5,
                notificationSnooze: true,
                notificationDnd: false,
                panelSize: 384,
                barEdge: "left",
                osdSize: "md",
                osdKeys: true,
                osdKeyTime: 2000,
                osdHotZone: 5,
                osdStep: 5,
                osdBrightnessStep: 5
            })
        }
    }

    Component {
        id: stripComponent

        StudioEdgeStrip {
            width: 900
            kind: "bar"
            edge: "top"
            barVariant: "docked"
            barDoc: ({
                order: {
                    start: ["launcher", "workspaces"],
                    center: ["clock"],
                    end: ["network", "tray", "power"]
                },
                hidden: [],
                chips: {}
            })
            strings: ({})
        }
    }

    Component {
        id: spyComponent

        SignalSpy {}
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground,
            info: palette.info,
            infoForeground: palette.infoForeground,
            warning: palette.warning,
            warningForeground: palette.warningForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function watch(target, name) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: name })
    }

    function clickCenter(item) {
        verify(item !== null)
        verify(item.visible)
        tryVerify(function () { return item.width > 0 && item.height > 0 }, 1000)
        mouseClick(item, item.width / 2, item.height / 2)
    }

    // --- StudioStyleDrawer --------------------------------------------------

    function test_style_drawer_switches_surfaces_and_busy_overlay() {
        var drawer = createTemporaryObject(styleDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var presetGridCard = findChild(drawer, "studioPresetCard-glass")
        var lockSync = findChild(drawer, "studioLockSyncWall")
        var aodEnable = findChild(drawer, "studioAodEnabled")
        var busyOverlay = findChild(drawer, "studioStyleBusyOverlay")

        verify(presetGridCard !== null && presetGridCard.visible)
        verify(!lockSync.visible)
        verify(!aodEnable.visible)
        verify(!busyOverlay.visible)

        drawer.surface = "lockscreen"
        waitForRendering(drawer)
        verify(!presetGridCard.visible)
        verify(lockSync.visible)
        verify(!aodEnable.visible)

        drawer.surface = "aod"
        waitForRendering(drawer)
        verify(!presetGridCard.visible)
        verify(!lockSync.visible)
        verify(aodEnable.visible)

        drawer.busy = true
        verify(busyOverlay.visible)
        var prefSpy = watch(drawer, "prefChanged")
        mouseClick(busyOverlay, busyOverlay.width / 2, busyOverlay.height / 2)
        compare(prefSpy.count, 0)
    }

    function test_style_drawer_presets_save_apply_and_undo() {
        var drawer = createTemporaryObject(styleDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var prefSpy = watch(drawer, "prefChanged")
        var applySpy = watch(drawer, "presetApplied")
        var undoSpy = watch(drawer, "presetUndoRequested")

        // Undo card hidden without backup
        var undoCard = findChild(drawer, "studioUndoPresetCard")
        verify(undoCard !== null)
        verify(!undoCard.visible)

        // Save current look flow
        var saveCard = findChild(drawer, "studioSavePresetCard")
        var nameField = findChild(drawer, "studioPresetNameField")
        var saveBtn = findChild(drawer, "studioPresetSaveBtn")
        verify(saveCard !== null && saveCard.visible)
        verify(!nameField.visible)

        mouseClick(saveCard, saveCard.width / 2, 24)
        verify(drawer.savingPreset)
        verify(nameField.visible)

        drawer.draftPresetName = "Evening Breeze"
        waitForRendering(drawer)
        clickCenter(saveBtn)

        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "lookPresets")
        var decoded = Presets.decode(prefSpy.signalArguments[0][1])
        compare(decoded.length, 1)
        compare(decoded[0].name, "Evening Breeze")
        verify(!drawer.savingPreset)

        // Apply factory preset
        var charcoalCard = findChild(drawer, "studioPresetCard-charcoal")
        clickCenter(charcoalCard)
        compare(applySpy.count, 1)
        compare(applySpy.signalArguments[0][0].id, "charcoal")

        // Undo card appears with backup
        drawer.lastPresetBackup = ({ appearance: "dark" })
        drawer.lastPresetName = "Charcoal"
        waitForRendering(drawer)
        verify(undoCard.visible)
        clickCenter(undoCard)
        compare(undoSpy.count, 1)
    }

    function test_style_drawer_lockscreen_and_aod_switches() {
        var drawer = createTemporaryObject(styleDrawerComponent, testCase)
        verify(drawer !== null)
        var prefSpy = watch(drawer, "prefChanged")
        var lockWallSpy = watch(drawer, "lockscreenWallpaperPicked")

        drawer.surface = "lockscreen"
        waitForRendering(drawer)

        var syncSwitch = findChild(drawer, "studioLockSyncWall")
        var pauseSwitch = findChild(drawer, "studioLockVideoPause")
        var privacySwitch = findChild(drawer, "studioLockPrivacy")
        var lockStrip = findChild(drawer, "studioLockWallpaperStrip")
        verify(!lockStrip.visible)

        clickCenter(syncSwitch)
        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "lockscreenSyncWallpaper")
        compare(prefSpy.signalArguments[0][1], false)
        waitForRendering(drawer)
        verify(lockStrip.visible)

        var lockTile0 = findChild(drawer, "studioLockWallpaperTile-0")
        clickCenter(lockTile0)
        compare(lockWallSpy.count, 1)

        clickCenter(pauseSwitch)
        compare(prefSpy.signalArguments[1][0], "lockscreenVideoPause")
        compare(prefSpy.signalArguments[1][1], false)

        clickCenter(privacySwitch)
        compare(prefSpy.signalArguments[2][0], "lockscreenPrivacy")
        compare(prefSpy.signalArguments[2][1], true)

        drawer.surface = "aod"
        waitForRendering(drawer)

        var aodEnabled = findChild(drawer, "studioAodEnabled")
        var aodPrivacy = findChild(drawer, "studioAodPrivacy")

        clickCenter(aodEnabled)
        compare(prefSpy.signalArguments[3][0], "aodEnabled")
        compare(prefSpy.signalArguments[3][1], true)

        clickCenter(aodPrivacy)
        compare(prefSpy.signalArguments[4][0], "aodPrivacy")
        compare(prefSpy.signalArguments[4][1], false)
    }

    // --- StudioNotifOsdDrawer -----------------------------------------------

    function test_notif_drawer_corners_panel_widgets_and_osd_edges() {
        var drawer = createTemporaryObject(notifDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var prefSpy = watch(drawer, "prefChanged")
        var posSpy = watch(drawer, "positionChanged")
        var layoutSpy = watch(drawer, "panelLayoutChanged")

        // Corner selector
        var topLeft = findChild(drawer, "studioNotifCorner-top-left")
        var bottomRight = findChild(drawer, "studioNotifCorner-bottom-right")
        clickCenter(topLeft)
        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "notificationPosition")
        compare(prefSpy.signalArguments[0][1], "top-left")

        clickCenter(bottomRight)
        compare(prefSpy.count, 2)
        compare(prefSpy.signalArguments[1][1], "bottom-right")

        // Panel widget toggle & reorder
        var mediaToggle = findChild(drawer, "studioPanelWidgetToggle-media")
        clickCenter(mediaToggle)
        compare(layoutSpy.count, 1)
        var docAfterHide = Layouts.sanitize(layoutSpy.signalArguments[0][0], "panel")
        verify(docAfterHide.hidden.indexOf("media") >= 0)

        var mediaDown = findChild(drawer, "studioPanelWidgetDown-media")
        clickCenter(mediaDown)
        compare(layoutSpy.count, 2)
        var docAfterMove = Layouts.sanitize(layoutSpy.signalArguments[1][0], "panel")
        compare(docAfterMove.order[1], "media")

        // Switch to OSD mode
        drawer.mode = "osd"
        waitForRendering(drawer)

        var osdTop = findChild(drawer, "studioOsdEdge-top")
        var osdLeft = findChild(drawer, "studioOsdEdge-left")
        clickCenter(osdTop)
        compare(posSpy.count, 1)
        compare(posSpy.signalArguments[0][0], "osdEdge")
        compare(posSpy.signalArguments[0][1], "top")

        clickCenter(osdLeft)
        compare(posSpy.count, 2)
        compare(posSpy.signalArguments[1][0], "osdEdge")
        compare(posSpy.signalArguments[1][1], "left")

        var busyOverlay = findChild(drawer, "studioNotifBusyOverlay")
        verify(!busyOverlay.visible)
        drawer.busy = true
        verify(busyOverlay.visible)
    }

    // --- StudioEdgeStrip ----------------------------------------------------

    function test_edge_strip_badges_signals_and_preview_mode() {
        var strip = createTemporaryObject(stripComponent, testCase)
        verify(strip !== null)
        waitForRendering(strip)

        var removeSpy = watch(strip, "removeItem")
        var configSpy = watch(strip, "configureItem")
        var addSpy = watch(strip, "addRequested")

        // Fixed items omit `×` badge; removable items show `×` badge
        verify(!findChild(strip, "studioStripRemove-launcher").visible)
        verify(!findChild(strip, "studioStripRemove-tray").visible)
        verify(!findChild(strip, "studioStripRemove-power").visible)

        var wsRemove = findChild(strip, "studioStripRemove-workspaces")
        var clockItem = findChild(strip, "studioStripItem-clock")
        var addBtn = findChild(strip, "studioStripAdd")
        verify(wsRemove.visible)
        verify(clockItem.visible)
        verify(addBtn.visible)

        clickCenter(wsRemove)
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "workspaces")

        clickCenter(clockItem)
        compare(configSpy.count, 1)
        compare(configSpy.signalArguments[0][0], "clock")

        clickCenter(addBtn)
        compare(addSpy.count, 1)

        // Preview mode hides all edit badges & add pill
        strip.previewMode = true
        waitForRendering(strip)
        verify(!wsRemove.visible)
        verify(!addBtn.visible)
    }

    function test_edge_strip_dock_mode_and_vertical() {
        var strip = createTemporaryObject(stripComponent, testCase, {
            kind: "dock",
            edge: "left",
            width: 64,
            height: 400,
            dockPinned: [
                { id: "firefox", desktop: "firefox.desktop", name: "Firefox", icon: "public" },
                { id: "kitty", desktop: "kitty.desktop", name: "Kitty", icon: "terminal" }
            ]
        })
        verify(strip !== null)
        waitForRendering(strip)

        verify(strip.vertical)
        var removeSpy = watch(strip, "removeItem")
        var configSpy = watch(strip, "configureItem")

        var ffRemove = findChild(strip, "studioStripRemove-firefox")
        var kittyItem = findChild(strip, "studioStripItem-kitty")
        verify(ffRemove.visible)
        verify(kittyItem.visible)

        clickCenter(ffRemove)
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "firefox")

        clickCenter(kittyItem)
        compare(configSpy.count, 1)
        compare(configSpy.signalArguments[0][0], "kitty")
    }
}
