pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../health/health.js" as Health
import "../updates/updates.js" as Updates

// Desktop Health & Updates widget: renders system health problems, pending
// updates across sources, and system uptime across three M3E styles (card,
// pills, minimal) with customizable opacity, section toggles, and sample mode.
Item {
    id: root

    property var healthSnapshot: ({})
    property var healthFailed: []
    property var updatesSnapshot: ({})
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showUpdates: true
    property bool showUptime: true
    property bool showProblems: true
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal refreshRequested()
    signal updateAllRequested(var commands)

    readonly property bool usingSampleHealth: root.previewSample && !Health.ready(root.healthSnapshot)
    readonly property bool usingSampleUpdates: root.previewSample && !Updates.ready(root.updatesSnapshot)
    readonly property var effHealth: root.usingSampleHealth ? Health.sampleHealthSnapshot() : root.healthSnapshot
    readonly property var effUpdates: root.usingSampleUpdates ? Health.sampleUpdatesSnapshot() : root.updatesSnapshot
    readonly property var problemList: Health.problems(root.effHealth, root.healthFailed)
    readonly property int problemCount: root.problemList.length
    readonly property string severity: Health.worst(root.problemList)
    readonly property string healthTone: root.problemCount === 0 ? "primary" : Health.tone(root.severity)
    readonly property int updateCount: Updates.total(root.effUpdates)
    readonly property var updateCounts: Updates.counts(root.effUpdates)
    readonly property var updateCommands: Updates.allCommands(root.effUpdates)
    readonly property string uptimeText: Health.formatUptime(root.effHealth ? root.effHealth.uptime : null, root.t)
    readonly property string effectiveStyle: (root.variant === "pills" || root.variant === "minimal")
                                           ? root.variant : "card"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property color healthColor: root.toneColor(root.healthTone)
    readonly property color updatesColor: root.toneColor(root.updateCount > 0 ? "primary" : "secondary")
    readonly property string statusText: root.problemCount === 0
                                       ? root.t("health.widget.allGood")
                                       : root.t("health.widget.issues").replace("%1", root.problemCount)
    readonly property string minimalSummary: {
        var parts = []
        if (root.showUpdates) {
            parts.push(root.updateCount > 0
                       ? root.t("health.widget.updatesCount").replace("%1", root.updateCount)
                       : root.t("health.widget.upToDate"))
        }
        if (root.showUptime)
            parts.push(root.t("health.widget.uptime") + " " + root.uptimeText)
        return parts.join(" · ")
    }

    implicitWidth: root.effectiveStyle === "pills" ? 340
                 : (root.effectiveStyle === "minimal" ? 300 : 320)
    implicitHeight: bodyCol.implicitHeight + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function toneColor(tone) {
        var family = VitrailVariants.tone[tone] || VitrailVariants.tone.primary
        return VitrailTokens.color(family.role, VitrailTokens.color("foreground", "#e3e2e9"))
    }

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: VitrailTokens.radius
        opacity: root.clampedBgOpacity
        visible: opacity > 0.01
        color: VitrailTokens.color("surface", "#1d2024")
        border.width: opacity > 0.05 ? 1 : 0
        border.color: VitrailTokens.solid("foreground", 0.14)

        Behavior on opacity {
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    ColumnLayout {
        id: bodyCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")

        // 1. Card style
        Item {
            id: cardContainer

            objectName: "desktopHealthCard"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "card"
            implicitWidth: 320
            implicitHeight: cardCol.implicitHeight

            ColumnLayout {
                id: cardCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: VitrailTokens.gap("sm")

            // Header row
            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 14
                    color: Qt.alpha(root.healthColor, 0.16)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 16
                        container: false
                        icon: Health.icon(root.problemCount)
                        color: root.healthColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.t("panel.widget.health")
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: root.problemCount === 0
                               ? VitrailTokens.color("muted", "#9aa0a6")
                               : root.healthColor
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.statusText
                    }
                }

                VitrailButton {
                    objectName: "desktopHealthRefresh"
                    Layout.alignment: Qt.AlignVCenter
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "refresh"
                    visible: root.interactive
                    onClicked: root.refreshRequested()
                }
            }

            // Equal-width KPI tiles row
            RowLayout {
                Layout.fillWidth: true
                visible: root.showUpdates || root.showUptime
                spacing: VitrailTokens.gap("xs")

                // Updates tile
                Rectangle {
                    id: updatesTile

                    objectName: "desktopHealthUpdatesTile"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    visible: root.showUpdates
                    implicitHeight: updatesTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: updatesTileCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "update"
                                pixelSize: 16
                                container: false
                                color: root.updatesColor
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: root.size === "sm" ? "subtitle" : "title"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                elide: Text.ElideRight
                                text: String(root.updateCount)
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: root.updateCount === 0
                                  ? root.t("health.widget.upToDate")
                                  : root.t("health.widget.pending")
                        }
                    }
                }

                // Uptime tile
                Rectangle {
                    id: uptimeTile

                    objectName: "desktopHealthUptimeTile"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    visible: root.showUptime
                    implicitHeight: uptimeTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: uptimeTileCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "schedule"
                                pixelSize: 16
                                container: false
                                color: VitrailTokens.color("primary", "#a8c7fa")
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: root.size === "sm" ? "subtitle" : "title"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                elide: Text.ElideRight
                                text: root.uptimeText
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: root.t("health.widget.uptime")
                        }
                    }
                }
            }

            // Update source chips + Update All action
            RowLayout {
                Layout.fillWidth: true
                visible: root.showUpdates && root.updateCount > 0
                spacing: VitrailTokens.gap("xs")

                Flow {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: root.updateCounts

                        delegate: Rectangle {
                            id: sourceChip

                            required property var modelData

                            implicitHeight: sourceLabel.implicitHeight + 6
                            implicitWidth: sourceLabel.implicitWidth + 2 * VitrailTokens.gap("xs")
                            radius: height / 2
                            color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.14)

                            VitrailText {
                                id: sourceLabel

                                anchors.centerIn: parent
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                color: VitrailTokens.color("primary", "#a8c7fa")
                                opacity: 1
                                font.features: ({ "tnum": 1 })
                                text: sourceChip.modelData.source + ": " + sourceChip.modelData.count
                            }
                        }
                    }
                }

                VitrailButton {
                    objectName: "desktopHealthUpdateAll"
                    Layout.alignment: Qt.AlignVCenter
                    variant: "tonal"
                    tone: "primary"
                    size: "sm"
                    icon: "download"
                    text: root.t("health.widget.updateAll")
                    fontFamily: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    visible: root.interactive && root.updateCommands.length > 0
                    onClicked: root.updateAllRequested(root.updateCommands)
                }
            }

            // Compact problems list (up to 3)
            ColumnLayout {
                objectName: "desktopHealthProblems"
                Layout.fillWidth: true
                visible: root.showProblems && root.problemCount > 0
                spacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.problemList.slice(0, 3)

                    delegate: RowLayout {
                        id: problemItem

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "warning"
                            pixelSize: 14
                            container: false
                            color: root.toneColor(Health.tone(problemItem.modelData.severity))
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: Health.title(problemItem.modelData, root.t)
                        }
                    }
                }
            }
            }
        }

        // 2. Pills style
        Item {
            id: pillsContainer

            objectName: "desktopHealthPills"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "pills"
            implicitWidth: 340
            implicitHeight: pillsFlow.implicitHeight

            Flow {
                id: pillsFlow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: VitrailTokens.gap("xs")

            // Health status pill
            Rectangle {
                objectName: "desktopHealthStatusPill"
                implicitHeight: statusPillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                implicitWidth: statusPillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                radius: implicitHeight / 2
                color: Qt.alpha(root.healthColor, 0.16)
                border.width: 1
                border.color: Qt.alpha(root.healthColor, 0.32)

                RowLayout {
                    id: statusPillRow

                    anchors.centerIn: parent
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        icon: Health.icon(root.problemCount)
                        pixelSize: 15
                        container: false
                        color: root.healthColor
                    }

                    VitrailText {
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        color: VitrailTokens.color("foreground", "#e3e2e9")
                        opacity: 1
                        text: root.statusText
                    }
                }
            }

            // Updates pill
            Rectangle {
                objectName: "desktopHealthUpdatesPill"
                visible: root.showUpdates
                implicitHeight: updatesPillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                implicitWidth: updatesPillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                radius: implicitHeight / 2
                color: Qt.alpha(root.updatesColor, 0.16)
                border.width: 1
                border.color: Qt.alpha(root.updatesColor, 0.32)

                RowLayout {
                    id: updatesPillRow

                    anchors.centerIn: parent
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        icon: "update"
                        pixelSize: 15
                        container: false
                        color: root.updatesColor
                    }

                    VitrailText {
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        color: VitrailTokens.color("foreground", "#e3e2e9")
                        opacity: 1
                        font.features: ({ "tnum": 1 })
                        text: root.updateCount > 0
                              ? root.t("health.widget.updatesCount").replace("%1", root.updateCount)
                              : root.t("health.widget.upToDate")
                    }
                }
            }

            // Uptime pill
            Rectangle {
                objectName: "desktopHealthUptimePill"
                visible: root.showUptime
                implicitHeight: uptimePillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                implicitWidth: uptimePillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                radius: implicitHeight / 2
                color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.16)
                border.width: 1
                border.color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.32)

                RowLayout {
                    id: uptimePillRow

                    anchors.centerIn: parent
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        icon: "schedule"
                        pixelSize: 15
                        container: false
                        color: VitrailTokens.color("primary", "#a8c7fa")
                    }

                    VitrailText {
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        color: VitrailTokens.color("foreground", "#e3e2e9")
                        opacity: 1
                        font.features: ({ "tnum": 1 })
                        text: root.uptimeText
                    }
                }
            }
            }
        }

        // 3. Minimal style
        Item {
            id: minimalContainer

            objectName: "desktopHealthMinimal"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "minimal"
            implicitWidth: 300
            implicitHeight: minimalRow.implicitHeight

            RowLayout {
                id: minimalRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                Layout.alignment: Qt.AlignVCenter
                icon: Health.icon(root.problemCount)
                pixelSize: root.size === "sm" ? 18 : (root.size === "lg" ? 24 : 20)
                container: false
                color: root.healthColor
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                VitrailText {
                    Layout.fillWidth: true
                    variant: root.size === "sm" ? "body" : "subtitle"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    text: root.statusText
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.minimalSummary !== ""
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.features: ({ "tnum": 1 })
                    text: root.minimalSummary
                }
            }
            }
        }
    }
}
