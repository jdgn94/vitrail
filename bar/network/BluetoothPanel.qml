import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../launcher"
import "../launcher/commands.js" as Commands
import "../devices/devices.js" as Devices

// The Bluetooth tab of the connection popup: the adapter's switch, a scan, and
// one card per paired and nearby peripheral. The state is `vitrail.network bluetooth`,
// the same read the settings window's Connection page uses; every action asks
// the shell for a fresh copy (see bar/shell.qml).
Item {
    id: root

    property var strings: ({})
    property var bluetooth: ({})

    signal refreshRequested()

    readonly property var info: Devices.bluetoothInfo(root.bluetooth)

    implicitWidth: 380
    implicitHeight: body.implicitHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function subtitle(device) {
        var parts = [device.connected ? root.t("network.connected") : root.t("network.offline")]
        if (device.battery !== null && device.battery !== undefined)
            parts.push(root.t("connection.battery").replace("%1", device.battery))
        return parts.join(" · ")
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        VitrailText {
            Layout.fillWidth: true
            visible: !root.info.shown
            variant: "content"
            text: root.t("connection.bluetooth.missing")
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.info.shown
            implicitHeight: adapterCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
            color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

            ColumnLayout {
                id: adapterCol

                anchors.fill: parent
                anchors.leftMargin: VitrailTokens.gap("md")
                anchors.rightMargin: VitrailTokens.gap("md")
                anchors.topMargin: VitrailTokens.popup.cardPadY
                anchors.bottomMargin: VitrailTokens.popup.cardPadY
                spacing: VitrailTokens.popup.cardGap

                VitrailSettingRow {
                    icon: root.info.powered ? "bluetooth" : "bluetooth_disabled"
                    label: root.t("connection.bluetooth.enabled")
                    description: root.info.powered ? "" : root.t("bluetooth.off")
                    foreground: VitrailTokens.color("foreground")
                    muted: VitrailTokens.color("muted")

                    VitrailSwitch {
                        checked: root.info.powered
                        enabled: !actionRun.busy
                        foreground: VitrailTokens.color("foreground")
                        accent: VitrailTokens.color("primary")
                        onToggled: function (value) { actionRun.run(Commands.bluetoothSet(value), "power") }
                    }
                }

                VitrailButton {
                    Layout.fillWidth: true
                    visible: root.info.powered
                    variant: "tonal"
                    tone: "secondary"
                    size: "sm"
                    icon: "bluetooth_searching"
                    text: root.t("connection.bluetooth.scan")
                    busy: actionRun.busy && actionRun.tag === "scan"
                    enabled: !actionRun.busy
                    onClicked: actionRun.run(Commands.bluetoothScan(), "scan")
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.info.shown && root.info.powered
            spacing: VitrailTokens.popup.cardGap

            VitrailText {
                Layout.fillWidth: true
                variant: "subtitle"
                font.weight: Font.DemiBold
                text: root.t("connection.bluetooth.paired")
            }

            VitrailText {
                Layout.fillWidth: true
                visible: root.info.paired.length === 0
                variant: "content"
                text: root.t("connection.bluetooth.none")
            }

            Repeater {
                model: root.info.paired

                delegate: PopupCard {
                    required property var modelData

                    objectName: "pairedDevice"

                    icon: modelData.connected ? "bluetooth_connected" : "bluetooth"
                    active: modelData.connected
                    title: modelData.name
                    caption: root.subtitle(modelData)

                    VitrailButton {
                        objectName: "pairedAction"

                        Layout.fillWidth: true
                        busy: actionRun.busy
                        variant: modelData.connected ? "outlined" : "tonal"
                        tone: modelData.connected ? "secondary" : "primary"
                        size: "sm"
                        text: modelData.connected ? root.t("network.disconnect") : root.t("network.connect")
                        onClicked: actionRun.run(modelData.connected
                                                ? Commands.bluetoothDisconnect(modelData.mac)
                                                : Commands.bluetoothConnect(modelData.mac),
                                                modelData.mac)
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.info.shown && root.info.powered && root.info.nearby.length > 0
            spacing: VitrailTokens.popup.cardGap

            VitrailText {
                Layout.fillWidth: true
                variant: "subtitle"
                font.weight: Font.DemiBold
                text: root.t("connection.bluetooth.nearby")
            }

            Repeater {
                model: root.info.nearby

                delegate: PopupCard {
                    required property var modelData

                    objectName: "nearbyDevice"

                    icon: "bluetooth"
                    title: modelData.name
                    caption: root.subtitle(modelData)

                    VitrailButton {
                        objectName: "nearbyAction"

                        Layout.fillWidth: true
                        busy: actionRun.busy
                        variant: "tonal"
                        tone: "primary"
                        size: "sm"
                        text: root.t("network.connect")
                        onClicked: actionRun.run(Commands.bluetoothConnect(modelData.mac), modelData.mac)
                    }
                }
            }
        }
    }

    // One action at a time: the popup's state is read again when it ends.
    AsyncRun {
        id: actionRun

        onFinished: root.refreshRequested()
    }
}
