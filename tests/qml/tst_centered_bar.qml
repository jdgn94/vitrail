import QtQuick
import QtQuick.Layouts
import QtTest
import "../../kit"
import "../../kit/composed"
import "../../bar/barview.js" as BarView

// Centered bar variants: BarView style decomposition round-trips and VitrailBar
// centered cluster layout + single centered island geometry on horizontal and
// vertical edges.
TestCase {
    id: testCase

    name: "CenteredBar"
    when: windowShown
    visible: true
    width: 1000
    height: 700

    VitrailPalette {
        id: palette
    }

    Component {
        id: barComponent

        VitrailBar {
            width: 800
            height: 600
            frameVariant: "none"

            start: Item {
                implicitWidth: 60
                implicitHeight: 24
            }

            center: Item {
                implicitWidth: 40
                implicitHeight: 24
            }

            end: Item {
                implicitWidth: 50
                implicitHeight: 24
            }
        }
    }

    Component {
        id: sparseBarComponent

        VitrailBar {
            width: 800
            height: 600
            frameVariant: "none"

            start: Item {
                implicitWidth: 60
                implicitHeight: 24
            }

            end: Item {
                implicitWidth: 50
                implicitHeight: 24
            }
        }
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground
        }, true, "glass", ({}))
    }

    function slotsOf(bar) {
        var area = bar.area
        var slots = []
        for (var i = 0; i < area.children.length; i++) {
            var child = area.children[i]
            if (child instanceof GridLayout)
                slots.push(child)
        }
        compare(slots.length, 3)
        return { start: slots[0], center: slots[1], end: slots[2] }
    }

    function test_bar_style_helpers_round_trip_all_variants() {
        var variants = [
            "docked",
            "floating",
            "islands",
            "floatingIslands",
            "centeredStrip",
            "floatingCenteredStrip",
            "centeredIsland",
            "floatingCenteredIsland"
        ]
        for (var i = 0; i < variants.length; i++) {
            var name = variants[i]
            var parts = BarView.barStyleParts(name)
            compare(BarView.barStyleName(parts.docked, parts.distribution), name)
        }
        compare(BarView.barStyleParts(""), { docked: true, distribution: "full" })
        compare(BarView.barStyleParts("unknown"), { docked: true, distribution: "full" })
        compare(BarView.barStyleName(true, "unknown"), "docked")
        compare(BarView.barStyleName(false, "unknown"), "floating")
    }

    function test_centered_horizontal_bars_pack_and_center_slots() {
        var variants = [
            { name: "centeredStrip", islands: false },
            { name: "floatingCenteredStrip", islands: false },
            { name: "centeredIsland", islands: true },
            { name: "floatingCenteredIsland", islands: true }
        ]
        for (var i = 0; i < variants.length; i++) {
            var spec = variants[i]
            var bar = createTemporaryObject(barComponent, testCase, {
                edge: "top",
                variant: spec.name
            })
            verify(bar !== null)
            wait(20)

            var slots = slotsOf(bar)
            // Adjacent slots separated by exact gap, zero overlap.
            compare(slots.start.x + slots.start.width + bar.gap, slots.center.x)
            compare(slots.center.x + slots.center.width + bar.gap, slots.end.x)

            // Cluster is horizontally centered inside bar.area.
            var leftSpace = slots.start.x
            var rightSpace = bar.area.width - (slots.end.x + slots.end.width)
            verify(Math.abs(leftSpace - rightSpace) <= 1,
                   spec.name + " horizontal centering mismatch: " + leftSpace + " vs " + rightSpace)

            if (spec.islands) {
                compare(bar.islandRects.length, 1)
                compare(bar.startIsland, null)
                compare(bar.endIsland, null)
                verify(bar.centerIsland !== null)
                compare(bar.centerMask.x, bar.centerIsland.x)
                compare(bar.centerMask.y, bar.centerIsland.y)
                compare(bar.centerMask.width, bar.centerIsland.width)
                compare(bar.centerMask.height, bar.centerIsland.height)
                compare(bar.startMask.width, 0)
                compare(bar.startMask.height, 0)
                compare(bar.endMask.width, 0)
                compare(bar.endMask.height, 0)

                var r = bar.islandRects[0]
                compare(r.x, bar.area.x + slots.start.x - bar.gap)
                compare(r.width, (slots.end.x + slots.end.width - slots.start.x) + 2 * bar.gap)
                verify(r.x > 0 && r.x + r.width < bar.width)
            } else {
                compare(bar.islandRects.length, 0)
                compare(bar.startMask.width, 0)
                compare(bar.centerMask.width, 0)
                compare(bar.endMask.width, 0)
            }
            bar.destroy()
        }
    }

    function test_centered_vertical_bars_pack_and_center_slots() {
        var variants = [
            { name: "centeredStrip", islands: false },
            { name: "floatingCenteredStrip", islands: false },
            { name: "centeredIsland", islands: true },
            { name: "floatingCenteredIsland", islands: true }
        ]
        for (var i = 0; i < variants.length; i++) {
            var spec = variants[i]
            var bar = createTemporaryObject(barComponent, testCase, {
                edge: "left",
                variant: spec.name
            })
            verify(bar !== null)
            wait(20)

            var slots = slotsOf(bar)
            compare(slots.start.y + slots.start.height + bar.gap, slots.center.y)
            compare(slots.center.y + slots.center.height + bar.gap, slots.end.y)

            var topSpace = slots.start.y
            var bottomSpace = bar.area.height - (slots.end.y + slots.end.height)
            verify(Math.abs(topSpace - bottomSpace) <= 1,
                   spec.name + " vertical centering mismatch: " + topSpace + " vs " + bottomSpace)

            if (spec.islands) {
                compare(bar.islandRects.length, 1)
                compare(bar.startIsland, null)
                compare(bar.endIsland, null)
                verify(bar.centerIsland !== null)
                compare(bar.centerMask.x, bar.centerIsland.x)
                compare(bar.centerMask.y, bar.centerIsland.y)
                compare(bar.centerMask.width, bar.centerIsland.width)
                compare(bar.centerMask.height, bar.centerIsland.height)
                compare(bar.startMask.width, 0)
                compare(bar.endMask.width, 0)

                var r = bar.islandRects[0]
                compare(r.y, bar.area.y + slots.start.y - bar.gap)
                compare(r.height, (slots.end.y + slots.end.height - slots.start.y) + 2 * bar.gap)
                verify(r.y > 0 && r.y + r.height < bar.height)
            } else {
                compare(bar.islandRects.length, 0)
            }
            bar.destroy()
        }
    }

    function test_centered_island_skips_empty_center_slot_without_extra_gap() {
        var bar = createTemporaryObject(sparseBarComponent, testCase, {
            edge: "top",
            variant: "centeredIsland"
        })
        verify(bar !== null)
        wait(20)

        var slots = slotsOf(bar)
        compare(slots.center.implicitWidth, 0)
        compare(slots.start.x + slots.start.width + bar.gap, slots.end.x)
        compare(bar.islandRects.length, 1)
        var r = bar.islandRects[0]
        compare(r.x, bar.area.x + slots.start.x - bar.gap)
        compare(r.width, (slots.end.x + slots.end.width - slots.start.x) + 2 * bar.gap)
    }

    function test_docked_island_tabs_keep_inner_face_clean_for_visualiser() {
        var bar = createTemporaryObject(barComponent, testCase, {
            edge: "top",
            variant: "islands"
        })
        verify(bar !== null)
        wait(20)
        verify(bar.islandTabs.length > 0)
        for (var i = 0; i < bar.islandTabs.length; i++)
            verify(!bar.islandTabs[i].visualiser, "docked bar islands must stay flat like the dock")
    }
}
