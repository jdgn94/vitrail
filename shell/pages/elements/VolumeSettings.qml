import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"

// volume element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: volumeSection

    elementId: "volume"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "volumeStep"

        Layout.fillWidth: true
        label: volumeSection.t("bar.volume.step")
        suffix: "%"
        from: VitrailTokens.ranges.volumeStep.min
        to: VitrailTokens.ranges.volumeStep.max
        stepSize: VitrailTokens.ranges.volumeStep.step
        value: prefs.volumeStep
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.volumeStep = value
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "text_fields"
        label: volumeSection.t("bar.volume.percent")
        description: volumeSection.t("bar.volume.percent.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "volumePercent"
            checked: prefs.volumePercent === true
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) { prefs.volumePercent = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "visibility_off"
        label: volumeSection.t("bar.volume.hideSilent")
        description: volumeSection.t("bar.volume.hideSilent.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "volumeHideSilent"
            checked: prefs.volumeHideSilent === true
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) { prefs.volumeHideSilent = value }
        }
    }
}
