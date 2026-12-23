import QtQuick
import QtTest
import "../../kit"
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/lock/lock.js" as Lock
import "../../bar/calendar/calendar.js" as Calendar
import "../../bar/widgets"

// Unit tests for Lockscreen/AOD exclusive widget L4 (glance): registry
// exclusivity, layout persistence/isolation, inline/stacked/minimal styles,
// privacy masking (hides event title, keeps date & weather), sample preview,
// and AOD monochrome rendering.
TestCase {
    id: testCase

    name: "Glance"
    width: 520
    height: 240
    visible: true
    when: windowShown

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
            outline: palette.outline,
            error: palette.error,
            warning: palette.warning
        })
    }

    readonly property var testStrings: ({
        "panel.widget.glance": "At a glance",
        "glance.eventHidden": "Upcoming event",
        "date.today": "Today"
    })

    Component {
        id: glanceComponent

        DesktopGlance {}
    }

    function test_registry_exclusivity_and_defaults() {
        compare(Registry.find("glance", "desktop"), null)
        var lockEntry = Registry.find("glance", "lockscreen")
        var aodEntry = Registry.find("glance", "aod")
        verify(lockEntry !== null)
        verify(aodEntry !== null)
        compare(lockEntry.styles, ["inline", "stacked", "minimal"])
        compare(lockEntry.interactive, false)
        compare(Registry.widthOf("glance", "md"), 380)
    }

    function test_layout_persistence_and_isolation_and_privacy() {
        var widgets = Layouts.desktopAdd([], "glance", 0.5, 0.22, "lockscreen")
        widgets = Layouts.desktopConfigure(widgets, "glance", {
            style: "stacked",
            bgOpacity: 0.75,
            showDate: true,
            showWeather: true,
            showEvent: false
        }, "lockscreen")
        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var placed = Layouts.sanitize(rawDoc, "lockscreen").monitors["DP-1"].widgets[0]
        compare(placed.id, "glance")
        compare(placed.style, "stacked")
        fuzzyCompare(placed.bgOpacity, 0.75, 0.001)
        compare(placed.showDate, true)
        compare(placed.showWeather, true)
        compare(placed.showEvent, false)
        compare(placed.analogBg, undefined)
        compare(placed.statusItems, undefined)
        compare(placed.onlyWhenCharging, undefined)

        var filtered = Lock.filterPrivacyWidgets([placed], true)
        compare(filtered[0].masked, true)
    }

    function test_styles_weather_event_privacy_and_monochrome() {
        var now = new Date(2026, 11, 23, 9, 15, 0)
        var todayKey = Calendar.dateKey(now)
        var w = createTemporaryObject(glanceComponent, testCase, {
            now: now,
            language: "en",
            weather: ({ current: { temperature: 22.4, code: 0 }, units: { temperature: "°C" } }),
            calendarEvents: [{ date: todayKey, startTime: "10:30", title: "Secret Board Meeting", allDay: false }],
            strings: testCase.testStrings,
            size: "md",
            variant: "inline",
            bgOpacity: 0.85,
            showDate: true,
            showWeather: true,
            showEvent: true,
            privacyMasked: false,
            monochrome: false,
            previewSample: false
        })
        verify(w !== null)
        waitForRendering(w)
        verify(w.visible)
        compare(w.tempLabel, "22°C")
        verify(w.eventLabel.indexOf("Secret Board Meeting") >= 0)
        verify(w.eventLabel.indexOf("10:30") >= 0)

        // Privacy masks ONLY the event title, keeping date & weather visible
        w.privacyMasked = true
        waitForRendering(w)
        compare(w.eventLabel, "Upcoming event")
        compare(w.tempLabel, "22°C")
        verify(w.dateLabel !== "")

        // Stacked and minimal styles
        w.variant = "stacked"
        waitForRendering(w)
        var bg = findChild(w, "desktopGlanceBg")
        var stacked = findChild(w, "desktopGlanceStacked")
        verify(bg !== null && bg.visible)
        verify(stacked !== null && stacked.visible)

        w.variant = "minimal"
        waitForRendering(w)
        verify(!bg.visible)

        // Monochrome AOD renders pure white foreground and black surface
        w.monochrome = true
        waitForRendering(w)
        compare(String(w.bgColor), "#000000")
        compare(String(w.fgColor), "#ffffff")

        // Sample preview populates weather & event when empty
        w.weather = ({})
        w.calendarEvents = []
        w.privacyMasked = false
        w.previewSample = true
        waitForRendering(w)
        compare(w.tempLabel, "22°")
        verify(w.eventLabel !== "")
    }
}
