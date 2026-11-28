import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/health/health.js" as Health

// health element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: healthSection

    elementId: "health"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "healthDiskThreshold"

        Layout.fillWidth: true
        label: healthSection.t("bar.health.threshold")
        suffix: "%"
        from: VitrailTokens.ranges.healthDisk.min
        to: VitrailTokens.ranges.healthDisk.max
        stepSize: VitrailTokens.ranges.healthDisk.step
        value: Health.threshold(prefs.healthDiskThreshold)
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.healthDiskThreshold = value
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: healthSection.t("bar.health.threshold.help")
    }

    Repeater {
        model: Health.CHECKS

        delegate: VitrailSettingRow {
            id: checkRow

            required property string modelData

            Layout.fillWidth: true
            label: healthSection.t("bar.health.check." + checkRow.modelData)
            description: healthSection.t("bar.health.check." + checkRow.modelData + ".help")
            foreground: palette.foreground
            muted: palette.muted

            VitrailSwitch {
                objectName: "healthCheck-" + checkRow.modelData
                checked: Health.enabledChecks(prefs.healthChecks).indexOf(checkRow.modelData) >= 0
                foreground: palette.foreground
                accent: palette.primary
                onToggled: function (value) {
                    prefs.healthChecks = Health.withCheck(prefs.healthChecks,
                                                               checkRow.modelData, value)
                }
            }
        }
    }
}
