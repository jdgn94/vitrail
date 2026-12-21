pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../resources/resources.js" as Resources
import "../netusage/netusage.js" as Net

// Desktop Network Traffic widget: renders live download/upload rates,
// dual-series traffic sparkline, interface/IP summary, VPN status badge, and
// today's totals across three M3E styles (graph, compact, pill) with
// customizable opacity, section toggles, and sample preview mode.
Item {
    id: root

    property var snapshot: ({})
    property var history: null
    property string units: "auto"
    property bool vpnOn: false
    property date now: new Date()
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showInterface: true
    property bool showToday: true
    property bool showVpn: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property bool usingSample: root.previewSample && !Net.online(root.snapshot)
    readonly property var effSnapshot: root.usingSample ? Net.sampleSnapshot(root.now) : root.snapshot
    readonly property var effHistory: root.usingSample
                                      ? Net.sampleHistory()
                                      : (root.history || Resources.push(Resources.emptyHistory(), root.effSnapshot, 1))
    readonly property bool effVpn: root.usingSample ? true : root.vpnOn
    readonly property bool online: Net.online(root.effSnapshot)
    readonly property var liveRates: Net.rates(root.effSnapshot)
    readonly property var used: Net.todayText(root.effSnapshot, Net.dayKey(root.now), root.units)
    readonly property real ceiling: Resources.networkCeiling(root.effHistory)
    readonly property string ifaceName: Resources.networkName(root.effSnapshot)
    readonly property string ifaceSpecs: Resources.networkSpecs(root.effSnapshot)
    readonly property string ifaceSummary: (root.ifaceName !== "" && root.ifaceSpecs !== "")
                                           ? (root.ifaceName + " · " + root.ifaceSpecs)
                                           : (root.ifaceName || root.ifaceSpecs)
    readonly property string effectiveStyle: (root.variant === "compact" || root.variant === "pill")
                                           ? root.variant : "graph"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real bodyPadY: root.effectiveStyle === "pill" ? VitrailTokens.gap("sm") : root.pad
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")
    readonly property color infoColor: VitrailTokens.color("info", "#7cc4ff")

    implicitWidth: root.effectiveStyle === "compact" ? 300
                 : (root.effectiveStyle === "pill" ? 320 : 340)
    implicitHeight: bodyCol.implicitHeight + 2 * root.bodyPadY

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: root.effectiveStyle === "pill" ? Math.round(height / 2) : VitrailTokens.radius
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
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.topMargin: root.bodyPadY
        anchors.bottomMargin: root.bodyPadY
        spacing: VitrailTokens.gap("sm")

        // 1. Graph style
        Item {
            id: graphContainer

            objectName: "desktopNetUsageGraph"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "graph"
            implicitWidth: 340
            implicitHeight: graphCol.implicitHeight

            ColumnLayout {
                id: graphCol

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
                        color: Qt.alpha(root.primaryColor, 0.16)

                        VitrailIcon {
                            anchors.centerIn: parent
                            pixelSize: 16
                            container: false
                            icon: "swap_vert"
                            color: root.primaryColor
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
                            text: root.t("panel.widget.netusage")
                        }

                        VitrailText {
                            objectName: "desktopNetUsageIface"
                            Layout.fillWidth: true
                            visible: root.showInterface && root.ifaceSummary !== ""
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: root.ifaceSummary
                        }
                    }

                    Rectangle {
                        objectName: "desktopNetUsageVpn"
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.showVpn && root.effVpn
                        implicitHeight: vpnRow.implicitHeight + 6
                        implicitWidth: vpnRow.implicitWidth + 2 * VitrailTokens.gap("xs")
                        radius: height / 2
                        color: Qt.alpha(root.infoColor, 0.16)
                        border.width: 1
                        border.color: Qt.alpha(root.infoColor, 0.30)

                        RowLayout {
                            id: vpnRow

                            anchors.centerIn: parent
                            spacing: 3

                            VitrailIcon {
                                icon: "shield_lock"
                                pixelSize: 12
                                container: false
                                color: root.infoColor
                            }

                            VitrailText {
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: root.infoColor
                                opacity: 1
                                text: "VPN"
                            }
                        }
                    }
                }

                // Calm unavailable line
                VitrailText {
                    Layout.fillWidth: true
                    visible: !root.online
                    variant: "body"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    wrapMode: Text.WordWrap
                    text: root.t("bar.netusage.none")
                }

                // Live Download & Upload speed row + dual-series sparkline card
                Rectangle {
                    Layout.fillWidth: true
                    visible: root.online
                    implicitHeight: chartCardCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: chartCardCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("xs")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                elide: Text.ElideRight
                                text: root.t("bar.netusage.now")
                            }

                            VitrailText {
                                objectName: "desktopNetUsageDown"
                                variant: root.size === "sm" ? "label" : "body"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: root.primaryColor
                                opacity: 1
                                font.features: ({ "tnum": 1 })
                                text: Net.speed(root.liveRates.down, root.units, "down")
                            }

                            VitrailText {
                                objectName: "desktopNetUsageUp"
                                variant: root.size === "sm" ? "label" : "body"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: root.infoColor
                                opacity: 1
                                font.features: ({ "tnum": 1 })
                                text: Net.speed(root.liveRates.up, root.units, "up")
                            }
                        }

                        VitrailSparkline {
                            objectName: "desktopNetUsageSparkline"
                            Layout.fillWidth: true
                            visible: root.online
                            implicitHeight: root.size === "sm" ? 66 : (root.size === "lg" ? 100 : 82)
                            values: root.effHistory.rx
                            maximum: root.ceiling
                            capacity: Resources.CAPACITY
                            tone: "primary"
                            smooth: true
                            showEndpoint: true

                            VitrailSparkline {
                                anchors.fill: parent
                                values: root.effHistory.tx
                                maximum: root.ceiling
                                capacity: Resources.CAPACITY
                                tone: "info"
                                showGrid: false
                                smooth: true
                                showEndpoint: true
                            }
                        }
                    }
                }

                // Today totals footer
                Rectangle {
                    objectName: "desktopNetUsageToday"
                    Layout.fillWidth: true
                    visible: root.online && root.showToday
                    implicitHeight: todayRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    RowLayout {
                        id: todayRow

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: VitrailTokens.gap("sm")
                        anchors.rightMargin: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "arrow_downward"
                                pixelSize: 14
                                container: false
                                color: root.primaryColor
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                elide: Text.ElideRight
                                text: root.t("bar.netusage.today.rx")
                            }

                            VitrailText {
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                opacity: 1
                                font.features: ({ "tnum": 1 })
                                text: root.used.rx
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "arrow_upward"
                                pixelSize: 14
                                container: false
                                color: root.infoColor
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                elide: Text.ElideRight
                                text: root.t("bar.netusage.today.tx")
                            }

                            VitrailText {
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                opacity: 1
                                font.features: ({ "tnum": 1 })
                                text: root.used.tx
                            }
                        }
                    }
                }
            }
        }

        // 2. Compact style
        Item {
            id: compactContainer

            objectName: "desktopNetUsageCompact"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "compact"
            implicitWidth: 300
            implicitHeight: compactCol.implicitHeight

            ColumnLayout {
                id: compactCol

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
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: Qt.alpha(root.primaryColor, 0.16)

                        VitrailIcon {
                            anchors.centerIn: parent
                            pixelSize: 15
                            container: false
                            icon: "swap_vert"
                            color: root.primaryColor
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
                            text: root.t("panel.widget.netusage")
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            visible: root.showInterface && root.ifaceSummary !== ""
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: root.ifaceSummary
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.showVpn && root.effVpn
                        implicitHeight: compactVpnRow.implicitHeight + 6
                        implicitWidth: compactVpnRow.implicitWidth + 2 * VitrailTokens.gap("xs")
                        radius: height / 2
                        color: Qt.alpha(root.infoColor, 0.16)
                        border.width: 1
                        border.color: Qt.alpha(root.infoColor, 0.30)

                        RowLayout {
                            id: compactVpnRow

                            anchors.centerIn: parent
                            spacing: 3

                            VitrailIcon {
                                icon: "shield_lock"
                                pixelSize: 12
                                container: false
                                color: root.infoColor
                            }

                            VitrailText {
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: root.infoColor
                                opacity: 1
                                text: "VPN"
                            }
                        }
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: !root.online
                    variant: "body"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    wrapMode: Text.WordWrap
                    text: root.t("bar.netusage.none")
                }

                // Two equal tonal KPI tiles
                RowLayout {
                    Layout.fillWidth: true
                    visible: root.online
                    spacing: VitrailTokens.gap("xs")

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: downTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: Qt.alpha(root.primaryColor, 0.12)
                        border.width: 1
                        border.color: Qt.alpha(root.primaryColor, 0.26)

                        ColumnLayout {
                            id: downTileCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: VitrailTokens.gap("sm")
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: "arrow_downward"
                                    pixelSize: 16
                                    container: false
                                    color: root.primaryColor
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: root.size === "sm" ? "body" : "subtitle"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    color: root.primaryColor
                                    opacity: 1
                                    font.features: ({ "tnum": 1 })
                                    elide: Text.ElideRight
                                    text: Net.rate(root.liveRates.down, root.units)
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                visible: root.showToday
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                elide: Text.ElideRight
                                font.features: ({ "tnum": 1 })
                                text: root.t("bar.netusage.today.rx") + ": " + root.used.rx
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: upTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: Qt.alpha(root.infoColor, 0.12)
                        border.width: 1
                        border.color: Qt.alpha(root.infoColor, 0.26)

                        ColumnLayout {
                            id: upTileCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: VitrailTokens.gap("sm")
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: "arrow_upward"
                                    pixelSize: 16
                                    container: false
                                    color: root.infoColor
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: root.size === "sm" ? "body" : "subtitle"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    color: root.infoColor
                                    opacity: 1
                                    font.features: ({ "tnum": 1 })
                                    elide: Text.ElideRight
                                    text: Net.rate(root.liveRates.up, root.units)
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                visible: root.showToday
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                elide: Text.ElideRight
                                font.features: ({ "tnum": 1 })
                                text: root.t("bar.netusage.today.tx") + ": " + root.used.tx
                            }
                        }
                    }
                }
            }
        }

        // 3. Pill style
        Item {
            id: pillContainer

            objectName: "desktopNetUsagePill"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "pill"
            implicitWidth: 320
            implicitHeight: pillRow.implicitHeight

            RowLayout {
                id: pillRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: VitrailTokens.gap("sm")

                VitrailIcon {
                    Layout.alignment: Qt.AlignVCenter
                    icon: "swap_vert"
                    pixelSize: root.size === "sm" ? 15 : (root.size === "lg" ? 20 : 17)
                    container: false
                    color: root.primaryColor
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: !root.online
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    elide: Text.ElideRight
                    text: root.t("bar.netusage.none")
                }

                VitrailText {
                    visible: root.online
                    variant: root.size === "sm" ? "label" : "body"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    color: root.primaryColor
                    opacity: 1
                    font.features: ({ "tnum": 1 })
                    text: Net.speed(root.liveRates.down, root.units, "down")
                }

                VitrailText {
                    visible: root.online
                    variant: root.size === "sm" ? "label" : "body"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    color: root.infoColor
                    opacity: 1
                    font.features: ({ "tnum": 1 })
                    text: Net.speed(root.liveRates.up, root.units, "up")
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.showVpn && root.effVpn
                    implicitHeight: pillVpnRow.implicitHeight + 4
                    implicitWidth: pillVpnRow.implicitWidth + 2 * VitrailTokens.gap("xs")
                    radius: height / 2
                    color: Qt.alpha(root.infoColor, 0.16)
                    border.width: 1
                    border.color: Qt.alpha(root.infoColor, 0.30)

                    RowLayout {
                        id: pillVpnRow

                        anchors.centerIn: parent
                        spacing: 2

                        VitrailIcon {
                            icon: "shield_lock"
                            pixelSize: 12
                            container: false
                            color: root.infoColor
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            color: root.infoColor
                            opacity: 1
                            text: "VPN"
                        }
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.showInterface && root.ifaceName !== ""
                    horizontalAlignment: Text.AlignRight
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    text: root.ifaceName
                }

                Item {
                    Layout.fillWidth: true
                    visible: root.online && !(root.showInterface && root.ifaceName !== "")
                }
            }
        }
    }
}
