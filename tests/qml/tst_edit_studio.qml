import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/desktop/studioSession.js" as StudioSession
import "../../bar/layouts.js" as Layouts
import "../../kit"

// Full-screen Studio Editor tests: multi-surface switching (desktop,
// lockscreen, aod), smooth canvas shift and zero-overlap guarantee when right
// drawers open, pure #000000 AOD canvas, preview mode, global busy lock, and
// undo/redo history.
TestCase {
    id: testCase

    name: "EditStudio"
    when: windowShown
    visible: true
    width: 1280
    height: 820

    VitrailPalette {
        id: palette
    }

    Component {
        id: modeComponent

        DesktopEditMode {
            width: 1240
            height: 780
            monitor: "DP-1"
            screenMonitor: "DP-1"
            screenWidth: 1920
            screenHeight: 1080
            strings: ({})
            fonts: ["Inter", "DejaVu Sans"]
            monitors: [{ name: "DP-1" }, { name: "HDMI-A-1" }]
            dock: ({ enabled: true, edge: "bottom", autohide: false, attached: true,
                     magnify: "planet", magnifyRange: 2, magnifyScale: 1.3,
                     pinned: '[{"id":"firefox","desktop":"firefox.desktop","name":"Firefox","icon":"public"}]',
                     widgets: "[]", notify: true })
            prefs: ({
                wallpaper: "/tmp/wall.png",
                wallpaperSelection: "/tmp/wall.png",
                appearance: "dark",
                surfaceStyle: "glass",
                colorScheme: "tonal",
                radius: 14,
                surfaceOpacity: 0.9,
                lookPresets: "[]",
                lockscreenSyncDesktop: false,
                lockscreenSyncMonitors: true,
                lockscreenSyncWallpaper: true,
                lockscreenPrivacy: false,
                lockscreenBlur: 6,
                lockscreenDim: 0.3,
                aodEnabled: true,
                aodSyncMonitors: true,
                aodPrivacy: true,
                aodBrightness: 0.7,
                notificationPosition: "top-right",
                notificationMax: 5,
                notificationSnooze: true,
                notificationDnd: false,
                panelSize: 384,
                osdSize: "md",
                osdKeys: true,
                screensaverEnabled: false,
                screensaverStyle: "asciiMorph",
                screensaverScope: "static",
                screensaverPalette: "theme",
                screensaverTimeout: 300,
                screensaverSpeed: 1.0,
                screensaverShowClock: true,
                screensaverLockOnWake: false
            })
            onSurfaceSelected: function (key) { surface = key }
            onTabSelected: function (key) { tab = key }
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

    function makeMode(extra) {
        var props = Object.assign({ active: true }, extra || ({}))
        var mode = createTemporaryObject(modeComponent, testCase, props)
        verify(mode !== null)
        tryCompare(mode, "progress", 1, 1000)
        waitForRendering(mode)
        return mode
    }

    function watch(target, signalName) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: signalName })
    }

    function clickItem(item) {
        verify(item !== null)
        verify(item.visible)
        mouseClick(item, item.width / 2, item.height / 2)
    }

    function test_surface_switching_and_aod_pure_black_canvas() {
        var mode = makeMode()
        var surfaceSpy = watch(mode, "surfaceSelected")

        var topBar = findChild(mode, "studioTopBar")
        var canvasBg = findChild(mode, "studioCanvasBg")
        var liveBar = findChild(mode, "studioLiveBar")
        var liveDock = findChild(mode, "studioLiveDock")
        verify(topBar !== null && topBar.visible)
        verify(canvasBg !== null)
        verify(liveBar !== null && liveBar.visible)
        verify(liveDock !== null && liveDock.visible)
        compare(mode.surface, "desktop")

        // Switch to lockscreen via top bar surface pill
        var lockBtn = findChild(topBar, "studioSurface-lockscreen")
        clickItem(lockBtn)
        compare(surfaceSpy.count, 1)
        compare(surfaceSpy.signalArguments[0][0], "lockscreen")
        compare(mode.surface, "lockscreen")
        waitForRendering(mode)
        verify(!liveBar.visible)
        verify(!liveDock.visible)

        // Switch to AOD and verify pure #000000 canvas fill
        var aodBtn = findChild(topBar, "studioSurface-aod")
        clickItem(aodBtn)
        compare(surfaceSpy.count, 2)
        compare(surfaceSpy.signalArguments[1][0], "aod")
        compare(mode.surface, "aod")
        waitForRendering(mode)
        verify(Qt.colorEqual(canvasBg.color, "#000000"))

        // Switch back to desktop
        var desktopBtn = findChild(topBar, "studioSurface-desktop")
        clickItem(desktopBtn)
        compare(mode.surface, "desktop")
        waitForRendering(mode)
        verify(liveBar.visible)
        verify(liveDock.visible)
    }

    function test_right_drawers_shift_canvas_left_with_zero_overlap() {
        var mode = makeMode()
        var topBar = findChild(mode, "studioTopBar")
        var desktopFrame = findChild(mode, "studioDesktopFrame")
        var widgetsDrawer = findChild(mode, "studioWidgetsDrawer")
        var barDrawer = findChild(mode, "studioBarDrawer")
        var dockDrawer = findChild(mode, "studioDockDrawer")
        var styleDrawer = findChild(mode, "studioStyleDrawer")
        var notifOsdDrawer = findChild(mode, "studioNotifOsdDrawer")
        verify(desktopFrame !== null)
        verify(widgetsDrawer !== null)
        verify(barDrawer !== null)
        verify(dockDrawer !== null)
        verify(styleDrawer !== null)
        verify(notifOsdDrawer !== null)

        var baseGlobal = desktopFrame.mapToItem(mode, 0, 0)
        var initialRight = baseGlobal.x + desktopFrame.width

        var tools = [
            { key: "widgets", drawer: widgetsDrawer },
            { key: "bar", drawer: barDrawer },
            { key: "dock", drawer: dockDrawer },
            { key: "notifications", drawer: notifOsdDrawer },
            { key: "osd", drawer: notifOsdDrawer },
            { key: "style", drawer: styleDrawer }
        ]

        for (var i = 0; i < tools.length; i++) {
            var spec = tools[i]
            clickItem(findChild(topBar, "studioTool-" + spec.key))
            compare(mode.tab, "desktop")
            compare(mode.studioTool, spec.key)
            tryVerify(function () {
                var pos = desktopFrame.mapToItem(mode, 0, 0)
                return spec.drawer.visible && spec.drawer.opacity === 1
                       && pos.x + desktopFrame.width <= spec.drawer.x
            }, 1500)
            var frameGlobal = desktopFrame.mapToItem(mode, 0, 0)
            compare(spec.drawer.width, 344)
            verify(frameGlobal.x + desktopFrame.width <= spec.drawer.x,
                   spec.key + " canvas overlaps drawer")
            verify(desktopFrame.x + desktopFrame.width <= spec.drawer.x)
            verify(frameGlobal.x + desktopFrame.width < initialRight)
            verify(topBar.y + topBar.height <= spec.drawer.y,
                   spec.key + " topBar overlaps drawer")

            if (spec.key === "notifications") {
                verify(findChild(mode, "studioNotifToastPreview").visible)
                verify(findChild(mode, "studioNotifPanelPreview").visible)
            } else if (spec.key === "osd") {
                verify(findChild(mode, "studioOsdPreview").visible)
            }
        }
    }

    function test_right_edge_bar_and_dock_never_overlap_right_drawers() {
        var mode = makeMode({
            bar: ({ edge: "right", style: "docked", trayStyle: "inline", batteryChip: true,
                    bluetoothChip: true, keyboard: true, dragReorder: true, screens: "primary",
                    opacityFollow: true, opacity: 0.9, size: 36 }),
            dock: ({ enabled: true, edge: "right", autohide: false, attached: true,
                     magnify: "planet", magnifyRange: 2, magnifyScale: 1.3,
                     pinned: '[{"id":"firefox","desktop":"firefox.desktop","name":"Firefox","icon":"public"}]',
                     widgets: "[]", notify: true })
        })
        var topBar = findChild(mode, "studioTopBar")
        var desktopFrame = findChild(mode, "studioDesktopFrame")
        var liveBar = findChild(mode, "studioLiveBar")
        var liveDock = findChild(mode, "studioLiveDock")
        var barDrawer = findChild(mode, "studioBarDrawer")

        verify(liveBar.visible && liveDock.visible)
        verify(liveDock.x + liveDock.width <= liveBar.x)

        clickItem(findChild(topBar, "studioTool-bar"))
        tryVerify(function () {
            var pos = desktopFrame.mapToItem(mode, 0, 0)
            return barDrawer.visible && barDrawer.opacity === 1
                   && pos.x + desktopFrame.width <= barDrawer.x
        }, 1500)

        var pos = desktopFrame.mapToItem(mode, 0, 0)
        verify(pos.x + desktopFrame.width <= barDrawer.x)
        verify(barDrawer.x + barDrawer.width <= liveDock.x)
        verify(barDrawer.x + barDrawer.width <= liveBar.x)
        verify(topBar.y + topBar.height <= barDrawer.y)
    }

    function test_select_widget_opens_widgets_drawer_and_bar_item_opens_element_dialog() {
        var mode = makeMode()
        mode.addWidget("clock")
        waitForRendering(mode)

        var widgetsDrawer = findChild(mode, "studioWidgetsDrawer")
        mode.selectWidget("clock")
        compare(mode.selection, "clock")
        compare(mode.studioTool, "widgets")
        tryCompare(widgetsDrawer, "opacity", 1, 1000)

        var liveBar = findChild(mode, "studioLiveBar")
        var dialog = findChild(mode, "studioElementDialog")
        verify(dialog !== null)
        verify(!dialog.visible)

        liveBar.configureItem("clock")
        waitForRendering(mode)
        compare(mode.tab, "desktop")
        compare(mode.studioTool, "bar")
        compare(dialog.visible, true)
        compare(dialog.elementId, "clock")

        clickItem(findChild(dialog, "elementDialogClose"))
        compare(dialog.visible, false)
    }

    function test_clicking_a_placed_widget_opens_widgets_drawer_and_inspector() {
        var mode = makeMode({
            layoutText: "",
            studioTool: "style",
            selection: ""
        })
        mode.addWidget("clock")
        mode.addWidget("weather")
        mode.selection = ""
        mode.studioTool = "style"
        waitForRendering(mode)

        var widgetsDrawer = findChild(mode, "studioWidgetsDrawer")
        var inspector = findChild(mode, "studioWidgetInspector")
        var scroller = findChild(widgetsDrawer, "studioWidgetsScroller")
        var clockCard = findChild(mode, "desktopEditWidget.clock")
        var weatherCard = findChild(mode, "desktopEditWidget.weather")
        verify(widgetsDrawer !== null)
        verify(inspector !== null)
        verify(scroller !== null)
        verify(clockCard !== null)
        verify(weatherCard !== null)
        verify(!widgetsDrawer.visible)

        // Real pointer click on clock widget switches from Style drawer to Widgets drawer
        mouseClick(clockCard, clockCard.width / 2, clockCard.height / 2)
        wait(300)

        compare(mode.selection, "clock")
        compare(mode.studioTool, "widgets")
        verify(widgetsDrawer.visible)
        verify(inspector.visible)

        // Scroll drawer down into catalog, then click weather widget
        scroller.contentY = Math.max(80, scroller.contentHeight - scroller.height)
        waitForRendering(mode)
        verify(scroller.contentY > 0)

        mouseClick(weatherCard, weatherCard.width / 2, weatherCard.height / 2)
        wait(150)

        compare(mode.selection, "weather")
        compare(mode.studioTool, "widgets")
        verify(inspector.visible)
        compare(scroller.contentY, 0)
    }

    function test_edge_strip_all_8_bar_variants_and_dock_attached_vs_floating() {
        var strip = createTemporaryObject(stripComponent, testCase)
        verify(strip !== null)
        waitForRendering(strip)

        var fullSurface = findChild(strip, "studioStripBarSurface")
        var startIsland = findChild(strip, "studioStripIsland-start")
        var centerIsland = findChild(strip, "studioStripIsland-center")
        var endIsland = findChild(strip, "studioStripIsland-end")
        var centeredIsland = findChild(strip, "studioStripCenteredIsland")
        var startGroup = findChild(strip, "studioStripGroup-start")
        var centerGroup = findChild(strip, "studioStripGroup-center")
        var endGroup = findChild(strip, "studioStripGroup-end")

        // 1. docked (full strip, radius 0, spread)
        strip.barVariant = "docked"
        waitForRendering(strip)
        verify(fullSurface.visible)
        verify(!startIsland.visible && !centerIsland.visible && !endIsland.visible)
        verify(!centeredIsland.visible)
        compare(fullSurface.radius, 0)
        verify(startGroup.x < centerGroup.x && centerGroup.x < endGroup.x)

        // 2. floating (full strip, radius VitrailTokens.radius, spread)
        strip.barVariant = "floating"
        waitForRendering(strip)
        verify(fullSurface.visible)
        compare(fullSurface.radius, VitrailTokens.radius)
        verify(startGroup.x < centerGroup.x && centerGroup.x < endGroup.x)

        // 3. islands (3 separate islands, top edge flush -> top corners 0, bottom corners radius)
        strip.barVariant = "islands"
        waitForRendering(strip)
        verify(!fullSurface.visible)
        verify(startIsland.visible && centerIsland.visible && endIsland.visible)
        verify(!centeredIsland.visible)
        compare(startIsland.topLeftRadius, 0)
        compare(startIsland.topRightRadius, 0)
        compare(startIsland.bottomLeftRadius, VitrailTokens.radius)
        compare(startIsland.bottomRightRadius, VitrailTokens.radius)

        // 4. floatingIslands (3 separate islands, all 4 corners radius)
        strip.barVariant = "floatingIslands"
        waitForRendering(strip)
        verify(!fullSurface.visible)
        verify(startIsland.visible && centerIsland.visible && endIsland.visible)
        compare(startIsland.topLeftRadius, VitrailTokens.radius)
        compare(startIsland.bottomRightRadius, VitrailTokens.radius)

        // 5. centeredStrip (full strip, radius 0, groups clustered in center)
        strip.barVariant = "centeredStrip"
        waitForRendering(strip)
        verify(fullSurface.visible)
        compare(fullSurface.radius, 0)
        verify(Math.abs((startGroup.x + startGroup.width + strip.itemGap) - centerGroup.x) <= 1)
        verify(Math.abs((centerGroup.x + centerGroup.width + strip.itemGap) - endGroup.x) <= 1)

        // 6. floatingCenteredStrip (full strip, radius VitrailTokens.radius, clustered)
        strip.barVariant = "floatingCenteredStrip"
        waitForRendering(strip)
        verify(fullSurface.visible)
        compare(fullSurface.radius, VitrailTokens.radius)
        verify(Math.abs((startGroup.x + startGroup.width + strip.itemGap) - centerGroup.x) <= 1)

        // 7. centeredIsland (single centered island, edge corners 0)
        strip.barVariant = "centeredIsland"
        waitForRendering(strip)
        verify(!fullSurface.visible)
        verify(!startIsland.visible && !centerIsland.visible && !endIsland.visible)
        verify(centeredIsland.visible)
        compare(centeredIsland.topLeftRadius, 0)
        compare(centeredIsland.topRightRadius, 0)
        compare(centeredIsland.bottomLeftRadius, VitrailTokens.radius)
        compare(centeredIsland.bottomRightRadius, VitrailTokens.radius)

        // 8. floatingCenteredIsland (single centered island, all 4 corners radius)
        strip.barVariant = "floatingCenteredIsland"
        waitForRendering(strip)
        verify(centeredIsland.visible)
        compare(centeredIsland.topLeftRadius, VitrailTokens.radius)
        compare(centeredIsland.bottomRightRadius, VitrailTokens.radius)

        // Dock attached vs floating on liveDock inside Studio
        var mode = makeMode({
            dock: ({ enabled: true, edge: "bottom", autohide: false, attached: true,
                     magnify: "planet", magnifyRange: 2, magnifyScale: 1.3,
                     pinned: '[{"id":"firefox","desktop":"firefox.desktop","name":"Firefox","icon":"public"}]',
                     widgets: "[]", notify: true })
        })
        var liveDock = findChild(mode, "studioLiveDock")
        var dockSurface = findChild(liveDock, "studioStripDockSurface")
        verify(dockSurface !== null)
        compare(dockSurface.bottomLeftRadius, 0)
        compare(dockSurface.bottomRightRadius, 0)
        compare(dockSurface.topLeftRadius, VitrailTokens.radius)
        compare(dockSurface.topRightRadius, VitrailTokens.radius)
        compare(liveDock.y + liveDock.height, mode.height)

        mode.dock = ({ enabled: true, edge: "bottom", autohide: false, attached: false,
                       magnify: "planet", magnifyRange: 2, magnifyScale: 1.3,
                       pinned: '[{"id":"firefox","desktop":"firefox.desktop","name":"Firefox","icon":"public"}]',
                       widgets: "[]", notify: true })
        waitForRendering(mode)
        compare(dockSurface.bottomLeftRadius, VitrailTokens.radius)
        compare(dockSurface.bottomRightRadius, VitrailTokens.radius)
        compare(liveDock.y + liveDock.height, mode.height - VitrailTokens.gap("md"))
    }

    function test_preview_button_removed_and_space_does_not_hide_chrome() {
        var mode = makeMode()
        mode.addWidget("clock")
        waitForRendering(mode)

        var topBar = findChild(mode, "studioTopBar")
        var styleDrawer = findChild(mode, "studioStyleDrawer")
        var cancelBtn = findChild(topBar, "studioCancelBtn")
        var doneBtn = findChild(topBar, "studioDoneBtn")

        verify(findChild(topBar, "studioPreviewBtn") === null)
        verify(cancelBtn !== null)
        verify(doneBtn !== null)
        var cancelPos = cancelBtn.mapToItem(topBar, 0, 0)
        var donePos = doneBtn.mapToItem(topBar, 0, 0)
        verify(cancelPos.x + cancelBtn.width <= donePos.x)

        clickItem(findChild(topBar, "studioTool-style"))
        tryCompare(styleDrawer, "opacity", 1, 1000)

        mode.forceActiveFocus()
        keyPress(Qt.Key_Space)
        waitForRendering(mode)

        verify(topBar.visible)
        verify(styleDrawer.visible)
    }

    function test_escape_and_confirm_modal_cancel_vs_apply_flow() {
        var mode = makeMode()
        var finishedSpy = watch(mode, "finished")
        var cancelledSpy = watch(mode, "cancelled")

        var topBar = findChild(mode, "studioTopBar")
        var styleDrawer = findChild(mode, "studioStyleDrawer")
        var dialog = findChild(mode, "studioConfirmDialog")
        verify(dialog !== null)
        compare(dialog.open, false)

        // Open a right drawer (Style) and verify Escape still opens cancel confirmation
        clickItem(findChild(topBar, "studioTool-style"))
        tryCompare(styleDrawer, "opacity", 1, 1000)

        mode.forceActiveFocus()
        keyPress(Qt.Key_Escape)
        compare(mode.confirmMode, "cancel")
        compare(dialog.open, true)
        compare(dialog.mode, "cancel")
        compare(cancelledSpy.count, 0)
        compare(finishedSpy.count, 0)
        tryCompare(dialog, "opacity", 1, 1000)

        // Pressing Escape again dismisses modal without closing Studio
        keyPress(Qt.Key_Escape)
        compare(mode.confirmMode, "")
        compare(dialog.open, false)
        compare(cancelledSpy.count, 0)
        compare(finishedSpy.count, 0)

        // Re-open cancel confirmation with Escape and accept -> emits cancelled() only
        keyPress(Qt.Key_Escape)
        compare(mode.confirmMode, "cancel")
        tryCompare(dialog, "opacity", 1, 1000)
        clickItem(findChild(dialog, "studioConfirmAccept"))
        compare(cancelledSpy.count, 1)
        compare(finishedSpy.count, 0)
        compare(mode.confirmMode, "")

        // Clicking Done opens apply confirmation; Keep editing keeps Studio open
        clickItem(findChild(topBar, "studioDoneBtn"))
        compare(mode.confirmMode, "apply")
        compare(dialog.open, true)
        compare(dialog.mode, "apply")
        tryCompare(dialog, "opacity", 1, 1000)
        clickItem(findChild(dialog, "studioConfirmBack"))
        compare(mode.confirmMode, "")
        compare(dialog.open, false)
        compare(finishedSpy.count, 0)
        compare(cancelledSpy.count, 1)

        // Clicking Done again and accepting emits finished() only
        clickItem(findChild(topBar, "studioDoneBtn"))
        tryCompare(dialog, "opacity", 1, 1000)
        clickItem(findChild(dialog, "studioConfirmAccept"))
        compare(finishedSpy.count, 1)
        compare(cancelledSpy.count, 1)
        compare(mode.confirmMode, "")
    }

    function test_studio_session_snapshot_and_diff_restore() {
        var original = {
            appearance: "dark",
            radius: 14,
            barEdge: "left",
            wallpaper: "/tmp/a.png"
        }
        var snap = StudioSession.cloneSnapshot(original)
        compare(snap.appearance, "dark")
        compare(snap.radius, "14")
        compare(snap.barEdge, "left")
        compare(snap.wallpaper, "/tmp/a.png")

        original.appearance = "light"
        compare(snap.appearance, "dark")

        var currentPrefs = {
            appearance: "light",          // modified
            radius: "14",                 // untouched & unchanged
            barEdge: "left",              // unchanged in currentPrefs, but marked touched
            wallpaper: "/tmp/a.png",      // unchanged
            extraKey: "addedValue"        // newly added during session
        }
        var touched = {
            barEdge: true,
            neverExisted: true
        }
        var diff = StudioSession.diffToRestore(snap, currentPrefs, touched)
        compare(diff, [
            { key: "appearance", value: "dark" },
            { key: "barEdge", value: "left" },
            { key: "extraKey", value: "" },
            { key: "neverExisted", value: "" }
        ])
    }

    function test_busy_lock_shows_global_overlay_and_blocks_edits() {
        var mode = makeMode()
        var layoutSpy = watch(mode, "layoutChanged")
        var busyOverlay = findChild(mode, "studioGlobalBusy")
        verify(busyOverlay !== null)
        verify(!busyOverlay.visible)

        mode.busy = true
        waitForRendering(mode)
        verify(busyOverlay.visible)

        // Edits via API and UI are blocked while busy
        mode.addWidget("clock")
        compare(mode.placed.length, 0)
        compare(layoutSpy.count, 0)

        mouseClick(busyOverlay, busyOverlay.width / 2, busyOverlay.height / 2)
        compare(layoutSpy.count, 0)

        mode.busy = false
        waitForRendering(mode)
        verify(!busyOverlay.visible)
        mode.addWidget("clock")
        compare(mode.placed.length, 1)
        compare(layoutSpy.count, 1)
    }

    function test_undo_and_redo_revert_and_reapply_widget_changes() {
        var mode = makeMode({ layoutText: "" })
        var layoutSpy = watch(mode, "layoutChanged")

        compare(mode.canUndo, false)
        compare(mode.canRedo, false)

        mode.addWidget("clock")
        compare(mode.placed.length, 1)
        compare(mode.canUndo, true)
        compare(mode.canRedo, false)

        mode.moveWidget("clock", 100, 120, 200, 80, 1000, 600)
        compare(mode.placed[0].x, 0.1)
        compare(mode.placed[0].y, 0.2)
        compare(mode.canUndo, true)

        // Undo move
        mode.undo()
        compare(mode.placed.length, 1)
        compare(mode.placed[0].x, 0.5)
        compare(mode.canUndo, true)
        compare(mode.canRedo, true)

        // Undo add
        mode.undo()
        compare(mode.placed.length, 0)
        compare(mode.canUndo, false)
        compare(mode.canRedo, true)

        // Redo add & move
        mode.redo()
        compare(mode.placed.length, 1)
        compare(mode.placed[0].x, 0.5)
        mode.redo()
        compare(mode.placed[0].x, 0.1)
        compare(mode.placed[0].y, 0.2)
        compare(mode.canRedo, false)
        verify(layoutSpy.count >= 6)
    }

    function test_right_drawer_is_vertically_centered_with_desktop_preview() {
        var mode = makeMode()
        var topBar = findChild(mode, "studioTopBar")
        var desktopFrame = findChild(mode, "studioDesktopFrame")
        var tools = [
            { key: "style", drawer: findChild(mode, "studioStyleDrawer") },
            { key: "bar", drawer: findChild(mode, "studioBarDrawer") },
            { key: "widgets", drawer: findChild(mode, "studioWidgetsDrawer") },
            { key: "dock", drawer: findChild(mode, "studioDockDrawer") }
        ]

        for (var i = 0; i < tools.length; i++) {
            var spec = tools[i]
            verify(spec.drawer !== null)
            clickItem(findChild(topBar, "studioTool-" + spec.key))
            tryVerify(function () {
                var pos = desktopFrame.mapToItem(mode, 0, 0)
                var dCenter = spec.drawer.y + spec.drawer.height / 2
                var fCenter = pos.y + desktopFrame.height / 2
                return spec.drawer.visible && spec.drawer.opacity === 1
                       && pos.x + desktopFrame.width <= spec.drawer.x
                       && Math.abs(dCenter - fCenter) <= 8
            }, 1500)

            var frameGlobal = desktopFrame.mapToItem(mode, 0, 0)
            var drawerCenterY = spec.drawer.y + spec.drawer.height / 2
            var desktopCenterY = frameGlobal.y + desktopFrame.height / 2
            verify(Math.abs(drawerCenterY - desktopCenterY) <= 8,
                   spec.key + " drawerCenterY=" + drawerCenterY + " desktopCenterY=" + desktopCenterY)
            verify(spec.drawer.y >= topBar.y + topBar.height,
                   spec.key + " drawer overlaps topBar")
            verify(frameGlobal.x + desktopFrame.width <= spec.drawer.x,
                   spec.key + " desktopFrame overlaps drawer")
            verify(desktopFrame.x + desktopFrame.width <= spec.drawer.x)
        }
    }

    function test_widgets_can_be_freely_resized_width_and_height_independently() {
        var mode = makeMode({ layoutText: "" })
        var layoutSpy = watch(mode, "layoutChanged")

        mode.addWidget("weather")
        waitForRendering(mode)
        mode.selectWidget("weather")

        var desktopFrame = findChild(mode, "studioDesktopFrame")
        var widgetsDrawer = findChild(mode, "studioWidgetsDrawer")
        var placedCard = findChild(mode, "desktopEditWidget.weather")
        verify(desktopFrame !== null)
        verify(widgetsDrawer !== null)
        verify(placedCard !== null)

        tryVerify(function () {
            var pos = desktopFrame.mapToItem(mode, 0, 0)
            return widgetsDrawer.visible && widgetsDrawer.opacity === 1
                   && pos.x + desktopFrame.width <= widgetsDrawer.x
        }, 1500)
        wait(250)
        waitForRendering(mode)

        var handleBR = findChild(placedCard, "desktopResizeHandle")
        var handleR = findChild(placedCard, "desktopResizeRight")
        var handleB = findChild(placedCard, "desktopResizeBottom")
        var handleL = findChild(placedCard, "desktopResizeLeft")
        var handleT = findChild(placedCard, "desktopResizeTop")
        verify(handleBR !== null && handleBR.visible)
        verify(handleR !== null && handleR.visible)
        verify(handleB !== null && handleB.visible)
        verify(handleL !== null && handleL.visible)
        verify(handleT !== null && handleT.visible)

        var defaultRatio = placedCard.width / Math.max(1, placedCard.height)

        mode.setDimensions("weather", 420, 260)
        waitForRendering(mode)

        var expectedW = Math.min(desktopFrame.width, Math.max(48, Math.round(420 * desktopFrame.desktopScale)))
        var expectedH = Math.min(desktopFrame.height, Math.max(40, Math.round(260 * desktopFrame.desktopScale)))
        compare(placedCard.width, expectedW)
        compare(placedCard.height, expectedH)
        verify(Math.abs((placedCard.width / placedCard.height) - (420 / 260)) < 0.05)

        var docWidgets = Layouts.effective(
            layoutSpy.signalArguments[layoutSpy.count - 1][1],
            "DP-1", null, "desktop", mode.sync).widgets
        compare(docWidgets[0].w, 420)
        compare(docWidgets[0].h, 260)

        // Tall & narrow independent aspect ratio (different from uniform scale)
        mode.setDimensions("weather", 200, 400)
        waitForRendering(mode)
        expectedW = Math.min(desktopFrame.width, Math.max(48, Math.round(200 * desktopFrame.desktopScale)))
        expectedH = Math.min(desktopFrame.height, Math.max(40, Math.round(400 * desktopFrame.desktopScale)))
        compare(placedCard.width, expectedW)
        compare(placedCard.height, expectedH)
        verify(placedCard.height > placedCard.width)
        verify(Math.abs((placedCard.width / placedCard.height) - defaultRatio) > 0.2)

        // Atomic position + free dimensions
        mode.setFreeGeometry("weather", 80, 60, 180, 110, desktopFrame.width, desktopFrame.height)
        waitForRendering(mode)
        var afterFree = Layouts.effective(
            layoutSpy.signalArguments[layoutSpy.count - 1][1],
            "DP-1", null, "desktop", mode.sync).widgets
        compare(afterFree[0].w, Math.round(180 / Math.max(0.1, desktopFrame.desktopScale)))
        compare(afterFree[0].h, Math.round(110 / Math.max(0.1, desktopFrame.desktopScale)))
        verify(Math.abs(afterFree[0].x - (80 / desktopFrame.width)) < 0.01)
        verify(Math.abs(afterFree[0].y - (60 / desktopFrame.height)) < 0.01)
    }

    function test_right_drawer_emerges_from_behind_desktop_preview_and_sits_close() {
        var sizes = [
            { width: 1240, height: 780 },
            { width: 1600, height: 900 }
        ]
        for (var s = 0; s < sizes.length; s++) {
            var mode = makeMode(sizes[s])
            var topBar = findChild(mode, "studioTopBar")
            var workspaceArea = findChild(mode, "studioWorkspaceArea")
            var desktopFrame = findChild(mode, "studioDesktopFrame")
            verify(topBar !== null)
            verify(workspaceArea !== null)
            verify(desktopFrame !== null)

            var drawers = [
                findChild(mode, "studioWidgetsDrawer"),
                findChild(mode, "studioBarDrawer"),
                findChild(mode, "studioDockDrawer"),
                findChild(mode, "studioStyleDrawer"),
                findChild(mode, "studioNotifOsdDrawer"),
                findChild(mode, "studioScreensaverDrawer")
            ]

            var closedFrameGlobal = desktopFrame.mapToItem(mode, 0, 0)
            for (var d = 0; d < drawers.length; d++) {
                var drawerItem = drawers[d]
                verify(drawerItem !== null)
                verify(drawerItem.z < workspaceArea.z,
                       drawerItem.objectName + " z=" + drawerItem.z + " must be < workspaceArea.z=" + workspaceArea.z)
                verify(drawerItem.x >= closedFrameGlobal.x,
                       drawerItem.objectName + " closed x=" + drawerItem.x + " < frameGlobal.x=" + closedFrameGlobal.x)
                verify(drawerItem.x + drawerItem.width <= closedFrameGlobal.x + desktopFrame.width,
                       drawerItem.objectName + " closed right edge exceeds frameGlobal right")
            }

            var tools = [
                { key: "dock", drawer: findChild(mode, "studioDockDrawer") },
                { key: "style", drawer: findChild(mode, "studioStyleDrawer") }
            ]
            for (var t = 0; t < tools.length; t++) {
                var spec = tools[t]
                clickItem(findChild(topBar, "studioTool-" + spec.key))
                tryVerify(function () {
                    return spec.drawer.slideProgress === 1 && spec.drawer.visible && spec.drawer.opacity === 1
                }, 1500)
                waitForRendering(mode)

                var frameGlobal = desktopFrame.mapToItem(mode, 0, 0)
                var gapToPreview = spec.drawer.x - (frameGlobal.x + desktopFrame.width)
                verify(Math.abs(gapToPreview - VitrailTokens.gap("md")) <= 2,
                       sizes[s].width + " " + spec.key + " gapToPreview=" + gapToPreview)

                var leftMargin = frameGlobal.x - workspaceArea.x
                var rightEdgeLimit = mode.width - mode.rightReservedWidth - VitrailTokens.gap("md")
                var rightMargin = rightEdgeLimit - (spec.drawer.x + spec.drawer.width)
                verify(Math.abs(leftMargin - rightMargin) <= 4,
                       sizes[s].width + " " + spec.key + " leftMargin=" + leftMargin + " rightMargin=" + rightMargin)

                verify(spec.drawer.y >= topBar.y + topBar.height,
                       spec.key + " overlaps topBar")
                verify(spec.drawer.x >= frameGlobal.x + desktopFrame.width,
                       spec.key + " overlaps desktopFrame")
                verify(spec.drawer.x + spec.drawer.width <= mode.width - mode.rightReservedWidth,
                       spec.key + " overlaps right edge strips")
            }
        }
    }

    function clickSegment(seg, index) {
        verify(seg !== null)
        verify(seg.visible)
        tryVerify(function () { return seg.width > 0 && seg.height > 0 }, 1000)
        var flick = seg.children[0]
        var row = flick.contentItem.children[1]
        var items = []
        for (var i = 0; i < row.children.length; i++) {
            var child = row.children[i]
            if (child && child.hasOwnProperty("modelData"))
                items.push(child)
        }
        verify(index >= 0 && index < items.length)
        var target = items[index]
        if (flick.contentWidth > flick.width) {
            var desiredX = flick.contentX
            if (target.x < desiredX)
                desiredX = target.x
            else if (target.x + target.width > desiredX + flick.width)
                desiredX = target.x + target.width - flick.width
            desiredX = Math.max(0, Math.min(flick.contentWidth - flick.width, desiredX))
            flick.contentX = desiredX
            tryVerify(function () { return Math.abs(flick.contentX - desiredX) <= 1 }, 1000)
        }
        clickItem(target)
    }

    function scrollIntoView(scroller, item) {
        verify(scroller !== null)
        verify(item !== null)
        var pos = item.mapToItem(scroller.contentItem, 0, 0)
        var maxY = Math.max(0, scroller.contentHeight - scroller.height)
        scroller.contentY = Math.max(0, Math.min(maxY, pos.y - Math.max(0, (scroller.height - item.height) / 2)))
        waitForRendering(scroller)
    }

    function test_screensaver_surface_opens_drawer_and_updates_live_preview() {
        var mode = makeMode()
        var surfaceSpy = watch(mode, "surfaceSelected")
        var prefSpy = watch(mode, "prefChanged")

        var topBar = findChild(mode, "studioTopBar")
        var desktopFrame = findChild(mode, "studioDesktopFrame")
        var liveBar = findChild(mode, "studioLiveBar")
        var liveDock = findChild(mode, "studioLiveDock")
        var ssBtn = findChild(topBar, "studioSurface-screensaver")
        verify(ssBtn !== null)

        clickItem(ssBtn)
        compare(surfaceSpy.count, 1)
        compare(surfaceSpy.signalArguments[0][0], "screensaver")
        compare(mode.surface, "screensaver")
        compare(mode.studioTool, "screensaver")

        var preview = findChild(mode, "studioScreensaverPreview")
        var drawer = findChild(mode, "studioScreensaverDrawer")
        verify(preview !== null)
        verify(drawer !== null)

        tryVerify(function () {
            var pos = desktopFrame.mapToItem(mode, 0, 0)
            return drawer.visible && drawer.opacity === 1
                   && drawer.slideProgress === 1
                   && pos.x + desktopFrame.width <= drawer.x
        }, 1500)
        waitForRendering(mode)

        verify(!liveBar.visible)
        verify(!liveDock.visible)
        verify(preview.visible)
        verify(preview.active)
        compare(preview.style, "asciiMorph")
        compare(preview.paletteMode, "theme")
        compare(preview.speed, 1.0)
        compare(preview.showClock, true)

        var frameGlobal = desktopFrame.mapToItem(mode, 0, 0)
        compare(drawer.width, 344)
        verify(frameGlobal.x + desktopFrame.width <= drawer.x,
               "screensaver canvas overlaps drawer")
        verify(topBar.y + topBar.height <= drawer.y,
               "topBar overlaps screensaver drawer")

        var scroller = findChild(drawer, "studioScreensaverScroller")
        verify(scroller !== null)

        // Style tile click updates live preview & emits prefChanged
        var rainTile = findChild(drawer, "studioScreensaverStyle-rainPuddle")
        scrollIntoView(scroller, rainTile)
        clickItem(rainTile)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverStyle")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], "rainPuddle")
        compare(preview.style, "rainPuddle")

        // Color palette change updates live preview & emits prefChanged
        var paletteSeg = findChild(drawer, "studioScreensaverPalette")
        scrollIntoView(scroller, paletteSeg)
        clickSegment(paletteSeg, 2)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverPalette")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], "vivid")
        compare(preview.paletteMode, "vivid")

        // Enable switch emits prefChanged
        var enableSwitch = findChild(drawer, "studioScreensaverEnabled")
        scrollIntoView(scroller, enableSwitch)
        clickItem(enableSwitch)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverEnabled")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], true)

        // Show clock switch emits prefChanged and updates preview
        var showClockSwitch = findChild(drawer, "studioScreensaverShowClock")
        scrollIntoView(scroller, showClockSwitch)
        clickItem(showClockSwitch)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverShowClock")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], false)
        compare(preview.showClock, false)

        // Monitor scope segmented control emits prefChanged
        var scopeSeg = findChild(drawer, "studioScreensaverScope")
        scrollIntoView(scroller, scopeSeg)
        clickSegment(scopeSeg, 1)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverScope")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], "all")
        compare(topBar.synced, true)

        // TopBar sync button toggles screensaverScope back to "static"
        clickItem(findChild(topBar, "studioSyncBtn"))
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverScope")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], "static")
        compare(topBar.synced, false)

        // Lock on wake switch emits prefChanged
        var lockOnWakeSwitch = findChild(drawer, "studioScreensaverLockOnWake")
        scrollIntoView(scroller, lockOnWakeSwitch)
        clickItem(lockOnWakeSwitch)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "screensaverLockOnWake")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], true)

        // Close button closes drawer; tool button re-opens it
        clickItem(findChild(drawer, "studioScreensaverClose"))
        compare(mode.studioTool, "")
        tryCompare(drawer, "visible", false, 1000)

        // Switching back to desktop hides preview and restores edge strips
        clickItem(findChild(topBar, "studioSurface-desktop"))
        compare(mode.surface, "desktop")
        waitForRendering(mode)
        verify(!preview.visible)
        verify(!preview.active)
        verify(liveBar.visible)
        verify(liveDock.visible)
    }

    function test_media_widget_shows_live_preview_and_syncs_style_prefs() {
        var mode = makeMode({ mediaPlayer: null })
        var prefSpy = watch(mode, "prefChanged")

        mode.addWidget("media")
        waitForRendering(mode)

        var preview = findChild(mode, "desktopEditMediaPreview")
        verify(preview !== null && preview.visible)
        verify(preview.playing)
        compare(preview.trackTitleText, "Midnight Stained Glass")
        compare(preview.effectiveStyle, "disc")
        compare(preview.effectiveSliderStyle, "wave")

        mode.setStyle("media", "backdrop")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "backdrop")
        var foundStylePref = false
        for (var i = 0; i < prefSpy.count; i++) {
            if (prefSpy.signalArguments[i][0] === "mediaStyle" && prefSpy.signalArguments[i][1] === "backdrop")
                foundStylePref = true
        }
        verify(foundStylePref, "setStyle('media', 'backdrop') did not emit prefChanged('mediaStyle', 'backdrop')")

        mode.setClockOption("media", {
            sliderStyle: "oneui",
            adaptiveColors: true,
            showArtist: false,
            bgOpacity: 0.75
        })
        waitForRendering(mode)
        compare(preview.effectiveSliderStyle, "oneui")
        compare(preview.adaptiveColors, true)
        compare(preview.showArtist, false)
        compare(preview.bgOpacity, 0.75)

        var emitted = ({})
        for (var j = 0; j < prefSpy.count; j++)
            emitted[prefSpy.signalArguments[j][0]] = prefSpy.signalArguments[j][1]
        compare(emitted["mediaSliderStyle"], "oneui")
        compare(emitted["mediaAdaptiveColors"], true)
        compare(emitted["mediaShowArtist"], false)
        compare(emitted["mediaBgOpacity"], 0.75)
        compare(mode.effectiveMediaOptions.style, "backdrop")
        compare(mode.effectiveMediaOptions.sliderStyle, "oneui")

        mode.chooseVariant("media", "cover")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "cover")
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "mediaStyle")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], "cover")
    }

    function test_notes_widget_shows_live_sample_preview_and_updates_options() {
        var mode = makeMode({ notesText: "" })
        mode.addWidget("notes")
        waitForRendering(mode)

        var preview = findChild(mode, "desktopEditNotesPreview")
        verify(preview !== null && preview.visible)
        compare(preview.effectiveStyle, "card")
        compare(preview.noteStats.total, 3)
        compare(preview.noteStats.done, 1)
        compare(preview.interactive, false)

        mode.setStyle("notes", "sticky")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "sticky")
        compare(preview.isSticky, true)

        mode.setClockOption("notes", {
            bgOpacity: 0.75,
            visibleCount: 2,
            showInput: false,
            showCounter: false,
            stickyTone: "info"
        })
        waitForRendering(mode)
        compare(preview.bgOpacity, 0.75)
        compare(preview.visibleCount, 2)
        compare(preview.showInput, false)
        compare(preview.showCounter, false)
        compare(preview.stickyTone, "info")
    }

    function test_focus_widgets_show_live_sample_preview_and_update_options() {
        var mode = makeMode({ timerEngine: null })
        mode.addWidget("pomodoro")
        mode.addWidget("timer")
        waitForRendering(mode)

        var pomoPreview = findChild(mode, "desktopEditFocusPreview.pomodoro")
        var timerPreview = findChild(mode, "desktopEditFocusPreview.timer")
        verify(pomoPreview !== null && pomoPreview.visible)
        verify(timerPreview !== null && timerPreview.visible)
        compare(pomoPreview.remaining, "18:42")
        compare(pomoPreview.progress, 0.65)
        compare(pomoPreview.interactive, false)
        compare(timerPreview.remaining, "07:30")
        compare(timerPreview.progress, 0.25)
        compare(timerPreview.interactive, false)

        mode.setStyle("pomodoro", "ring")
        mode.setClockOption("pomodoro", { bgOpacity: 0.75, showPhase: false })
        mode.setStyle("timer", "pill")
        mode.setClockOption("timer", { bgOpacity: 0.5, showPhase: true, showPresets: false })
        waitForRendering(mode)

        compare(pomoPreview.effectiveStyle, "ring")
        compare(pomoPreview.bgOpacity, 0.75)
        compare(pomoPreview.showPhase, false)
        compare(timerPreview.effectiveStyle, "pill")
        compare(timerPreview.bgOpacity, 0.5)
        compare(timerPreview.showPhase, true)
        compare(timerPreview.showPresets, false)
    }

    function test_toggles_widget_shows_live_sample_preview_and_updates_options() {
        var mode = makeMode({})
        mode.addWidget("toggles")
        waitForRendering(mode)

        var preview = findChild(mode, "desktopEditTogglesPreview")
        verify(preview !== null && preview.visible)
        compare(preview.framed, true)
        compare(preview.interactive, false)
        compare(preview.previewSample, true)
        compare(preview.effectiveStyle, "grid")
        verify(preview.visibleKeys.indexOf("bluetooth") >= 0)

        mode.setStyle("toggles", "pill")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "pill")

        mode.setStyle("toggles", "compact")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "compact")

        mode.setStyle("toggles", "grid")
        mode.setClockOption("toggles", {
            bgOpacity: 0.65,
            columns: 2,
            showLabels: false,
            toggleItems: ["wifi", "dark", "vpn", "modes"]
        })
        waitForRendering(mode)

        compare(preview.effectiveStyle, "grid")
        compare(preview.bgOpacity, 0.65)
        compare(preview.effectiveColumns, 2)
        compare(preview.showLabels, false)
        compare(preview.visibleKeys, ["wifi", "dark", "vpn", "modes"])
    }

    function test_calendar_widget_shows_live_sample_preview_and_updates_options() {
        var mode = makeMode({})
        mode.addWidget("calendar")
        waitForRendering(mode)

        var preview = findChild(mode, "desktopEditCalendarPreview")
        verify(preview !== null && preview.visible)
        compare(preview.framed, true)
        compare(preview.interactive, false)
        compare(preview.previewSample, true)
        compare(preview.effectiveStyle, "month")

        mode.setStyle("calendar", "day")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "day")

        mode.setStyle("calendar", "week")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "week")

        mode.setStyle("calendar", "minimal")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "minimal")
        compare(preview.showCardFrame, false)

        mode.setStyle("calendar", "month")
        mode.setClockOption("calendar", {
            bgOpacity: 0.7,
            firstDay: "sunday",
            showWeekNumbers: true,
            showEvents: false
        })
        waitForRendering(mode)

        compare(preview.effectiveStyle, "month")
        compare(preview.bgOpacity, 0.7)
        compare(preview.firstDay, "sunday")
        compare(preview.showWeekNumbers, true)
        compare(preview.showEvents, false)
    }

    function test_modes_widget_shows_live_sample_preview_and_updates_options() {
        var mode = makeMode({})
        mode.addWidget("modes")
        waitForRendering(mode)

        var preview = findChild(mode, "desktopEditModesPreview")
        verify(preview !== null && preview.visible)
        compare(preview.interactive, false)
        compare(preview.previewSample, true)
        compare(preview.effectiveStyle, "grid")
        compare(preview.effectiveActiveId, "work")

        mode.setStyle("modes", "pills")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "pills")

        mode.setStyle("modes", "compact")
        waitForRendering(mode)
        compare(preview.effectiveStyle, "compact")

        mode.setStyle("modes", "grid")
        mode.setClockOption("modes", {
            bgOpacity: 0.65,
            columns: 3,
            showReason: false,
            showCaptions: false
        })
        waitForRendering(mode)

        compare(preview.effectiveStyle, "grid")
        compare(preview.bgOpacity, 0.65)
        compare(preview.effectiveColumns, 3)
        compare(preview.showReason, false)
        compare(preview.showCaptions, false)
    }
}
