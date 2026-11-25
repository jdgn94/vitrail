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
    property bool clickable: false

    signal chosen()

    default property alias content: body.data
    property alias trailing: trailingRow.data

    Layout.fillWidth: true
    implicitWidth: column.implicitWidth + 2 * VitrailTokens.gap("md")
    implicitHeight: column.implicitHeight + 2 * VitrailTokens.gap("md")
    radius: VitrailTokens.radius * 0.75
    color: VitrailTokens.solid("foreground", card.clickable && hover.hovered ? 0.12 : 0.06)
    activeFocusOnTab: card.clickable
    Keys.onReturnPressed: if (card.clickable) card.chosen()
    Keys.onSpacePressed: if (card.clickable) card.chosen()

    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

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
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                objectName: "cardIcon"

                Layout.alignment: Qt.AlignTop
                icon: card.icon
                tone: card.tone
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                VitrailText {
                    objectName: "cardTitle"

                    Layout.fillWidth: true
                    variant: "subtitle"
                    elide: Text.ElideRight
                    text: card.title
                }

                VitrailText {
                    objectName: "cardCaption"

                    Layout.fillWidth: true
                    visible: card.caption !== ""
                    variant: "label"
                    elide: Text.ElideRight
                    text: card.caption
                }
            }

            RowLayout {
                id: trailingRow

                Layout.alignment: Qt.AlignTop
                visible: trailingRow.children.length > 0
                spacing: VitrailTokens.gap("sm")
            }
        }

        ColumnLayout {
            id: body

            Layout.fillWidth: true
            visible: body.children.length > 0
            spacing: VitrailTokens.gap("sm")
        }
    }
}
