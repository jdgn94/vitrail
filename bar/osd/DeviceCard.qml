import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../network"
import "audio.js" as Audio

// The card that opens beside the volume or microphone slider: every output
// (or input) device, the default one marked; a click makes a device the
// default.
ColumnLayout {
    id: root

    // OsdController: names the devices and sets the default.
    property var controller
    property bool output: true
    property var strings: ({})
    // The OSD layer: it shows the tooltip of a name longer than its row.
    property var hintHost: null
    // An app's output menu: the OSD layer hosts it beside the row.
    signal streamMenuRequested(var group, var rowItem)

    // The card lists what the controller read when it opened: the output ports
    // (both monitors) or the microphones. Nothing is watched, so the rows never
    // shift; while that read is in flight the live nodes are not shown (they
    // would be the wrong list), only if it fails and nothing arrives.
    readonly property var outputs: {
        var list = root.controller.outputs || []
        if (list.length > 0 || root.controller.reading)
            return list
        return (root.controller.sinks || []).map(function (node) {
            return { kind: "sink", sink: node.id, label: root.controller.name(node),
                     detail: "", icon: "", active: !!root.controller.sink
                                                      && node.id === root.controller.sink.id }
        })
    }
    readonly property var devices: root.output ? root.outputs : root.inputList()
    readonly property var current: root.output ? root.controller.sink : root.controller.source

    // The microphones read when the card opened; the live nodes only if that
    // read failed and returned nothing.
    function inputList() {
        var list = root.controller.inputs || []
        if (list.length > 0 || root.controller.reading)
            return list
        return (root.controller.sources || []).map(function (node) {
            return { id: node.id, label: root.controller.name(node),
                     active: !!root.controller.source && node.id === root.controller.source.id }
        })
    }
    // The apps with an open stream: one row each, if the preference allows.
    readonly property var apps: root.output ? root.controller.outputApps : root.controller.inputApps
    readonly property bool showApps: root.output ? root.controller.showOutputApps
                                                 : root.controller.showInputApps
    readonly property bool hasApps: root.showApps && root.apps.length > 0

    spacing: VitrailTokens.gap("xs")

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Scroller {
        Repeater {
            model: root.devices

            delegate: Entry {
                id: row

                required property var modelData

                width: parent.width
                // The device's kind leads; the radio (the chosen one) trails.
                icon: root.output ? Audio.deviceIcon(row.modelData) : "mic"
                trailingIcon: row.active ? "radio_button_checked" : "radio_button_unchecked"
                active: root.output ? !!row.modelData.active
                                    : (!!root.current && row.modelData.id === root.current.id)
                title: String(row.modelData.label || "")
                onTriggered: {
                    if (root.output)
                        root.controller.pickOutputEntry(row.modelData)
                    else
                        root.controller.pickInputEntry(row.modelData)
                }
                onHovered: function (on) {
                    if (root.hintHost === null)
                        return
                    root.hintHost.deviceHint(on && row.elided ? row.title : "", row)
                }
            }
        }
    }

    // The apps that are playing (or using the microphone), one row each.
    VitrailText {
        Layout.fillWidth: true
        Layout.leftMargin: VitrailTokens.gap("sm")
        visible: root.hasApps
        variant: "label"
        text: root.t(root.output ? "osd.apps" : "osd.micApps")
    }

    Scroller {
        visible: root.hasApps
        visibleRows: 4

        Repeater {
            model: root.apps

            delegate: AppRow {
                id: appRow

                required property var modelData

                width: parent.width
                group: modelData
                onOutputRequested: root.streamMenuRequested(modelData, appRow)
                step: root.controller.appStep
                iconSource: root.controller.iconSource(modelData)
                tooltip: modelData.name
                onFocusRequested: root.controller.focusApp(modelData)
                onMuteRequested: root.controller.toggleAppMute(modelData)
                onMoved: function (value) { root.controller.setAppVolume(modelData, value / 100) }
            }
        }
    }
}
