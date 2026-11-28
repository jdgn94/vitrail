import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/disks/disks.js" as Disks

// disks element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: disksSection

    elementId: "disks"

    Layout.fillWidth: true

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "download"
        label: disksSection.t("bar.disks.automount")
        description: disksSection.t("bar.disks.automount.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "disksAutomount"
            checked: prefs.disksAutomount === true
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) { prefs.disksAutomount = value }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: disksSection.t("bar.disks.ignore")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: disksSection.t("bar.disks.ignore.help")
    }

    Repeater {
        model: Disks.parseIgnore(prefs.disksIgnore)

        delegate: VitrailSettingRow {
            id: ignored

            required property string modelData

            objectName: "disksIgnoreEntry"

            Layout.fillWidth: true
            icon: "storage"
            label: ignored.modelData
            foreground: palette.foreground
            muted: palette.muted

            VitrailButton {
                objectName: "disksIgnoreRemove"

                variant: "text"
                tone: "error"
                icon: "delete"
                onClicked: prefs.disksIgnore = Disks.withIgnore(prefs.disksIgnore, ignored.modelData, false)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: Disks.parseIgnore(prefs.disksIgnore).length === 0
        variant: "label"
        text: disksSection.t("bar.disks.ignore.empty")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: ignoreField

            Layout.fillWidth: true
            label: disksSection.t("bar.disks.ignore.add")
        }

        VitrailButton {
            objectName: "disksIgnoreAdd"

            Layout.alignment: Qt.AlignBottom
            variant: "tonal"
            icon: "add"
            text: disksSection.t("action.add")
            enabled: ignoreField.text.trim() !== ""
            onClicked: {
                prefs.disksIgnore = Disks.withIgnore(prefs.disksIgnore, ignoreField.text, true)
                ignoreField.text = ""
            }
        }
    }

    // Internal drives mounted when the bar starts: a switch per
    // drive from the bar's drive list, typed entries without it.
    DisksBootList {
        palette: palette
        prefs: prefs
        strings: strings
        cacheDir: cacheDir
    }
}
