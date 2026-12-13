import QtQuick
import Quickshell
import Quickshell.Io
import "../media"
import "."
import "dashboard.js" as Dash

// The dashboard host: runs the two services while the popup is open and keeps
// the content (Dashboard.qml) free of Quickshell, so the content is testable.
//   performance: every 2 s while its tab is shown
//   weather:     every 15 min while its tab is shown (the service caches too)
// Nothing runs while the popup is closed or its tab is not the one on screen.
Item {
    id: root

    property bool open: false
    property var strings: ({})
    property string language: "en"
    property string clockFormat: "24h"
    property bool clockAmPm: true
    property string dateFormat: "long"
    property string dateFormatCustom: ""
    property string clockWidgetStyle: "full"
    property string clockAnalogBg: "circle"
    property string clockAnalogHands: "classic"
    property real clockBgOpacity: 1
    property real clockAnalogMargin: 0.5
    property bool clockShowDate: true
    property bool clockShowSeconds: true
    property string clockFont: ""
    property string clockWeight: ""
    property bool clockItalic: false
    property var mediaPlayer: null
    property var mediaPlayers: []
    property int mediaIndex: 0
    property string mediaStyle: "disc"
    // The shell's clock engine: the popup only draws and asks.
    property var timerEngine: null
    // The clock popup's widgets, in order (bar.ini `dashboardWidgets`).
    property string dashboardWidgets: ""
    // The bar popup body for a widget key (the shell's own panel components).
    property var panelFor: function (key) { return null }
    // Asks the shell to refresh the data a tab needs when it comes up.
    property var refreshFor: function (key) {}

    signal playerChosen(int index)
    signal settingsRequested()

    property var weather: ({})
    property var resources: ({})

    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    function refreshWeather() {
        if (!weatherProcess.running)
            weatherProcess.running = true
    }

    function refreshResources() {
        if (!resourcesProcess.running)
            resourcesProcess.running = true
    }

    Dashboard {
        id: panel

        anchors.fill: parent
        weather: root.weather
        resources: root.resources
        strings: root.strings
        language: root.language
        clockFormat: root.clockFormat
        clockAmPm: root.clockAmPm
        dateFormat: root.dateFormat
        dateFormatCustom: root.dateFormatCustom
        clockWidgetStyle: root.clockWidgetStyle
        clockAnalogBg: root.clockAnalogBg
        clockAnalogHands: root.clockAnalogHands
        clockBgOpacity: root.clockBgOpacity
        clockAnalogMargin: root.clockAnalogMargin
        clockShowDate: root.clockShowDate
        clockShowSeconds: root.clockShowSeconds
        clockFont: root.clockFont
        clockWeight: root.clockWeight
        clockItalic: root.clockItalic
        mediaPlayer: root.mediaPlayer
        mediaPlayers: root.mediaPlayers
        mediaIndex: root.mediaIndex
        mediaStyle: root.mediaStyle
        timerEngine: root.timerEngine
        dashboardWidgets: root.dashboardWidgets
        panelFor: root.panelFor
        mediaPanel: mediaComponent
        onPlayerChosen: function (index) { root.playerChosen(index) }
        onSettingsRequested: root.settingsRequested()
    }

    // A tab that comes up (or the popup that opens on one) asks for its data.
    // The engines that are always live (media, the clock) ignore the ask. The
    // first ask waits for the dashboard's own completed handler, which lands on
    // the first shown tab.
    Connections {
        target: panel

        function onCurrentTabChanged() { root.refreshFor(panel.currentTab) }
    }

    onOpenChanged: if (root.open) root.refreshFor(panel.currentTab)
    Component.onCompleted: Qt.callLater(function () {
        if (root.open)
            root.refreshFor(panel.currentTab)
    })

    Timer {
        interval: 2000
        repeat: true
        running: root.open && panel.currentTab === "performance"
        triggeredOnStart: true
        onTriggered: root.refreshResources()
    }

    Timer {
        interval: 900000
        repeat: true
        running: root.open && panel.currentTab === "weather"
        triggeredOnStart: true
        onTriggered: root.refreshWeather()
    }

    Process {
        id: weatherProcess

        command: ["python3", "-m", "vitrail.weather", "state"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: root.weather = Dash.parse(this.text)
        }
    }

    Process {
        id: resourcesProcess

        command: ["python3", "-m", "vitrail.resources", "state"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: root.resources = Dash.parse(this.text)
        }
    }

    // The media panel lives here, where MPRIS is available; the content only
    // places what it is given.
    Component {
        id: mediaComponent

        MediaPanel {
            player: root.mediaPlayer
            players: root.mediaPlayers
            index: root.mediaIndex
            style: root.mediaStyle
            strings: root.strings
            onPlayerChosen: function (index) { root.playerChosen(index) }
        }
    }
}
