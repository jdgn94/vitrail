import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/privacy/privacy.js" as Privacy

// privacy element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: privacySection

    elementId: "privacy"

    Layout.fillWidth: true

    Repeater {
        model: Privacy.KINDS

        delegate: VitrailSettingRow {
            id: watchRow

            required property string modelData

            Layout.fillWidth: true
            label: privacySection.t("bar.privacy.watch." + watchRow.modelData)
            description: privacySection.t("bar.privacy.watch." + watchRow.modelData + ".help")
            foreground: palette.foreground
            muted: palette.muted

            VitrailSwitch {
                objectName: "privacyWatch-" + watchRow.modelData
                checked: Privacy.watching(prefs.privacyWatch, watchRow.modelData)
                foreground: palette.foreground
                accent: palette.primary
                onToggled: function (value) {
                    prefs.privacyWatch = Privacy.withWatch(prefs.privacyWatch,
                                                                watchRow.modelData, value)
                }
            }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        label: privacySection.t("bar.privacy.dotColor")
        description: privacySection.t("bar.privacy.dotColor.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSelect {
            objectName: "privacyDotColor"

            Layout.preferredWidth: VitrailTokens.size("display") * 5
            current: Privacy.dotToken(prefs.privacyDotColor)
            foreground: palette.foreground
            accent: palette.primary
            options: Privacy.DOT_COLORS.map(function (key) {
                return { key: key, label: privacySection.t("bar.privacy.dotColor." + key) }
            })
            onSelected: function (key) { prefs.privacyDotColor = Privacy.dotToken(key) }
        }
    }
}
