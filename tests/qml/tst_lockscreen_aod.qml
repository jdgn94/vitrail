import QtQuick
import QtTest
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/lock/lock.js" as Lock
import "../../kit/presets.js" as Presets

// Placed-widget layouts for lockscreen and Always-On Display (AOD) surfaces,
// surface registry membership, desktop-to-lockscreen copy, and preset sections.
TestCase {
    name: "LockscreenAod"

    function test_registry_on_lockscreen_and_aod() {
        var lockIds = Registry.on("lockscreen").map(function (w) { return w.id }).sort()
        compare(lockIds, [
            "calendar", "charging", "clock", "countdown", "devices", "glance", "greeting", "image", "liveActivity", "lockNotifications", "lockStatus", "media", "notes", "ownerInfo", "pomodoro", "resources", "timer", "unlock", "weather", "worldclock"
        ])

        var aodIds = Registry.on("aod").map(function (w) { return w.id }).sort()
        compare(aodIds, [
            "calendar", "charging", "clock", "countdown", "devices", "glance", "liveActivity", "lockNotifications", "lockStatus", "media", "ownerInfo", "pomodoro", "resources", "timer", "weather", "worldclock"
        ])
        verify(Registry.find("unlock", "desktop") === null)
        verify(Registry.find("unlock", "aod") === null)
        verify(Registry.find("unlock", "lockscreen") !== null)
        compare(Registry.find("unlock", "lockscreen").locked, true)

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
        compare(Presets.SECTIONS.lockscreen.lockscreenSyncDesktop, undefined)
        compare(Presets.SECTIONS.lockscreen.lockscreenSyncMonitors, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenSyncWallpaper, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenVideoPause, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenBlur, "number")
        compare(Presets.SECTIONS.lockscreen.lockscreenDim, "number")
        compare(Presets.SECTIONS.lockscreen.lockscreenPrivacy, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenFieldStyle, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenFieldMask, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenCardStyle, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenCardOpacity, "number")
        compare(Presets.SECTIONS.lockscreen.lockscreenFieldPlaceholder, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenShowUser, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenAvatarPath, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenAvatarShape, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenAvatarSize, "string")
        compare(Presets.SECTIONS.lockscreen.lockscreenAvatarLayout, "string")
        compare(Presets.SECTIONS.aod.aodEnabled, "boolean")
        compare(Presets.SECTIONS.aod.aodLayout, "string")
        compare(Presets.SECTIONS.aod.aodSyncMonitors, "boolean")
        compare(Presets.SECTIONS.aod.aodBrightness, "number")
        compare(Presets.SECTIONS.aod.aodPrivacy, "boolean")

        var captured = Presets.capture({
            lockscreenLayout: "{\"shared\":[]}",
            lockscreenBlur: "8",
            lockscreenDim: "0.45",
            lockscreenFieldStyle: "pill",
            lockscreenFieldMask: "dots",
            lockscreenCardStyle: "spotlight",
            lockscreenCardOpacity: "0.75",
            lockscreenFieldPlaceholder: "PIN",
            lockscreenShowUser: "false",
            lockscreenAvatarPath: "/tmp/me.png",
            lockscreenAvatarShape: "cookie",
            lockscreenAvatarSize: "lg",
            lockscreenAvatarLayout: "left",
            aodEnabled: "true",
            aodBrightness: "0.60"
        }, ["lockscreen", "aod"])
        compare(captured.lockscreenLayout, "{\"shared\":[]}")
        compare(captured.lockscreenBlur, 8)
        compare(captured.lockscreenDim, 0.45)
        compare(captured.lockscreenFieldStyle, "pill")
        compare(captured.lockscreenFieldMask, "dots")
        compare(captured.lockscreenCardStyle, "spotlight")
        compare(captured.lockscreenCardOpacity, 0.75)
        compare(captured.lockscreenFieldPlaceholder, "PIN")
        compare(captured.lockscreenShowUser, false)
        compare(captured.lockscreenAvatarPath, "/tmp/me.png")
        compare(captured.lockscreenAvatarShape, "cookie")
        compare(captured.lockscreenAvatarSize, "lg")
        compare(captured.lockscreenAvatarLayout, "left")
        compare(captured.aodEnabled, true)
        compare(captured.aodBrightness, 0.6)
    }

    function test_unlock_avatar_and_card_style_helpers() {
        compare(Lock.CARD_STYLES, ["glass", "compact", "transparent", "spotlight", "bento", "bordered"])
        compare(Lock.AVATAR_SHAPES, ["circle", "rounded", "cookie", "clover", "hexagon"])
        compare(Lock.AVATAR_SIZES, ["sm", "md", "lg"])
        compare(Lock.AVATAR_LAYOUTS, ["top", "left", "right"])

        compare(Lock.normalizeCardStyle("spotlight"), "spotlight")
        compare(Lock.normalizeCardStyle("bento"), "bento")
        compare(Lock.normalizeCardStyle("bordered"), "bordered")
        compare(Lock.normalizeCardStyle("bogus"), "glass")

        compare(Lock.normalizeAvatarShape("hexagon"), "hexagon")
        compare(Lock.normalizeAvatarShape("nope"), "circle")
        compare(Lock.avatarShapeKey("circle"), "circle")
        compare(Lock.avatarShapeKey("rounded"), "")
        compare(Lock.avatarShapeKey("cookie"), "cookie9")
        compare(Lock.avatarShapeKey("clover"), "clover4")
        compare(Lock.avatarShapeKey("hexagon"), "gem")

        compare(Lock.normalizeAvatarSize("sm"), "sm")
        compare(Lock.normalizeAvatarSize("lg"), "lg")
        compare(Lock.normalizeAvatarSize("xl"), "md")
        compare(Lock.avatarPixelSize("sm"), 48)
        compare(Lock.avatarPixelSize("md"), 68)
        compare(Lock.avatarPixelSize("lg"), 92)

        compare(Lock.normalizeAvatarLayout("left"), "left")
        compare(Lock.normalizeAvatarLayout("right"), "right")
        compare(Lock.normalizeAvatarLayout("bottom"), "top")

        compare(Lock.avatarUrl("", ""), "")
        compare(Lock.avatarUrl("", "/home/u/.face"), "file:///home/u/.face")
        compare(Lock.avatarUrl("/tmp/my pic.png", "/home/u/.face"), "file:///tmp/my%20pic.png")
        compare(Lock.avatarUrl("file:///tmp/a.png", ""), "file:///tmp/a.png")

        var spot = Lock.cardMetrics("spotlight")
        compare(spot.borderWidth > 0, true)
        var bento = Lock.cardMetrics("bento")
        compare(bento.bento, true)
        var transp = Lock.cardMetrics("transparent")
        compare(transp.fillScale, 0)
        var bord = Lock.cardMetrics("bordered")
        compare(bord.borderWidth, 2)
    }

    function test_merge_transition_widgets_and_resolve_without_mirror() {
        var lockOnly = { id: "greeting", x: 0.2, y: 0.1 }
        var sharedLock = { id: "clock", x: 0.1, y: 0.2 }
        var sharedAod = { id: "clock", x: 0.4, y: 0.5 }
        var aodOnly = { id: "ownerInfo", x: 0.5, y: 0.85 }

        var merged = Lock.mergeTransitionWidgets([lockOnly, sharedLock], [sharedAod, aodOnly])
        compare(merged.length, 3)
        compare(merged[0].id, "greeting")
        compare(merged[0].lock.x, 0.2)
        compare(merged[0].aod, null)
        compare(merged[1].id, "clock")
        compare(merged[1].lock.x, 0.1)
        compare(merged[1].aod.x, 0.4)
        compare(merged[2].id, "ownerInfo")
        compare(merged[2].lock, null)
        compare(merged[2].aod.y, 0.85)

        var lockDoc = JSON.stringify({ shared: [{ id: "clock", x: 0.1, y: 0.2 }] })
        var resolved = Lock.resolveWidgets("lockscreen", lockDoc, "DP-1", true)
        compare(resolved.length, 2)
        compare(resolved[0].id, "clock")
        // Forced deletion safeguard: unlock always reappears on lockscreen
        compare(resolved[1].id, "unlock")

        // desktopRemove refuses to delete unlock on lockscreen
        var kept = Layouts.desktopRemove(resolved, "unlock", "lockscreen")
        compare(kept.filter(function (w) { return w.id === "unlock" }).length, 1)

        // AOD NEVER includes unlock even if forced into aodLayout
        var badAod = JSON.stringify({ shared: [{ id: "clock", x: 0.1, y: 0.2 }, { id: "unlock", x: 0.4, y: 0.4 }] })
        var resolvedAod = Lock.resolveWidgets("aod", badAod, "DP-1", true)
        compare(resolvedAod.filter(function (w) { return w.id === "unlock" }).length, 0)
        // mergeTransitionWidgets excludes unlock so AOD never renders it
        var mergedWithUnlock = Lock.mergeTransitionWidgets(resolved, [{ id: "unlock", x: 0.4, y: 0.4 }])
        compare(mergedWithUnlock.filter(function (w) { return w.id === "unlock" }).length, 0)
    }
}
