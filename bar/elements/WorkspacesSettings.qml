import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// workspaces element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: section

    elementId: "workspaces"
    showMode: false

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "workspacesMin"

        Layout.fillWidth: true
        label: section.t("bar.workspaces.min")
        from: VitrailTokens.ranges.workspacesMin.min
        to: VitrailTokens.ranges.workspacesMin.max
        stepSize: VitrailTokens.ranges.workspacesMin.step
        value: prefs.workspacesMin === undefined ? VitrailTokens.ranges.workspacesMin.value
                                                  : prefs.workspacesMin
        foreground: colors.foreground
        accent: colors.primary
        onMoved: prefs.workspacesMin = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: section.t("bar.workspaces.min.help")
    }

    VitrailSlider {
        objectName: "workspacesMax"

        Layout.fillWidth: true
        label: section.t("bar.workspaces.max")
        from: VitrailTokens.ranges.workspacesMax.min
        to: VitrailTokens.ranges.workspacesMax.max
        stepSize: VitrailTokens.ranges.workspacesMax.step
        value: prefs.workspacesMax === undefined ? VitrailTokens.ranges.workspacesMax.value
                                                  : prefs.workspacesMax
        foreground: colors.foreground
        accent: colors.primary
        onMoved: prefs.workspacesMax = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: section.t("bar.workspaces.max.help")
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "swap_horiz"
        label: section.t("bar.workspaces.arrows")
        description: section.t("bar.workspaces.arrows.help")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSwitch {
            objectName: "workspacesArrows"
            checked: prefs.workspacesArrows === undefined ? true : prefs.workspacesArrows === true
            foreground: colors.foreground
            accent: colors.primary
            onToggled: function (value) { prefs.workspacesArrows = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "visibility_off"
        label: section.t("bar.workspaces.empty")
        description: section.t("bar.workspaces.empty.help")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "workspacesEmpty"
            options: [
                { key: "number", label: section.t("bar.workspaces.empty.number") },
                { key: "none", label: section.t("bar.workspaces.empty.none") }
            ]
            current: prefs.workspacesEmpty || "number"
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.workspacesEmpty = key }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "apps"
        label: section.t("bar.workspaces.occupied")
        description: section.t("bar.workspaces.occupied.help")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "workspacesOccupied"
            options: [
                { key: "icon", label: section.t("bar.workspaces.occupied.icon") },
                { key: "number", label: section.t("bar.workspaces.occupied.number") },
                { key: "none", label: section.t("bar.workspaces.occupied.none") }
            ]
            current: prefs.workspacesOccupied || "icon"
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.workspacesOccupied = key }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "format_list_numbered"
        label: section.t("bar.workspaces.numerals")
        description: section.t("bar.workspaces.numerals.help")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "workspacesNumerals"
            options: [
                { key: "arabic", label: section.t("bar.workspaces.numerals.arabic") },
                { key: "japanese", label: section.t("bar.workspaces.numerals.japanese") },
                { key: "korean", label: section.t("bar.workspaces.numerals.korean") },
                { key: "roman", label: section.t("bar.workspaces.numerals.roman") }
            ]
            current: prefs.workspacesNumerals || "arabic"
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.workspacesNumerals = key }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "notifications"
        label: section.t("bar.workspaces.notify")
        description: section.t("bar.workspaces.notify.help")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSwitch {
            objectName: "workspacesNotify"
            checked: prefs.workspacesNotify === undefined ? true : prefs.workspacesNotify === true
            foreground: colors.foreground
            accent: colors.primary
            onToggled: function (value) { prefs.workspacesNotify = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "grid_view"
        label: section.t("bar.workspaces.overviewShowEmpty")
        description: section.t("bar.workspaces.overviewShowEmpty.help")
        foreground: section.colors.foreground
        muted: section.colors.muted

        VitrailSwitch {
            objectName: "overviewShowEmpty"
            checked: section.prefs.overviewShowEmpty === undefined ? true : section.prefs.overviewShowEmpty === true
            foreground: section.colors.foreground
            accent: section.colors.primary
            onToggled: function (value) { section.prefs.overviewShowEmpty = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "monitor"
        label: section.t("bar.workspaces.overviewAllMonitors")
        description: section.t("bar.workspaces.overviewAllMonitors.help")
        foreground: section.colors.foreground
        muted: section.colors.muted

        VitrailSwitch {
            objectName: "overviewAllMonitors"
            checked: section.prefs.overviewAllMonitors === undefined ? true : section.prefs.overviewAllMonitors === true
            foreground: section.colors.foreground
            accent: section.colors.primary
            onToggled: function (value) { section.prefs.overviewAllMonitors = value }
        }
    }
}
