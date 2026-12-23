pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../kit/clock.js" as Clock
import "../calendar/calendar.js" as Calendar
import "../weather/weather.js" as Weather

// Lockscreen & AOD exclusive widget L4 (glance): Pixel-style "At a Glance"
// summary combining date, weather, and next upcoming event across inline,
// stacked, and minimal styles with privacy masking and monochrome AOD support.
Item {
    id: root

    property date now: new Date()
    property string language: "en"
    property var weather: ({})
    property var calendarEvents: []
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showDate: true
    property bool showWeather: true
    property bool showEvent: true
    property bool privacyMasked: false
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property string effectiveStyle: (root.variant === "stacked" || root.variant === "minimal")
                                           ? root.variant : "inline"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real padX: root.effectiveStyle === "minimal" ? VitrailTokens.gap("xs")
                               : (root.size === "sm" ? VitrailTokens.gap("sm")
                                  : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md")))
    readonly property real padY: root.effectiveStyle === "minimal" ? VitrailTokens.gap("xs")
                               : (root.size === "sm" ? VitrailTokens.gap("xs")
                                  : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm")))
    readonly property color fgColor: root.monochrome
                                     ? "#ffffff"
                                     : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: root.monochrome
                                        ? Qt.rgba(1, 1, 1, 0.72)
                                        : VitrailTokens.color("muted", "#9aa0a6")
    readonly property color accentColor: root.monochrome
                                         ? "#ffffff"
                                         : VitrailTokens.color("primary", "#a8c7fa")
    readonly property color bgColor: root.monochrome
                                     ? "#000000"
                                     : VitrailTokens.color("surface", "#1d2024")
    readonly property color borderColor: root.monochrome
                                         ? Qt.rgba(1, 1, 1, 0.28)
                                         : VitrailTokens.solid("foreground", 0.14)

    readonly property string dateLabel: root.showDate
                                        ? Clock.formatDate(root.now, root.size === "lg" ? "long" : "short", root.language)
                                        : ""
    readonly property bool hasRealWeather: Weather.ready(root.weather)
    readonly property bool usingSampleWeather: root.previewSample && !root.hasRealWeather
    readonly property string weatherIcon: root.hasRealWeather
                                          ? Weather.iconOf(Weather.current(root.weather).code)
                                          : (root.usingSampleWeather ? "partly_cloudy_day" : "")
    readonly property string tempLabel: {
        if (!root.showWeather)
            return ""
        if (root.hasRealWeather) {
            var temp = Math.round(Weather.current(root.weather).temperature)
            var unit = Weather.units(root.weather).temperature || "°"
            return temp + unit
        }
        return root.usingSampleWeather ? "22°" : ""
    }
    readonly property var nextRealEvent: {
        var todayKey = Calendar.dateKey(root.now)
        var list = root.calendarEvents && root.calendarEvents.length > 0 ? root.calendarEvents : []
        var upcoming = Calendar.upcomingEvents(list, todayKey, 1)
        return upcoming.length > 0 ? upcoming[0] : null
    }
    readonly property var nextEvent: root.nextRealEvent
                                     ? root.nextRealEvent
                                     : (root.previewSample ? Calendar.sampleEvents(root.now)[0] : null)
    readonly property string eventLabel: {
        if (!root.showEvent || !root.nextEvent)
            return ""
        if (root.privacyMasked)
            return root.t("glance.eventHidden")
        var title = String(root.nextEvent.title || "").trim()
        if (title === "")
            return ""
        var time = (!root.nextEvent.allDay && root.nextEvent.startTime) ? String(root.nextEvent.startTime).trim() : ""
        return time !== "" ? (title + " · " + time) : title
    }
    readonly property bool hasAny: root.dateLabel !== "" || root.tempLabel !== "" || root.eventLabel !== ""
    readonly property string stackedHeadline: root.eventLabel !== "" ? root.eventLabel : root.dateLabel
    readonly property string stackedSubLeft: root.eventLabel !== "" ? root.dateLabel : ""

    implicitWidth: root.effectiveStyle === "stacked"
                   ? (root.size === "sm" ? 300 : (root.size === "lg" ? 440 : 380))
                   : Math.min(root.size === "sm" ? 340 : (root.size === "lg" ? 520 : 440),
                              Math.max(180, inlineRow.implicitWidth + 2 * root.padX))
    implicitHeight: root.hasAny
                    ? ((root.effectiveStyle === "stacked" ? stackedCol.implicitHeight : inlineRow.implicitHeight)
                       + 2 * root.padY)
                    : 0
    visible: root.hasAny

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Rectangle {
        id: cardBg

        objectName: "desktopGlanceBg"
        anchors.fill: parent
        visible: root.effectiveStyle !== "minimal" && opacity > 0.01
        opacity: root.clampedBgOpacity
        radius: root.effectiveStyle === "inline" ? Math.min(height / 2, 32) : VitrailTokens.radius
        color: root.bgColor
        border.width: opacity > 0.05 ? 1 : 0
        border.color: root.borderColor

        Behavior on opacity {
            enabled: !root.monochrome
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    // --- Inline & Minimal style ---------------------------------------------
    RowLayout {
        id: inlineRow

        objectName: "desktopGlanceInline"
        visible: root.effectiveStyle !== "stacked"
        anchors.centerIn: parent
        width: Math.min(parent.width > 0 ? parent.width - 2 * root.padX : 420,
                        root.size === "sm" ? 320 : (root.size === "lg" ? 480 : 400))
        spacing: VitrailTokens.gap("xs")

        VitrailText {
            visible: root.dateLabel !== ""
            variant: root.size === "sm" ? "label" : "body"
            family: root.fontFamily
            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
            italic: root.italic
            color: root.fgColor
            text: root.dateLabel
        }

        VitrailText {
            visible: root.dateLabel !== "" && (root.tempLabel !== "" || root.eventLabel !== "")
            variant: "label"
            color: root.mutedColor
            text: "·"
        }

        VitrailIcon {
            visible: root.tempLabel !== "" && root.weatherIcon !== ""
            icon: root.weatherIcon
            pixelSize: root.size === "sm" ? 14 : (root.size === "lg" ? 18 : 16)
            container: false
            color: root.accentColor
        }

        VitrailText {
            visible: root.tempLabel !== ""
            variant: root.size === "sm" ? "label" : "body"
            family: root.fontFamily
            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
            italic: root.italic
            color: root.fgColor
            text: root.tempLabel
        }

        VitrailText {
            visible: root.tempLabel !== "" && root.eventLabel !== ""
            variant: "label"
            color: root.mutedColor
            text: "·"
        }

        VitrailIcon {
            visible: root.eventLabel !== ""
            icon: root.privacyMasked ? "visibility_off" : "calendar_month"
            pixelSize: root.size === "sm" ? 13 : 15
            container: false
            color: root.mutedColor
        }

        VitrailText {
            Layout.fillWidth: true
            visible: root.eventLabel !== ""
            variant: root.size === "sm" ? "label" : "body"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            color: root.mutedColor
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.eventLabel
        }
    }

    // --- Stacked style (Pixel At-a-Glance) ----------------------------------
    ColumnLayout {
        id: stackedCol

        objectName: "desktopGlanceStacked"
        visible: root.effectiveStyle === "stacked"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.padX
        anchors.rightMargin: root.padX
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("xs")

            VitrailIcon {
                visible: root.eventLabel !== "" && root.privacyMasked
                icon: "visibility_off"
                pixelSize: root.size === "sm" ? 15 : 18
                container: false
                color: root.mutedColor
            }

            VitrailText {
                Layout.fillWidth: true
                variant: root.size === "sm" ? "body" : (root.size === "lg" ? "title" : "subtitle")
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                color: root.fgColor
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.stackedHeadline
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.stackedSubLeft !== "" || root.tempLabel !== ""
            spacing: VitrailTokens.gap("xs")

            VitrailText {
                visible: root.stackedSubLeft !== ""
                variant: root.size === "lg" ? "body" : "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.mutedColor
                text: root.stackedSubLeft
            }

            VitrailText {
                visible: root.stackedSubLeft !== "" && root.tempLabel !== ""
                variant: "label"
                color: root.mutedColor
                text: "·"
            }

            VitrailIcon {
                visible: root.tempLabel !== "" && root.weatherIcon !== ""
                icon: root.weatherIcon
                pixelSize: root.size === "lg" ? 17 : 14
                container: false
                color: root.accentColor
            }

            VitrailText {
                visible: root.tempLabel !== ""
                variant: root.size === "lg" ? "body" : "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.mutedColor
                text: root.tempLabel
            }

            Item { Layout.fillWidth: true }
        }
    }
}
