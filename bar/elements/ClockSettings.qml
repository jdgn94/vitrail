import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../desktop"
import "../dashboard/dashboard.js" as Dash

// clock element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: clockSection

    elementId: "clock"

    Layout.fillWidth: true

    readonly property int shownCount: Dash.shownCount(prefs.dashboardWidgets)
    // The rows to draw: the shown widgets, a divider, then the hidden ones. A
    // widget that is on always stays above the line, as the dashboard shows it.
    readonly property var rows: {
        var list = Dash.widgetRows(prefs.dashboardWidgets)
        if (clockSection.shownCount > 0 && clockSection.shownCount < list.length)
            list.splice(clockSection.shownCount, 0, { divider: true })
        return list
    }

    // A shown row being dragged: its key and the gap it would land in. The
    // preference is written once, on release (a write per move would rebuild
    // the rows under the pointer and end the drag).
    property string dragKey: ""
    property int dragGap: -1
    readonly property bool dragging: clockSection.dragKey !== ""

    function targetGap(sceneY) {
        for (var i = 0; i < clockSection.shownCount; i++) {
            var row = widgetRows.itemAt(i)
            if (!row)
                continue
            var top = row.mapToItem(null, 0, 0).y
            if (sceneY < top + row.height / 2)
                return i
        }
        return clockSection.shownCount
    }

    function startDrag(key, index) {
        clockSection.dragKey = key
        clockSection.dragGap = index
    }

    function moveDrag(sceneY) {
        if (clockSection.dragging)
            clockSection.dragGap = clockSection.targetGap(sceneY)
    }

    function finishDrag() {
        if (!clockSection.dragging)
            return
        var key = clockSection.dragKey
        var gap = clockSection.dragGap
        clockSection.dragKey = ""
        clockSection.dragGap = -1
        if (key !== "" && gap >= 0)
            prefs.dashboardWidgets = Dash.moveTo(prefs.dashboardWidgets, key, gap)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: clockSection.t("bar.clock.widgets.help")
    }

    Repeater {
        id: widgetRows

        model: clockSection.rows

        delegate: ColumnLayout {
            id: widgetRow

            required property var modelData
            required property int index

            readonly property bool divider: widgetRow.modelData.divider === true
            readonly property var spec: widgetRow.divider
                                               ? ({ icon: "", labelKey: "" })
                                               : Dash.meta(widgetRow.modelData.key)

            objectName: widgetRow.divider
                        ? "dashboardWidgetDivider"
                        : "dashboardWidgetRow-" + widgetRow.modelData.key
            Layout.fillWidth: true
            spacing: 0

            // The line between the two categories: the widgets that are on,
            // above, and the ones that are off, below.
            Rectangle {
                visible: widgetRow.divider
                Layout.fillWidth: true
                Layout.topMargin: VitrailTokens.gap("sm")
                Layout.bottomMargin: VitrailTokens.gap("sm")
                implicitHeight: 1
                color: VitrailTokens.solid("foreground", 0.16)
            }

            Item {
                id: rowBox

                visible: !widgetRow.divider
                Layout.fillWidth: true
                implicitHeight: rowRow.implicitHeight

                RowLayout {
                    id: rowRow

                    width: rowBox.width
                    spacing: VitrailTokens.gap("xs")

                    // Only a shown widget has an order to drag: the hidden ones
                    // are appended in the registry's order until they come on.
                    // The grip comes first, beside the glyph and the name, as in
                    // every other row; the space stays on the hidden rows so
                    // their names line up.
                    BarDragHandle {
                        objectName: "dashboardWidgetDrag-" + widgetRow.modelData.key
                        Layout.alignment: Qt.AlignVCenter
                        opacity: widgetRow.modelData.shown === true ? 1 : 0
                        enabled: widgetRow.modelData.shown === true
                        onStarted: clockSection.startDrag(widgetRow.modelData.key, widgetRow.index)
                        onMoved: function (sceneX, sceneY) { clockSection.moveDrag(sceneY) }
                        onFinished: clockSection.finishDrag()
                    }

                    VitrailIcon {
                        icon: widgetRow.spec.icon
                        size: "sm"
                    }

                    VitrailText {
                        objectName: "dashboardWidgetLabel-" + widgetRow.modelData.key
                        Layout.fillWidth: true
                        variant: "body"
                        elide: Text.ElideRight
                        text: clockSection.t(widgetRow.spec.labelKey)
                    }

                    VitrailSwitch {
                        objectName: "dashboardWidgetToggle-" + widgetRow.modelData.key
                        checked: widgetRow.modelData.shown === true
                        // Hiding the last one would leave no popup: the empty
                        // preference means the dashboard's own five again.
                        enabled: widgetRow.modelData.shown !== true
                                 || clockSection.shownCount > 1
                        foreground: colors.foreground
                        accent: colors.primary
                        onToggled: function (value) {
                            prefs.dashboardWidgets =
                                Dash.withWidget(prefs.dashboardWidgets,
                                                widgetRow.modelData.key, value)
                        }
                    }
                }

                // The gap the drop would fill, drawn over the row: its top for
                // gap i, its bottom for gap i + 1.
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 0
                    height: VitrailTokens.gap("xs")
                    radius: height / 2
                    z: 2
                    visible: clockSection.dragging && widgetRow.modelData.shown === true
                             && clockSection.dragGap === widgetRow.index
                    color: colors.primary
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: parent.height - height
                    height: VitrailTokens.gap("xs")
                    radius: height / 2
                    z: 2
                    visible: clockSection.dragging && widgetRow.modelData.shown === true
                             && clockSection.dragGap === widgetRow.index + 1
                    color: colors.primary
                }
            }
        }
    }
}
