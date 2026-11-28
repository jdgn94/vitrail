import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/resources/resources.js" as Resources

// resources element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: resourcesSection

    elementId: "resources"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "resourcesInterval"

        Layout.fillWidth: true
        label: resourcesSection.t("bar.resources.interval")
        suffix: " s"
        from: VitrailTokens.ranges.resourcesInterval.min
        to: VitrailTokens.ranges.resourcesInterval.max
        stepSize: VitrailTokens.ranges.resourcesInterval.step
        value: Resources.interval(prefs.resourcesInterval)
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.resourcesInterval = value
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: resourcesSection.t("bar.resources.interval.help")
    }

    VitrailSelect {
        objectName: "resourcesBar"

        Layout.fillWidth: true
        label: resourcesSection.t("bar.resources.bar")
        options: Resources.BAR_MODES.map(function (mode) {
            return { key: mode, label: resourcesSection.t("bar.resources.bar." + mode) }
        })
        current: Resources.barMode(prefs.resourcesBar)
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.resourcesBar = key }
    }

    VitrailSelect {
        objectName: "resourcesUnits"

        Layout.fillWidth: true
        label: resourcesSection.t("bar.resources.units")
        options: Resources.UNITS.map(function (mode) {
            return { key: mode, label: resourcesSection.t("bar.resources.units." + mode) }
        })
        current: Resources.unitsMode(prefs.resourcesUnits)
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.resourcesUnits = key }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: resourcesSection.t("bar.resources.units.help")
    }
}
