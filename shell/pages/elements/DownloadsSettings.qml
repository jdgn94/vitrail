import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"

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
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.downloadsRecent = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: downloadsSection.t("bar.downloads.recentOption.help")
    }
}
