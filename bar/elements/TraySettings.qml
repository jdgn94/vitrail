import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// tray element: its own settings block, opened from the gear button in the
// bar elements panel (StudioBarDrawer / ElementDialog / BarLayoutTab).
BarElementSection {
    id: traySection

    elementId: "tray"
    showMode: false

    readonly property string trayStyle: (prefs && prefs.trayStyle) ? String(prefs.trayStyle) : "inline"
    readonly property string trayExpandSide: (prefs && prefs.trayExpandSide === "end") ? "end" : "start"
    readonly property string barEdge: (prefs && prefs.barEdge) ? String(prefs.barEdge) : "left"
    readonly property bool isVertical: traySection.barEdge === "left" || traySection.barEdge === "right"

    Layout.fillWidth: true

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "widgets"
        label: traySection.t("bar.trayStyle")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "traySettingsStyleSeg"

            options: [
                { key: "inline", label: traySection.t("bar.trayStyle.inline") },
                { key: "popup", label: traySection.t("bar.trayStyle.popup") }
            ]
            current: traySection.trayStyle
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.trayStyle = key }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        visible: traySection.trayStyle === "inline"
        icon: traySection.isVertical ? "swap_vert" : "swap_horiz"
        label: traySection.t("bar.trayExpandSide")
        foreground: colors.foreground
        muted: colors.muted

        VitrailSegmented {
            objectName: "traySettingsExpandSideSeg"

            options: traySection.isVertical
                     ? [
                         { key: "start", icon: "arrow_upward", label: traySection.t("bar.trayExpandSide.up") },
                         { key: "end", icon: "arrow_downward", label: traySection.t("bar.trayExpandSide.down") }
                     ]
                     : [
                         { key: "start", icon: "chevron_left", label: traySection.t("bar.trayExpandSide.left") },
                         { key: "end", icon: "chevron_right", label: traySection.t("bar.trayExpandSide.right") }
                     ]
            current: traySection.trayExpandSide
            foreground: colors.foreground
            accent: colors.primary
            onSelected: function (key) { prefs.trayExpandSide = key }
        }
    }
}
