import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/dashboard/dashboard.js" as Dash

// clock element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: clockSection

    elementId: "clock"

    Layout.fillWidth: true

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: clockSection.t("bar.clock.widgets.help")
    }

    Repeater {
        model: Dash.widgetRows(prefs.dashboardWidgets)

        delegate: VitrailSettingRow {
            id: widgetRow

            required property var modelData

            objectName: "dashboardWidgetRow-" + widgetRow.modelData.key
            Layout.fillWidth: true
            icon: Dash.widgetIcon(widgetRow.modelData.key)
            label: clockSection.t("bar.clock.widget." + widgetRow.modelData.key)
            foreground: palette.foreground
            muted: palette.muted

            VitrailSwitch {
                objectName: "dashboardWidgetToggle-" + widgetRow.modelData.key
                checked: widgetRow.modelData.shown
                // Hiding the last one would leave no popup: the
                // empty preference means all five again.
                enabled: !widgetRow.modelData.shown
                         || Dash.shownCount(prefs.dashboardWidgets) > 1
                foreground: palette.foreground
                accent: palette.primary
                onToggled: function (value) {
                    prefs.dashboardWidgets =
                        Dash.withWidget(prefs.dashboardWidgets,
                                        widgetRow.modelData.key, value)
                }
            }

            VitrailButton {
                objectName: "dashboardWidgetMoveUp-" + widgetRow.modelData.key
                variant: "text"
                size: "sm"
                text: clockSection.t("bar.clock.moveUp")
                enabled: widgetRow.modelData.canUp
                onClicked: prefs.dashboardWidgets =
                    Dash.moveWidget(prefs.dashboardWidgets,
                                    widgetRow.modelData.key, -1)
            }

            VitrailButton {
                objectName: "dashboardWidgetMoveDown-" + widgetRow.modelData.key
                variant: "text"
                size: "sm"
                text: clockSection.t("bar.clock.moveDown")
                enabled: widgetRow.modelData.canDown
                onClicked: prefs.dashboardWidgets =
                    Dash.moveWidget(prefs.dashboardWidgets,
                                    widgetRow.modelData.key, 1)
            }
        }
    }
}
