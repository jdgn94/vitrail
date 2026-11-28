import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/dnd/dnd.js" as Dnd

// dnd element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: dndSection

    elementId: "dnd"

    Layout.fillWidth: true

    VitrailSelect {
        objectName: "dndDefaultMinutes"

        Layout.fillWidth: true
        label: dndSection.t("bar.dnd.default")
        options: [
            { key: "30", label: dndSection.t("bar.dnd.30m") },
            { key: "60", label: dndSection.t("bar.dnd.1h") },
            { key: "0", label: dndSection.t("bar.dnd.tomorrow") }
        ]
        current: String(Dnd.minutesOf(prefs.dndDefaultMinutes))
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.dndDefaultMinutes = Number(key) }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: dndSection.t("bar.dnd.default.help")
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "notifications_active"
        label: dndSection.t("bar.dnd.settings.apps")
        description: dndSection.t("bar.dnd.settings.apps.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailButton {
            objectName: "dndAppsSettings"

            variant: "tonal"
            tone: "secondary"
            size: "sm"
            icon: "notifications"
            text: dndSection.t("bar.dnd.settings.open")
            onClicked: root.openCategory("bar", "notifications")
        }
    }
}
