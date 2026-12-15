import QtQuick
import QtTest
import "../../kit"

// VitrailSegmented: options may carry an icon, before the label or alone.
TestCase {
    id: testCase

    name: "VitrailSegmented"
    when: windowShown
    visible: true
    width: 400
    height: 200

    VitrailPalette {
        id: palette
    }

    Component {
        id: control

        VitrailSegmented {
            current: "a"
            options: [
                { key: "a", label: "Top", icon: "vertical_align_top" },
                { key: "b", label: "Bottom" },
                { key: "c", label: "", icon: "contrast" }
            ]
        }
    }

    // The emoji groups: ten icon-only segments in a narrow control.
    Component {
        id: long

        VitrailSegmented {
            width: 220
            current: "all"
            options: [
                { key: "all", label: "", icon: "apps" },
                { key: "smileys", label: "", icon: "sentiment_satisfied" },
                { key: "people", label: "", icon: "person" },
                { key: "nature", label: "", icon: "pets" },
                { key: "food", label: "", icon: "restaurant" },
                { key: "travel", label: "", icon: "flight" },
                { key: "activities", label: "", icon: "sports_soccer" },
                { key: "objects", label: "", icon: "lightbulb" },
                { key: "symbols", label: "", icon: "emoji_symbols" },
                { key: "flags", label: "", icon: "flag" }
            ]
        }
    }

    SignalSpy {
        id: spy

        signalName: "selected"
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function make() {
        var box = createTemporaryObject(control, testCase)
        verify(box)
        spy.target = box
        spy.clear()
        return box
    }

    function textOf(item, glyph) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i]
            if (child.children && child.children.length > 0) {
                var found = textOf(child, glyph)
                if (found)
                    return found
            }
            if (child.text !== undefined && (child.font.family === VitrailTokens.iconFamily) === glyph)
                return child
        }
        return null
    }

    function test_icon_is_drawn_before_the_label() {
        var box = make()
        var first = box.currentItem
        var icon = textOf(first, true)
        var label = textOf(first, false)
        verify(icon && icon.visible)
        compare(icon.text, "vertical_align_top")
        verify(label.visible)
        verify(icon.x < label.x)
    }

    function test_option_without_icon_shows_only_the_label() {
        var box = make()
        var second = box.options.length > 1 ? textOf(box.currentItem.parent.children[1], true) : null
        verify(second)
        verify(!second.visible)
    }

    function test_icon_only_segment_is_narrower_than_a_labelled_one() {
        var box = make()
        var rowItems = box.currentItem.parent.children
        var labelled = rowItems[0]
        var iconOnly = rowItems[2]
        verify(iconOnly.implicitWidth < labelled.implicitWidth)
        verify(!textOf(iconOnly, false).visible)
    }

    function sameColor(a, b) {
        return a.r === b.r && a.g === b.g && a.b === b.b && a.a === b.a
    }

    function test_chosen_icon_uses_the_pill_ink_only() {
        var box = make()
        var icon = textOf(box.currentItem, true)
        tryVerify(function () { return sameColor(icon.color, box.accentInk) })
        // The FILL axis stays 0: the chosen state is the pill and its ink.
        compare(icon.font.variableAxes["FILL"], 0)
        box.current = "c"
        tryVerify(function () {
            var next = textOf(box.currentItem, true)
            return next !== null && sameColor(next.color, box.accentInk)
        })
        // The old icon settles on the normal ink.
        tryVerify(function () { return sameColor(icon.color, box.foreground) })
        compare(icon.font.variableAxes["FILL"], 0)
    }

    // A palette whose on_primary is neither black nor the fallback, so a
    // binding that never applies (a property named `on<Capital>` next to
    // `accent` is read as a signal handler) cannot pass by luck.
    function test_chosen_ink_is_the_palette_on_primary() {
        var saved = palette.data
        palette.data = ({ on_primary: "#fff0f0" })
        VitrailTokens.configure(palette, true, "glass", ({}))
        var box = make()
        var expected = VitrailTokens.color("accentForeground")
        verify(!sameColor(expected, Qt.color("#000000")))
        verify(sameColor(box.accentInk, expected))
        tryVerify(function () { return sameColor(textOf(box.currentItem, true).color, expected) })
        palette.data = saved
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function test_the_icon_family_follows_the_token() {
        var box = make()
        VitrailTokens.iconVariant = "outlined"
        compare(textOf(box.currentItem, true).font.family, "Material Symbols Outlined")
        VitrailTokens.iconVariant = "rounded"
        compare(textOf(box.currentItem, true).font.family, VitrailTokens.iconFamily)
    }

    function test_click_selects() {
        var box = make()
        mouseClick(box, box.width - 10, box.height / 2)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], "c")
    }

    function glyphOf(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i]
            if (child.icon !== undefined && child.icon !== "")
                return child
            var found = glyphOf(child)
            if (found)
                return found
        }
        return null
    }

    // A row wider than the control scrolls sideways: the wheel moves it, and a
    // choice out of sight is brought into view.
    function test_a_long_row_scrolls_with_the_wheel() {
        var box = createTemporaryObject(long, testCase)
        verify(box)
        verify(box.contentWidth > box.width)
        compare(box.contentX, 0)
        mouseWheel(box, box.width / 2, box.height / 2, 0, -120)
        // The move is animated, so it lands a moment later.
        tryVerify(function () { return box.contentX > 0 })
    }

    // Dragging the row moves it and picks nothing.
    function test_a_long_row_scrolls_by_dragging() {
        var box = createTemporaryObject(long, testCase)
        verify(box)
        spy.target = box
        spy.clear()
        mouseDrag(box, box.width * 0.7, box.height / 2, -120, 0)
        tryVerify(function () { return box.contentX > 0 })
        compare(spy.count, 0)
    }

    function test_the_chosen_segment_is_scrolled_into_view() {
        var box = createTemporaryObject(long, testCase)
        verify(box)
        box.current = "flags"
        tryVerify(function () {
            return box.currentItem !== null
                   && box.currentItem.x + box.currentItem.width <= box.contentX + box.width
        })
    }

    // A choice set before the row was laid out must not scroll the row past its
    // own first segment (the pill would start half cut).
    function test_choosing_before_the_first_layout_does_not_scroll_past_it() {
        var box = createTemporaryObject(long, testCase, { width: 0 })
        verify(box)
        box.current = "people"
        box.current = "all"
        wait(50)
        box.width = 220
        tryVerify(function () { return box.contentX === 0 })
    }

    // A row scrolled while the control was narrow returns to its start once
    // the whole row fits again.
    function test_a_row_that_then_fits_returns_to_the_start() {
        var box = createTemporaryObject(long, testCase, { width: 120 })
        verify(box)
        box.current = "flags"
        tryVerify(function () { return box.contentX > 0 })
        box.width = 900
        tryVerify(function () { return box.contentX === 0 })
    }

    function test_an_option_turns_only_its_icon() {
        var box = make()
        box.options = [
            { key: "0", label: "0°", icon: "monitor" },
            { key: "90", label: "90°", icon: "monitor", rotation: 90 }
        ]
        box.current = "0"
        var row = box.currentItem.parent.children
        var upright = glyphOf(row[0])
        var turned = glyphOf(row[1])
        verify(upright && turned)
        compare(upright.rotation, 0)
        compare(turned.rotation, 90)
        compare(textOf(row[1], false).rotation, 0, "the label stays upright")
    }

    function test_wide_control_distributes_space_equally_across_options() {
        var box2 = createTemporaryObject(control, testCase, {
            width: 312,
            current: "comfortable",
            options: [
                { key: "comfortable", label: "Comfortable" },
                { key: "compact", label: "Compact" }
            ]
        })
        verify(box2)
        waitForRendering(box2)
        var row2 = box2.currentItem.parent.children
        var seg0 = row2[0]
        var seg1 = row2[1]
        tryVerify(function () { return seg0.width > 0 && seg1.width > 0 })
        verify(Math.abs(seg0.width - seg1.width) <= 2,
               "2 segments should have equal width, got " + seg0.width + " vs " + seg1.width)
        verify(seg0.width + seg1.width + 4 >= box2.width - 10,
               "2 segments + gap should fill track width, got " + (seg0.width + seg1.width + 4) + " vs " + box2.width)

        var box3 = createTemporaryObject(control, testCase, {
            width: 312,
            current: "light",
            options: [
                { key: "light", label: "Light" },
                { key: "dark", label: "Dark" },
                { key: "auto", label: "Auto" }
            ]
        })
        verify(box3)
        waitForRendering(box3)
        var row3 = box3.currentItem.parent.children
        var s0 = row3[0]
        var s1 = row3[1]
        var s2 = row3[2]
        tryVerify(function () { return s0.width > 0 && s1.width > 0 && s2.width > 0 })
        verify(Math.abs(s0.width - s1.width) <= 2 && Math.abs(s1.width - s2.width) <= 2,
               "3 segments should have equal width, got " + s0.width + ", " + s1.width + ", " + s2.width)
        verify(s0.width + s1.width + s2.width + 8 >= box3.width - 10,
               "3 segments + gaps should fill track width, got " + (s0.width + s1.width + s2.width + 8) + " vs " + box3.width)
    }
}
