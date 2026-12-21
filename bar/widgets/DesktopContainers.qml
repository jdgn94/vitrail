pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../containers/containers.js" as Containers

// Desktop Containers widget: renders live or sample Docker/Podman containers
// across two M3E styles (list, compact) with quick start/restart/stop actions,
// pin indicator, running-only filtering, customizable opacity, and sample
// preview mode.
Item {
    id: root

    property var snapshot: ({})
    property string pinnedText: ""
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool runningOnly: false
    property bool showActions: true
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal actionRequested(string action, string id)
    signal refreshRequested()

    readonly property bool hasLiveContainers: Containers.containers(root.snapshot).length > 0
    readonly property bool usingSample: root.previewSample && !root.hasLiveContainers
    readonly property var effSnapshot: root.usingSample ? Containers.sampleSnapshot() : root.snapshot
    readonly property string engine: Containers.engineOf(root.effSnapshot)
    readonly property int allCount: Containers.containers(root.effSnapshot).length
    readonly property int runningCount: Containers.count(root.effSnapshot)
    readonly property var items: Containers.visibleOrdered(root.effSnapshot, root.pinnedText, root.runningOnly)
    readonly property string effectiveStyle: root.variant === "compact" ? "compact" : "list"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")

    implicitWidth: root.effectiveStyle === "compact" ? 320 : 340
    implicitHeight: bodyCol.implicitHeight + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function statusColor(one) {
        if (one && (one.health === "unhealthy" || one.state === "dead"))
            return "error"
        if (Containers.isRunning(one))
            return "primary"
        return "muted"
    }

    function stateLabel(one) {
        var state = Containers.stateKey(one)
        var label = state === "" ? (one ? String(one.state || "") : "") : root.t(state)
        var health = Containers.healthKey(one)
        return health === "" ? label : label + " · " + root.t(health)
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

        // Empty state
        RowLayout {
            objectName: "desktopContainersEmpty"
            Layout.fillWidth: true
            visible: root.items.length === 0
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                pixelSize: 18
                container: false
                icon: "deployed_code"
                color: VitrailTokens.color("muted", "#9aa0a6")
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                wrapMode: Text.WordWrap
                color: VitrailTokens.color("muted", "#9aa0a6")
                text: root.t("containers.widget.empty")
            }
        }

        // Header for list style
        RowLayout {
            Layout.fillWidth: true
            visible: root.items.length > 0 && root.effectiveStyle === "list"
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: Qt.alpha(root.primaryColor, 0.16)

                VitrailIcon {
                    anchors.centerIn: parent
                    pixelSize: 16
                    container: false
                    icon: "deployed_code"
                    color: root.primaryColor
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "body"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.t("panel.widget.containers")
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: Math.max(20, summaryText.implicitHeight + 6)
                implicitWidth: Math.max(36, summaryText.implicitWidth + 14)
                radius: height / 2
                color: VitrailTokens.solid("foreground", 0.10)

                VitrailText {
                    id: summaryText

                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    font.features: ({ "tnum": 1 })
                    text: (root.engine !== "" ? root.engine + " · " : "") + root.runningCount + "/" + root.allCount
                }
            }

            VitrailButton {
                objectName: "desktopContainersRefresh"
                Layout.alignment: Qt.AlignVCenter
                visible: root.interactive
                variant: "plain"
                tone: "secondary"
                size: "sm"
                icon: "refresh"
                onClicked: root.refreshRequested()
            }
        }

        // 1. List style (max 6 rows)
        ColumnLayout {
            id: listCol

            objectName: "desktopContainersList"
            Layout.fillWidth: true
            visible: root.items.length > 0 && root.effectiveStyle === "list"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.effectiveStyle === "list" ? root.items.slice(0, 6) : []

                delegate: Rectangle {
                    id: rowItem

                    required property var modelData

                    readonly property bool running: Containers.isRunning(rowItem.modelData)
                    readonly property bool pinned: Containers.isPinned(root.pinnedText, rowItem.modelData.name)
                    readonly property string dotRole: root.statusColor(rowItem.modelData)
                    readonly property color dotColor: VitrailTokens.color(rowItem.dotRole, "#9aa0a6")
                    readonly property string subtitleText: [
                        rowItem.modelData.image || "",
                        root.stateLabel(rowItem.modelData)
                    ].filter(function (part) { return part !== "" }).join(" · ")

                    objectName: "desktopContainerRow-" + rowItem.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: rowContent.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    RowLayout {
                        id: rowContent

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("sm")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 8
                            implicitHeight: 8
                            radius: 4
                            color: rowItem.dotColor
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("xs")

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: root.size === "sm" ? "label" : "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: rowItem.modelData.name || ""
                                }

                                VitrailIcon {
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: rowItem.pinned
                                    icon: "push_pin"
                                    pixelSize: 13
                                    container: false
                                    color: root.primaryColor
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: rowItem.subtitleText
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignVCenter
                            visible: root.showActions && root.interactive
                            spacing: VitrailTokens.gap("xs")

                            VitrailButton {
                                objectName: "desktopContainerStart-" + rowItem.modelData.id
                                visible: !rowItem.running
                                variant: "plain"
                                tone: "primary"
                                size: "sm"
                                icon: "play_arrow"
                                onClicked: root.actionRequested("start", rowItem.modelData.id)
                            }

                            VitrailButton {
                                objectName: "desktopContainerRestart-" + rowItem.modelData.id
                                visible: rowItem.running
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "restart_alt"
                                onClicked: root.actionRequested("restart", rowItem.modelData.id)
                            }

                            VitrailButton {
                                objectName: "desktopContainerStop-" + rowItem.modelData.id
                                visible: rowItem.running
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "stop_circle"
                                onClicked: root.actionRequested("stop", rowItem.modelData.id)
                            }
                        }
                    }
                }
            }
        }

        // 2. Compact style
        Flow {
            id: compactFlow

            objectName: "desktopContainersCompact"
            Layout.fillWidth: true
            visible: root.items.length > 0 && root.effectiveStyle === "compact"
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.effectiveStyle === "compact" ? root.items : []

                delegate: Rectangle {
                    id: pill

                    required property var modelData

                    readonly property bool running: Containers.isRunning(pill.modelData)
                    readonly property string dotRole: root.statusColor(pill.modelData)
                    readonly property color dotColor: VitrailTokens.color(pill.dotRole, "#9aa0a6")

                    objectName: "desktopContainerPill-" + pill.modelData.id
                    implicitHeight: pillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: pillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: implicitHeight / 2
                    color: Qt.alpha(pill.dotColor, pillMouse.containsMouse && root.interactive ? 0.24 : 0.14)
                    border.width: 1
                    border.color: Qt.alpha(pill.dotColor, 0.30)

                    Behavior on color {
                        ColorAnimation { duration: VitrailTokens.duration("fast") }
                    }

                    RowLayout {
                        id: pillRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 7
                            implicitHeight: 7
                            radius: 3.5
                            color: pill.dotColor
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            text: pill.modelData.name || ""
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            text: root.stateLabel(pill.modelData)
                        }

                        VitrailIcon {
                            Layout.alignment: Qt.AlignVCenter
                            visible: root.interactive
                            icon: pill.running ? "stop_circle" : "play_arrow"
                            pixelSize: 13
                            container: false
                            color: pill.dotColor
                        }
                    }

                    MouseArea {
                        id: pillMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.actionRequested(pill.running ? "stop" : "start", pill.modelData.id)
                    }
                }
            }
        }
    }
}
