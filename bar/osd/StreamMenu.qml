import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../network"
import "audio.js" as Audio

// The output menu of one application, opened with a right click on its volume:
// the global default first, then every output the device card shows (a card's
// ports, so both monitors are choices, plus the sinks no port covers). A pick
// moves every stream of the app there and closes the menu.
Item {
    id: root

    // OsdController: the same outputs the device card reads, and the move.
    property var controller
    // The app's group { name, nodes } from the controller.
    property var group: null
    // The row the menu belongs to: it sits beside it.
    property var anchorItem: null
    property var strings: ({})
    // The OSD layer: it shows the tooltip of a name longer than its row.
    property var hintHost: null

    signal picked(var choice)
    signal closed()

    readonly property bool hovered: hover.hovered
    readonly property var appName: root.group ? String(root.group.name || "") : ""
    readonly property var current: root.controller && root.group
                                    ? root.controller.groupSink(root.group)
                                    : -1
    readonly property int defaultId: root.controller && root.controller.sink
                                     ? root.controller.sink.id : -1
    // The rows: the global output, then the card's own list (ports and sinks).
    readonly property var rows: {
        var out = [{ key: "default", id: root.defaultId, label: root.t("osd.outputDefault"),
                     form: "default", active: root.current === root.defaultId || root.current < 0 }]
        var list = root.controller && root.controller.outputs ? root.controller.outputs : []
        for (var i = 0; i < list.length; i++) {
            var entry = list[i] || ({})
            out.push({ key: entry.kind === "sink" ? "sink" : "route",
                       kind: entry.kind, device: entry.device, profile: entry.profile,
                       profileName: entry.profileName, sink: entry.sink,
                       label: entry.label, form: entry.form, icon: entry.icon, detail: entry.detail,
                       active: entry.sink !== null && entry.sink !== undefined
                               && entry.sink === root.current && root.current !== root.defaultId })
        }
        return out
    }
    readonly property var anchor: root.anchorItem
                                    ? root.anchorItem.mapToItem(null, 0, 0,
                                                                root.anchorItem.width,
                                                                root.anchorItem.height)
                                    : null
    readonly property real gap: VitrailTokens.gap("sm")
    readonly property real windowWidth: root.Window.window ? root.Window.window.width : 600
    readonly property real windowHeight: root.Window.window ? root.Window.window.height : 600

    implicitWidth: VitrailTokens.osd.card
    implicitHeight: board.implicitHeight + 2 * VitrailTokens.gap("md")
    width: implicitWidth
    height: implicitHeight

    // Beside the card, level with the row; left when the screen has no room.
    x: {
        if (root.anchor === null)
            return 0
        var right = root.anchor.x + root.anchor.width + root.gap
        if (right + root.width <= root.windowWidth - root.gap)
            return right
        var left = root.anchor.x - root.width - root.gap
        if (left >= root.gap)
            return left
        return Math.max(root.gap, Math.min(root.windowWidth - root.width - root.gap, right))
    }
    y: {
        if (root.anchor === null)
            return 0
        return Math.max(root.gap, Math.min(root.windowHeight - root.height - root.gap, root.anchor.y))
    }

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function pick(row) {
        if (!row)
            return
        root.picked(row)
        root.closed()
    }

    HoverHandler {
        id: hover

        onHoveredChanged: {
            if (hover.hovered)
                closeTimer.stop()
            else
                closeTimer.restart()
        }
    }

    // The pointer left the menu: it goes, unless it comes back in time.
    Timer {
        id: closeTimer

        interval: VitrailTokens.osd.extension
        onTriggered: root.closed()
    }

    // No surface of its own: the OSD's liquid skin draws the card, as it does
    // for the device card this menu comes from.
    ColumnLayout {
        id: board

        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        VitrailText {
            Layout.fillWidth: true
            Layout.leftMargin: VitrailTokens.gap("sm")
            Layout.rightMargin: VitrailTokens.gap("sm")
            variant: "label"
            elide: Text.ElideRight
            text: root.appName
        }

        Scroller {
            Repeater {
                model: root.rows

                delegate: Entry {
                    id: row

                    required property var modelData

                    width: parent.width
                    icon: row.modelData.form === "default" ? "volume_up" : Audio.deviceIcon(row.modelData)
                    trailingIcon: row.modelData.active ? "radio_button_checked" : "radio_button_unchecked"
                    active: !!row.modelData.active
                    title: String(row.modelData.label || "")
                    onTriggered: root.pick(row.modelData)
                    onHovered: function (on) {
                        if (root.hintHost === null)
                            return
                        root.hintHost.deviceHint(on && row.elided ? row.title : "", row)
                    }
                }
            }
        }
    }
}
