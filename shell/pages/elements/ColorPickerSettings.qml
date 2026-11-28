import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"

// colorpicker element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: colorpickerSection

    elementId: "colorpicker"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "colorpickerRecent"

        Layout.fillWidth: true
        label: colorpickerSection.t("bar.colorpicker.recentOption")
        from: VitrailTokens.ranges.colorpickerRecent.min
        to: VitrailTokens.ranges.colorpickerRecent.max
        stepSize: VitrailTokens.ranges.colorpickerRecent.step
        value: prefs.colorpickerRecent
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.colorpickerRecent = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: colorpickerSection.t("bar.colorpicker.recentOption.help")
    }
}
