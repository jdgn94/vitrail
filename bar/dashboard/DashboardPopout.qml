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
    property var mediaOptions: ({})
    property var calendarEvents: []
    property var calendarOptions: ({})
    // The shell's clock engine: the popup only draws and asks.
    property var timerEngine: null
    // The clock popup's widgets, in order (bar.ini `dashboardWidgets`).
    property string dashboardWidgets: ""
    // The bar popup body for a widget key (the shell's own panel components).
    property var panelFor: function (key) { return null }
    // Asks the shell to refresh the data a tab needs when it comes up.
    property var refreshFor: function (key) {}

    signal playerChosen(int index)
    signal focusPlayerRequested(string desktopEntry, string identity)
    signal settingsRequested()
    signal calendarOpenAppRequested()
    signal calendarSyncRequested()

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
        calendarEvents: root.calendarEvents
        calendarOptions: root.calendarOptions
        timerEngine: root.timerEngine
        dashboardWidgets: root.dashboardWidgets
        panelFor: root.panelFor
        mediaPanel: mediaComponent
        onPlayerChosen: function (index) { root.playerChosen(index) }
        onSettingsRequested: root.settingsRequested()
        onCalendarOpenAppRequested: root.calendarOpenAppRequested()
        onCalendarSyncRequested: root.calendarSyncRequested()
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
            style: root.mediaOptions && root.mediaOptions.style ? String(root.mediaOptions.style) : root.mediaStyle
            sliderStyle: root.mediaOptions && root.mediaOptions.sliderStyle ? String(root.mediaOptions.sliderStyle) : "wave"
            adaptiveColors: root.mediaOptions && root.mediaOptions.adaptiveColors !== undefined ? root.mediaOptions.adaptiveColors === true : false
            idleMode: root.mediaOptions && root.mediaOptions.idleMode ? String(root.mediaOptions.idleMode) : "show"
            showShuffleLoop: root.mediaOptions && root.mediaOptions.showShuffleLoop !== undefined ? root.mediaOptions.showShuffleLoop !== false : true
            showTime: root.mediaOptions && root.mediaOptions.showTime !== undefined ? root.mediaOptions.showTime !== false : true
            showAppChip: root.mediaOptions && root.mediaOptions.showAppChip !== undefined ? root.mediaOptions.showAppChip !== false : true
            showArtist: root.mediaOptions && root.mediaOptions.showArtist !== undefined ? root.mediaOptions.showArtist !== false : true
            animateArt: root.mediaOptions && root.mediaOptions.animateArt !== undefined ? root.mediaOptions.animateArt !== false : true
            marquee: root.mediaOptions && root.mediaOptions.marquee !== undefined ? root.mediaOptions.marquee !== false : true
            bgOpacity: root.mediaOptions && root.mediaOptions.bgOpacity !== undefined && Number(root.mediaOptions.bgOpacity) >= 0 ? Number(root.mediaOptions.bgOpacity) : 1.0
            strings: root.strings
            onPlayerChosen: function (index) { root.playerChosen(index) }
            onFocusPlayerRequested: function (entry, ident) { root.focusPlayerRequested(entry, ident) }
        }
    }
}
