pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// M3E confirmation modal for applying or discarding Studio Editor changes.
Item {
    id: root

    property bool open: false
    property string mode: "apply"
    property var strings: ({})

    signal confirmed()
    signal dismissed()

    readonly property bool isCancel: root.mode === "cancel"
    property real progress: root.open ? 1 : 0

    Behavior on progress {
        NumberAnimation {
            duration: VitrailTokens.duration("fast")
            easing.type: Easing.OutCubic
        }
    }

    visible: root.open || root.progress > 0.001
    opacity: root.progress
    focus: root.open

    onOpenChanged: {
        if (root.open)
            root.forceActiveFocus()
    }

    Keys.onEscapePressed: root.dismissed()
    Keys.onReturnPressed: root.confirmed()
    Keys.onEnterPressed: root.confirmed()

    function t(key) {
        var value = root.strings ? root.strings[key] : undefined
        return value === undefined ? key : value
    }

    // Dimmed full-screen scrim; clicking outside the card dismisses.
    Rectangle {
        anchors.fill: parent
        color: VitrailTokens.color("surface", "#111318")
        opacity: 0.56

        MouseArea {
            anchors.fill: parent
            enabled: root.open
            hoverEnabled: root.open
            preventStealing: true
            onClicked: root.dismissed()
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: parent.width > 48 ? Math.min(420, parent.width - 48) : 420
        height: cardColumn.implicitHeight + 2 * VitrailTokens.gap("lg")
        radius: Math.round(VitrailTokens.radius * 1.35)
        color: VitrailTokens.solid("surfaceHigh", 0.98)
        border.width: 1
        border.color: VitrailTokens.solid("foreground", 0.14)
        scale: 0.94 + 0.06 * root.progress

        MouseArea {
            anchors.fill: parent
            enabled: root.open
            hoverEnabled: root.open
            preventStealing: true
        }

        ColumnLayout {
            id: cardColumn

            anchors {
                fill: parent
                margins: VitrailTokens.gap("lg")
            }
            spacing: VitrailTokens.gap("md")

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: 22
                color: VitrailTokens.solid(root.isCancel ? "error" : "primary", 0.16,
                                           VitrailTokens.color("surfaceHigh", "#282a2f"))
                border.width: 1
                border.color: VitrailTokens.solid(root.isCancel ? "error" : "primary", 0.34,
                                                  VitrailTokens.color("surfaceHigh", "#282a2f"))

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.isCancel ? "undo" : "check"
                    size: "md"
                    tone: root.isCancel ? "error" : "primary"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    variant: "subtitle"
                    wrapMode: Text.WordWrap
                    text: root.isCancel
                          ? root.t("studio.confirm.cancel.title")
                          : root.t("studio.confirm.apply.title")
                }

                VitrailText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    variant: "body"
                    wrapMode: Text.WordWrap
                    opacity: 0.78
                    text: root.isCancel
                          ? root.t("studio.confirm.cancel.body")
                          : root.t("studio.confirm.apply.body")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                VitrailButton {
                    objectName: "studioConfirmBack"
                    Layout.fillWidth: true
                    variant: "tonal"
                    tone: "secondary"
                    text: root.t("studio.confirm.keepEditing")
                    onClicked: root.dismissed()
                }

                VitrailButton {
                    objectName: "studioConfirmAccept"
                    Layout.fillWidth: true
                    variant: "flat"
                    tone: root.isCancel ? "error" : "primary"
                    icon: root.isCancel ? "undo" : "check"
                    text: root.isCancel
                          ? root.t("studio.confirm.cancel.action")
                          : root.t("studio.confirm.apply.action")
                    onClicked: root.confirmed()
                }
            }
        }
    }
}
