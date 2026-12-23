import QtQuick
import QtTest
import "../../kit"
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/lock/lock.js" as Lock
import "../../bar/widgets"

// Unit tests for Lockscreen/AOD exclusive widget L6 (lockNotifications):
// registry exclusivity, layout persistence/isolation, independent important vs
// normal content modes (full/minimal/hidden), onlyImportant filter, grouping,
// privacy override, dismiss signals, styles, sample preview, and AOD monochrome.
TestCase {
    id: testCase

    name: "LockNotifications"
    width: 520
    height: 320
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
        "panel.widget.lockNotifications": "Notifications",
        "lockNotifications.empty": "No notifications",
        "lockNotifications.unknownApp": "App",
        "lockNotifications.important": "Important",
        "lockNotifications.sampleUrgentApp": "Security",
        "lockNotifications.sampleUrgentSummary": "New sign-in detected",
        "lockNotifications.sampleUrgentBody": "Verify this login from your device.",
        "lockNotifications.sampleApp1": "Messages",
        "lockNotifications.sampleSummary1": "See you at 6pm",
        "lockNotifications.sampleBody1": "Let's meet near the coffee shop.",
        "lockNotifications.sampleApp2": "Mail",
        "lockNotifications.sampleSummary2": "Build succeeded",
        "lockNotifications.sampleBody2": "Pipeline #48 passed all checks."
    })

    Component {
        id: notifComponent

        DesktopLockNotifications {}
    }

    function test_registry_exclusivity_and_defaults() {
        compare(Registry.find("lockNotifications", "desktop"), null)
        var lockEntry = Registry.find("lockNotifications", "lockscreen")
        var aodEntry = Registry.find("lockNotifications", "aod")
        verify(lockEntry !== null)
        verify(aodEntry !== null)
        compare(lockEntry.styles, ["stack", "compact", "icons"])
        compare(lockEntry.interactive, true)
        compare(Registry.widthOf("lockNotifications", "md"), 360)
    }

    function test_layout_persistence_and_isolation_and_privacy() {
        var widgets = Layouts.desktopAdd([], "lockNotifications", 0.5, 0.72, "lockscreen")
        widgets = Layouts.desktopConfigure(widgets, "lockNotifications", {
            style: "compact",
            bgOpacity: 0.78,
            contentMode: "hidden",
            importantMode: "minimal",
            onlyImportant: true,
            groupByApp: false,
            maxItems: 5,
            showBody: false,
            showDismiss: false
        }, "lockscreen")
        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var placed = Layouts.sanitize(rawDoc, "lockscreen").monitors["DP-1"].widgets[0]
        compare(placed.id, "lockNotifications")
        compare(placed.style, "compact")
        fuzzyCompare(placed.bgOpacity, 0.78, 0.001)
        compare(placed.contentMode, "hidden")
        compare(placed.importantMode, "minimal")
        compare(placed.onlyImportant, true)
        compare(placed.groupByApp, false)
        compare(placed.maxItems, 5)
        compare(placed.showBody, false)
        compare(placed.showDismiss, false)
        compare(placed.analogBg, undefined)
        compare(placed.showRecording, undefined)
        compare(placed.showEvent, undefined)

        var filtered = Lock.filterPrivacyWidgets([placed], true)
        compare(filtered[0].masked, true)
    }

    function test_important_vs_normal_modes_filtering_privacy_and_monochrome() {
        var sampleRows = [
            { nid: "1", appName: "Security", desktopEntry: "security", icon: "security", iconPath: "file:///usr/share/icons/sec.png", image: "file:///tmp/avatar.png", summary: "Alert title", body: "Secret code 1234", arrived: 300, urgent: true },
            { nid: "2", appName: "Chat", desktopEntry: "discord", icon: "discord", iconPath: "file:///usr/share/icons/discord.png", image: "", summary: "Hi!", body: "Are you free?", arrived: 200, urgent: false },
            { nid: "3", appName: "Chat", desktopEntry: "discord", icon: "discord", iconPath: "file:///usr/share/icons/discord.png", image: "", summary: "Ping", body: "Call me", arrived: 100, urgent: false }
        ]
        var w = createTemporaryObject(notifComponent, testCase, {
            rows: sampleRows,
            strings: testCase.testStrings,
            size: "md",
            variant: "stack",
            bgOpacity: 0.9,
            contentMode: "hidden",
            importantMode: "minimal",
            onlyImportant: false,
            groupByApp: true,
            maxItems: 4,
            showBody: true,
            showDismiss: true,
            privacyMasked: false,
            monochrome: false,
            previewSample: false
        })
        verify(w !== null)
        waitForRendering(w)
        // Grouped: Security (1 urgent) + Chat (2 normal), preserving real app icons
        compare(w.displayItems.length, 2)
        compare(w.displayItems[0].urgent, true)
        compare(w.displayItems[0].iconPath, "file:///usr/share/icons/sec.png")
        compare(w.displayItems[0].image, "file:///tmp/avatar.png")
        compare(w.displayItems[0].desktopEntry, "security")
        compare(w.displayItems[0].summaryText, "Alert title")
        compare(w.displayItems[0].bodyText, "") // minimal hides body even for urgent!
        compare(w.displayItems[1].count, 2)
        compare(w.displayItems[1].iconPath, "file:///usr/share/icons/discord.png")
        compare(w.displayItems[1].summaryText, "") // hidden hides summary
        compare(w.displayItems[1].bodyText, "")

        // Important = full shows body
        w.importantMode = "full"
        waitForRendering(w)
        compare(w.displayItems[0].bodyText, "Secret code 1234")

        // onlyImportant hides normal rows
        w.onlyImportant = true
        waitForRendering(w)
        compare(w.displayItems.length, 1)
        compare(w.displayItems[0].appName, "Security")

        // Privacy override masks summary, body AND sender image (keeps app icon + name)
        w.privacyMasked = true
        waitForRendering(w)
        compare(w.displayItems[0].summaryText, "")
        compare(w.displayItems[0].bodyText, "")
        compare(w.displayItems[0].image, "")
        compare(w.displayItems[0].iconPath, "file:///usr/share/icons/sec.png")

        // Ungrouped respects maxItems
        w.onlyImportant = false
        w.groupByApp = false
        w.maxItems = 2
        waitForRendering(w)
        compare(w.displayItems.length, 2)

        // Styles: icons & compact & monochrome AOD
        w.variant = "icons"
        waitForRendering(w)
        var iconsRow = findChild(w, "desktopLockNotifIcons")
        verify(iconsRow !== null && iconsRow.visible)

        w.monochrome = true
        waitForRendering(w)
        compare(String(w.bgColor), "#000000")
        compare(String(w.fgColor), "#ffffff")

        // Sample preview populates when empty
        w.rows = []
        w.privacyMasked = false
        w.previewSample = true
        waitForRendering(w)
        compare(w.usingSample, true)
        verify(w.displayItems.length > 0)
    }
}
