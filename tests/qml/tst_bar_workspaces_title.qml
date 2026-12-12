import QtQuick
import QtTest
import "../../bar/workspaces"
import "../../bar/workspaces/workspaces.js" as Workspaces
import "../../bar/window"
import "../../kit"

// The bar's workspace pills and window title: the workspace mapping (existing,
// active, occupied), the app icon by window class, the title's elision and
// hiding, and the tooltip both elements read (bar/workspaces, bar/window).
TestCase {
    id: testCase

    name: "BarWorkspacesTitle"
    when: windowShown
    visible: true
    width: 800
    height: 600

    readonly property var words: ({
        "bar.widget.workspaces.help": "Click a workspace to switch to it",
        "bar.widget.workspaces.tooltip": "Workspace %1",
        "bar.widget.title.help": "The active window",
        "bar.widget.title.tooltip": "Active window"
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

    function windowAt(address, klass, title) {
        return { address: address, title: title || klass, lastIpcObject: { class: klass } }
    }

    function workspace(id, focused, windows) {
        return { id: id, name: String(id), focused: focused === true, toplevels: windows || [] }
    }

    function displayEntry(id, occupied, active, name) {
        var label = name || String(id)
        return { id: id, name: label, label: label,
                 active: active === true, occupied: occupied === true,
                 klass: "", title: "",
                 exists: occupied === true || active === true }
    }

    function ids(entries) {
        return entries.map(function (entry) { return entry.id })
    }

    // --- the workspace mapping ------------------------------------------------

    function test_collect_reads_a_quickshell_sequence() {
        // `Hyprland.workspaces.values` arrives as a QJSValue sequence: length
        // and indices, but not an Array. Treating it as "not an array" empties
        // the pills, which is exactly what the bar did.
        var sequence = ({ length: 2, 0: workspace(1, true, []), 1: workspace(2, false, []) })
        var entries = Workspaces.collect(sequence, "")
        compare(entries.length, 2)
        compare(entries[0].id, 1)
        compare(entries[1].id, 2)
    }

    function test_collect_lists_existing_workspaces_in_number_order() {
        var entries = Workspaces.collect([
            workspace(3, false, []),
            workspace(1, true, []),
            workspace(2, false, [windowAt("abc", "firefox", "Mozilla Firefox")])
        ], "abc")
        compare(entries.length, 3)
        compare(entries.map(function (entry) { return entry.id }), [1, 2, 3])
        compare(entries[0].active, true)
        compare(entries[0].occupied, false)
        compare(entries[1].occupied, true)
    }

    function test_only_the_focused_workspace_is_active() {
        var entries = Workspaces.collect([
            workspace(1, false, []),
            workspace(2, true, [])
        ], "")
        compare(entries[0].active, false)
        compare(entries[1].active, true)
    }

    function test_a_window_makes_a_workspace_occupied_even_without_a_model() {
        var entries = Workspaces.collect([{ id: 4, name: "4", focused: false, windows: 2 }], "")
        compare(entries[0].occupied, true)
        compare(entries[0].klass, "")
    }

    function test_special_workspaces_stay_out_of_the_pills() {
        var entries = Workspaces.collect([
            { id: -99, name: "special:scratch", focused: false, toplevels: [] }
        ], "")
        compare(entries.length, 0)
    }

    function test_the_active_window_names_its_workspace_and_the_last_one_otherwise() {
        var windows = [windowAt("a", "kitty", "Terminal"), windowAt("b", "firefox", "Mozilla Firefox")]
        var active = Workspaces.collect([workspace(5, true, windows)], "a")
        compare(active[0].klass, "kitty")
        compare(active[0].title, "Terminal")
        var resting = Workspaces.collect([workspace(5, false, windows)], "gone")
        compare(resting[0].klass, "firefox")
        compare(resting[0].title, "Mozilla Firefox")
    }

    // --- the app icon by class ------------------------------------------------

    function test_the_app_icon_comes_from_the_desktop_entry() {
        var entries = [
            { id: "firefox.desktop", name: "Firefox", startupClass: "Firefox", icon: "firefox" },
            { id: "kitty.desktop", name: "kitty", startupClass: "kitty", icon: "kitty" },
            { id: "org.example.Editor.desktop", name: "Editor", startupClass: "ExampleEditor", icon: "editor" }
        ]
        compare(Workspaces.iconFor(entries, "firefox"), "firefox")
        compare(Workspaces.iconFor(entries, "Firefox"), "firefox")
        compare(Workspaces.iconFor(entries, "ExampleEditor"), "editor")
        compare(Workspaces.iconFor(entries, "kitty"), "kitty")
    }

    function test_an_unknown_class_falls_back_to_its_own_icon_name() {
        compare(Workspaces.iconFor([], "SomeApp"), "someapp")
        compare(Workspaces.iconFor([], ""), "")
    }

    // --- blocks and numerals --------------------------------------------------

    function test_the_blocks_are_ten_wide_and_wrap() {
        compare(Workspaces.blockCount(50), 5)
        compare(Workspaces.blockCount(10), 1)
        compare(Workspaces.blockCount(1000), 100)
        compare(Workspaces.blockOf(1), 0)
        compare(Workspaces.blockOf(10), 0)
        compare(Workspaces.blockOf(11), 1)
        compare(Workspaces.blockOf(50), 4)
        compare(Workspaces.blockFor(12, 50), 1)
        // An active workspace beyond the navigable total lands on the last block.
        compare(Workspaces.blockFor(55, 50), 4)
        compare(Workspaces.normalizeBlock(-1, 50), 4)
        compare(Workspaces.normalizeBlock(5, 50), 0)
    }

    function test_a_page_shows_the_minimum_and_extends_to_the_highest_occupied() {
        var entries = [displayEntry(1, true), displayEntry(2, true), displayEntry(8, true)]
        var first = Workspaces.page(entries, 0, 5, 50, "arabic")
        compare(first.block, 0)
        compare(first.count, 5)
        compare(ids(first.entries), [1, 2, 3, 4, 5, 6, 7, 8])
        compare(first.entries[2].exists, false)
        compare(first.entries[7].exists, true)

        var second = Workspaces.page(entries, 1, 5, 50, "arabic")
        compare(ids(second.entries), [11, 12, 13, 14, 15])
        compare(second.entries[0].exists, false)

        // The minimum cannot make a block wider than ten.
        var full = []
        for (var i = 1; i <= 20; i++)
            full.push(displayEntry(i, true))
        compare(Workspaces.page(full, 0, 10, 50, "arabic").entries.length, 10)
        compare(ids(Workspaces.page(full, 4, 5, 50, "arabic").entries), [41, 42, 43, 44, 45])
        // The total caps the last block, not the page size.
        compare(Workspaces.page(full, 0, 5, 10, "arabic").count, 1)
    }

    function test_a_workspace_without_windows_or_a_monitor_stays_out() {
        var entries = [
            displayEntry(1, true),
            displayEntry(2, false, true),
            { id: 7, name: "7", label: "7", active: false, occupied: false,
              klass: "", title: "", exists: false }
        ]
        compare(ids(Workspaces.page(entries, 0, 5, 50, "arabic").entries), [1, 2, 3, 4, 5])
    }

    function test_the_numerals_write_arabic_japanese_and_roman() {
        compare(Workspaces.numberLabel(1, "arabic"), "1")
        compare(Workspaces.numberLabel(10, "arabic"), "10")
        compare(Workspaces.numberLabel(1, "japanese"), "一")
        compare(Workspaces.numberLabel(4, "japanese"), "四")
        compare(Workspaces.numberLabel(10, "japanese"), "十")
        compare(Workspaces.numberLabel(11, "japanese"), "十一")
        compare(Workspaces.numberLabel(20, "japanese"), "二十")
        compare(Workspaces.numberLabel(21, "japanese"), "二十一")
        compare(Workspaces.numberLabel(100, "japanese"), "百")
        compare(Workspaces.numberLabel(111, "japanese"), "百十一")
        compare(Workspaces.numberLabel(1000, "japanese"), "千")
        compare(Workspaces.numberLabel(1, "roman"), "I")
        compare(Workspaces.numberLabel(4, "roman"), "IV")
        compare(Workspaces.numberLabel(9, "roman"), "IX")
        compare(Workspaces.numberLabel(14, "roman"), "XIV")
        compare(Workspaces.numberLabel(40, "roman"), "XL")
        compare(Workspaces.numberLabel(90, "roman"), "XC")
        compare(Workspaces.numberLabel(400, "roman"), "CD")
        compare(Workspaces.numberLabel(900, "roman"), "CM")
        compare(Workspaces.numberLabel(1000, "roman"), "M")
    }

    function test_the_numerals_write_korean_hangul() {
        compare(Workspaces.numberLabel(1, "korean"), "일")
        compare(Workspaces.numberLabel(4, "korean"), "사")
        compare(Workspaces.numberLabel(10, "korean"), "십")
        compare(Workspaces.numberLabel(11, "korean"), "십일")
        compare(Workspaces.numberLabel(20, "korean"), "이십")
        compare(Workspaces.numberLabel(21, "korean"), "이십일")
        compare(Workspaces.numberLabel(100, "korean"), "백")
        compare(Workspaces.numberLabel(111, "korean"), "백십일")
        compare(Workspaces.numberLabel(1000, "korean"), "천")

        var page = Workspaces.page([
            displayEntry(3, true),
            displayEntry(4, true, false, "web")
        ], 0, 5, 50, "korean")
        compare(page.entries[2].label, "삼")
        compare(page.entries[3].label, "web")
    }

    function test_a_named_workspace_keeps_its_name_and_a_number_is_translated() {
        var page = Workspaces.page([
            displayEntry(3, true),
            displayEntry(4, true, false, "web")
        ], 0, 5, 50, "roman")
        compare(page.entries[2].label, "III")
        compare(page.entries[3].label, "web")
    }

    // --- the tooltips ---------------------------------------------------------

    function test_the_pill_tooltip_names_the_workspace_and_its_app() {
        var entry = { id: 2, label: "2", klass: "firefox", title: "Mozilla Firefox" }
        compare(Workspaces.tooltip(entry, words), "Workspace 2")
        compare(Workspaces.tooltipDetail(entry, words), "firefox · Mozilla Firefox")
        compare(Workspaces.tooltipDetail({ id: 3, label: "3", klass: "" }, words),
                "Click a workspace to switch to it")
    }

    Component {
        id: pillsComponent

        WorkspacePills {
            iconProvider: function (klass) { return "icon:" + klass }
        }
    }

    function test_the_pills_pass_the_workspace_and_app_to_the_pointer() {
        var entries = Workspaces.collect([
            workspace(1, false, [windowAt("a", "firefox", "Mozilla Firefox")]),
            workspace(2, true, [])
        ], "a")
        var pills = createTemporaryObject(pillsComponent, testCase, { workspaces: entries, strings: words })
        verify(pills !== null)
        wait(0)
        var first = findChild(pills, "workspacePill.1")
        var second = findChild(pills, "workspacePill.2")
        verify(first !== null)
        verify(second !== null)
        compare(first.tooltip, "Workspace 1")
        compare(first.tooltipDetail, "firefox · Mozilla Firefox")
        compare(first.occupied, true)
        compare(first.active, false)
        compare(second.active, true)
        compare(second.occupied, false)
        compare(second.tooltip, "Workspace 2")
    }

    function test_the_arrows_page_and_wrap() {
        var entries = []
        for (var i = 1; i <= 20; i++)
            entries.push(displayEntry(i, true))
        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: entries, strings: words, arrows: true, minVisible: 5, maxWorkspaces: 50
        })
        verify(pills !== null)
        wait(0)
        var next = findChild(pills, "workspaceNext")
        var prev = findChild(pills, "workspacePrev")
        verify(next !== null)
        verify(prev !== null)
        compare(pills.block, 0)
        next.clicked()
        wait(0)
        compare(pills.block, 1)
        verify(findChild(pills, "workspacePill.11") !== null)
        prev.clicked()
        wait(0)
        prev.clicked()
        wait(0)
        compare(pills.block, 4)
        next.clicked()
        wait(0)
        compare(pills.block, 0)
    }

    function test_the_page_follows_the_active_workspace() {
        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: [displayEntry(1, false, true)], strings: words, arrows: true
        })
        verify(pills !== null)
        wait(0)
        compare(pills.block, 0)
        pills.workspaces = [displayEntry(12, false, true)]
        wait(0)
        compare(pills.block, 1)
        verify(findChild(pills, "workspacePill.12") !== null)
    }

    function test_the_modes_choose_what_each_pill_draws() {
        var occupiedEntry = displayEntry(2, true)
        occupiedEntry.klass = "firefox"
        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: [displayEntry(1, false, true), occupiedEntry], strings: words,
            emptyMode: "number", occupiedMode: "icon"
        })
        verify(pills !== null)
        wait(0)
        var empty = findChild(pills, "workspacePill.1")
        var occupied = findChild(pills, "workspacePill.2")
        compare(empty.showNumber, true)
        compare(empty.showIcon, false)
        compare(occupied.showIcon, true)
        compare(occupied.showNumber, false)
        pills.emptyMode = "none"
        pills.occupiedMode = "number"
        wait(0)
        compare(empty.showNumber, false)
        compare(occupied.showNumber, true)
        compare(occupied.showIcon, false)
        pills.occupiedMode = "none"
        wait(0)
        compare(occupied.showNumber, false)
    }

    function test_a_blank_workspace_marks_its_slot_with_a_dot() {
        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: [displayEntry(1, false, true)], strings: words, emptyMode: "number"
        })
        verify(pills !== null)
        wait(0)
        var pill = findChild(pills, "workspacePill.1")
        var dot = findChild(pill, "workspaceBlankDot")
        verify(dot !== null)
        verify(!dot.visible)
        pills.emptyMode = "none"
        wait(0)
        verify(dot.visible)

        pills.workspaces = [displayEntry(2, true)]
        pills.occupiedMode = "none"
        wait(0)
        var occupied = findChild(pills, "workspacePill.2")
        verify(findChild(occupied, "workspaceBlankDot").visible)
    }

    function test_blank_empty_dot_aligns_with_occupied_bottom_dot() {
        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: [displayEntry(1, true), displayEntry(2, false)],
            strings: words,
            occupiedMode: "number",
            emptyMode: "none"
        })
        verify(pills !== null)
        wait(0)
        var first = findChild(pills, "workspacePill.1")
        var second = findChild(pills, "workspacePill.2")
        verify(first !== null)
        verify(second !== null)
        var occupiedDot = findChild(first, "workspaceOccupiedDot")
        var blankDot = findChild(second, "workspaceBlankDot")
        verify(occupiedDot !== null)
        verify(blankDot !== null)
        verify(occupiedDot.visible)
        verify(blankDot.visible)
        compare(blankDot.y, occupiedDot.y)
    }

    function test_the_arrows_hide_when_switched_off_or_there_is_one_block() {
        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: [displayEntry(1, true)], strings: words, arrows: false
        })
        verify(pills !== null)
        wait(0)
        compare(findChild(pills, "workspacePrev").visible, false)
        compare(findChild(pills, "workspaceNext").visible, false)
        pills.arrows = true
        pills.maxWorkspaces = 10
        wait(0)
        compare(findChild(pills, "workspacePrev").visible, false)
        pills.maxWorkspaces = 50
        wait(0)
        compare(findChild(pills, "workspacePrev").visible, true)
    }

    // --- the title ------------------------------------------------------------

    Component {
        id: titleComponent

        WindowTitle {}
    }

    function test_the_title_elides_to_its_width_and_reads_in_full() {
        var long = "A window title long enough that the bar cannot show all of it"
        var title = createTemporaryObject(titleComponent, testCase, {
            title: long, appClass: "firefox", maxWidth: 80, strings: words
        })
        verify(title !== null)
        tryCompare(title, "truncated", true)
        verify(title.textWidth <= 80)
        verify(title.naturalWidth > title.textWidth)
        compare(title.tooltip, long)
        compare(title.tooltipDetail, "firefox")
    }

    function test_the_title_turns_to_read_along_a_vertical_bar() {
        var title = createTemporaryObject(titleComponent, testCase, {
            title: "A title long enough to run down the side of the screen", maxWidth: 80,
            vertical: true, strings: words
        })
        verify(title !== null)
        verify(title.implicitWidth < title.implicitHeight)
        verify(title.implicitHeight <= 80)
    }

    function test_the_title_leaves_without_text_fullscreen_or_the_layout() {
        var title = createTemporaryObject(titleComponent, testCase, {
            title: "Vitrail", appClass: "kitty", strings: words
        })
        verify(title !== null)
        verify(title.shown)
        title.title = ""
        verify(!title.shown)
        title.title = "Vitrail"
        title.fullscreen = true
        verify(!title.shown)
        title.fullscreen = false
        title.layoutVisible = false
        verify(!title.shown)
        compare(title.tooltip, "Vitrail")
        compare(title.tooltipDetail, "kitty")
    }

    function test_workspace_collects_all_classes_and_blinks_on_unseen_notification() {
        var entries = Workspaces.collect([
            workspace(1, true, [windowAt("a", "kitty", "Terminal")]),
            workspace(2, false, [
                windowAt("b", "firefox", "Mozilla Firefox"),
                windowAt("c", "discord", "Discord")
            ])
        ], "a")
        verify(entries[1].classes !== undefined)
        verify(entries[1].classes.indexOf("firefox") >= 0)
        verify(entries[1].classes.indexOf("discord") >= 0)

        var annotated = Workspaces.annotate(entries, [{ keys: ["discord"], urgent: false }], true)
        compare(annotated[0].attention, false)
        compare(annotated[1].attention, true)
        compare(annotated[1].urgent, false)

        var urgentAnnotated = Workspaces.annotate(entries, [{ keys: ["discord"], urgent: true }], true)
        compare(urgentAnnotated[1].attention, true)
        compare(urgentAnnotated[1].urgent, true)

        var disabledAnnotated = Workspaces.annotate(entries, [{ keys: ["discord"], urgent: true }], false)
        compare(disabledAnnotated[1].attention, false)

        var pills = createTemporaryObject(pillsComponent, testCase, {
            workspaces: annotated, strings: words, notify: true
        })
        verify(pills !== null)
        wait(0)
        var pill2 = findChild(pills, "workspacePill.2")
        verify(pill2 !== null)
        compare(pill2.attention, true)
        verify(findChild(pill2, "workspaceBadge") === null)

        pills.notify = false
        wait(0)
        compare(pill2.attention, false)
    }
}
