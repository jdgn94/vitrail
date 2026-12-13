import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "caffeine.js" as Caffeine

// The caffeine popup: the switch, the four durations and what the inhibitor
// reports. The duration is only remembered (`caffeineMinutes`); the inhibitor
// itself is Quickshell's, enabled in bar/shell.qml and gone when it is off.
// The gear opens the element's block in the editor's Bar tab.
Item {
    id: root

    property var strings: ({})
    property bool caffeineOn: false
    property double until: 0
    property bool inhibiting: false
    property int defaultMinutes: Caffeine.DEFAULT_MINUTES
    property double now: Date.now()

    signal settingsRequested()
    signal toggleRequested()
    signal durationRequested(int minutes)

    readonly property var state: Caffeine.state(root.caffeineOn, root.until, root.now)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    implicitWidth: 380
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: "coffee"
            title: root.t("bar.widget.caffeine")
            badge: root.state.on
                   ? (root.state.timed ? Caffeine.durationText(root.state.minutes, root.t) : root.t("bar.caffeine.untilOff"))
                   : ""
            tone: root.state.on ? "primary" : "muted"

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: controlsCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
            color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

            ColumnLayout {
                id: controlsCol

                anchors.fill: parent
                anchors.leftMargin: VitrailTokens.gap("md")
                anchors.rightMargin: VitrailTokens.gap("md")
                anchors.topMargin: VitrailTokens.popup.cardPadY
                anchors.bottomMargin: VitrailTokens.popup.cardPadY
                spacing: VitrailTokens.popup.cardGap

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailText {
                        objectName: "caffeineState"

                        Layout.fillWidth: true
                        variant: "body"
                        wrapMode: Text.WordWrap
                        text: Caffeine.summary(root.caffeineOn, root.until, root.now, root.t)
                    }

                    VitrailSwitch {
                        objectName: "caffeineSwitch"

                        checked: root.state.on
                        foreground: VitrailTokens.color("foreground")
                        accent: VitrailTokens.color("primary")
                        onToggled: root.toggleRequested()
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "label"
                    opacity: 0.72
                    text: root.t("bar.caffeine.duration")
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: Caffeine.DURATIONS

                        delegate: VitrailButton {
                            required property int modelData

                            objectName: "duration-" + modelData

                            Layout.fillWidth: true
                            variant: root.defaultMinutes === modelData ? "tonal" : "plain"
                            tone: "secondary"
                            size: "sm"
                            text: Caffeine.durationLabel(modelData, root.t)
                            onClicked: root.durationRequested(modelData)
                        }
                    }
                }
            }
        }

        VitrailText {
            objectName: "inhibitorState"

            Layout.fillWidth: true
            variant: "label"
            opacity: 0.72
            wrapMode: Text.WordWrap
            text: root.t("bar.caffeine.state") + ": " + Caffeine.detail(root.inhibiting, root.t)
        }
    }
}
