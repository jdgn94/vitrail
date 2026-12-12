import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../downloads/downloads.js" as Downloads

// downloads element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: downloadsSection

    elementId: "downloads"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "downloadsRecent"

        Layout.fillWidth: true
        label: downloadsSection.t("bar.downloads.recentOption")
        from: VitrailTokens.ranges.downloadsRecent.min
        to: VitrailTokens.ranges.downloadsRecent.max
        stepSize: VitrailTokens.ranges.downloadsRecent.step
        value: prefs.downloadsRecent
        foreground: colors.foreground
        accent: colors.primary
        onMoved: prefs.downloadsRecent = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: downloadsSection.t("bar.downloads.recentOption.help")
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "upload"
        label: downloadsSection.t("bar.downloads.seedingOption")
        description: downloadsSection.t("bar.downloads.seedingOption.help")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSwitch {
            objectName: "downloadsShowSeeding"
            checked: prefs.downloadsShowSeeding
            foreground: colors.foreground
            accent: colors.primary
            onToggled: function (value) { prefs.downloadsShowSeeding = value }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: downloadsSection.t("bar.downloads.dirs")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: downloadsSection.t("bar.downloads.dirs.help")
    }

    Repeater {
        model: Downloads.dirsOf(prefs.downloadsDirs)

        delegate: VitrailSettingRow {
            id: dirRow

            required property string modelData

            objectName: "downloadsDirEntry"

            Layout.fillWidth: true
            icon: "folder"
            label: dirRow.modelData
            foreground: colors.foreground
            muted: colors.muted

            VitrailButton {
                objectName: "downloadsDirRemove"

                variant: "text"
                tone: "error"
                icon: "delete"
                onClicked: prefs.downloadsDirs =
                    Downloads.withDir(prefs.downloadsDirs, dirRow.modelData, false)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: Downloads.dirsOf(prefs.downloadsDirs).length === 0
        variant: "label"
        text: downloadsSection.t("bar.downloads.dirs.empty")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: dirField

            Layout.fillWidth: true
            label: downloadsSection.t("bar.downloads.dirs.add")
        }

        VitrailButton {
            objectName: "downloadsDirAdd"

            Layout.alignment: Qt.AlignBottom
            variant: "tonal"
            icon: "add"
            text: downloadsSection.t("action.add")
            enabled: Downloads.normalizeDir(dirField.text) !== ""
            onClicked: {
                prefs.downloadsDirs =
                    Downloads.withDir(prefs.downloadsDirs, dirField.text, true)
                dirField.text = ""
            }
        }
    }
}
