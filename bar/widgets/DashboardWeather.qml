pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../dashboard/dashboard.js" as Dash
import "../weather/weather.js" as WeatherJS

// Multi-style weather widget shared by the Clock Dashboard and Desktop /
// Lockscreen / AOD surfaces across 5 M3E styles (forecast, card, pill,
// hourly, minimal) with adaptive atmospheric sky wash and monochrome AOD mode.
Item {
    id: root

    property var weather: ({})
    property var strings: ({})
    property string language: "en"
    property string size: "md"
    property string variant: ""
    // The widget's own typography; empty values keep the variant's look.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    property date now: new Date()
    property real bgOpacity: 1.0
    property bool adaptiveBackdrop: true
    property bool showDetails: true
    property bool framed: true
    property bool previewSample: false
    property bool monochrome: false

    readonly property var effectiveWeather: (root.weather && root.weather.current)
                                          ? root.weather
                                          : (root.previewSample ? WeatherJS.sampleSnapshot(root.now) : ({}))
    readonly property bool hasWeather: !!(root.effectiveWeather && root.effectiveWeather.current)
    readonly property string effectiveStyle: {
        if (root.variant === "card" || root.variant === "compact")
            return "card"
        if (root.variant === "pill")
            return "pill"
        if (root.variant === "hourly")
            return "hourly"
        if (root.variant === "minimal")
            return "minimal"
        return "forecast"
    }
    readonly property bool detailsVisible: root.showDetails && root.variant !== "compact"
    readonly property var currentData: root.hasWeather ? root.effectiveWeather.current : ({})
    readonly property var unitData: root.effectiveWeather && root.effectiveWeather.units
                                    ? root.effectiveWeather.units : ({})
    readonly property string locationName: root.effectiveWeather && root.effectiveWeather.location
                                           && root.effectiveWeather.location.name
                                           ? String(root.effectiveWeather.location.name) : ""
    readonly property var highLowData: WeatherJS.highLow(root.effectiveWeather)
    readonly property bool hasHighLow: root.highLowData.high !== null && root.highLowData.low !== null
    readonly property bool night: WeatherJS.isNight(root.effectiveWeather, root.now)
    readonly property string mood: WeatherJS.backdropMood(root.currentData.code, root.night)
    readonly property string currentIcon: WeatherJS.iconFor(root.currentData.code, root.night)
    readonly property var forecast: {
        var days = root.hasWeather ? root.effectiveWeather.daily : null
        if (!days || days.length === undefined)
            return []
        let shown = []
        for (let i = 0; i < Math.min(4, days.length); i++)
            shown.push(days[i])
        return shown
    }
    readonly property var hourlyItems: root.hasWeather
                                       ? WeatherJS.hours(root.effectiveWeather).slice(0, 6)
                                       : []
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property bool showCardFrame: root.framed
                                        && root.effectiveStyle !== "minimal"
                                        && root.clampedBgOpacity > 0.01
    readonly property bool showAdaptiveWash: root.showCardFrame
                                           && root.adaptiveBackdrop
                                           && !root.monochrome
                                           && root.hasWeather
                                           && root.clampedBgOpacity > 0.05
    readonly property real pad: root.showCardFrame
                              ? (root.effectiveStyle === "pill"
                                 ? VitrailTokens.gap("sm")
                                 : (root.size === "sm"
                                    ? VitrailTokens.gap("sm")
                                    : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))))
                              : 0

    readonly property color washTopColor: {
        if (root.mood === "clearDay")
            return Qt.alpha(VitrailTokens.color("warning", "#f9ab00"), 0.22)
        if (root.mood === "clearNight")
            return Qt.alpha(VitrailTokens.color("info", "#78d9ec"), 0.16)
        if (root.mood === "rain")
            return Qt.alpha(VitrailTokens.color("info", "#78d9ec"), 0.24)
        if (root.mood === "snow")
            return Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.18)
        if (root.mood === "storm")
            return Qt.alpha(VitrailTokens.color("warning", "#f9ab00"), 0.20)
        return Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.10)
    }
    readonly property color washBottomColor: {
        if (root.mood === "clearDay")
            return Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.08)
        if (root.mood === "clearNight")
            return Qt.alpha(VitrailTokens.color("surface", "#1d2024"), 0.04)
        if (root.mood === "rain")
            return Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.10)
        if (root.mood === "snow")
            return Qt.alpha(VitrailTokens.color("info", "#78d9ec"), 0.10)
        if (root.mood === "storm")
            return Qt.alpha(VitrailTokens.color("error", "#f28b82"), 0.12)
        return "transparent"
    }
    readonly property color badgeFillColor: root.monochrome
                                            ? Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.12)
                                            : (root.mood === "clearDay" || root.mood === "storm"
                                               ? Qt.alpha(VitrailTokens.color("warning", "#f9ab00"), 0.18)
                                               : (root.mood === "rain" || root.mood === "clearNight"
                                                  ? Qt.alpha(VitrailTokens.color("info", "#78d9ec"), 0.18)
                                                  : Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.16)))
    readonly property color badgeIconColor: root.monochrome
                                            ? VitrailTokens.color("foreground", "#e2e2e9")
                                            : (root.mood === "clearDay" || root.mood === "storm"
                                               ? VitrailTokens.color("warning", "#f9ab00")
                                               : (root.mood === "rain" || root.mood === "clearNight"
                                                  ? VitrailTokens.color("info", "#78d9ec")
                                                  : VitrailTokens.color("primary", "#a8c7fa")))

    readonly property var look: ({
        sm: { temperature: "title", condition: "label", detail: "label", heroBadge: 38, heroIcon: 20 },
        md: { temperature: "display", condition: "content", detail: "content", heroBadge: 44, heroIcon: 24 },
        lg: { temperature: "display", condition: "body", detail: "body", heroBadge: 50, heroIcon: 28 }
    })[root.size] || ({ temperature: "display", condition: "content", detail: "content", heroBadge: 44, heroIcon: 24 })

    readonly property real activeStyleHeight: {
        if (root.effectiveStyle === "card")
            return cardBox.implicitHeight
        if (root.effectiveStyle === "pill")
            return pillBox.implicitHeight
        if (root.effectiveStyle === "hourly")
            return hourlyBox.implicitHeight
        if (root.effectiveStyle === "minimal")
            return minimalBox.implicitHeight
        return forecastBox.implicitHeight
    }

    implicitWidth: root.effectiveStyle === "pill"
                   ? Math.min(340, Math.max(250, pillBox.implicitWidth + 2 * root.pad))
                   : 320
    implicitHeight: (root.hasWeather ? root.activeStyleHeight : weatherEmpty.implicitHeight) + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function weekday(iso) {
        return Dash.weekday(iso, root.language)
    }

    function condition(code, fallback) {
        return Dash.condition(root.strings, code, fallback)
    }

    function temperatureText() {
        return Dash.temperature(root.currentData.temperature, root.unitData.temperature)
    }

    function conditionText() {
        return root.condition(root.currentData.code, root.currentData.condition)
    }

    function humidityText() {
        return root.currentData.humidity !== undefined
               ? root.currentData.humidity + " " + (root.unitData.humidity || "")
               : "--"
    }

    function windText() {
        return root.currentData.wind !== undefined
               ? root.currentData.wind + " " + (root.unitData.wind || "")
               : "--"
    }

    function highLowLabel() {
        var h = Dash.degrees(root.highLowData.high)
        var l = Dash.degrees(root.highLowData.low)
        var fmt = root.strings["bar.weather.highLow"] !== undefined
                  ? root.t("bar.weather.highLow")
                  : "H %1 · L %2"
        return fmt.replace("%1", h).replace("%2", l)
    }

    // --- Shared card surface & adaptive sky wash -----------------------------
    Rectangle {
        id: cardBg

        objectName: "weatherCardBg"
        anchors.fill: parent
        visible: root.showCardFrame
        radius: root.effectiveStyle === "pill" ? Math.round(height / 2) : VitrailTokens.radius
        color: VitrailTokens.color("surface", "#1d2024")
        opacity: root.clampedBgOpacity
        border.width: 1
        border.color: VitrailTokens.solid("foreground", 0.14)
    }

    Rectangle {
        id: skyWash

        objectName: "weatherAdaptiveWash"
        anchors.fill: parent
        visible: root.showAdaptiveWash
        radius: cardBg.radius
        opacity: root.clampedBgOpacity
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.washTopColor }
            GradientStop { position: 1.0; color: root.washBottomColor }
        }
    }

    // --- Empty state ---------------------------------------------------------
    ColumnLayout {
        id: weatherEmpty

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")
        visible: !root.hasWeather

        VitrailIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "partly_cloudy_day"
            size: "xl"
            tone: "muted"
        }

        VitrailText {
            objectName: "dashboardWeatherEmpty"
            Layout.alignment: Qt.AlignHCenter
            variant: "content"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            text: root.t("dashboard.weather.empty")
            wrapMode: Text.WordWrap
        }
    }

    // --- Active weather views (5 M3E styles) ---------------------------------
    Item {
        id: weatherDataContainer

        objectName: "dashboardWeatherData"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: root.pad
        visible: root.hasWeather

        // 1. FORECAST (default / legacy "full")
        ColumnLayout {
            id: forecastBox

            objectName: "weatherForecastStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "forecast"
            spacing: VitrailTokens.gap("md")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: root.look.heroBadge
                    implicitHeight: root.look.heroBadge
                    radius: Math.round(implicitWidth / 2)
                    color: root.badgeFillColor

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: root.look.heroIcon
                        container: false
                        icon: root.currentIcon
                        color: root.badgeIconColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            visible: root.locationName !== ""
                            icon: "place"
                            pixelSize: 13
                            container: false
                            tone: "muted"
                        }

                        VitrailText {
                            objectName: root.effectiveStyle === "forecast" ? "dashboardWeatherLocation" : ""
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            text: root.locationName
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            objectName: root.effectiveStyle === "forecast" ? "dashboardWeatherTemperature" : ""
                            variant: root.look.temperature
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: root.temperatureText()
                        }

                        VitrailText {
                            objectName: root.effectiveStyle === "forecast" ? "dashboardWeatherCondition" : ""
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignBottom
                            variant: root.look.condition
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            text: root.conditionText()
                        }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    visible: root.hasHighLow
                    implicitHeight: forecastHlText.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: forecastHlText.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(implicitHeight / 2)
                    color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.08)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", 0.10)

                    VitrailText {
                        id: forecastHlText

                        anchors.centerIn: parent
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                        italic: root.italic
                        font.features: ({ "tnum": 1 })
                        text: root.highLowLabel()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("md")
                visible: root.detailsVisible

                RowLayout {
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        icon: "water_drop"
                        pixelSize: 14
                        container: false
                        tone: "muted"
                    }

                    VitrailText {
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("dashboard.humidity")
                    }

                    VitrailText {
                        objectName: root.effectiveStyle === "forecast" ? "dashboardWeatherHumidity" : ""
                        variant: root.look.detail
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        font.features: ({ "tnum": 1 })
                        text: root.humidityText()
                    }
                }

                Item { Layout.fillWidth: true }

                RowLayout {
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        icon: "speed"
                        pixelSize: 14
                        container: false
                        tone: "muted"
                    }

                    VitrailText {
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("dashboard.wind")
                    }

                    VitrailText {
                        objectName: root.effectiveStyle === "forecast" ? "dashboardWeatherWind" : ""
                        variant: root.look.detail
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        font.features: ({ "tnum": 1 })
                        text: root.windText()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                visible: root.forecast.length > 0
                color: VitrailTokens.solid("foreground", 0.12)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("xs")
                visible: root.forecast.length > 0

                Repeater {
                    model: root.effectiveStyle === "forecast" ? root.forecast : []

                    delegate: RowLayout {
                        id: forecastDay

                        required property var modelData
                        required property int index

                        objectName: "dashboardWeatherDay" + forecastDay.index
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            Layout.preferredWidth: 36
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            text: root.weekday(forecastDay.modelData.date)
                        }

                        VitrailIcon {
                            icon: WeatherJS.iconOf(forecastDay.modelData.code)
                            pixelSize: 16
                            container: false
                            color: root.monochrome
                                   ? VitrailTokens.color("foreground", "#e2e2e9")
                                   : VitrailTokens.color("primary", "#a8c7fa")
                        }

                        VitrailText {
                            objectName: "dashboardWeatherDayCondition" + forecastDay.index
                            Layout.fillWidth: true
                            variant: root.look.detail
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            text: root.condition(forecastDay.modelData.code, forecastDay.modelData.condition)
                        }

                        VitrailText {
                            variant: root.look.detail
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: Dash.degrees(forecastDay.modelData.high) + " / "
                                  + Dash.degrees(forecastDay.modelData.low)
                        }
                    }
                }
            }
        }

        // 2. CARD (compact hero + H/L pill + optional humidity/wind chips)
        ColumnLayout {
            id: cardBox

            objectName: "weatherCardStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "card"
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: root.look.heroBadge
                    implicitHeight: root.look.heroBadge
                    radius: Math.round(implicitWidth / 2)
                    color: root.badgeFillColor

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: root.look.heroIcon
                        container: false
                        icon: root.currentIcon
                        color: root.badgeIconColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    VitrailText {
                        objectName: root.effectiveStyle === "card" ? "dashboardWeatherLocation" : ""
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.locationName
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            objectName: root.effectiveStyle === "card" ? "dashboardWeatherTemperature" : ""
                            variant: root.look.temperature
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: root.temperatureText()
                        }

                        VitrailText {
                            objectName: root.effectiveStyle === "card" ? "dashboardWeatherCondition" : ""
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignBottom
                            variant: root.look.condition
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            text: root.conditionText()
                        }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    visible: root.hasHighLow
                    implicitHeight: cardHlText.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: cardHlText.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(implicitHeight / 2)
                    color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.08)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", 0.10)

                    VitrailText {
                        id: cardHlText

                        anchors.centerIn: parent
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                        italic: root.italic
                        font.features: ({ "tnum": 1 })
                        text: root.highLowLabel()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("xs")
                visible: root.detailsVisible

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: cardHumRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: Math.round(VitrailTokens.radius * 0.65)
                    color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.06)

                    RowLayout {
                        id: cardHumRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "water_drop"
                            pixelSize: 13
                            container: false
                            tone: "muted"
                        }

                        VitrailText {
                            objectName: root.effectiveStyle === "card" ? "dashboardWeatherHumidity" : ""
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: root.humidityText()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: cardWindRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: Math.round(VitrailTokens.radius * 0.65)
                    color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.06)

                    RowLayout {
                        id: cardWindRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "speed"
                            pixelSize: 13
                            container: false
                            tone: "muted"
                        }

                        VitrailText {
                            objectName: root.effectiveStyle === "card" ? "dashboardWeatherWind" : ""
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: root.windText()
                        }
                    }
                }
            }
        }

        // 3. PILL (sleek capsule horizontal strip)
        RowLayout {
            id: pillBox

            objectName: "weatherPillStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "pill"
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 32
                implicitHeight: 32
                radius: 16
                color: root.badgeFillColor

                VitrailIcon {
                    anchors.centerIn: parent
                    pixelSize: 18
                    container: false
                    icon: root.currentIcon
                    color: root.badgeIconColor
                }
            }

            VitrailText {
                objectName: root.effectiveStyle === "pill" ? "dashboardWeatherTemperature" : ""
                Layout.alignment: Qt.AlignVCenter
                variant: "title"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                font.features: ({ "tnum": 1 })
                text: root.temperatureText()
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                VitrailText {
                    objectName: root.effectiveStyle === "pill" ? "dashboardWeatherCondition" : ""
                    Layout.fillWidth: true
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                    italic: root.italic
                    elide: Text.ElideRight
                    text: root.conditionText()
                }

                VitrailText {
                    objectName: root.effectiveStyle === "pill" ? "dashboardWeatherLocation" : ""
                    Layout.fillWidth: true
                    visible: root.locationName !== ""
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    elide: Text.ElideRight
                    text: root.locationName
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                visible: root.hasHighLow
                implicitHeight: pillHlText.implicitHeight + 2 * VitrailTokens.gap("xs")
                implicitWidth: pillHlText.implicitWidth + 2 * VitrailTokens.gap("sm")
                radius: Math.round(implicitHeight / 2)
                color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.08)

                VitrailText {
                    id: pillHlText

                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    font.features: ({ "tnum": 1 })
                    text: root.highLowLabel()
                }
            }
        }

        // 4. HOURLY (compact hero + hairline divider + 6-column hourly row)
        ColumnLayout {
            id: hourlyBox

            objectName: "weatherHourlyStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "hourly"
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 36
                    implicitHeight: 36
                    radius: 18
                    color: root.badgeFillColor

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 20
                        container: false
                        icon: root.currentIcon
                        color: root.badgeIconColor
                    }
                }

                VitrailText {
                    objectName: root.effectiveStyle === "hourly" ? "dashboardWeatherTemperature" : ""
                    Layout.alignment: Qt.AlignVCenter
                    variant: "title"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    font.features: ({ "tnum": 1 })
                    text: root.temperatureText()
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    VitrailText {
                        objectName: root.effectiveStyle === "hourly" ? "dashboardWeatherLocation" : ""
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.locationName
                    }

                    VitrailText {
                        objectName: root.effectiveStyle === "hourly" ? "dashboardWeatherCondition" : ""
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        elide: Text.ElideRight
                        text: root.conditionText()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                visible: root.hourlyItems.length > 0
                color: VitrailTokens.solid("foreground", 0.12)
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.hourlyItems.length > 0
                spacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.effectiveStyle === "hourly" ? root.hourlyItems : []

                    delegate: ColumnLayout {
                        id: hourCol

                        required property var modelData
                        required property int index

                        objectName: "weatherHourCol" + hourCol.index
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            Layout.alignment: Qt.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            font.features: ({ "tnum": 1 })
                            text: WeatherJS.hourLabel(hourCol.modelData.time)
                        }

                        VitrailIcon {
                            Layout.alignment: Qt.AlignHCenter
                            icon: WeatherJS.iconOf(hourCol.modelData.code)
                            pixelSize: 16
                            container: false
                            color: root.monochrome
                                   ? VitrailTokens.color("foreground", "#e2e2e9")
                                   : VitrailTokens.color("primary", "#a8c7fa")
                        }

                        VitrailText {
                            Layout.alignment: Qt.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: Dash.degrees(hourCol.modelData.temperature)
                        }
                    }
                }
            }
        }

        // 5. MINIMAL (transparent typographic layout)
        ColumnLayout {
            id: minimalBox

            objectName: "weatherMinimalStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "minimal"
            spacing: VitrailTokens.gap("xs")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                VitrailIcon {
                    Layout.alignment: Qt.AlignVCenter
                    icon: root.currentIcon
                    size: "lg"
                    color: root.monochrome
                           ? VitrailTokens.color("foreground", "#e2e2e9")
                           : root.badgeIconColor
                }

                VitrailText {
                    objectName: root.effectiveStyle === "minimal" ? "dashboardWeatherTemperature" : ""
                    Layout.alignment: Qt.AlignVCenter
                    variant: root.look.temperature
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    font.features: ({ "tnum": 1 })
                    text: root.temperatureText()
                }
            }

            VitrailText {
                objectName: root.effectiveStyle === "minimal" ? "dashboardWeatherCondition" : ""
                Layout.fillWidth: true
                variant: root.look.condition
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                italic: root.italic
                elide: Text.ElideRight
                text: root.conditionText()
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.locationName !== "" || root.hasHighLow
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    objectName: root.effectiveStyle === "minimal" ? "dashboardWeatherLocation" : ""
                    visible: root.locationName !== ""
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    elide: Text.ElideRight
                    text: root.locationName
                }

                VitrailText {
                    visible: root.locationName !== "" && root.hasHighLow
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    text: "·"
                }

                VitrailText {
                    visible: root.hasHighLow
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    font.features: ({ "tnum": 1 })
                    text: root.highLowLabel()
                }
            }
        }
    }
}
