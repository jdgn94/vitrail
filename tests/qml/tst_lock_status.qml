import QtQuick
import QtTest
import "../../kit"
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/widgets"

// Unit tests for Lockscreen/AOD exclusive widget L3 (lockStatus): registry
// exclusivity, layout persistence/isolation, chip filtering, privacy alerts,
// sample preview, and monochrome AOD rendering.
TestCase {
    id: testCase

    name: "LockStatus"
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
        "panel.widget.lockStatus": "Lock status",
        "lockStatus.caps": "Caps Lock",
        "lockStatus.wifi": "Wi-Fi",
        "lockStatus.ethernet": "Ethernet",
        "lockStatus.offline": "Offline",
        "lockStatus.vpn": "VPN",
        "lockStatus.mic": "Mic",
        "lockStatus.camera": "Camera",
        "lockStatus.screen": "Screen",
        "lockStatus.sampleMode": "Focus"
    })

    Component {
        id: lockStatusComponent

        DesktopLockStatus {}
    }

    function test_registry_exclusivity_and_defaults() {
        compare(Registry.find("lockStatus", "desktop"), null)
        var lockEntry = Registry.find("lockStatus", "lockscreen")
        var aodEntry = Registry.find("lockStatus", "aod")
        verify(lockEntry !== null)
        verify(aodEntry !== null)
        compare(lockEntry.styles, ["pills", "compact", "minimal"])
        compare(lockEntry.interactive, false)
        compare(Registry.widthOf("lockStatus", "md"), 360)
    }

    function test_layout_persistence_and_isolation() {
        var widgets = Layouts.desktopAdd([], "lockStatus", 0.5, 0.14, "lockscreen")
        widgets = Layouts.desktopConfigure(widgets, "lockStatus", {
            style: "compact",
            bgOpacity: 0.7,
            statusItems: ["caps", "layout", "vpn", "bogus"],
            showInactive: true
        }, "lockscreen")
        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var placed = Layouts.sanitize(rawDoc, "lockscreen").monitors["DP-1"].widgets[0]
        compare(placed.id, "lockStatus")
        compare(placed.style, "compact")
        fuzzyCompare(placed.bgOpacity, 0.7, 0.001)
        compare(placed.statusItems, ["caps", "layout", "vpn"])
        compare(placed.showInactive, true)
        compare(placed.analogBg, undefined)
        compare(placed.onlyWhenCharging, undefined)
        compare(placed.ownerText, undefined)
    }

    function test_chips_alerts_filtering_and_monochrome() {
        var w = createTemporaryObject(lockStatusComponent, testCase, {
            capsLock: true,
            keyboardLayout: "es",
            networkKind: "ethernet",
            vpnOn: true,
            activeModeName: "Work",
            privacySnapshot: ({ uses: [{ kind: "microphone" }, { kind: "camera" }] }),
            strings: testCase.testStrings,
            size: "md",
            variant: "pills",
            bgOpacity: 0.9,
            statusItems: ["caps", "layout", "network", "vpn", "mode", "privacy"],
            showInactive: false,
            monochrome: false,
            previewSample: false
        })
        verify(w !== null)
        waitForRendering(w)
        verify(w.visible)
        var keys = w.chips.map(function (c) { return c.key })
        compare(keys, ["caps", "layout", "network", "vpn", "mode", "privacy-microphone", "privacy-camera"])
        compare(w.chips[1].label, "ES")
        compare(w.chips[2].label, "Ethernet")
        compare(w.chips[4].label, "Work")

        // Filtering out caps & privacy removes them immediately
        w.statusItems = ["layout", "network"]
        waitForRendering(w)
        compare(w.chips.map(function (c) { return c.key }), ["layout", "network"])

        // Minimal & compact styles expose expected container states
        w.variant = "compact"
        waitForRendering(w)
        var bg = findChild(w, "desktopLockStatusBg")
        verify(bg !== null && bg.visible)

        w.variant = "minimal"
        waitForRendering(w)
        verify(!bg.visible)

        // Monochrome AOD renders pure white foreground and black surface
        w.monochrome = true
        waitForRendering(w)
        compare(String(w.bgColor), "#000000")
        compare(String(w.fgColor), "#ffffff")

        // Sample preview shows representative chips when nothing sensitive is active
        w.capsLock = false
        w.vpnOn = false
        w.activeModeName = ""
        w.privacySnapshot = ({ uses: [] })
        w.statusItems = ["caps", "layout", "network", "vpn", "mode", "privacy"]
        w.previewSample = true
        waitForRendering(w)
        var sampleKeys = w.chips.map(function (c) { return c.key })
        verify(sampleKeys.indexOf("vpn") >= 0)
        verify(sampleKeys.indexOf("mode") >= 0)
    }
}
