import QtQuick
import QtQuick.Layouts
import "kit"
import "kit/base"

// Unified M3E header for bar popups: a scalloped icon badge, title over
// optional wrapped subtitle, optional status pill, trailing controls and a
// hairline bottom divider.
ColumnLayout {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string badge: ""
    property string tone: "primary"
    property string badgeTone: root.tone
    property bool divider: true

    default property alias trailing: trailingRow.data

    Layout.fillWidth: true
    spacing: VitrailTokens.gap("sm")

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        Item {
            visible: root.icon !== ""
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: VitrailTokens.popup.headerBadge
            implicitHeight: implicitWidth

            VitrailShape {
                anchors.fill: parent
                kind: "cookie9"
                fill: VitrailTokens.solid(root.tone, VitrailTokens.popup.badgeAlpha)
            }

            VitrailIcon {
                objectName: "popupHeaderIcon"
                anchors.centerIn: parent
                pixelSize: VitrailTokens.popup.headerIcon
                icon: root.icon
                tone: root.tone
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            VitrailText {
                objectName: "popupHeaderTitle"
                Layout.fillWidth: true
                variant: "subtitle"
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                text: root.title
            }

            VitrailText {
                objectName: "popupHeaderSubtitle"
                Layout.fillWidth: true
                visible: root.subtitle !== ""
                variant: "label"
                opacity: 0.72
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: root.subtitle
            }
        }

        Rectangle {
            objectName: "popupHeaderBadge"
            visible: root.badge !== ""
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: VitrailTokens.popup.pillHeight
            implicitWidth: badgeText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
            radius: height / 2
            color: VitrailTokens.solid(root.badgeTone, VitrailTokens.popup.badgeAlpha)

            VitrailText {
                id: badgeText

                anchors.centerIn: parent
                variant: "label"
                font.weight: Font.DemiBold
                color: VitrailTokens.color(root.badgeTone)
                text: root.badge
            }
        }

        RowLayout {
            id: trailingRow

            Layout.alignment: Qt.AlignTop
            visible: trailingRow.children.length > 0
            spacing: VitrailTokens.gap("xs")
        }
    }

    Rectangle {
        objectName: "popupHeaderDivider"
        visible: root.divider
        Layout.fillWidth: true
        implicitHeight: 1
        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
    }
}
