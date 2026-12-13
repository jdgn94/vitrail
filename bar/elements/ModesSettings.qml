import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// modes element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: modesSection

    elementId: "modes"

    Layout.fillWidth: true

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "bolt"
        label: modesSection.t("bar.modes.settings.title")
        description: modesSection.t("bar.modes.settings.desc")
        foreground: modesSection.colors.foreground
        muted: modesSection.colors.muted

        VitrailButton {
            objectName: "modesOpenSettings"

            variant: "tonal"
            tone: "secondary"
            size: "sm"
            icon: "tune"
            text: modesSection.t("bar.modes.settings.open")
            onClicked: modesSection.openCategory("modes", "")
        }
    }
}
