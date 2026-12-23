import QtQuick
import QtTest
import "../../kit"
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/widgets"

// Unit tests for Lockscreen/AOD exclusive widget L5 (liveActivity): registry
// exclusivity, layout persistence/isolation, contextual auto-hide, multi-source
// priority (recording > pomodoro > timer > downloads), toggles, styles, sample
// preview, and monochrome AOD rendering.
TestCase {
    id: testCase

    name: "LiveActivity"
    width: 520
    height: 260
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
        "panel.widget.liveActivity": "Live activity",
        "liveActivity.recording": "Recording",
        "liveActivity.pomodoro": "Pomodoro",
        "liveActivity.timer": "Timer",
        "liveActivity.downloads": "Downloads"
    })

    Component {
        id: liveActivityComponent

        DesktopLiveActivity {}
    }

    function test_registry_exclusivity_and_defaults() {
        compare(Registry.find("liveActivity", "desktop"), null)
        var lockEntry = Registry.find("liveActivity", "lockscreen")
        var aodEntry = Registry.find("liveActivity", "aod")
        verify(lockEntry !== null)
        verify(aodEntry !== null)
        compare(lockEntry.styles, ["pill", "card", "minimal"])
        compare(lockEntry.interactive, false)
        compare(Registry.widthOf("liveActivity", "md"), 340)
    }

    function test_layout_persistence_and_isolation() {
        var widgets = Layouts.desktopAdd([], "liveActivity", 0.5, 0.28, "lockscreen")
        widgets = Layouts.desktopConfigure(widgets, "liveActivity", {
            style: "card",
            bgOpacity: 0.72,
            showRecording: true,
            showTimers: false,
            showDownloads: true
        }, "lockscreen")
        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var placed = Layouts.sanitize(rawDoc, "lockscreen").monitors["DP-1"].widgets[0]
        compare(placed.id, "liveActivity")
        compare(placed.style, "card")
        fuzzyCompare(placed.bgOpacity, 0.72, 0.001)
        compare(placed.showRecording, true)
        compare(placed.showTimers, false)
        compare(placed.showDownloads, true)
        compare(placed.analogBg, undefined)
        compare(placed.showEvent, undefined)
        compare(placed.statusItems, undefined)
    }

    function test_contextual_visibility_priority_toggles_and_monochrome() {
        var nowMs = 1700000100000
        var w = createTemporaryObject(liveActivityComponent, testCase, {
            now: new Date(nowMs),
            recording: false,
            recordStarted: 0,
            timerEngine: ({
                now: nowMs,
                pomodoro: { running: false, end: 0, duration: 1500, phase: "work" },
                timer: { running: false, end: 0, duration: 600 }
            }),
            downloadsSnapshot: ({ active: [], recent: [] }),
            strings: testCase.testStrings,
            size: "md",
            variant: "pill",
            bgOpacity: 0.9,
            showRecording: true,
            showTimers: true,
            showDownloads: true,
            monochrome: false,
            previewSample: false
        })
        verify(w !== null)
        waitForRendering(w)
        // Idle -> hidden
        compare(w.activities.length, 0)
        compare(w.visible, false)

        // All 3 active -> recording leads priority, +2 overflow badge on pill
        w.recording = true
        w.recordStarted = Math.floor(nowMs / 1000) - 75
        w.timerEngine = ({
            now: nowMs,
            pomodoro: { running: true, end: nowMs + 600000, duration: 1500, phase: "work" },
            timer: { running: false, end: 0, duration: 600 }
        })
        w.downloadsSnapshot = ({
            active: [{ state: "active", direction: "down", size: 500, total: 1000, speed: 2048 }],
            recent: []
        })
        waitForRendering(w)
        compare(w.visible, true)
        compare(w.activities.length, 3)
        compare(w.activities[0].key, "recording")
        compare(w.activities[0].value, "01:15")
        compare(w.activities[1].key, "pomodoro")
        compare(w.activities[2].key, "downloads")

        var badge = findChild(w, "desktopLiveActivityMoreBadge")
        verify(badge !== null && badge.visible)

        // Toggle recording off -> pomodoro takes over
        w.showRecording = false
        waitForRendering(w)
        compare(w.activities[0].key, "pomodoro")

        // Card & minimal styles
        w.variant = "card"
        waitForRendering(w)
        var bg = findChild(w, "desktopLiveActivityBg")
        verify(bg !== null && bg.visible)

        w.variant = "minimal"
        waitForRendering(w)
        verify(!bg.visible)

        // Monochrome AOD renders pure white foreground and black surface
        w.monochrome = true
        waitForRendering(w)
        compare(String(w.bgColor), "#000000")
        compare(String(w.fgColor), "#ffffff")

        // Sample preview shows representative activity when idle
        w.recording = false
        w.timerEngine = null
        w.downloadsSnapshot = ({})
        w.previewSample = true
        waitForRendering(w)
        compare(w.visible, true)
        compare(w.usingSample, true)
        compare(w.activities.length, 1)
    }
}
