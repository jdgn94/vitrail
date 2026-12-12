import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/widgets"
import "../../bar/layouts.js" as Layouts
import "../../bar/widgets.js" as Registry
import "../../bar/kit"

TestCase {
    id: testCase

    name: "FreeResize"
    when: windowShown
    visible: true
    width: 900
    height: 820

    VitrailPalette {
        id: palette
    }

    readonly property var testStrings: ({
        "desktop.edit.palette": "Widgets",
        "desktop.edit.surface.desktop": "Desktop",
        "desktop.edit.selected": "Selected widget",
        "desktop.edit.scale": "Size",
        "studio.widgets.width": "Width",
        "studio.widgets.height": "Height",
        "studio.widgets.resetSize": "Reset",
        "studio.widgets.added": "Added",
        "studio.widgets.catalog": "Available widgets"
    })

    Component {
        id: spyComponent

        SignalSpy {}
    }

    Component {
        id: desktopWidgetHostComponent

        DesktopWidget {
            widgetId: "weather"
            now: new Date(2026, 10, 6, 14, 5)
            strings: testCase.testStrings
        }
    }

    Component {
        id: analogClockHostComponent

        DesktopWidget {
            widgetId: "clock"
            style: "analogClassic"
            now: new Date(2026, 10, 6, 14, 5)
            strings: testCase.testStrings
        }
    }

    Component {
        id: widgetsDrawerComponent

        StudioWidgetsDrawer {
            height: 760
            strings: testCase.testStrings
            surface: "desktop"
            placed: [
                {
                    id: "weather",
                    x: 0.4,
                    y: 0.3,
                    size: "md",
                    scale: 1.0,
                    style: "full",
                    font: "",
                    weight: "",
                    italic: false
                }
            ]
            selection: "weather"
            selectedEntry: placed[0]
            fonts: ["Inter"]
            clock: ({})
            lockscreenSyncDesktop: false
            busy: false
        }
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
            warning: palette.warning,
            warningForeground: palette.warningForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function watch(target, name) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: name })
    }

    function test_constants_and_cleanDimension() {
        compare(Layouts.WIDGET_MIN_W, 80)
        compare(Layouts.WIDGET_MAX_W, 960)
        compare(Layouts.WIDGET_MIN_H, 60)
        compare(Layouts.WIDGET_MAX_H, 720)

        compare(Layouts.cleanDimension(null, 80, 960), 0)
        compare(Layouts.cleanDimension(undefined, 80, 960), 0)
        compare(Layouts.cleanDimension("", 80, 960), 0)
        compare(Layouts.cleanDimension(false, 80, 960), 0)
        compare(Layouts.cleanDimension(true, 80, 960), 0)
        compare(Layouts.cleanDimension(0, 80, 960), 0)
        compare(Layouts.cleanDimension(-15, 80, 960), 0)
        compare(Layouts.cleanDimension(NaN, 80, 960), 0)
        compare(Layouts.cleanDimension(Infinity, 80, 960), 0)

        compare(Layouts.cleanDimension(30, 80, 960), 80)
        compare(Layouts.cleanDimension(1500, 80, 960), 960)
        compare(Layouts.cleanDimension(320.6, 80, 960), 321)

        compare(Layouts.cleanDimension(10, 60, 720), 60)
        compare(Layouts.cleanDimension(900, 60, 720), 720)
        compare(Layouts.cleanDimension(180.4, 60, 720), 180)
    }

    function test_clean_and_copy_preserve_shape_without_custom_dimensions() {
        var added = Layouts.desktopAdd([], "weather", 0.3, 0.4, "desktop")
        compare(added.length, 1)
        verify(!Layouts.has(added[0], "w"))
        verify(!Layouts.has(added[0], "h"))

        var cleaned = Layouts.cleanDesktopWidget({ id: "weather", x: 0.3, y: 0.4, w: 0, h: 0 }, "desktop")
        verify(cleaned !== null)
        verify(!Layouts.has(cleaned, "w"))
        verify(!Layouts.has(cleaned, "h"))

        var copied = Layouts.copyDesktopWidgets(added)
        compare(copied.length, 1)
        verify(!Layouts.has(copied[0], "w"))
        verify(!Layouts.has(copied[0], "h"))
    }

    function test_desktopConfigure_independent_dimensions_clamping_and_clear() {
        var list = Layouts.desktopAdd([], "clock", 0.5, 0.5, "desktop")

        // Independent width and height patching
        list = Layouts.desktopConfigure(list, "clock", { w: 420 }, "desktop")
        compare(list[0].w, 420)
        verify(!Layouts.has(list[0], "h"))

        list = Layouts.desktopConfigure(list, "clock", { h: 240 }, "desktop")
        compare(list[0].w, 420)
        compare(list[0].h, 240)

        // Clamping to [80..960] x [60..720]
        list = Layouts.desktopConfigure(list, "clock", { w: 12, h: 9999 }, "desktop")
        compare(list[0].w, 80)
        compare(list[0].h, 720)

        list = Layouts.desktopConfigure(list, "clock", { w: 2000, h: 5 }, "desktop")
        compare(list[0].w, 960)
        compare(list[0].h, 60)

        // Scale continues working identically
        list = Layouts.desktopConfigure(list, "clock", { scale: 1.5 }, "desktop")
        compare(list[0].scale, 1.5)
        compare(list[0].size, "lg")
        compare(list[0].w, 960)
        compare(list[0].h, 60)

        // Clear back to auto via { w: 0, h: 0 }
        list = Layouts.desktopConfigure(list, "clock", { w: 0, h: 0 }, "desktop")
        verify(!Layouts.has(list[0], "w"))
        verify(!Layouts.has(list[0], "h"))
    }

    function test_roundtrip_write_and_effective_across_surfaces() {
        var surfaces = ["desktop", "lockscreen", "aod"]
        for (var i = 0; i < surfaces.length; i++) {
            var surface = surfaces[i]
            var widgets = Layouts.desktopAdd([], "weather", 0.25, 0.4, surface)
            widgets = Layouts.desktopConfigure(widgets, "weather", { w: 448, h: 256 }, surface)

            // Synced round-trip
            var syncedText = Layouts.write("", "DP-1", { widgets: widgets }, surface, true)
            verify(syncedText !== null)
            var syncedEff = Layouts.effective(syncedText, "HDMI-A-1", null, surface, true).widgets
            compare(syncedEff.length, 1)
            compare(syncedEff[0].w, 448)
            compare(syncedEff[0].h, 256)

            // Per-monitor round-trip
            var monText = Layouts.write("", "DP-1", { widgets: widgets }, surface, false)
            verify(monText !== null)
            var monEff = Layouts.effective(monText, "DP-1", null, surface, false).widgets
            compare(monEff.length, 1)
            compare(monEff[0].w, 448)
            compare(monEff[0].h, 256)

            // Clearing via { w: 0, h: 0 }
            var cleared = Layouts.desktopConfigure(monEff, "weather", { w: 0, h: 0 }, surface)
            var clearedText = Layouts.write(monText, "DP-1", { widgets: cleared }, surface, false)
            verify(clearedText !== null)
            var clearedEff = Layouts.effective(clearedText, "DP-1", null, surface, false).widgets
            verify(!Layouts.has(clearedEff[0], "w"))
            verify(!Layouts.has(clearedEff[0], "h"))
        }
    }

    function test_desktop_widget_custom_dimensions_and_analog_clock_dial() {
        var host = createTemporaryObject(desktopWidgetHostComponent, testCase, {
            widgetScale: 1.5,
            customWidth: 450,
            customHeight: 270
        })
        verify(host !== null)
        compare(host.implicitWidth, 450)
        compare(host.implicitHeight, 270)
        compare(host.preferredWidth, 450)
        var loader = host.children[0]
        compare(Math.round(loader.width * host.contentScale), 450)

        var clockHost = createTemporaryObject(analogClockHostComponent, testCase, {
            customWidth: 400,
            customHeight: 220
        })
        verify(clockHost !== null)
        compare(clockHost.implicitWidth, 400)
        compare(clockHost.implicitHeight, 220)
        var dial = findChild(clockHost, "analogClockFace")
        verify(dial !== null)
        compare(dial.dialSize, 220)
    }

    function test_studio_widgets_drawer_dimension_sliders_and_reset() {
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var widthSlider = findChild(drawer, "studioWidgetWidthSlider")
        var heightSlider = findChild(drawer, "studioWidgetHeightSlider")
        var resetBtn = findChild(drawer, "studioWidgetResetSize")
        verify(widthSlider !== null)
        verify(heightSlider !== null)
        verify(resetBtn !== null)

        // Default auto initialization
        compare(widthSlider.from, 80)
        compare(widthSlider.to, 960)
        compare(widthSlider.stepSize, 8)
        compare(widthSlider.suffix, " px")
        compare(widthSlider.value, Registry.widthOf("weather", "md"))

        compare(heightSlider.from, 60)
        compare(heightSlider.to, 720)
        compare(heightSlider.stepSize, 8)
        compare(heightSlider.suffix, " px")
        compare(heightSlider.value, VitrailTokens.desktopEdit.cardMd)
        verify(!resetBtn.visible)

        var dimSpy = watch(drawer, "setDimensions")

        // Moving width slider while h is unset keeps h=0
        widthSlider.moved(480)
        compare(dimSpy.count, 1)
        compare(dimSpy.signalArguments[0][0], "weather")
        compare(dimSpy.signalArguments[0][1], 480)
        compare(dimSpy.signalArguments[0][2], 0)

        // With custom dimensions active, sliders reflect them and Reset is visible
        drawer.selectedEntry = Object.assign({}, drawer.placed[0], { w: 480, h: 240 })
        waitForRendering(drawer)
        compare(widthSlider.value, 480)
        compare(heightSlider.value, 240)
        verify(resetBtn.visible)

        heightSlider.moved(304)
        compare(dimSpy.count, 2)
        compare(dimSpy.signalArguments[1][0], "weather")
        compare(dimSpy.signalArguments[1][1], 480)
        compare(dimSpy.signalArguments[1][2], 304)

        // Clicking reset emits setDimensions(id, 0, 0)
        tryVerify(function () { return resetBtn.width > 0 && resetBtn.height > 0 }, 1000)
        mouseClick(resetBtn, resetBtn.width / 2, resetBtn.height / 2)
        compare(dimSpy.count, 3)
        compare(dimSpy.signalArguments[2][0], "weather")
        compare(dimSpy.signalArguments[2][1], 0)
        compare(dimSpy.signalArguments[2][2], 0)
    }
}
