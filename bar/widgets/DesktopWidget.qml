import QtQuick
import "../kit"
import "../kit/clock.js" as Clock
import "../widgets.js" as Registry

// One widget of the desktop, chosen by id from the shared registry
// (bar/widgets.js). The desktop document says where it goes, its size and its
// style (bar/layouts.js); this host resolves those to the same components the
// dashboard and the panel use.
Item {
    id: root

    property string widgetId: ""
    property string size: "md"
    property real widgetScale: 1
    property real customWidth: 0
    property real customHeight: 0
    property string style: ""
    property string analogBg: ""
    property string analogHands: ""
    property real bgOpacity: -1
    property real edgeMargin: -1
    property var showDate: null
    property var showSeconds: null
    // The widget's own typography (bar/layouts.js): a family ("" inherits the
    // shell's), a weight ("" inherits the variant's) and italic.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property var strings: ({})

    // The clock and the calendar.
    property date now: new Date()
    property date month: new Date()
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

    // The services.
    property var weather: ({})
    property var readings: ({})

    // The clock widgets' engine.
    property var timerEngine: null

    // The player.
    property var mediaPlayer: null
    property var mediaPlayers: []
    property int mediaIndex: 0
    property string mediaStyle: "disc"

    // The quick toggles and the notes.
    property bool wifiOn: false
    property bool bluetoothOn: false
    property bool bluetoothPresent: false
    property bool micMuted: false
    property bool airplaneOn: false
    property bool dnd: false
    property string notes: ""
    // The picture the image widget shows: the monitor's wallpaper from the
    // library (the image widget stays a placeholder for a video).
    property string imageSource: ""

    signal playerChosen(int index)
    signal quickToggled(string key)
    signal noteAdded(string note)
    signal noteRemoved(int index)

    // The desktop document gives a point, a size, a scale and a style; the
    // widget's natural height comes from its content and its base width from
    // the registry (bar/widgets.js), the same number the editor canvas uses.
    readonly property real effectiveScale: Math.max(0.5, Math.min(2.5,
        Number(root.widgetScale) > 0 ? Number(root.widgetScale)
                                     : (root.size === "sm" ? 0.85 : (root.size === "lg" ? 1.25 : 1))))
    readonly property bool isAnalogClock: root.widgetId === "clock"
                                          && Clock.isAnalog(root.style !== "" ? root.style : root.clockWidgetStyle)
    readonly property real baseWidth: Registry.widthOf(root.widgetId, "md")
    readonly property real contentScale: root.isAnalogClock ? 1 : root.effectiveScale
    readonly property real analogDialSize: {
        if (!root.isAnalogClock)
            return 0
        if (root.customWidth > 0 && root.customHeight > 0)
            return Math.round(Math.min(root.customWidth, root.customHeight))
        if (root.customWidth > 0)
            return Math.round(root.customWidth)
        if (root.customHeight > 0)
            return Math.round(root.customHeight)
        return Math.round(VitrailTokens.clock.dial.md * root.effectiveScale)
    }
    readonly property real preferredWidth: root.customWidth > 0
                                           ? Math.round(root.customWidth)
                                           : (root.isAnalogClock
                                              ? root.analogDialSize
                                              : Math.ceil(root.baseWidth * root.contentScale))
    // The player, the toggles and the notes are the panel's own widgets; their
    // file pulls in the shell's services, so only those ids load it.
    readonly property bool panelBacked: root.widgetId === "media"
                                         || root.widgetId === "toggles"
                                         || root.widgetId === "notes"

    implicitWidth: root.customWidth > 0
                   ? Math.round(root.customWidth)
                   : Math.ceil(Math.max(root.isAnalogClock ? 0 : root.baseWidth,
                                        loader.implicitWidth,
                                        panelLoader.implicitWidth) * root.contentScale)
    implicitHeight: root.customHeight > 0
                    ? Math.round(root.customHeight)
                    : Math.ceil(Math.max(loader.implicitHeight,
                                         panelLoader.implicitHeight) * root.contentScale)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Loader {
        id: loader

        width: root.width / root.contentScale
        height: root.height / root.contentScale
        scale: root.contentScale
        transformOrigin: Item.TopLeft
        sourceComponent: root.panelBacked ? null
                       : root.widgetId === "clock" ? clockWidget
                       : root.widgetId === "calendar" ? calendarWidget
                       : root.widgetId === "weather" ? weatherWidget
                       : root.widgetId === "resources" ? resourcesWidget
                       : root.widgetId === "pomodoro" ? pomodoroWidget
                       : root.widgetId === "timer" ? timerWidget
                       : root.widgetId === "image" ? imageWidget
                       : null
    }

    Loader {
        id: panelLoader

        width: root.width / root.contentScale
        height: root.height / root.contentScale
        scale: root.contentScale
        transformOrigin: Item.TopLeft
        active: root.panelBacked
        source: root.panelBacked ? "DesktopPanelWidget.qml" : ""
        onLoaded: item.host = root
    }

    Component {
        id: clockWidget

        DashboardClock {
            width: loader.width
            height: loader.height
            now: root.now
            language: root.language
            size: "md"
            dialDiameter: root.analogDialSize
            variant: root.style
            defaultStyle: root.clockWidgetStyle
            timeFormat: root.clockFormat
            showAmPm: root.clockAmPm
            dateFormat: root.dateFormat
            dateFormatCustom: root.dateFormatCustom
            analogBackground: root.analogBg !== "" ? root.analogBg : root.clockAnalogBg
            analogHands: root.analogHands !== "" ? root.analogHands : root.clockAnalogHands
            backgroundOpacity: root.bgOpacity >= 0 ? root.bgOpacity : root.clockBgOpacity
            edgeMargin: root.edgeMargin >= 0 ? root.edgeMargin : root.clockAnalogMargin
            showDate: root.showDate === true || root.showDate === false ? root.showDate : root.clockShowDate
            showSeconds: root.showSeconds === true || root.showSeconds === false ? root.showSeconds : root.clockShowSeconds
            fontFamily: root.fontFamily !== "" ? root.fontFamily : root.clockFont
            fontWeight: root.fontWeight !== "" ? root.fontWeight : root.clockWeight
            italic: root.italic || root.clockItalic
        }
    }

    Component {
        id: calendarWidget

        DashboardCalendar {
            width: loader.width
            height: loader.height
            now: root.now
            shown: root.month
            language: root.language
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
            todayText: root.t("clock.today")
            onPageRequested: function (step) {
                root.month = new Date(root.month.getFullYear(), root.month.getMonth() + step, 1)
            }
            onTodayRequested: root.month = new Date()
        }
    }

    Component {
        id: weatherWidget

        DashboardWeather {
            width: loader.width
            height: loader.height
            weather: root.weather
            strings: root.strings
            language: root.language
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
        }
    }

    Component {
        id: resourcesWidget

        DashboardResources {
            width: loader.width
            height: loader.height
            readings: root.readings
            strings: root.strings
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
        }
    }

    Component {
        id: pomodoroWidget

        DashboardFocus {
            width: loader.width
            height: loader.height
            engine: root.timerEngine
            kind: "pomodoro"
            strings: root.strings
            now: root.now.getTime()
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
        }
    }

    Component {
        id: timerWidget

        DashboardFocus {
            width: loader.width
            height: loader.height
            engine: root.timerEngine
            kind: "timer"
            strings: root.strings
            now: root.now.getTime()
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
        }
    }

    Component {
        id: imageWidget

        DesktopImage {
            width: loader.width
            height: loader.height
            source: root.imageSource
            size: root.size
            variant: root.style
            strings: root.strings
        }
    }
}
