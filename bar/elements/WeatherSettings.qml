import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../weather/weather.js" as Weather

// weather element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: weatherSection

    elementId: "weather"
    objectName: "weatherSettings"

    Layout.fillWidth: true

    // The city search: it waits for the typing to stop (searchTimer) and
    // ignores an answer that belongs to a query the user has already changed.
    property var suggestions: []
    property bool searching: false
    property bool searched: false
    property int searchToken: 0
    property bool suppressSearch: false

    function setCityText(text) {
        weatherSection.suppressSearch = true
        weatherCityField.text = text
        weatherSection.suppressSearch = false
    }

    function clearSuggestions() {
        weatherSection.searchToken += 1
        weatherSection.suggestions = []
        weatherSection.searching = false
        weatherSection.searched = false
    }

    // Only runs from the debounce timer: one request per pause, and a response
    // from an earlier query never replaces the current one.
    function searchCity() {
        var query = weatherCityField.text.trim()
        if (query.length < 2) {
            weatherSection.clearSuggestions()
            return
        }
        weatherSection.searchToken += 1
        var token = weatherSection.searchToken
        weatherSection.searching = true
        weatherSection.searched = false
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            if (token !== weatherSection.searchToken)
                return
            weatherSection.searching = false
            weatherSection.searched = true
            weatherSection.suggestions = request.status === 200
                                                ? Weather.places(request.responseText) : []
        }
        request.ontimeout = function () {
            if (token !== weatherSection.searchToken)
                return
            weatherSection.searching = false
            weatherSection.searched = true
            weatherSection.suggestions = []
        }
        request.timeout = 8000
        request.open("GET", Weather.searchUrl(query, 6))
        request.send()
    }

    function addCity() {
        var name = weatherCityField.text.trim()
        if (name === "")
            return
        var names = Weather.cities(prefs.weatherCities, "")
        names.push(name)
        prefs.weatherCities = Weather.withCities(names)
        weatherSection.clearSuggestions()
        weatherSection.setCityText("")
    }

    function pickCity(suggestion) {
        weatherSection.setCityText(suggestion.name)
        weatherSection.clearSuggestions()
    }

    Timer {
        id: searchTimer

        objectName: "weatherCitySearchTimer"
        interval: VitrailTokens.duration("slow") * 2
        onTriggered: weatherSection.searchCity()
    }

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
            foreground: colors.foreground
            muted: colors.muted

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

    // The city search: the field searches a moment after the typing stops; a
    // suggestion fills the name, and Add is the one action, centred under it.
    VitrailField {
        id: weatherCityField

        objectName: "weatherCitySearch"
        Layout.fillWidth: true
        label: weatherSection.t("bar.weather.cities.search")
        placeholder: weatherSection.t("bar.weather.cities.add")
        leadingIcon: "search"
        onTextChanged: {
            if (weatherSection.suppressSearch)
                return
            weatherSection.suggestions = []
            weatherSection.searched = false
            weatherSection.searchToken += 1
            weatherSection.searching = false
            if (weatherCityField.text.trim().length >= 2)
                searchTimer.restart()
            else
                searchTimer.stop()
        }
        onAccepted: weatherSection.addCity()
        onEscaped: {
            weatherSection.clearSuggestions()
            weatherSection.setCityText("")
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: weatherSection.searching
        variant: "label"
        opacity: 0.7
        text: weatherSection.t("bar.weather.cities.searching")
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        visible: weatherSection.suggestions.length > 0

        Repeater {
            model: weatherSection.suggestions

            delegate: VitrailButton {
                required property var modelData

                objectName: "weatherCitySuggestion"
                Layout.fillWidth: true
                variant: "text"
                tone: "secondary"
                size: "sm"
                icon: "place"
                text: modelData.label
                onClicked: weatherSection.pickCity(modelData)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: !weatherSection.searching && weatherSection.searched
                 && weatherSection.suggestions.length === 0
                 && weatherCityField.text.trim().length >= 2
        variant: "label"
        text: weatherSection.t("bar.weather.cities.noResults")
    }

    VitrailButton {
        objectName: "weatherCityAdd"

        Layout.alignment: Qt.AlignHCenter
        variant: "tonal"
        icon: "add"
        text: weatherSection.t("action.add")
        enabled: weatherCityField.text.trim() !== ""
        onClicked: weatherSection.addCity()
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
        foreground: colors.foreground
        accent: colors.primary
        panel: colors.surfaceHigh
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
        foreground: colors.foreground
        accent: colors.primary
        panel: colors.surfaceHigh
        onSelected: function (key) { prefs.weatherInterval = Number(key) }
    }
}
