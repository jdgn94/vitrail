import QtQuick
import QtTest
import "../../kit"

// The picker: the trigger shows the chosen option, the dialog lists them all
// and picking one reports its key.
TestCase {
    id: testCase

    name: "Picker"
    when: windowShown
    visible: true
    width: 900
    height: 700

    VitrailPalette {
        id: palette
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    Component {
        id: pickerComponent

        VitrailPicker {
            width: 320
            label: "Icon theme"
            current: "b"
            options: [
                { key: "a", label: "Alpha" },
                { key: "b", label: "Beta" },
                { key: "c", label: "Gamma", family: "DejaVu Sans" }
            ]
        }
    }

    Component {
        id: tabbedComponent

        VitrailPicker {
            width: 320
            label: "Packs"
            current: "a"
            currentTab: "normal"
            tabs: [
                { key: "normal", label: "Normal" },
                { key: "adaptive", label: "Adaptive" }
            ]
            options: [
                { key: "a", label: "Alpha", tab: "normal" },
                { key: "b", label: "Beta", tab: "normal" },
                { key: "c", label: "Vitrail · Alpha", tab: "adaptive" }
            ]
        }
    }

    Component {
        id: glyphComponent

        VitrailPicker {
            width: 320
            label: "Packs"
            current: "a"
            options: [{ key: "a", label: "Alpha", glyph: "apps" }]
        }
    }

    Component {
        id: largeComponent

        VitrailPicker {
            width: 220
            large: true
            cellPreview: 120
            cellColumns: 4
            label: "Packs"
            current: "a"
            options: [
                { key: "a", label: "Alpha" },
                { key: "b", label: "Beta" }
            ]
        }
    }

    Component {
        id: artComponent

        VitrailPicker {
            width: 220
            triggerPreview: false
            cellArtWidth: 112
            cellArtHeight: 64
            cellWidth: 132
            cellHeight: 108
            label: "Effect"
            current: "a"
            options: [
                { key: "a", label: "Alpha", icons: ["/tmp/none.png"] },
                { key: "b", label: "Beta", icons: ["/tmp/none.png"] }
            ]
        }
    }

    Component {
        id: actionComponent

        VitrailPicker {
            width: 320
            label: "Packs"
            current: "a"
            options: [{ key: "a", label: "Alpha" }]
            actions: [{ key: "delete", label: "Delete pack", confirm: "Confirm delete" }]
        }
    }

    Component {
        id: settingRowComponent

        VitrailSettingRow {
            width: 480
            icon: "tune"
            label: "Style"
            description: ""

            Item {
                implicitWidth: 240
                implicitHeight: 52
            }
        }
    }

    SignalSpy {
        id: selected

        signalName: "selected"
    }

    SignalSpy {
        id: actionSpy

        signalName: "actionTriggered"
    }

    // A drawn label: a hidden branch (the trigger the picker is not using)
    // does not count.
    function findText(item, value) {
        if (item.visible !== undefined && item.visible === false)
            return null
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i]
            if (child.text !== undefined && child.text === value)
                return child
            if (child.children) {
                var found = findText(child, value)
                if (found)
                    return found
            }
        }
        return null
    }

    function test_it_shows_the_chosen_option() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        verify(picker !== null)
        compare(picker.currentLabel, "Beta")
    }

    function test_it_opens_on_the_chosen_row() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        picker.open()
        tryCompare(picker, "expanded", true)
        compare(picker.highlighted, 1)
        picker.close()
        tryCompare(picker, "expanded", false)
    }

    function test_picking_reports_the_key_and_closes() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        selected.target = picker
        selected.clear()
        picker.open()
        tryCompare(picker, "expanded", true)
        picker.pick(2)
        compare(selected.count, 1)
        compare(selected.signalArguments[0][0], "c")
        tryCompare(picker, "expanded", false)
    }

    function test_the_search_field_narrows_the_rows() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        picker.filter = "ga"
        compare(picker.matched.length, 1)
        compare(picker.matched[0].key, "c")
        picker.filter = ""
        compare(picker.matched.length, 3)
    }

    function test_picking_after_a_search_uses_the_narrowed_row() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        selected.target = picker
        selected.clear()
        picker.filter = "alp"
        picker.pick(0)
        compare(selected.count, 1)
        compare(selected.signalArguments[0][0], "a")
    }

    function test_an_empty_list_does_not_open() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        picker.options = []
        picker.open()
        compare(picker.expanded, false)
        compare(picker.currentLabel, "b")
    }

    function test_tabs_split_the_rows() {
        var picker = createTemporaryObject(tabbedComponent, testCase)
        compare(picker.matched.length, 2)
        picker.currentTab = "adaptive"
        compare(picker.matched.length, 1)
        compare(picker.matched[0].key, "c")
        picker.currentTab = "normal"
        compare(picker.matched.length, 2)
    }

    function test_a_chosen_glyph_is_not_filled() {
        VitrailTokens.iconContainer = false
        var picker = createTemporaryObject(glyphComponent, testCase)
        picker.open()
        tryCompare(picker, "expanded", true)
        var glyph = findText(picker, "apps")
        verify(glyph !== null)
        // Choosing a cell changes its colour, never the FILL axis.
        compare(glyph.font.variableAxes["FILL"], 0)
        // The container style is a badge drawn around the glyph; the glyph
        // itself stays outlined.
        VitrailTokens.iconContainer = true
        compare(glyph.font.variableAxes["FILL"], 0)
        VitrailTokens.iconContainer = false
    }

    // The select field carries a chevron; the large card does not.
    function test_only_the_field_trigger_draws_a_chevron() {
        var compact = createTemporaryObject(pickerComponent, testCase)
        verify(findText(compact, "expand_more") !== null)
        var large = createTemporaryObject(largeComponent, testCase)
        compare(findText(large, "expand_more"), null)
    }

    function test_the_large_trigger_is_a_card_with_the_name() {
        var picker = createTemporaryObject(largeComponent, testCase)
        compare(picker.large, true)
        verify(picker.implicitHeight > picker.boxHeight)
        verify(findText(picker, "Alpha") !== null)
    }

    function test_the_large_trigger_still_opens_the_dialog() {
        var picker = createTemporaryObject(largeComponent, testCase)
        mouseClick(picker, picker.width / 2, picker.height / 2)
        tryCompare(picker, "expanded", true)
    }

    // An effect is one wide picture per cell instead of a square mosaic.
    function test_a_cell_can_hold_one_wide_picture() {
        var picker = createTemporaryObject(artComponent, testCase)
        compare(picker.cellArtWidth, 112)
        compare(picker.cellArtHeight, 64)
        compare(picker.triggerPreview, false)
        picker.open()
        tryCompare(picker, "expanded", true)
        compare(picker.matched.length, 2)
    }

    function test_the_dialog_opens_on_the_tab_of_the_chosen_row() {
        var picker = createTemporaryObject(tabbedComponent, testCase)
        picker.current = "c"
        picker.open()
        tryCompare(picker, "expanded", true)
        compare(picker.currentTab, "adaptive")
    }

    function test_deleting_asks_for_a_second_click() {
        var picker = createTemporaryObject(actionComponent, testCase)
        actionSpy.target = picker
        actionSpy.clear()
        picker.open()
        tryCompare(picker, "expanded", true)
        picker.activateAction("delete")
        compare(picker.pendingAction, "delete")
        compare(actionSpy.count, 0)
        picker.activateAction("delete")
        compare(actionSpy.count, 1)
        compare(actionSpy.signalArguments[0][0], "delete")
    }

    function test_trigger_preview_hides_when_current_option_has_no_visual() {
        var picker = createTemporaryObject(pickerComponent, testCase)
        verify(picker !== null)
        var preview = findChild(picker, "pickerTriggerPreview")
        verify(preview !== null)
        compare(preview.visible, false)
        picker.current = "c"
        compare(preview.visible, true)
    }

    function test_setting_row_aligns_icon_and_label_vertically_with_tall_control() {
        var row = createTemporaryObject(settingRowComponent, testCase)
        verify(row !== null)
        wait(10)
        var iconItem = findChild(row, "settingRowIcon")
        var labelItem = findChild(row, "settingRowLabel")
        verify(iconItem !== null)
        verify(labelItem !== null)
        var iconCenterY = iconItem.mapToItem(row, 0, iconItem.height / 2).y
        var labelCenterY = labelItem.mapToItem(row, 0, labelItem.height / 2).y
        verify(Math.abs(iconCenterY - labelCenterY) <= 2)
    }
}
