import QtQuick
import QtTest
import "../../bar/desktop"
import "../../kit"


// The element's settings dialog: a row's gear opens the block of that one
// element, so every configurable element has its own panel.
TestCase {
    id: testCase

    name: "ElementDialog"
    when: windowShown
    visible: true
    width: 1000
    height: 900

    VitrailPalette {
        id: theme
    }

    // What the blocks read: the settings window's preferences (bar.ini).
    QtObject {
        id: mockPrefs

        property string barActiveOnly: "[]"
        property string barEdge: "bottom"
        property int brightnessStep: 5
        property int caffeineMinutes: 30
        property int clipboardbarRecent: 5
        property int colorpickerRecent: 12
        property string containersEngine: "auto"
        property string containersPinned: "[]"
        property string dashboardWidgets: ""
        property bool disksAutomount: false
        property string disksBootMount: "[]"
        property string disksIgnore: "[]"
        property int dndDefaultMinutes: 30
        property int downloadsRecent: 5
        property string healthChecks: "[]"
        property int healthDiskThreshold: 5
        property string marketCurrency: "eur"
        property int marketInterval: 15
        property string marketSymbols: "[]"
        property string netusageBar: "both"
        property string netusageUnits: "auto"
        property bool nightLightEnabled: false
        property string nightLightSchedule: ""
        property int nightLightTemperature: 4000
        property int notesPopupMax: 5
        property string peripheralsHide: "[]"
        property int peripheralsLow: 20
        property int pomodoroCycles: 4
        property int pomodoroRest: 5
        property int pomodoroWork: 25
        property string privacyDotColor: "error"
        property string privacyWatch: "[]"
        property string resourcesBar: "both"
        property int resourcesInterval: 2
        property string resourcesUnits: "auto"
        property int timerMinutes: 10
        property string trayExpandSide: "start"
        property string trayStyle: "inline"
        property string updatesAurHelper: "auto"
        property int updatesInterval: 60
        property string updatesSources: "official,aur,flatpak"
        property bool volumeHideSilent: false
        property bool volumePercent: false
        property int volumeStep: 5
        property int workspacesMin: 5
        property int workspacesMax: 50
        property bool workspacesArrows: true
        property string workspacesEmpty: "number"
        property string workspacesOccupied: "icon"
        property string workspacesNumerals: "arabic"
        property string weatherCities: "[]"
        property int weatherInterval: 15
        property string weatherUnits: "metric"
    }

    Component {
        id: dialogComponent

        ElementDialog {
            width: 960
            height: 860
            colors: theme
            prefs: mockPrefs
            strings: ({})
        }
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: theme.surface,
            surfaceHigh: theme.surfaceHigh,
            foreground: theme.foreground,
            muted: theme.muted,
            primary: theme.primary,
            accentForeground: theme.accentForeground,
            info: theme.info,
            infoForeground: theme.infoForeground,
            error: theme.error,
            errorForeground: theme.errorForeground
        }, true, "glass", ({}))
    }

    function make(elementId) {
        var dialog = createTemporaryObject(dialogComponent, testCase, { elementId: elementId })
        verify(dialog !== null)
        wait(120)
        return dialog
    }

    function test_an_element_opens_its_own_block() {
        var dialog = make("volume")
        verify(dialog.visible)
        verify(findChild(dialog, "volumeStep") !== null)
        verify(findChild(dialog, "volumePercent") !== null)
        verify(findChild(dialog, "showMode") !== null)
    }

    function test_the_workspaces_block_lives_in_its_dialog() {
        var dialog = make("workspaces")
        verify(dialog.visible)
        verify(findChild(dialog, "workspacesMin") !== null)
        verify(findChild(dialog, "workspacesMax") !== null)
        verify(findChild(dialog, "workspacesArrows") !== null)
        verify(findChild(dialog, "workspacesEmpty") !== null)
        verify(findChild(dialog, "workspacesOccupied") !== null)
        verify(findChild(dialog, "workspacesNumerals") !== null)
        // The workspaces are always live: the "only while active" row is gone.
        var showMode = findChild(dialog, "showMode")
        verify(showMode !== null)
        verify(!showMode.visible)
    }

    function test_the_block_draws_with_the_theme_colours() {
        var dialog = make("volume")
        var slider = findChild(dialog, "volumeStep")
        verify(slider !== null)
        // The dialog hands the theme to the block; a shadowed `palette`
        // member left these black instead of the theme's colours.
        compare(String(slider.accent), String(theme.primary))
        compare(String(slider.foreground), String(theme.foreground))
    }

    function test_a_select_menu_takes_the_theme_panel() {
        var dialog = make("resources")
        var select = findChild(dialog, "resourcesBar")
        verify(select !== null)
        // The block asks for `colors.surfaceHigh`; missing from the contract,
        // the menu opened black instead of the theme's surface.
        compare(String(select.panel), String(theme.surfaceHigh))
    }

    function test_the_weather_search_waits_for_the_typing_to_stop() {
        var dialog = make("weather")
        var block = findChild(dialog, "weatherSettings")
        var field = findChild(dialog, "weatherCitySearch")
        var add = findChild(dialog, "weatherCityAdd")
        verify(block !== null && field !== null && add !== null)
        // Nothing is asked for while the field is empty...
        compare(block.searching, false)
        compare(block.suggestions.length, 0)
        // ...and typing only arms the debounce; the request waits for it.
        field.text = "Madrid"
        var timer = findChild(block, "weatherCitySearchTimer")
        verify(timer !== null)
        verify(timer.running, "the search is not waiting for the typing to stop")
        compare(block.searching, false)
        timer.stop()
        // The one action sits centred under the field.
        var centre = add.mapToItem(field, add.width / 2, 0).x
        verify(Math.abs(centre - field.width / 2) < 2, "the Add button is not centred")
    }

    function test_every_configurable_element_has_a_panel() {
        var ids = ["volume", "brightness", "weather", "market", "disks", "clock", "pomodoro"]
        for (var i = 0; i < ids.length; i++) {
            var dialog = make(ids[i])
            verify(dialog.visible, "no dialog for " + ids[i])
            dialog.elementId = ""
            wait(10)
        }
    }

    function test_closing_the_dialog_leaves_no_block() {
        var dialog = make("volume")
        var closed = 0
        dialog.closed.connect(function () { closed += 1 })
        findChild(dialog, "elementDialogClose").clicked()
        compare(closed, 1)
    }

    function findCard(dialog) {
        for (var i = 0; i < dialog.children.length; i++) {
            var child = dialog.children[i]
            if (child.maxHeight !== undefined && child.desiredHeight !== undefined)
                return child
        }
        return null
    }

    function test_dialog_height_adapts_to_content_up_to_max() {
        var trayDialog = make("tray")
        verify(findChild(trayDialog, "traySettingsStyleSeg") !== null)
        verify(findChild(trayDialog, "traySettingsExpandSideSeg") !== null)
        var trayCard = findCard(trayDialog)
        verify(trayCard !== null)
        tryVerify(function () {
            return Math.abs(trayCard.height - Math.min(trayCard.maxHeight, Math.max(120, trayCard.desiredHeight))) < 1
        }, 1000)
        // Width stays fixed at the original responsive formula (960 * 0.55 = 528).
        compare(trayCard.width, 528)
        // Few options (tray) stay well below the previous fixed maximum.
        verify(trayCard.height < trayCard.maxHeight,
               "tray dialog should shrink to its content, got " + trayCard.height + " vs max " + trayCard.maxHeight)

        // Switching to popup hides the expand-direction row and shrinks further.
        var expandedHeight = trayCard.height
        mockPrefs.trayStyle = "popup"
        tryVerify(function () { return trayCard.height < expandedHeight }, 1000)
        mockPrefs.trayStyle = "inline"

        // A taller block never exceeds the previous maximum height.
        var weatherDialog = make("weather")
        var weatherCard = findCard(weatherDialog)
        verify(weatherCard !== null)
        tryVerify(function () {
            return Math.abs(weatherCard.height - Math.min(weatherCard.maxHeight, Math.max(120, weatherCard.desiredHeight))) < 1
        }, 1000)
        compare(weatherCard.width, 528)
        verify(weatherCard.height <= weatherCard.maxHeight)
        verify(weatherCard.height > expandedHeight,
               "weather dialog should be taller than tray dialog")
    }
}
