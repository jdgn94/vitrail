import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"

// clipboardbar element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: clipboardbarSection

    elementId: "clipboardbar"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "clipboardbarRecent"

        Layout.fillWidth: true
        label: clipboardbarSection.t("bar.clipboardbar.recentOption")
        from: VitrailTokens.ranges.clipboardbarRecent.min
        to: VitrailTokens.ranges.clipboardbarRecent.max
        stepSize: VitrailTokens.ranges.clipboardbarRecent.step
        value: prefs.clipboardbarRecent
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.clipboardbarRecent = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: clipboardbarSection.t("bar.clipboardbar.recentOption.help")
    }
}
