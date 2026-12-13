pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "modes_ui.js" as ModesUI

// The System Modes popup: shows the current active mode and trigger reason,
// lets the user toggle a manual mode or return to automatic switching, and
// links to the full Modes settings page.
Item {
    id: root

    property var strings: ({})
    property var modes: []
    property var activeMode: null
    property string activeId: ""
    property string reason: "none"
    property string manualId: ""

    signal modeToggled(string id)
    signal clearManualRequested()
    signal manageRequested()
    signal settingsRequested()

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    implicitWidth: 360
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: ModesUI.iconOf(root.activeMode)
            title: root.t("bar.widget.modes")
            subtitle: root.activeMode ? ModesUI.reasonLabel(root.reason, root.t) : root.t("bar.modes.auto")
            badge: root.activeMode ? ModesUI.labelOf(root.activeMode, root.t) : ""
            tone: root.activeMode ? "primary" : "muted"

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.manualId !== ""
            spacing: VitrailTokens.gap("sm")

            VitrailButton {
                objectName: "modesClearManual"

                Layout.fillWidth: true
                variant: "tonal"
                tone: "primary"
                size: "sm"
                icon: "auto_awesome"
                text: root.t("bar.modes.clearManual")
                onClicked: root.clearManualRequested()
            }
        }

        VitrailText {
            objectName: "modesEmpty"

            Layout.fillWidth: true
            visible: !root.modes || root.modes.length === 0
            variant: "content"
            opacity: 0.72
            wrapMode: Text.WordWrap
            text: root.t("bar.modes.empty")
        }

        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(modesCol.implicitHeight, 320)
            visible: root.modes && root.modes.length > 0
            contentWidth: width
            contentHeight: modesCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: modesCol

                width: parent.width
                spacing: VitrailTokens.popup.cardGap

                Repeater {
                    model: root.modes

                    delegate: PopupCard {
                        required property var modelData

                        objectName: "modeCard-" + modelData.id
                        icon: modelData.icon || "bolt"
                        title: ModesUI.labelOf(modelData, root.t)
                        caption: ModesUI.modeCaption(modelData, root.t)
                        active: modelData.id === root.activeId
                        badge: modelData.id === root.activeId
                               ? (root.manualId === modelData.id ? root.t("bar.modes.manual") : root.t("modes.active"))
                               : ""
                        clickable: true
                        onChosen: root.modeToggled(modelData.id)
                    }
                }
            }
        }

        VitrailButton {
            objectName: "modesManage"

            Layout.fillWidth: true
            variant: "plain"
            tone: "secondary"
            size: "sm"
            icon: "tune"
            text: root.t("bar.modes.manage")
            onClicked: root.manageRequested()
        }
    }
}
