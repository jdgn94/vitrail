import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/caffeine/caffeine.js" as Caffeine

// caffeine element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: caffeineSection

    elementId: "caffeine"

    Layout.fillWidth: true

    VitrailSelect {
        objectName: "caffeineMinutes"

        Layout.fillWidth: true
        label: caffeineSection.t("bar.caffeine.default")
        options: [
            { key: "15", label: caffeineSection.t("bar.caffeine.15m") },
            { key: "30", label: caffeineSection.t("bar.caffeine.30m") },
            { key: "60", label: caffeineSection.t("bar.caffeine.1h") },
            { key: "0", label: caffeineSection.t("bar.caffeine.untilOff") }
        ]
        current: String(Caffeine.minutesOf(prefs.caffeineMinutes))
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.caffeineMinutes = Number(key) }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: caffeineSection.t("bar.caffeine.default.help")
    }
}
