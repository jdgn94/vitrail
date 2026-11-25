import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "keyboard.js" as Keyboard

// The layout switcher: one card per layout of the added keyboards, with the
// keyboard names and the quick-switch combination in its caption. The card is
// the choice: a click (or Enter) switches to its layout.
Item {
    id: root

    property var strings: ({})
    // The parsed `hyprctl devices -j`.
    property var keyboards: []

    signal layoutRequested(string layout)
    // The gear opens the settings of what the popup is showing.
    signal settingsRequested()

    readonly property var rows: Keyboard.layoutRows(root.keyboards)

    implicitWidth: 340
    implicitHeight: body.implicitHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("md")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                icon: "keyboard"
                color: VitrailTokens.color("primary")
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                VitrailText {
                    variant: "subtitle"
                    text: root.t("keyboard.layouts")
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "label"
                    opacity: 0.7
                    wrapMode: Text.Wrap
                    text: root.t("keyboard.layouts.help")
                }
            }

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        VitrailText {
            Layout.fillWidth: true
            visible: root.rows.length === 0
            variant: "content"
            text: root.t("keyboard.none")
        }

        Repeater {
            model: root.rows

            delegate: PopupCard {
                required property var modelData

                objectName: "layoutCard"

                icon: "language"
                title: modelData.title
                caption: modelData.subtitle
                active: modelData.active
                clickable: true
                onChosen: root.layoutRequested(modelData.key)
            }
        }
    }
}
