import QtQuick
import QtQuick.Layouts
import "kit"
import "kit/base"

// One item of a bar popup's list, as the disks popup first drew it: a calm
// rounded fill, a header (the item's glyph, its name over a caption line) and
// the item's own rows and actions underneath. The glyph is `primary` while the
// item is active and `muted` otherwise; `tone` overrides that (a severity).
// `trailing` takes a small control beside the name (a pin, a quality badge);
// everything else declared inside the card is its body, laid out in a column.
// A `clickable` card is itself the choice (a layout, a copy): the pointer,
// Enter and Space pick it and it says so with `chosen`.
Rectangle {
    id: card

    property string icon: ""
    property string title: ""
    // Joined by the caller, usually as "kind · detail · detail"; "" hides it.
    property string caption: ""
    property bool active: false
    property string tone: card.active ? "primary" : "muted"
    property string badge: ""
    property string badgeTone: card.tone
    property bool clickable: false

    signal chosen()

    default property alias content: body.data
    property alias trailing: trailingRow.data

    Layout.fillWidth: true
    implicitWidth: column.implicitWidth + 2 * VitrailTokens.gap("md")
    implicitHeight: column.implicitHeight + 2 * VitrailTokens.popup.cardPadY
    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
    color: card.active
           ? VitrailTokens.solid(card.tone, card.clickable && hover.hovered ? VitrailTokens.popup.cardActiveHoverAlpha : VitrailTokens.popup.cardActiveAlpha)
           : VitrailTokens.solid("foreground", card.clickable && hover.hovered ? VitrailTokens.popup.cardHoverAlpha : VitrailTokens.popup.cardFillAlpha)
    border.width: 1
    border.color: card.active
                  ? VitrailTokens.solid(card.tone, VitrailTokens.popup.cardActiveBorderAlpha)
                  : (card.clickable && hover.hovered
                     ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                     : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))
    activeFocusOnTab: card.clickable
    Keys.onReturnPressed: if (card.clickable) card.chosen()
    Keys.onSpacePressed: if (card.clickable) card.chosen()

    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

    HoverHandler {
        id: hover

        enabled: card.clickable
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        enabled: card.clickable
        onTapped: card.chosen()
    }

    // Where the keyboard is.
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        visible: card.activeFocus
        color: "transparent"
        border.width: 2
        border.color: VitrailTokens.color("primary")
    }

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.leftMargin: VitrailTokens.gap("md")
        anchors.rightMargin: VitrailTokens.gap("md")
        anchors.topMargin: VitrailTokens.popup.cardPadY
        anchors.bottomMargin: VitrailTokens.popup.cardPadY
        spacing: VitrailTokens.popup.cardGap

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            Item {
                visible: card.icon !== ""
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: VitrailTokens.popup.cardBadge
                implicitHeight: implicitWidth

                VitrailShape {
                    visible: card.active
                    anchors.fill: parent
                    kind: "cookie9"
                    fill: VitrailTokens.solid(card.tone, VitrailTokens.popup.badgeAlpha)
                }

                Rectangle {
                    visible: !card.active
                    anchors.fill: parent
                    radius: width / 2
                    color: VitrailTokens.solid(card.tone === "muted" ? "foreground" : card.tone, VitrailTokens.popup.badgeInactiveAlpha)
                }

                VitrailIcon {
                    objectName: "cardIcon"

                    anchors.centerIn: parent
                    pixelSize: VitrailTokens.popup.cardIcon
                    icon: card.icon
                    tone: card.tone
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                VitrailText {
                    objectName: "cardTitle"

                    Layout.fillWidth: true
                    variant: "body"
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    text: card.title
                }

                VitrailText {
                    objectName: "cardCaption"

                    Layout.fillWidth: true
                    visible: card.caption !== ""
                    variant: "label"
                    opacity: 0.72
                    elide: Text.ElideRight
                    text: card.caption
                }
            }

            Rectangle {
                objectName: "cardBadge"

                visible: card.badge !== ""
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: VitrailTokens.popup.pillHeight
                implicitWidth: cardBadgeText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                radius: height / 2
                color: VitrailTokens.solid(card.badgeTone, VitrailTokens.popup.badgeAlpha)

                VitrailText {
                    id: cardBadgeText

                    anchors.centerIn: parent
                    variant: "label"
                    font.weight: Font.DemiBold
                    color: VitrailTokens.color(card.badgeTone)
                    text: card.badge
                }
            }

            RowLayout {
                id: trailingRow

                Layout.alignment: Qt.AlignVCenter
                visible: trailingRow.children.length > 0
                spacing: VitrailTokens.gap("sm")
            }
        }

        ColumnLayout {
            id: body

            Layout.fillWidth: true
            visible: body.children.length > 0
            spacing: VitrailTokens.popup.cardGap
        }
    }
}
