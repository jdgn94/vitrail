import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "dnd.js" as Dnd

// The Do Not Disturb popup: the switch, the three durations and the
// applications allowed through. It writes the notifications layer's own keys
// (`notificationDnd`, `notificationMuteUntil`, `notificationUrgentApps`,
// `notificationUrgentBypass`), so the bell, the panel and this card never
// disagree. The gear opens the element's block in the editor's Bar tab.
Item {
    id: root

    property var strings: ({})
    property bool dndOn: false
    property double muteUntil: 0
    property int defaultMinutes: Dnd.DEFAULT_MINUTES
    property string apps: ""
    property bool bypass: true
    property double now: Date.now()

    signal settingsRequested()
    signal toggleRequested()
    signal durationRequested(int minutes)
    signal appsEdited(string text)
    signal bypassToggled(bool value)

    readonly property var state: Dnd.state(root.dndOn, root.muteUntil, root.now)
    readonly property var allowed: Dnd.appList(root.apps)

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
            icon: root.state.on ? "bedtime" : "dark_mode"
            title: root.t("bar.widget.dnd")
            badge: root.state.on && root.state.timed ? Dnd.durationText(root.state.minutes, root.t) : ""
            tone: root.state.on ? "primary" : "muted"

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
            color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

            ColumnLayout {
                id: statusCol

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
                        objectName: "dndState"

                        Layout.fillWidth: true
                        variant: "body"
                        wrapMode: Text.WordWrap
                        text: Dnd.summary(root.dndOn, root.muteUntil, root.now, root.t)
                    }

                    VitrailSwitch {
                        objectName: "dndSwitch"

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
                    text: root.t("bar.dnd.duration")
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: Dnd.DURATIONS

                        delegate: VitrailButton {
                            required property int modelData

                            objectName: "duration-" + modelData

                            Layout.fillWidth: true
                            variant: root.defaultMinutes === modelData ? "tonal" : "plain"
                            tone: "secondary"
                            size: "sm"
                            text: Dnd.durationLabel(modelData, root.t)
                            onClicked: root.durationRequested(modelData)
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: appsCol.implicitHeight + 2 * VitrailTokens.popup.cardPadY
            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
            color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

            ColumnLayout {
                id: appsCol

                anchors.fill: parent
                anchors.leftMargin: VitrailTokens.gap("md")
                anchors.rightMargin: VitrailTokens.gap("md")
                anchors.topMargin: VitrailTokens.popup.cardPadY
                anchors.bottomMargin: VitrailTokens.popup.cardPadY
                spacing: VitrailTokens.popup.cardGap

                VitrailText {
                    Layout.fillWidth: true
                    variant: "body"
                    font.weight: Font.DemiBold
                    text: root.t("bar.dnd.apps")
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "label"
                    opacity: 0.72
                    wrapMode: Text.WordWrap
                    text: root.t("bar.dnd.apps.help")
                }

                Repeater {
                    model: root.allowed

                    delegate: VitrailSettingRow {
                        id: allowedApp

                        required property string modelData

                        objectName: "dndApp"

                        Layout.fillWidth: true
                        icon: "notifications_active"
                        label: allowedApp.modelData
                        foreground: VitrailTokens.color("foreground")
                        muted: VitrailTokens.color("muted")

                        VitrailButton {
                            objectName: "dndAppRemove"

                            variant: "text"
                            tone: "error"
                            icon: "delete"
                            onClicked: root.appsEdited(Dnd.withoutApp(root.apps, allowedApp.modelData))
                        }
                    }
                }

                VitrailText {
                    objectName: "dndAppsEmpty"

                    Layout.fillWidth: true
                    visible: root.allowed.length === 0
                    variant: "label"
                    opacity: 0.72
                    text: root.t("bar.dnd.apps.empty")
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailField {
                        id: appField

                        objectName: "dndAppField"

                        Layout.fillWidth: true
                        label: root.t("bar.dnd.app.add")
                        onAccepted: root.addApp()
                    }

                    VitrailButton {
                        objectName: "dndAppAdd"

                        Layout.alignment: Qt.AlignBottom
                        variant: "tonal"
                        tone: "secondary"
                        icon: "add"
                        text: root.t("action.add")
                        enabled: appField.text.trim() !== ""
                        onClicked: root.addApp()
                    }
                }

                VitrailSettingRow {
                    Layout.fillWidth: true
                    icon: "priority_high"
                    label: root.t("bar.dnd.bypass")
                    description: root.t("bar.dnd.bypass.help")
                    foreground: VitrailTokens.color("foreground")
                    muted: VitrailTokens.color("muted")

                    VitrailSwitch {
                        objectName: "dndBypass"

                        checked: root.bypass
                        foreground: VitrailTokens.color("foreground")
                        accent: VitrailTokens.color("primary")
                        onToggled: function (value) { root.bypassToggled(value) }
                    }
                }
            }
        }
    }

    function addApp() {
        var name = appField.text.trim()
        if (name === "")
            return
        root.appsEdited(Dnd.withApp(root.apps, name))
        appField.text = ""
    }
}
