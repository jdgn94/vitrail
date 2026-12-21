import QtQuick
import QtTest
import "../../bar/calendar/calendar.js" as Cal
import "../../bar/widgets"
import "../../bar/kit"

TestCase {
    id: testCase

    name: "CalendarHelper"
    when: windowShown
    visible: true
    width: 480
    height: 640

    VitrailPalette {
        id: palette
    }

    Component {
        id: calendarControl

        DashboardCalendar {
            width: 320
            now: new Date(2026, 11, 15, 9, 30)
            shown: new Date(2026, 11, 15, 9, 30)
            language: "en"
            strings: ({
                "calendar.allDay": "All day",
                "calendar.noEvents": "No events",
                "calendar.upcoming": "Upcoming"
            })
        }
    }

    Component {
        id: spyComponent

        SignalSpy {}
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
            warning: palette.warning,
            warningForeground: palette.warningForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function test_normalizeStyle_maps_legacy_and_valid_styles() {
        compare(Cal.STYLES, ["month", "day", "week", "minimal"])
        compare(Cal.COLORS, ["primary", "info", "warning", "error", "success"])
        compare(Cal.normalizeStyle("full"), "month")
        compare(Cal.normalizeStyle("compact"), "week")
        compare(Cal.normalizeStyle("day"), "day")
        compare(Cal.normalizeStyle("week"), "week")
        compare(Cal.normalizeStyle("minimal"), "minimal")
        compare(Cal.normalizeStyle("month"), "month")
        compare(Cal.normalizeStyle("unknown"), "month")
        compare(Cal.normalizeStyle(""), "month")
    }

    function test_firstDayIndex_and_dateKey() {
        compare(Cal.firstDayIndex("monday"), 1)
        compare(Cal.firstDayIndex("sunday"), 0)
        compare(Cal.firstDayIndex("other"), 1)
        compare(Cal.dateKey(new Date(2026, 0, 5)), "2026-01-05")
        compare(Cal.dateKey(new Date(2026, 11, 15)), "2026-12-15")
    }

    function test_isoWeekNumber_accuracy() {
        // 2026-01-01 is Thursday -> ISO week 1
        compare(Cal.isoWeekNumber(new Date(2026, 0, 1)), 1)
        // 2026-12-31 is Thursday -> ISO week 53
        compare(Cal.isoWeekNumber(new Date(2026, 11, 31)), 53)
        // 2023-01-01 is Sunday -> ISO week 52 of 2022
        compare(Cal.isoWeekNumber(new Date(2023, 0, 1)), 52)
        // 2026-12-15 is Tuesday -> ISO week 51
        compare(Cal.isoWeekNumber(new Date(2026, 11, 15)), 51)
    }

    function test_weekdayHeaders() {
        var mon = Cal.weekdayHeaders("en", 1)
        compare(mon.length, 7)
        compare(mon[0], "Mo")
        compare(mon[6], "Su")
        var sun = Cal.weekdayHeaders("en", 0)
        compare(sun.length, 7)
        compare(sun[0], "Su")
        compare(sun[6], "Sa")
    }

    function test_monthGridDays_monday_and_sunday_start() {
        var today = new Date(2026, 11, 15) // Dec 15, 2026
        // Dec 1, 2026 is Tuesday.
        var monGrid = Cal.monthGridDays(2026, 11, 1, today)
        compare(monGrid.length, 42)
        // Monday start -> first cell is Nov 30
        compare(monGrid[0].key, "2026-11-30")
        compare(monGrid[0].inMonth, false)
        compare(monGrid[1].key, "2026-12-01")
        compare(monGrid[1].inMonth, true)
        compare(monGrid[15].key, "2026-12-15")
        compare(monGrid[15].isToday, true)
        compare(monGrid[15].weekNumber, 51)

        var sunGrid = Cal.monthGridDays(2026, 11, 0, today)
        compare(sunGrid.length, 42)
        // Sunday start -> first cell is Nov 29
        compare(sunGrid[0].key, "2026-11-29")
        compare(sunGrid[2].key, "2026-12-01")
    }

    function test_weekStripDays() {
        var anchor = new Date(2026, 11, 16) // Wed Dec 16, 2026
        var today = new Date(2026, 11, 15)
        var monWeek = Cal.weekStripDays(anchor, 1, today)
        compare(monWeek.length, 7)
        compare(monWeek[0].key, "2026-12-14")
        compare(monWeek[1].isToday, true)
        compare(monWeek[6].key, "2026-12-20")

        var sunWeek = Cal.weekStripDays(anchor, 0, today)
        compare(sunWeek[0].key, "2026-12-13")
        compare(sunWeek[6].key, "2026-12-19")
    }

    function test_events_lookup_upcoming_and_sampleEvents() {
        var now = new Date(2026, 11, 15, 9, 30)
        var samples = Cal.sampleEvents(now)
        compare(samples.length, 4)
        var byDate = Cal.eventsByDate(samples)
        compare(byDate["2026-12-15"].length, 2)
        compare(samples[0].color, "primary")
        compare(samples[1].color, "info")
        compare(Cal.eventsForDate(samples, "2026-12-16").length, 1)
        compare(Cal.eventsForDate(samples, "2026-12-16")[0].color, "warning")
        compare(Cal.eventsForDate(samples, "2026-12-18").length, 1)
        compare(Cal.eventsForDate(samples, "2026-12-18")[0].color, "success")
        compare(Cal.eventsForDate(samples, "2026-12-30"), [])

        var nextTwo = Cal.upcomingEvents(samples, now, 2)
        compare(nextTwo.length, 2)
        compare(nextTwo[0].date, "2026-12-15")
        var afterToday = Cal.upcomingEvents(samples, new Date(2026, 11, 16), 5)
        compare(afterToday.length, 2)
        compare(afterToday[0].date, "2026-12-16")
    }

    function test_sources_crud() {
        compare(Cal.parseSources(""), [])
        compare(Cal.parseSources("bad json"), [])

        // Rejects empty URL
        var unchanged = Cal.addSource("[]", "Empty", "   ", "info")
        compare(Cal.parseSources(unchanged).length, 0)

        var text = Cal.addSource("[]", "Work", "https://cal.example.com/work.ics", "info")
        text = Cal.addSource(text, "Personal", "webcal://cal.example.com/p.ics", "bogus")
        var list = Cal.parseSources(text)
        compare(list.length, 2)
        compare(list[0].name, "Work")
        compare(list[0].color, "info")
        compare(list[0].enabled, true)
        compare(list[1].color, "primary")

        var toggled = Cal.toggleSource(text, list[0].id)
        compare(Cal.parseSources(toggled)[0].enabled, false)

        var removed = Cal.removeSource(toggled, list[0].id)
        var after = Cal.parseSources(removed)
        compare(after.length, 1)
        compare(after[0].name, "Personal")
    }

    function test_dashboard_calendar_styles_events_week_numbers_and_selection() {
        var cal = createTemporaryObject(calendarControl, testCase, {
            framed: true,
            previewSample: true,
            showWeekNumbers: true
        })
        verify(cal !== null)
        waitForRendering(cal)

        compare(cal.effectiveStyle, "month")
        compare(cal.showCardFrame, true)
        compare(cal.effectiveEvents.length, 4)
        verify(cal.implicitHeight > 0)

        var agenda = findChild(cal, "calendarAgenda")
        verify(agenda !== null && agenda.visible)
        compare(cal.agendaEvents.length, 2)

        // Day cell exists for today and Dec 18 (empty vs sample event)
        var todayCell = findChild(cal, "calendarDay_2026-12-15")
        var emptyCell = findChild(cal, "calendarDay_2026-12-22")
        verify(todayCell !== null && todayCell.visible)
        verify(emptyCell !== null && emptyCell.visible)

        // Clicking an empty day selects it and shows "No events"
        mouseClick(emptyCell, emptyCell.width / 2, emptyCell.height / 2)
        compare(cal.selectedDateKey, "2026-12-22")
        compare(cal.agendaEvents.length, 0)

        // Clicking again clears selection
        mouseClick(emptyCell, emptyCell.width / 2, emptyCell.height / 2)
        compare(cal.selectedDateKey, "")
        compare(cal.agendaEvents.length, 2)

        // Sync and open app signals work when framed & interactive
        var syncSpy = createTemporaryObject(spyComponent, testCase, { target: cal, signalName: "syncRequested" })
        var openSpy = createTemporaryObject(spyComponent, testCase, { target: cal, signalName: "openAppRequested" })
        var syncBtn = findChild(cal, "calendarSyncButton")
        var openBtn = findChild(cal, "calendarOpenAppButton")
        verify(syncBtn !== null && syncBtn.visible)
        verify(openBtn !== null && openBtn.visible)
        mouseClick(syncBtn, syncBtn.width / 2, syncBtn.height / 2)
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)
        compare(syncSpy.count, 1)
        compare(openSpy.count, 1)

        // Day style
        cal.variant = "day"
        waitForRendering(cal)
        compare(cal.effectiveStyle, "day")
        compare(findChild(cal, "calendarDayHeroNumber").text, "15")
        verify(findChild(cal, "calendarDayLayout").visible)

        // Week style
        cal.variant = "week"
        waitForRendering(cal)
        compare(cal.effectiveStyle, "week")
        verify(findChild(cal, "calendarWeekLayout").visible)
        var weekCell = findChild(cal, "calendarWeekDay_2026-12-16")
        verify(weekCell !== null && weekCell.visible)
        mouseClick(weekCell, weekCell.width / 2, weekCell.height / 2)
        compare(cal.selectedDateKey, "2026-12-16")
        compare(cal.agendaEvents.length, 1)

        // Minimal style drops frame
        cal.variant = "minimal"
        waitForRendering(cal)
        compare(cal.effectiveStyle, "minimal")
        compare(cal.showCardFrame, false)
    }
}
