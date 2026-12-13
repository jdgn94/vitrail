import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"

// The power profile popout: the mode in use, a line about what it does, and
// the three modes as a selector, each with its own icon.
Item {
    id: root

    property var strings: ({})
    // power-saver / balanced / performance.
    property string profile: "balanced"

    signal profileRequested(string profile)
    // The gear opens the settings of what the popup is showing.
    signal settingsRequested()

    readonly property var modes: [
        { key: "power-saver", icon: "energy_savings_leaf", tone: "primary",
          name: "connection.power.saver", detail: "powerprofile.saver.detail" },
        { key: "balanced", icon: "balance", tone: "muted",
          name: "connection.power.balanced", detail: "powerprofile.balanced.detail" },
        { key: "performance", icon: "speed", tone: "info",
          name: "connection.power.performance", detail: "powerprofile.performance.detail" }
    ]
    readonly property var mode: root.modes.find(function (entry) {
        return entry.key === root.profile
    }) || root.modes[1]

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    implicitWidth: 320
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: root.mode.icon
            title: root.t("connection.power")
            subtitle: root.t(root.mode.detail)
            tone: root.mode.tone

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.modes

                delegate: PopupCard {
                    required property var modelData

                    objectName: "powerProfileCard-" + modelData.key
                    icon: modelData.icon
                    title: root.t(modelData.name)
                    caption: root.t(modelData.detail)
                    active: root.profile === modelData.key
                    clickable: true
                    onChosen: root.profileRequested(modelData.key)
                }
            }
        }
    }
}
