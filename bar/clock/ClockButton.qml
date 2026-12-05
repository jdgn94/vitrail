import QtQuick
import Quickshell
import "../kit"
import "../kit/base"
import "../kit/clock.js" as Clock

// The time in the centre of the bar: hours over minutes on a vertical bar,
// one line on a horizontal one. A click opens the dashboard, whose header is
// the big clock and the date.
Item {
    id: root

    property bool vertical: false
    property bool opened: false
    property string language: "en"
    property var strings: ({})
    property string timeFormat: "24h"
    property bool showAmPm: true
    property string dateFormat: "long"
    property string dateFormatCustom: ""

    signal clicked()

    readonly property alias hovered: hover.hovered
    readonly property alias pressed: area.pressed

    // What the pointer reads: today's full date, and what the click opens.
    property string tooltip: Clock.formatDate(clock.date, root.dateFormat, root.language, root.dateFormatCustom)
    property string tooltipDetail: root.t("dashboard.title")

    implicitWidth: label.implicitWidth + 2 * VitrailTokens.gap("sm")
    implicitHeight: label.implicitHeight + 2 * VitrailTokens.gap("xs")

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        radius: VitrailTokens.radius / 2
        visible: root.opened || root.hovered
        color: VitrailTokens.solid("primary", root.opened ? 0.16 : 0.08)

        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
    }

    VitrailText {
        id: label

        anchors.centerIn: parent
        variant: "body"
        horizontalAlignment: Text.AlignHCenter
        lineHeight: 0.9
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        color: root.opened ? VitrailTokens.color("primary") : VitrailTokens.color("foreground")
        text: Clock.formatBarTime(clock.date, root.timeFormat, root.showAmPm, root.vertical)
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: area

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
