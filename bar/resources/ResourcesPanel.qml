import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "resources.js" as Resources

// The Resources popup: graphs or dual-arc cards for CPU, RAM and GPU (plus
// network in graphs mode), and the busiest processes as Vitrail cards with a
// two-step kill button. Ending is two steps: "End" sends SIGTERM; a process
// that is still there offers "Force quit", which asks for a confirmation before
// it sends SIGKILL. Nothing is ever killed without a click. A metric that is
// missing gets one calm line. The gear opens the element's block in the
// editor's Bar tab.
Item {
    id: root

    property var strings: ({})
    // The sampler's snapshot and history (ResourcesSampler).
    property var snapshot: ({})
    property var history: Resources.emptyHistory()
    // The `resourcesUnits` preference.
    property string units: "auto"
    // The popup presentation: graphs or arcs.
    property string popupStyle: "graphs"
    // The sampler's answer to the last kill: { ok } or { error: code }.
    property var killResult: ({})

    signal settingsRequested()
    // The user clicked End (force false: SIGTERM) or confirmed Force quit (true).
    signal killRequested(int pid, bool force)

    readonly property bool ready: Resources.ready(root.snapshot)
    readonly property var now: Resources.reading(root.snapshot)
    readonly property string resolvedPopupStyle: Resources.popupStyle(root.popupStyle)
    readonly property var arcCategories: [
        {
            icon: "speed",
            label: root.t("bar.resources.cpu"),
            detail: "",
            usageName: "cpuUsageArc",
            usageShare: Resources.percentShare(root.now.cpu),
            usageTone: "primary",
            usageText: Resources.percent(root.now.cpu),
            tempName: "cpuTempArc",
            tempShare: Resources.tempShare(root.now.cpuTemperature),
            tempText: Resources.temperature(root.now.cpuTemperature)
        },
        {
            icon: "memory",
            label: root.t("bar.resources.memory"),
            detail: Resources.memoryUsed(root.snapshot.memory, root.units, root.t),
            usageName: "memoryUsageArc",
            usageShare: Resources.percentShare(root.now.memory),
            usageTone: "info",
            usageText: Resources.percent(root.now.memory),
            tempName: "memoryTempArc",
            tempShare: Resources.tempShare(root.now.ramTemperature),
            tempText: Resources.temperature(root.now.ramTemperature)
        },
        {
            icon: "monitoring",
            label: root.t("bar.resources.gpu"),
            detail: "",
            usageName: "gpuUsageArc",
            usageShare: Resources.percentShare(root.now.gpu),
            usageTone: "primary",
            usageText: Resources.percent(root.now.gpu),
            tempName: "gpuTempArc",
            tempShare: Resources.tempShare(root.now.gpuTemperature),
            tempText: Resources.temperature(root.now.gpuTemperature)
        }
    ]
    readonly property var list: Resources.processes(root.snapshot)
    // Per pid: the kill button's stage ("sent", "confirm", "done"); absent is idle.
    property var stages: ({})
    readonly property string killProblem: root.killResult && root.killResult.error
                                          ? root.t(Resources.killError(root.killResult.error)) : ""

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    // Keep the delegates alive across ticks: a click that lands while the list
    // refreshes must still hit the same row.
    function syncRows() {
        var items = root.list
        while (rows.count > items.length)
            rows.remove(rows.count - 1)
        for (var i = 0; i < items.length; i++) {
            // A ListModel role keeps one type: a missing CPU share is -1.
            var item = { pid: items[i].pid, name: items[i].name,
                         cpu: items[i].cpu === null ? -1 : items[i].cpu,
                         memory: items[i].memory === null ? 0 : items[i].memory }
            if (i < rows.count)
                rows.set(i, item)
            else
                rows.append(item)
        }
        root.stages = Resources.prune(root.stages, items)
    }

    function press(pid) {
        var step = Resources.click(root.stages[String(pid)])
        var next = Object.assign({}, root.stages)
        next[String(pid)] = step.stage
        root.stages = next
        if (step.send !== "")
            root.killRequested(pid, step.send === "kill")
    }

    function abort(pid) {
        var next = Object.assign({}, root.stages)
        next[String(pid)] = Resources.cancel(root.stages[String(pid)])
        root.stages = next
    }

    onListChanged: root.syncRows()
    Component.onCompleted: root.syncRows()

    implicitWidth: VitrailTokens.size("display") * 14
    implicitHeight: body.implicitHeight

    ListModel {
        id: rows
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: "monitoring"
            title: root.t("bar.widget.resources")
            tone: root.ready ? "primary" : "muted"

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        VitrailText {
            objectName: "unavailable"

            Layout.fillWidth: true
            visible: !root.ready
            variant: "body"
            wrapMode: Text.WordWrap
            text: root.t("bar.resources.unreadable")
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.ready && root.resolvedPopupStyle === "graphs"
            spacing: VitrailTokens.popup.cardGap

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: cpuGraph.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: cpuGraph
                    objectName: "cpuGraph"

                    anchors.fill: parent
                    anchors.leftMargin: VitrailTokens.gap("md")
                    anchors.rightMargin: VitrailTokens.gap("md")
                    anchors.topMargin: VitrailTokens.popup.cardPadY
                    anchors.bottomMargin: VitrailTokens.popup.cardPadY
                    icon: "speed"
                    label: root.t("bar.resources.cpu")
                    valueText: Resources.percent(root.now.cpu)
                    secondValueText: root.now.cpuTemperature !== null ? Resources.temperature(root.now.cpuTemperature) : ""
                    values: root.history.cpu
                    second: root.history.cpuTemperature
                    tone: "primary"
                    secondTone: "warning"
                    missing: root.t("bar.resources.cpu.missing")
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: memoryGraph.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: memoryGraph
                    objectName: "memoryGraph"

                    anchors.fill: parent
                    anchors.leftMargin: VitrailTokens.gap("md")
                    anchors.rightMargin: VitrailTokens.gap("md")
                    anchors.topMargin: VitrailTokens.popup.cardPadY
                    anchors.bottomMargin: VitrailTokens.popup.cardPadY
                    icon: "memory"
                    label: root.t("bar.resources.memory")
                    valueText: Resources.memoryUsed(root.snapshot.memory, root.units, root.t)
                    secondValueText: root.now.ramTemperature !== null ? Resources.temperature(root.now.ramTemperature) : ""
                    values: root.history.memory
                    second: root.history.ramTemperature
                    tone: "info"
                    secondTone: "warning"
                    missing: root.t("bar.resources.memory.missing")
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: gpuGraph.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: gpuGraph
                    objectName: "gpuGraph"

                    anchors.fill: parent
                    anchors.leftMargin: VitrailTokens.gap("md")
                    anchors.rightMargin: VitrailTokens.gap("md")
                    anchors.topMargin: VitrailTokens.popup.cardPadY
                    anchors.bottomMargin: VitrailTokens.popup.cardPadY
                    icon: "monitoring"
                    label: root.t("bar.resources.gpu")
                    valueText: Resources.percent(root.now.gpu)
                    secondValueText: root.now.gpuTemperature !== null ? Resources.temperature(root.now.gpuTemperature) : ""
                    values: root.history.gpu
                    second: root.history.gpuTemperature
                    tone: "primary"
                    secondTone: "warning"
                    missing: root.t("bar.resources.gpu.missing")
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: networkGraph.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: networkGraph
                    objectName: "networkGraph"

                    anchors.fill: parent
                    anchors.leftMargin: VitrailTokens.gap("md")
                    anchors.rightMargin: VitrailTokens.gap("md")
                    anchors.topMargin: VitrailTokens.popup.cardPadY
                    anchors.bottomMargin: VitrailTokens.popup.cardPadY
                    icon: "swap_vert"
                    label: root.t("bar.resources.network")
                    valueText: Resources.networkLine(root.snapshot, root.units)
                    values: root.history.rx
                    second: root.history.tx
                    maximum: Resources.networkCeiling(root.history)
                    missing: root.t("bar.resources.network.missing")
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.ready && root.resolvedPopupStyle === "arcs"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.arcCategories

                delegate: PopupCard {
                    id: arcCard

                    required property var modelData

                    icon: arcCard.modelData.icon
                    tone: arcCard.modelData.usageTone
                    title: arcCard.modelData.label
                    caption: arcCard.modelData.detail

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("lg")

                        ColumnLayout {
                            objectName: arcCard.modelData.usageName

                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: VitrailTokens.size("display") * 2.4
                                implicitHeight: VitrailTokens.size("display") * 2.4

                                VitrailRing {
                                    anchors.fill: parent
                                    startAngle: 135
                                    sweepSpan: 270
                                    strokeWidth: VitrailTokens.gap("xs")
                                    value: arcCard.modelData.usageShare
                                    tone: arcCard.modelData.usageTone
                                }

                                VitrailText {
                                    objectName: "value"

                                    anchors.centerIn: parent
                                    variant: "label"
                                    font.weight: Font.DemiBold
                                    font.features: ({ "tnum": 1 })
                                    opacity: 1
                                    text: arcCard.modelData.usageText
                                }
                            }

                            VitrailText {
                                Layout.alignment: Qt.AlignHCenter
                                variant: "label"
                                text: root.t("bar.resources.usage")
                            }
                        }

                        ColumnLayout {
                            objectName: arcCard.modelData.tempName

                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: VitrailTokens.size("display") * 2.4
                                implicitHeight: VitrailTokens.size("display") * 2.4

                                VitrailRing {
                                    anchors.fill: parent
                                    startAngle: 135
                                    sweepSpan: 270
                                    strokeWidth: VitrailTokens.gap("xs")
                                    value: arcCard.modelData.tempShare
                                    tone: "warning"
                                }

                                VitrailText {
                                    objectName: "value"

                                    anchors.centerIn: parent
                                    variant: "label"
                                    font.weight: Font.DemiBold
                                    font.features: ({ "tnum": 1 })
                                    opacity: 1
                                    text: arcCard.modelData.tempText
                                }
                            }

                            VitrailText {
                                Layout.alignment: Qt.AlignHCenter
                                variant: "label"
                                text: root.t("bar.resources.tempShort")
                            }
                        }
                    }
                }
            }
        }

        VitrailText {
            Layout.fillWidth: true
            visible: root.ready
            variant: "label"
            opacity: 0.7
            text: root.t("bar.resources.top")
        }

        VitrailText {
            objectName: "noProcesses"

            Layout.fillWidth: true
            visible: root.ready && rows.count === 0
            variant: "label"
            opacity: 0.7
            wrapMode: Text.WordWrap
            text: root.t("bar.resources.top.empty")
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.ready && rows.count > 0
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: rows

                delegate: Rectangle {
                    id: row

                    required property int pid
                    required property string name
                    required property real cpu
                    required property real memory
                    readonly property string stage: root.stages[String(row.pid)] || ""

                    objectName: "processRow"

                    Layout.fillWidth: true
                    implicitHeight: rowContent.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", rowHover.hovered ? VitrailTokens.popup.cardHoverAlpha : VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", rowHover.hovered ? VitrailTokens.popup.cardHoverBorderAlpha : VitrailTokens.popup.cardBorderAlpha)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    HoverHandler {
                        id: rowHover
                    }

                    RowLayout {
                        id: rowContent

                        anchors.fill: parent
                        anchors.leftMargin: VitrailTokens.gap("md")
                        anchors.rightMargin: VitrailTokens.gap("md")
                        anchors.topMargin: VitrailTokens.popup.cardPadY
                        anchors.bottomMargin: VitrailTokens.popup.cardPadY
                        spacing: VitrailTokens.gap("sm")

                        VitrailIcon {
                            icon: "apps"
                            size: "sm"
                            tone: "muted"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            VitrailText {
                                objectName: "name"

                                Layout.fillWidth: true
                                variant: "body"
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                text: row.name
                            }

                            RowLayout {
                                spacing: VitrailTokens.gap("sm")

                                VitrailText {
                                    objectName: "cpu"

                                    variant: "label"
                                    color: VitrailTokens.color("primary")
                                    font.features: ({ "tnum": 1 })
                                    text: Resources.percent(row.cpu < 0 ? null : row.cpu)
                                }

                                VitrailText {
                                    objectName: "memory"

                                    variant: "label"
                                    color: VitrailTokens.color("info")
                                    font.features: ({ "tnum": 1 })
                                    text: Resources.bytes(row.memory, root.units, "memory")
                                }
                            }
                        }

                        VitrailButton {
                            objectName: "cancel"

                            visible: row.stage === "confirm"
                            variant: "plain"
                            tone: "secondary"
                            size: "sm"
                            icon: "close"
                            onClicked: root.abort(row.pid)
                        }

                        VitrailButton {
                            objectName: "kill"

                            variant: "tonal"
                            tone: row.stage === "confirm" ? "error" : "secondary"
                            size: "sm"
                            enabled: row.stage !== "done"
                            icon: row.stage === "confirm" ? "warning" : "close"
                            text: root.t(Resources.killKey(row.stage))
                            onClicked: root.press(row.pid)
                        }
                    }
                }
            }
        }

        VitrailText {
            objectName: "killError"

            Layout.fillWidth: true
            visible: root.killProblem !== ""
            variant: "label"
            wrapMode: Text.WordWrap
            text: root.killProblem
        }
    }
}
