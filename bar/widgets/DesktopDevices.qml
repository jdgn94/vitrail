pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../battery/battery.js" as Battery

// Desktop, Lockscreen & AOD Battery & Peripherals widget: renders system
// battery and wireless peripherals across three M3E styles (rings, bars,
// compact) with customizable opacity, monochrome AOD support, and sample mode.
Item {
    id: root

    property var mainBattery: ({})
    property var peripheralsSnapshot: ({})
    property string peripheralsHide: ""
    property int lowThreshold: 20
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showMain: true
    property bool showDetails: true
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property var realDevices: Battery.combineDevices(
        root.mainBattery, root.peripheralsSnapshot, root.peripheralsHide, root.showMain, root.strings)
    readonly property bool usingSample: root.previewSample && root.realDevices.length === 0
    readonly property var devices: root.usingSample ? Battery.sampleDevices(root.strings) : root.realDevices
    readonly property string effectiveStyle: (root.variant === "bars" || root.variant === "compact")
                                           ? root.variant : "rings"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real ringDiameter: root.size === "sm" ? 64 : (root.size === "lg" ? 84 : 74)

    implicitWidth: 320
    implicitHeight: bodyCol.implicitHeight + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function toneFor(device) {
        return root.monochrome ? "secondary" : Battery.ringTone(device, root.lowThreshold)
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

        // Empty state
        RowLayout {
            objectName: "desktopDevicesEmpty"
            Layout.fillWidth: true
            visible: root.devices.length === 0
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                pixelSize: 18
                container: false
                icon: "devices"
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
                text: root.t("devices.empty")
            }
        }

        // Header row for rings and bars
        RowLayout {
            Layout.fillWidth: true
            visible: root.devices.length > 0 && (root.effectiveStyle === "rings" || root.effectiveStyle === "bars")
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: Qt.alpha(root.monochrome
                                ? VitrailTokens.color("foreground", "#e3e2e9")
                                : VitrailTokens.color("primary", "#a8c7fa"), 0.16)

                VitrailIcon {
                    anchors.centerIn: parent
                    pixelSize: 16
                    container: false
                    icon: "devices"
                    color: root.monochrome
                           ? VitrailTokens.color("foreground", "#e3e2e9")
                           : VitrailTokens.color("primary", "#a8c7fa")
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "body"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                elide: Text.ElideRight
                text: root.t("panel.widget.devices")
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: Math.max(20, countText.implicitHeight + 4)
                implicitWidth: Math.max(22, countText.implicitWidth + 12)
                radius: height / 2
                color: VitrailTokens.solid("foreground", 0.10)

                VitrailText {
                    id: countText

                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    font.features: ({ "tnum": 1 })
                    text: String(root.devices.length)
                }
            }
        }

        // 1. Rings style
        GridLayout {
            id: ringsGrid

            objectName: "desktopDevicesRings"
            Layout.fillWidth: true
            visible: root.devices.length > 0 && root.effectiveStyle === "rings"
            columns: root.devices.length === 1 ? 1 : 2
            columnSpacing: VitrailTokens.popup.cardGap
            rowSpacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.devices

                delegate: Rectangle {
                    id: ringTile

                    required property var modelData
                    readonly property string devTone: root.toneFor(ringTile.modelData)
                    readonly property color devColor: root.toneColor(ringTile.devTone)
                    readonly property var pct: Battery.percentage(ringTile.modelData)
                    readonly property bool isCharging: ringTile.modelData.state === "charging"

                    objectName: "desktopDeviceRing-" + ringTile.modelData.id
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: ringTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: ringTileCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("xs")

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: root.ringDiameter
                            implicitHeight: root.ringDiameter

                            VitrailRing {
                                anchors.fill: parent
                                startAngle: 135
                                sweepSpan: 270
                                strokeWidth: root.size === "sm" ? 5 : (root.size === "lg" ? 7 : 6)
                                value: ringTile.pct !== null ? ringTile.pct / 100 : -1
                                tone: ringTile.devTone
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 1

                                VitrailIcon {
                                    Layout.alignment: Qt.AlignHCenter
                                    icon: ringTile.modelData.icon || "devices"
                                    pixelSize: root.size === "sm" ? 15 : (root.size === "lg" ? 20 : 17)
                                    container: false
                                    color: ringTile.devColor
                                }

                                RowLayout {
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 1

                                    VitrailText {
                                        variant: root.size === "sm" ? "label" : "body"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        font.features: ({ "tnum": 1 })
                                        color: VitrailTokens.color("foreground", "#e3e2e9")
                                        opacity: 1
                                        text: Battery.percentText(ringTile.modelData)
                                    }

                                    VitrailIcon {
                                        visible: ringTile.isCharging
                                        icon: "bolt"
                                        pixelSize: root.size === "sm" ? 11 : 13
                                        container: false
                                        color: ringTile.devColor
                                    }
                                }
                            }
                        }

                        VitrailText {
                            objectName: "desktopDeviceRingName-" + ringTile.modelData.id
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: ringTile.modelData.name || ""
                        }

                        VitrailText {
                            objectName: "desktopDeviceRingSubtitle-" + ringTile.modelData.id
                            Layout.fillWidth: true
                            visible: root.showDetails
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            opacity: 0.68
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.features: ({ "tnum": 1 })
                            text: Battery.detailText(ringTile.modelData, root.strings)
                        }
                    }
                }
            }
        }

        // 2. Bars style
        ColumnLayout {
            id: barsList

            objectName: "desktopDevicesBars"
            Layout.fillWidth: true
            visible: root.devices.length > 0 && root.effectiveStyle === "bars"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.devices

                delegate: Rectangle {
                    id: barRow

                    required property var modelData
                    readonly property string devTone: root.toneFor(barRow.modelData)
                    readonly property color devColor: root.toneColor(barRow.devTone)
                    readonly property var pct: Battery.percentage(barRow.modelData)
                    readonly property real fillShare: barRow.pct !== null ? Math.max(0, Math.min(1, barRow.pct / 100)) : 0
                    readonly property bool isCharging: barRow.modelData.state === "charging"

                    objectName: "desktopDeviceBar-" + barRow.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: barRowCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: barRowCol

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
                                implicitWidth: 28
                                implicitHeight: 28
                                radius: 14
                                color: Qt.alpha(barRow.devColor, 0.16)

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: barRow.modelData.icon || "devices"
                                    pixelSize: 16
                                    container: false
                                    color: barRow.devColor
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: barRow.modelData.name || ""
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: root.showDetails
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    opacity: 0.68
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    font.features: ({ "tnum": 1 })
                                    text: Battery.detailText(barRow.modelData, root.strings)
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                VitrailIcon {
                                    visible: barRow.isCharging
                                    icon: "bolt"
                                    pixelSize: 14
                                    container: false
                                    color: barRow.devColor
                                }

                                VitrailText {
                                    variant: "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: VitrailTokens.color("foreground", "#e3e2e9")
                                    opacity: 1
                                    text: Battery.percentText(barRow.modelData)
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: 3
                            color: VitrailTokens.solid("foreground", 0.10)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: barRow.fillShare > 0
                                       ? Math.max(height, Math.round(parent.width * barRow.fillShare))
                                       : 0
                                radius: height / 2
                                color: barRow.devColor

                                Behavior on width {
                                    NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 3. Compact style
        Flow {
            id: compactFlow

            objectName: "desktopDevicesCompact"
            Layout.fillWidth: true
            visible: root.devices.length > 0 && root.effectiveStyle === "compact"
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.devices

                delegate: Rectangle {
                    id: pill

                    required property var modelData
                    readonly property string devTone: root.toneFor(pill.modelData)
                    readonly property color devColor: root.toneColor(pill.devTone)
                    readonly property bool isCharging: pill.modelData.state === "charging"

                    objectName: "desktopDevicePill-" + pill.modelData.id
                    implicitHeight: pillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: pillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: implicitHeight / 2
                    color: root.monochrome ? "transparent" : Qt.alpha(pill.devColor, 0.16)
                    border.width: 1
                    border.color: root.monochrome
                                  ? VitrailTokens.solid("foreground", 0.32)
                                  : Qt.alpha(pill.devColor, 0.32)

                    RowLayout {
                        id: pillRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: pill.modelData.icon || "devices"
                            pixelSize: 15
                            container: false
                            color: pill.devColor
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            color: VitrailTokens.color("foreground", "#e3e2e9")
                            opacity: 1
                            text: Battery.percentText(pill.modelData)
                        }

                        VitrailIcon {
                            visible: pill.isCharging
                            icon: "bolt"
                            pixelSize: 13
                            container: false
                            color: pill.devColor
                        }
                    }
                }
            }
        }
    }
}
