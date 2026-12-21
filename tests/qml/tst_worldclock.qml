import QtQuick
import QtTest
import "../../bar/worldclock/worldclock.js" as WorldClock
import "../../bar/widgets"
import "../../kit"

TestCase {
    id: testCase

    name: "WorldClock"
    when: windowShown
    visible: true
    width: 600
    height: 700

    VitrailPalette {
        id: palette
    }

    readonly property var stringsMap: ({
        "panel.widget.worldclock": "World clock",
        "worldclock.addCity": "Add city",
        "worldclock.searchPlaceholder": "Search city or timezone…",
        "worldclock.empty": "No cities added",
        "worldclock.sameTime": "Local",
        "worldclock.today": "Today",
        "worldclock.yesterday": "Yesterday",
        "worldclock.tomorrow": "Tomorrow"
    })

    function tr(key) {
        return testCase.stringsMap[key] !== undefined ? testCase.stringsMap[key] : key
    }

    Component {
        id: worldClockComponent

        DesktopWorldClock {
            width: 340
            strings: testCase.stringsMap
            now: new Date(Date.UTC(2026, 11, 18, 12, 30, 45))
            clockFormat: "24h"
            clockAmPm: true
        }
    }

    Component {
        id: spyComponent

        SignalSpy {}
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function test_parse_cities_defaults_empty_dedup_and_cap() {
        var defs = WorldClock.parseCities("")
        compare(defs.length, 3)
        compare(defs[0].tz, "America/New_York")
        compare(defs[1].tz, "Europe/London")
        compare(defs[2].tz, "Asia/Tokyo")

        var invalid = WorldClock.parseCities("{bad json")
        compare(invalid.length, 3)

        var explicitEmpty = WorldClock.parseCities("[]")
        compare(explicitEmpty, [])

        var raw = [
            { tz: "", label: "Empty" },
            { tz: "America/Mexico_City", label: "   " },
            { tz: "Europe/Madrid", label: "  Madrid  " },
            { tz: "Europe/Madrid", label: "Duplicate" },
            { tz: "Asia/Kolkata", label: "Kolkata" },
            { tz: "Europe/Paris", label: "Paris" },
            { tz: "Australia/Sydney", label: "Sydney" },
            { tz: "Pacific/Auckland", label: "Auckland" },
            { tz: "Africa/Cairo", label: "Cairo" }
        ]
        var parsed = WorldClock.parseCities(JSON.stringify(raw))
        compare(parsed.length, WorldClock.MAX_CITIES)
        compare(parsed[0].tz, "America/Mexico_City")
        compare(parsed[0].label, "Mexico City")
        compare(parsed[1].tz, "Europe/Madrid")
        compare(parsed[1].label, "Madrid")
        compare(parsed[5].tz, "Pacific/Auckland")
    }

    function test_offset_resolution_and_city_time_day_night_delta() {
        compare(WorldClock.offsetOf("America/New_York", ({ "America/New_York": -240 })), -240)
        compare(WorldClock.offsetOf("America/New_York", ({})), -300)
        compare(WorldClock.offsetOf("Asia/Kolkata", null), 330)
        compare(WorldClock.offsetOf("Custom/Unknown", ({})), 0)
        verify(WorldClock.catalogEntry("Europe/Madrid") !== null)
        verify(WorldClock.catalogEntry("Nowhere/City") === null)

        // 2026-12-18 12:30:45 UTC
        var now = new Date(Date.UTC(2026, 11, 18, 12, 30, 45))
        // New York (-300 = -5h): 07:30:45 -> day
        var ny = WorldClock.cityTime(now, -300)
        compare(ny.hours, 7)
        compare(ny.minutes, 30)
        compare(ny.seconds, 45)
        compare(ny.isDay, true)
        compare(ny.icon, "sunny")
        compare(ny.diffMinutes, -300 - (-now.getTimezoneOffset()))

        // Tokyo (+540 = +9h): 21:30:45 -> night
        var tokyo = WorldClock.cityTime(now, 540)
        compare(tokyo.hours, 21)
        compare(tokyo.minutes, 30)
        compare(tokyo.isDay, false)
        compare(tokyo.icon, "bedtime")

        // Day delta checks relative to local calendar date
        var localDay = new Date(2026, 11, 18, 22, 0, 0)
        var plus24h = -localDay.getTimezoneOffset() + 1440
        var minus24h = -localDay.getTimezoneOffset() - 1440
        compare(WorldClock.cityTime(localDay, -localDay.getTimezoneOffset()).dayDelta, 0)
        compare(WorldClock.cityTime(localDay, plus24h).dayDelta, 1)
        compare(WorldClock.cityTime(localDay, minus24h).dayDelta, -1)
    }

    function test_formatting_helpers() {
        var ctMorning = { hours: 7, minutes: 5, seconds: 9, isDay: true, icon: "sunny", dayDelta: 0, diffMinutes: 0 }
        var ctMidnight = { hours: 0, minutes: 3, seconds: 0, isDay: false, icon: "bedtime", dayDelta: -1, diffMinutes: -300 }
        var ctNoon = { hours: 12, minutes: 0, seconds: 45, isDay: true, icon: "sunny", dayDelta: 1, diffMinutes: 330 }
        var ctEvening = { hours: 19, minutes: 45, seconds: 2, isDay: false, icon: "bedtime", dayDelta: 0, diffMinutes: 45 }

        compare(WorldClock.formatTime(ctMorning, "24h", true, false), "07:05")
        compare(WorldClock.formatTime(ctMorning, "24h", true, true), "07:05:09")
        compare(WorldClock.formatTime(ctMorning, "12h", true, false), "7:05 AM")
        compare(WorldClock.formatTime(ctMorning, "12h", false, false), "7:05")
        compare(WorldClock.formatTime(ctMidnight, "12h", true, false), "12:03 AM")
        compare(WorldClock.formatTime(ctNoon, "12h", true, true), "12:00:45 PM")
        compare(WorldClock.formatTime(ctEvening, "12h", true, false), "7:45 PM")

        compare(WorldClock.formatDiff(0, testCase.tr), "Local")
        compare(WorldClock.formatDiff(300, testCase.tr), "+5h")
        compare(WorldClock.formatDiff(-180, testCase.tr), "-3h")
        compare(WorldClock.formatDiff(330, testCase.tr), "+5h 30m")
        compare(WorldClock.formatDiff(-90, testCase.tr), "-1h 30m")
        compare(WorldClock.formatDiff(45, testCase.tr), "+45m")

        compare(WorldClock.formatDayDelta(-1, testCase.tr), "Yesterday")
        compare(WorldClock.formatDayDelta(0, testCase.tr), "Today")
        compare(WorldClock.formatDayDelta(1, testCase.tr), "Tomorrow")
    }

    function test_catalog_filter_add_remove_and_serialize() {
        var list = [{ tz: "America/New_York", label: "New York" }]
        var filtered = WorldClock.filterCatalog("madrid", list)
        compare(filtered.length, 1)
        compare(filtered[0].tz, "Europe/Madrid")

        var excluded = WorldClock.filterCatalog("new york", list)
        compare(excluded.length, 0)

        var added = WorldClock.addCity(list, "Europe/Madrid", "Madrid")
        compare(added.length, 2)
        compare(list.length, 1) // pure

        var dup = WorldClock.addCity(added, "Europe/Madrid", "Dup")
        compare(dup.length, 2)

        var full = added
        var extras = ["Europe/Paris", "Asia/Tokyo", "Asia/Kolkata", "Australia/Sydney", "UTC"]
        for (var i = 0; i < extras.length; i++)
            full = WorldClock.addCity(full, extras[i], "")
        compare(full.length, WorldClock.MAX_CITIES)

        var removed = WorldClock.removeCity(added, "America/New_York")
        compare(removed.length, 1)
        compare(removed[0].tz, "Europe/Madrid")
        compare(WorldClock.serializeCities([]), "[]")
    }

    function test_styles_list_cards_dials_and_options() {
        var cities = JSON.stringify([
            { tz: "America/New_York", label: "New York" },
            { tz: "Asia/Kolkata", label: "Kolkata" },
            { tz: "Asia/Tokyo", label: "Tokyo" }
        ])
        var offsets = ({
            "America/New_York": -300,
            "Asia/Kolkata": 330,
            "Asia/Tokyo": 540
        })

        // 1. List style
        var w = createTemporaryObject(worldClockComponent, testCase, {
            citiesData: cities,
            zoneOffsets: offsets,
            variant: "list",
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true,
            showSeconds: true
        })
        verify(w !== null)
        waitForRendering(w)

        var listBox = findChild(w, "desktopWorldClockList")
        verify(listBox !== null && listBox.visible)
        var nyRow = findChild(w, "worldClockRow-America/New_York")
        verify(nyRow !== null && nyRow.visible)
        var nyTime = findChild(w, "worldClockTime-America/New_York")
        verify(nyTime !== null)
        compare(nyTime.text, "07:30:45")
        compare(nyTime.font.family, "DejaVu Sans")
        compare(nyTime.font.weight, Font.Bold)
        compare(nyTime.font.italic, true)

        var kolkataSub = findChild(w, "worldClockSub-Asia/Kolkata")
        verify(kolkataSub !== null && kolkataSub.visible)
        verify(kolkataSub.text.indexOf("+") >= 0 || kolkataSub.text.indexOf("-") >= 0 || kolkataSub.text.indexOf("Local") >= 0)

        w.showDifference = false
        waitForRendering(w)
        verify(kolkataSub.text.indexOf("h") < 0)

        // 2. Cards style
        w.variant = "cards"
        w.showSeconds = false
        w.clockFormat = "12h"
        waitForRendering(w)
        var cardsBox = findChild(w, "desktopWorldClockCards")
        verify(cardsBox !== null && cardsBox.visible)
        var tokyoCard = findChild(w, "worldClockCard-Asia/Tokyo")
        verify(tokyoCard !== null && tokyoCard.visible)
        var tokyoTime = findChild(w, "worldClockCardTime-Asia/Tokyo")
        verify(tokyoTime !== null)
        compare(tokyoTime.text, "9:30 PM")

        // 3. Dials style
        w.variant = "dials"
        w.showSeconds = true
        waitForRendering(w)
        var dialsBox = findChild(w, "desktopWorldClockDials")
        verify(dialsBox !== null && dialsBox.visible)
        var nyDial = findChild(w, "worldClockDial-America/New_York")
        verify(nyDial !== null && nyDial.visible)
        var secHand = findChild(w, "worldClockSecondHand-America/New_York")
        verify(secHand !== null && secHand.visible)
        w.showSeconds = false
        waitForRendering(w)
        verify(!secHand.visible)

        // 4. Empty state
        w.citiesData = "[]"
        w.variant = "list"
        waitForRendering(w)
        var emptyRow = findChild(w, "worldClockEmpty")
        verify(emptyRow !== null && emptyRow.visible)
    }

    function test_in_widget_picker_transition_search_add_and_remove() {
        var cities = JSON.stringify([
            { tz: "America/New_York", label: "New York" }
        ])
        var w = createTemporaryObject(worldClockComponent, testCase, {
            citiesData: cities,
            zoneOffsets: ({ "America/New_York": -300, "Europe/Madrid": 60 }),
            variant: "list"
        })
        verify(w !== null)
        waitForRendering(w)

        var addSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "cityAdded" })
        var remSpy = createTemporaryObject(spyComponent, testCase, { target: w, signalName: "cityRemoved" })

        var openBtn = findChild(w, "worldClockAddOpen")
        verify(openBtn !== null && openBtn.visible)
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)

        var picker = findChild(w, "worldClockPicker")
        verify(picker !== null)
        tryCompare(picker, "opacity", 1, VitrailTokens.duration("base") + 250)
        compare(w.viewState, "picker")

        var searchField = findChild(w, "worldClockSearchField")
        verify(searchField !== null)
        searchField.text = "madrid"
        waitForRendering(w)

        var madridBtn = findChild(w, "worldClockPick-Europe/Madrid")
        verify(madridBtn !== null && madridBtn.visible)
        mouseClick(madridBtn, madridBtn.width / 2, madridBtn.height / 2)

        compare(addSpy.count, 1)
        compare(addSpy.signalArguments[0][0], "Europe/Madrid")
        compare(addSpy.signalArguments[0][1], "Madrid")
        tryCompare(w, "viewState", "display", VitrailTokens.duration("base") + 250)

        // Back button closes picker
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)
        tryCompare(picker, "opacity", 1, VitrailTokens.duration("base") + 250)
        var backBtn = findChild(w, "worldClockPickerBack")
        verify(backBtn !== null)
        mouseClick(backBtn, backBtn.width / 2, backBtn.height / 2)
        tryCompare(w, "viewState", "display", VitrailTokens.duration("base") + 250)

        // Remove button emits cityRemoved
        var removeBtn = findChild(w, "worldClockRemove-America/New_York")
        verify(removeBtn !== null)
        removeBtn.clicked()
        compare(remSpy.count, 1)
        compare(remSpy.signalArguments[0][0], "America/New_York")
    }
}
