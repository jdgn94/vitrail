import QtQuick
import QtTest
import "../../bar/widgets"
import "../../bar/notes"
import "../../bar/resources/resources.js" as Resources
import "../../bar/netusage/netusage.js" as Net
import "../../bar/layouts.js" as Layouts
import "../../kit"

// The desktop host (bar/widgets/DesktopWidget.qml) resolves a placed widget's
// typography (bar/layouts.js) into the real component: the family, weight and
// italic reach every VitrailText it draws, and empty values keep the variant's
// own look.
TestCase {
    id: testCase

    name: "DesktopWidgetTypography"
    when: windowShown
    visible: true
    width: 700
    height: 700

    VitrailPalette {
        id: palette
    }

    SignalSpy { id: diskOpenSpy; signalName: "diskOpenRequested" }
    SignalSpy { id: diskMountSpy; signalName: "diskMountRequested" }
    SignalSpy { id: diskUnmountSpy; signalName: "diskUnmountRequested" }
    SignalSpy { id: diskRefreshSpy; signalName: "disksRefreshRequested" }
    SignalSpy { id: marketRefreshSpy; signalName: "marketRefreshRequested" }
    SignalSpy { id: marketCurrencySpy; signalName: "marketCurrencyRequested" }
    SignalSpy { id: containerActionSpy; signalName: "containerActionRequested" }
    SignalSpy { id: containersRefreshSpy; signalName: "containersRefreshRequested" }

    readonly property var weather: ({
        location: { name: "Madrid" },
        units: { temperature: "°C", humidity: "%", wind: "km/h" },
        current: { temperature: 18, humidity: 60, wind: 10, condition: "Clear sky" },
        daily: [
            { date: "2026-11-06", high: 20, low: 9, condition: "Overcast" }
        ]
    })

    Component {
        id: clockHost

        DesktopWidget {
            width: 320
            height: 120
            widgetId: "clock"
            now: new Date(2026, 10, 6, 14, 5)
        }
    }

    Component {
        id: notesWidget

        QuickNotes {
            width: 320
            height: 200
            text: '["one note","second note"]'
            strings: ({})
        }
    }

    Component {
        id: weatherHost

        DesktopWidget {
            width: 320
            height: 240
            widgetId: "weather"
            weather: testCase.weather
        }
    }

    Component {
        id: resourcesHost

        DesktopWidget {
            width: 360
            height: 360
            widgetId: "resources"
            readings: Resources.sampleSnapshot()
            resourcesHistory: Resources.sampleHistory()
        }
    }

    Component {
        id: devicesHost

        DesktopWidget {
            width: 320
            height: 320
            widgetId: "devices"
            mainBattery: ({ present: true, percentage: 82, state: "discharging", timeToEmpty: 270 })
            peripheralsSnapshot: ({
                devices: [
                    { name: "MX Master 3S", kind: "mouse", percentage: 64, state: "discharging", timeToEmpty: 0 }
                ],
                lowest: null,
                error: null
            })
        }
    }

    Component {
        id: healthHost

        DesktopWidget {
            width: 320
            height: 260
            widgetId: "health"
            healthSnapshot: ({
                problems: [
                    { id: "service-user:a.service", severity: "warning", title: "a.service", detail: "Alpha", fix: null, logs: null }
                ],
                count: 1,
                uptime: 18420,
                checkedAt: "2026-12-21T10:00:00Z",
                error: null
            })
            updatesSnapshot: ({
                total: 2,
                official: [{ name: "linux", from: "1", to: "2" }],
                aur: [{ name: "paru", from: "1", to: "2" }],
                flatpak: [],
                errors: {},
                commands: { official: ["sudo", "pacman", "-Syu"] }
            })
        }
    }

    Component {
        id: netusageHost

        DesktopWidget {
            width: 340
            height: 220
            widgetId: "netusage"
            now: new Date(2026, 11, 21)
            readings: Net.sampleSnapshot(new Date(2026, 11, 21))
            resourcesHistory: Net.sampleHistory()
            netusageUnits: "decimal"
            vpnOn: true
        }
    }

    Component {
        id: disksHost

        DesktopWidget {
            width: 340
            height: 260
            widgetId: "disks"
            readings: ({ disk: { total: 512000000000, used: 210000000000, free: 302000000000 } })
            disksSnapshot: ({
                devices: [
                    { name: "/dev/sdb1", label: "Games", size: 1024000000000, used: 512000000000, free: 512000000000, mounted: true, mountpoint: "/mnt/games", internal: true, removable: false },
                    { name: "/dev/sdc1", label: "USB", size: 128000000000, used: null, free: null, mounted: false, mountpoint: "", internal: false, removable: true }
                ],
                total: 2
            })
        }
    }

    Component {
        id: marketHost

        DesktopWidget {
            width: 340
            height: 260
            widgetId: "market"
            marketSymbols: '["bitcoin","ethereum"]'
            marketCurrency: "eur"
            marketSnapshot: ({
                currency: "eur",
                fetchedAt: 1000000,
                cached: false,
                error: null,
                prices: [
                    { id: "bitcoin", symbol: "btc", name: "Bitcoin", price: 82450.25, change24hPercent: 2.45, sparkline: [80000, 81000, 82450] },
                    { id: "ethereum", symbol: "eth", name: "Ethereum", price: 2940.80, change24hPercent: -1.12, sparkline: [3000, 2970, 2940.8] }
                ]
            })
        }
    }

    Component {
        id: containersHost

        DesktopWidget {
            width: 340
            height: 260
            widgetId: "containers"
            containersPinned: '["redis"]'
            containersSnapshot: ({
                engine: "docker",
                containers: [
                    { id: "c1", name: "postgres", image: "postgres:16", state: "running", health: "healthy", status: "Up 3 hours" },
                    { id: "c2", name: "redis", image: "redis:7-alpine", state: "exited", health: "", status: "Exited (0)" }
                ],
                error: null
            })
        }
    }

    Component {
        id: imageHost

        DesktopWidget {
            width: 380
            height: 240
            widgetId: "image"
            style: "contain"
            imageSource: ""
        }
    }

    Component {
        id: greetingHost

        DesktopWidget {
            width: 340
            height: 260
            widgetId: "greeting"
            now: new Date(2026, 11, 18, 9, 30)
            userName: "Juan"
            greetingDisplayName: "Alex"
            weather: testCase.weather
        }
    }

    Component {
        id: countdownHost

        DesktopWidget {
            width: 320
            height: 240
            widgetId: "countdown"
            now: new Date(2026, 11, 18, 10, 0)
            countdownEvents: JSON.stringify([
                { id: "launch", title: "v2.0 Launch", target: "2026-12-25", created: "2026-12-10", icon: "auto_awesome" }
            ])
        }
    }

    Component {
        id: worldClockHost

        DesktopWidget {
            width: 340
            height: 260
            widgetId: "worldclock"
            now: new Date(Date.UTC(2026, 11, 18, 12, 30, 45))
            worldClockCities: JSON.stringify([
                { tz: "America/New_York", label: "New York" }
            ])
            worldClockOffsets: ({ "America/New_York": -300, "Europe/Madrid": 60 })
        }
    }

    Component {
        id: unmappedHost

        DesktopWidget {
            width: 0
            height: 0
            now: new Date(2026, 10, 6, 14, 5)
            weather: testCase.weather
        }
    }

    Component {
        id: visualizerHost

        DesktopWidget {
            width: 1200
            height: 240
            customWidth: 1200
            customHeight: 240
            widgetId: "visualizer"
            visualiserValues: [25, 50, 75, 100]
            audioPlaying: true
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

    function test_the_clock_text_takes_the_family_weight_and_italic() {
        var host = createTemporaryObject(clockHost, testCase, {
            fontFamily: "DejaVu Sans", fontWeight: "bold", italic: true
        })
        verify(host !== null)
        var time = findChild(host, "dashboardClock")
        verify(time !== null)
        compare(time.font.family, "DejaVu Sans")
        compare(time.font.weight, Font.Bold)
        compare(time.font.italic, true)
        var date = findChild(host, "dashboardClockDate")
        compare(date.font.family, "DejaVu Sans")
        compare(date.font.weight, Font.Bold)
        compare(date.font.italic, true)
    }

    function test_empty_typography_keeps_the_variant_look() {
        var host = createTemporaryObject(clockHost, testCase, {})
        var time = findChild(host, "dashboardClock")
        compare(time.font.family, VitrailTokens.fontFamily)
        compare(time.font.weight, VitrailStyle.resolve("text", "display").weight)
        compare(time.font.italic, false)
    }

    function test_the_notes_lines_take_the_override() {
        var host = createTemporaryObject(notesWidget, testCase, {
            fontFamily: "DejaVu Sans", fontWeight: "medium", italic: true
        })
        var note = findChild(host, "quickNote0")
        verify(note !== null)
        compare(note.text, "one note")
        compare(note.font.family, "DejaVu Sans")
        compare(note.font.weight, Font.Medium)
        compare(note.font.italic, true)
    }

    function test_a_forecast_delegate_takes_the_override_too() {
        var host = createTemporaryObject(weatherHost, testCase, {
            fontFamily: "DejaVu Sans", fontWeight: "regular", italic: true
        })
        var temperature = findChild(host, "dashboardWeatherTemperature")
        compare(temperature.font.family, "DejaVu Sans")
        compare(temperature.font.weight, Font.Normal)
        compare(temperature.font.italic, true)
        var day = findChild(host, "dashboardWeatherDayCondition0")
        verify(day !== null)
        compare(day.font.family, "DejaVu Sans")
        compare(day.font.weight, Font.Normal)
        compare(day.font.italic, true)
    }

    function test_the_image_widget_loads_with_its_variant() {
        var host = createTemporaryObject(imageHost, testCase, {
            style: "polaroid",
            imagePhotoPath: "/tmp/sunset_view.png",
            imageFitMode: "contain",
            imageRotationSeconds: 300,
            imageCaption: "Alps",
            bgOpacity: 0.75,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)
        var image = findChild(host, "desktopImage")
        verify(image !== null)
        compare(image.effectiveStyle, "polaroid")
        compare(image.effectiveFit, "contain")
        compare(image.rotationSeconds, 300)
        compare(image.resolvedCaption, "Alps")
        compare(image.bgOpacity, 0.75)
        var cap = findChild(image, "photoFrameCaption")
        verify(cap !== null && cap.visible)
        compare(cap.text, "Alps")
        compare(cap.font.family, "DejaVu Sans")
        compare(cap.font.weight, Font.Bold)
        compare(cap.font.italic, true)

        host.style = "circle"
        waitForRendering(host)
        compare(image.effectiveStyle, "circle")
        compare(image.squareShape, true)

        host.style = "cookie"
        waitForRendering(host)
        compare(image.effectiveStyle, "cookie")
        compare(image.shapeKey, "cookie9")
    }

    function test_the_document_typography_reaches_the_host() {
        var text = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "clock", x: 0.2, y: 0.2,
                                font: "DejaVu Sans", weight: "bold", italic: true }]
                }
            }
        })
        var placed = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(placed.length, 1)
        var host = createTemporaryObject(clockHost, testCase, {
            fontFamily: placed[0].font,
            fontWeight: placed[0].weight,
            italic: placed[0].italic
        })
        var time = findChild(host, "dashboardClock")
        compare(time.font.family, "DejaVu Sans")
        compare(time.font.weight, Font.Bold)
        compare(time.font.italic, true)
    }

    function test_clock_inherits_global_defaults_and_allows_widget_overrides() {
        var host = createTemporaryObject(clockHost, testCase, {
            clockWidgetStyle: "full",
            clockFormat: "12h",
            clockAmPm: true,
            dateFormat: "iso",
            clockFont: "DejaVu Sans",
            clockWeight: "medium",
            clockItalic: true
        })
        verify(host !== null)
        var time = findChild(host, "dashboardClock")
        var date = findChild(host, "dashboardClockDate")
        verify(time !== null)
        verify(date !== null)
        compare(time.text, "2:05 PM")
        compare(date.text, "2026-11-06")
        compare(time.font.family, "DejaVu Sans")
        compare(time.font.weight, Font.Medium)
        compare(time.font.italic, true)

        // Switching global default to an analog style renders the analog dial.
        host.clockWidgetStyle = "analogClassic"
        host.clockAnalogBg = "cookie"
        host.clockAnalogHands = "material"
        var dial = findChild(host, "analogClockFace")
        verify(dial !== null)
        compare(dial.resolvedBackground, "cookie")
        compare(dial.resolvedHands, "material")
        compare(time.visible, false)

        // Per-widget style, fontFamily and fontWeight override global defaults.
        host.style = "full"
        host.fontFamily = "Inter"
        host.fontWeight = "bold"
        compare(time.visible, true)
        compare(time.font.family, "Inter")
        compare(time.font.weight, Font.Bold)
        compare(time.font.italic, true)

        // Custom date format reaches the desktop clock widget.
        host.dateFormat = "custom"
        host.dateFormatCustom = "dd.MM.yyyy"
        compare(date.text, "06.11.2026")
    }

    function test_notes_checklist_sticky_and_signals() {
        var host = createTemporaryObject(notesWidget, testCase, {
            framed: true,
            style: "checklist",
            text: '[{"text":"Done task","done":true},{"text":"Open task","done":false}]',
            bgOpacity: 0.8,
            showCounter: true
        })
        verify(host !== null)
        waitForRendering(host)

        compare(host.isChecklist, true)
        compare(host.showFrame, true)
        var counter = findChild(host, "quickNotesCounter")
        verify(counter !== null && counter.visible)
        compare(counter.text, "1/2")

        var check0 = findChild(host, "quickNoteCheck0")
        var check1 = findChild(host, "quickNoteCheck1")
        var clearBtn = findChild(host, "quickNotesClearDone")
        verify(check0 !== null && check0.visible)
        verify(check1 !== null && check1.visible)
        verify(clearBtn !== null && clearBtn.visible)
        compare(findChild(host, "quickNote0").font.strikeout, true)
        compare(findChild(host, "quickNote1").font.strikeout, false)

        var toggledIndex = -1
        var clearedCount = 0
        host.noteToggled.connect(function (idx) { toggledIndex = idx })
        host.completedCleared.connect(function () { clearedCount++ })

        mouseClick(check1, check1.width / 2, check1.height / 2)
        compare(toggledIndex, 1)

        mouseClick(clearBtn, clearBtn.width / 2, clearBtn.height / 2)
        compare(clearedCount, 1)

        // Sticky style & tone
        host.style = "sticky"
        host.stickyTone = "info"
        waitForRendering(host)
        compare(host.isSticky, true)
        compare(host.showFrame, true)
        compare(counter.text, "2")
        verify(!clearBtn.visible)
    }

    function test_cold_start_unmapped_widgets_compute_implicit_size() {
        var ids = ["clock", "pomodoro", "weather"]
        for (var i = 0; i < ids.length; i++) {
            var host = createTemporaryObject(unmappedHost, testCase, { widgetId: ids[i] })
            verify(host !== null, "host should instantiate for " + ids[i])
            verify(host.preferredWidth > 0, ids[i] + " preferredWidth > 0, got " + host.preferredWidth)
            verify(host.implicitWidth > 0, ids[i] + " implicitWidth > 0, got " + host.implicitWidth)
            verify(host.implicitHeight > 0, ids[i] + " implicitHeight > 0, got " + host.implicitHeight)
            var measuredHeight = host.implicitHeight
            host.width = host.preferredWidth
            compare(host.implicitHeight, measuredHeight,
                    ids[i] + " cold-start implicitHeight must match mapped preferredWidth height")
        }
    }

    function test_greeting_widget_hosts_and_relays_habit_signals() {
        var host = createTemporaryObject(greetingHost, testCase, {})
        verify(host !== null)
        waitForRendering(host)
        var headline = findChild(host, "greetingHeadline")
        verify(headline !== null)
        compare(headline.text, "greeting.withName")

        var toggledId = ""
        var addedLabel = ""
        var removedId = ""
        host.habitToggled.connect(function (id) { toggledId = id })
        host.habitAdded.connect(function (label) { addedLabel = label })
        host.habitRemoved.connect(function (id) { removedId = id })

        var toggleBtn = findChild(host, "habitToggle-hydrate")
        verify(toggleBtn !== null)
        mouseClick(toggleBtn, toggleBtn.width / 2, toggleBtn.height / 2)
        compare(toggledId, "hydrate")

        var removeBtn = findChild(host, "habitRemove-hydrate")
        verify(removeBtn !== null)
        removeBtn.clicked()
        compare(removedId, "hydrate")
    }

    function test_countdown_widget_hosts_and_relays_signals() {
        var host = createTemporaryObject(countdownHost, testCase, {
            fontFamily: "DejaVu Sans", fontWeight: "bold", italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        var title = findChild(host, "countdownFeaturedTitle")
        verify(title !== null)
        compare(title.text, "v2.0 Launch")
        compare(title.font.family, "DejaVu Sans")
        compare(title.font.weight, Font.Bold)
        compare(title.font.italic, true)

        var addedTitle = ""
        var addedTarget = ""
        var addedIcon = ""
        var addedAlarm = true
        var removedId = ""
        host.countdownAdded.connect(function (t, target, icon, alarm) {
            addedTitle = t
            addedTarget = target
            addedIcon = icon
            addedAlarm = alarm
        })
        host.countdownRemoved.connect(function (id) { removedId = id })

        var openBtn = findChild(host, "countdownAddOpen")
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)
        var form = findChild(host, "countdownAddForm")
        verify(form !== null)
        tryCompare(form, "opacity", 1, VitrailTokens.duration("base") + 250)
        var titleField = findChild(host, "countdownTitleField")
        var alarmSwitch = findChild(host, "countdownAlarmSwitch")
        var submitBtn = findChild(host, "countdownAddSubmit")
        verify(alarmSwitch !== null)
        mouseClick(alarmSwitch, alarmSwitch.width / 2, alarmSwitch.height / 2)
        titleField.text = "Summit"
        waitForRendering(host)
        mouseClick(submitBtn, submitBtn.width / 2, submitBtn.height / 2)
        compare(addedTitle, "Summit")
        compare(addedTarget, "2026-12-25")
        compare(addedIcon, "flag")
        compare(addedAlarm, false)

        var removeBtn = findChild(host, "countdownRemove-launch")
        verify(removeBtn !== null)
        removeBtn.clicked()
        compare(removedId, "launch")
    }

    function test_worldclock_widget_hosts_and_relays_signals() {
        var host = createTemporaryObject(worldClockHost, testCase, {
            fontFamily: "DejaVu Sans", fontWeight: "bold", italic: true, showSeconds: true
        })
        verify(host !== null)
        waitForRendering(host)

        var nyTime = findChild(host, "worldClockTime-America/New_York")
        verify(nyTime !== null)
        compare(nyTime.text, "07:30:45")
        compare(nyTime.font.family, "DejaVu Sans")
        compare(nyTime.font.weight, Font.Bold)
        compare(nyTime.font.italic, true)

        var addedTz = ""
        var addedLabel = ""
        var removedTz = ""
        host.worldClockCityAdded.connect(function (tz, label) {
            addedTz = tz
            addedLabel = label
        })
        host.worldClockCityRemoved.connect(function (tz) { removedTz = tz })

        var openBtn = findChild(host, "worldClockAddOpen")
        verify(openBtn !== null)
        mouseClick(openBtn, openBtn.width / 2, openBtn.height / 2)
        var picker = findChild(host, "worldClockPicker")
        verify(picker !== null)
        tryCompare(picker, "opacity", 1, VitrailTokens.duration("base") + 250)

        var searchField = findChild(host, "worldClockSearchField")
        searchField.text = "madrid"
        waitForRendering(host)
        var madridBtn = findChild(host, "worldClockPick-Europe/Madrid")
        verify(madridBtn !== null)
        mouseClick(madridBtn, madridBtn.width / 2, madridBtn.height / 2)
        compare(addedTz, "Europe/Madrid")
        compare(addedLabel, "Madrid")

        var removeBtn = findChild(host, "worldClockRemove-America/New_York")
        verify(removeBtn !== null)
        removeBtn.clicked()
        compare(removedTz, "America/New_York")
    }

    function test_weather_widget_hosts_styles_and_options() {
        var host = createTemporaryObject(weatherHost, testCase, {
            style: "card",
            bgOpacity: 0.75,
            weatherAdaptiveBackdrop: false,
            weatherShowDetails: false,
            weatherMonochrome: true,
            now: new Date(2026, 10, 6, 22, 30)
        })
        verify(host !== null)
        waitForRendering(host)

        var cardStyle = findChild(host, "weatherCardStyle")
        verify(cardStyle !== null && cardStyle.visible)
        var cardBg = findChild(host, "weatherCardBg")
        verify(cardBg !== null && cardBg.visible)
        compare(cardBg.opacity, 0.75)
        var wash = findChild(host, "weatherAdaptiveWash")
        verify(wash !== null && !wash.visible)
        var humidity = findChild(host, "dashboardWeatherHumidity")
        verify(humidity === null || !humidity.visible)

        host.weatherMonochrome = false
        host.weatherAdaptiveBackdrop = true
        host.weatherShowDetails = true
        waitForRendering(host)
        verify(wash.visible)
        humidity = findChild(host, "dashboardWeatherHumidity")
        verify(humidity !== null && humidity.visible)

        host.style = "pill"
        waitForRendering(host)
        verify(findChild(host, "weatherPillStyle").visible)

        host.style = "minimal"
        waitForRendering(host)
        verify(findChild(host, "weatherMinimalStyle").visible)
        verify(!cardBg.visible)
    }

    function test_resources_widget_hosts_styles_and_options() {
        var host = createTemporaryObject(resourcesHost, testCase, {
            style: "mosaic",
            bgOpacity: 0.75,
            resourcesMetrics: ["cpu", "memory"],
            resourcesShowHardware: false,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        var mosaic = findChild(host, "resourcesMosaicStyle")
        verify(mosaic !== null && mosaic.visible)
        var cardBg = findChild(host, "resourcesCardBg")
        verify(cardBg !== null && cardBg.visible)
        compare(cardBg.opacity, 0.75)

        var cpuGraph = findChild(host, "mosaicGraph_cpu")
        verify(cpuGraph !== null && cpuGraph.visible)
        verify(findChild(host, "mosaicGraph_gpu") === null)
        verify(!findChild(cpuGraph, "hardwareName").visible)

        host.resourcesShowHardware = true
        waitForRendering(host)
        verify(findChild(cpuGraph, "hardwareName").visible)

        host.style = "arcs"
        waitForRendering(host)
        verify(findChild(host, "resourcesArcsStyle").visible)

        host.style = "bars"
        waitForRendering(host)
        verify(findChild(host, "resourcesBarsStyle").visible)
        var cpuVal = findChild(host, "dashboardValue_cpu")
        verify(cpuVal !== null && cpuVal.visible)
        compare(cpuVal.font.family, "DejaVu Sans")
        compare(cpuVal.font.weight, Font.Bold)
        compare(cpuVal.font.italic, true)

        host.style = "pills"
        waitForRendering(host)
        verify(findChild(host, "resourcesPillsStyle").visible)
    }

    function test_devices_widget_hosts_styles_and_options() {
        var host = createTemporaryObject(devicesHost, testCase, {
            style: "rings",
            bgOpacity: 0.75,
            devicesShowMain: true,
            devicesShowDetails: false,
            devicesMonochrome: false,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        var rings = findChild(host, "desktopDevicesRings")
        verify(rings !== null && rings.visible)
        verify(findChild(host, "desktopDeviceRing-main-battery") !== null)
        verify(findChild(host, "desktopDeviceRing-dev-0-mouse") !== null)
        var ringName = findChild(host, "desktopDeviceRingName-main-battery")
        verify(ringName !== null)
        compare(ringName.font.family, "DejaVu Sans")
        compare(ringName.font.weight, Font.Bold)
        compare(ringName.font.italic, true)

        host.devicesShowMain = false
        waitForRendering(host)
        verify(findChild(host, "desktopDeviceRing-main-battery") === null)

        host.style = "bars"
        waitForRendering(host)
        verify(findChild(host, "desktopDevicesBars").visible)

        host.style = "compact"
        host.devicesMonochrome = true
        waitForRendering(host)
        verify(findChild(host, "desktopDevicesCompact").visible)
    }

    function test_health_widget_hosts_styles_options_and_signals() {
        var host = createTemporaryObject(healthHost, testCase, {
            style: "card",
            bgOpacity: 0.8,
            healthShowUpdates: true,
            healthShowUptime: true,
            healthShowProblems: true,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        verify(findChild(host, "desktopHealthCard").visible)
        verify(findChild(host, "desktopHealthUpdatesTile").visible)
        verify(findChild(host, "desktopHealthUptimeTile").visible)
        verify(findChild(host, "desktopHealthProblems").visible)

        var refreshed = 0
        var runCmds = null
        host.healthRefreshRequested.connect(function () { refreshed++ })
        host.updatesRunRequested.connect(function (cmds) { runCmds = cmds })

        findChild(host, "desktopHealthRefresh").clicked()
        compare(refreshed, 1)
        findChild(host, "desktopHealthUpdateAll").clicked()
        verify(runCmds !== null && runCmds.length === 1)

        host.healthShowUpdates = false
        host.healthShowProblems = false
        waitForRendering(host)
        verify(!findChild(host, "desktopHealthUpdatesTile").visible)
        verify(!findChild(host, "desktopHealthProblems").visible)

        host.style = "pills"
        waitForRendering(host)
        verify(findChild(host, "desktopHealthPills").visible)

        host.style = "minimal"
        waitForRendering(host)
        verify(findChild(host, "desktopHealthMinimal").visible)
    }

    function test_netusage_widget_hosts_styles_and_options() {
        var host = createTemporaryObject(netusageHost, testCase, {
            style: "graph",
            bgOpacity: 0.8,
            netusageShowInterface: true,
            netusageShowToday: true,
            netusageShowVpn: true,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        verify(findChild(host, "desktopNetUsageGraph").visible)
        verify(findChild(host, "desktopNetUsageIface").visible)
        verify(findChild(host, "desktopNetUsageVpn").visible)
        verify(findChild(host, "desktopNetUsageSparkline").visible)
        verify(findChild(host, "desktopNetUsageToday").visible)
        var downText = findChild(host, "desktopNetUsageDown")
        verify(downText !== null)
        compare(downText.text, "↓ 4.2 MB/s")
        compare(downText.font.family, "DejaVu Sans")
        compare(downText.font.weight, Font.Bold)
        compare(downText.font.italic, true)

        host.netusageShowInterface = false
        host.netusageShowToday = false
        host.netusageShowVpn = false
        waitForRendering(host)
        verify(!findChild(host, "desktopNetUsageIface").visible)
        verify(!findChild(host, "desktopNetUsageToday").visible)
        verify(!findChild(host, "desktopNetUsageVpn").visible)

        host.style = "compact"
        waitForRendering(host)
        verify(findChild(host, "desktopNetUsageCompact").visible)

        host.style = "pill"
        waitForRendering(host)
        verify(findChild(host, "desktopNetUsagePill").visible)
    }

    function test_disks_widget_hosts_styles_options_and_signals() {
        var host = createTemporaryObject(disksHost, testCase, {
            style: "bars",
            bgOpacity: 0.85,
            disksShowRoot: true,
            disksShowUnmounted: true,
            disksShowActions: true,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        verify(findChild(host, "desktopDisksBars").visible)
        verify(findChild(host, "desktopDiskBar-0") !== null)
        verify(findChild(host, "desktopDiskBar-1") !== null)
        verify(findChild(host, "desktopDiskBar-2") !== null)

        diskOpenSpy.target = host; diskOpenSpy.clear()
        diskMountSpy.target = host; diskMountSpy.clear()
        diskUnmountSpy.target = host; diskUnmountSpy.clear()
        diskRefreshSpy.target = host; diskRefreshSpy.clear()

        findChild(host, "desktopDisksRefresh").clicked()
        compare(diskRefreshSpy.count, 1)
        findChild(host, "desktopDiskOpen-0").clicked()
        compare(diskOpenSpy.count, 1)
        compare(diskOpenSpy.signalArguments[0][0], "/")
        findChild(host, "desktopDiskEject-1").clicked()
        compare(diskUnmountSpy.count, 1)
        compare(diskUnmountSpy.signalArguments[0][0], "/dev/sdb1")
        findChild(host, "desktopDiskMount-2").clicked()
        compare(diskMountSpy.count, 1)
        compare(diskMountSpy.signalArguments[0][0], "/dev/sdc1")

        host.disksShowUnmounted = false
        waitForRendering(host)
        verify(findChild(host, "desktopDiskBar-2") === null || !findChild(host, "desktopDiskBar-2").visible)

        host.style = "rings"
        waitForRendering(host)
        verify(findChild(host, "desktopDisksRings").visible)

        host.style = "compact"
        waitForRendering(host)
        verify(findChild(host, "desktopDisksCompact").visible)
    }

    function test_market_widget_hosts_styles_options_and_signals() {
        var host = createTemporaryObject(marketHost, testCase, {
            style: "list",
            bgOpacity: 0.85,
            marketShowSparkline: true,
            marketShowChange: true,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        verify(findChild(host, "desktopMarketList").visible)
        verify(findChild(host, "desktopMarketRow-bitcoin") !== null)
        verify(findChild(host, "desktopMarketRow-ethereum") !== null)

        marketRefreshSpy.target = host; marketRefreshSpy.clear()
        marketCurrencySpy.target = host; marketCurrencySpy.clear()

        findChild(host, "desktopMarketRefresh").clicked()
        compare(marketRefreshSpy.count, 1)
        var currencyBadge = findChild(host, "desktopMarketCurrency")
        mouseClick(currencyBadge, currencyBadge.width / 2, currencyBadge.height / 2)
        compare(marketCurrencySpy.count, 1)
        compare(marketCurrencySpy.signalArguments[0][0], "usd")

        host.style = "cards"
        waitForRendering(host)
        verify(findChild(host, "desktopMarketCards").visible)
        verify(findChild(host, "desktopMarketCard-bitcoin") !== null)

        host.style = "ticker"
        waitForRendering(host)
        verify(findChild(host, "desktopMarketTicker").visible)
        verify(findChild(host, "desktopMarketTickerItem-bitcoin") !== null)
    }

    function test_containers_widget_hosts_styles_options_and_signals() {
        var host = createTemporaryObject(containersHost, testCase, {
            style: "list",
            bgOpacity: 0.85,
            containersRunningOnly: false,
            containersShowActions: true,
            fontFamily: "DejaVu Sans",
            fontWeight: "bold",
            italic: true
        })
        verify(host !== null)
        waitForRendering(host)

        verify(findChild(host, "desktopContainersList").visible)
        verify(findChild(host, "desktopContainerRow-c1") !== null)
        verify(findChild(host, "desktopContainerRow-c2") !== null)

        containerActionSpy.target = host; containerActionSpy.clear()
        containersRefreshSpy.target = host; containersRefreshSpy.clear()

        findChild(host, "desktopContainersRefresh").clicked()
        compare(containersRefreshSpy.count, 1)

        findChild(host, "desktopContainerStart-c2").clicked()
        findChild(host, "desktopContainerRestart-c1").clicked()
        findChild(host, "desktopContainerStop-c1").clicked()
        compare(containerActionSpy.count, 3)
        compare(containerActionSpy.signalArguments[0][0], "start")
        compare(containerActionSpy.signalArguments[0][1], "c2")
        compare(containerActionSpy.signalArguments[1][0], "restart")
        compare(containerActionSpy.signalArguments[1][1], "c1")
        compare(containerActionSpy.signalArguments[2][0], "stop")
        compare(containerActionSpy.signalArguments[2][1], "c1")

        host.containersRunningOnly = true
        waitForRendering(host)
        verify(findChild(host, "desktopContainerRow-c1") !== null)
        verify(findChild(host, "desktopContainerRow-c2") === null)

        host.containersRunningOnly = false
        host.style = "compact"
        waitForRendering(host)
        verify(findChild(host, "desktopContainersCompact").visible)
        verify(findChild(host, "desktopContainerPill-c1") !== null)
    }

    function test_multi_instance_image_widget_id_loads_desktop_image() {
        var host = createTemporaryObject(imageHost, testCase, {
            widgetId: "image-2",
            style: "polaroid",
            imagePhotoPath: "/tmp/holiday_01.jpg",
            imageRotationSeconds: 15,
            imageCaption: "Frame 2"
        })
        verify(host !== null)
        waitForRendering(host)
        compare(host.baseWidth, 340)
        var image = findChild(host, "desktopImage")
        verify(image !== null)
        compare(image.effectiveStyle, "polaroid")
        compare(image.rotationSeconds, 15)
        compare(image.resolvedCaption, "Frame 2")
    }

    function test_visualizer_widget_hosts_styles_rotation_free_size_and_tint() {
        var host = createTemporaryObject(visualizerHost, testCase, {
            style: "waves",
            bgOpacity: 0.7,
            visualizerRotation: 90,
            visualizerAdaptiveTint: true,
            visualizerAccentTint: "#33cc99",
            visualizerHideOnSilence: true
        })
        verify(host !== null)
        waitForRendering(host)

        compare(host.implicitWidth, 1200)
        compare(host.implicitHeight, 240)
        compare(host.contentScale, 1)

        var vis = findChild(host, "desktopVisualizer")
        var core = findChild(host, "desktopVisualizerCore")
        verify(vis !== null)
        verify(core !== null)
        compare(vis.effectiveStyle, "waves")
        compare(core.rotation, 90)
        compare(vis.resolvedTint, Qt.color("#33cc99"))
        compare(vis.shown, true)

        host.style = "reflection"
        host.visualizerRotation = 180
        host.visualizerAdaptiveTint = false
        waitForRendering(host)
        compare(vis.effectiveStyle, "reflection")
        compare(core.rotation, 180)
        compare(vis.resolvedTint, VitrailTokens.color("primary", "#a8c7fa"))

        host.style = "horizon"
        host.visualizerPlacement = "topBottom"
        host.visualizerColorMode = "gradient"
        waitForRendering(host)
        compare(vis.effectiveStyle, "horizon")
        compare(vis.effectivePlacement, "topBottom")
        compare(vis.effectiveColorMode, "gradient")
        compare(vis.edgeThickness, 240)
        verify(findChild(vis, "desktopVisualizerEdge-top") !== null)
        verify(findChild(vis, "desktopVisualizerEdge-bottom") !== null)
    }
}
