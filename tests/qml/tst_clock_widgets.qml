import QtQuick
import QtTest
import "../../kit"
import "../../bar/elements"
import "../../bar/dashboard/dashboard.js" as Dash

// The clock popup's widgets: the preference's keys (in order, unknown and
// repeated dropped, empty meaning all five) and the settings section that
// writes it back.
TestCase {
    id: testCase

    name: "ClockWidgets"
    when: windowShown
    visible: true
    width: 900
    height: 700

    VitrailPalette {
        id: theme
    }

    QtObject {
        id: mockPrefs

        property string dashboardWidgets: ""
        property string barActiveOnly: ""
        property int brightnessStep: 5
        property int caffeineMinutes: 30
        property int clipboardbarRecent: 10
        property int colorpickerRecent: 12
        property string colorpickerColors: ""
        property string containersEngine: "auto"
        property string containersPinned: "[]"
        property bool disksAutomount: false
        property string disksIgnore: ""
        property int dndDefaultMinutes: 60
        property int downloadsRecent: 5
        property string healthChecks: '["services","disk","hyprland","doctor"]'
        property int healthDiskThreshold: 10
        property string marketCurrency: "eur"
        property int marketInterval: 15
        property string marketSymbols: '["bitcoin"]'
        property string netusageBar: "both"
        property string netusageUnits: "auto"
        property bool nightLightEnabled: false
        property string nightLightSchedule: '{"mode":"off","start":"20:00","end":"07:00"}'
        property int nightLightTemperature: 4000
        property int notesPopupMax: 5
        property string peripheralsHide: ""
        property int peripheralsLow: 15
        property string privacyDotColor: "error"
        property string privacyWatch: '["microphone","camera","screen"]'
        property string resourcesBar: "both"
        property int resourcesInterval: 2
        property string resourcesUnits: "auto"
        property int pomodoroCycles: 4
        property int pomodoroRest: 5
        property int pomodoroWork: 25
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
        id: pageComponent

        ClockSettings {
            colors: theme
            prefs: mockPrefs
            strings: ({})
        }
    }

    function initTestCase() {
        VitrailTokens.configure(theme, true, "glass", ({}))
    }

    function init() {
        mockPrefs.dashboardWidgets = ""
    }

    function make() {
        var page = createTemporaryObject(pageComponent, testCase, { width: 860, height: 640 })
        verify(page, "the clock settings load")
        return page
    }

    function rows(text) {
        return Dash.widgetRows(text).map(function (row) { return row.key })
    }

    function test_the_shown_keys_keep_their_order_and_drop_the_rest() {
        compare(Dash.shownWidgets('["weather","media","calendar"]'), ["weather", "media", "calendar"])
        compare(Dash.shownWidgets('["media","nonsense","media","focus"]'), ["media", "focus"])
        compare(Dash.shownWidgets('["weather","nonsense"]'), ["weather"])
    }

    function test_an_empty_or_broken_preference_shows_all_five() {
        var all = ["calendar", "weather", "performance", "focus", "media"]
        compare(Dash.shownWidgets(""), all)
        compare(Dash.shownWidgets("[]"), all)
        compare(Dash.shownWidgets("not json"), all)
        compare(Dash.shownWidgets('["nonsense"]'), all)
        compare(Dash.shownWidgets(undefined), all)
    }

    function test_the_rows_list_the_shown_widgets_then_the_hidden_ones() {
        var all = rows("")
        compare(all.slice(0, 5), ["calendar", "weather", "performance", "focus", "media"])
        verify(all.indexOf("volume") >= 0, "a bar popup element is not offered")
        var shown = rows('["media","calendar"]')
        compare(shown.slice(0, 5), ["media", "calendar", "weather", "performance", "focus"])
    }

    function test_a_bar_popup_element_is_a_valid_widget() {
        compare(Dash.meta("volume").labelKey, "bar.widget.volume")
        compare(Dash.meta("calendar").labelKey, "dashboard.tab.calendar")
        compare(Dash.shownWidgets('["volume","weather"]'), ["volume", "weather"])
    }

    function test_showing_and_hiding_round_trips_through_the_preference() {
        compare(Dash.withWidget("", "weather", false),
                '["calendar","performance","focus","media"]')
        compare(Dash.withWidget('["calendar","performance","focus","media"]', "weather", true),
                '["calendar","performance","focus","media","weather"]')
        compare(Dash.withWidget('["media"]', "weather", false), '["media"]')
        compare(Dash.withWidget("", "volume", true),
                '["calendar","weather","performance","focus","media","volume"]')
        compare(Dash.withWidget('["media"]', "volume", true), '["media","volume"]')
        compare(Dash.shownCount('["media"]'), 1)
        compare(Dash.shownCount(""), 5)
    }

    function test_dropping_moves_a_widget_to_a_gap() {
        compare(Dash.moveTo('["calendar","weather","media"]', "calendar", 0),
                '["calendar","weather","media"]')
        compare(Dash.moveTo('["calendar","weather","media"]', "calendar", 1),
                '["calendar","weather","media"]')
        compare(Dash.moveTo('["calendar","weather","media"]', "calendar", 3),
                '["weather","media","calendar"]')
        compare(Dash.moveTo('["calendar","weather","media"]', "media", 0),
                '["media","calendar","weather"]')
        compare(Dash.moveTo('["calendar","weather","media"]', "weather", 2),
                '["calendar","weather","media"]')
    }

    function test_the_active_widgets_stay_above_the_divider() {
        var page = make()
        mockPrefs.dashboardWidgets = '["calendar","weather","performance"]'
        wait(30)
        var divider = findChild(page, "dashboardWidgetDivider")
        verify(divider !== null)
        verify(divider.visible, "the two categories are not separated")
        var shown = findChild(page, "dashboardWidgetDrag-calendar")
        verify(shown !== null)
        verify(shown.enabled, "an active row has no drag handle")
        compare(shown.opacity, 1)
        var hidden = findChild(page, "dashboardWidgetDrag-volume")
        verify(hidden !== null)
        verify(!hidden.enabled, "a hidden row can be dragged")
        compare(hidden.opacity, 0)
    }

    function test_finishing_a_drag_writes_the_new_order() {
        var page = make()
        mockPrefs.dashboardWidgets = '["calendar","weather","media"]'
        page.startDrag("calendar", 0)
        compare(page.dragging, true)
        page.dragGap = 3
        page.finishDrag()
        compare(page.dragging, false)
        compare(Dash.shownWidgets(mockPrefs.dashboardWidgets),
                ["weather", "media", "calendar"])
    }

    function test_the_section_hides_a_widget() {
        var page = make()
        var toggle = findChild(page, "dashboardWidgetToggle-weather")
        verify(toggle !== null)
        compare(toggle.checked, true)
        toggle.toggled(false)
        compare(Dash.shownWidgets(mockPrefs.dashboardWidgets),
                ["calendar", "performance", "focus", "media"])
        // The hidden widget moves to the end of the shown ones, before the
        // widgets that were already hidden.
        compare(rows(mockPrefs.dashboardWidgets).slice(0, 5),
                ["calendar", "performance", "focus", "media", "weather"])
    }

    function test_the_section_adds_a_bar_popup_element() {
        var page = make()
        var toggle = findChild(page, "dashboardWidgetToggle-volume")
        verify(toggle !== null)
        compare(toggle.checked, false)
        toggle.toggled(true)
        compare(Dash.shownWidgets(mockPrefs.dashboardWidgets),
                ["calendar", "weather", "performance", "focus", "media", "volume"])
    }

    function test_the_section_shows_a_hidden_widget_again() {
        var page = make()
        mockPrefs.dashboardWidgets = '["calendar","media"]'
        var toggle = findChild(page, "dashboardWidgetToggle-weather")
        verify(toggle !== null)
        compare(toggle.checked, false)
        toggle.toggled(true)
        compare(Dash.shownWidgets(mockPrefs.dashboardWidgets), ["calendar", "media", "weather"])
    }

    function test_the_section_reorders_by_dragging_its_grip() {
        var page = make()
        var grip = findChild(page, "dashboardWidgetDrag-media")
        var label = findChild(page, "dashboardWidgetLabel-media")
        verify(grip !== null)
        verify(label !== null)
        verify(grip.x < label.x)
        compare(findChild(page, "dashboardWidgetMoveUp-media"), null)
        compare(findChild(page, "dashboardWidgetMoveDown-media"), null)
    }

    function test_the_last_shown_widget_cannot_be_hidden() {
        var page = make()
        mockPrefs.dashboardWidgets = '["media"]'
        var toggle = findChild(page, "dashboardWidgetToggle-media")
        verify(toggle !== null)
        compare(toggle.enabled, false)
        var hidden = findChild(page, "dashboardWidgetToggle-calendar")
        compare(hidden.enabled, true)
    }
}
