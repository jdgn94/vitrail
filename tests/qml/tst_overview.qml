import QtQuick
import QtTest
import "../../bar/overview"
import "../../bar/overview/overview.js" as Overview
import "../../bar/workspaces/workspaces.js" as Workspaces
import "../../bar/kit"

// Multi-monitor workspace overview (Expose): pure window/batch/filter/drop
// logic in bar/overview/overview.js and the offscreen M3E UI in
// bar/overview/WorkspaceOverview.qml.
TestCase {
    id: testCase

    name: "WorkspaceOverview"
    when: windowShown
    visible: true
    width: 1280
    height: 800

    readonly property var words: ({
        "overview.title": "Workspaces",
        "overview.search": "Filter windows…",
        "overview.empty": "Empty",
        "overview.dropHere": "Drop here",
        "overview.windows": "%1 windows",
        "overview.hint.move": "Drag window to move",
        "overview.hint.navigate": "Arrows / 1–0 to jump",
        "overview.hint.close": "Esc to close"
    })

    VitrailPalette {
        id: palette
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

    function makeToplevel(address, wsId, klass, title, opts) {
        var extra = opts || ({})
        return {
            address: address,
            title: title,
            urgent: extra.urgent === true,
            floating: extra.floating === true,
            fullscreen: extra.fullscreen === true,
            workspace: { id: wsId },
            lastIpcObject: {
                address: address,
                class: klass,
                title: title,
                monitor: extra.monitor !== undefined ? extra.monitor : "DP-1",
                workspace: { id: wsId },
                floating: extra.floating === true,
                fullscreen: extra.fullscreen === true,
                urgent: extra.urgent === true
            }
        }
    }

    function makeWorkspace(id, active, onMonitor, occupied, urgent) {
        return {
            id: id,
            name: String(id),
            label: String(id),
            active: active === true,
            onMonitor: onMonitor === true,
            occupied: occupied === true,
            urgent: urgent === true
        }
    }

    function createOverview(props) {
        var defaults = {
            width: testCase.width,
            height: testCase.height,
            open: true,
            strings: testCase.words,
            workspaces: [
                makeWorkspace(1, true, true, true, false),
                makeWorkspace(2, false, false, true, false)
            ],
            windows: [
                {
                    address: "0x101",
                    workspaceId: 1,
                    klass: "kitty",
                    title: "nvim src/main.rs",
                    monitor: "DP-1",
                    floating: false,
                    fullscreen: false,
                    urgent: false,
                    active: true
                },
                {
                    address: "0x102",
                    workspaceId: 2,
                    klass: "firefox",
                    title: "Vitrail Docs",
                    monitor: "DP-1",
                    floating: false,
                    fullscreen: false,
                    urgent: false,
                    active: false
                }
            ],
            activeWorkspaceId: 1,
            monitorName: "DP-1",
            maxWorkspaces: 20,
            numerals: "arabic",
            showEmpty: true
        }
        var merged = ({})
        for (var k in defaults)
            merged[k] = defaults[k]
        if (props) {
            for (var p in props)
                merged[p] = props[p]
        }
        var comp = Qt.createComponent("../../bar/overview/WorkspaceOverview.qml")
        verify(comp.status === Component.Ready, comp.errorString())
        var item = comp.createObject(testCase, merged)
        verify(item !== null)
        waitForRendering(item)
        return item
    }

    // --- Pure JS logic tests ------------------------------------------------

    function test_collectWindows_parses_toplevels_and_active_address() {
        var seq = ({
            length: 4,
            0: makeToplevel("0xaaa", 1, "kitty", "Shell", { monitor: "DP-1" }),
            1: makeToplevel("0xbbb", 3, "firefox", "Docs", { monitor: "HDMI-A-1", floating: true, urgent: true }),
            2: makeToplevel("", 2, "bad", "NoAddress"),
            3: makeToplevel("0xccc", -99, "scratch", "Special")
        })
        var windows = Overview.collectWindows(seq, "0xbbb")
        compare(windows.length, 2)

        compare(windows[0].address, "0xaaa")
        compare(windows[0].workspaceId, 1)
        compare(windows[0].klass, "kitty")
        compare(windows[0].title, "Shell")
        compare(windows[0].monitor, "DP-1")
        compare(windows[0].active, false)

        compare(windows[1].address, "0xbbb")
        compare(windows[1].workspaceId, 3)
        compare(windows[1].floating, true)
        compare(windows[1].urgent, true)
        compare(windows[1].active, true)
    }

    function test_batchSlots_builds_batches_numerals_and_showEmpty() {
        var workspaces = [
            makeWorkspace(1, false, false, false, false),
            makeWorkspace(3, false, false, true, false),
            makeWorkspace(12, true, true, true, false)
        ]
        var windows = [
            { address: "0x1", workspaceId: 3, klass: "kitty", title: "Term", urgent: true, active: false },
            { address: "0x2", workspaceId: 12, klass: "firefox", title: "Web", urgent: false, active: true }
        ]

        var b0 = Overview.batchSlots(workspaces, windows, 0, 20, "roman", true, 12)
        compare(b0.block, 0)
        compare(b0.count, 2)
        compare(b0.start, 1)
        compare(b0.end, 10)
        compare(b0.slots.length, 10)
        compare(b0.slots[0].label, "I")
        compare(b0.slots[2].occupied, true)
        compare(b0.slots[2].urgent, true)
        compare(b0.slots[2].windows.length, 1)

        var b0Filtered = Overview.batchSlots(workspaces, windows, 0, 20, "arabic", false, 12)
        compare(b0Filtered.slots.length, 1)
        compare(b0Filtered.slots[0].id, 3)

        var b1 = Overview.batchSlots(workspaces, windows, 1, 20, "arabic", false, 12)
        compare(b1.start, 11)
        compare(b1.end, 20)
        compare(b1.slots.length, 1)
        compare(b1.slots[0].id, 12)
        compare(b1.slots[0].active, true)

        // All empty in batch when showEmpty is false keeps the first slot so grid is never blank
        var allEmpty = Overview.batchSlots([], [], 0, 10, "arabic", false, 15)
        compare(allEmpty.slots.length, 1)
        compare(allEmpty.slots[0].id, 1)
    }

    function test_filterSlots_matches_multiple_terms_across_class_and_title() {
        var slots = Overview.batchSlots(
            [],
            [
                { address: "0x1", workspaceId: 1, klass: "kitty", title: "nvim overview.js", urgent: false },
                { address: "0x2", workspaceId: 1, klass: "kitty", title: "htop", urgent: false },
                { address: "0x3", workspaceId: 4, klass: "firefox", title: "GitHub Vitrail", urgent: false }
            ],
            0, 10, "arabic", true, 1
        ).slots

        compare(Overview.filterSlots(slots, "   ").length, 10)

        var filtered = Overview.filterSlots(slots, "kitty overview")
        compare(filtered.length, 1)
        compare(filtered[0].id, 1)
        compare(filtered[0].windows.length, 1)
        compare(filtered[0].windows[0].address, "0x1")
    }

    function test_dropTargetWorkspace_and_batchRangeLabel() {
        var rects = [
            { id: 1, x: 10, y: 10, w: 100, h: 80 },
            { id: 2, x: 120, y: 10, w: 100, h: 80 }
        ]
        compare(Overview.dropTargetWorkspace(50, 40, rects), 1)
        compare(Overview.dropTargetWorkspace(150, 89, rects), 2)
        compare(Overview.dropTargetWorkspace(115, 40, rects), 0)
        compare(Overview.batchRangeLabel(1, 10, "arabic"), "1 – 10")
        compare(Overview.batchRangeLabel(1, 10, "roman"), "I – X")
    }

    // --- UI tests -----------------------------------------------------------

    function test_ui_renders_workspaces_steps_batches_and_filters() {
        var view = createOverview({ activeWorkspaceId: 12 })
        try {
            // Snaps to block 1 (workspaces 11..20) when activeWorkspaceId is 12
            compare(view.block, 1)
            verify(findChild(view, "overviewWorkspace.11") !== null)
            verify(findChild(view, "overviewWorkspace.12") !== null)

            var prevBtn = findChild(view, "overviewPrevBatch")
            verify(prevBtn !== null)
            mouseClick(prevBtn)
            compare(view.block, 0)
            verify(findChild(view, "overviewWorkspace.1") !== null)
            verify(findChild(view, "overviewWindow.0x101") !== null)
            verify(findChild(view, "overviewWindow.0x102") !== null)

            // Search filters to matching workspace and window
            view.query = "firefox"
            wait(50)
            verify(findChild(view, "overviewWorkspace.1") === null)
            verify(findChild(view, "overviewWorkspace.2") !== null)
            verify(findChild(view, "overviewWindow.0x102") !== null)
        } finally {
            view.destroy()
        }
    }

    function test_ui_activates_closes_and_drags_windows_between_workspaces() {
        var view = createOverview()
        var activatedWs = []
        var activatedWins = []
        var closedWins = []
        var movedWins = []
        var dismissCount = 0

        view.workspaceActivated.connect(function (id) { activatedWs.push(id) })
        view.windowActivated.connect(function (addr, wsId) { activatedWins.push({ addr: addr, wsId: wsId }) })
        view.windowClosed.connect(function (addr) { closedWins.push(addr) })
        view.windowMoved.connect(function (addr, wsId) { movedWins.push({ addr: addr, wsId: wsId }) })
        view.dismissed.connect(function () { dismissCount++ })

        try {
            // Click workspace 3 background
            var ws3 = findChild(view, "overviewWorkspace.3")
            verify(ws3 !== null)
            mouseClick(ws3, ws3.width / 2, ws3.height - 12)
            compare(activatedWs, [3])

            // Click window 0x101
            var win1 = findChild(view, "overviewWindow.0x101")
            verify(win1 !== null)
            mouseClick(win1, 24, win1.height / 2)
            compare(activatedWins.length, 1)
            compare(activatedWins[0].addr, "0x101")
            compare(activatedWins[0].wsId, 1)

            // Close window 0x102
            var closeBtn = findChild(view, "overviewWindowClose.0x102")
            verify(closeBtn !== null)
            mouseClick(closeBtn)
            compare(closedWins, ["0x102"])

            // Drag window 0x101 onto workspace 4
            var ws4 = findChild(view, "overviewWorkspace.4")
            verify(ws4 !== null)
            var startPt = win1.mapToItem(view, 24, win1.height / 2)
            var targetPt = ws4.mapToItem(view, ws4.width / 2, ws4.height / 2)
            var ghost = findChild(view, "overviewDragGhost")
            verify(ghost !== null)

            mousePress(view, startPt.x, startPt.y)
            mouseMove(view, startPt.x + 20, startPt.y + 5)
            verify(ghost.visible)
            mouseMove(view, targetPt.x, targetPt.y)
            compare(view.dropTargetId, 4)
            mouseRelease(view, targetPt.x, targetPt.y)

            compare(movedWins.length, 1)
            compare(movedWins[0].addr, "0x101")
            compare(movedWins[0].wsId, 4)
            verify(!ghost.visible)

            // Escape clears query first, then dismisses when query is empty
            view.query = "kitty"
            view.forceActiveFocus()
            keyClick(Qt.Key_Escape)
            compare(view.query, "")
            compare(dismissCount, 0)

            keyClick(Qt.Key_Escape)
            compare(dismissCount, 1)
        } finally {
            view.destroy()
        }
    }

    function test_ui_keyboard_navigation_and_number_jump() {
        var view = createOverview()
        var activatedWs = []
        view.workspaceActivated.connect(function (id) { activatedWs.push(id) })
        try {
            view.forceActiveFocus()
            keyClick(Qt.Key_PageDown)
            compare(view.block, 1)
            keyClick(Qt.Key_2)
            compare(activatedWs, [12])
            keyClick(Qt.Key_PageUp)
            compare(view.block, 0)
            keyClick(Qt.Key_0)
            compare(activatedWs, [12, 10])
        } finally {
            view.destroy()
        }
    }
}
