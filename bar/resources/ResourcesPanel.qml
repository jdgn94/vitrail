import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "resources.js" as Resources

// The Resources popup: 2x2 mosaic of graphs or concentric dual-arc cards for
// CPU, RAM, GPU and network, and the busiest processes as Vitrail cards with a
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
    readonly property var arcCategories: {
        var netRate = root.snapshot && root.snapshot.rate ? root.snapshot.rate : null
        var rxRate = netRate ? Resources.number(netRate.rx) : null
        var txRate = netRate ? Resources.number(netRate.tx) : null
        var netCeiling = Math.max(1, Resources.networkCeiling(root.history))
        var rxText = Resources.bytes(rxRate, root.units, "network")
        var txText = Resources.bytes(txRate, root.units, "network")
        return [
            {
                icon: "speed",
                label: root.t("bar.resources.cpu"),
                detail: "",
                hardwareName: Resources.cpuName(root.snapshot),
                hardwareSpecs: Resources.cpuSpecs(root.snapshot),
                usageName: "cpuUsageArc",
                usageShare: Resources.percentShare(root.now.cpu),
                usageTone: "primary",
                usageText: Resources.percent(root.now.cpu),
                tempName: "cpuTempArc",
                tempShare: Resources.tempShare(root.now.cpuTemperature),
                tempTone: "warning",
                tempText: Resources.temperature(root.now.cpuTemperature)
            },
            {
                icon: "memory",
                label: root.t("bar.resources.memory"),
                detail: Resources.memoryUsed(root.snapshot.memory, root.units, root.t),
                hardwareName: Resources.memoryName(root.snapshot, root.units),
                hardwareSpecs: Resources.memorySpecs(root.snapshot, root.units, root.t),
                usageName: "memoryUsageArc",
                usageShare: Resources.percentShare(root.now.memory),
                usageTone: "info",
                usageText: Resources.percent(root.now.memory),
                tempName: "memoryTempArc",
                tempShare: Resources.tempShare(root.now.ramTemperature),
                tempTone: "warning",
                tempText: Resources.temperature(root.now.ramTemperature)
            },
            {
                icon: "monitoring",
                label: root.t("bar.resources.gpu"),
                detail: "",
                hardwareName: Resources.gpuName(root.snapshot),
                hardwareSpecs: Resources.gpuSpecs(root.snapshot, root.units),
                usageName: "gpuUsageArc",
                usageShare: Resources.percentShare(root.now.gpu),
                usageTone: "primary",
                usageText: Resources.percent(root.now.gpu),
                tempName: "gpuTempArc",
                tempShare: Resources.tempShare(root.now.gpuTemperature),
                tempTone: "warning",
                tempText: Resources.temperature(root.now.gpuTemperature)
            },
            {
                icon: "swap_vert",
                label: root.t("bar.resources.network"),
                detail: "",
                hardwareName: Resources.networkName(root.snapshot),
                hardwareSpecs: Resources.networkSpecs(root.snapshot),
                usageName: "networkRxArc",
                usageShare: rxRate !== null && rxRate >= 0 ? Math.min(1, rxRate / netCeiling) : -1,
                usageTone: "primary",
                usageText: rxText === "--" ? "--" : "↓ " + rxText + "/s",
                tempName: "networkTxArc",
                tempShare: txRate !== null && txRate >= 0 ? Math.min(1, txRate / netCeiling) : -1,
                tempTone: "info",
                tempText: txText === "--" ? "--" : "↑ " + txText + "/s"
            }
        ]
    }
    readonly property var list: Resources.processes(root.snapshot)
    // Per pid: the kill button's stage ("sent", "confirm", "done"); absent is idle.
    property var stages: ({})
    readonly property string killProblem: root.killResult && root.killResult.error
                                          ? root.t(Resources.killError(root.killResult.error)) : ""
    readonly property real tileSide: Math.max(144, Math.min(196, Math.round(((root.width > 0 ? root.width : root.implicitWidth) - VitrailTokens.popup.cardGap) / 2)))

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

    implicitWidth: 396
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

        GridLayout {
            id: graphGrid
            objectName: "resourcesGraphGrid"

            Layout.fillWidth: true
            visible: root.ready && root.resolvedPopupStyle === "graphs"
            columns: 2
            columnSpacing: VitrailTokens.popup.cardGap
            rowSpacing: VitrailTokens.popup.cardGap

            Rectangle {
                id: cpuTile

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.preferredHeight: root.tileSide
                implicitHeight: root.tileSide
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: cpuGraph
                    objectName: "cpuGraph"

                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("sm")
                    tileMode: true
                    icon: "speed"
                    label: root.t("bar.resources.cpu")
                    hardwareName: Resources.cpuName(root.snapshot)
                    hardwareSpecs: Resources.cpuSpecs(root.snapshot)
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
                id: memoryTile

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.preferredHeight: root.tileSide
                implicitHeight: root.tileSide
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: memoryGraph
                    objectName: "memoryGraph"

                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("sm")
                    tileMode: true
                    icon: "memory"
                    label: root.t("bar.resources.memory")
                    hardwareName: Resources.memoryName(root.snapshot, root.units)
                    hardwareSpecs: Resources.memorySpecs(root.snapshot, root.units, root.t)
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
                id: gpuTile

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.preferredHeight: root.tileSide
                implicitHeight: root.tileSide
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: gpuGraph
                    objectName: "gpuGraph"

                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("sm")
                    tileMode: true
                    icon: "monitoring"
                    label: root.t("bar.resources.gpu")
                    hardwareName: Resources.gpuName(root.snapshot)
                    hardwareSpecs: Resources.gpuSpecs(root.snapshot, root.units)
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
                id: networkTile

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.preferredHeight: root.tileSide
                implicitHeight: root.tileSide
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                ResourcesGraph {
                    id: networkGraph
                    objectName: "networkGraph"

                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("sm")
                    tileMode: true
                    icon: "swap_vert"
                    label: root.t("bar.resources.network")
                    hardwareName: Resources.networkName(root.snapshot)
                    hardwareSpecs: Resources.networkSpecs(root.snapshot)
                    valueText: Resources.networkLine(root.snapshot, root.units)
                    values: root.history.rx
                    second: root.history.tx
                    maximum: Resources.networkCeiling(root.history)
                    missing: root.t("bar.resources.network.missing")
                }
            }
        }

        GridLayout {
            id: arcGrid
            objectName: "resourcesArcGrid"

            Layout.fillWidth: true
            visible: root.ready && root.resolvedPopupStyle === "arcs"
            columns: 2
            columnSpacing: VitrailTokens.popup.cardGap
            rowSpacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.arcCategories

                delegate: Rectangle {
                    id: arcTile

                    required property var modelData
                    readonly property var usageFamily: VitrailVariants.tone[arcTile.modelData.usageTone] || VitrailVariants.tone.primary
                    readonly property color usageColor: VitrailTokens.color(arcTile.usageFamily.role, VitrailTokens.color("foreground", "transparent"))
                    readonly property var tempFamily: VitrailVariants.tone[arcTile.modelData.tempTone] || VitrailVariants.tone.warning
                    readonly property color tempColor: VitrailTokens.color(arcTile.tempFamily.role, VitrailTokens.color("foreground", "transparent"))

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: root.tileSide
                    implicitHeight: root.tileSide
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 12
                                color: Qt.alpha(arcTile.usageColor, 0.14)

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: arcTile.modelData.icon
                                    size: "sm"
                                    container: false
                                    tone: arcTile.modelData.usageTone
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                variant: "label"
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                text: arcTile.modelData.label
                            }

                            VitrailText {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.maximumWidth: Math.max(56, Math.round((arcTile.width > 0 ? arcTile.width : root.tileSide) * 0.48))
                                visible: arcTile.modelData.detail !== ""
                                variant: "label"
                                opacity: 0.7
                                elide: Text.ElideRight
                                text: arcTile.modelData.detail
                            }
                        }

                        Item {
                            id: arcStage

                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            readonly property real outerDiameter: Math.max(Math.min(96, arcStage.height), Math.min(arcStage.width, arcStage.height))
                            readonly property real outerStroke: Math.max(7, Math.round(outerDiameter * 0.085))
                            readonly property real innerGap: 4
                            readonly property real innerDiameter: Math.max(56, outerDiameter - 2 * outerStroke - 2 * innerGap)
                            readonly property real innerStroke: Math.max(6, Math.round(outerStroke * 0.8))
                            readonly property real innerCavity: Math.max(44, arcStage.innerDiameter - 2 * arcStage.innerStroke - 6)

                            Item {
                                objectName: arcTile.modelData.usageName

                                anchors.centerIn: parent
                                width: arcStage.outerDiameter
                                height: arcStage.outerDiameter

                                VitrailRing {
                                    objectName: "ring"

                                    anchors.fill: parent
                                    startAngle: 135
                                    sweepSpan: 270
                                    strokeWidth: arcStage.outerStroke
                                    value: arcTile.modelData.usageShare
                                    tone: arcTile.modelData.usageTone
                                }

                                VitrailText {
                                    objectName: "value"

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.verticalCenter
                                    anchors.bottomMargin: 1
                                    width: arcStage.innerCavity
                                    horizontalAlignment: Text.AlignHCenter
                                    fontSizeMode: Text.HorizontalFit
                                    minimumPixelSize: 10
                                    elide: Text.ElideRight
                                    variant: arcTile.modelData.usageText.length > 6 ? "label" : "body"
                                    font.weight: Font.Bold
                                    font.features: ({ "tnum": 1 })
                                    color: arcTile.usageColor
                                    opacity: 1
                                    text: arcTile.modelData.usageText
                                }
                            }

                            Item {
                                objectName: arcTile.modelData.tempName

                                anchors.centerIn: parent
                                width: arcStage.innerDiameter
                                height: arcStage.innerDiameter

                                VitrailRing {
                                    objectName: "ring"

                                    anchors.fill: parent
                                    startAngle: 135
                                    sweepSpan: 270
                                    strokeWidth: arcStage.innerStroke
                                    value: arcTile.modelData.tempShare
                                    tone: arcTile.modelData.tempTone
                                }

                                VitrailText {
                                    objectName: "value"

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.verticalCenter
                                    anchors.topMargin: 2
                                    width: arcStage.innerCavity
                                    horizontalAlignment: Text.AlignHCenter
                                    fontSizeMode: Text.HorizontalFit
                                    minimumPixelSize: 9
                                    elide: Text.ElideRight
                                    variant: "label"
                                    font.weight: Font.DemiBold
                                    font.features: ({ "tnum": 1 })
                                    color: arcTile.tempColor
                                    opacity: 1
                                    text: arcTile.modelData.tempText
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            visible: arcTile.modelData.hardwareName !== "" || arcTile.modelData.hardwareSpecs !== ""

                            VitrailText {
                                objectName: "hardwareName"

                                Layout.fillWidth: true
                                visible: arcTile.modelData.hardwareName !== ""
                                horizontalAlignment: Text.AlignHCenter
                                variant: "label"
                                font.weight: Font.Medium
                                opacity: 0.88
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: arcTile.modelData.hardwareName
                            }

                            VitrailText {
                                objectName: "hardwareSpecs"

                                Layout.fillWidth: true
                                visible: arcTile.modelData.hardwareSpecs !== ""
                                horizontalAlignment: Text.AlignHCenter
                                variant: "label"
                                opacity: 0.62
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                font.features: ({ "tnum": 1 })
                                text: arcTile.modelData.hardwareSpecs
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
