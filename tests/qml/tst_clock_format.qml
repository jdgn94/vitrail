import QtQuick
import QtTest
import "../../kit"
import "../../kit/composed"
import "../../kit/clock.js" as Clock

TestCase {
    id: testCase

    name: "ClockFormat"
    when: windowShown
    visible: true
    width: 700
    height: 700

    VitrailPalette {
        id: palette
    }

    readonly property date sampleAfternoon: new Date(2026, 11, 5, 14, 5, 9)
    readonly property date sampleMidnight: new Date(2026, 11, 5, 0, 5, 0)
    readonly property date sampleNoon: new Date(2026, 11, 5, 12, 30, 0)

    Component {
        id: clockComponent

        VitrailClock {
            width: 320
            height: 220
            now: testCase.sampleAfternoon
            language: "en"
        }
    }

    function collectVisibleTextItems(rootItem, out) {
        if (!rootItem || !rootItem.visible)
            return
        if (typeof rootItem.text === "string" && rootItem.font !== undefined)
            out.push(rootItem)
        var kids = rootItem.children || []
        for (var i = 0; i < kids.length; i++)
            collectVisibleTextItems(kids[i], out)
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

    function test_time_format_normalization() {
        compare(Clock.timeFormat("24h"), "24h")
        compare(Clock.timeFormat("12h"), "12h")
        compare(Clock.timeFormat("unknown"), "24h")
        compare(Clock.timeFormat(""), "24h")
        compare(Clock.timeFormat(null), "24h")
        compare(Clock.timeFormat(undefined), "24h")
    }

    function test_format_time() {
        compare(Clock.formatTime(sampleAfternoon, "24h", true), "14:05")
        compare(Clock.formatTime(sampleAfternoon, "24h", false), "14:05")
        compare(Clock.formatTime(sampleAfternoon, "12h", true), "2:05 PM")
        compare(Clock.formatTime(sampleAfternoon, "12h", false), "2:05")

        compare(Clock.formatTime(sampleMidnight, "24h", true), "00:05")
        compare(Clock.formatTime(sampleMidnight, "12h", true), "12:05 AM")
        compare(Clock.formatTime(sampleMidnight, "12h", false), "12:05")

        compare(Clock.formatTime(sampleNoon, "12h", true), "12:30 PM")
        compare(Clock.formatTime(sampleNoon, "12h", false), "12:30")
    }

    function test_format_bar_time() {
        compare(Clock.formatBarTime(sampleAfternoon, "24h", true, false), "14:05")
        compare(Clock.formatBarTime(sampleAfternoon, "12h", true, false), "2:05 PM")
        compare(Clock.formatBarTime(sampleAfternoon, "12h", false, false), "2:05")

        compare(Clock.formatBarTime(sampleAfternoon, "24h", true, true), "14\n05")
        compare(Clock.formatBarTime(sampleAfternoon, "12h", true, true), "02\n05\nPM")
        compare(Clock.formatBarTime(sampleAfternoon, "12h", false, true), "02\n05")
    }

    function test_format_date() {
        var d = new Date(2026, 11, 5, 14, 5, 0)
        compare(Clock.formatDate(d, "iso", "en"), "2026-12-05")
        compare(Clock.formatDate(d, "numeric", "en"), "05/12/2026")

        var rawLong = d.toLocaleDateString(Qt.locale("en"), "dddd d MMMM yyyy")
        var expectedLong = rawLong.charAt(0).toUpperCase() + rawLong.slice(1)
        compare(Clock.formatDate(d, "long", "en"), expectedLong)

        var shortDate = Clock.formatDate(d, "short", "en")
        verify(shortDate.length > 0)
        verify(shortDate.length < expectedLong.length)
        verify(shortDate.indexOf("5") !== -1)

        compare(Clock.formatDate(d, "invalid", "en"), expectedLong)
        compare(Clock.formatDate(d, "", "en"), expectedLong)
    }

    function test_widget_styles_and_modes() {
        compare(Clock.stylesForMode("digital"), ["full", "compact", "minimal", "stacked", "overlap", "pill", "oval", "split", "editorial", "card"])
        compare(Clock.stylesForMode("analog"), ["analogClassic", "analogClassicMinimal", "analogModern", "analogMinimal"])

        compare(Clock.widgetStyle("full"), "full")
        compare(Clock.widgetStyle("analogModern"), "analogModern")
        compare(Clock.widgetStyle("unknown"), "full")
        compare(Clock.widgetStyle(""), "full")

        compare(Clock.isAnalog("full"), false)
        compare(Clock.isAnalog("stacked"), false)
        compare(Clock.isAnalog("overlap"), false)
        compare(Clock.isAnalog("pill"), false)
        compare(Clock.isAnalog("analogClassic"), true)
        compare(Clock.isAnalog("analogClassicMinimal"), true)
        compare(Clock.isAnalog("analogModern"), true)
        compare(Clock.isAnalog("analogMinimal"), true)

        compare(Clock.modeOf("analogModern"), "analog")
        compare(Clock.modeOf("compact"), "digital")

        compare(Clock.defaultStyleForMode("analog"), "analogClassic")
        compare(Clock.defaultStyleForMode("digital"), "full")

        var bgKeys = ["none", "circle", "filled", "squircle", "cookie", "clover", "flower", "sunny", "gem"]
        for (var i = 0; i < bgKeys.length; i++)
            compare(Clock.analogBackground(bgKeys[i]), bgKeys[i])
        compare(Clock.analogBackground("invalid"), "circle")
        compare(Clock.analogBackground(""), "circle")

        var handKeys = ["classic", "material", "needle", "lollipop", "minimal"]
        for (var j = 0; j < handKeys.length; j++)
            compare(Clock.analogHands(handKeys[j]), handKeys[j])
        compare(Clock.analogHands("invalid"), "classic")
        compare(Clock.analogHands(""), "classic")
    }

    function test_hand_angles() {
        var angles = Clock.handAngles(new Date(2026, 11, 5, 3, 15, 30))
        compare(angles.second, 180)
        compare(angles.minute, 93)
        compare(angles.hour, 97.75)
    }

    function test_vitrail_clock_digital_full() {
        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "full",
            timeFormat: "12h",
            showAmPm: true,
            dateFormat: "iso"
        })
        verify(clock !== null)

        var timeLabel = findChild(clock, "dashboardClock")
        var dateLabel = findChild(clock, "dashboardClockDate")
        verify(timeLabel !== null)
        verify(dateLabel !== null)
        verify(timeLabel.visible)
        verify(dateLabel.visible)
        compare(timeLabel.text, "2:05 PM")
        compare(dateLabel.text, "2026-12-05")

        clock.showAmPm = false
        compare(timeLabel.text, "2:05")
    }

    function test_vitrail_clock_digital_stacked() {
        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "stacked",
            timeFormat: "12h",
            showAmPm: true,
            dateFormat: "iso"
        })
        verify(clock !== null)

        var timeLabel = findChild(clock, "dashboardClock")
        verify(timeLabel !== null)
        verify(timeLabel.visible)
        compare(timeLabel.text, "02\n05")

        var texts = []
        collectVisibleTextItems(clock, texts)
        var periodLabels = texts.filter(function(item) {
            return item !== timeLabel && (item.text === "AM" || item.text === "PM")
        })
        compare(periodLabels.length, 1)
        compare(periodLabels[0].text, "PM")

        clock.showAmPm = false
        texts = []
        collectVisibleTextItems(clock, texts)
        periodLabels = texts.filter(function(item) {
            return item !== timeLabel && (item.text === "AM" || item.text === "PM")
        })
        compare(periodLabels.length, 0)

        clock.timeFormat = "24h"
        compare(timeLabel.text, "14\n05")
    }

    function test_vitrail_clock_analog_styles() {
        var classic = createTemporaryObject(clockComponent, testCase, {
            variant: "analogClassic",
            dateFormat: "iso"
        })
        verify(classic !== null)
        verify(findChild(classic, "analogClockFace") !== null)
        compare(findChild(classic, "dashboardClock").visible, false)
        compare(findChild(classic, "dashboardClockDate").visible, true)

        var modern = createTemporaryObject(clockComponent, testCase, {
            variant: "analogModern",
            dateFormat: "iso"
        })
        verify(modern !== null)
        verify(findChild(modern, "analogClockFace") !== null)
        compare(findChild(modern, "dashboardClock").visible, false)

        var minimal = createTemporaryObject(clockComponent, testCase, {
            variant: "analogMinimal",
            dateFormat: "iso"
        })
        verify(minimal !== null)
        verify(findChild(minimal, "analogClockFace") !== null)
        compare(findChild(minimal, "dashboardClock").visible, false)
        compare(findChild(minimal, "dashboardClockDate").visible, false)
    }

    function test_vitrail_clock_typography_digital_and_analog() {
        var digital = createTemporaryObject(clockComponent, testCase, {
            variant: "full",
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(digital !== null)
        var dTime = findChild(digital, "dashboardClock")
        var dDate = findChild(digital, "dashboardClockDate")
        compare(dTime.font.family, "DejaVu Sans")
        compare(dTime.font.weight, Font.Bold)
        compare(dTime.font.italic, true)
        compare(dDate.font.family, "DejaVu Sans")
        compare(dDate.font.weight, Font.Bold)
        compare(dDate.font.italic, true)

        var analog = createTemporaryObject(clockComponent, testCase, {
            variant: "analogClassic",
            dateFormat: "iso",
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(analog !== null)
        var aDate = findChild(analog, "dashboardClockDate")
        verify(aDate !== null)
        verify(aDate.visible)
        compare(aDate.font.family, "DejaVu Sans")
        compare(aDate.font.weight, Font.Bold)
        compare(aDate.font.italic, true)

        var face = findChild(analog, "analogClockFace")
        verify(face !== null)
        var numeralLabels = []
        collectVisibleTextItems(face, numeralLabels)
        verify(numeralLabels.length > 0)
        for (var i = 0; i < numeralLabels.length; i++) {
            compare(numeralLabels[i].font.family, "DejaVu Sans")
            compare(numeralLabels[i].font.weight, Font.Bold)
            compare(numeralLabels[i].font.italic, true)
        }
    }

    function test_analog_classic_has_all_twelve_numerals_and_no_ticks() {
        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "analogClassic",
            showAmPm: false
        })
        verify(clock !== null)

        var face = findChild(clock, "analogClockFace")
        verify(face !== null)
        verify(face.numeralValues !== undefined)
        compare(face.numeralValues.length, 12)
        compare(face.tickCount, 0)

        var texts = []
        collectVisibleTextItems(face, texts)
        var values = texts.map(function(item) { return item.text })
        compare(values.length, 12)
        for (var h = 1; h <= 12; h++)
            verify(values.indexOf(String(h)) !== -1)
    }

    function test_analog_classic_minimal_has_cardinal_numerals_and_other_ticks() {
        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "analogClassicMinimal",
            showAmPm: false
        })
        verify(clock !== null)

        var face = findChild(clock, "analogClockFace")
        verify(face !== null)
        compare(face.tickCount, 8)

        var texts = []
        collectVisibleTextItems(face, texts)
        var values = texts.map(function(item) { return item.text })
        compare(values.length, 4)
        compare(values.indexOf("12") !== -1, true)
        compare(values.indexOf("3") !== -1, true)
        compare(values.indexOf("6") !== -1, true)
        compare(values.indexOf("9") !== -1, true)
    }

    function test_analog_backgrounds_and_hands_options() {
        var backgrounds = ["none", "circle", "filled", "squircle", "cookie", "clover", "flower", "sunny", "gem"]
        var handsList = ["classic", "material", "needle", "lollipop", "minimal"]

        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "analogModern",
            showAmPm: false
        })
        verify(clock !== null)
        var face = findChild(clock, "analogClockFace")
        verify(face !== null)

        for (var i = 0; i < backgrounds.length; i++) {
            clock.analogBackground = backgrounds[i]
            compare(face.resolvedBackground, backgrounds[i])
        }

        for (var j = 0; j < handsList.length; j++) {
            clock.analogHands = handsList[j]
            compare(face.resolvedHands, handsList[j])
        }

        clock.analogHands = "material"
        var secondDot = findChild(face, "analogMaterialSecondDot")
        verify(secondDot !== null)
        compare(secondDot.visible, true)
    }

    function test_material_and_expressive_digital_layouts() {
        var styles = ["overlap", "pill", "oval", "split", "editorial", "card"]
        var shaped = { overlap: true, pill: true, oval: true, card: true }

        for (var i = 0; i < styles.length; i++) {
            var styleName = styles[i]
            var clock = createTemporaryObject(clockComponent, testCase, {
                variant: styleName,
                timeFormat: "12h",
                showAmPm: true,
                dateFormat: "iso",
                fontFamily: "DejaVu Sans",
                fontWeight: "bold",
                italic: true
            })
            verify(clock !== null)
            compare(clock.resolvedStyle, styleName)

            var timeLabel = findChild(clock, "dashboardClock")
            var dateLabel = findChild(clock, "dashboardClockDate")
            verify(timeLabel !== null)
            verify(dateLabel !== null)
            verify(timeLabel.visible)
            verify(dateLabel.visible)

            compare(timeLabel.font.family, "DejaVu Sans")
            compare(timeLabel.font.weight, Font.Bold)
            compare(timeLabel.font.italic, true)
            compare(dateLabel.font.family, "DejaVu Sans")
            compare(dateLabel.font.weight, Font.Bold)
            compare(dateLabel.font.italic, true)

            if (shaped[styleName])
                verify(clock.implicitWidth > 0 && clock.implicitHeight > 0)

            var texts = []
            collectVisibleTextItems(clock, texts)
            var hasPm = texts.some(function(item) { return item.text.indexOf("PM") !== -1 })
            verify(hasPm)

            clock.showAmPm = false
            texts = []
            collectVisibleTextItems(clock, texts)
            var hasPeriod = texts.some(function(item) {
                return item.text.indexOf("AM") !== -1 || item.text.indexOf("PM") !== -1
            })
            compare(hasPeriod, false)
        }
    }

    function test_custom_date_format() {
        var d = new Date(2026, 11, 5, 14, 5, 0)
        compare(Clock.dateFormat("custom"), "custom")
        compare(Clock.formatDate(d, "custom", "en", "yyyy/MM/dd"), "2026/12/05")
        compare(Clock.formatDate(d, "custom", "en", "dd-MM-yy"), "05-12-26")
        compare(Clock.formatDate(d, "custom", "en", "dd.MM.yyyy"), "05.12.2026")
        compare(Clock.formatDate(d, "custom", "en", "dd 'of' MM yyyy"), "05 of 12 2026")
        compare(Clock.formatDate(d, "custom", "en", ""), Clock.formatDate(d, "long", "en"))
        compare(Clock.formatDate(d, "custom", "en", "   "), Clock.formatDate(d, "long", "en"))
    }

    function test_vitrail_clock_custom_date_and_overlap_geometry() {
        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "full",
            dateFormat: "custom",
            dateFormatCustom: "dd.MM.yyyy"
        })
        verify(clock !== null)

        var dateLabel = findChild(clock, "dashboardClockDate")
        verify(dateLabel !== null)
        compare(dateLabel.text, "05.12.2026")

        clock.dateFormatCustom = "yyyy/MM/dd"
        compare(dateLabel.text, "2026/12/05")

        var overlap = createTemporaryObject(clockComponent, testCase, {
            variant: "overlap",
            timeFormat: "12h",
            showAmPm: true
        })
        verify(overlap !== null)

        var overlapHours = findChild(overlap, "overlapClockHours")
        var overlapMinutes = findChild(overlap, "dashboardClock")
        verify(overlapHours !== null)
        verify(overlapMinutes !== null)
        verify(overlapMinutes.y < overlapHours.y + overlapHours.height * 0.5)
    }

    function test_clock_background_opacity_edge_margin_date_and_seconds() {
        compare(Clock.clampOpacity(0.4), 0.4)
        compare(Clock.clampOpacity(-1), 0)
        compare(Clock.clampOpacity(2), 1)
        compare(Clock.clampMargin(0.5), 0.5)
        compare(Clock.clampMargin(-0.5), 0)
        compare(Clock.clampMargin(2), 1)
        verify(Clock.analogNumeralInset(1.0, true) > Clock.analogNumeralInset(0.0, true))
        verify(Clock.analogTickInset(1.0) > Clock.analogTickInset(0.0))

        var clock = createTemporaryObject(clockComponent, testCase, {
            variant: "analogClassic",
            analogBackground: "cookie",
            analogHands: "material",
            showAmPm: false
        })
        verify(clock !== null)
        var face = findChild(clock, "analogClockFace")
        verify(face !== null)

        compare(clock.resolvedBgOpacity, 1)
        compare(face.resolvedBgOpacity, 1)

        clock.backgroundOpacity = 0.35
        compare(face.resolvedBgOpacity, 0.35)

        clock.edgeMargin = 0.0
        var insetLow = face.resolvedNumeralInsetAll
        clock.edgeMargin = 1.0
        var insetHigh = face.resolvedNumeralInsetAll
        verify(insetHigh > insetLow)

        var dateLabel = findChild(clock, "dashboardClockDate")
        verify(dateLabel !== null)
        compare(dateLabel.visible, true)
        clock.showDate = false
        compare(dateLabel.visible, false)
        clock.showDate = true
        compare(dateLabel.visible, true)

        var secondDot = findChild(face, "analogMaterialSecondDot")
        verify(secondDot !== null)
        compare(secondDot.visible, true)
        clock.showSeconds = false
        compare(secondDot.visible, false)
        clock.showSeconds = true
        compare(secondDot.visible, true)

        var pill = createTemporaryObject(clockComponent, testCase, {
            variant: "pill",
            backgroundOpacity: 0.25,
            showDate: false
        })
        verify(pill !== null)
        compare(pill.resolvedBgOpacity, 0.25)
        compare(findChild(pill, "dashboardClockDate").visible, false)
    }
}
