import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/resources/resources.js" as Resources
import "../../../bar/netusage/netusage.js" as NetUsage

// netusage element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: netusageSection

    elementId: "netusage"

    Layout.fillWidth: true

    VitrailSelect {
        objectName: "netusageBar"

        Layout.fillWidth: true
        label: netusageSection.t("bar.netusage.bar")
        options: NetUsage.BAR_MODES.map(function (mode) {
            return { key: mode, label: netusageSection.t("bar.netusage.bar." + mode) }
        })
        current: NetUsage.barMode(prefs.netusageBar)
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.netusageBar = key }
    }

    VitrailSelect {
        objectName: "netusageUnits"

        Layout.fillWidth: true
        label: netusageSection.t("bar.netusage.units")
        options: NetUsage.UNITS.map(function (mode) {
            return { key: mode, label: netusageSection.t("bar.netusage.units." + mode) }
        })
        current: Resources.unitsMode(prefs.netusageUnits)
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.netusageUnits = key }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: netusageSection.t("bar.netusage.units.help")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: netusageSection.t("bar.netusage.interval.help")
    }
}
