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
        property string updatesAurHelper: "auto"
        property int updatesInterval: 60
        property string updatesSources: "official,aur,flatpak"
        property bool volumeHideSilent: false
        property bool volumePercent: false
        property int volumeStep: 5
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

    function test_the_block_draws_with_the_theme_colours() {
        var dialog = make("volume")
        var slider = findChild(dialog, "volumeStep")
        verify(slider !== null)
        // The dialog hands the theme to the block; a shadowed `palette`
        // member left these black instead of the theme's colours.
        compare(String(slider.accent), String(theme.primary))
        compare(String(slider.foreground), String(theme.foreground))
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
}
