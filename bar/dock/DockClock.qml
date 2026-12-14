import QtQuick
import "../kit"
import "../kit/composed"
import "../kit/clock.js" as Clock

// Display-only clock widget inside the dock, scaled proportionally to fit
// the dock's cell size while keeping a hover date tooltip.
Item {
    id: root

    property date now: new Date()
    property string language: "en"
    property var clock: ({})
    property real cellSize: VitrailTokens.dock.icon + 2 * VitrailTokens.gap("xs")
    property bool vertical: false
    property real tooltipOriginX: 0
    property real tooltipOriginY: 0
    readonly property string tooltip: Clock.formatDate(root.now, (root.clock && root.clock.dateFormat) || "long", root.language, (root.clock && root.clock.dateFormatCustom) || "")
    readonly property string tooltipDetail: ""

    readonly property real naturalW: Math.max(1, clockView.implicitWidth)
    readonly property real naturalH: Math.max(1, clockView.implicitHeight)
    readonly property real fitScale: root.vertical ? Math.min(1, root.cellSize / root.naturalW)
                                                   : Math.min(1, root.cellSize / root.naturalH)

    signal hoverChanged(bool on)
    signal contextMenuRequested()

    implicitWidth: root.vertical ? root.cellSize
                                 : Math.max(root.cellSize, Math.ceil(root.naturalW * root.fitScale) + 2 * VitrailTokens.gap("xs"))
    implicitHeight: root.vertical ? Math.max(root.cellSize, Math.ceil(root.naturalH * root.fitScale) + 2 * VitrailTokens.gap("xs"))
                                  : root.cellSize

    VitrailClock {
        id: clockView

        anchors.centerIn: parent
        transformOrigin: Item.Center
        scale: root.fitScale
        size: "sm"
        compactAnalog: !root.vertical
        now: root.now
        language: root.language
        variant: (root.clock && root.clock.style) || "full"
        timeFormat: (root.clock && root.clock.format) || "24h"
        showAmPm: root.clock ? root.clock.amPm !== false : true
        dateFormat: (root.clock && root.clock.dateFormat) || "long"
        dateFormatCustom: (root.clock && root.clock.dateFormatCustom) || ""
        analogBackground: (root.clock && root.clock.analogBg) || "circle"
        analogHands: (root.clock && root.clock.analogHands) || "classic"
        backgroundOpacity: root.clock && root.clock.bgOpacity !== undefined ? root.clock.bgOpacity : 1
        edgeMargin: root.clock && root.clock.analogMargin !== undefined ? root.clock.analogMargin : 0.5
        showDate: !root.clock || root.clock.showDate !== false
        showSeconds: !root.clock || root.clock.showSeconds !== false
        fontFamily: (root.clock && root.clock.font) || ""
        fontWeight: (root.clock && root.clock.weight) || ""
        italic: root.clock ? root.clock.italic === true : false
    }

    HoverHandler {
        id: hover

        onHoveredChanged: root.hoverChanged(hovered)
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.contextMenuRequested()
    }
}
