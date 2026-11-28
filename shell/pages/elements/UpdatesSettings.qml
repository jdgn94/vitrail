import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/updates/updates.js" as Updates

// updates element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: updatesSection

    elementId: "updates"

    Layout.fillWidth: true

    VitrailSelect {
        objectName: "updatesInterval"

        Layout.fillWidth: true
        label: updatesSection.t("bar.updates.interval")
        options: {
            var minutes = [15, 30, 60, 120, 360, 720]
            var now = Updates.intervalMinutes(prefs.updatesInterval)
            if (minutes.indexOf(now) < 0)
                minutes.push(now)
            minutes.sort(function (a, b) { return a - b })
            return minutes.map(function (value) {
                return { key: String(value),
                         label: updatesSection.t("bar.updates.intervalOption").replace("%1", value) }
            })
        }
        current: String(Updates.intervalMinutes(prefs.updatesInterval))
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.updatesInterval = Number(key) }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        label: updatesSection.t("bar.updates.source.official")
        description: updatesSection.t("bar.updates.source.official.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "updatesOfficial"
            checked: Updates.enabledSources(prefs.updatesSources).indexOf("official") >= 0
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) {
                prefs.updatesSources = Updates.withSource(prefs.updatesSources, "official", value)
            }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        label: updatesSection.t("bar.updates.source.aur")
        description: updatesSection.t("bar.updates.source.aur.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "updatesAur"
            checked: Updates.enabledSources(prefs.updatesSources).indexOf("aur") >= 0
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) {
                prefs.updatesSources = Updates.withSource(prefs.updatesSources, "aur", value)
            }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        label: updatesSection.t("bar.updates.source.flatpak")
        description: updatesSection.t("bar.updates.source.flatpak.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "updatesFlatpak"
            checked: Updates.enabledSources(prefs.updatesSources).indexOf("flatpak") >= 0
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) {
                prefs.updatesSources = Updates.withSource(prefs.updatesSources, "flatpak", value)
            }
        }
    }

    VitrailSelect {
        objectName: "updatesAurHelper"

        Layout.fillWidth: true
        label: updatesSection.t("bar.updates.helper")
        options: [
            { key: "auto", label: updatesSection.t("bar.updates.helper.auto") },
            { key: "paru", label: "paru" },
            { key: "yay", label: "yay" }
        ]
        current: prefs.updatesAurHelper || "auto"
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.updatesAurHelper = key }
    }
}
