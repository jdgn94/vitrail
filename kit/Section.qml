import QtQuick
import QtQuick.Layouts
import "base"

// Titled block of settings: a rounded card with a scalloped icon badge, title,
// optional status pill, hairline divider and rows. Flat and marginless when
// untitled (e.g. inside an editor accordion).
Rectangle {
    id: root

    property string title: ""
    property string icon: ""
    property string badge: ""
    property color foreground: VitrailTokens.color("foreground", "#e2e2e9")
    property color accent: VitrailTokens.color("primary", "#a8c7fa")

    readonly property bool hasHeading: root.title !== "" || root.icon !== "" || root.badge !== ""
    readonly property real pad: root.hasHeading ? VitrailTokens.gap("lg") : 0

    default property alias content: holder.data

    implicitWidth: inner.implicitWidth + 2 * root.pad
    implicitHeight: inner.implicitHeight + 2 * root.pad
    radius: root.hasHeading ? VitrailTokens.radius * VitrailTokens.card.radiusFactor : 0
    color: root.hasHeading
           ? VitrailTokens.solid("foreground", VitrailTokens.card.fillAlpha, VitrailTokens.color("surfaceHigh", "#282a2f"))
           : "transparent"
    border.width: root.hasHeading ? 1 : 0
    border.color: root.hasHeading
                  ? VitrailTokens.color("outline", Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.12))
                  : "transparent"

    ColumnLayout {
        id: inner

        x: root.pad
        y: root.pad
        width: Math.max(0, root.width - 2 * root.pad)
        height: Math.max(0, root.height - 2 * root.pad)
        spacing: root.hasHeading ? VitrailTokens.gap("md") : 0

        RowLayout {
            Layout.fillWidth: true
            // A block with no title of its own (the editor's accordion: its row
            // names it) keeps no empty heading space.
            visible: root.hasHeading
            spacing: VitrailTokens.gap("sm")

            Item {
                visible: root.icon !== ""
                Layout.preferredWidth: VitrailTokens.card.sectionBadge
                Layout.preferredHeight: VitrailTokens.card.sectionBadge

                VitrailShape {
                    anchors.fill: parent
                    kind: "cookie9"
                    fill: VitrailTokens.solid(root.accent, VitrailTokens.card.badgeAlpha, VitrailTokens.color("surfaceHigh", "#282a2f"))
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.icon
                    color: root.accent
                    pixelSize: 18
                }
            }

            Text {
                text: root.title
                color: root.foreground
                font.pixelSize: 16
                font.weight: Font.DemiBold
                font.family: VitrailTokens.fontFamily
            }

            Rectangle {
                visible: root.badge !== ""
                implicitWidth: badgeLabel.implicitWidth + 14
                implicitHeight: 18
                radius: 9
                color: VitrailTokens.solid(root.accent, 0.18, VitrailTokens.color("surfaceHigh", "#282a2f"))
                border.width: 1
                border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.30)

                Text {
                    id: badgeLabel

                    anchors.centerIn: parent
                    text: root.badge
                    color: root.accent
                    font.pixelSize: 10
                    font.family: VitrailTokens.fontFamily
                }
            }

            Item { Layout.fillWidth: true }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            visible: root.hasHeading && holder.children.length > 0
            color: VitrailTokens.color("outline", Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.10))
        }

        ColumnLayout {
            id: holder

            Layout.fillWidth: true
            spacing: VitrailTokens.gap("md")
        }
    }
}
