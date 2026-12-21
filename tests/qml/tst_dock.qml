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

    Component {
        id: dockMenuComponent

        DockMenu {
            strings: ({
                "dock.menu.open": "Open",
                "dock.menu.newWindow": "New window",
                "dock.menu.focus": "Focus window",
                "dock.menu.openTo": "Open to",
                "dock.menu.pin": "Pin to dock",
                "dock.menu.unpin": "Remove from dock",
                "dock.menu.close": "Close",
                "dock.menu.editDock": "Edit dock",
                "dock.menu.moveToStart": "Move to start",
                "dock.menu.moveToEnd": "Move to end",
                "dock.menu.hideWidget": "Hide widget",
                "dock.widget.position.start": "Start",
                "dock.widget.position.end": "End",
                "dock.menu.workspace": "Workspace",
                "dock.menu.pinned": "Pinned",
                "dock.menu.openStatus": "Open"
            })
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

    // --- context menu: workspace batch, anchor & M3E card ------------------

    function test_workspace_batch_lists_ten_and_marks_active_and_occupied() {
        var b1 = DockJS.workspaceBatch(2, 10)
        compare(b1.block, 0)
        compare(b1.start, 1)
        compare(b1.end, 10)
        compare(b1.items.length, 10)
        compare(b1.items[1].id, 2)
        compare(b1.items[1].active, true)
        for (var i = 0; i < b1.items.length; i++) {
            if (i !== 1)
                compare(b1.items[i].active, false)
        }

        var b10 = DockJS.workspaceBatch(10, 40)
        compare(b10.start, 1)
        compare(b10.end, 10)
        compare(b10.items[9].active, true)

        var b11 = DockJS.workspaceBatch(11, 40)
        compare(b11.start, 11)
        compare(b11.end, 20)
        compare(b11.items[0].active, true)

        var b35 = DockJS.workspaceBatch(35, 40, [{ id: 32, occupied: true }, { id: 35, occupied: true }])
        compare(b35.block, 3)
        compare(b35.start, 31)
        compare(b35.end, 40)
        compare(b35.items[1].occupied, true)
        compare(b35.items[4].id, 35)
        compare(b35.items[4].active, true)

        var b35SmallMax = DockJS.workspaceBatch(35, 10)
        compare(b35SmallMax.start, 31)
        compare(b35SmallMax.end, 40)
        verify(b35SmallMax.totalBlocks >= 4)

        var bOverride = DockJS.workspaceBatch(2, 30, [], 2)
        compare(bOverride.block, 2)
        compare(bOverride.start, 21)
        compare(bOverride.end, 30)
    }

    function test_menu_anchor_places_beside_tile_and_clamps_to_screen() {
        var menuW = 284
        var menuH = 240
        var screenW = 1920
        var screenH = 1080
        var margin = 12
        var gap = 8

        var bottomRect = Qt.rect(400, 1000, 48, 48)
        var bottomPos = DockJS.menuAnchor("bottom", bottomRect, menuW, menuH, screenW, screenH, margin, gap)
        verify(bottomPos.y + menuH <= bottomRect.y)
        verify(bottomPos.x >= margin && bottomPos.x + menuW <= screenW - margin)
        verify(bottomPos.y >= margin)

        var topRect = Qt.rect(400, 16, 48, 48)
        var topPos = DockJS.menuAnchor("top", topRect, menuW, menuH, screenW, screenH, margin, gap)
        verify(topPos.y >= topRect.y + topRect.height)

        var leftRect = Qt.rect(16, 400, 48, 48)
        var leftPos = DockJS.menuAnchor("left", leftRect, menuW, menuH, screenW, screenH, margin, gap)
        verify(leftPos.x >= leftRect.x + leftRect.width)

        var rightRect = Qt.rect(1856, 400, 48, 48)
        var rightPos = DockJS.menuAnchor("right", rightRect, menuW, menuH, screenW, screenH, margin, gap)
        verify(rightPos.x + menuW <= rightRect.x)

        var nearLeft = DockJS.menuAnchor("bottom", Qt.rect(4, 1000, 48, 48), menuW, menuH, screenW, screenH, margin, gap)
        compare(nearLeft.x, margin)

        var nearRight = DockJS.menuAnchor("bottom", Qt.rect(1870, 1000, 48, 48), menuW, menuH, screenW, screenH, margin, gap)
        compare(nearRight.x, screenW - menuW - margin)

        var nearTop = DockJS.menuAnchor("left", Qt.rect(16, 4, 48, 48), menuW, menuH, screenW, screenH, margin, gap)
        compare(nearTop.y, margin)

        var nearBottom = DockJS.menuAnchor("right", Qt.rect(1856, 1030, 48, 48), menuW, menuH, screenW, screenH, margin, gap)
        compare(nearBottom.y, screenH - menuH - margin)
    }

    function test_dock_menu_closed_pinned_app_actions_and_m3e_geometry() {
        var app = { id: "firefox.desktop", desktop: "firefox.desktop", name: "Firefox", open: false, active: false, workspace: 0 }
        var menu = createTemporaryObject(dockMenuComponent, testCase, {
            app: app,
            pinned: true,
            canLaunch: true
        })
        verify(menu !== null)
        wait(0)

        var openSpy = watch(menu, "openRequested")
        var pinSpy = watch(menu, "togglePinRequested")
        var editSpy = watch(menu, "editDockRequested")

        var openRow = findChild(menu, "dockMenuAction.open")
        var openToRow = findChild(menu, "dockMenuAction.openTo")
        var pinRow = findChild(menu, "dockMenuAction.togglePin")
        var editRow = findChild(menu, "dockMenuAction.editDock")
        verify(openRow !== null && openRow.visible)
        verify(openToRow !== null && openToRow.visible)
        verify(pinRow !== null && pinRow.visible)
        verify(editRow !== null && editRow.visible)
        compare(findChild(menu, "dockMenuAction.close"), null)
        compare(findChild(menu, "dockMenuAction.newWindow"), null)

        var rowTokens = VitrailTokens.desktopEdit.menuRow
        var firstBg = findChild(openRow, "rowBg")
        var middleBg = findChild(openToRow, "rowBg")
        var lastBg = findChild(editRow, "rowBg")
        verify(firstBg !== null && middleBg !== null && lastBg !== null)
        compare(firstBg.topLeftRadius, rowTokens.radiusOuter)
        compare(firstBg.bottomLeftRadius, rowTokens.radiusInner)
        compare(middleBg.topLeftRadius, rowTokens.radiusInner)
        compare(middleBg.bottomLeftRadius, rowTokens.radiusInner)
        compare(lastBg.bottomLeftRadius, rowTokens.radiusOuter)
        compare(lastBg.topLeftRadius, rowTokens.radiusInner)

        mouseClick(openRow, openRow.width / 2, openRow.height / 2)
        compare(openSpy.count, 1)

        mouseClick(pinRow, pinRow.width / 2, pinRow.height / 2)
        compare(pinSpy.count, 1)

        mouseClick(editRow, editRow.width / 2, editRow.height / 2)
        compare(editSpy.count, 1)
    }

    function test_dock_menu_open_app_actions_and_close() {
        var activeApp = { id: "kitty.desktop", name: "Kitty", open: true, active: true, address: "0x1", workspace: 2 }
        var menu = createTemporaryObject(dockMenuComponent, testCase, {
            app: activeApp,
            pinned: true,
            canLaunch: true
        })
        verify(menu !== null)
        wait(0)

        var openSpy = watch(menu, "openRequested")
        var closeSpy = watch(menu, "closeRequested")

        var newWinRow = findChild(menu, "dockMenuAction.newWindow")
        var openToRow = findChild(menu, "dockMenuAction.openTo")
        var pinRow = findChild(menu, "dockMenuAction.togglePin")
        var closeRow = findChild(menu, "dockMenuAction.close")
        verify(newWinRow !== null && newWinRow.visible)
        verify(openToRow !== null && openToRow.visible)
        verify(pinRow !== null && pinRow.visible)
        verify(closeRow !== null && closeRow.visible)
        compare(findChild(menu, "dockMenuAction.focus"), null)

        mouseClick(newWinRow, newWinRow.width / 2, newWinRow.height / 2)
        compare(openSpy.count, 1)

        mouseClick(closeRow, closeRow.width / 2, closeRow.height / 2)
        compare(closeSpy.count, 1)

        var inactiveApp = { id: "code.desktop", name: "Code", open: true, active: false, address: "0x2", workspace: 4 }
        var inactiveMenu = createTemporaryObject(dockMenuComponent, testCase, {
            app: inactiveApp,
            pinned: false,
            canLaunch: true
        })
        verify(inactiveMenu !== null)
        wait(0)

        var focusSpy = watch(inactiveMenu, "focusRequested")
        var focusRow = findChild(inactiveMenu, "dockMenuAction.focus")
        verify(focusRow !== null && focusRow.visible)
        mouseClick(focusRow, focusRow.width / 2, focusRow.height / 2)
        compare(focusSpy.count, 1)
    }

    function test_dock_menu_open_to_submenu_and_escape_navigation() {
        var app = { id: "firefox.desktop", name: "Firefox", open: false, active: false, workspace: 0 }
        var menu = createTemporaryObject(dockMenuComponent, testCase, {
            app: app,
            pinned: true,
            canLaunch: true,
            activeWorkspace: 35,
            maxWorkspaces: 40,
            workspaces: [{ id: 32, occupied: true }, { id: 35, occupied: true }]
        })
        verify(menu !== null)
        wait(0)

        var openToSpy = watch(menu, "openToWorkspaceRequested")
        var dismissSpy = watch(menu, "dismissed")

        var openToRow = findChild(menu, "dockMenuAction.openTo")
        verify(openToRow !== null)
        mouseClick(openToRow, openToRow.width / 2, openToRow.height / 2)
        compare(menu.page, "workspaces")
        wait(0)

        for (var id = 31; id <= 40; id++) {
            var tile = findChild(menu, "dockMenuWorkspace." + id)
            verify(tile !== null && tile.visible, "missing workspace tile " + id)
        }
        compare(findChild(menu, "dockMenuWorkspace.35").isCurrent, true)
        compare(findChild(menu, "dockMenuWorkspace.32").isOccupied, true)

        var tile37 = findChild(menu, "dockMenuWorkspace.37")
        mouseClick(tile37, tile37.width / 2, tile37.height / 2)
        compare(openToSpy.count, 1)
        compare(openToSpy.signalArguments[0][1], 37)

        var backRow = findChild(menu, "dockMenuBack")
        verify(backRow !== null && backRow.visible)
        mouseClick(backRow, backRow.width / 2, backRow.height / 2)
        compare(menu.page, "main")

        mouseClick(openToRow, openToRow.width / 2, openToRow.height / 2)
        compare(menu.page, "workspaces")
        menu.forceActiveFocus()
        keyClick(Qt.Key_Escape)
        compare(menu.page, "main")
        compare(dismissSpy.count, 0)

        keyClick(Qt.Key_Escape)
        compare(dismissSpy.count, 1)
    }

    function test_right_clicking_a_dock_app_requests_context_menu_and_keeps_autohide_dock_open() {
        var dock = createTemporaryObject(dockComponent, testCase, {
            pinned: pinnedList(),
            autohide: true,
            revealed: false,
            menuOpen: false
        })
        verify(dock !== null)
        wait(0)
        verify(!dock.shown)

        var spy = watch(dock, "contextMenuRequested")
        var tile = findChild(dock, "dockItem.pinned:firefox")
        verify(tile !== null)

        mouseClick(tile, tile.width / 2, tile.height / 2, Qt.RightButton)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0].id, "firefox.desktop")
        var rect = spy.signalArguments[0][1]
        verify(rect !== null && rect.width > 0 && rect.height > 0)

        dock.menuOpen = true
        verify(dock.shown)
        dock.menuOpen = false
        verify(!dock.shown)
    }

    // --- drag-and-drop for pinned & open apps -------------------------------

    function test_open_apps_order_and_drag_math() {
        var pinned = [pin("firefox.desktop", "Firefox"), pin("kitty.desktop", "Kitty")]
        var windows = [
            windowOf("0x1", "nautilus", "Files", false),
            windowOf("0x2", "gimp", "Image", false),
            windowOf("0x3", "vlc", "Video", false)
        ]

        var custom = DockJS.model(pinned, windows, [], ["vlc", "nautilus"])
        compare(custom.length, 5)
        compare(custom.map(function (item) { return item.id }).join(","),
                "firefox.desktop,kitty.desktop,vlc,nautilus,gimp")

        var orderedOnly = DockJS.orderOpenApps(DockJS.openApps(windows), ["gimp", "vlc"])
        compare(orderedOnly.map(function (item) { return item.id }).join(","), "gimp,vlc,nautilus")

        var pinBounds = DockJS.dragBounds(0, 2, 5)
        compare(pinBounds.min, 0)
        compare(pinBounds.max, 1)

        var openBounds = DockJS.dragBounds(3, 2, 5)
        compare(openBounds.min, 2)
        compare(openBounds.max, 4)

        compare(DockJS.clampedDropIndex(0, 500, 48, 2, 5), 1)
        compare(DockJS.clampedDropIndex(2, -500, 48, 2, 5), 2)
        compare(DockJS.clampedDropIndex(2, 96, 48, 2, 5), 4)

        compare(DockJS.dragShift(0, -1, -1, 48), 0)
        compare(DockJS.dragShift(2, 2, 4, 48), 0)
        compare(DockJS.dragShift(3, 2, 4, 48), -48)
        compare(DockJS.dragShift(4, 2, 4, 48), -48)
        compare(DockJS.dragShift(1, 2, 4, 48), 0)
        compare(DockJS.dragShift(2, 4, 2, 48), 48)
        compare(DockJS.dragShift(3, 4, 2, 48), 48)

        var movedOpen = DockJS.moveOpen(custom, 2, 2, 4)
        compare(movedOpen.join(","), "nautilus,gimp,vlc")
    }

    function test_dock_reorders_open_unpinned_apps_and_keeps_pinned_separate() {
        var dock = createTemporaryObject(dockComponent, testCase, {
            width: 480,
            pinned: [pin("firefox.desktop", "Firefox"), pin("kitty.desktop", "Kitty")],
            windows: [
                windowOf("0x1", "nautilus", "Files", false),
                windowOf("0x2", "gimp", "Image", false),
                windowOf("0x3", "vlc", "Video", false)
            ],
            openOrder: ["nautilus", "gimp", "vlc"]
        })
        verify(dock !== null)
        wait(0)

        var pinnedSpy = watch(dock, "reordered")
        var openSpy = watch(dock, "openReordered")

        var nautilusTile = findChild(dock, "dockItem.open:nautilus")
        var gimpTile = findChild(dock, "dockItem.open:gimp")
        var vlcTile = findChild(dock, "dockItem.open:vlc")
        verify(nautilusTile !== null && gimpTile !== null && vlcTile !== null)
        compare(nautilusTile.pinnedCount, 2)

        // Simulate an active drag from slot 2 (nautilus) to slot 4 (vlc)
        nautilusTile.dragStarted()
        nautilusTile.dragMoved(2, 4)
        compare(dock.dragging, true)
        compare(dock.dragFrom, 2)
        compare(dock.dragTo, 4)
        tryVerify(function () { return gimpTile.shiftOffset < 0 }, 1000)
        tryVerify(function () { return vlcTile.shiftOffset < 0 }, 1000)

        nautilusTile.dragEnded()
        nautilusTile.dragFinished(2, 4)
        compare(dock.dragging, false)
        compare(dock.dragFrom, -1)
        compare(pinnedSpy.count, 0)
        compare(openSpy.count, 1)
        compare(openSpy.signalArguments[0][0].join(","), "gimp,vlc,nautilus")

        // Also verify real pointer drag in dock coordinates (pointer moves smoothly across dock)
        dock.openOrder = openSpy.signalArguments[0][0]
        wait(0)
        var firstOpen = findChild(dock, "dockItem.open:gimp")
        verify(firstOpen !== null)
        var step = firstOpen.step
        var origin = firstOpen.mapToItem(dock, firstOpen.width / 2, firstOpen.height / 2)
        mousePress(dock, origin.x, origin.y, Qt.LeftButton)
        mouseMove(dock, origin.x + 12, origin.y, 10)
        verify(firstOpen.dragging)
        mouseMove(dock, origin.x + step, origin.y, 10)
        mouseMove(dock, origin.x + step * 2, origin.y, 10)
        compare(firstOpen.dropAt, 4)
        mouseRelease(dock, origin.x + step * 2, origin.y, Qt.LeftButton)
        compare(openSpy.count, 2)
        compare(openSpy.signalArguments[1][0].join(","), "vlc,nautilus,gimp")
        compare(pinnedSpy.count, 0)

        // And verify dragging a pinned app reorders pinned without touching open apps
        var firstPinned = findChild(dock, "dockItem.pinned:firefox")
        verify(firstPinned !== null)
        var pinOrigin = firstPinned.mapToItem(dock, firstPinned.width / 2, firstPinned.height / 2)
        mousePress(dock, pinOrigin.x, pinOrigin.y, Qt.LeftButton)
        mouseMove(dock, pinOrigin.x + 12, pinOrigin.y, 10)
        mouseMove(dock, pinOrigin.x + step, pinOrigin.y, 10)
        compare(firstPinned.dropAt, 1)
        mouseRelease(dock, pinOrigin.x + step, pinOrigin.y, Qt.LeftButton)
        compare(pinnedSpy.count, 1)
        compare(JSON.parse(pinnedSpy.signalArguments[0][0]).map(function (p) { return p.name }).join(","),
                "Kitty,Firefox")
        compare(openSpy.count, 2)
    }

    // --- clock widget context menu ------------------------------------------

    function test_right_clicking_dock_clock_requests_widget_context_menu() {
        var dock = createTemporaryObject(dockComponent, testCase, {
            width: 480,
            pinned: pinnedList(),
            widgets: [{ id: "clock", position: "start" }],
            strings: ({ "panel.widget.clock": "Clock" })
        })
        verify(dock !== null)
        wait(0)

        var spy = watch(dock, "contextMenuRequested")
        var clockStart = findChild(dock, "dockClockStart")
        verify(clockStart !== null && clockStart.visible)

        mouseClick(clockStart, clockStart.width / 2, clockStart.height / 2, Qt.RightButton)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0].kind, "widget")
        compare(spy.signalArguments[0][0].id, "clock")
        compare(spy.signalArguments[0][0].position, "start")
        compare(spy.signalArguments[0][0].icon, "schedule")
        var rect = spy.signalArguments[0][1]
        verify(rect !== null && rect.width > 0 && rect.height > 0)

        dock.widgets = [{ id: "clock", position: "end" }]
        wait(0)
        var clockEnd = findChild(dock, "dockClockEnd")
        verify(clockEnd !== null && clockEnd.visible)
        mouseClick(clockEnd, clockEnd.width / 2, clockEnd.height / 2, Qt.RightButton)
        compare(spy.count, 2)
        compare(spy.signalArguments[1][0].kind, "widget")
        compare(spy.signalArguments[1][0].id, "clock")
        compare(spy.signalArguments[1][0].position, "end")
    }

    function test_dock_menu_widget_actions_for_clock() {
        var menu = createTemporaryObject(dockMenuComponent, testCase, {
            app: { kind: "widget", id: "clock", name: "Clock", position: "start", icon: "schedule" }
        })
        verify(menu !== null)
        wait(0)

        compare(menu.isWidget, true)
        var moveSpy = watch(menu, "moveWidgetRequested")
        var editSpy = watch(menu, "editDockRequested")
        var removeSpy = watch(menu, "removeWidgetRequested")

        var moveRow = findChild(menu, "dockMenuAction.moveToEnd")
        var editRow = findChild(menu, "dockMenuAction.editDock")
        var hideRow = findChild(menu, "dockMenuAction.hideWidget")
        verify(moveRow !== null && moveRow.visible)
        verify(editRow !== null && editRow.visible)
        verify(hideRow !== null && hideRow.visible)
        compare(findChild(menu, "dockMenuAction.open"), null)
        compare(findChild(menu, "dockMenuAction.openTo"), null)
        compare(findChild(menu, "dockMenuAction.togglePin"), null)

        mouseClick(moveRow, moveRow.width / 2, moveRow.height / 2)
        compare(moveSpy.count, 1)
        compare(moveSpy.signalArguments[0][0], "clock")
        compare(moveSpy.signalArguments[0][1], "end")

        mouseClick(editRow, editRow.width / 2, editRow.height / 2)
        compare(editSpy.count, 1)

        mouseClick(hideRow, hideRow.width / 2, hideRow.height / 2)
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "clock")

        var endMenu = createTemporaryObject(dockMenuComponent, testCase, {
            app: { kind: "widget", id: "clock", name: "Clock", position: "end", icon: "schedule" }
        })
        verify(endMenu !== null)
        wait(0)
        var endMoveSpy = watch(endMenu, "moveWidgetRequested")
        var moveStartRow = findChild(endMenu, "dockMenuAction.moveToStart")
        verify(moveStartRow !== null && moveStartRow.visible)
        mouseClick(moveStartRow, moveStartRow.width / 2, moveStartRow.height / 2)
        compare(endMoveSpy.count, 1)
        compare(endMoveSpy.signalArguments[0][0], "clock")
        compare(endMoveSpy.signalArguments[0][1], "start")
    }

    // --- media widget -------------------------------------------------------

    function test_dock_media_widget_coexistence_with_clock() {
        var widgets = DockJS.setWidget([], "media", true, "end")
        verify(DockJS.hasWidget(widgets, "media"))
        compare(DockJS.widgetPosition(widgets, "media"), "end")

        widgets = DockJS.setWidget(widgets, "clock", true, "start")
        verify(DockJS.hasWidget(widgets, "media"))
        verify(DockJS.hasWidget(widgets, "clock"))
        compare(DockJS.widgetPosition(widgets, "media"), "end")
        compare(DockJS.widgetPosition(widgets, "clock"), "start")

        // Moving media preserves clock
        widgets = DockJS.setWidget(widgets, "media", true, "start")
        compare(DockJS.widgetPosition(widgets, "media"), "start")
        verify(DockJS.hasWidget(widgets, "clock"))
        compare(DockJS.widgetPosition(widgets, "clock"), "start")

        // Moving clock preserves media
        widgets = DockJS.setWidget(widgets, "clock", true, "end")
        compare(DockJS.widgetPosition(widgets, "clock"), "end")
        compare(DockJS.widgetPosition(widgets, "media"), "start")

        // Removing media preserves clock
        var withoutMedia = DockJS.setWidget(widgets, "media", false, "start")
        verify(!DockJS.hasWidget(withoutMedia, "media"))
        verify(DockJS.hasWidget(withoutMedia, "clock"))
        compare(DockJS.widgetPosition(withoutMedia, "clock"), "end")

        // Removing clock preserves media
        var withoutClock = DockJS.setWidget(widgets, "clock", false, "end")
        verify(DockJS.hasWidget(withoutClock, "media"))
        verify(!DockJS.hasWidget(withoutClock, "clock"))
        compare(DockJS.widgetPosition(withoutClock, "media"), "start")

        var roundTrip = DockJS.parseWidgets(DockJS.serializeWidgets(widgets))
        verify(DockJS.hasWidget(roundTrip, "media"))
        verify(DockJS.hasWidget(roundTrip, "clock"))
    }

    function test_dock_media_widget_renders_tooltip_and_click_signals() {
        var dock = createTemporaryObject(dockComponent, testCase, {
            width: 600,
            pinned: pinnedList(),
            previewMode: true,
            widgets: [{ id: "media", position: "end" }],
            strings: ({
                "panel.widget.media": "Now playing",
                "media.playing": "Playing",
                "media.paused": "Paused",
                "media.nothing": "Nothing playing"
            })
        })
        verify(dock !== null)
        wait(0)

        var mediaClickedSpy = watch(dock, "mediaClicked")
        var menuSpy = watch(dock, "contextMenuRequested")

        var mediaEnd = findChild(dock, "dockMediaEnd")
        var mediaStart = findChild(dock, "dockMediaStart")
        verify(mediaEnd !== null && mediaEnd.visible)
        verify(mediaStart !== null && !mediaStart.visible)
        compare(mediaEnd.tooltip, "Midnight Stained Glass — Vitrail Ensemble")
        compare(mediaEnd.tooltipDetail, "Playing")

        mouseClick(mediaEnd, mediaEnd.width / 2, mediaEnd.height / 2, Qt.LeftButton)
        compare(mediaClickedSpy.count, 1)
        compare(mediaClickedSpy.signalArguments[0][0], mediaEnd)
        var clickRect = mediaClickedSpy.signalArguments[0][1]
        verify(clickRect !== null && clickRect.width > 0 && clickRect.height > 0)

        mouseClick(mediaEnd, mediaEnd.width / 2, mediaEnd.height / 2, Qt.RightButton)
        compare(menuSpy.count, 1)
        compare(menuSpy.signalArguments[0][0].kind, "widget")
        compare(menuSpy.signalArguments[0][0].id, "media")
        compare(menuSpy.signalArguments[0][0].position, "end")
        var menuRect = menuSpy.signalArguments[0][1]
        verify(menuRect !== null && menuRect.width > 0 && menuRect.height > 0)

        dock.widgets = [{ id: "media", position: "start" }]
        waitForRendering(dock)
        verify(mediaStart.visible)
        verify(!mediaEnd.visible)
        tryVerify(function () { return mediaStart.width > 0 && mediaStart.height > 0 }, 1000)
        compare(mediaStart.tooltip, "Midnight Stained Glass — Vitrail Ensemble")

        mouseClick(mediaStart, mediaStart.width / 2, mediaStart.height / 2, Qt.LeftButton)
        compare(mediaClickedSpy.count, 2)
        compare(mediaClickedSpy.signalArguments[1][0], mediaStart)

        mouseClick(mediaStart, mediaStart.width / 2, mediaStart.height / 2, Qt.RightButton)
        compare(menuSpy.count, 2)
        compare(menuSpy.signalArguments[1][0].kind, "widget")
        compare(menuSpy.signalArguments[1][0].id, "media")
        compare(menuSpy.signalArguments[1][0].position, "start")
    }
}
