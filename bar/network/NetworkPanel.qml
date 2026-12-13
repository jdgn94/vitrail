import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import ".."
import "../kit"
import "../kit/base"
import "format.js" as Format
import "network.js" as Network

// Network popup: a status header, then one card per Ethernet device and per
// Wi-Fi network, each with its connect / disconnect button.
// Sized to its content; the caller places it in the bar popup.
Item {
    id: root

    property var strings: ({})
    // The link's latency and traffic (`vitrail.network link`).
    property var stats: ({})
    // "internet" or "bluetooth": the connection chip and the Bluetooth chip
    // both open this popup, each on its own tab.
    property string tab: "internet"
    // What `vitrail.network bluetooth` printed, for the Bluetooth tab.
    property var bluetooth: ({})

    // The Bluetooth tab asks the shell for a fresh copy after an action.
    signal refreshRequested()
    // The gear opens the settings of what the popup is showing (its tab).
    signal settingsRequested()

    // --- state ---------------------------------------------------------------
    readonly property var wifiDevice: root.deviceOf(DeviceType.Wifi, false)
    readonly property var wiredDevice: root.deviceOf(DeviceType.Wired, true)
    readonly property bool hasWifi: root.wifiDevice !== null
    readonly property var wifiNetwork: {
        var networks = root.wifiDevice ? root.wifiDevice.networks.values : []
        for (var i = 0; i < networks.length; i++) {
            if (networks[i].connected)
                return networks[i]
        }
        return null
    }
    // NetworkManager may not list the devices (Quickshell 0.3 skips some
    // setups), yet still reports connectivity: that alone counts as online.
    readonly property bool online: root.wiredDevice !== null || root.wifiNetwork !== null
                                   || Networking.connectivity === NetworkConnectivity.Full
    // How the link moves: "12 ms · ↓ 1.2 MB/s ↑ 80 kB/s", or nothing.
    readonly property string metrics: Format.summary(root.stats)

    implicitWidth: 380
    implicitHeight: body.implicitHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    // First device of a type, or the first connected one when asked.
    function deviceOf(type, connected) {
        var devices = Networking.devices.values
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === type && (!connected || devices[i].connected))
                return devices[i]
        }
        return null
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            VitrailTabs {
                Layout.fillWidth: true
                variant: "pills"
                tabs: [
                    { key: "internet", icon: "public", label: root.t("connection.tab.internet") },
                    { key: "bluetooth", icon: "bluetooth", label: root.t("connection.bluetooth") }
                ]
                current: root.tab
                onSelected: function (key) { root.tab = key }
            }

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
        }

        // --- Internet --------------------------------------------------------
        ColumnLayout {
            id: internet

            Layout.fillWidth: true
            visible: root.tab === "internet"
            spacing: VitrailTokens.gap("sm")

        // --- status ----------------------------------------------------------
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusRow.implicitHeight + 2 * VitrailTokens.popup.cardPadY
            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
            color: VitrailTokens.solid("primary", root.online ? 0.12 : 0.055)
            border.width: 1
            border.color: VitrailTokens.solid(root.online ? "primary" : "foreground", root.online ? 0.28 : 0.11)

            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("base") } }
            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("base") } }

            RowLayout {
                id: statusRow

                anchors.fill: parent
                anchors.leftMargin: VitrailTokens.gap("md")
                anchors.rightMargin: VitrailTokens.gap("md")
                anchors.topMargin: VitrailTokens.popup.cardPadY
                anchors.bottomMargin: VitrailTokens.popup.cardPadY
                spacing: VitrailTokens.gap("sm")

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 36
                    implicitHeight: 36

                    VitrailShape {
                        anchors.fill: parent
                        kind: "cookie9"
                        fill: VitrailTokens.solid(root.online ? "primary" : "foreground",
                                                  root.online ? VitrailTokens.popup.badgeAlpha : VitrailTokens.popup.badgeInactiveAlpha)
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 18
                        icon: root.wiredDevice ? "lan"
                              : root.wifiNetwork ? Network.wifiGlyph(root.wifiNetwork.signalStrength)
                              : root.online ? "lan" : "signal_wifi_off"
                        tone: root.online ? "primary" : "muted"
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "subtitle"
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        text: root.t("network.title")
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "content"
                        elide: Text.ElideRight
                        text: root.wiredDevice ? root.t("network.ethernet") + " · " + root.wiredDevice.name
                              : root.wifiNetwork ? root.t("network.wifi") + " · " + root.wifiNetwork.name
                              : root.online ? root.t("network.connected") : root.t("network.offline")
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        visible: root.metrics !== ""
                        variant: "label"
                        opacity: 0.72
                        elide: Text.ElideRight
                        text: root.metrics
                    }
                }
            }
        }

        // --- ethernet + wifi -------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: Networking.devices

                delegate: PopupCard {
                    id: wired

                    required property var modelData

                    objectName: "wiredDevice"

                    visible: wired.modelData.type === DeviceType.Wired
                    icon: "lan"
                    active: wired.modelData.connected
                    title: wired.modelData.name
                    caption: !wired.modelData.hasLink ? root.t("network.linkDown")
                             : (wired.modelData.connected ? root.t("network.connected") : root.t("network.offline"))
                               + (wired.modelData.linkSpeed > 0 ? " · " + wired.modelData.linkSpeed + " Mb/s" : "")

                    VitrailButton {
                        objectName: "wiredAction"

                        Layout.fillWidth: true
                        variant: wired.modelData.connected ? "outlined" : "tonal"
                        tone: wired.modelData.connected ? "secondary" : "primary"
                        size: "sm"
                        text: wired.modelData.connected ? root.t("network.disconnect") : root.t("network.connect")
                        onClicked: {
                            if (wired.modelData.connected)
                                wired.modelData.disconnect()
                            else if (wired.modelData.network)
                                wired.modelData.network.connect()
                        }
                    }
                }
            }

            VitrailText {
                Layout.fillWidth: true
                Layout.leftMargin: VitrailTokens.gap("xs")
                visible: Networking.devices.values.length === 0 && !root.online
                variant: "content"
                text: root.t("network.noDevices")
            }

            // No Wi-Fi hardware: no switch, just the reason.
            VitrailText {
                Layout.fillWidth: true
                Layout.leftMargin: VitrailTokens.gap("xs")
                visible: !root.hasWifi
                variant: "content"
                text: root.t("network.wifiMissing")
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: VitrailTokens.gap("xs")
                Layout.rightMargin: VitrailTokens.gap("xs")
                visible: root.hasWifi

                VitrailText {
                    Layout.fillWidth: true
                    variant: "body"
                    text: root.t("network.wifiEnabled")
                }

                VitrailSwitch {
                    checked: Networking.wifiEnabled
                    onToggled: function (value) { Networking.wifiEnabled = value }
                }
            }

            Scroller {
                visible: root.hasWifi && Networking.wifiEnabled
                visibleRows: 12
                spacing: VitrailTokens.popup.cardGap

                Repeater {
                    model: root.wifiDevice ? root.wifiDevice.networks : []

                    delegate: PopupCard {
                        id: wifi

                        required property var modelData

                        objectName: "wifiNetwork"

                        width: parent.width
                        icon: Network.wifiGlyph(wifi.modelData.signalStrength)
                        active: wifi.modelData.connected
                        title: wifi.modelData.name
                        caption: Math.round((wifi.modelData.signalStrength || 0) * 100) + "%"
                                 + (wifi.modelData.connected ? " · " + root.t("network.connected") : "")

                        VitrailButton {
                            objectName: "wifiAction"

                            Layout.fillWidth: true
                            busy: wifi.modelData.stateChanging
                            variant: wifi.modelData.connected ? "outlined" : "tonal"
                            tone: wifi.modelData.connected ? "secondary" : "primary"
                            size: "sm"
                            text: wifi.modelData.connected ? root.t("network.disconnect") : root.t("network.connect")
                            onClicked: {
                                if (wifi.modelData.connected)
                                    wifi.modelData.disconnect()
                                else
                                    wifi.modelData.connect()
                            }
                        }
                    }
                }
            }
        }
        }

        // --- Bluetooth -------------------------------------------------------
        BluetoothPanel {
            Layout.fillWidth: true
            visible: root.tab === "bluetooth"
            strings: root.strings
            bluetooth: root.bluetooth
            onRefreshRequested: root.refreshRequested()
        }
    }
}
