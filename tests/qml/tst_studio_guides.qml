import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/desktop/studioGuides.js" as Guides
import "../../bar/kit"

TestCase {
    id: testCase

    name: "StudioGuides"
    when: windowShown
    visible: true
    width: 1200
    height: 260

    VitrailPalette {
        id: palette
    }

    Component {
        id: topBarComponent

        StudioTopBar {
            monitorName: "DP-1"
            strings: ({
                "desktop.edit.surface.desktop": "Desktop",
                "desktop.edit.surface.lockscreen": "Lock screen",
                "desktop.edit.tab.aod": "Always-On",
                "desktop.edit.palette": "Widgets",
                "desktop.edit.tab.bar": "Bar",
                "desktop.edit.tab.dock": "Dock",
                "bar.widget.notifications": "Notifications",
                "capture.editor.style": "Style",
                "desktop.edit.cancel": "Cancel",
                "desktop.edit.done": "Done"
            })
        }
    }

    Component {
        id: surfaceSpyComponent
        SignalSpy { signalName: "surfaceSelected" }
    }

    Component {
        id: toolSpyComponent
        SignalSpy { signalName: "toolToggled" }
    }

    Component {
        id: syncSpyComponent
        SignalSpy { signalName: "syncToggled" }
    }

    Component {
        id: snapSpyComponent
        SignalSpy { signalName: "snapToggled" }
    }

    Component {
        id: cancelSpyComponent
        SignalSpy { signalName: "cancelRequested" }
    }

    Component {
        id: undoSpyComponent
        SignalSpy { signalName: "undoRequested" }
    }

    Component {
        id: redoSpyComponent
        SignalSpy { signalName: "redoRequested" }
    }

    Component {
        id: doneSpyComponent
        SignalSpy { signalName: "doneRequested" }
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
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function watch(component, target) {
        return createTemporaryObject(component, testCase, { target: target })
    }

    // --- studioGuides.js -----------------------------------------------------

    function test_safe_insets_for_edges() {
        compare(Guides.safeInsetsFor("left", 48, false, "bottom", 64, false, 16),
                { left: 16, top: 16, right: 16, bottom: 16 })

        compare(Guides.safeInsetsFor("left", 48, true, "bottom", 64, false, 12),
                { left: 60, top: 12, right: 12, bottom: 12 })

        compare(Guides.safeInsetsFor("top", 40, true, "bottom", 64, true, 16),
                { left: 16, top: 56, right: 16, bottom: 80 })

        // Same edge accumulates both bar and dock
        compare(Guides.safeInsetsFor("bottom", 44, true, "bottom", 56, true, 10),
                { left: 10, top: 10, right: 10, bottom: 110 })

        // Zero pad is honored
        compare(Guides.safeInsetsFor("right", 32, true, "top", 0, false, 0),
                { left: 0, top: 0, right: 32, bottom: 0 })
    }

    function test_clamp_box_respects_insets_and_oversized_boxes() {
        var ins = { left: 60, top: 20, right: 16, bottom: 80 }
        compare(Guides.clampBox(200, 150, 100, 80, 1000, 800, ins), { x: 200, y: 150 })
        compare(Guides.clampBox(10, 5, 100, 80, 1000, 800, ins), { x: 60, y: 20 })
        compare(Guides.clampBox(950, 750, 100, 80, 1000, 800, ins), { x: 884, y: 640 })

        // Oversized box pins cleanly to safe top-left
        compare(Guides.clampBox(40, 30, 1200, 900, 1000, 800, ins), { x: 60, y: 20 })
    }

    function test_snap_widget_center_and_guides() {
        var ins = { left: 16, top: 16, right: 16, bottom: 16 }
        var cand = { id: "clock", x: 444, y: 343, w: 100, h: 100 }
        var res = Guides.snapWidget(cand, [], 1000, 800, ins, true, 10)
        compare(res.x, 450)
        compare(res.y, 350)
        compare(res.guides.length, 2)
        compare(res.guides[0].axis, "x")
        compare(res.guides[0].pos, 500)
        compare(res.guides[0].kind, "center")
        compare(res.guides[1].axis, "y")
        compare(res.guides[1].pos, 400)
        compare(res.guides[1].kind, "center")
    }

    function test_snap_widget_sibling_safe_and_grid_off() {
        var ins = { left: 40, top: 20, right: 20, bottom: 20 }
        var sibs = [
            { id: "clock", x: 40, y: 20, w: 100, h: 100 },
            { id: "weather", x: 200, y: 100, w: 120, h: 80 }
        ]

        // Snap left edge to weather's right edge (320) and top edge to weather's top (100)
        var res = Guides.snapWidget({ id: "clock", x: 327, y: 94, w: 100, h: 80 },
                                    sibs, 1000, 800, ins, true, 10)
        compare(res.x, 320)
        compare(res.y, 100)
        verify(res.guides.some(function (g) { return g.axis === "x" && g.pos === 320 && g.kind === "sibling" }))
        verify(res.guides.some(function (g) { return g.axis === "y" && g.pos === 100 && g.kind === "sibling" }))

        // Safe margin clamp + safe guide
        var safeSnap = Guides.snapWidget({ id: "clock", x: 10, y: 259, w: 100, h: 80 },
                                         [], 1000, 800, ins, true, 10)
        compare(safeSnap.x, 40)
        // 259 is within 4px of 256 (16 * 16)
        compare(safeSnap.y, 256)
        verify(safeSnap.guides.some(function (g) { return g.axis === "x" && g.pos === 40 && g.kind === "safe" }))

        // Grid off disables snapping and emits no guides while still clamping
        var noSnap = Guides.snapWidget({ id: "clock", x: 10, y: 259, w: 100, h: 80 },
                                       sibs, 1000, 800, ins, false, 10)
        compare(noSnap.x, 40)
        compare(noSnap.y, 259)
        compare(noSnap.guides.length, 0)
    }

    function test_resolve_collision_nudges_clear_inside_insets() {
        var ins = { left: 16, top: 16, right: 16, bottom: 16 }
        var sibs = [{ id: "a", x: 100, y: 100, w: 200, h: 100 }]

        // Non-overlapping with gap=8 (at x=308)
        var clearRes = Guides.resolveCollision({ id: "b", x: 308, y: 100, w: 150, h: 100 },
                                               sibs, 1000, 800, ins, 8)
        compare(clearRes.collided, false)
        compare(clearRes.x, 308)
        compare(clearRes.y, 100)

        // Overlapping near bottom of sibling -> nudges down to 208 (minimal displacement)
        var overlapRes = Guides.resolveCollision({ id: "b", x: 120, y: 150, w: 200, h: 100 },
                                                 sibs, 1000, 800, ins, 8)
        compare(overlapRes.collided, true)
        compare(overlapRes.x, 120)
        compare(overlapRes.y, 208)
        verify(overlapRes.x >= ins.left && overlapRes.y >= ins.top)
        verify(overlapRes.x + 200 <= 1000 - ins.right && overlapRes.y + 100 <= 800 - ins.bottom)
    }

    function test_history_push_undo_redo_and_limit() {
        var state = Guides.pushHistory([], -1, { widgets: ["a"] }, 3)
        compare(state.cursor, 0)
        compare(state.history.length, 1)

        // Identical snapshot is skipped
        state = Guides.pushHistory(state.history, state.cursor, { widgets: ["a"] }, 3)
        compare(state.cursor, 0)
        compare(state.history.length, 1)

        // Undo at start returns null snapshot
        var atStart = Guides.undo(state.history, state.cursor)
        compare(atStart.cursor, 0)
        compare(atStart.snapshot, null)

        state = Guides.pushHistory(state.history, state.cursor, { widgets: ["a", "b"] }, 3)
        state = Guides.pushHistory(state.history, state.cursor, { widgets: ["a", "b", "c"] }, 3)
        compare(state.cursor, 2)
        compare(state.history.length, 3)

        // Cap at limit 3 drops oldest
        state = Guides.pushHistory(state.history, state.cursor, { widgets: ["d"] }, 3)
        compare(state.history.length, 3)
        compare(state.cursor, 2)
        compare(state.history[0], { widgets: ["a", "b"] })

        // Undo -> Redo -> Redo at end
        var u1 = Guides.undo(state.history, state.cursor)
        compare(u1.cursor, 1)
        compare(u1.snapshot, { widgets: ["a", "b", "c"] })

        var r1 = Guides.redo(state.history, u1.cursor)
        compare(r1.cursor, 2)
        compare(r1.snapshot, { widgets: ["d"] })

        var atEnd = Guides.redo(state.history, r1.cursor)
        compare(atEnd.cursor, 2)
        compare(atEnd.snapshot, null)

        // Pushing after undo truncates redo tail
        var branched = Guides.pushHistory(state.history, u1.cursor, { widgets: ["x"] }, 3)
        compare(branched.history.length, 3)
        compare(branched.cursor, 2)
        compare(branched.history[2], { widgets: ["x"] })
    }

    // --- StudioTopBar.qml ----------------------------------------------------

    function test_topbar_contextual_tools_per_surface() {
        var bar = createTemporaryObject(topBarComponent, testCase)
        verify(bar !== null)
        waitForRendering(bar)

        verify(bar.implicitWidth > 0)
        verify(bar.implicitHeight > 0)

        // Desktop: 6 tools, zero overlap and zero clipping
        var desktopTools = ["widgets", "bar", "dock", "notifications", "osd", "style"]
        var prevRight = -1
        for (var i = 0; i < desktopTools.length; i++) {
            var btn = findChild(bar, "studioTool-" + desktopTools[i])
            verify(btn !== null)
            var pos = btn.mapToItem(bar, 0, 0)
            verify(pos.x >= prevRight)
            verify(pos.x + btn.width <= bar.width)
            verify(pos.y >= 0 && pos.y + btn.height <= bar.height)
            prevRight = pos.x + btn.width
        }

        // Lockscreen: 2 tools (widgets, style)
        bar.surface = "lockscreen"
        wait(0)
        verify(findChild(bar, "studioTool-widgets") !== null)
        verify(findChild(bar, "studioTool-style") !== null)
        verify(findChild(bar, "studioTool-bar") === null)
        verify(findChild(bar, "studioTool-dock") === null)
        verify(findChild(bar, "studioTool-notifications") === null)
        verify(findChild(bar, "studioTool-osd") === null)

        // AOD: 2 tools (widgets, style)
        bar.surface = "aod"
        wait(0)
        verify(findChild(bar, "studioTool-widgets") !== null)
        verify(findChild(bar, "studioTool-style") !== null)
        verify(findChild(bar, "studioTool-bar") === null)
    }

    function test_topbar_signals_and_busy_disable() {
        var bar = createTemporaryObject(topBarComponent, testCase, {
            canUndo: true,
            canRedo: true,
            synced: true
        })
        verify(bar !== null)
        waitForRendering(bar)

        var surfaceSpy = watch(surfaceSpyComponent, bar)
        var toolSpy = watch(toolSpyComponent, bar)
        var syncSpy = watch(syncSpyComponent, bar)
        var snapSpy = watch(snapSpyComponent, bar)
        var undoSpy = watch(undoSpyComponent, bar)
        var redoSpy = watch(redoSpyComponent, bar)
        var cancelSpy = watch(cancelSpyComponent, bar)
        var doneSpy = watch(doneSpyComponent, bar)

        var lockBtn = findChild(bar, "studioSurface-lockscreen")
        var widgetsBtn = findChild(bar, "studioTool-widgets")
        var syncBtn = findChild(bar, "studioSyncBtn")
        var snapBtn = findChild(bar, "studioSnapBtn")
        verify(findChild(bar, "studioPreviewBtn") === null)
        var undoBtn = findChild(bar, "studioUndoBtn")
        var redoBtn = findChild(bar, "studioRedoBtn")
        var cancelBtn = findChild(bar, "studioCancelBtn")
        var doneBtn = findChild(bar, "studioDoneBtn")
        verify(cancelBtn !== null)

        mouseClick(lockBtn, lockBtn.width / 2, lockBtn.height / 2)
        compare(surfaceSpy.count, 1)
        compare(surfaceSpy.signalArguments[0][0], "lockscreen")

        mouseClick(widgetsBtn, widgetsBtn.width / 2, widgetsBtn.height / 2)
        compare(toolSpy.count, 1)
        compare(toolSpy.signalArguments[0][0], "widgets")

        mouseClick(syncBtn, syncBtn.width / 2, syncBtn.height / 2)
        compare(syncSpy.count, 1)
        compare(syncSpy.signalArguments[0][0], false)

        mouseClick(snapBtn, snapBtn.width / 2, snapBtn.height / 2)
        compare(snapSpy.count, 1)

        mouseClick(undoBtn, undoBtn.width / 2, undoBtn.height / 2)
        compare(undoSpy.count, 1)

        mouseClick(redoBtn, redoBtn.width / 2, redoBtn.height / 2)
        compare(redoSpy.count, 1)

        mouseClick(cancelBtn, cancelBtn.width / 2, cancelBtn.height / 2)
        compare(cancelSpy.count, 1)

        mouseClick(doneBtn, doneBtn.width / 2, doneBtn.height / 2)
        compare(doneSpy.count, 1)

        // Busy disables tool, cancel, done, undo, redo, and utility buttons
        bar.busy = true
        wait(0)
        verify(!widgetsBtn.enabled)
        verify(!cancelBtn.enabled)
        verify(!doneBtn.enabled)
        verify(!undoBtn.enabled)
        verify(!redoBtn.enabled)
        verify(!syncBtn.enabled)
        verify(!snapBtn.enabled)

        mouseClick(widgetsBtn, widgetsBtn.width / 2, widgetsBtn.height / 2)
        mouseClick(cancelBtn, cancelBtn.width / 2, cancelBtn.height / 2)
        mouseClick(doneBtn, doneBtn.width / 2, doneBtn.height / 2)
        mouseClick(undoBtn, undoBtn.width / 2, undoBtn.height / 2)
        mouseClick(redoBtn, redoBtn.width / 2, redoBtn.height / 2)
        compare(toolSpy.count, 1)
        compare(cancelSpy.count, 1)
        compare(doneSpy.count, 1)
        compare(undoSpy.count, 1)
        compare(redoSpy.count, 1)
    }
}
