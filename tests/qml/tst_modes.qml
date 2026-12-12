import QtQuick
import QtTest
import "../../kit/modes.js" as Modes
import "../../kit/presets.js" as Presets

// System modes engine: pure JS evaluation, schedule windows, app/game
// matching, CRUD persistence, and enter/exit preference snapshots.
TestCase {
    name: "Modes"

    function test_defaults_provide_five_editable_modes() {
        var list = Modes.defaults()
        compare(list.length, 5)

        var ids = list.map(function (m) { return m.id })
        compare(ids, ["gaming", "work", "music", "night", "cinema"])

        for (var i = 0; i < list.length; i++) {
            var mode = list[i]
            verify(typeof mode.icon === "string" && mode.icon.length > 0)
            verify(Modes.ICONS.indexOf(mode.icon) >= 0)
            verify(typeof mode.triggers === "object" && mode.triggers !== null)
            verify(typeof mode.rules === "object" && mode.rules !== null)
            verify(typeof mode.actions === "object" && mode.actions !== null)
            verify(typeof mode.automation === "object" && mode.automation !== null)
            verify(typeof mode.nameKey === "string" && mode.nameKey.length > 0)
        }
    }

    function test_decode_empty_string_uses_defaults_while_empty_array_stays_empty() {
        var fromEmpty = Modes.decode("")
        compare(fromEmpty.length, 5)
        compare(fromEmpty[0].id, "gaming")

        var fromWhitespace = Modes.decode("   ")
        compare(fromWhitespace.length, 5)

        var fromEmptyArray = Modes.decode("[]")
        compare(fromEmptyArray.length, 0)
    }

    function test_crud_add_update_remove() {
        var list = Modes.defaults()
        var added = Modes.add(list, {
            id: "focus",
            name: "Deep Focus",
            icon: "bolt",
            priority: 65,
            triggers: {
                apps: ["obsidian", "code"],
                appMatch: "open"
            },
            actions: {
                dnd: true
            }
        })
        compare(added.length, 6)
        compare(added[5].id, "focus")
        compare(added[5].name, "Deep Focus")
        compare(Modes.displayName(added[5], function (k) { return "T:" + k }), "Deep Focus")
        compare(Modes.displayName(added[0], function (k) { return "T:" + k }), "T:" + added[0].nameKey)

        var updated = Modes.update(added, "focus", {
            name: "Ultra Focus",
            actions: { dnd: false, nightLight: "on" }
        })
        compare(updated.length, 6)
        compare(updated[5].name, "Ultra Focus")
        compare(updated[5].actions.dnd, false)
        compare(updated[5].actions.nightLight, "on")
        compare(updated[5].triggers.apps, ["obsidian", "code"])

        var encoded = Modes.encode(updated)
        var decoded = Modes.decode(encoded)
        compare(decoded.length, 6)
        compare(decoded[5].id, "focus")
        compare(decoded[5].name, "Ultra Focus")
        compare(decoded[5].actions.nightLight, "on")

        var removed = Modes.remove(decoded, "focus")
        compare(removed.length, 5)
        compare(Modes.remove([], "missing").length, 0)
    }

    function test_game_detection_and_glob_app_matching() {
        verify(Modes.isGameClass("steam_app_1245620"))
        verify(Modes.isGameClass("gamescope"))
        verify(Modes.isGameClass("Lutris"))
        verify(!Modes.isGameClass("firefox"))

        verify(Modes.matchApp("steam_app_*", "steam_app_730"))
        verify(Modes.matchApp("steam_app_*", "STEAM_APP_730"))
        verify(!Modes.matchApp("steam_app_*", "steam"))
        verify(!Modes.matchApp("", "firefox"))
        verify(!Modes.matchApp("firefox", ""))
    }

    function test_schedule_supports_daytime_and_overnight_windows() {
        var daytime = {
            enabled: true,
            start: "09:00",
            end: "18:00",
            days: [1, 2, 3, 4, 5]
        }
        // 2026-12-07 is a Monday (day 1)
        verify(Modes.inSchedule(daytime, new Date(2026, 11, 7, 9, 0)))
        verify(Modes.inSchedule(daytime, new Date(2026, 11, 7, 13, 30)))
        verify(!Modes.inSchedule(daytime, new Date(2026, 11, 7, 18, 0)))
        verify(!Modes.inSchedule(daytime, new Date(2026, 11, 7, 8, 59)))
        // 2026-12-06 is a Sunday (day 7)
        verify(!Modes.inSchedule(daytime, new Date(2026, 11, 6, 12, 0)))

        var overnight = {
            enabled: true,
            start: "22:30",
            end: "07:00",
            days: [1, 2, 3, 4, 5, 6, 7]
        }
        verify(Modes.inSchedule(overnight, new Date(2026, 11, 7, 23, 15)))
        verify(Modes.inSchedule(overnight, new Date(2026, 11, 8, 2, 30)))
        verify(!Modes.inSchedule(overnight, new Date(2026, 11, 8, 12, 0)))
        verify(!Modes.inSchedule(overnight, new Date(2026, 11, 8, 7, 0)))
    }

    function test_evaluate_priority_manual_over_app_over_schedule_and_exceptions() {
        var modes = Modes.update(Modes.defaults(), "night", {
            triggers: {
                schedule: { enabled: true, start: "22:30", end: "07:00", days: [1, 2, 3, 4, 5, 6, 7] }
            }
        })
        var nightAt23 = new Date(2026, 11, 7, 23, 0)

        // Schedule triggers night at 23:00
        var res1 = Modes.evaluate(modes, {
            manualId: "",
            openClasses: ["firefox"],
            focusedClass: "firefox",
            fullscreen: false,
            now: nightAt23
        })
        compare(res1.mode.id, "night")
        compare(res1.reason, "schedule")

        // If zoom is in openClasses (in night.rules.blockIfApps) -> night is BLOCKED
        var res2 = Modes.evaluate(modes, {
            manualId: "",
            openClasses: ["zoom"],
            focusedClass: "zoom",
            fullscreen: false,
            now: nightAt23
        })
        compare(res2.mode, null)
        compare(res2.reason, "none")

        // If steam_app_100 is in openClasses -> gaming triggers and beats night schedule
        var res3 = Modes.evaluate(modes, {
            manualId: "",
            openClasses: ["steam_app_100", "firefox"],
            focusedClass: "firefox",
            fullscreen: false,
            now: nightAt23
        })
        compare(res3.mode.id, "gaming")
        compare(res3.reason, "game")

        // If requireApps is set on a custom mode and none are open -> does NOT trigger;
        // once one is open -> triggers!
        var withCustom = Modes.add(modes, {
            id: "studio",
            name: "Studio",
            icon: "layers",
            priority: 80,
            triggers: {
                schedule: { enabled: true, start: "00:00", end: "23:59", days: [1, 2, 3, 4, 5, 6, 7] }
            },
            rules: {
                requireApps: ["ardour", "reaper"]
            }
        })
        var res4a = Modes.evaluate(withCustom, {
            manualId: "",
            openClasses: ["firefox"],
            focusedClass: "firefox",
            fullscreen: false,
            now: new Date(2026, 11, 7, 14, 0)
        })
        compare(res4a.mode, null)

        var res4b = Modes.evaluate(withCustom, {
            manualId: "",
            openClasses: ["reaper"],
            focusedClass: "reaper",
            fullscreen: false,
            now: new Date(2026, 11, 7, 14, 0)
        })
        compare(res4b.mode.id, "studio")
        compare(res4b.reason, "schedule")

        // If manualId: "work" is set -> work wins over gaming AND even if work's schedule is disabled
        var res5 = Modes.evaluate(modes, {
            manualId: "work",
            openClasses: ["steam_app_100"],
            focusedClass: "steam_app_100",
            fullscreen: true,
            now: nightAt23
        })
        compare(res5.mode.id, "work")
        compare(res5.reason, "manual")
    }

    function test_enter_and_exit_plan_apply_and_restore_snapshot() {
        var mode = {
            id: "custom_charcoal",
            name: "Charcoal Focus",
            actions: {
                presetId: "charcoal",
                dnd: true,
                nightLight: "on",
                visualiser: "on",
                pauseWallpaper: false
            }
        }
        var currentPrefs = {
            appearance: "auto",
            surfaceStyle: "glass",
            surfaceOpacity: "0.9",
            radius: "14",
            blurStrength: "6",
            spacing: "12",
            fontBase: "13",
            colorScheme: "tonal",
            colorContrast: "0",
            colorTheme: "nord",
            systemColor: "",
            wallpaperEffect: "none",
            notificationDnd: "false",
            nightLightEnabled: "false",
            visualiserEnabled: "false"
        }

        var plan = Modes.enterPlan(mode, currentPrefs, [])
        compare(plan.changes.appearance, "dark")
        compare(plan.changes.surfaceStyle, "solid")
        compare(plan.changes.radius, 10)
        compare(plan.changes.colorScheme, "neutral")
        compare(plan.changes.colorTheme, "")
        compare(plan.changes.systemColor, "#1E1E1E")
        compare(plan.changes.notificationDnd, "true")
        compare(plan.changes.nightLightEnabled, "true")
        compare(plan.changes.visualiserEnabled, "true")

        compare(plan.snapshot.appearance, "auto")
        compare(plan.snapshot.surfaceStyle, "glass")
        compare(plan.snapshot.radius, "14")
        compare(plan.snapshot.colorScheme, "tonal")
        compare(plan.snapshot.colorTheme, "nord")
        compare(plan.snapshot.systemColor, "")
        compare(plan.snapshot.notificationDnd, "false")
        compare(plan.snapshot.nightLightEnabled, "false")
        compare(plan.snapshot.visualiserEnabled, "false")

        var restored = Modes.exitPlan(plan.snapshot)
        compare(restored.appearance, "auto")
        compare(restored.surfaceStyle, "glass")
        compare(restored.radius, "14")
        compare(restored.colorScheme, "tonal")
        compare(restored.colorTheme, "nord")
        compare(restored.systemColor, "")
        compare(restored.notificationDnd, "false")
        compare(restored.nightLightEnabled, "false")
        compare(restored.visualiserEnabled, "false")
    }
}
