import QtQuick
import QtTest
import "../../bar/greeting/greeting.js" as Greeting
import "../../bar/widgets"
import "../../kit"

TestCase {
    id: testCase

    name: "Greeting"
    when: windowShown
    visible: true
    width: 600
    height: 700

    VitrailPalette {
        id: palette
    }

    readonly property var stringsMap: ({
        "greeting.morning": "Good morning",
        "greeting.afternoon": "Good afternoon",
        "greeting.evening": "Good evening",
        "greeting.night": "Good night",
        "greeting.withName": "%1, %2",
        "greeting.habits.title": "Daily habits",
        "greeting.habits.empty": "No habits yet",
        "greeting.habits.addPlaceholder": "Add a habit…",
        "greeting.summary.events": "%1 events",
        "greeting.summary.habits": "%1/%2 habits",
        "greeting.habit.hydrate": "Hydrate",
        "greeting.habit.focus": "Deep focus",
        "greeting.habit.move": "Move",
        "greeting.habit.read": "Read"
    })

    function tr(key) {
        return testCase.stringsMap[key] !== undefined ? testCase.stringsMap[key] : key
    }

    Component {
        id: greetingComponent

        DesktopGreeting {
            width: 340
            strings: testCase.stringsMap
            now: new Date(2026, 11, 18, 9, 30)
            language: "en"
            userName: "Juan"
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

    function test_time_periods_and_icons() {
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 5, 0)), "morning")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 11, 59)), "morning")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 12, 0)), "afternoon")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 17, 59)), "afternoon")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 18, 0)), "evening")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 20, 59)), "evening")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 21, 0)), "night")
        compare(Greeting.timePeriod(new Date(2026, 11, 18, 4, 59)), "night")

        compare(Greeting.periodIcon(new Date(2026, 11, 18, 8, 0)), "sunny")
        compare(Greeting.periodIcon(new Date(2026, 11, 18, 14, 0)), "light_mode")
        compare(Greeting.periodIcon(new Date(2026, 11, 18, 19, 0)), "partly_cloudy_day")
        compare(Greeting.periodIcon(new Date(2026, 11, 18, 23, 0)), "bedtime")
    }

    function test_iso_date_and_shift_and_names() {
        compare(Greeting.isoDate(new Date(2026, 0, 5, 23, 55)), "2026-01-05")
        compare(Greeting.shiftIso("2026-03-01", -1), "2026-02-28")
        compare(Greeting.shiftIso("2026-12-31", 1), "2027-01-01")
        compare(Greeting.formatUserName("juan"), "Juan")
        compare(Greeting.formatUserName("juan_perez"), "Juan")
        compare(Greeting.formatUserName("  "), "")

        var morning = new Date(2026, 11, 18, 9, 0)
        compare(Greeting.greetingText(morning, "Alex", "Juan", testCase.tr), "Good morning, Alex")
        compare(Greeting.greetingText(morning, "", "Juan", testCase.tr), "Good morning, Juan")
        compare(Greeting.greetingText(morning, "", "", testCase.tr), "Good morning")
    }

    function test_parse_habits_defaults_empty_and_sanitization() {
        var defs = Greeting.parseHabits("")
        compare(defs.length, 4)
        compare(defs[0].id, "hydrate")
        defs[0].done.push("2026-12-18")
        compare(Greeting.parseHabits("")[0].done.length, 0)

        compare(Greeting.parseHabits("[]").length, 0)
        compare(Greeting.parseHabits("not json").length, 4)
        compare(Greeting.parseHabits("{}").length, 4)

        var custom = Greeting.parseHabits(JSON.stringify([
            { id: "h1", label: "Walk", icon: "invalid_icon", done: ["2026-12-18", "bad", "2026-12-18", "2026-12-17"] },
            { id: "", label: "Bad" },
            { id: "h2", label: "Yoga", icon: "favorite", done: [] }
        ]))
        compare(custom.length, 2)
        compare(custom[0].icon, "task_alt")
        compare(custom[0].done, ["2026-12-17", "2026-12-18"])
        compare(custom[1].icon, "favorite")
    }

    function test_toggle_streak_prune_add_remove_and_progress() {
        var today = "2026-12-18"
        var list = [
            { id: "hydrate", labelKey: "greeting.habit.hydrate", label: "", icon: "water_drop",
              done: ["2026-11-10", "2026-12-16", "2026-12-17"] }
        ]
        // Yesterday done -> streak is 2 even before toggling today
        compare(Greeting.streakCount(list[0], today), 2)
        compare(Greeting.todayProgress(list, today).done, 0)
        compare(Greeting.todayProgress(list, today).total, 1)

        // Toggle today ON -> streak becomes 3 and >30d date pruned
        list = Greeting.toggleToday(list, "hydrate", today)
        verify(Greeting.isDoneOn(list[0], today))
        compare(list[0].done.indexOf("2026-11-10"), -1)
        compare(Greeting.streakCount(list[0], today), 3)
        compare(Greeting.todayProgress(list, today).done, 1)
        compare(Greeting.todayProgress(list, today).ratio, 1)

        // Toggle today OFF -> streak drops back to 2
        list = Greeting.toggleToday(list, "hydrate", today)
        verify(!Greeting.isDoneOn(list[0], today))
        compare(Greeting.streakCount(list[0], today), 2)

        // Add habit respects trim & MAX_HABITS
        list = Greeting.addHabit(list, "   ", "")
        compare(list.length, 1)
        for (var i = 0; i < 10; i++)
            list = Greeting.addHabit(list, "Habit " + i, "")
        compare(list.length, Greeting.MAX_HABITS)

        // Remove habit
        list = Greeting.removeHabit(list, "hydrate")
        compare(list.length, Greeting.MAX_HABITS - 1)
    }

    function test_week_dots_sample_and_summary() {
        var today = "2026-12-18"
        var sample = Greeting.sampleHabits(today)
        compare(sample.length, 3)
        var dots = Greeting.weekDots(sample[0], today, "en")
        compare(dots.length, 7)
        compare(dots[6].iso, today)
        compare(dots[6].isToday, true)
        compare(dots[0].isToday, false)
        verify(dots[0].label.length >= 1)

        var date = new Date(2026, 11, 18, 9, 30)
        var summary = Greeting.summaryParts(date, "en", { temperature: 19.6 }, 2, { done: 2, total: 4, ratio: 0.5 }, true, testCase.tr)
        verify(summary.indexOf("20°") >= 0)
        verify(summary.indexOf("2 events") >= 0)
        verify(summary.indexOf("2/4 habits") >= 0)
    }

    function test_desktop_greeting_combined_style_and_interactions() {
        var w = createTemporaryObject(greetingComponent, testCase, {
            variant: "combined",
            weather: { temperature: 21 },
            eventsCount: 3
        })
        verify(w !== null)
        waitForRendering(w)

        var combined = findChild(w, "desktopGreetingCombined")
        verify(combined !== null && combined.visible)
        var headline = findChild(w, "greetingHeadline")
        verify(headline !== null)
        compare(headline.text, "Good morning, Juan")

        var summary = findChild(w, "greetingSummary")
        verify(summary !== null && summary.visible)
        verify(summary.text.indexOf("21°") >= 0)
        verify(summary.text.indexOf("3 events") >= 0)
        verify(summary.text.indexOf("0/4 habits") >= 0)

        var toggleSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "habitToggled" })
        var addSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "habitAdded" })
        var removeSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "habitRemoved" })

        var toggleBtn = findChild(w, "habitToggle-hydrate")
        verify(toggleBtn !== null)
        mouseClick(toggleBtn, toggleBtn.width / 2, toggleBtn.height / 2)
        compare(toggleSpy.count, 1)
        compare(toggleSpy.signalArguments[0][0], "hydrate")

        var addOpen = findChild(w, "habitAddOpen")
        verify(addOpen !== null && addOpen.visible)
        mouseClick(addOpen, addOpen.width / 2, addOpen.height / 2)
        waitForRendering(w)

        var addField = findChild(w, "habitAddField")
        var addSubmit = findChild(w, "habitAddSubmit")
        verify(addField !== null && addField.visible)
        addField.text = "Journal"
        mouseClick(addSubmit, addSubmit.width / 2, addSubmit.height / 2)
        compare(addSpy.count, 1)
        compare(addSpy.signalArguments[0][0], "Journal")

        var removeBtn = findChild(w, "habitRemove-hydrate")
        verify(removeBtn !== null)
        removeBtn.clicked()
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "hydrate")
    }

    function test_desktop_greeting_variants_sample_and_privacy() {
        var w = createTemporaryObject(greetingComponent, testCase, {
            variant: "greeting",
            userName: "",
            previewSample: true
        })
        verify(w !== null)
        waitForRendering(w)
        var onlyBox = findChild(w, "desktopGreetingOnly")
        verify(onlyBox !== null && onlyBox.visible)
        compare(findChild(w, "greetingOnlyHeadline").text, "Good morning, Alex")
        verify(findChild(w, "greetingOnlySummary").visible)

        w.variant = "habits"
        waitForRendering(w)
        var habitsBox = findChild(w, "desktopHabitsOnly")
        verify(habitsBox !== null && habitsBox.visible)
        verify(findChild(w, "habitRow-hydrate") !== null)

        w.privacyMasked = true
        waitForRendering(w)
        verify(!findChild(w, "habitRow-hydrate").visible)

        w.variant = "combined"
        waitForRendering(w)
        verify(!findChild(w, "greetingSummary").visible)
        verify(!findChild(w, "greetingProgressBadge").visible)
    }

    Component {
        id: spyComponent

        SignalSpy {}
    }
}
