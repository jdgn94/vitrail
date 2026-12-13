import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../resources/resources.js" as Resources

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
        foreground: colors.foreground
        accent: colors.primary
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
        foreground: colors.foreground
        accent: colors.primary
        panel: colors.surfaceHigh
        onSelected: function (key) { prefs.resourcesBar = key }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "bar_chart"
        label: resourcesSection.t("bar.resources.barStyle")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "resourcesBarStyle"
            options: [
                { key: "bars", label: resourcesSection.t("bar.resources.barStyle.bars") },
                { key: "arcs", label: resourcesSection.t("bar.resources.barStyle.arcs") }
            ]
            current: Resources.barStyle(prefs.resourcesBarStyle)
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.resourcesBarStyle = key }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "monitoring"
        label: resourcesSection.t("bar.resources.popupStyle")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "resourcesPopupStyle"
            options: [
                { key: "graphs", label: resourcesSection.t("bar.resources.popupStyle.graphs") },
                { key: "arcs", label: resourcesSection.t("bar.resources.popupStyle.arcs") }
            ]
            current: Resources.popupStyle(prefs.resourcesPopupStyle)
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.resourcesPopupStyle = key }
        }
    }

    VitrailSelect {
        objectName: "resourcesUnits"

        Layout.fillWidth: true
        label: resourcesSection.t("bar.resources.units")
        options: Resources.UNITS.map(function (mode) {
            return { key: mode, label: resourcesSection.t("bar.resources.units." + mode) }
        })
        current: Resources.unitsMode(prefs.resourcesUnits)
        foreground: colors.foreground
        accent: colors.primary
        panel: colors.surfaceHigh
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
