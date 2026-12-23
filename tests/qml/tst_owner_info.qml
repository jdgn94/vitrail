import QtQuick
import QtTest
import "../../kit"
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/lock/lock.js" as Lock
import "../../bar/widgets"

// Unit tests for Lockscreen/AOD exclusive widget L1 (ownerInfo): registry
// surface scoping, layout overrides, privacy visibility, 3 M3E styles, AOD
// monochrome mode, and Studio sample preview.
TestCase {
    id: testCase

    name: "DesktopOwnerInfo"
    when: windowShown
    visible: true
    width: 600
    height: 400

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
            secondary: palette.secondary,
            error: palette.error,
            outline: palette.outline,
            accentForeground: palette.accentForeground
        }, true, "glass", ({}))
    }

    readonly property var testStrings: ({
        "panel.widget.ownerInfo": "Owner message",
        "ownerInfo.title": "If found",
        "ownerInfo.sample": "If found, please contact owner@example.com"
    })

    Component {
        id: ownerInfoComponent

        DesktopOwnerInfo {
            strings: testCase.testStrings
        }
    }

    function test_registry_surfaces_and_layout_overrides() {
        compare(Registry.find("ownerInfo", "desktop"), null)
        var lockEntry = Registry.find("ownerInfo", "lockscreen")
        var aodEntry = Registry.find("ownerInfo", "aod")
        verify(lockEntry !== null)
        verify(aodEntry !== null)
        compare(lockEntry.interactive, false)
        compare(lockEntry.styles, ["pill", "plain", "card"])
        compare(Registry.widthOf("ownerInfo", "md"), 320)

        var longMsg = ""
        for (var i = 0; i < 200; i++)
            longMsg += "a"

        var widgets = Layouts.desktopAdd([], "ownerInfo", 0.5, 0.85, "lockscreen")
        widgets = Layouts.desktopConfigure(widgets, "ownerInfo", {
            style: "card",
            bgOpacity: 0.55,
            ownerText: "  Call +1-555-0100  ",
            ownerIcon: "shield_lock"
        }, "lockscreen")
        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var sanitized = Layouts.sanitize(rawDoc, "lockscreen")
        var placed = sanitized.monitors["DP-1"].widgets[0]
        compare(placed.id, "ownerInfo")
        compare(placed.style, "card")
        fuzzyCompare(placed.bgOpacity, 0.55, 0.001)
        compare(placed.ownerText, "Call +1-555-0100")
        compare(placed.ownerIcon, "shield_lock")
        // Zero leaked override keys from other widgets
        compare(placed.analogBg, undefined)
        compare(placed.sliderStyle, undefined)
        compare(placed.columns, undefined)

        // Length cap (140) and invalid icon cleared
        var capped = Layouts.desktopConfigure(widgets, "ownerInfo", {
            ownerText: longMsg,
            ownerIcon: "bogus"
        }, "lockscreen")
        var placed2 = Layouts.sanitize(JSON.stringify({ monitors: { "DP-1": { widgets: capped } } }), "lockscreen").monitors["DP-1"].widgets[0]
        compare(placed2.ownerText.length, 140)
        compare(placed2.ownerIcon, "")

        // Owner message must stay visible even when lockscreen privacy is active
        var filtered = Lock.filterPrivacyWidgets([placed], true)
        compare(filtered.length, 1)
        compare(filtered[0].masked, false)
    }

    function test_styles_monochrome_and_sample_preview() {
        var w = createTemporaryObject(ownerInfoComponent, testCase, {
            ownerText: "If found, email juan@example.com",
            ownerIcon: "person",
            variant: "pill",
            bgOpacity: 0.8
        })
        verify(w !== null)
        wait(20)

        var bg = findChild(w, "desktopOwnerInfoBg")
        var header = findChild(w, "desktopOwnerInfoHeader")
        var msg = findChild(w, "desktopOwnerInfoText")
        verify(bg !== null && bg.visible)
        verify(header !== null && !header.visible)
        verify(msg !== null && msg.visible)
        compare(msg.text, "If found, email juan@example.com")
        fuzzyCompare(bg.opacity, 0.8, 0.01)
        verify(w.implicitWidth > 100 && w.implicitHeight > 24)

        // Card style shows header
        w.variant = "card"
        wait(20)
        verify(bg.visible)
        verify(header.visible)

        // Plain style hides background and header
        w.variant = "plain"
        wait(20)
        verify(!bg.visible)
        verify(!header.visible)

        // Empty message: hidden without previewSample, shows sample with previewSample
        w.ownerText = ""
        w.previewSample = false
        wait(20)
        compare(w.shown, false)

        w.previewSample = true
        wait(20)
        compare(w.shown, true)
        compare(msg.text, testCase.testStrings["ownerInfo.sample"])

        // AOD monochrome mode uses pure white text and pure black surface
        w.variant = "pill"
        w.monochrome = true
        wait(20)
        compare(String(msg.color), "#ffffff")
        compare(String(bg.color), "#000000")
    }
}
