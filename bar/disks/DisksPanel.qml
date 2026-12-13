import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "disks.js" as Disks

// The disks element's popup: one card per drive (removable or internal data)
// with its name, its kind (a USB glyph and "Removable", or a fixed disk and
// "Internal") and model, a meter of how full it is in three tones (blue, then
// orange from 70 %, red from 90 %) with its percentage and the total size
// beside it, the used/total line, its mount point, and its actions: Mount or
// Unmount in one place, Open while mounted, Eject (removable only) while
// unmounted. An unmounted drive has no reading: the meter keeps its quiet
// track and no percentage is shown. A disabled action keeps its place with the
// reason underneath; mounting an internal drive at start is a setting, not a
// popup control; a failed udisksctl action is a calm line with the text it
// returned, never a crash. The gear opens the element's block in Settings →
// Bar elements.
Item {
    id: root

    property var strings: ({})
    property var snapshot: ({})
    // The `disksIgnore` preference: an ignored drive draws no card.
    property string ignore: ""
    // An action is running: every button waits for it.
    property bool busy: false
    // udisksctl's error text from the last failed action.
    property string error: ""
    signal settingsRequested()
    // One action of `python3 -m vitrail.disks`: mount/unmount/eject take the
    // device node, open takes its mount point.
    signal actionRequested(string action, string target)

    readonly property bool ready: Disks.ready(root.snapshot)
    readonly property var devices: Disks.visibleDevices(root.snapshot, root.ignore)
    // About three cards fit before the list starts to scroll.
    readonly property real listMax: VitrailTokens.size("display") * 20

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
            icon: "hard_drive"
            title: root.t("bar.widget.disks")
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
            text: root.t("bar.disks.unreadable")
        }

        Flickable {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(cards.implicitHeight, root.listMax)
            visible: root.ready && root.devices.length > 0
            contentWidth: width
            contentHeight: cards.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: cards

                width: list.width
                spacing: VitrailTokens.popup.cardGap

                Repeater {
                    model: root.devices

                    // One card: who the drive is (glyph, name, kind and
                    // model), how full it is (meter, percent, total), where it
                    // lives (used line, mount point) and what it can do.
                    delegate: Rectangle {
                        id: card

                        required property var modelData

                        readonly property var device: card.modelData
                        readonly property int share: Disks.percent(card.device)

                        objectName: "drive"

                        Layout.fillWidth: true
                        implicitHeight: content.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                        border.width: 1
                        border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                        ColumnLayout {
                            id: content

                            anchors.fill: parent
                            anchors.leftMargin: VitrailTokens.gap("md")
                            anchors.rightMargin: VitrailTokens.gap("md")
                            anchors.topMargin: VitrailTokens.popup.cardPadY
                            anchors.bottomMargin: VitrailTokens.popup.cardPadY
                            spacing: VitrailTokens.popup.cardGap

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                VitrailIcon {
                                    objectName: "kindIcon"

                                    Layout.alignment: Qt.AlignTop
                                    icon: Disks.iconOf(card.device)
                                    tone: card.device.mounted ? "primary" : "muted"
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    VitrailText {
                                        objectName: "name"

                                        Layout.fillWidth: true
                                        variant: "subtitle"
                                        elide: Text.ElideRight
                                        text: Disks.nameOf(card.device)
                                    }

                                    VitrailText {
                                        objectName: "caption"

                                        Layout.fillWidth: true
                                        variant: "label"
                                        elide: Text.ElideRight
                                        text: [root.t(Disks.kindKey(card.device))]
                                              .concat(Disks.details(card.device)).join(" · ")
                                    }
                                }
                            }

                            // The meter and the total beside it; an unmounted
                            // drive keeps the quiet track and no percentage.
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                VitrailMeter {
                                    objectName: "usage"

                                    Layout.fillWidth: true
                                    value: card.share < 0 ? -1 : card.share / 100
                                    tone: Disks.tone(card.device)
                                }

                                VitrailText {
                                    objectName: "percentText"

                                    variant: "label"
                                    visible: card.share >= 0
                                    color: VitrailTokens.color(VitrailVariants.tone[Disks.tone(card.device)].role)
                                    text: card.share + " %"
                                }

                                VitrailText {
                                    objectName: "totalText"

                                    variant: "body"
                                    text: Disks.humanSize(card.device.size)
                                }
                            }

                            VitrailText {
                                objectName: "usageText"

                                Layout.fillWidth: true
                                variant: "label"
                                elide: Text.ElideRight
                                text: card.share >= 0
                                      ? root.t("bar.disks.used").replace("%1", Disks.humanSize(card.device.used))
                                                               .replace("%2", Disks.humanSize(card.device.size))
                                      : root.t("bar.disks.notMounted")
                            }

                            VitrailText {
                                objectName: "mountPoint"

                                Layout.fillWidth: true
                                visible: !!card.device.mounted && !!card.device.mountpoint
                                variant: "label"
                                elide: Text.ElideMiddle
                                text: visible ? root.t("bar.disks.mountPoint").replace("%1", card.device.mountpoint) : ""
                            }

                            // Mount and Unmount share one place: the drive is
                            // one or the other. Eject is only on a removable drive.
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                VitrailButton {
                                    objectName: "mount"

                                    Layout.fillWidth: true
                                    visible: !card.device.mounted
                                    variant: "tonal"
                                    tone: "primary"
                                    size: "sm"
                                    icon: "download"
                                    text: root.t("bar.disks.mount")
                                    enabled: !root.busy && Disks.allowed(card.device, "mount")
                                    onClicked: root.actionRequested("mount", card.device.name)
                                }

                                VitrailButton {
                                    objectName: "unmount"

                                    Layout.fillWidth: true
                                    visible: !!card.device.mounted
                                    variant: "tonal"
                                    tone: "secondary"
                                    size: "sm"
                                    icon: "close"
                                    text: root.t("bar.disks.unmount")
                                    enabled: !root.busy && Disks.allowed(card.device, "unmount")
                                    onClicked: root.actionRequested("unmount", card.device.name)
                                }

                                VitrailButton {
                                    objectName: "open"

                                    Layout.fillWidth: true
                                    variant: "tonal"
                                    tone: "secondary"
                                    size: "sm"
                                    icon: "folder_open"
                                    text: root.t("bar.disks.open")
                                    enabled: !root.busy && Disks.allowed(card.device, "open")
                                    onClicked: root.actionRequested("open", card.device.mountpoint)
                                }

                                VitrailButton {
                                    objectName: "eject"

                                    Layout.fillWidth: true
                                    visible: !card.device.internal
                                    variant: "plain"
                                    tone: "secondary"
                                    size: "sm"
                                    icon: "eject"
                                    text: root.t("bar.disks.eject")
                                    enabled: !root.busy && Disks.allowed(card.device, "eject")
                                    onClicked: root.actionRequested("eject", card.device.name)
                                }
                            }

                            Repeater {
                                model: Disks.reasons(card.device, root.busy)

                                delegate: VitrailText {
                                    required property string modelData

                                    objectName: "reason"

                                    Layout.fillWidth: true
                                    variant: "label"
                                    wrapMode: Text.WordWrap
                                    text: root.t(modelData)
                                }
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
            text: root.t("bar.disks.empty")
        }

        VitrailText {
            objectName: "actionError"

            Layout.fillWidth: true
            visible: root.error !== ""
            variant: "label"
            wrapMode: Text.WordWrap
            text: root.error
        }
    }
}
