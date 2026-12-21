import QtQuick
import QtTest
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../kit/presets.js" as Presets

// Placed-widget layouts for lockscreen and Always-On Display (AOD) surfaces,
// surface registry membership, desktop-to-lockscreen copy, and preset sections.
TestCase {
    name: "LockscreenAod"

    function test_registry_on_lockscreen_and_aod() {
        var lockIds = Registry.on("lockscreen").map(function (w) { return w.id }).sort()
        compare(lockIds, [
            "calendar", "clock", "countdown", "devices", "greeting", "image", "media", "notes", "pomodoro", "resources", "timer", "weather", "worldclock"
        ])

        var aodIds = Registry.on("aod").map(function (w) { return w.id }).sort()
        compare(aodIds, [
            "calendar", "clock", "countdown", "devices", "media", "pomodoro", "resources", "timer", "weather", "worldclock"
        ])

        verify(Registry.find("toggles", "lockscreen") === null)
        verify(Registry.find("image", "aod") === null)
        verify(Registry.find("notes", "aod") === null)
        verify(Registry.find("clock", "lockscreen") !== null)
        verify(Registry.find("clock", "aod") !== null)
    }

    function test_lockscreen_sanitize_effective_and_write() {
        compare(Layouts.sanitize("", "lockscreen"), { monitors: {} })
        compare(Layouts.effective("", "DP-1", null, "lockscreen", true), { widgets: [] })

        // Unsupported desktop-only widgets ("toggles") are dropped on sanitize
        var raw = JSON.stringify({
            shared: [
                { id: "clock", x: 0.5, y: 0.25, size: "lg", style: "compact" },
                { id: "toggles", x: 0.1, y: 0.1 },
                { id: "image", x: 0.8, y: 0.7, size: "sm", style: "frame" }
            ],
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "notes", x: 0.2, y: 0.4 },
                        { id: "toggles", x: 0.5, y: 0.5 }
                    ]
                }
            }
        })

        var doc = Layouts.sanitize(raw, "lockscreen")
        compare(doc.shared.length, 2)
        compare(doc.shared[0].id, "clock")
        compare(doc.shared[1].id, "image")
        compare(doc.monitors["DP-1"].widgets.length, 1)
        compare(doc.monitors["DP-1"].widgets[0].id, "notes")

        // Synced vs per-monitor effective
        compare(Layouts.effective(raw, "DP-1", null, "lockscreen", true).widgets.map(function (w) { return w.id }), ["clock", "image"])
        compare(Layouts.effective(raw, "DP-1", null, "lockscreen", false).widgets.map(function (w) { return w.id }), ["notes"])
        compare(Layouts.desktopCount(raw, true, "lockscreen"), 2)
        compare(Layouts.desktopCount(raw, false, "lockscreen"), 1)

        // Write shared and per-monitor
        var added = Layouts.desktopAdd([], "weather", 0.3, 0.4, "lockscreen")
        compare(added.length, 1)
        added = Layouts.desktopAdd(added, "toggles", 0.5, 0.5, "lockscreen")
        compare(added.length, 1)

        var text = Layouts.write("", "DP-1", { widgets: added }, "lockscreen", true)
        compare(Layouts.effective(text, "HDMI-A-1", null, "lockscreen", true).widgets.length, 1)
        compare(Layouts.effective(text, "HDMI-A-1", null, "lockscreen", true).widgets[0].id, "weather")

        var perMon = Layouts.desktopAdd([], "notes", 0.2, 0.8, "lockscreen")
        text = Layouts.write(text, "DP-1", { widgets: perMon }, "lockscreen", false)
        compare(Layouts.effective(text, "DP-1", null, "lockscreen", false).widgets[0].id, "notes")
        compare(Layouts.effective(text, "HDMI-A-1", null, "lockscreen", false).widgets, [])
    }

    function test_aod_drops_unsupported_widgets_and_supports_crud() {
        var widgets = Layouts.desktopAdd([], "clock", 0.5, 0.3, "aod")
        widgets = Layouts.desktopAdd(widgets, "media", 0.5, 0.6, "aod")
        widgets = Layouts.desktopAdd(widgets, "image", 0.2, 0.2, "aod")
        widgets = Layouts.desktopAdd(widgets, "notes", 0.8, 0.2, "aod")
        widgets = Layouts.desktopAdd(widgets, "toggles", 0.1, 0.1, "aod")
        compare(widgets.map(function (w) { return w.id }), ["clock", "media"])

        widgets = Layouts.desktopMove(widgets, "media", 0.4, 0.7)
        compare(widgets[1].x, 0.4)
        compare(widgets[1].y, 0.7)

        widgets = Layouts.desktopConfigure(widgets, "clock", { size: "lg", style: "minimal", showDate: false }, "aod")
        compare(widgets[0].size, "lg")
        compare(widgets[0].style, "minimal")
        compare(widgets[0].showDate, false)

        // Sanitizing raw AOD JSON drops image and notes
        var raw = JSON.stringify({
            shared: [
                { id: "clock", x: 0.5, y: 0.4 },
                { id: "image", x: 0.2, y: 0.2 },
                { id: "notes", x: 0.3, y: 0.3 },
                { id: "weather", x: 0.6, y: 0.6 }
            ],
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "notes", x: 0.1, y: 0.1 },
                        { id: "timer", x: 0.2, y: 0.3 }
                    ]
                }
            }
        })
        var doc = Layouts.sanitize(raw, "aod")
        compare(doc.shared.map(function (w) { return w.id }), ["clock", "weather"])
        compare(doc.monitors["DP-1"].widgets.map(function (w) { return w.id }), ["timer"])

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "aod", true)
        compare(Layouts.desktopCount(text, true, "aod"), 2)
        compare(Layouts.effective(text, "HDMI-A-1", null, "aod", true).widgets.length, 2)

        widgets = Layouts.desktopRemove(widgets, "media")
        compare(widgets.map(function (w) { return w.id }), ["clock"])
    }

    function test_copy_desktop_to_lockscreen() {
        var desktopDoc = JSON.stringify({
            shared: [
                { id: "clock", x: 0.25, y: 0.25, size: "lg", style: "minimal", font: "Inter", weight: "bold", italic: true },
                { id: "toggles", x: 0.5, y: 0.5, size: "md" },
                { id: "notes", x: 0.75, y: 0.6, size: "sm", style: "card" },
                { id: "image", x: 0.1, y: 0.8, size: "md", style: "frame" }
            ],
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "toggles", x: 0.2, y: 0.2 },
                        { id: "weather", x: 0.4, y: 0.5, size: "lg", style: "compact" }
                    ]
                }
            }
        })

        var synced = Layouts.copyDesktopToLockscreen(desktopDoc, "DP-1", true)
        compare(synced.map(function (w) { return w.id }), ["clock", "notes", "image"])
        compare(synced[0].x, 0.25)
        compare(synced[0].y, 0.25)
        compare(synced[0].size, "lg")
        compare(synced[0].style, "minimal")
        compare(synced[0].font, "Inter")
        compare(synced[0].weight, "bold")
        compare(synced[0].italic, true)

        var perMonitor = Layouts.copyDesktopToLockscreen(desktopDoc, "DP-1", false)
        compare(perMonitor.map(function (w) { return w.id }), ["weather"])
        compare(perMonitor[0].size, "lg")
        compare(perMonitor[0].style, "card")
    }

    function test_presets_sections_include_lockscreen_and_aod() {
        verify(Presets.SECTION_NAMES.indexOf("lockscreen") >= 0)
        verify(Presets.SECTION_NAMES.indexOf("aod") >= 0)
        compare(Presets.SECTIONS.lockscreen.lockscreenLayout, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenSyncDesktop, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenSyncMonitors, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenSyncWallpaper, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenVideoPause, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenBlur, "number")
        compare(Presets.SECTIONS.lockscreen.lockscreenDim, "number")
        compare(Presets.SECTIONS.lockscreen.lockscreenPrivacy, "boolean")
        compare(Presets.SECTIONS.aod.aodEnabled, "boolean")
        compare(Presets.SECTIONS.aod.aodLayout, "string")
        compare(Presets.SECTIONS.aod.aodSyncMonitors, "boolean")
        compare(Presets.SECTIONS.aod.aodBrightness, "number")
        compare(Presets.SECTIONS.aod.aodPrivacy, "boolean")

        var captured = Presets.capture({
            lockscreenLayout: "{\"shared\":[]}",
            lockscreenSyncDesktop: "true",
            lockscreenBlur: "8",
            lockscreenDim: "0.45",
            aodEnabled: "true",
            aodBrightness: "0.60"
        }, ["lockscreen", "aod"])
        compare(captured.lockscreenLayout, "{\"shared\":[]}")
        compare(captured.lockscreenSyncDesktop, true)
        compare(captured.lockscreenBlur, 8)
        compare(captured.lockscreenDim, 0.45)
        compare(captured.aodEnabled, true)
        compare(captured.aodBrightness, 0.6)
    }
}
