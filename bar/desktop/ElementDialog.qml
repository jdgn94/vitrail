import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../elements"
import "../elements.js" as Elements

// One element's settings, in a dialog over the editor: the row's gear opens it,
// the scrim, Escape or the close button shut it. The block is the element's own
// (`bar/elements/<Id>Settings.qml`), the one every element ships with.
Item {
    id: root

    property var strings: ({})
    property var colors
    property var prefs
    property string cacheDir: ""
    // The element whose settings are shown ("" = closed).
    property string elementId: ""

    signal closed()

    visible: root.elementId !== ""
    z: 300
    focus: root.visible

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Keys.onEscapePressed: root.closed()

    // The scrim: a click outside the card closes, and nothing behind the
    // dialog takes a click meanwhile.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.2)

        MouseArea {
            anchors.fill: parent
            onClicked: root.closed()
        }
    }

    VitrailSurface {
        id: card

        readonly property real maxHeight: Math.max(360, Math.min(620, root.height * 0.74))
        readonly property real desiredHeight: headerRow.implicitHeight + body.spacing
                                              + content.implicitHeight + 2 * body.anchors.margins

        anchors.centerIn: parent
        width: Math.max(460, Math.min(760, root.width * 0.55))
        // Adapts to the element's options up to the previous maximum; taller blocks scroll.
        height: Math.min(card.maxHeight, Math.max(120, card.desiredHeight))
        radius: VitrailTokens.radius
        style: VitrailTokens.surfaceMode
        tint: VitrailTokens.color("surfaceHigh")
        opacityLevel: VitrailTokens.opacity

        Behavior on height {
            NumberAnimation {
                duration: VitrailTokens.duration("fast")
                easing.type: Easing.OutCubic
            }
        }

        ColumnLayout {
            id: body

            anchors.fill: parent
            anchors.margins: VitrailTokens.gap("lg")
            spacing: VitrailTokens.gap("md")

            RowLayout {
                id: headerRow

                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                VitrailIcon {
                    icon: Elements.icon(root.elementId)
                    color: root.colors.primary
                    pixelSize: 22
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "title"
                    elide: Text.ElideRight
                    text: root.t("bar.widget." + root.elementId)
                }

                VitrailButton {
                    objectName: "elementDialogClose"
                    variant: "plain"
                    tone: "secondary"
                    icon: "close"
                    onClicked: root.closed()
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: content.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: content

                    width: parent.width
                    spacing: VitrailTokens.gap("md")

                    ElementBlock {
                        Layout.fillWidth: true
                        elementId: root.elementId
                        colors: root.colors
                        prefs: root.prefs
                        strings: root.strings
                        cacheDir: root.cacheDir
                        // The dialog's header names it.
                        titled: false
                    }
                }
            }
        }
    }
}
