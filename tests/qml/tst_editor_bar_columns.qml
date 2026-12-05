import QtQuick
import QtTest
import "../../bar/desktop"
import "../../kit"

// The Bar tab of the in-place editor after the settings left for Settings → Bar
// → Elements: the preview strip above, the bar's own look beside the three
// element columns, the drag between columns and the reveal of a row.
TestCase {
    id: testCase

    name: "EditorBarColumns"
    when: windowShown
    visible: true
    width: 1200
    height: 860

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

    Component {
        id: modeComponent

        DesktopEditMode {
            width: 1180
            height: 820
            monitor: "DP-1"
            screenWidth: 1920
            screenHeight: 1080
            strings: ({})
            monitors: [{ name: "DP-1" }]
        }
    }

    function makeMode() {
        var mode = createTemporaryObject(modeComponent, testCase, {
            active: true,
            tab: "bar"
        })
        verify(mode !== null)
        wait(40)
        return mode
    }

    function test_the_bar_tab_has_the_options_and_the_three_columns() {
        var mode = makeMode()
        var tab = findChild(mode, "editorBarTab")
        verify(tab !== null)
        // The bar's own options kept their place.
        verify(findChild(mode, "editorBarEdge") !== null)
        verify(findChild(mode, "editorBarStyle") !== null)
        verify(findChild(mode, "editorBarOpacity") !== null)
        // The three groups are columns of one row.
        var start = findChild(mode, "editorBarScroller-start")
        var center = findChild(mode, "editorBarScroller-center")
        var end = findChild(mode, "editorBarScroller-end")
        verify(start !== null && center !== null && end !== null)
        var sx = start.mapToItem(null, 0, 0)
        var cx = center.mapToItem(null, 0, 0)
        var ex = end.mapToItem(null, 0, 0)
        compare(sx.y, cx.y)
        compare(cx.y, ex.y)
        verify(sx.x < cx.x && cx.x < ex.x)
    }

    function test_a_row_puts_the_label_left_and_the_controls_right() {
        var mode = makeMode()
        var row = findChild(mode, "editorBarEntry-clock")
        var label = findChild(mode, "editorBarLabel-clock")
        var last = findChild(mode, "editorBarDown-clock")
        verify(row !== null && label !== null && last !== null)
        wait(40)
        var labelX = label.mapToItem(row, 0, 0).x
        var lastRight = last.mapToItem(row, 0, 0).x + last.width
        // The glyph and the label hug the left edge...
        verify(labelX < row.width * 0.35,
               "the label is not on the left (" + labelX + " of " + row.width + ")")
        // ...and the last control hugs the right one.
        verify(lastRight >= row.width - 2,
               "the controls are not on the right (" + lastRight + " of " + row.width + ")")
    }

    function test_the_preview_sits_above_the_columns_and_stays() {
        var mode = makeMode()
        var preview = findChild(mode, "editorBarPreview")
        var start = findChild(mode, "editorBarScroller-start")
        verify(preview !== null && start !== null)
        var bottom = preview.mapToItem(mode, 0, preview.height).y
        var top = start.mapToItem(mode, 0, 0).y
        verify(bottom <= top, "the preview is not above the columns")
    }

    function test_the_preview_builds_its_elements_only_while_it_shows() {
        var mode = createTemporaryObject(modeComponent, testCase, { active: false, tab: "bar" })
        wait(50)
        verify(findChild(mode, "barPreviewElement-clock") === null)
        mode.active = true
        wait(80)
        verify(findChild(mode, "barPreviewElement-clock") !== null)
    }

    function test_a_row_drags_to_another_column() {
        var mode = makeMode()
        var tab = findChild(mode, "editorBarTab")
        var anchor = findChild(mode, "editorBarEntry-launcher")
        verify(anchor !== null)
        // "clock" lives in the centre column; drop it over the start column.
        tab.startDrag("clock")
        var scene = anchor.mapToItem(null, anchor.width / 2, anchor.height / 2)
        tab.pointAt(scene.x, scene.y)
        verify(tab.dragTarget !== null)
        verify(tab.finishDrag())
        wait(30)
        verify(tab.doc.order.start.indexOf("clock") >= 0)
        compare(tab.doc.order.center.indexOf("clock"), -1)
        // The preview draws the document the drop wrote.
        var preview = findChild(mode, "editorBarPreview")
        verify(preview.doc.order.start.indexOf("clock") >= 0)
    }

}
