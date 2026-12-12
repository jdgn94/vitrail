import QtQuick
import QtTest
import "../../bar/desktop"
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
                osdKeys: true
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

    function test_preview_mode_hides_edit_chrome_and_drawers() {
        var mode = makeMode()
        mode.addWidget("clock")
        waitForRendering(mode)

        var topBar = findChild(mode, "studioTopBar")
        var styleDrawer = findChild(mode, "studioStyleDrawer")
        var liveBar = findChild(mode, "studioLiveBar")
        var delBtn = findChild(mode, "desktopWidgetDelete")
        var resizeHandle = findChild(mode, "desktopResizeHandle")
        var inspector = findChild(mode, "desktopEditInspector")
        var addBtn = findChild(mode, "desktopAddWidgetButton")

        clickItem(findChild(topBar, "studioTool-style"))
        tryCompare(styleDrawer, "opacity", 1, 1000)

        verify(topBar.visible)
        verify(delBtn.visible)
        verify(resizeHandle.visible)
        verify(inspector.visible)
        verify(addBtn.visible)
        verify(findChild(liveBar, "studioStripAdd").visible)

        clickItem(findChild(topBar, "studioPreviewBtn"))
        verify(mode.previewMode)
        tryCompare(styleDrawer, "visible", false, 1000)

        verify(!topBar.visible)
        verify(!delBtn.visible)
        verify(!resizeHandle.visible)
        verify(!inspector.visible)
        verify(!addBtn.visible)
        verify(!findChild(liveBar, "studioStripAdd").visible)

        // Pressing Space exits previewMode cleanly
        mode.forceActiveFocus()
        keyPress(Qt.Key_Space)
        verify(!mode.previewMode)
        verify(topBar.visible)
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
}
