import QtQuick
import QtTest
import "../../bar/dock"
import "../../bar/dock/dock.js" as DockJS
import "../../bar/desktop"
import "../../kit"

// The dock: its two states and two surfaces, hover magnification, pinned
// order, the open windows it appends, the reveal, the launcher's
// pin/unpin rows and the Dock tab of the in-place editor.
TestCase {
    id: testCase

    name: "Dock"
    when: windowShown
    visible: true
    width: 900
    height: 700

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

    function pin(id, name) {
        return { id: id, desktop: id, name: name || id, icon: id.replace(/\.desktop$/, "") }
    }

    function pinnedList() {
        return [pin("firefox.desktop", "Firefox"), pin("kitty.desktop", "Kitty"),
                pin("code.desktop", "Code")]
    }

    function windowOf(address, klass, title, active, workspace) {
        return { address: address, class: klass, title: title || klass, active: active === true,
                 workspace: workspace === undefined ? 0 : workspace }
    }

    Component {
        id: dockComponent

        Dock {
            width: 320
            height: 64
            strings: ({ "dock.tooltip.open": "Open window", "dock.tooltip.launch": "Open app" })
        }
    }

    Component {
        id: spyComponent

        SignalSpy {
        }
    }

    function watch(target, signalName) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: signalName })
    }

    // --- states and surfaces ------------------------------------------------

    function test_open_and_closed_states() {
        verify(DockJS.shown(false, false, false))
        verify(!DockJS.shown(true, false, false))
        verify(DockJS.shown(true, true, false))
        verify(DockJS.shown(true, false, true))
        verify(DockJS.shown(false, false, false))
    }

    function test_a_permanent_dock_reserves_its_edge_attached_or_floating() {
        // Floating is only a look: a dock that stays out must push windows
        // away, attached or not. Only an auto-hidden one may overlap.
        verify(DockJS.reserves(true, false))
        verify(!DockJS.reserves(true, true))
        verify(!DockJS.reserves(false, false))
    }

    function test_attached_is_flush_and_floating_keeps_its_margin() {
        compare(DockJS.radius(true, 14), 0)
        compare(DockJS.radius(false, 14), 14)
        compare(DockJS.margin(true, 8), 0)
        compare(DockJS.margin(false, 8), 8)

        var bottom = DockJS.place("bottom", 200, 70, 60, 50, 8, 1)
        compare(bottom.x, 70)
        compare(bottom.y, 12)
        var hidden = DockJS.place("bottom", 200, 70, 60, 50, 8, 0)
        compare(hidden.y, 70)
        var top = DockJS.place("top", 200, 70, 60, 50, 8, 1)
        compare(top.y, 8)
        var left = DockJS.place("left", 70, 200, 50, 60, 8, 1)
        compare(left.x, 8)
        compare(left.y, 70)
        var right = DockJS.place("right", 70, 200, 50, 60, 8, 0)
        compare(right.x, 70)
    }

    // --- magnification ------------------------------------------------------

    function test_planet_puts_the_largest_icon_nearest_the_pointer() {
        var spec = { range: 3, scale: 1.5 }
        var nearest = DockJS.magnify("planet", 0, spec)
        var next = DockJS.magnify("planet", 1, spec)
        var third = DockJS.magnify("planet", 2, spec)
        compare(nearest.scale, 1.5)
        verify(next.scale < nearest.scale)
        verify(third.scale < next.scale)
        verify(third.scale > 1)
        // The falloff stops at the range: the next icon is its own size.
        compare(DockJS.magnify("planet", 3, spec).scale, 1)
        compare(DockJS.magnify("planet", 9, spec).scale, 1)
    }

    function test_individual_only_magnifies_the_hovered_icon() {
        var spec = { range: 4, scale: 1.7 }
        compare(DockJS.magnify("individual", 0, spec).scale, 1.7)
        compare(DockJS.magnify("individual", 1, spec).scale, 1)
        compare(DockJS.magnify("individual", 2, spec).scale, 1)
        compare(DockJS.magnify("none", 0, spec).scale, 1)
    }

    function test_old_magnification_values_migrate_to_planet() {
        compare(DockJS.magnifyStyle("scale"), "planet")
        compare(DockJS.magnifyStyle("lift"), "planet")
        compare(DockJS.magnifyStyle(""), "planet")
        compare(DockJS.magnifyStyle("planet"), "planet")
        compare(DockJS.magnifyStyle("individual"), "individual")
        compare(DockJS.magnifyStyle("none"), "none")
        compare(DockJS.magnifyStyle("other"), "planet")
        compare(DockJS.magnify("scale", 0, { range: 2, scale: 1.4 }).scale, 1.4)
    }

    function test_a_larger_factor_and_range_change_the_falloff() {
        var small = DockJS.magnify("planet", 1, { range: 2, scale: 1.2 })
        var large = DockJS.magnify("planet", 1, { range: 4, scale: 1.8 })
        verify(large.scale > small.scale)
        compare(DockJS.magnify("planet", 2, { range: 4, scale: 1.8 }).scale > 1, true)
        compare(DockJS.magnify("planet", 4, { range: 4, scale: 1.8 }).scale, 1)
    }

    // --- pinned order -------------------------------------------------------

    function test_a_drag_writes_the_pinned_order() {
        compare(DockJS.move(pinnedList(), 0, 2).map(function (p) { return p.name }).join(","),
                "Kitty,Code,Firefox")
        compare(DockJS.dropIndex(0, 50, 48, 3), 1)
        compare(DockJS.dropIndex(0, 100, 48, 3), 2)
        compare(DockJS.dropIndex(2, -300, 48, 3), 0)

        var dock = createTemporaryObject(dockComponent, testCase, { pinned: pinnedList() })
        var spy = watch(dock, "reordered")
        dock.movePinned(0, 2)
        compare(spy.count, 1)
        var order = JSON.parse(spy.signalArguments[0][0]).map(function (p) { return p.name })
        compare(order.join(","), "Kitty,Code,Firefox")
    }

    // --- open windows -------------------------------------------------------

    function test_open_windows_are_appended_and_pinned_ones_are_marked() {
        var model = DockJS.model(pinnedList(), [
            windowOf("0x1", "firefox", "Docs", true),
            windowOf("0x2", "nautilus", "Files", false)
        ])
        compare(model.length, 4)
        compare(model[0].kind, "pinned")
        compare(model[0].open, true)
        compare(model[0].active, true)
        compare(model[0].address, "0x1")
        compare(model[3].kind, "open")
        compare(model[3].name, "nautilus")
        compare(model[3].open, true)
    }

    function test_a_window_keeps_the_workspace_it_sits_on() {
        // Clicking an open app must land on its workspace, not only focus the
        // window: the shell dispatches the workspace first.
        var windows = DockJS.windowsOf([
            { address: "0xabc", title: "Docs", lastIpcObject: { class: "firefox" }, workspace: { id: 3 } }
        ], "")
        compare(windows[0].workspace, 3)
        var plain = DockJS.windowsOf([{ address: "0xdef", title: "Files",
                                        lastIpcObject: { class: "nautilus" } }], "")
        compare(plain[0].workspace, 0)
        var apps = DockJS.openApps([windowOf("0x1", "firefox", "Docs", true, 3)])
        compare(apps[0].workspace, 3)
        var model = DockJS.model(pinnedList(), [windowOf("0x1", "firefox", "Docs", true, 3)])
        compare(model[0].workspace, 3)
    }

    function test_click_launches_a_closed_app_and_focuses_an_open_one() {
        var dock = createTemporaryObject(dockComponent, testCase, { pinned: [pin("firefox.desktop", "Firefox")] })
        var launch = watch(dock, "launchRequested")
        var focus = watch(dock, "focusRequested")
        var item = findChild(dock, "dockItem.pinned:firefox")
        verify(item !== null)
        mouseClick(item, item.width / 2, item.height / 2)
        compare(launch.count, 1)
        compare(focus.count, 0)
        compare(launch.signalArguments[0][0].name, "Firefox")

        var openDock = createTemporaryObject(dockComponent, testCase, {
            pinned: [pin("firefox.desktop", "Firefox")],
            windows: [windowOf("0xabc", "firefox", "Docs", true)]
        })
        var openFocus = watch(openDock, "focusRequested")
        var openItem = findChild(openDock, "dockItem.pinned:firefox")
        mouseClick(openItem, openItem.width / 2, openItem.height / 2)
        compare(openFocus.count, 1)
        compare(openFocus.signalArguments[0][0].address, "0xabc")
    }

    // --- auto-hide ----------------------------------------------------------

    function test_an_auto_hidden_dock_can_reveal_itself() {
        var dock = createTemporaryObject(dockComponent, testCase, {
            autohide: true, revealed: false, pinned: pinnedList()
        })
        verify(!dock.shown)
        compare(dock.progress, 0)
        dock.revealed = true
        verify(dock.shown)
        tryCompare(dock, "progress", 1, 1000)
        dock.revealed = false
        verify(!dock.shown)
        tryCompare(dock, "progress", 0, 1000)
    }

    // --- the launcher's pin/unpin row --------------------------------------

    function test_the_launcher_menu_pins_and_unpins_the_dock() {
        var labels = { pin: "Pin to dock", unpin: "Remove from dock" }
        var item = { id: "firefox.desktop", name: "Firefox", icon: "firefox", exec: "firefox" }
        var row = DockJS.menuRow("[]", item, labels)
        compare(row.title, "Pin to dock")
        compare(row.glyph, "dock")
        compare(row.run.kind, "dockPin")
        compare(row.dock, false)

        var pinned = DockJS.serializePinned([pin("firefox.desktop", "Firefox")])
        row = DockJS.menuRow(pinned, item, labels)
        compare(row.title, "Remove from dock")
        compare(row.glyph, "remove")
        compare(row.dock, true)
    }

    // --- the editor's Dock tab ---------------------------------------------

    Component {
        id: editorComponent

        DesktopEditMode {
            width: 900
            height: 700
            monitor: "DP-1"
            strings: ({ "dock.enabled": "Show the dock", "dock.edge": "Edge",
                        "dock.autohide": "Hide until the pointer reaches the edge",
                        "dock.attach": "Position", "dock.attached": "Attached",
                        "dock.floating": "Floating", "dock.magnify": "Magnification",
                        "dock.pinned": "Pinned apps",
                        "dock.pinned.empty": "Pin apps from the launcher's menu.",
                        "dock.widgets": "Dock widgets",
                        "dock.widgetsNotice": "Widgets arrive in the next phase.",
                        "dock.edge.bottom": "Bottom", "dock.edge.top": "Top",
                        "dock.edge.left": "Left", "dock.edge.right": "Right",
                        "dock.magnify.none": "None", "dock.magnify.planet": "Planet",
                        "dock.magnify.individual": "Individual",
                        "dock.magnifyRange": "Reach", "dock.magnifyScale": "Size" })
            dock: ({ enabled: false, edge: "bottom", autohide: false, attached: true,
                     magnify: "planet", magnifyRange: 2, magnifyScale: 1.32, pinned: "[]" })
        }
    }

    function test_the_editor_has_a_dock_tab_with_every_option() {
        var editor = createTemporaryObject(editorComponent, testCase, { active: true })
        wait(20)
        compare(editor.tabs.map(function (tab) { return tab.key }), ["bar", "desktop", "dock", "panel"])
        editor.tab = "dock"
        wait(20)
        verify(findChild(editor, "desktopEditDock").visible)
        for (var i = 0; i < ["dockEnabled", "dockEdge", "dockAutohide", "dockAttached",
                             "dockMagnify", "dockMagnifyRange", "dockMagnifyScale",
                             "dockMagnifyPreview", "dockWidgetArea"].length; i++) {
            var name = ["dockEnabled", "dockEdge", "dockAutohide", "dockAttached",
                        "dockMagnify", "dockMagnifyRange", "dockMagnifyScale",
                        "dockMagnifyPreview", "dockWidgetArea"][i]
            verify(findChild(editor, name) !== null, name)
        }
    }

    function test_the_editor_writes_each_dock_preference() {
        var editor = createTemporaryObject(editorComponent, testCase, { active: true })
        var spy = watch(editor, "prefChanged")
        wait(20)
        editor.setDock("dockEnabled", true)
        compare(spy.signalArguments[0][0], "dockEnabled")
        compare(spy.signalArguments[0][1], true)
        editor.setDock("dockEdge", "left")
        compare(spy.signalArguments[1][0], "dockEdge")
        compare(spy.signalArguments[1][1], "left")
        editor.setDock("dockAttached", false)
        compare(spy.signalArguments[2][1], false)
        editor.setDock("dockMagnify", "planet")
        compare(spy.signalArguments[3][1], "planet")
        editor.setDock("dockMagnifyRange", 4)
        compare(spy.signalArguments[4][1], 4)
        editor.setDock("dockMagnifyScale", 1.6)
        compare(spy.signalArguments[5][1], 1.6)
    }

    function test_the_range_shows_only_for_planet_and_the_preview_follows() {
        var editor = createTemporaryObject(editorComponent, testCase, { active: true })
        wait(20)
        editor.tab = "dock"
        wait(20)
        var preview = findChild(editor, "dockMagnifyPreview")
        verify(preview !== null)
        compare(preview.style, "planet")
        compare(preview.range, 2)
        compare(preview.factor, 1.32)
        verify(findChild(editor, "dockMagnifyRangeRow").visible)

        editor.dock = ({ enabled: true, edge: "bottom", autohide: false, attached: true,
                         magnify: "individual", magnifyRange: 3, magnifyScale: 1.5, pinned: "[]" })
        wait(20)
        verify(!findChild(editor, "dockMagnifyRangeRow").visible)
        verify(findChild(editor, "dockMagnifyScaleRow").visible)
        compare(preview.style, "individual")
        compare(preview.factor, 1.5)

        editor.dock = ({ enabled: true, edge: "bottom", autohide: false, attached: true,
                         magnify: "none", magnifyRange: 3, magnifyScale: 1.5, pinned: "[]" })
        wait(20)
        verify(!findChild(editor, "dockMagnifyScaleRow").visible)
    }

    function test_the_editor_reorders_and_removes_pinned_apps() {
        var editor = createTemporaryObject(editorComponent, testCase, {
            active: true,
            dock: ({ enabled: true, edge: "bottom", autohide: false, attached: true,
                     magnify: "planet", magnifyRange: 2, magnifyScale: 1.32,
                     pinned: DockJS.serializePinned(pinnedList()) })
        })
        var spy = watch(editor, "prefChanged")
        wait(20)
        compare(editor.dockPinnedList.length, 3)
        editor.moveDockPin(0, 1)
        var order = JSON.parse(spy.signalArguments[0][1]).map(function (p) { return p.name })
        compare(order.join(","), "Kitty,Firefox,Code")
        editor.removeDockPin(editor.dockPinnedList[0])
        var left = JSON.parse(spy.signalArguments[1][1]).map(function (p) { return p.name })
        compare(left.join(","), "Kitty,Code")
    }

    // --- dock widgets -------------------------------------------------------

    function test_dock_widgets_parse_serialize_and_position() {
        compare(DockJS.parseWidgets(""), [])
        compare(DockJS.parseWidgets("[]"), [])

        var parsed = DockJS.parseWidgets('[{"id":"clock","position":"start"},{"id":"ghost"},{"id":"clock","position":"end"}]')
        compare(parsed.length, 1)
        compare(parsed[0].id, "clock")
        compare(parsed[0].position, "start")

        var shorthand = DockJS.parseWidgets('["clock"]')
        compare(shorthand.length, 1)
        compare(shorthand[0].id, "clock")
        compare(shorthand[0].position, "end")

        var list = DockJS.setWidget([], "clock", true, "end")
        compare(DockJS.hasWidget(list, "clock"), true)
        compare(DockJS.widgetPosition(list, "clock"), "end")
        compare(DockJS.widgetsAt(list, "end").length, 1)
        compare(DockJS.widgetsAt(list, "start").length, 0)

        list = DockJS.setWidget(list, "clock", true, "start")
        compare(DockJS.widgetPosition(list, "clock"), "start")
        compare(DockJS.widgetsAt(list, "start").length, 1)

        list = DockJS.setWidget(list, "clock", false, "start")
        compare(DockJS.hasWidget(list, "clock"), false)
        compare(list.length, 0)

        var roundTrip = DockJS.parseWidgets(DockJS.serializeWidgets(DockJS.setWidget([], "clock", true, "start")))
        compare(roundTrip.length, 1)
        compare(roundTrip[0].id, "clock")
        compare(roundTrip[0].position, "start")
    }

    function test_dock_renders_clock_widget_at_start_or_end_without_click_popup() {
        var dock = createTemporaryObject(dockComponent, testCase, {
            pinned: pinnedList(),
            widgets: [{ id: "clock", position: "end" }],
            clock: ({
                format: "12h", amPm: true, dateFormat: "iso", dateFormatCustom: "",
                style: "full", analogBg: "circle", analogHands: "classic",
                font: "", weight: "", italic: false
            }),
            now: new Date(2026, 11, 5, 14, 5, 0)
        })
        verify(dock !== null)
        compare(dock.widgetCount, 1)
        compare(dock.hasContent, true)

        var clockEnd = findChild(dock, "dockClockEnd")
        verify(clockEnd !== null)
        verify(clockEnd.visible)
        var endDivider = findChild(dock, "dockEndDivider")
        verify(endDivider !== null)
        verify(endDivider.visible)

        dock.widgets = [{ id: "clock", position: "start" }]
        wait(20)
        var clockStart = findChild(dock, "dockClockStart")
        verify(clockStart !== null)
        verify(clockStart.visible)
        var startDivider = findChild(dock, "dockStartDivider")
        verify(startDivider !== null)
        compare(startDivider.visible, true)
    }

    function test_editor_dock_tab_toggles_clock_widget_and_position() {
        var editor = createTemporaryObject(editorComponent, testCase, { active: true })
        var spy = watch(editor, "prefChanged")
        wait(20)
        editor.tab = "dock"
        wait(20)

        verify(findChild(editor, "dockWidgetClock") !== null)
        verify(findChild(editor, "dockWidgetClockPositionRow") !== null)

        editor.setDockClock(true)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], "dockWidgets")
        var enabledWidgets = DockJS.parseWidgets(spy.signalArguments[0][1])
        compare(DockJS.hasWidget(enabledWidgets, "clock"), true)
        compare(DockJS.widgetPosition(enabledWidgets, "clock"), "end")

        editor.dock = ({
            enabled: false, edge: "bottom", autohide: false, attached: true,
            magnify: "planet", magnifyRange: 2, magnifyScale: 1.32, pinned: "[]",
            widgets: spy.signalArguments[0][1]
        })
        wait(20)

        editor.setDockClockPosition("start")
        compare(spy.count, 2)
        compare(spy.signalArguments[1][0], "dockWidgets")
        var movedWidgets = DockJS.parseWidgets(spy.signalArguments[1][1])
        compare(DockJS.hasWidget(movedWidgets, "clock"), true)
        compare(DockJS.widgetPosition(movedWidgets, "clock"), "start")
    }

    function test_dock_illuminates_app_and_shows_notification_count_badge() {
        var pinned = [pin("firefox.desktop", "Firefox"), pin("discord.desktop", "Discord")]
        var windows = [windowOf("0x1", "discord", "Discord", true)]
        var alerts = [
            { keys: ["discord"], urgent: false },
            { keys: ["discord"], urgent: true }
        ]
        for (var i = 0; i < 12; i++)
            alerts.push({ keys: ["firefox"], urgent: false })

        var model = DockJS.model(pinned, windows, alerts)
        compare(model[1].notifications, 2)
        compare(model[1].attention, true)
        compare(model[1].urgent, true)
        compare(model[0].notifications, 12)
        compare(model[0].attention, true)
        compare(model[0].urgent, false)

        var dock = createTemporaryObject(dockComponent, testCase, {
            pinned: pinned, windows: windows, alerts: alerts, notify: true
        })
        verify(dock !== null)
        wait(0)

        var discordTile = findChild(dock, "dockItem.pinned:discord")
        verify(discordTile !== null)
        compare(discordTile.hasAttention, true)
        compare(discordTile.hasUrgent, true)
        var discordBadge = findChild(discordTile, "dockBadge")
        verify(discordBadge !== null)
        compare(discordBadge.text, "2")
        compare(discordBadge.visible, true)

        var firefoxTile = findChild(dock, "dockItem.pinned:firefox")
        verify(firefoxTile !== null)
        compare(firefoxTile.hasAttention, true)
        compare(firefoxTile.hasUrgent, false)
        var firefoxBadge = findChild(firefoxTile, "dockBadge")
        verify(firefoxBadge !== null)
        compare(firefoxBadge.text, "9+")
        compare(firefoxBadge.visible, true)

        dock.notify = false
        wait(0)
        compare(discordTile.hasAttention, false)
        compare(firefoxTile.hasAttention, false)
        compare(discordBadge.text, "")
        compare(discordBadge.visible, false)
        compare(firefoxBadge.text, "")
        compare(firefoxBadge.visible, false)
    }
}
