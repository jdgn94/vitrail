import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/layouts.js" as Layouts
import "../../bar/widgets.js" as Widgets
import "../../bar/desktop/desktopEditor.js" as Editor
import "../../bar/desktop/policy.js" as Policy
import "../../kit"

// The desktop's in-place editor: the right-click menu, the global edit flag,
// the three tabs, the palette (four widgets, three variants each), dragging,
// resizing, typography, the fullscreen policy and both ways out.
TestCase {
    id: testCase

    name: "DesktopEdit"
    when: windowShown
    visible: true
    width: 1100
    height: 820

    VitrailPalette {
        id: palette
    }

    Component {
        id: modeComponent

        DesktopEditMode {
            width: 1000
            height: 760
            monitor: "DP-1"
            screenWidth: 1920
            screenHeight: 1080
            strings: ({})
            fonts: ["Inter", "DejaVu Sans"]
            // These tests exercise the per-monitor documents; the synced
            // document has its own test.
            desktopSync: false
        }
    }

    Component {
        id: menuComponent

        DesktopMenu {
            strings: ({})
            cacheDir: "/tmp"
            prefs: ({
                wallpaper: "/tmp/one.png",
                wallpaperSelection: "/tmp/one.png|/tmp/two.png",
                appearance: "dark",
                colorScheme: "tonal",
                colorContrast: "0",
                surfaceStyle: "glass",
                lookPresets: "[]"
            })
        }
    }

    Component {
        id: catcherComponent

        DesktopClickCatcher {
            width: 400
            height: 300
        }
    }

    Component {
        id: editSpyComponent

        SignalSpy { signalName: "editRequested" }
    }

    Component {
        id: changedSpyComponent

        SignalSpy { signalName: "layoutChanged" }
    }

    Component {
        id: prefSpyComponent

        SignalSpy { signalName: "prefChanged" }
    }

    Component {
        id: wallpaperSpyComponent

        SignalSpy { signalName: "wallpaperPicked" }
    }

    Component {
        id: settingsSpyComponent

        SignalSpy { signalName: "settingsRequested" }
    }

    Component {
        id: presetSpyComponent

        SignalSpy { signalName: "presetApplied" }
    }

    Component {
        id: finishedSpyComponent

        SignalSpy { signalName: "finished" }
    }

    Component {
        id: cancelledSpyComponent

        SignalSpy { signalName: "cancelled" }
    }

    Component {
        id: menuSpyComponent

        SignalSpy { signalName: "menuRequested" }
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

    function makeMode(extra) {
        var values = extra || ({})
        var mode = createTemporaryObject(modeComponent, testCase, values)
        verify(mode !== null)
        return mode
    }

    function watch(component, target) {
        return createTemporaryObject(component, testCase, { target: target })
    }

    function lastText(spy) {
        return spy.signalArguments[spy.count - 1][1]
    }

    function apply(mode, spy) {
        var text = lastText(spy)
        mode.layoutText = text
        return Layouts.effective(text, "DP-1", null, "desktop").widgets
    }

    // --- the right-click menu -------------------------------------------------

    function test_the_context_menu_offers_edit() {
        var menu = createTemporaryObject(menuComponent, testCase)
        var spy = watch(editSpyComponent, menu)
        var button = findChild(menu, "desktopMenuEdit")
        verify(button !== null)
        compare(spy.count, 0)
        mouseClick(button, button.width / 2, button.height / 2)
        compare(spy.count, 1)
    }

    function test_the_menu_offers_the_settings_window() {
        var menu = createTemporaryObject(menuComponent, testCase)
        var spy = watch(settingsSpyComponent, menu)
        var button = findChild(menu, "desktopMenuSettings")
        verify(button !== null)
        mouseClick(button, button.width / 2, button.height / 2)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], "appearance")
    }

    function test_the_menu_opens_the_colors_and_presets_pages() {
        var menu = createTemporaryObject(menuComponent, testCase)
        var colors = findChild(menu, "desktopMenuColors")
        verify(colors !== null)
        mouseClick(colors, colors.width / 2, colors.height / 2)
        verify(findChild(menu, "desktopMenuTheme").visible)
        var back = findChild(menu, "desktopMenuBack")
        verify(back !== null)
        mouseClick(back, back.width / 2, back.height / 2)
        var presets = findChild(menu, "desktopMenuPresets")
        mouseClick(presets, presets.width / 2, presets.height / 2)
        verify(findChild(menu, "desktopMenuPreset-glass").visible)
    }

    function test_a_quick_color_choice_goes_up_as_a_preference() {
        var menu = createTemporaryObject(menuComponent, testCase)
        var spy = watch(prefSpyComponent, menu)
        var colors = findChild(menu, "desktopMenuColors")
        mouseClick(colors, colors.width / 2, colors.height / 2)
        var theme = findChild(menu, "desktopMenuTheme")
        verify(theme !== null)
        theme.selected("light")
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], "appearance")
        compare(spy.signalArguments[0][1], "light")
    }

    function test_a_thumbnail_picks_its_wallpaper() {
        var menu = createTemporaryObject(menuComponent, testCase)
        var spy = watch(wallpaperSpyComponent, menu)
        var tile = findChild(menu, "desktopMenuWallpaper1")
        verify(tile !== null)
        mouseClick(tile, tile.width / 2, tile.height / 2)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], "/tmp/two.png")
    }

    function test_the_strip_ends_with_the_wallpaper_library() {
        var menu = createTemporaryObject(menuComponent, testCase)
        var spy = watch(settingsSpyComponent, menu)
        var more = findChild(menu, "desktopMenuMore")
        verify(more !== null)
        mouseClick(more, more.width / 2, more.height / 2)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], "wallpaper")
    }

    function test_a_saved_look_is_applied_from_the_menu() {
        var menu = createTemporaryObject(menuComponent, testCase, {
            prefs: {
                wallpaper: "/tmp/one.png",
                wallpaperSelection: "/tmp/one.png",
                appearance: "dark",
                colorScheme: "tonal",
                colorContrast: "0",
                surfaceStyle: "glass",
                lookPresets: "[{\"id\":\"u1\",\"name\":\"Mine\",\"values\":{\"radius\":20}}]"
            }
        })
        var spy = watch(presetSpyComponent, menu)
        var presets = findChild(menu, "desktopMenuPresets")
        mouseClick(presets, presets.width / 2, presets.height / 2)
        var row = findChild(menu, "desktopMenuPreset-u1")
        verify(row !== null)
        mouseClick(row, row.width / 2, row.height / 2)
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0].radius, 20)
    }

    function test_the_desktop_takes_the_secondary_button() {
        var catcher = createTemporaryObject(catcherComponent, testCase)
        var spy = watch(menuSpyComponent, catcher)
        mouseClick(catcher, 24, 32, Qt.RightButton)
        compare(spy.count, 1)
        compare(Math.round(spy.signalArguments[0][0]), 24)
        compare(Math.round(spy.signalArguments[0][1]), 32)
        mouseClick(catcher, 10, 10, Qt.LeftButton)
        compare(spy.count, 1)
    }

    function test_active_wallpaper_tile_is_wider_than_peeking_tiles() {
        var menu = createTemporaryObject(menuComponent, testCase)
        verify(menu !== null)
        var tile0 = findChild(menu, "desktopMenuWallpaper0")
        var tile1 = findChild(menu, "desktopMenuWallpaper1")
        verify(tile0 !== null)
        verify(tile1 !== null)
        verify(tile0.width > tile1.width)
        compare(tile0.height, tile1.height)
    }

    function test_grouped_menu_rows_use_outer_and_inner_radii() {
        var menu = createTemporaryObject(menuComponent, testCase)
        verify(menu !== null)
        var colors = findChild(menu, "desktopMenuColors")
        var presets = findChild(menu, "desktopMenuPresets")
        var settings = findChild(menu, "desktopMenuSettings")
        verify(colors !== null)
        verify(presets !== null)
        verify(settings !== null)
        var firstBg = findChild(colors, "rowBg")
        var middleBg = findChild(presets, "rowBg")
        var lastBg = findChild(settings, "rowBg")
        verify(firstBg !== null)
        verify(middleBg !== null)
        verify(lastBg !== null)
        verify(firstBg.topLeftRadius > firstBg.bottomLeftRadius)
        compare(middleBg.topLeftRadius, middleBg.bottomLeftRadius)
        verify(middleBg.topLeftRadius < firstBg.topLeftRadius)
        verify(lastBg.bottomLeftRadius > lastBg.topLeftRadius)
    }

    function test_strip_scroll_buttons_move_by_blocks() {
        var menu = createTemporaryObject(menuComponent, testCase, {
            prefs: {
                wallpaper: "/tmp/1.png",
                wallpaperSelection: "/tmp/1.png|/tmp/2.png|/tmp/3.png|/tmp/4.png|/tmp/5.png|/tmp/6.png",
                appearance: "dark",
                colorScheme: "tonal",
                colorContrast: "0",
                surfaceStyle: "glass",
                lookPresets: "[]"
            }
        })
        verify(menu !== null)
        var strip = findChild(menu, "desktopMenuStrip")
        var nextBtn = findChild(menu, "desktopMenuStripNext")
        var prevBtn = findChild(menu, "desktopMenuStripPrev")
        var tile2 = findChild(menu, "desktopMenuWallpaper2")
        verify(strip !== null)
        verify(nextBtn !== null)
        verify(prevBtn !== null)
        verify(tile2 !== null)
        compare(strip.contentX, 0)

        nextBtn.clicked()
        tryCompare(strip, "contentX", tile2.x, 1000)
        verify(strip.contentX >= VitrailTokens.desktopEdit.strip.activeWidth
                                  + VitrailTokens.desktopEdit.strip.tile
                                  + 2 * VitrailTokens.desktopEdit.strip.gap)

        prevBtn.clicked()
        tryCompare(strip, "contentX", 0, 1000)
    }

    // --- the flag and the three tabs -----------------------------------------

    function test_the_edit_flag_shows_and_hides_the_container() {
        var mode = makeMode()
        verify(!mode.visible)
        mode.active = true
        tryCompare(mode, "progress", 1, 1000)
        verify(mode.visible)
        mode.active = false
        tryCompare(mode, "progress", 0, 1000)
        verify(!mode.visible)
    }

    function test_the_three_tabs_put_the_desktop_in_the_middle() {
        var mode = makeMode({ active: true })
        wait(20)
        compare(mode.tabs.map(function (tab) { return tab.key }), ["bar", "desktop", "dock", "panel"])
        compare(mode.tab, "desktop")
        var tabs = findChild(mode, "desktopEditTabs")
        verify(tabs !== null)
        compare(tabs.current, "desktop")
        mode.tab = "bar"
        wait(20)
        compare(tabs.current, "bar")
        var addBtn = findChild(mode, "desktopAddWidgetButton")
        verify(addBtn !== null)
        verify(!addBtn.visible)
        mode.tab = "panel"
        wait(20)
        compare(tabs.current, "panel")
        mode.tab = "desktop"
        wait(20)
        verify(addBtn.visible)
    }

    // --- the add-widget picker ------------------------------------------------

    function test_add_widget_button_opens_picker_with_all_desktop_widgets_and_places_on_click() {
        var mode = makeMode({ active: true, layoutText: "" })
        var spy = watch(changedSpyComponent, mode)
        wait(20)

        var addBtn = findChild(mode, "desktopAddWidgetButton")
        verify(addBtn !== null)
        compare(addBtn.visible, true)

        var panel = findChild(mode, "desktopAddWidgetPanel")
        verify(panel !== null)
        compare(panel.visible, false)

        mouseClick(addBtn, addBtn.width / 2, addBtn.height / 2)
        compare(panel.visible, true)

        var desktopWidgets = Widgets.on("desktop")
        verify(desktopWidgets.length > 0)
        for (var i = 0; i < desktopWidgets.length; i++) {
            var id = desktopWidgets[i].id
            verify(findChild(mode, "desktopAddItem." + id) !== null, id)
        }

        var clockTile = findChild(mode, "desktopAddItem.clock")
        verify(clockTile !== null)
        mouseClick(clockTile, clockTile.width / 2, clockTile.height / 2)
        compare(spy.count, 1)
        var widgets = apply(mode, spy)
        compare(widgets.length, 1)
        compare(widgets[0].id, "clock")
        compare(mode.selection, "clock")
        compare(panel.visible, false)
    }

    function test_choosing_a_variant_places_the_widget_and_writes_the_document() {
        var mode = makeMode({ active: true, layoutText: "" })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.chooseVariant("clock", "compact")
        compare(spy.count, 1)
        var widgets = apply(mode, spy)
        compare(widgets.length, 1)
        compare(widgets[0].id, "clock")
        compare(widgets[0].style, "compact")
        compare(mode.selection, "clock")
    }

    function test_a_placed_widget_takes_the_new_variant_without_moving() {
        var start = JSON.stringify({
            monitors: { "DP-1": { widgets: [
                { id: "media", x: 0.2, y: 0.3, size: "lg", style: "disc" }
            ] } }
        })
        var mode = makeMode({ active: true, layoutText: start })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.chooseVariant("media", "minimal")
        var widgets = apply(mode, spy)
        compare(widgets.length, 1)
        compare(widgets[0].x, 0.2)
        compare(widgets[0].y, 0.3)
        compare(widgets[0].size, "lg")
        compare(widgets[0].style, "minimal")
    }

    // --- drag, resize and typography -----------------------------------------

    function test_a_drag_keeps_the_card_inside_the_desktop() {
        var corner = Editor.moveTo(-50, -50, 100, 50, 500, 400)
        compare(corner.x, 0)
        compare(corner.y, 0)
        corner = Editor.moveTo(900, 900, 100, 50, 500, 400)
        compare(corner.x, 0.8)
        compare(corner.y, 0.875)
        corner = Editor.moveTo(100, 50, 100, 50, 500, 400)
        compare(corner.x, 0.2)
        compare(corner.y, 0.125)

        var start = JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "clock", x: 0.2, y: 0.2 }] } }
        })
        var mode = makeMode({ active: true, layoutText: start })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.moveWidget("clock", 400, 300, 200, 80, 1000, 600)
        var widgets = apply(mode, spy)
        compare(widgets[0].x, 0.4)
        compare(widgets[0].y, 0.5)
        mode.moveWidget("clock", -80, 900, 200, 80, 1000, 600)
        widgets = apply(mode, spy)
        compare(widgets[0].x, 0)
        compare(widgets[0].y, 1 - 80 / 600)
    }

    function test_free_resize_updates_continuous_scale_in_document() {
        compare(Layouts.desktopConfigure(Layouts.desktopAdd([], "clock", 0.5, 0.5), "clock", { scale: 1.65 })[0].scale, 1.65)
        compare(Layouts.desktopConfigure(Layouts.desktopAdd([], "clock", 0.5, 0.5), "clock", { scale: 0.1 })[0].scale, 0.5)
        compare(Layouts.desktopConfigure(Layouts.desktopAdd([], "clock", 0.5, 0.5), "clock", { scale: 9 })[0].scale, 2.5)

        var start = JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "clock", x: 0.2, y: 0.2, style: "full" }] } }
        })
        var mode = makeMode({ active: true, layoutText: start })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.selection = "clock"

        mode.setScale("clock", 1.75)
        var widgets = apply(mode, spy)
        compare(widgets[0].scale, 1.75)

        mode.resizeWidget("clock", Widgets.widthOf("clock", "md") * 1.5)
        widgets = apply(mode, spy)
        verify(Math.abs(widgets[0].scale - 1.5) < 0.05)

        verify(findChild(mode, "desktopEditScale") !== null)
        verify(findChild(mode, "desktopResizeHandle") !== null)
    }

    function test_the_inspector_writes_font_weight_and_italic() {
        var mode = makeMode({ active: true, layoutText: "" })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.chooseVariant("notes", "plain")
        apply(mode, spy)
        compare(mode.fontOptions().map(function (option) { return option.key }),
                ["", "Inter", "DejaVu Sans"])
        compare(mode.weightOptions().length, 4)
        mode.setFont("notes", "DejaVu Sans")
        apply(mode, spy)
        mode.setWeight("notes", "bold")
        apply(mode, spy)
        mode.setItalic("notes", true)
        var widgets = apply(mode, spy)
        compare(widgets[0].font, "DejaVu Sans")
        compare(widgets[0].weight, "bold")
        compare(widgets[0].italic, true)
        verify(findChild(mode, "desktopEditInspector") !== null)
        verify(findChild(mode, "desktopEditFont") !== null)
    }

    function test_removing_the_selected_widget_clears_the_selection() {
        var mode = makeMode({ active: true, layoutText: "" })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.chooseVariant("clock", "full")
        apply(mode, spy)
        mode.removeWidget("clock")
        var widgets = apply(mode, spy)
        compare(widgets.length, 0)
        compare(mode.selection, "")
    }

    // --- stale and empty documents -------------------------------------------

    function test_a_stale_or_empty_document_is_an_empty_desktop() {
        var bad = makeMode({ active: true, layoutText: "not json" })
        compare(bad.placed.length, 0)
        var stale = makeMode({ active: true, layoutText: JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "ghost", x: 0.5, y: 0.5 }] } }
        }) })
        compare(stale.placed.length, 0)
        var clamped = makeMode({ active: true, layoutText: JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "clock", x: 4, y: -4 }] } }
        }) })
        compare(clamped.placed.length, 1)
        compare(clamped.placed[0].x, 1)
        compare(clamped.placed[0].y, 0)
    }

    function test_another_monitor_is_left_alone() {
        var start = JSON.stringify({
            monitors: { "HDMI-A-1": { widgets: [{ id: "weather", x: 0.1, y: 0.1 }] } }
        })
        var mode = makeMode({ active: true, layoutText: start })
        var spy = watch(changedSpyComponent, mode)
        wait(20)
        mode.chooseVariant("clock", "minimal")
        var widgets = apply(mode, spy)
        compare(widgets.length, 1)
        var text = lastText(spy)
        compare(Layouts.desktopCount(text), 2)
        compare(Layouts.effective(text, "HDMI-A-1", null, "desktop").widgets[0].id, "weather")
    }

    // --- the fullscreen policy and the exit ----------------------------------

    function test_the_notification_panel_and_toasts_stay_out_of_fullscreen_and_the_editor() {
        verify(Policy.notificationsAllowed(false, false))
        verify(!Policy.notificationsAllowed(true, false))
        verify(!Policy.notificationsAllowed(false, true))
        verify(!Policy.notificationsAllowed(true, true))
        verify(Policy.toastsAllowed(false, false))
        verify(!Policy.toastsAllowed(true, false))
        verify(!Policy.toastsAllowed(false, true))
        verify(Policy.barDrawn(false, false))
        verify(!Policy.barDrawn(false, true))
        verify(!Policy.barDrawn(true, false))
        verify(Policy.barWindowAlive())
        verify(Policy.osdAllowed())
    }

    function test_done_and_escape_both_close_the_editor() {
        var mode = makeMode({ active: true })
        var finishedSpy = watch(finishedSpyComponent, mode)
        var cancelledSpy = watch(cancelledSpyComponent, mode)
        wait(20)
        mode.forceActiveFocus()
        wait(20)

        var dialog = findChild(mode, "studioConfirmDialog")
        verify(dialog !== null)
        compare(dialog.open, false)

        // Escape opens cancel confirmation modal; confirming emits cancelled
        keyPress(Qt.Key_Escape)
        compare(mode.confirmMode, "cancel")
        compare(dialog.open, true)
        compare(dialog.mode, "cancel")
        compare(cancelledSpy.count, 0)
        compare(finishedSpy.count, 0)
        tryCompare(dialog, "opacity", 1, 1000)

        var acceptBtn = findChild(dialog, "studioConfirmAccept")
        verify(acceptBtn !== null)
        mouseClick(acceptBtn, acceptBtn.width / 2, acceptBtn.height / 2)
        compare(cancelledSpy.count, 1)
        compare(finishedSpy.count, 0)
        compare(mode.confirmMode, "")

        // Done button opens apply confirmation modal; confirming emits finished
        var done = findChild(mode, "desktopEditDone")
        verify(done !== null)
        mouseClick(done, done.width / 2, done.height / 2)
        compare(mode.confirmMode, "apply")
        compare(dialog.open, true)
        compare(dialog.mode, "apply")
        compare(finishedSpy.count, 0)
        tryCompare(dialog, "opacity", 1, 1000)

        mouseClick(acceptBtn, acceptBtn.width / 2, acceptBtn.height / 2)
        compare(finishedSpy.count, 1)
        compare(cancelledSpy.count, 1)
        compare(mode.confirmMode, "")
    }

    function test_placed_clock_renders_live_preview_and_updates_style_in_editor() {
        var mode = makeMode({
            active: true,
            layoutText: "",
            clock: ({
                format: "12h", amPm: true, dateFormat: "iso", dateFormatCustom: "",
                style: "overlap", analogBg: "cookie", analogHands: "material",
                font: "", weight: "", italic: false
            })
        })
        var layoutSpy = watch(changedSpyComponent, mode)
        var prefSpy = watch(prefSpyComponent, mode)
        wait(20)

        mode.chooseVariant("clock", "overlap")
        apply(mode, layoutSpy)
        wait(20)

        var preview = findChild(mode, "desktopEditClockPreview")
        verify(preview !== null)
        compare(preview.visible, true)
        compare(preview.resolvedStyle, "overlap")

        mode.setStyle("clock", "analogClassic")
        apply(mode, layoutSpy)
        wait(20)

        compare(preview.resolvedStyle, "analogClassic")
        var bg = findChild(mode, "desktopEditClockBg")
        var hands = findChild(mode, "desktopEditClockHands")
        verify(bg !== null)
        verify(hands !== null)
        compare(bg.visible, true)
        compare(hands.visible, true)
    }

    function test_selected_placed_widget_shows_direct_delete_button_and_clock_controls() {
        var mode = makeMode({
            active: true,
            layoutText: "",
            clock: ({
                format: "12h", amPm: true, dateFormat: "iso", dateFormatCustom: "",
                style: "overlap", analogBg: "cookie", analogHands: "material",
                font: "", weight: "", italic: false
            })
        })
        var layoutSpy = watch(changedSpyComponent, mode)
        var prefSpy = watch(prefSpyComponent, mode)
        wait(20)

        mode.addWidget("clock")
        var widgets = apply(mode, layoutSpy)
        wait(20)
        compare(widgets.length, 1)
        compare(mode.selection, "clock")

        var delBtn = findChild(mode, "desktopWidgetDelete")
        verify(delBtn !== null)
        compare(delBtn.visible, true)

        mode.setStyle("clock", "analogClassic")
        widgets = apply(mode, layoutSpy)
        wait(20)

        var names = [
            "desktopEditClockBg",
            "desktopEditClockHands",
            "desktopEditClockBgOpacity",
            "desktopEditClockMargin",
            "desktopEditClockShowDate",
            "desktopEditClockShowSeconds"
        ]
        for (var i = 0; i < names.length; i++) {
            var ctrl = findChild(mode, names[i])
            verify(ctrl !== null, names[i])
            compare(ctrl.visible, true)
        }

        mode.setClockOption("clock", {
            analogBg: "gem",
            analogHands: "lollipop",
            bgOpacity: 0.4,
            edgeMargin: 0.8,
            showDate: false,
            showSeconds: false
        })
        widgets = apply(mode, layoutSpy)
        compare(widgets[0].analogBg, "gem")
        compare(widgets[0].analogHands, "lollipop")
        compare(widgets[0].bgOpacity, 0.4)
        compare(widgets[0].edgeMargin, 0.8)
        compare(widgets[0].showDate, false)
        compare(widgets[0].showSeconds, false)
        compare(prefSpy.count, 0)

        var countBeforeDelete = layoutSpy.count
        mouseClick(delBtn, delBtn.width / 2, delBtn.height / 2)
        compare(layoutSpy.count, countBeforeDelete + 1)
        widgets = apply(mode, layoutSpy)
        compare(widgets.length, 0)
        compare(mode.selection, "")
    }

    function test_visualizer_z_order_above_wallpaper_below_widgets_and_edge_mode() {
        var widgets = [
            { id: "visualizer", x: 0, y: 0.7, size: "md", scale: 1, w: 800, h: 110, style: "horizon", placement: "topBottom", colorMode: "gradient" },
            { id: "clock", x: 0.4, y: 0.4, size: "md", scale: 1, style: "full" }
        ]
        var doc = JSON.stringify({
            shared: widgets,
            monitors: { "DP-1": { widgets: widgets } }
        })
        var mode = makeMode({
            active: true,
            layoutText: doc
        })
        wait(40)

        var frame = findChild(mode, "studioDesktopFrame")
        var visCard = findChild(mode, "desktopEditWidget.visualizer")
        var clockCard = findChild(mode, "desktopEditWidget.clock")
        verify(frame !== null)
        verify(visCard !== null)
        verify(clockCard !== null)

        // Strictly above wallpaper (z: 0) and strictly below sibling widgets (z >= 4)
        compare(visCard.z, 1)
        verify(clockCard.z >= 4)
        verify(visCard.z < clockCard.z)

        // Edge mode aligns flush to the inner frame rect of desktopFrame and disables resize handles
        compare(visCard.visualizerEdgeMode, true)
        compare(visCard.x, 1)
        compare(visCard.y, 1)
        compare(visCard.width, Math.max(1, frame.width - 2))
        compare(visCard.height, Math.max(1, frame.height - 2))

        var visPreview = findChild(mode, "desktopEditVisualizerPreview")
        verify(visPreview !== null)
        compare(visPreview.visible, true)
        compare(visPreview.placement, "topBottom")
        compare(visPreview.colorMode, "gradient")
        verify(findChild(visPreview, "desktopVisualizerEdge-top") !== null)
        verify(findChild(visPreview, "desktopVisualizerEdge-bottom") !== null)

        mode.selectWidget("visualizer")
        wait(20)
        // Still below sibling widgets even when selected
        verify(visCard.z < clockCard.z)
        var resizeH = findChild(visCard, "desktopResizeHandle")
        verify(resizeH !== null && !resizeH.visible)
    }
}
