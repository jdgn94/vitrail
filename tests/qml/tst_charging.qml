import QtQuick
import QtTest
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/widgets"

// Unit tests for Lockscreen/AOD exclusive widget L2 (charging): registry
// exclusivity, layout persistence/isolation, all three styles (pill, ring, bar),
// onlyWhenCharging gating, ETA formatting, fast charging, and AOD monochrome.
TestCase {
    id: testCase

    name: "Charging"
    width: 480
    height: 240
    visible: true
    when: windowShown

    readonly property var testStrings: ({
        "panel.widget.charging": "Charging status",
        "battery.charging": "Charging",
        "battery.discharging": "On battery",
        "battery.full": "Fully charged",
        "battery.unknown": "Unknown",
        "battery.remaining": "%1 left",
        "battery.untilFull": "%1 until full",
        "battery.hours": "%1 h",
        "battery.minutes": "%1 min",
        "charging.fast": "Fast charging"
    })

    Component {
        id: chargingComponent

        DesktopCharging {}
    }

    function test_registry_exclusivity_and_defaults() {
        compare(Registry.find("charging", "desktop"), null)
        var lockEntry = Registry.find("charging", "lockscreen")
        var aodEntry = Registry.find("charging", "aod")
        verify(lockEntry !== null)
        verify(aodEntry !== null)
        compare(lockEntry.styles, ["pill", "ring", "bar"])
        compare(lockEntry.interactive, false)
        compare(Registry.widthOf("charging", "md"), 280)
    }

    function test_layout_persistence_and_isolation() {
        var widgets = Layouts.desktopAdd([], "charging", 0.5, 0.72, "lockscreen")
        widgets = Layouts.desktopConfigure(widgets, "charging", {
            style: "ring",
            bgOpacity: 0.65,
            onlyWhenCharging: true,
            showEta: false
        }, "lockscreen")
        compare(widgets.length, 1)
        var placed = widgets[0]
        compare(placed.id, "charging")
        compare(placed.style, "ring")
        compare(placed.bgOpacity, 0.65)
        compare(placed.onlyWhenCharging, true)
        compare(placed.showEta, false)
        compare(placed.analogBg, undefined)
        compare(placed.sliderStyle, undefined)
        compare(placed.ownerText, undefined)

        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var sanitized = Layouts.sanitize(rawDoc, "lockscreen")
        var read = sanitized.monitors["DP-1"].widgets
        compare(read.length, 1)
        compare(read[0].style, "ring")
        compare(read[0].bgOpacity, 0.65)
        compare(read[0].onlyWhenCharging, true)
        compare(read[0].showEta, false)
    }

    function test_styles_fast_charging_and_only_when_charging() {
        var w = createTemporaryObject(chargingComponent, testCase, {
            mainBattery: ({ present: true, percentage: 62, state: "charging", timeToEmpty: 42, powerRate: 45 }),
            strings: testCase.testStrings,
            size: "md",
            variant: "pill",
            bgOpacity: 0.8,
            onlyWhenCharging: true,
            showEta: true,
            monochrome: false,
            previewSample: false
        })
        verify(w !== null)
        waitForRendering(w)
        compare(w.hasRealBattery, true)
        compare(w.isCharging, true)
        compare(w.shown, true)
        verify(w.visible)
        compare(w.effectiveStyle, "pill")
        compare(w.isFastCharging, true)

        var pct = findChild(w, "desktopChargingPercent")
        var state = findChild(w, "desktopChargingState")
        verify(pct !== null && pct.text === "62%")
        verify(state !== null && state.text.indexOf("Fast charging") >= 0)
        verify(state.text.indexOf("42 min until full") >= 0)

        // Hide ETA
        w.showEta = false
        waitForRendering(w)
        verify(state.text === "Fast charging")

        // Switch to ring and bar styles
        w.variant = "ring"
        waitForRendering(w)
        var ring = findChild(w, "desktopChargingRing")
        verify(ring !== null && ring.visible)

        w.variant = "bar"
        waitForRendering(w)
        var fill = findChild(w, "desktopChargingBarFill")
        verify(fill !== null && fill.visible)

        // Discharging + onlyWhenCharging hides widget when not previewSample
        w.mainBattery = ({ present: true, percentage: 55, state: "discharging", timeToEmpty: 180, powerRate: 0 })
        waitForRendering(w)
        compare(w.visible, false)

        // Sample preview forces visible even without battery
        w.mainBattery = ({ present: false, percentage: null, state: "unknown", timeToEmpty: 0 })
        w.previewSample = true
        waitForRendering(w)
        compare(w.visible, true)
        compare(w.usingSample, true)

        // Monochrome AOD renders pure white foreground and black surface
        w.monochrome = true
        waitForRendering(w)
        compare(String(w.bgColor), "#000000")
        compare(String(w.fgColor), "#ffffff")
    }
}
