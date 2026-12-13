import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "colorpicker.js" as ColorPicker

// The colour picker element's popup: the recent colours as a bounded grid of
// swatches with their hex, each one copying on a click, and a button that
// opens the palette (the same `Super+P` panel). The gear opens the element's
// block in Settings.
Item {
    id: root

    property var strings: ({})
    // The recent colours, newest first, as the shell read `colorpickerColors`.
    property var colors: []
    // How many to show (`colorpickerRecent`, 4–24).
    property int limit: ColorPicker.DEFAULT

    signal settingsRequested()
    // A swatch was clicked: the shell copies it, without touching the history.
    signal copyRequested(string hex)
    signal paletteRequested()

    readonly property var list: (Array.isArray(root.colors) ? root.colors : [])
                                  .slice(0, ColorPicker.cap(root.limit))
    readonly property int swatch: VitrailTokens.size("display")
    readonly property real cellWidth: root.swatch * 2

    implicitWidth: 380
    implicitHeight: body.implicitHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: "colorize"
            title: root.t("bar.widget.colorpicker")
            badge: root.list.length > 0 ? String(root.list.length) : ""
            tone: root.list.length > 0 ? "primary" : "muted"

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        VitrailText {
            Layout.fillWidth: true
            variant: "label"
            opacity: 0.7
            text: root.t("bar.colorpicker.recent")
        }

        VitrailText {
            objectName: "empty"

            Layout.fillWidth: true
            visible: root.list.length === 0
            variant: "body"
            wrapMode: Text.WordWrap
            text: root.t("bar.colorpicker.empty")
        }

        Flow {
            Layout.fillWidth: true
            visible: root.list.length > 0
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.list

                delegate: Rectangle {
                    id: cell

                    required property var modelData

                    objectName: "colorSwatch"

                    width: root.cellWidth
                    height: swatchCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", cellHover.hovered ? VitrailTokens.popup.cardHoverAlpha : VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", cellHover.hovered ? VitrailTokens.popup.cardHoverBorderAlpha : VitrailTokens.popup.cardBorderAlpha)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    ColumnLayout {
                        id: swatchCol

                        anchors.fill: parent
                        anchors.leftMargin: VitrailTokens.gap("xs")
                        anchors.rightMargin: VitrailTokens.gap("xs")
                        anchors.topMargin: VitrailTokens.popup.cardPadY
                        anchors.bottomMargin: VitrailTokens.popup.cardPadY
                        spacing: VitrailTokens.gap("xs")

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: root.swatch * 1.25
                            implicitHeight: implicitWidth
                            radius: width / 2
                            color: cell.modelData
                            border.width: 1
                            border.color: VitrailTokens.solid("foreground", 0.25)
                        }

                        VitrailText {
                            objectName: "colorHex"

                            Layout.fillWidth: true
                            variant: "label"
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: cell.modelData
                        }
                    }

                    HoverHandler {
                        id: cellHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.copyRequested(ColorPicker.hex(cell.modelData))
                    }
                }
            }
        }

        VitrailButton {
            objectName: "openPalette"

            Layout.fillWidth: true
            variant: "tonal"
            tone: "primary"
            icon: "palette"
            text: root.t("bar.colorpicker.open")
            onClicked: root.paletteRequested()
        }
    }
}
