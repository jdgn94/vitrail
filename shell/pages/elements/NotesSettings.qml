import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"

// notes element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: notesSection

    elementId: "notes"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "notesPopupMax"

        Layout.fillWidth: true
        label: notesSection.t("bar.notes.popupMax")
        from: VitrailTokens.ranges.notesPopupMax.min
        to: VitrailTokens.ranges.notesPopupMax.max
        stepSize: VitrailTokens.ranges.notesPopupMax.step
        value: prefs.notesPopupMax
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.notesPopupMax = value
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: notesSection.t("bar.notes.popupMax.help")
    }
}
