import QtQuick
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../../kit/composed"
import "../../kit/clock.js" as Clock
import "../../bar/calendar/calendar.js" as CalendarJS
import "../worldmap.js" as Map

// Date & time category: the time zone on a world map, and automatic time.
// The zone is chosen first and applied with a button: applying asks for the
// user's password (polkit, answered by the bar), so a click on the map must
// not. Both settings are written to the settings file; apply-settings.sh
// changes the system.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    // [{ id, lat, lon, offset, note }] from `vitrail.timezones`, and what the
    // system has now (read once at startup).
    property var zones: []
    property string systemZone: ""
    property bool systemNtp: true
    property var fonts: []
    property string language: "en"
    property string tab: "zone"

    // The zone clicked or searched; before any, the one in the settings or the system's.
    property string picked: ""
    readonly property string chosen: page.picked !== "" ? page.picked : (page.prefs.timezone || page.systemZone)
    readonly property var chosenZone: Map.find(page.zones, page.chosen)
    readonly property var systemEntry: Map.find(page.zones, page.systemZone)
    readonly property var matches: Map.search(page.zones, search.text)
    readonly property bool ntp: page.prefs.ntp === "" ? page.systemNtp : page.prefs.ntp === "true"
    readonly property string clockFormat: Clock.timeFormat(page.prefs.clockFormat)
    readonly property bool clockAmPm: page.prefs.clockAmPm !== false
    readonly property string dateFormat: Clock.dateFormat(page.prefs.dateFormat)
    readonly property string dateFormatCustom: page.prefs.dateFormatCustom || ""
    readonly property string clockWidgetStyle: Clock.widgetStyle(page.prefs.clockWidgetStyle)
    readonly property string clockMode: Clock.modeOf(page.clockWidgetStyle)
    readonly property string clockAnalogBg: Clock.analogBackground(page.prefs.clockAnalogBg)
    readonly property string clockAnalogHands: Clock.analogHands(page.prefs.clockAnalogHands)
    readonly property real clockBgOpacity: Clock.clampOpacity(page.prefs.clockBgOpacity, 1)
    readonly property real clockAnalogMargin: Clock.clampMargin(page.prefs.clockAnalogMargin, 0.5)
    readonly property bool clockShowDate: page.prefs.clockShowDate !== false
    readonly property bool clockShowSeconds: page.prefs.clockShowSeconds !== false
    property real now: Date.now()
    property date previewNow: new Date()
    property string newCalendarTone: "primary"
    readonly property var calendarSourcesList: CalendarJS.parseSources(page.prefs.calendarSources || "[]")

    onTabChanged: scroller.contentY = 0

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    function describe(zone) {
        return zone ? zone.id.replace(/_/g, " ") + " · " + Map.offsetLabel(zone.offset) : page.systemZone
    }

    function fontOptions() {
        return [{ key: "", label: page.t("desktop.editor.font.inherit") }].concat(
            (page.fonts || []).map(function (f) { return { key: f, label: f, family: f, fontFamily: f } })
        )
    }

    function calendarToneColor(name) {
        if (name === "info")
            return page.palette.info
        if (name === "warning")
            return page.palette.warning
        if (name === "error")
            return page.palette.error
        if (name === "success")
            return page.palette.info
        return page.palette.primary
    }

    function addCalendarSource() {
        var cleanUrl = calendarUrlField.text.trim()
        if (!cleanUrl)
            return
        page.prefs.calendarSources = CalendarJS.addSource(
            page.prefs.calendarSources || "[]",
            calendarNameField.text.trim(),
            cleanUrl,
            page.newCalendarTone
        )
        calendarNameField.text = ""
        calendarUrlField.text = ""
        page.newCalendarTone = "primary"
    }

    function weightOptions() {
        return ["", "regular", "medium", "bold"].map(function (w) {
            return { key: w, label: page.t("desktop.editor.weight." + (w === "" ? "inherit" : w)) }
        })
    }

    function styleOptions() {
        return Clock.stylesForMode(page.clockMode).map(function (s) {
            return { key: s, label: page.t("panel.editor.style." + s) }
        })
    }

    function analogBgOptions() {
        return Clock.ANALOG_BACKGROUNDS.map(function (k) {
            return { key: k, label: page.t("datetime.clock.analogBg." + k) }
        })
    }

    function analogHandsOptions() {
        return Clock.ANALOG_HANDS.map(function (k) {
            return { key: k, label: page.t("datetime.clock.analogHands." + k) }
        })
    }

    Timer {
        interval: 30000
        running: page.visible
        repeat: true
        onTriggered: page.now = Date.now()
    }

    Timer {
        interval: 1000
        running: page.visible && page.tab === "clock"
        repeat: true
        onTriggered: page.previewNow = new Date()
    }

    VitrailTabs {
        id: tabBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        variant: "pills"
        tabs: [
            { key: "zone", icon: "public", label: page.t("datetime.zone") },
            { key: "clock", icon: "schedule", label: page.t("datetime.clock") },
            { key: "weather", icon: "partly_cloudy_day", label: page.t("weather.title") },
            { key: "calendar", icon: "calendar_month", label: page.t("calendar.title") }
        ]
        current: page.tab
        foreground: page.palette.foreground
        accent: page.palette.primary
        onSelected: page.tab = key
    }

    Flickable {
        id: scroller

        anchors.top: tabBar.bottom
        anchors.topMargin: VitrailTokens.gap("lg")
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: column

            width: parent.width
            spacing: VitrailTokens.gap("xl")

            Section {
                Layout.fillWidth: true
                visible: page.tab === "zone"
                icon: "public"
                title: page.t("datetime.zone")
                foreground: page.palette.foreground
                accent: page.palette.primary

                Text {
                    Layout.fillWidth: true
                    text: page.t("datetime.help")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                    wrapMode: Text.WordWrap
                }

                VitrailSettingRow {
                    icon: "schedule"
                    label: page.t("datetime.current")
                    description: page.describe(page.systemEntry)
                    foreground: page.palette.foreground
                    muted: page.palette.muted
                }

                WorldMap {
                    Layout.fillWidth: true
                    zones: page.zones
                    selected: page.chosen
                    current: page.systemZone
                    sea: page.palette.surface
                    land: page.palette.surfaceHigh
                    accent: page.palette.primary
                    foreground: page.palette.foreground
                    onPicked: function (id) { page.picked = id }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailField {
                        id: search

                        Layout.fillWidth: true
                        label: page.t("datetime.search")
                        leadingIcon: "search"
                    }

                    VitrailButton {
                        Layout.alignment: Qt.AlignTop
                        variant: "flat"
                        icon: "check"
                        text: page.t("datetime.apply")
                        enabled: page.chosen !== "" && page.chosen !== page.systemZone
                                 && page.chosen !== page.prefs.timezone
                        onClicked: page.prefs.timezone = page.chosen
                    }
                }

                VitrailSettingRow {
                    visible: page.chosenZone !== null
                    icon: "place"
                    label: page.t("datetime.selected")
                    description: page.chosenZone
                                 ? page.describe(page.chosenZone) + " · " + Map.localTime(page.chosenZone.offset, page.now)
                                 : ""
                    foreground: page.palette.foreground
                    muted: page.palette.muted
                }

                Text {
                    Layout.fillWidth: true
                    visible: page.matches.length === 0
                    text: page.t("datetime.empty")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                }

                ListView {
                    id: list

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(count, 5) * 44
                    visible: count > 0
                    clip: true
                    model: page.matches
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: entry

                        required property var modelData

                        readonly property bool active: entry.modelData.id === page.chosen

                        width: list.width
                        height: 44

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: height / 2
                            color: entry.active ? Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.18)
                                                : Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, hover.hovered ? 0.06 : 0)
                        }

                        HoverHandler {
                            id: hover
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: VitrailTokens.gap("md")
                            anchors.rightMargin: VitrailTokens.gap("md")
                            spacing: VitrailTokens.gap("sm")

                            Text {
                                text: Map.city(entry.modelData.id)
                                color: entry.active ? page.palette.primary : page.palette.foreground
                                font.pixelSize: 14
                                font.weight: entry.active ? Font.DemiBold : Font.Normal
                                font.family: VitrailTokens.fontFamily
                            }

                            Text {
                                Layout.fillWidth: true
                                text: [Map.region(entry.modelData.id), entry.modelData.note].filter(function (part) { return part !== "" }).join(" · ")
                                color: page.palette.muted
                                elide: Text.ElideRight
                                font.pixelSize: 12
                                font.family: VitrailTokens.fontFamily
                            }

                            Text {
                                text: Map.offsetLabel(entry.modelData.offset)
                                color: page.palette.muted
                                font.pixelSize: 12
                                font.family: VitrailTokens.fontFamily
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.picked = entry.modelData.id
                        }
                    }
                }
            }

            Section {
                Layout.fillWidth: true
                visible: page.tab === "clock"
                icon: "update"
                title: page.t("datetime.clock")
                foreground: page.palette.foreground
                accent: page.palette.primary

                VitrailSettingRow {
                    icon: "schedule"
                    label: page.t("datetime.clock.format")
                    description: page.t("datetime.clock.format.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: [
                            { key: "24h", label: page.t("datetime.clock.format.24h") },
                            { key: "12h", label: page.t("datetime.clock.format.12h") }
                        ]
                        current: page.clockFormat
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.clockFormat = key }
                    }
                }

                VitrailSettingRow {
                    visible: page.clockFormat === "12h"
                    icon: "visibility"
                    label: page.t("datetime.clock.ampm")
                    description: page.t("datetime.clock.ampm.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.clockAmPm
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.clockAmPm = value }
                    }
                }

                VitrailSettingRow {
                    icon: "calendar_month"
                    label: page.t("datetime.clock.dateFormat")
                    description: Clock.formatDate(page.previewNow, page.dateFormat, page.language, page.dateFormatCustom)
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: [
                            { key: "long", label: page.t("datetime.clock.dateFormat.long") },
                            { key: "short", label: page.t("datetime.clock.dateFormat.short") },
                            { key: "numeric", label: page.t("datetime.clock.dateFormat.numeric") },
                            { key: "iso", label: page.t("datetime.clock.dateFormat.iso") },
                            { key: "custom", label: page.t("datetime.clock.dateFormat.custom") }
                        ]
                        current: page.dateFormat
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.dateFormat = key }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.dateFormat === "custom"
                    spacing: VitrailTokens.gap("xs")

                    VitrailField {
                        id: customDateField

                        Layout.fillWidth: true
                        label: page.t("datetime.clock.dateFormat.pattern")
                        placeholder: "dddd, d MMM yyyy"
                        leadingIcon: "edit_note"
                        text: page.prefs.dateFormatCustom || ""
                        onTextChanged: if (customDateField.text !== (page.prefs.dateFormatCustom || ""))
                                           page.prefs.dateFormatCustom = customDateField.text
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: page.palette.muted
                        font.pixelSize: 12
                        font.family: VitrailTokens.fontFamily
                        text: page.t("datetime.clock.dateFormat.help")
                    }
                }

                VitrailSettingRow {
                    icon: "sync"
                    label: page.t("datetime.ntp")
                    description: page.t("datetime.ntp.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.ntp
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.ntp = value ? "true" : "false" }
                    }
                }
            }

            Section {
                Layout.fillWidth: true
                visible: page.tab === "clock"
                icon: "widgets"
                title: page.t("datetime.clock.widgets")
                foreground: page.palette.foreground
                accent: page.palette.primary

                Text {
                    Layout.fillWidth: true
                    text: page.t("datetime.clock.widgets.help")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                    wrapMode: Text.WordWrap
                }

                VitrailSurface {
                    Layout.fillWidth: true
                    implicitHeight: previewClock.implicitHeight + 2 * VitrailTokens.gap("lg")
                    radius: VitrailTokens.radius
                    tint: page.palette.surfaceHigh

                    VitrailClock {
                        id: previewClock

                        anchors.centerIn: parent
                        now: page.previewNow
                        language: page.language
                        size: "md"
                        variant: page.clockWidgetStyle
                        timeFormat: page.clockFormat
                        showAmPm: page.clockAmPm
                        dateFormat: page.dateFormat
                        dateFormatCustom: page.dateFormatCustom
                        analogBackground: page.clockAnalogBg
                        analogHands: page.clockAnalogHands
                        backgroundOpacity: page.clockBgOpacity
                        edgeMargin: page.clockAnalogMargin
                        showDate: page.clockShowDate
                        showSeconds: page.clockShowSeconds
                        fontFamily: page.prefs.clockFont || ""
                        fontWeight: page.prefs.clockWeight || ""
                        italic: page.prefs.clockItalic === true
                    }
                }

                VitrailSettingRow {
                    icon: "style"
                    label: page.t("datetime.clock.type")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: [
                            { key: "digital", label: page.t("datetime.clock.type.digital") },
                            { key: "analog", label: page.t("datetime.clock.type.analog") }
                        ]
                        current: page.clockMode
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) {
                            if (key !== page.clockMode)
                                page.prefs.clockWidgetStyle = Clock.defaultStyleForMode(key)
                        }
                    }
                }

                VitrailSettingRow {
                    icon: "tune"
                    label: page.t("datetime.clock.style")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSelect {
                        visible: page.clockMode === "digital"
                        Layout.preferredWidth: 240
                        options: page.styleOptions()
                        current: page.clockWidgetStyle
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.clockWidgetStyle = key }
                    }

                    VitrailSegmented {
                        visible: page.clockMode === "analog"
                        options: page.styleOptions()
                        current: page.clockWidgetStyle
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.clockWidgetStyle = key }
                    }
                }

                VitrailSettingRow {
                    visible: page.clockMode === "analog"
                    icon: "interests"
                    label: page.t("datetime.clock.analogBg")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSelect {
                        Layout.preferredWidth: 240
                        options: page.analogBgOptions()
                        current: page.clockAnalogBg
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.clockAnalogBg = key }
                    }
                }

                VitrailSettingRow {
                    visible: page.clockMode === "analog"
                    icon: "straighten"
                    label: page.t("datetime.clock.analogHands")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: page.analogHandsOptions()
                        current: page.clockAnalogHands
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.clockAnalogHands = key }
                    }
                }

                VitrailSettingRow {
                    visible: Clock.hasSurface(page.clockWidgetStyle, page.clockAnalogBg)
                    icon: "opacity"
                    label: page.t("datetime.clock.bgOpacity")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSlider {
                        Layout.preferredWidth: 240
                        from: 0
                        to: 100
                        stepSize: 5
                        snap: true
                        suffix: "%"
                        value: Math.round(page.clockBgOpacity * 100)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.clockBgOpacity = Math.round(value) / 100 }
                    }
                }

                VitrailSettingRow {
                    visible: page.clockMode === "analog"
                    icon: "aspect_ratio"
                    label: page.t("datetime.clock.analogMargin")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSlider {
                        Layout.preferredWidth: 240
                        from: 0
                        to: 100
                        stepSize: 5
                        snap: true
                        suffix: "%"
                        value: Math.round(page.clockAnalogMargin * 100)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.clockAnalogMargin = Math.round(value) / 100 }
                    }
                }

                VitrailSettingRow {
                    icon: "calendar_month"
                    label: page.t("datetime.clock.showDate")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.clockShowDate
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.clockShowDate = value }
                    }
                }

                VitrailSettingRow {
                    visible: Clock.supportsSeconds(page.clockWidgetStyle)
                    icon: "timer"
                    label: page.t("datetime.clock.showSeconds")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.clockShowSeconds
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.clockShowSeconds = value }
                    }
                }

                VitrailSettingRow {
                    icon: "font_download"
                    label: page.t("datetime.clock.font")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailPicker {
                        Layout.preferredWidth: 240
                        current: page.prefs.clockFont || ""
                        options: page.fontOptions()
                        searchHint: page.t("desktop.editor.font.search")
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.clockFont = key }
                    }
                }

                VitrailSettingRow {
                    icon: "format_bold"
                    label: page.t("datetime.clock.weight")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: page.weightOptions()
                        current: page.prefs.clockWeight || ""
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.clockWeight = key }
                    }
                }

                VitrailSettingRow {
                    icon: "format_italic"
                    label: page.t("datetime.clock.italic")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.clockItalic === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.clockItalic = value }
                    }
                }
            }

            // The bar's weather: the place it asks about and the units it shows.
            Section {
                Layout.fillWidth: true
                visible: page.tab === "weather"
                icon: "partly_cloudy_day"
                title: page.t("weather.title")
                foreground: page.palette.foreground
                accent: page.palette.primary

                Text {
                    Layout.fillWidth: true
                    text: page.t("weather.help")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                    wrapMode: Text.WordWrap
                }

                VitrailField {
                    id: city

                    Layout.fillWidth: true
                    label: page.t("weather.city")
                    leadingIcon: "place"
                    supportingText: page.t("weather.city.help")
                    text: page.prefs.weatherLocation || ""
                    onTextChanged: if (city.text !== (page.prefs.weatherLocation || ""))
                                       page.prefs.weatherLocation = city.text
                    onAccepted: page.prefs.weatherLocation = city.text.trim()
                }

                VitrailSettingRow {
                    icon: "thermostat"
                    label: page.t("weather.units")
                    description: page.t("weather.units.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: [
                            { key: "metric", label: page.t("weather.units.metric") },
                            { key: "imperial", label: page.t("weather.units.imperial") }
                        ]
                        current: page.prefs.weatherUnits || "metric"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.weatherUnits = key }
                    }
                }
            }

            Section {
                Layout.fillWidth: true
                visible: page.tab === "calendar"
                icon: "calendar_month"
                title: page.t("calendar.title")
                foreground: page.palette.foreground
                accent: page.palette.primary

                VitrailSettingRow {
                    icon: "calendar_month"
                    label: page.t("calendar.firstDay")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: [
                            { key: "monday", label: page.t("calendar.firstDay.monday") },
                            { key: "sunday", label: page.t("calendar.firstDay.sunday") }
                        ]
                        current: page.prefs.calendarFirstDay || "monday"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.calendarFirstDay = key }
                    }
                }

                VitrailSettingRow {
                    icon: "format_list_numbered"
                    label: page.t("calendar.weekNumbers")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.calendarWeekNumbers === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.calendarWeekNumbers = value }
                    }
                }

                VitrailSettingRow {
                    icon: "schedule"
                    label: page.t("calendar.interval")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: [
                            { key: "15", label: page.t("calendar.interval.15") },
                            { key: "30", label: page.t("calendar.interval.30") },
                            { key: "60", label: page.t("calendar.interval.60") },
                            { key: "0", label: page.t("calendar.interval.manual") }
                        ]
                        current: String(page.prefs.calendarInterval !== undefined ? page.prefs.calendarInterval : 30)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.prefs.calendarInterval = Number(key) }
                    }
                }

                VitrailSettingRow {
                    icon: "folder_open"
                    label: page.t("calendar.localAuto")
                    description: page.t("calendar.localAuto.help")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSwitch {
                        checked: page.prefs.calendarLocalAuto !== false
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onToggled: function (value) { page.prefs.calendarLocalAuto = value }
                    }
                }
            }

            Section {
                Layout.fillWidth: true
                visible: page.tab === "calendar"
                icon: "sync"
                title: page.t("calendar.sources")
                foreground: page.palette.foreground
                accent: page.palette.primary

                Text {
                    Layout.fillWidth: true
                    text: page.t("calendar.sources.help")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    visible: page.calendarSourcesList.length === 0
                    text: page.t("calendar.sources.empty")
                    color: page.palette.muted
                    font.pixelSize: 12
                    font.family: VitrailTokens.fontFamily
                    wrapMode: Text.WordWrap
                }

                Repeater {
                    model: page.calendarSourcesList

                    delegate: RowLayout {
                        id: sourceRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 10
                            implicitHeight: 10
                            radius: 5
                            color: page.calendarToneColor(sourceRow.modelData.color)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: sourceRow.modelData.name || ""
                                color: page.palette.foreground
                                elide: Text.ElideRight
                                font.pixelSize: 14
                                font.family: VitrailTokens.fontFamily
                            }

                            Text {
                                Layout.fillWidth: true
                                text: sourceRow.modelData.url || ""
                                color: page.palette.muted
                                elide: Text.ElideRight
                                font.pixelSize: 12
                                font.family: VitrailTokens.fontFamily
                            }
                        }

                        VitrailSwitch {
                            checked: sourceRow.modelData.enabled !== false
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function () {
                                page.prefs.calendarSources = CalendarJS.toggleSource(
                                    page.prefs.calendarSources || "[]", sourceRow.modelData.id)
                            }
                        }

                        VitrailButton {
                            variant: "plain"
                            tone: "error"
                            size: "sm"
                            icon: "delete"
                            onClicked: {
                                page.prefs.calendarSources = CalendarJS.removeSource(
                                    page.prefs.calendarSources || "[]", sourceRow.modelData.id)
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Qt.rgba(page.palette.foreground.r, page.palette.foreground.g, page.palette.foreground.b, 0.12)
                }

                Text {
                    Layout.fillWidth: true
                    text: page.t("calendar.add")
                    color: page.palette.foreground
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    font.family: VitrailTokens.fontFamily
                }

                VitrailField {
                    id: calendarNameField

                    objectName: "calendarNameField"
                    Layout.fillWidth: true
                    placeholder: page.t("calendar.name.placeholder")
                }

                VitrailField {
                    id: calendarUrlField

                    objectName: "calendarUrlField"
                    Layout.fillWidth: true
                    placeholder: page.t("calendar.url.placeholder")
                    onAccepted: page.addCalendarSource()
                }

                VitrailSettingRow {
                    icon: "palette"
                    label: page.t("calendar.color")
                    foreground: page.palette.foreground
                    muted: page.palette.muted

                    VitrailSegmented {
                        options: CalendarJS.COLORS.map(function (c) {
                            return { key: c, label: page.t("calendar.color." + c) }
                        })
                        current: page.newCalendarTone
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onSelected: function (key) { page.newCalendarTone = key }
                    }
                }

                VitrailButton {
                    objectName: "calendarAddButton"
                    Layout.alignment: Qt.AlignRight
                    variant: "flat"
                    icon: "add"
                    text: page.t("calendar.add")
                    enabled: calendarUrlField.text.trim() !== ""
                    onClicked: page.addCalendarSource()
                }
            }
        }
    }
}
