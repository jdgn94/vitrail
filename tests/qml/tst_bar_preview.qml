import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/layouts.js" as Layouts
import "../../kit"
import "../../bar"

// The editor's bar preview is the bar: the strip alone, the elements the shell
// draws (its own components, live), the bar's chip and divider, the bar's edge
// and style, and only the entries the bar would show — a hidden element, an
// empty chip and a hidden member are not in it. The strip takes no input.
TestCase {
    id: testCase

    name: "BarPreview"
    when: windowShown
    visible: true
    width: 1200
    height: 900

    VitrailPalette {
        id: palette
    }

    // What the shell hands in: a real element component. Here a stand-in with
    // a face the test can read.
    Component {
        id: faceComponent

        BarElementBase {
            icon: "schedule"
            tooltip: "face"
        }
    }

    Component {
        id: previewComponent

        BarPreview {
            width: 1100
            height: 800
            strings: ({})
            componentFor: function (id) { return faceComponent }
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

    function documentWith(patch) {
        var doc = Layouts.effective("", "", null, "bar")
        for (var key in patch)
            doc[key] = patch[key]
        return doc
    }

    // The document is assigned after creation: passed as a creation property
    // it would arrive as a QVariantMap whose lists are no longer JS arrays.
    function make(properties) {
        var doc = properties.doc
        delete properties.doc
        var preview = createTemporaryObject(previewComponent, testCase, properties)
        verify(preview !== null)
        preview.doc = doc
        wait(20)
        return preview
    }

    function element(preview, id) {
        return findChild(preview, "barPreviewElement-" + id)
    }

    function test_an_element_is_the_shells_own_component() {
        var preview = make({ doc: documentWith({}), edge: "top" })
        var clock = element(preview, "clock")
        verify(clock !== null)
        verify(clock.visible)
        verify(clock.item !== null)
        compare(clock.item.icon, "schedule")
    }

    function test_a_chip_is_the_bars_pill_around_its_members() {
        var preview = make({ doc: documentWith({}), edge: "top" })
        var chip = findChild(preview, "barPreviewChip-connections")
        verify(chip !== null)
        verify(chip.visible)
        compare(chip.ids, ["network", "bluetooth", "vpn", "profile"])
        var member = element(chip, "network")
        verify(member !== null)
        verify(member.item !== null)
    }

    function test_a_divider_is_the_bars_hairline() {
        var doc = documentWith({})
        doc.order.center = ["title", "divider", "clock"]
        var preview = make({ doc: doc, edge: "top" })
        var divider = findChild(preview, "barPreviewDivider-divider")
        verify(divider !== null)
        verify(divider.visible)
        verify(findChild(divider, "barDividerLine") !== null)
    }

    function test_a_hidden_element_is_left_out_like_the_bar_does() {
        var preview = make({ doc: documentWith({}), edge: "top" })
        verify(element(preview, "clock") !== null)
        preview.doc = documentWith({ hidden: ["clock"] })
        wait(10)
        verify(element(preview, "clock") === null)
    }

    function test_a_hidden_chip_member_is_left_out_and_an_empty_chip_too() {
        var doc = documentWith({ hidden: ["vpn"] })
        var preview = make({ doc: doc, edge: "top" })
        var chip = findChild(preview, "barPreviewChip-connections")
        compare(chip.ids, ["network", "bluetooth", "profile"])
        verify(element(chip, "vpn") === null)

        doc = documentWith({ hidden: ["network", "bluetooth", "vpn", "profile"] })
        preview.doc = doc
        wait(10)
        verify(findChild(preview, "barPreviewChip-connections") === null)
    }

    function test_a_drag_marks_the_group_or_chip_it_would_land_in() {
        var preview = make({ doc: documentWith({}), edge: "top" })
        verify(!findChild(preview, "barPreviewTarget-end").visible)
        preview.target = { kind: "group", group: "end", index: 0 }
        wait(10)
        verify(findChild(preview, "barPreviewTarget-end").visible)
        verify(!findChild(preview, "barPreviewTarget-start").visible)
        preview.target = { kind: "chip", chip: "connections", index: 0 }
        wait(10)
        verify(!findChild(preview, "barPreviewTarget-end").visible)
        verify(findChild(preview, "barPreviewChipTarget-connections").visible)
    }

    function test_the_strip_takes_no_input() {
        var preview = make({ doc: documentWith({}), edge: "top" })
        verify(!findChild(preview, "barPreviewStrip").enabled)
    }

    function test_the_strip_follows_the_edge() {
        var preview = make({ doc: documentWith({}), edge: "top" })
        var strip = findChild(preview, "barPreviewStrip")
        verify(!preview.vertical)
        verify(strip.width > strip.height)
        compare(strip.height, VitrailTokens.bar)
        verify(preview.implicitHeight > 0)
        preview.edge = "left"
        wait(10)
        verify(preview.vertical)
        verify(strip.height > strip.width)
        compare(strip.width, VitrailTokens.bar)
        verify(preview.implicitWidth > 0)
        compare(findChild(preview, "barPreviewGroup-start").flow, 1) // TopToBottom
    }

    function test_docked_is_square_and_floating_is_an_island() {
        var preview = make({ doc: documentWith({}), edge: "top", variant: "docked" })
        var surface = findChild(preview, "barPreviewSurface")
        compare(surface.radius, 0)
        compare(preview.inset, 0)
        preview.variant = "floating"
        wait(10)
        compare(surface.radius, VitrailTokens.radius)
        verify(preview.inset > 0)
    }

    function test_the_density_tightens_the_gaps() {
        var preview = make({ doc: documentWith({ density: "comfortable" }), edge: "top" })
        var wide = preview.gap
        preview.doc = documentWith({ density: "compact" })
        wait(10)
        verify(preview.gap < wide)
    }

    function test_a_long_bar_shrinks_to_fit_its_box() {
        var preview = make({ doc: documentWith({ hidden: [] }), edge: "left" })
        preview.height = 200
        wait(10)
        verify(preview.fit < 1)
        verify(preview.naturalLength * preview.fit <= 200)
    }
}
