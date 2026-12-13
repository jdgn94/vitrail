import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "actions.js" as Session

// The session actions as a bar popout: icon and label rows with a pill
// hover, the destructive one in the error tone, like the tray menus.
ColumnLayout {
    id: root

    property var strings: ({})
    property bool canHibernate: false

    signal chosen(string key)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    readonly property int rowWidth: 232

    spacing: VitrailTokens.popup.rowGap

    Repeater {
        id: rows

        model: Session.available(root.canHibernate)

        delegate: Item {
            id: row

            required property var modelData
            required property int index

            readonly property bool danger: row.modelData.tone === "error"
            readonly property string role: row.danger ? "error" : "foreground"
            readonly property color ink: VitrailTokens.color(row.role)
            readonly property real rTop: row.index === 0
                                         ? VitrailTokens.popup.rowRadiusOuter
                                         : VitrailTokens.popup.rowRadiusInner
            readonly property real rBot: row.index === rows.count - 1
                                         ? VitrailTokens.popup.rowRadiusOuter
                                         : VitrailTokens.popup.rowRadiusInner

            Layout.fillWidth: true
            Layout.preferredWidth: root.rowWidth
            implicitHeight: VitrailTokens.popup.rowHeight

            // Keyboard: Tab reaches a row, the arrows move through the list,
            // Enter or Space runs the action.
            activeFocusOnTab: true
            KeyNavigation.up: rows.itemAt(row.index - 1)
            KeyNavigation.down: rows.itemAt(row.index + 1)
            Keys.onReturnPressed: root.chosen(row.modelData.key)
            Keys.onSpacePressed: root.chosen(row.modelData.key)

            Rectangle {
                anchors.fill: parent
                topLeftRadius: row.rTop
                topRightRadius: row.rTop
                bottomLeftRadius: row.rBot
                bottomRightRadius: row.rBot
                color: VitrailTokens.solid(row.role, hover.hovered
                                                     ? (row.danger ? 0.18 : 0.11)
                                                     : (row.danger ? 0.08 : 0.055))
                border.width: 1
                border.color: VitrailTokens.solid(row.role, hover.hovered ? 0.28 : 0.10)

                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
            }

            RowLayout {
                id: line

                anchors.fill: parent
                anchors.leftMargin: VitrailTokens.gap("sm")
                anchors.rightMargin: VitrailTokens.gap("sm")
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.preferredWidth: VitrailTokens.popup.rowBadge
                    Layout.preferredHeight: VitrailTokens.popup.rowBadge
                    radius: width / 2
                    color: VitrailTokens.solid(row.danger ? "error" : "primary", 0.14)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: VitrailTokens.popup.rowIcon
                        icon: row.modelData.icon
                        tone: row.danger ? "error" : "primary"
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "body"
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    text: root.t(row.modelData.label)
                    color: row.ink
                }
            }

            HoverHandler {
                id: hover
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.chosen(row.modelData.key)
            }

            // Where the keyboard is.
            Rectangle {
                anchors.fill: parent
                topLeftRadius: row.rTop
                topRightRadius: row.rTop
                bottomLeftRadius: row.rBot
                bottomRightRadius: row.rBot
                color: "transparent"
                border.width: row.activeFocus ? 2 : 0
                border.color: row.ink
                visible: row.activeFocus
            }
        }
    }
}
