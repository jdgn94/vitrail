import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "battery.js" as Battery

// The peripherals battery element's popup: one row per watched device with its
// kind glyph, its name, a bar and its percentage, and the state ("charging",
// "discharging", "full") with the time left when UPower knows it. A kind the
// user hides has no row. No device at all is one calm line, not an empty card.
// The gear opens the element's block in the editor's Bar tab.
Item {
    id: root

    property var strings: ({})
    property var snapshot: ({})
    // The `peripheralsHide` preference: a hidden kind draws no row.
    property string hide: ""

    signal settingsRequested()

    readonly property bool ready: Battery.ready(root.snapshot)
    readonly property var devices: Battery.watchedDevices(root.snapshot, root.hide)
    // About six rows fit before the list starts to scroll.
    readonly property real listMax: VitrailTokens.size("display") * 8

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    implicitWidth: 400
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: root.devices.length > 0 ? Battery.glyph(Battery.lowest(root.devices)) : "devices"
            title: root.t("bar.widget.peripherals")
            badge: root.ready && root.devices.length > 0 ? String(root.devices.length) : ""
            tone: root.ready && root.devices.length > 0 ? "primary" : "muted"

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
            text: root.t("bar.peripherals.unreadable")
        }

        Flickable {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(rows.implicitHeight, root.listMax)
            visible: root.ready && root.devices.length > 0
            contentWidth: width
            contentHeight: rows.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: rows

                width: list.width
                spacing: VitrailTokens.popup.cardGap

                Repeater {
                    model: root.devices

                    delegate: Rectangle {
                        id: peripheral

                        required property var modelData

                        readonly property var device: peripheral.modelData
                        readonly property int level: Battery.percentage(peripheral.device) === null
                                                     ? -1
                                                     : Battery.percentage(peripheral.device)
                        readonly property bool lowLevel: peripheral.level >= 0 && peripheral.level < 20
                                                         && peripheral.device.state !== "charging"
                        readonly property string cardTone: peripheral.lowLevel ? "error"
                                                         : (peripheral.device.state === "charging" ? "primary" : "muted")

                        objectName: "peripheral"

                        Layout.fillWidth: true
                        implicitHeight: peripheralCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                        border.width: 1
                        border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                        ColumnLayout {
                            id: peripheralCol

                            anchors.fill: parent
                            anchors.leftMargin: VitrailTokens.gap("md")
                            anchors.rightMargin: VitrailTokens.gap("md")
                            anchors.topMargin: VitrailTokens.popup.cardPadY
                            anchors.bottomMargin: VitrailTokens.popup.cardPadY
                            spacing: VitrailTokens.gap("xs")

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                Item {
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: VitrailTokens.popup.cardBadge
                                    implicitHeight: implicitWidth

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        color: VitrailTokens.solid(
                                                   peripheral.cardTone === "muted" ? "foreground" : peripheral.cardTone,
                                                   VitrailTokens.popup.badgeInactiveAlpha)
                                    }

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        pixelSize: VitrailTokens.popup.cardIcon
                                        icon: Battery.kindGlyph(peripheral.device.kind)
                                        tone: peripheral.cardTone
                                    }
                                }

                                VitrailText {
                                    objectName: "peripheralName"

                                    Layout.fillWidth: true
                                    variant: "body"
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    text: peripheral.device.name || ""
                                }

                                VitrailText {
                                    objectName: "peripheralPercent"

                                    variant: "label"
                                    font.weight: Font.DemiBold
                                    text: Battery.percentText(peripheral.device)
                                }
                            }

                            VitrailSlider {
                                objectName: "peripheralBar"

                                Layout.fillWidth: true
                                size: "thin"
                                continuous: true
                                readOnly: true
                                from: 0
                                to: 100
                                value: peripheral.level >= 0 ? peripheral.level : 0
                            }

                            VitrailText {
                                objectName: "peripheralState"

                                Layout.fillWidth: true
                                variant: "label"
                                opacity: 0.72
                                text: Battery.detailText(peripheral.device, root.strings)
                            }
                        }
                    }
                }
            }
        }

        VitrailText {
            objectName: "empty"

            Layout.fillWidth: true
            visible: root.ready && root.devices.length === 0
            variant: "body"
            opacity: 0.72
            text: root.t("bar.peripherals.empty")
        }
    }
}
