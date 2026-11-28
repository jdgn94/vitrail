import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/weather/weather.js" as Weather

// weather element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: weatherSection

    elementId: "weather"

    Layout.fillWidth: true

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: weatherSection.t("bar.weather.cities")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: weatherSection.t("bar.weather.cities.help")
    }

    Repeater {
        model: Weather.cities(prefs.weatherCities, "")

        delegate: VitrailSettingRow {
            id: weatherCity

            required property string modelData

            objectName: "weatherCityEntry"

            Layout.fillWidth: true
            icon: "place"
            label: weatherCity.modelData
            foreground: palette.foreground
            muted: palette.muted

            VitrailButton {
                objectName: "weatherCityRemove"

                variant: "text"
                tone: "error"
                icon: "delete"
                onClicked: {
                    var rest = Weather.cities(prefs.weatherCities, "")
                            .filter(function (name) { return name !== weatherCity.modelData })
                    prefs.weatherCities = Weather.withCities(rest)
                }
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: Weather.cities(prefs.weatherCities, "").length === 0
        variant: "label"
        text: weatherSection.t("bar.weather.cities.empty")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: weatherCityField

            Layout.fillWidth: true
            label: weatherSection.t("bar.weather.cities.add")
        }

        VitrailButton {
            objectName: "weatherCityAdd"

            Layout.alignment: Qt.AlignBottom
            variant: "tonal"
            icon: "add"
            text: weatherSection.t("action.add")
            enabled: weatherCityField.text.trim() !== ""
            onClicked: {
                var names = Weather.cities(prefs.weatherCities, "")
                names.push(weatherCityField.text)
                prefs.weatherCities = Weather.withCities(names)
                weatherCityField.text = ""
            }
        }
    }

    VitrailSelect {
        objectName: "weatherUnits"

        Layout.fillWidth: true
        label: weatherSection.t("bar.weather.units")
        options: [
            { key: "metric", label: weatherSection.t("bar.weather.units.metric") },
            { key: "imperial", label: weatherSection.t("bar.weather.units.imperial") }
        ]
        current: prefs.weatherUnits || "metric"
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.weatherUnits = key }
    }

    VitrailSelect {
        objectName: "weatherInterval"

        Layout.fillWidth: true
        label: weatherSection.t("bar.weather.interval")
        options: {
            var minutes = [15, 30, 60, 120, 360, 720]
            var now = Weather.intervalMinutes(prefs.weatherInterval)
            if (minutes.indexOf(now) < 0)
                minutes.push(now)
            minutes.sort(function (a, b) { return a - b })
            return minutes.map(function (value) {
                return { key: String(value),
                         label: weatherSection.t("bar.weather.intervalOption").replace("%1", value) }
            })
        }
        current: String(Weather.intervalMinutes(prefs.weatherInterval))
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.weatherInterval = Number(key) }
    }
}
