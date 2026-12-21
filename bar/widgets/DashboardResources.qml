pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../dashboard/dashboard.js" as Dash
import "../resources"
import "../resources/resources.js" as Resources

// Multi-style system resources widget shared by the Clock Dashboard (unframed
// legacy readout) and Desktop / Lockscreen / AOD surfaces across 4 M3E styles
// (mosaic, arcs, bars, pills) with configurable metrics, hardware specs, and
// sample preview mode.
Item {
    id: root

    property var readings: ({})
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    // The widget's own typography; empty values keep the variant's look.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    property var history: null
    property string units: "auto"
    property real bgOpacity: 1.0
    property var metricsFilter: null
    property bool showHardware: true
    property bool framed: true
    property bool previewSample: false

    readonly property bool hasRealReadings: !!(root.readings && root.readings.memory)
    readonly property bool usingSample: root.previewSample && !root.hasRealReadings
    readonly property var effectiveReadings: root.usingSample ? Resources.sampleSnapshot() : (root.readings || ({}))
    readonly property var effectiveHistory: root.usingSample
                                          ? Resources.sampleHistory()
                                          : (root.history || Resources.push(Resources.emptyHistory(), root.effectiveReadings, 1))
    readonly property bool hasResources: !!(root.effectiveReadings && root.effectiveReadings.memory)
    readonly property var selectedMetrics: Resources.cleanWidgetMetrics(root.metricsFilter)
    readonly property bool legacyDashboard: !root.framed
                                          && (root.variant === "" || root.variant === "full" || root.variant === "compact")
    readonly property string effectiveStyle: {
        if (root.legacyDashboard)
            return "legacy"
        if (root.variant === "arcs")
            return "arcs"
        if (root.variant === "bars" || root.variant === "full")
            return "bars"
        if (root.variant === "pills" || root.variant === "compact")
            return "pills"
        return "mosaic"
    }

    readonly property var nowReading: Resources.reading(root.effectiveReadings)
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property bool showCardFrame: root.framed
                                        && !root.legacyDashboard
                                        && root.clampedBgOpacity > 0.01
    readonly property real pad: root.showCardFrame
                              ? (root.effectiveStyle === "pills"
                                 ? VitrailTokens.gap("sm")
                                 : (root.size === "sm"
                                    ? VitrailTokens.gap("sm")
                                    : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))))
                              : 0

    // Legacy dashboard rows (preserving Dashboard.qml compatibility).
    readonly property var legacyMetrics: {
        var data = root.effectiveReadings || ({})
        var rows = [
            { key: "cpu", icon: "speed", label: root.t("dashboard.cpu"), value: Dash.percent(data.cpu) },
            { key: "memory", icon: "memory", label: root.t("dashboard.memory"), value: Dash.usage(data.memory) },
            { key: "temperature", icon: "thermostat", label: root.t("dashboard.temperature"),
              value: Dash.temperature(data.temperature, "°C") },
            { key: "disk", icon: "storage", label: root.t("dashboard.disk"), value: Dash.usage(data.disk) },
            { key: "network", icon: "swap_vert", label: root.t("dashboard.network"), value: Dash.network(data.network) }
        ]
        return root.variant === "compact" ? rows.slice(0, 3) : rows
    }

    // Unified descriptor map for the 4 redesigned desktop styles (keyed by
    // metric id so Repeaters over `selectedMetrics` keep delegates alive across ticks).
    readonly property var metricMap: {
        var snap = root.effectiveReadings || ({})
        var hist = root.effectiveHistory || Resources.emptyHistory()
        var now = root.nowReading
        var netRate = snap.rate || null
        var rxRate = netRate ? Resources.number(netRate.rx) : null
        var txRate = netRate ? Resources.number(netRate.tx) : null
        var netCeiling = Math.max(1, Resources.networkCeiling(hist))
        var rxShort = rxRate !== null ? "↓ " + Resources.rate(rxRate, root.units) : "--"
        var txShort = txRate !== null ? "↑ " + Resources.rate(txRate, root.units) : "--"
        var cName = root.showHardware ? Resources.cpuName(snap) : ""
        var cSpecs = root.showHardware ? Resources.cpuSpecs(snap) : ""
        var mName = root.showHardware ? Resources.memoryName(snap, root.units) : ""
        var mSpecs = root.showHardware ? Resources.memorySpecs(snap, root.units, root.tFmt) : ""
        var gName = root.showHardware ? Resources.gpuName(snap) : ""
        var gSpecs = root.showHardware ? Resources.gpuSpecs(snap, root.units) : ""
        var nName = root.showHardware ? Resources.networkName(snap) : ""
        var nSpecs = root.showHardware ? Resources.networkSpecs(snap) : ""
        var dSpecs = root.showHardware ? Resources.diskFree(snap.disk, root.units, root.tFmt) : ""
        if (dSpecs === "--")
            dSpecs = ""
        return {
            cpu: {
                key: "cpu",
                icon: "speed",
                label: root.labelOr("bar.resources.cpu", "CPU"),
                pillLabel: root.labelOr("bar.resources.cpu", "CPU"),
                tone: "primary",
                secondTone: "warning",
                share: Resources.percentShare(now.cpu),
                secondShare: Resources.tempShare(now.cpuTemperature),
                valueText: Resources.percent(now.cpu),
                secondValueText: now.cpuTemperature !== null ? Resources.temperature(now.cpuTemperature) : "",
                arcOuterText: Resources.percent(now.cpu),
                arcInnerText: Resources.temperature(now.cpuTemperature),
                pillValue: Resources.percent(now.cpu),
                hasSecond: true,
                values: hist.cpu || [],
                secondValues: hist.cpuTemperature || [],
                maximum: 100,
                missing: root.labelOr("bar.resources.cpu.missing", "The CPU load cannot be read on this machine."),
                hardwareName: cName,
                hardwareSpecs: cSpecs,
                barSubtitle: root.joinSpecs(cName, cSpecs)
            },
            memory: {
                key: "memory",
                icon: "memory",
                label: root.labelOr("bar.resources.memory", "Memory"),
                pillLabel: "RAM",
                tone: "info",
                secondTone: "warning",
                share: Resources.percentShare(now.memory),
                secondShare: Resources.tempShare(now.ramTemperature),
                valueText: Resources.percent(now.memory),
                secondValueText: now.ramTemperature !== null ? Resources.temperature(now.ramTemperature) : "",
                arcOuterText: Resources.percent(now.memory),
                arcInnerText: Resources.temperature(now.ramTemperature),
                pillValue: Resources.percent(now.memory),
                hasSecond: true,
                values: hist.memory || [],
                secondValues: hist.ramTemperature || [],
                maximum: 100,
                missing: root.labelOr("bar.resources.memory.missing", "The memory use cannot be read on this machine."),
                hardwareName: mName,
                hardwareSpecs: mSpecs,
                barSubtitle: root.joinSpecs(mName, mSpecs)
            },
            gpu: {
                key: "gpu",
                icon: "monitoring",
                label: root.labelOr("bar.resources.gpu", "GPU"),
                pillLabel: root.labelOr("bar.resources.gpu", "GPU"),
                tone: "primary",
                secondTone: "warning",
                share: Resources.percentShare(now.gpu),
                secondShare: Resources.tempShare(now.gpuTemperature),
                valueText: Resources.percent(now.gpu),
                secondValueText: now.gpuTemperature !== null ? Resources.temperature(now.gpuTemperature) : "",
                arcOuterText: Resources.percent(now.gpu),
                arcInnerText: Resources.temperature(now.gpuTemperature),
                pillValue: Resources.percent(now.gpu),
                hasSecond: true,
                values: hist.gpu || [],
                secondValues: hist.gpuTemperature || [],
                maximum: 100,
                missing: root.labelOr("bar.resources.gpu.missing", "No GPU sensor was found on this machine."),
                hardwareName: gName,
                hardwareSpecs: gSpecs,
                barSubtitle: root.joinSpecs(gName, gSpecs)
            },
            network: {
                key: "network",
                icon: "swap_vert",
                label: root.labelOr("bar.resources.network", "Network"),
                pillLabel: "",
                tone: "primary",
                secondTone: "info",
                share: rxRate !== null && rxRate >= 0 ? Math.min(1, rxRate / netCeiling) : -1,
                secondShare: txRate !== null && txRate >= 0 ? Math.min(1, txRate / netCeiling) : -1,
                valueText: Resources.networkLine(snap, root.units),
                secondValueText: "",
                arcOuterText: rxShort,
                arcInnerText: txShort,
                pillValue: rxShort,
                hasSecond: true,
                values: hist.rx || [],
                secondValues: hist.tx || [],
                maximum: netCeiling,
                missing: root.labelOr("bar.resources.network.missing", "No network traffic can be read yet."),
                hardwareName: nName,
                hardwareSpecs: nSpecs,
                barSubtitle: root.joinSpecs(nName, nSpecs)
            },
            disk: {
                key: "disk",
                icon: "storage",
                label: root.labelOr("bar.resources.disk", "Disk"),
                pillLabel: "",
                tone: "info",
                secondTone: "warning",
                share: Resources.percentShare(now.disk),
                secondShare: -1,
                valueText: Resources.percent(now.disk),
                secondValueText: "",
                arcOuterText: Resources.percent(now.disk),
                arcInnerText: "",
                pillValue: Resources.percent(now.disk),
                hasSecond: false,
                values: hist.disk || [],
                secondValues: null,
                maximum: 100,
                missing: root.labelOr("bar.resources.disk.missing", "The disk cannot be read."),
                hardwareName: "",
                hardwareSpecs: dSpecs,
                barSubtitle: dSpecs
            }
        }
    }

    readonly property var look: ({
        sm: { label: "label", value: "label", symbol: "sm", barH: 4, badge: 24, iconPx: 14 },
        md: { label: "label", value: "body", symbol: "sm", barH: 5, badge: 28, iconPx: 16 },
        lg: { label: "body", value: "subtitle", symbol: "md", barH: 6, badge: 32, iconPx: 18 }
    })[root.size] || ({ label: "label", value: "body", symbol: "sm", barH: 5, badge: 28, iconPx: 16 })

    readonly property real activeStyleHeight: {
        if (root.effectiveStyle === "legacy")
            return performanceColumn.implicitHeight
        if (root.effectiveStyle === "arcs")
            return arcsStyle.implicitHeight
        if (root.effectiveStyle === "bars")
            return barsStyle.implicitHeight
        if (root.effectiveStyle === "pills")
            return pillsStyle.implicitHeight
        return mosaicStyle.implicitHeight
    }

    implicitWidth: root.effectiveStyle === "bars" ? 320
                 : (root.effectiveStyle === "pills" ? 340
                    : (root.effectiveStyle === "legacy" ? performanceColumn.implicitWidth : 360))
    implicitHeight: (root.hasResources ? root.activeStyleHeight : performanceEmpty.implicitHeight) + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function labelOr(key, fallback) {
        var value = root.strings[key]
        return value !== undefined && value !== "" ? value : fallback
    }

    function tFmt(key) {
        var fallbacks = {
            "bar.resources.disk.free": "%1 free of %2",
            "bar.resources.memory.used": "%1 of %2",
            "bar.resources.memory.free": "%1 free"
        }
        var value = root.strings[key]
        if (value !== undefined && value !== "")
            return value
        return fallbacks[key] !== undefined ? fallbacks[key] : key
    }

    function joinSpecs(name, specs) {
        if (name !== "" && specs !== "")
            return name + " · " + specs
        return name !== "" ? name : specs
    }

    // --- Card background (desktop styles) ------------------------------------
    Rectangle {
        id: cardBg

        objectName: "resourcesCardBg"
        anchors.fill: parent
        visible: root.showCardFrame
        radius: VitrailTokens.radius
        opacity: root.clampedBgOpacity
        color: VitrailTokens.color("surface", "#1d2024")
        border.width: 1
        border.color: VitrailTokens.solid("foreground", 0.14)
    }

    // --- Empty state ---------------------------------------------------------
    ColumnLayout {
        id: performanceEmpty

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")
        visible: !root.hasResources

        VitrailIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "monitoring"
            size: "xl"
            tone: "muted"
        }

        VitrailText {
            objectName: "dashboardPerformanceEmpty"
            Layout.alignment: Qt.AlignHCenter
            variant: "content"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            text: root.t("dashboard.performance.empty")
            wrapMode: Text.WordWrap
        }
    }

    // --- Active data container -----------------------------------------------
    Item {
        id: dataContainer

        objectName: "dashboardPerformanceData"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: root.pad
        visible: root.hasResources

        // 0. LEGACY DASHBOARD (Clock Dashboard tab, unframed)
        ColumnLayout {
            id: performanceColumn

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: VitrailTokens.gap("sm")
            visible: root.effectiveStyle === "legacy"

            Repeater {
                model: root.legacyMetrics

                delegate: RowLayout {
                    id: legacyRow

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailIcon {
                        icon: legacyRow.modelData.icon
                        size: root.look.symbol
                        tone: "secondary"
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: root.look.label
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        elide: Text.ElideRight
                        text: legacyRow.modelData.label
                    }

                    VitrailText {
                        objectName: root.effectiveStyle === "legacy" ? ("dashboardValue_" + legacyRow.modelData.key) : ""
                        variant: root.look.value
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        font.features: ({ "tnum": 1 })
                        text: legacyRow.modelData.value
                    }
                }
            }
        }

        // 1. MOSAIC (2-column grid of equal square tonal sparkline tiles)
        Item {
            id: mosaicStyle

            objectName: "resourcesMosaicStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "mosaic"
            readonly property real tileGap: VitrailTokens.popup.cardGap
            readonly property real availWidth: (root.width > 0 ? root.width : 360) - 2 * root.pad
            readonly property real tileSide: Math.max(136, Math.min(176, Math.floor((availWidth - tileGap) / 2)))
            implicitHeight: mosaicGrid.implicitHeight

            GridLayout {
                id: mosaicGrid

                anchors.horizontalCenter: parent.horizontalCenter
                columns: 2
                columnSpacing: mosaicStyle.tileGap
                rowSpacing: mosaicStyle.tileGap

                Repeater {
                    model: root.selectedMetrics

                    delegate: Rectangle {
                        id: mosaicTile

                        required property string modelData
                        readonly property var card: root.metricMap[mosaicTile.modelData] || ({})

                        Layout.preferredWidth: mosaicStyle.tileSide
                        Layout.preferredHeight: mosaicStyle.tileSide
                        implicitWidth: mosaicStyle.tileSide
                        implicitHeight: mosaicStyle.tileSide
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                        border.width: 1
                        border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                        ResourcesGraph {
                            objectName: root.effectiveStyle === "mosaic" ? ("mosaicGraph_" + mosaicTile.modelData) : ""
                            anchors.fill: parent
                            anchors.margins: VitrailTokens.gap("sm")
                            tileMode: true
                            icon: mosaicTile.card.icon || "monitoring"
                            label: mosaicTile.card.label || ""
                            hardwareName: mosaicTile.card.hardwareName || ""
                            hardwareSpecs: mosaicTile.card.hardwareSpecs || ""
                            valueText: mosaicTile.card.valueText || "--"
                            secondValueText: mosaicTile.card.secondValueText || ""
                            values: mosaicTile.card.values || []
                            second: mosaicTile.card.secondValues !== undefined ? mosaicTile.card.secondValues : null
                            maximum: mosaicTile.card.maximum || 100
                            tone: mosaicTile.card.tone || "primary"
                            secondTone: mosaicTile.card.secondTone || "warning"
                            missing: mosaicTile.card.missing || ""
                            fontFamily: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                        }
                    }
                }
            }
        }

        // 2. ARCS (2-column grid of equal square concentric dual-ring tiles)
        Item {
            id: arcsStyle

            objectName: "resourcesArcsStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "arcs"
            readonly property real tileGap: VitrailTokens.popup.cardGap
            readonly property real availWidth: (root.width > 0 ? root.width : 360) - 2 * root.pad
            readonly property real tileSide: Math.max(136, Math.min(176, Math.floor((availWidth - tileGap) / 2)))
            implicitHeight: arcsGrid.implicitHeight

            GridLayout {
                id: arcsGrid

                anchors.horizontalCenter: parent.horizontalCenter
                columns: 2
                columnSpacing: arcsStyle.tileGap
                rowSpacing: arcsStyle.tileGap

                Repeater {
                    model: root.selectedMetrics

                    delegate: Rectangle {
                        id: arcTile

                        required property string modelData
                        readonly property var card: root.metricMap[arcTile.modelData] || ({})
                        readonly property var primaryFamily: VitrailVariants.tone[arcTile.card.tone] || VitrailVariants.tone.primary
                        readonly property color primaryColor: VitrailTokens.color(arcTile.primaryFamily.role, VitrailTokens.color("foreground", "transparent"))
                        readonly property var secondFamily: VitrailVariants.tone[arcTile.card.secondTone] || VitrailVariants.tone.warning
                        readonly property color secondColor: VitrailTokens.color(arcTile.secondFamily.role, VitrailTokens.color("foreground", "transparent"))

                        Layout.preferredWidth: arcsStyle.tileSide
                        Layout.preferredHeight: arcsStyle.tileSide
                        implicitWidth: arcsStyle.tileSide
                        implicitHeight: arcsStyle.tileSide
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
                                spacing: VitrailTokens.gap("xs")

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    radius: 11
                                    color: Qt.alpha(arcTile.primaryColor, 0.14)

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        icon: arcTile.card.icon || "monitoring"
                                        size: "sm"
                                        container: false
                                        tone: arcTile.card.tone || "primary"
                                    }
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    elide: Text.ElideRight
                                    text: arcTile.card.label || ""
                                }
                            }

                            Item {
                                id: arcStage

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                readonly property real outerDiameter: Math.max(58, Math.min(arcStage.width, arcStage.height))
                                readonly property real outerStroke: Math.max(6, Math.round(outerDiameter * 0.085))
                                readonly property real innerGap: 4
                                readonly property real innerDiameter: Math.max(42, outerDiameter - 2 * outerStroke - 2 * innerGap)
                                readonly property real innerStroke: Math.max(5, Math.round(outerStroke * 0.8))
                                readonly property real innerCavity: Math.max(34, innerDiameter - 2 * innerStroke - 6)

                                Item {
                                    objectName: root.effectiveStyle === "arcs" ? ("arcsOuter_" + arcTile.modelData) : ""
                                    anchors.centerIn: parent
                                    width: arcStage.outerDiameter
                                    height: arcStage.outerDiameter

                                    VitrailRing {
                                        anchors.fill: parent
                                        startAngle: 135
                                        sweepSpan: 270
                                        strokeWidth: arcStage.outerStroke
                                        value: arcTile.card.share !== undefined ? arcTile.card.share : -1
                                        tone: arcTile.card.tone || "primary"
                                    }

                                    VitrailText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.verticalCenter: arcTile.card.hasSecond ? undefined : parent.verticalCenter
                                        anchors.bottom: arcTile.card.hasSecond ? parent.verticalCenter : undefined
                                        anchors.bottomMargin: arcTile.card.hasSecond ? 1 : 0
                                        width: arcStage.innerCavity
                                        horizontalAlignment: Text.AlignHCenter
                                        fontSizeMode: Text.HorizontalFit
                                        minimumPixelSize: 10
                                        elide: Text.ElideRight
                                        variant: (arcTile.card.arcOuterText || "").length > 6 ? "label" : "body"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        font.features: ({ "tnum": 1 })
                                        color: arcTile.primaryColor
                                        opacity: 1
                                        text: arcTile.card.arcOuterText || "--"
                                    }
                                }

                                Item {
                                    objectName: root.effectiveStyle === "arcs" ? ("arcsInner_" + arcTile.modelData) : ""
                                    visible: arcTile.card.hasSecond === true
                                    anchors.centerIn: parent
                                    width: arcStage.innerDiameter
                                    height: arcStage.innerDiameter

                                    VitrailRing {
                                        anchors.fill: parent
                                        startAngle: 135
                                        sweepSpan: 270
                                        strokeWidth: arcStage.innerStroke
                                        value: arcTile.card.secondShare !== undefined ? arcTile.card.secondShare : -1
                                        tone: arcTile.card.secondTone || "warning"
                                    }

                                    VitrailText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.top: parent.verticalCenter
                                        anchors.topMargin: 2
                                        width: arcStage.innerCavity
                                        horizontalAlignment: Text.AlignHCenter
                                        fontSizeMode: Text.HorizontalFit
                                        minimumPixelSize: 9
                                        elide: Text.ElideRight
                                        variant: "label"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                        italic: root.italic
                                        font.features: ({ "tnum": 1 })
                                        color: arcTile.secondColor
                                        opacity: 1
                                        text: arcTile.card.arcInnerText || ""
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                visible: root.showHardware
                                         && ((arcTile.card.hardwareName || "") !== "" || (arcTile.card.hardwareSpecs || "") !== "")

                                VitrailText {
                                    objectName: root.effectiveStyle === "arcs" ? ("arcsHardwareName_" + arcTile.modelData) : ""
                                    Layout.fillWidth: true
                                    visible: (arcTile.card.hardwareName || "") !== ""
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    opacity: 0.88
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: arcTile.card.hardwareName || ""
                                }

                                VitrailText {
                                    objectName: root.effectiveStyle === "arcs" ? ("arcsHardwareSpecs_" + arcTile.modelData) : ""
                                    Layout.fillWidth: true
                                    visible: (arcTile.card.hardwareSpecs || "") !== ""
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    opacity: 0.62
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    font.features: ({ "tnum": 1 })
                                    text: arcTile.card.hardwareSpecs || ""
                                }
                            }
                        }
                    }
                }
            }
        }

        // 3. BARS (vertical stack of tonal metric cards with animated progress bars)
        ColumnLayout {
            id: barsStyle

            objectName: "resourcesBarsStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "bars"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.selectedMetrics

                delegate: Rectangle {
                    id: barCard

                    required property string modelData
                    readonly property var card: root.metricMap[barCard.modelData] || ({})
                    readonly property var primaryFamily: VitrailVariants.tone[barCard.card.tone] || VitrailVariants.tone.primary
                    readonly property color primaryColor: VitrailTokens.color(barCard.primaryFamily.role, VitrailTokens.color("foreground", "transparent"))
                    readonly property var secondFamily: VitrailVariants.tone[barCard.card.secondTone] || VitrailVariants.tone.warning
                    readonly property color secondColor: VitrailTokens.color(barCard.secondFamily.role, VitrailTokens.color("foreground", "transparent"))
                    readonly property real fillShare: barCard.card.share !== undefined && barCard.card.share >= 0
                                                       ? Math.max(0, Math.min(1, barCard.card.share)) : 0

                    Layout.fillWidth: true
                    implicitHeight: barCardCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: barCardCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("xs")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: root.look.badge
                                implicitHeight: root.look.badge
                                radius: Math.round(implicitWidth / 2)
                                color: Qt.alpha(barCard.primaryColor, 0.14)

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: barCard.card.icon || "monitoring"
                                    pixelSize: root.look.iconPx
                                    container: false
                                    tone: barCard.card.tone || "primary"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: root.look.label
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    elide: Text.ElideRight
                                    text: barCard.card.label || ""
                                }

                                VitrailText {
                                    objectName: root.effectiveStyle === "bars" ? ("barsHardware_" + barCard.modelData) : ""
                                    Layout.fillWidth: true
                                    visible: root.showHardware && (barCard.card.barSubtitle || "") !== ""
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    opacity: 0.65
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: barCard.card.barSubtitle || ""
                                }
                            }

                            Rectangle {
                                visible: (barCard.card.secondValueText || "") !== ""
                                Layout.alignment: Qt.AlignVCenter
                                implicitHeight: Math.max(18, barTempLabel.implicitHeight + 4)
                                implicitWidth: barTempLabel.implicitWidth + 10
                                radius: height / 2
                                color: Qt.alpha(barCard.secondColor, 0.14)

                                VitrailText {
                                    id: barTempLabel

                                    anchors.centerIn: parent
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    color: barCard.secondColor
                                    opacity: 1
                                    font.features: ({ "tnum": 1 })
                                    text: barCard.card.secondValueText || ""
                                }
                            }

                            VitrailText {
                                objectName: root.effectiveStyle === "bars" ? ("dashboardValue_" + barCard.modelData) : ""
                                Layout.alignment: Qt.AlignVCenter
                                variant: root.look.value
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                color: VitrailTokens.color("foreground", "#e2e2e9")
                                opacity: 1
                                text: barCard.card.valueText || "--"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: root.look.barH
                            radius: implicitHeight / 2
                            color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), VitrailTokens.graph.track)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(barCard.fillShare > 0 ? height : 0, Math.round(parent.width * barCard.fillShare))
                                radius: height / 2
                                color: barCard.primaryColor

                                Behavior on width {
                                    NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 4. PILLS (compact Flow of rounded M3E tonal capsules)
        Flow {
            id: pillsStyle

            objectName: "resourcesPillsStyle"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: root.effectiveStyle === "pills"
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.selectedMetrics

                delegate: Rectangle {
                    id: pillChip

                    required property string modelData
                    readonly property var card: root.metricMap[pillChip.modelData] || ({})
                    readonly property var primaryFamily: VitrailVariants.tone[pillChip.card.tone] || VitrailVariants.tone.primary
                    readonly property color primaryColor: VitrailTokens.color(pillChip.primaryFamily.role, VitrailTokens.color("foreground", "transparent"))

                    implicitHeight: pillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: pillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(implicitHeight / 2)
                    color: Qt.alpha(pillChip.primaryColor, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(pillChip.primaryColor, 0.28)

                    RowLayout {
                        id: pillRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: pillChip.card.icon || "monitoring"
                            pixelSize: root.look.iconPx
                            container: false
                            tone: pillChip.card.tone || "primary"
                        }

                        VitrailText {
                            visible: (pillChip.card.pillLabel || "") !== ""
                            variant: root.look.label
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            color: pillChip.primaryColor
                            opacity: 1
                            text: pillChip.card.pillLabel || ""
                        }

                        VitrailText {
                            objectName: root.effectiveStyle === "pills" ? ("resourcesPillValue_" + pillChip.modelData) : ""
                            variant: root.look.label
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            color: VitrailTokens.color("foreground", "#e2e2e9")
                            opacity: 1
                            text: pillChip.card.pillValue || "--"
                        }
                    }
                }
            }
        }
    }
}
