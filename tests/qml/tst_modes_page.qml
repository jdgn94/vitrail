import QtQuick
import QtTest
import "../../kit"
import "../../kit/modes.js" as Modes
import "../../shell/pages"

// System modes settings page: renders defaults and user modes, toggles manual
// activation, persists enable/delete/restore, and creates/updates modes via editor.
TestCase {
    id: testCase

    name: "ModesPage"
    when: windowShown
    width: 960
    height: 720

    VitrailPalette {
        id: testPalette
    }

    QtObject {
        id: store

        property string systemModes: ""
        property string activeModeManual: ""
        property string lookPresets: "[]"
    }

    Component {
        id: pageComponent

        ModesPage {
            width: 960
            height: 720
            palette: testPalette
            prefs: store
            strings: ({})
        }
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: testPalette.surface,
            surfaceHigh: testPalette.surfaceHigh,
            foreground: testPalette.foreground,
            muted: testPalette.muted,
            primary: testPalette.primary,
            secondary: testPalette.secondary,
            outline: testPalette.outline,
            accentForeground: testPalette.accentForeground,
            info: testPalette.info,
            infoForeground: testPalette.infoForeground,
            error: testPalette.error,
            errorForeground: testPalette.errorForeground
        }, true, "glass", ({}))
    }

    function makePage() {
        var page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        return page
    }

    function findById(list, id) {
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === id)
                return list[i]
        }
        return null
    }

    function test_renders_five_default_modes_and_toggles_manual_activation() {
        store.systemModes = ""
        store.activeModeManual = ""
        var page = makePage()

        compare(page.modes.length, 5)
        page.toggleManual("gaming")
        compare(store.activeModeManual, "gaming")
        page.toggleManual("gaming")
        compare(store.activeModeManual, "")
    }

    function test_enabling_disabling_and_deleting_modes_persists_to_prefs() {
        store.systemModes = ""
        store.activeModeManual = "cinema"
        var page = makePage()

        page.setModeEnabled("work", false)
        var afterDisable = Modes.decode(store.systemModes)
        var workMode = findById(afterDisable, "work")
        verify(workMode !== null)
        compare(workMode.enabled, false)

        page.deleteMode("cinema")
        var afterDelete = Modes.decode(store.systemModes)
        compare(afterDelete.length, 4)
        compare(store.activeModeManual, "")

        var remaining = afterDelete.map(function (m) { return m.id })
        for (var i = 0; i < remaining.length; i++)
            page.deleteMode(remaining[i])

        compare(store.systemModes, "[]")
        compare(Modes.decode(store.systemModes).length, 0)
        compare(page.modes.length, 0)

        page.restoreDefaults()
        compare(store.systemModes, "")
        compare(page.modes.length, 5)
    }

    function test_editor_creates_and_updates_mode_with_rules_and_automations() {
        store.systemModes = ""
        store.activeModeManual = ""
        var page = makePage()

        page.openNewEditor()
        page.draftName = "Streaming"
        page.draftIcon = "movie"
        page.draftApps = "obs, twitch"
        page.draftBlockApps = "steam_app_*"
        page.draftRequireApps = "discord"
        page.draftPauseWallpaper = true
        page.draftDnd = true
        page.draftPresetId = "charcoal"
        page.draftLaunchApps = "obs"
        page.draftCloseApps = "discord"
        page.saveEditor()

        var list = Modes.decode(store.systemModes)
        compare(list.length, 6)
        var created = list[5]
        verify(created !== null)
        compare(created.name, "Streaming")
        compare(created.icon, "movie")
        compare(created.triggers.apps, ["obs", "twitch"])
        compare(created.rules.blockIfApps, ["steam_app_*"])
        compare(created.rules.requireApps, ["discord"])
        compare(created.actions.presetId, "charcoal")
        compare(created.actions.pauseWallpaper, true)
        compare(created.actions.dnd, true)
        compare(created.automation.launchApps, ["obs"])
        compare(created.automation.closeAppsOnExit, ["discord"])

        page.openEditEditor(created.id)
        page.draftName = "Live Stream"
        page.draftScheduleEnabled = true
        page.draftScheduleStart = "19:00"
        page.draftScheduleEnd = "23:00"
        page.saveEditor()

        var updatedList = Modes.decode(store.systemModes)
        compare(updatedList.length, 6)
        var updated = findById(updatedList, created.id)
        verify(updated !== null)
        compare(updated.name, "Live Stream")
        compare(updated.triggers.schedule.enabled, true)
        compare(updated.triggers.schedule.start, "19:00")
        compare(updated.triggers.schedule.end, "23:00")
    }
}
