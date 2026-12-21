import QtQuick
import QtTest
import "../../bar/countdown/countdown.js" as Countdown
import "../../bar/widgets"
import "../../kit"

TestCase {
    id: testCase

    name: "Countdown"
    when: windowShown
    visible: true
    width: 600
    height: 700

    VitrailPalette {
        id: palette
    }

    readonly property var stringsMap: ({
        "panel.widget.countdown": "Countdown",
        "countdown.empty": "No countdowns yet",
        "countdown.reached": "Reached!",
        "countdown.add": "Add countdown",
        "countdown.titlePlaceholder": "Event title…",
        "countdown.datePlaceholder": "YYYY-MM-DD",
        "countdown.sample.launch": "v2.0 Launch",
        "countdown.sample.trip": "Tokyo Trip",
        "countdown.sample.goal": "Marathon",
        "countdown.modal.title": "New countdown",
        "countdown.modal.pickDate": "Target date",
        "countdown.modal.alarm": "Play alarm when reached",
        "countdown.modal.create": "Create",
        "countdown.modal.cancel": "Cancel",
        "countdown.alert.title": "Countdown reached!"
    })

    function tr(key) {
        return testCase.stringsMap[key] !== undefined ? testCase.stringsMap[key] : key
    }

    Component {
        id: countdownComponent

        DesktopCountdown {
            width: 320
            strings: testCase.stringsMap
            now: new Date(2026, 11, 18, 10, 0)
            language: "en"
        }
    }

    Component {
        id: spyComponent

        SignalSpy {}
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function test_iso_shift_and_validation() {
        var now = new Date(2026, 0, 5, 23, 55)
        compare(Countdown.isoDate(now), "2026-01-05")
        compare(Countdown.shiftIso("2026-03-01", -1), "2026-02-28")
        compare(Countdown.shiftIso("2026-12-31", 1), "2027-01-01")

        verify(Countdown.isValidTarget("2027-01-01"))
        verify(Countdown.isValidTarget("2027-01-01T09:30"))
        verify(Countdown.isValidTarget("2024-02-29"))
        verify(!Countdown.isValidTarget("2026-02-29"))
        verify(!Countdown.isValidTarget("2026-02-30"))
        verify(!Countdown.isValidTarget("2026-13-01"))
        verify(!Countdown.isValidTarget("2026-01-01T24:00"))
        verify(!Countdown.isValidTarget("2026-01-01T12:60"))
        verify(!Countdown.isValidTarget(""))
        verify(!Countdown.isValidTarget("bad"))

        var msDate = Countdown.parseTargetMs("2026-12-20")
        compare(msDate, new Date(2026, 11, 20, 0, 0, 0, 0).getTime())
        var msDateTime = Countdown.parseTargetMs("2026-12-20T14:30")
        compare(msDateTime, new Date(2026, 11, 20, 14, 30, 0, 0).getTime())
        verify(isNaN(Countdown.parseTargetMs("2026-02-30")))
    }

    function test_parse_events_sanitization_and_sample() {
        compare(Countdown.parseEvents(""), [])
        compare(Countdown.parseEvents("not json"), [])
        compare(Countdown.parseEvents("{}"), [])

        var raw = []
        for (var i = 0; i < 10; i++) {
            raw.push({
                id: "e" + i,
                title: "  Event " + i + " ",
                target: "2027-01-0" + ((i % 9) + 1),
                created: "2026-12-01",
                icon: i === 0 ? "bogus_icon" : "flight"
            })
        }
        raw.unshift({ id: "empty-title", title: "   ", target: "2027-01-01", icon: "flag" })
        raw.unshift({ id: "bad-target", title: "Bad", target: "2026-02-30", icon: "flag" })

        var parsed = Countdown.parseEvents(JSON.stringify(raw))
        compare(parsed.length, Countdown.MAX_EVENTS)
        compare(parsed[0].title, "Event 0")
        compare(parsed[0].icon, "flag")
        compare(parsed[1].icon, "flight")

        var sampleNow = new Date(2026, 11, 18, 10, 0)
        var samples = Countdown.sampleEvents(sampleNow)
        compare(samples.length, 3)
        compare(samples[0].id, "sample-launch")
        compare(samples[0].icon, "auto_awesome")
        compare(samples[1].id, "sample-trip")
        compare(samples[1].icon, "flight")
        compare(samples[2].id, "sample-goal")
        compare(samples[2].icon, "flag")
        compare(Countdown.eventTitle(samples[0], testCase.tr), "v2.0 Launch")
    }

    function test_remaining_sorting_and_formatting() {
        var now = new Date(2026, 11, 18, 10, 0, 0, 0)

        var evSoon = { id: "soon", title: "Soon", target: "2026-12-20T16:00", created: "2026-12-16T10:00", icon: "flag" }
        var remSoon = Countdown.remaining(evSoon, now)
        compare(remSoon.expired, false)
        compare(remSoon.days, 2)
        compare(remSoon.hours, 6)
        compare(remSoon.minutes, 0)
        verify(remSoon.progress > 0.4 && remSoon.progress < 0.6)
        compare(Countdown.formatPrimary(remSoon, true, testCase.tr), "2d 6h")
        compare(Countdown.formatPrimary(remSoon, false, testCase.tr), "2d")
        compare(Countdown.formatCompact(remSoon, testCase.tr), "2d")

        var evHours = { id: "hrs", title: "Hours", target: "2026-12-18T13:25", created: "", icon: "timer" }
        var remHours = Countdown.remaining(evHours, now)
        compare(remHours.days, 0)
        compare(remHours.hours, 3)
        compare(remHours.minutes, 25)
        compare(remHours.progress, 0)
        compare(Countdown.formatPrimary(remHours, true, testCase.tr), "3h 25m")
        compare(Countdown.formatCompact(remHours, testCase.tr), "3h")

        var evMins = { id: "mins", title: "Mins", target: "2026-12-18T10:00", created: "", icon: "timer" }
        // Exact boundary -> expired
        var remExact = Countdown.remaining(evMins, now)
        compare(remExact.expired, true)
        compare(remExact.progress, 1)
        compare(Countdown.formatPrimary(remExact, true, testCase.tr), "Reached!")
        compare(Countdown.formatCompact(remExact, testCase.tr), "Reached!")

        var evLessMin = { id: "sec", title: "Sec", target: "2026-12-18T10:01", created: "", icon: "timer" }
        var remMin = Countdown.remaining(evLessMin, new Date(2026, 11, 18, 10, 0, 30, 0))
        compare(remMin.expired, false)
        compare(Countdown.formatPrimary(remMin, true, testCase.tr), "1m")
        compare(Countdown.formatCompact(remMin, testCase.tr), "1m")

        var evPastOld = { id: "old", title: "Old", target: "2026-12-01", created: "", icon: "flag" }
        var evPastNew = { id: "newp", title: "NewPast", target: "2026-12-10", created: "", icon: "flag" }
        var evFar = { id: "far", title: "Far", target: "2027-01-10", created: "", icon: "flag" }
        var sorted = Countdown.sortedEvents([evPastOld, evFar, evPastNew, evSoon], now)
        compare(sorted.map(function (e) { return e.id }), ["soon", "far", "newp", "old"])
    }

    function test_add_and_remove_event_mutations() {
        var now = new Date(2026, 11, 18, 10, 0)
        var list = Countdown.addEvent([], "  Launch Day  ", "2027-01-15", "star", now)
        compare(list.length, 1)
        compare(list[0].title, "Launch Day")
        compare(list[0].target, "2027-01-15")
        compare(list[0].created, "2026-12-18")
        compare(list[0].icon, "star")
        verify(list[0].id.length > 0)

        // Invalid title or target is ignored
        compare(Countdown.addEvent(list, "   ", "2027-01-15", "star", now).length, 1)
        compare(Countdown.addEvent(list, "Bad", "2026-02-30", "star", now).length, 1)

        // Duplicate slug produces unique id
        var dup = Countdown.addEvent(list, "Launch Day", "2027-02-01", "flag", now)
        compare(dup.length, 2)
        verify(dup[0].id !== dup[1].id)

        // Max events enforced
        var full = dup
        for (var i = 0; i < 10; i++)
            full = Countdown.addEvent(full, "Item " + i, "2027-03-01", "flag", now)
        compare(full.length, Countdown.MAX_EVENTS)

        // Remove & serialize
        var removed = Countdown.removeEvent(dup, dup[0].id)
        compare(removed.length, 1)
        compare(removed[0].id, dup[1].id)
        var roundTrip = Countdown.parseEvents(Countdown.serializeEvents(removed))
        compare(roundTrip.length, 1)
        compare(roundTrip[0].title, "Launch Day")
    }

    function test_desktop_countdown_card_empty_and_add_remove() {
        var w = createTemporaryObject(countdownComponent, testCase, {
            variant: "card",
            eventsData: ""
        })
        verify(w !== null)
        waitForRendering(w)

        verify(findChild(w, "desktopCountdownCard").visible)
        verify(findChild(w, "countdownEmpty").visible)

        var addSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "eventAdded" })
        var removeSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "eventRemoved" })

        var openBtn = findChild(w, "countdownAddOpen")
        verify(openBtn !== null && openBtn.visible)
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)

        var form = findChild(w, "countdownAddForm")
        verify(form !== null)
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(w.viewState, "create")
        verify(w.adding)

        var titleField = findChild(w, "countdownTitleField")
        var submitBtn = findChild(w, "countdownAddSubmit")
        verify(titleField !== null)
        verify(submitBtn !== null)
        compare(w.selectedIso, "2026-12-25")
        verify(!submitBtn.enabled)

        titleField.text = "New Year"
        w.selectedIso = "2027-01-01"
        waitForRendering(w)
        verify(submitBtn.enabled)

        mouseClick(submitBtn, submitBtn.width / 2, submitBtn.height / 2)
        compare(addSpy.count, 1)
        compare(addSpy.signalArguments[0][0], "New Year")
        compare(addSpy.signalArguments[0][1], "2027-01-01")
        compare(addSpy.signalArguments[0][2], "flag")
        compare(addSpy.signalArguments[0][3], true)
        compare(w.viewState, "display")

        // Load events and test featured display + secondary remove
        w.eventsData = JSON.stringify([
            { id: "ev1", title: "Release", target: "2026-12-21T10:00", created: "2026-12-11T10:00", icon: "auto_awesome" },
            { id: "ev2", title: "Holiday", target: "2027-01-01", created: "2026-12-01", icon: "flight" }
        ])
        waitForRendering(w)

        verify(!findChild(w, "countdownEmpty").visible)
        compare(findChild(w, "countdownFeaturedTitle").text, "Release")
        compare(findChild(w, "countdownFeaturedValue").text, "3d")
        tryVerify(function () { return findChild(w, "countdownProgressBar").visible },
                  VitrailTokens.duration("base") + 250)

        var removeBtn = findChild(w, "countdownRemove-ev2")
        verify(removeBtn !== null)
        removeBtn.clicked()
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "ev2")
    }

    function test_desktop_countdown_ring_minimal_sample_and_privacy() {
        var w = createTemporaryObject(countdownComponent, testCase, {
            variant: "ring",
            previewSample: true,
            eventsData: ""
        })
        verify(w !== null)
        waitForRendering(w)

        verify(findChild(w, "desktopCountdownRing").visible)
        verify(findChild(w, "countdownRing") !== null)
        compare(findChild(w, "countdownRingTitle").text, "Tokyo Trip")
        compare(findChild(w, "countdownRingValue").text.indexOf("d") >= 0, true)

        // Cycle activeIndex
        w.activeIndex = 1
        waitForRendering(w)
        compare(findChild(w, "countdownRingTitle").text, "v2.0 Launch")

        // Privacy masking hides specific event title
        w.privacyMasked = true
        waitForRendering(w)
        compare(findChild(w, "countdownRingTitle").text, "Countdown")

        // Minimal variant
        w.privacyMasked = false
        w.variant = "minimal"
        waitForRendering(w)
        verify(findChild(w, "desktopCountdownMinimal").visible)
        compare(findChild(w, "countdownMinimalTitle").text, "v2.0 Launch")
        verify(findChild(w, "countdownMinimalValue").text.length > 0)
    }

    function test_presets_formatting_and_display_toggles() {
        verify(Countdown.formatTargetDate("2027-01-01", "en").length > 0)
        compare(Countdown.formatTargetDate("bad", "en"), "bad")

        var w = createTemporaryObject(countdownComponent, testCase, {
            variant: "card",
            eventsData: JSON.stringify([
                { id: "ev1", title: "Release", target: "2026-12-21T16:00", created: "2026-12-11T10:00", icon: "auto_awesome" }
            ])
        })
        verify(w !== null)
        waitForRendering(w)

        compare(findChild(w, "countdownFeaturedValue").text, "3d 6h")
        w.showHours = false
        waitForRendering(w)
        compare(findChild(w, "countdownFeaturedValue").text, "3d")

        w.showProgress = false
        waitForRendering(w)
        verify(!findChild(w, "countdownProgressBar").visible)

        var openBtn = findChild(w, "countdownAddOpen")
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)
        var form = findChild(w, "countdownAddForm")
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)

        var preset30 = findChild(w, "countdownPreset-30")
        verify(preset30 !== null)
        mouseClick(preset30, preset30.width / 2, preset30.height / 2)
        compare(w.selectedIso, "2027-01-17")
        compare(findChild(w, "countdownSelectedDateLabel").text,
                Countdown.formatTargetDate("2027-01-17", "en"))
    }

    function test_future_calendar_and_due_helpers() {
        var now = new Date(2026, 11, 18, 10, 0)

        // isFutureDate & isFutureTarget: strictly future calendar dates only
        verify(!Countdown.isFutureDate("2026-12-17", now))
        verify(!Countdown.isFutureDate("2026-12-18", now))
        verify(Countdown.isFutureDate("2026-12-19", now))
        verify(!Countdown.isFutureDate("2026-12-19T09:00", now))
        verify(!Countdown.isFutureDate("2026-02-30", now))

        verify(!Countdown.isFutureTarget("2026-12-17", now))
        verify(!Countdown.isFutureTarget("2026-12-18", now))
        verify(!Countdown.isFutureTarget("2026-12-18T23:59", now))
        verify(Countdown.isFutureTarget("2026-12-19", now))
        verify(Countdown.isFutureTarget("2026-12-19T09:00", now))
        verify(!Countdown.isFutureTarget("2026-02-30", now))

        // monthGrid: past & today are NOT selectable; tomorrow IS selectable
        var cells = Countdown.monthGrid(2026, 11, "2026-12-18", "monday")
        compare(cells.length, 42)
        var byIso = {}
        for (var i = 0; i < cells.length; i++)
            byIso[cells[i].iso] = cells[i]
        verify(byIso["2026-12-18"].isToday)
        verify(byIso["2026-12-18"].isPast)
        verify(!byIso["2026-12-18"].selectable)
        verify(byIso["2026-12-17"].isPast)
        verify(!byIso["2026-12-17"].selectable)
        verify(!byIso["2026-12-19"].isPast)
        verify(byIso["2026-12-19"].selectable)

        // canGoPrevMonth prevents navigating into past months
        verify(!Countdown.canGoPrevMonth(2026, 11, now))
        verify(!Countdown.canGoPrevMonth(2026, 10, now))
        verify(Countdown.canGoPrevMonth(2027, 0, now))
        verify(Countdown.monthTitle(2026, 11, "en").length > 0)
        compare(Countdown.weekdayHeaders("monday", "es"), ["L", "M", "X", "J", "V", "S", "D"])

        // alarm & notified preservation + dueEvents + markNotified
        var added = Countdown.addEvent([], "Silent", "2026-12-20", "star", now, false)
        compare(added[0].alarm, false)
        compare(added[0].notified, false)
        var parsed = Countdown.parseEvents(Countdown.serializeEvents(added))
        compare(parsed[0].alarm, false)
        compare(parsed[0].notified, false)

        var checkNow = new Date(2026, 11, 20, 12, 0)
        var events = [
            { id: "a", title: "Due", target: "2026-12-20", created: "2026-12-10", icon: "flag", alarm: true, notified: false },
            { id: "b", title: "Already", target: "2026-12-19", created: "2026-12-10", icon: "flag", alarm: true, notified: true },
            { id: "c", title: "Future", target: "2026-12-25", created: "2026-12-10", icon: "flag", alarm: true, notified: false }
        ]
        var due = Countdown.dueEvents(events, checkNow)
        compare(due.length, 1)
        compare(due[0].id, "a")
        var marked = Countdown.markNotified(events, ["a"])
        compare(marked[0].notified, true)
        compare(marked[2].notified, false)
        compare(Countdown.dueEvents(marked, checkNow).length, 0)
    }

    function test_in_widget_create_calendar_presets_and_submit() {
        var w = createTemporaryObject(countdownComponent, testCase, {
            variant: "card",
            eventsData: ""
        })
        verify(w !== null)
        waitForRendering(w)

        var addSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "eventAdded" })
        var openBtn = findChild(w, "countdownAddOpen")
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)

        var form = findChild(w, "countdownAddForm")
        var calView = findChild(w, "countdownCalendarView")
        verify(form !== null && calView !== null)
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(w.viewState, "create")
        compare(w.selectedIso, "2026-12-25")

        // Type into title field cleanly
        var titleField = findChild(w, "countdownTitleField")
        var submitBtn = findChild(w, "countdownAddSubmit")
        verify(titleField !== null && submitBtn !== null)
        verify(!submitBtn.enabled)
        titleField.forceActiveFocus()
        waitForRendering(w)
        keyClick(Qt.Key_T)
        keyClick(Qt.Key_R)
        keyClick(Qt.Key_I)
        keyClick(Qt.Key_P)
        compare(titleField.text, "trip")
        compare(w.draftTitle, "trip")
        verify(submitBtn.enabled)

        // Transition to in-widget calendar view
        var dateTrigger = findChild(w, "countdownDateTrigger")
        verify(dateTrigger !== null)
        mouseClick(dateTrigger, dateTrigger.width / 2, dateTrigger.height / 2)
        tryCompare(calView, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(w.viewState, "calendar")

        // Past & today days are disabled and cannot be selected
        var prevBtn = findChild(w, "countdownCalPrev")
        var nextBtn = findChild(w, "countdownCalNext")
        var todayCell = findChild(w, "countdownCalDay-2026-12-18")
        var pastCell = findChild(w, "countdownCalDay-2026-12-17")
        verify(prevBtn !== null && !prevBtn.enabled)
        verify(nextBtn !== null && nextBtn.enabled)
        verify(todayCell !== null && !todayCell.enabled)
        verify(pastCell !== null && !pastCell.enabled)
        compare(todayCell.opacity, 0.28)
        mouseClick(todayCell, todayCell.width / 2, todayCell.height / 2)
        compare(w.selectedIso, "2026-12-25")
        compare(w.viewState, "calendar")

        // Navigate next month and back
        mouseClick(nextBtn, nextBtn.width / 2, nextBtn.height / 2)
        waitForRendering(w)
        compare(w.calYear, 2027)
        compare(w.calMonth, 0)
        verify(prevBtn.enabled)
        mouseClick(prevBtn, prevBtn.width / 2, prevBtn.height / 2)
        waitForRendering(w)
        compare(w.calYear, 2026)
        compare(w.calMonth, 11)
        verify(!prevBtn.enabled)

        // Select a future day returns smoothly to "create"
        var futureCell = findChild(w, "countdownCalDay-2026-12-22")
        verify(futureCell !== null && futureCell.enabled)
        mouseClick(futureCell, futureCell.width / 2, futureCell.height / 2)
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(w.viewState, "create")
        compare(w.selectedIso, "2026-12-22")

        // Escape in calendar returns to "create" without changing date
        mouseClick(dateTrigger, dateTrigger.width / 2, dateTrigger.height / 2)
        tryCompare(calView, "opacity", 1, VitrailTokens.duration("base") + 250)
        keyClick(Qt.Key_Escape)
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(w.viewState, "create")
        compare(w.selectedIso, "2026-12-22")

        // Preset chip + icon + alarm toggle + submit
        var preset30 = findChild(w, "countdownPreset-30")
        verify(preset30 !== null)
        mouseClick(preset30, preset30.width / 2, preset30.height / 2)
        compare(w.selectedIso, "2027-01-17")
        compare(w.calYear, 2027)
        compare(w.calMonth, 0)

        var iconFlight = findChild(w, "countdownIcon-flight")
        var alarmSwitch = findChild(w, "countdownAlarmSwitch")
        verify(iconFlight !== null && alarmSwitch !== null)
        mouseClick(iconFlight, iconFlight.width / 2, iconFlight.height / 2)
        mouseClick(alarmSwitch, alarmSwitch.width / 2, alarmSwitch.height / 2)
        compare(w.selectedIcon, "flight")
        compare(w.alarmEnabled, false)

        mouseClick(submitBtn, submitBtn.width / 2, submitBtn.height / 2)
        compare(addSpy.count, 1)
        compare(addSpy.signalArguments[0][0], "trip")
        compare(addSpy.signalArguments[0][1], "2027-01-17")
        compare(addSpy.signalArguments[0][2], "flight")
        compare(addSpy.signalArguments[0][3], false)
        compare(w.viewState, "display")

        // Re-opening resets all draft fields and back button cancels to "display"
        tryVerify(function () { return openBtn.visible }, VitrailTokens.duration("base") + 250)
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(titleField.text, "")
        compare(w.draftTitle, "")
        compare(w.selectedIso, "2026-12-25")
        compare(w.selectedIcon, "flag")
        compare(w.alarmEnabled, true)

        var backBtn = findChild(w, "countdownCreateBack")
        verify(backBtn !== null)
        mouseClick(backBtn, backBtn.width / 2, backBtn.height / 2)
        compare(w.viewState, "display")
    }

    function test_in_widget_create_across_ring_and_minimal_styles() {
        var styles = ["ring", "minimal"]
        for (var i = 0; i < styles.length; i++) {
            var w = createTemporaryObject(countdownComponent, testCase, {
                variant: styles[i],
                eventsData: ""
            })
            verify(w !== null)
            waitForRendering(w)
            compare(w.implicitWidth, 280)

            var addSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "eventAdded" })
            var openBtn = findChild(w, "countdownAddOpen")
            verify(openBtn !== null && openBtn.visible)
            mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)

            var form = findChild(w, "countdownAddForm")
            tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
            compare(w.viewState, "create")
            compare(w.implicitWidth, 320)

            var titleField = findChild(w, "countdownTitleField")
            var submitBtn = findChild(w, "countdownAddSubmit")
            titleField.text = "Goal " + styles[i]
            waitForRendering(w)
            mouseClick(submitBtn, submitBtn.width / 2, submitBtn.height / 2)

            compare(addSpy.count, 1)
            compare(addSpy.signalArguments[0][0], "Goal " + styles[i])
            compare(addSpy.signalArguments[0][3], true)
            compare(w.viewState, "display")
            compare(w.implicitWidth, 280)
        }
    }
}
