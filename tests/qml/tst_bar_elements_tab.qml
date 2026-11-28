import QtQuick
import QtTest
import "../../shell/pages"
import "../../kit"
import "../../shell/pages/elements/registry.js" as Registry

// Settings → Bar → Elements: one block per bar element, the clock's included,
// each with its own options; a popup's gear lands on its block.
TestCase {
    id: testCase

    name: "BarElementsTab"
    when: windowShown
    visible: true
    width: 1000
    height: 900

    VitrailPalette {
        id: palette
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
        id: tabComponent

        BarElementsTab {
            width: 960
            height: 860
            palette: testCase.palette
            prefs: mockPrefs
            strings: ({})
        }
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground,
            info: palette.info,
            infoForeground: palette.infoForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function make(properties) {
        var tab = createTemporaryObject(tabComponent, testCase, properties || {})
        verify(tab !== null)
        wait(120)
        return tab
    }

    function test_every_element_with_a_block_is_on_the_page() {
        var tab = make()
        var ids = Registry.ids()
        verify(ids.length >= 21)
        for (var i = 0; i < ids.length; i++) {
            verify(findChild(tab, "barElementBlock-" + ids[i]) !== null,
                   "no block for " + ids[i])
        }
    }

    function test_the_blocks_carry_their_own_options() {
        var tab = make()
        verify(findChild(tab, "volumeStep") !== null)
        verify(findChild(tab, "volumePercent") !== null)
        verify(findChild(tab, "dashboardWidgetToggle-calendar") !== null)
        verify(findChild(tab, "weatherUnits") !== null)
        verify(findChild(tab, "disksIgnoreAdd") !== null)
    }

    function test_the_groups_keep_their_headings() {
        var tab = make()
        var sound = findChild(tab, "barElementBlock-volume")
        verify(sound !== null)
        // The block renders its glyph and title, as the old page did.
        verify(sound.titled)
    }

    function test_a_gear_scrolls_to_its_block() {
        var tab = make({ focusElement: "clock" })
        var scroller = findChild(tab, "barElementsScroller")
        verify(scroller !== null)
        verify(scroller.contentY > 0, "the page did not scroll to the clock: " + scroller.contentY)
    }
}
