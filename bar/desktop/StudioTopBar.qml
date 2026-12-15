pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// Floating M3E top toolbar pill for the Studio Editor: surface selector,
// monitor/sync indicator, surface-contextual tools, and editor utilities.
Item {
    id: root

    property var strings: ({})
    property string surface: "desktop"
    property string tool: ""
    property string monitorName: ""
    property bool synced: true
    property bool multiMonitor: false
    property bool snapEnabled: true
    property bool canUndo: false
    property bool canRedo: false
    property bool busy: false

    signal surfaceSelected(string surface)
    signal toolToggled(string tool)
    signal syncToggled(bool synced)
    signal snapToggled()
    signal undoRequested()
    signal redoRequested()
    signal cancelRequested()
    signal doneRequested()

    readonly property var surfaces: [
        { key: "desktop", icon: "desktop_windows", label: root.t("desktop.edit.surface.desktop") },
        { key: "lockscreen", icon: "lock", label: root.t("desktop.edit.surface.lockscreen") },
        { key: "aod", icon: "bedtime", label: root.t("desktop.edit.tab.aod") },
        { key: "screensaver", icon: "auto_awesome", label: root.t("bar.section.screensaver") }
    ]

    readonly property var toolsForSurface: {
        if (root.surface === "screensaver") {
            return [
                { key: "screensaver", icon: "auto_awesome", label: root.t("bar.section.screensaver") }
            ]
        }
        var widgetsTool = { key: "widgets", icon: "widgets", label: root.t("desktop.edit.palette") }
        var styleTool = { key: "style", icon: "palette", label: root.t("capture.editor.style") }
        if (root.surface === "desktop") {
            return [
                widgetsTool,
                { key: "bar", icon: "toolbar", label: root.t("desktop.edit.tab.bar") },
                { key: "dock", icon: "dock", label: root.t("desktop.edit.tab.dock") },
                { key: "notifications", icon: "notifications", label: root.t("bar.widget.notifications") },
                { key: "osd", icon: "tune", label: root.strings["desktop.edit.tab.osd"] || "OSD" },
                styleTool
            ]
        }
        return [widgetsTool, styleTool]
    }

    implicitWidth: barRow.implicitWidth + 16
    implicitHeight: barRow.implicitHeight + 12

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Rectangle {
        id: pill

        anchors.fill: parent
        radius: height / 2
        color: VitrailTokens.solid(VitrailTokens.color("surfaceHigh", "#282a2f"),
                                   0.94,
                                   VitrailTokens.color("surface", "#111318"))
        border.width: 1
        border.color: VitrailTokens.solid(VitrailTokens.color("foreground", "#e2e2e9"),
                                          0.14,
                                          VitrailTokens.color("surface", "#111318"))

        RowLayout {
            id: barRow

            anchors {
                fill: parent
                leftMargin: 8
                rightMargin: 8
                topMargin: 6
                bottomMargin: 6
            }
            spacing: VitrailTokens.gap("xs")

            // Zone 1: Surface selector pills
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.surfaces

                    delegate: VitrailButton {
                        required property var modelData

                        objectName: "studioSurface-" + modelData.key
                        Layout.alignment: Qt.AlignVCenter
                        size: "sm"
                        variant: root.surface === modelData.key ? "tonal" : "plain"
                        tone: root.surface === modelData.key ? "primary" : "secondary"
                        icon: modelData.icon
                        text: modelData.label
                        enabled: !root.busy
                        onClicked: root.surfaceSelected(modelData.key)
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 18
                Layout.alignment: Qt.AlignVCenter
                color: VitrailTokens.solid(VitrailTokens.color("foreground", "#e2e2e9"),
                                           0.12,
                                           VitrailTokens.color("surface", "#111318"))
            }

            // Zone 2: Monitor indicator + sync toggle
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: VitrailTokens.gap("xs")

                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: VitrailTokens.gap("xs")
                    visible: root.monitorName !== ""

                    VitrailIcon {
                        Layout.alignment: Qt.AlignVCenter
                        icon: "monitor"
                        size: "sm"
                        tone: "muted"
                    }

                    VitrailText {
                        Layout.alignment: Qt.AlignVCenter
                        variant: "label"
                        text: root.monitorName
                    }
                }

                VitrailButton {
                    objectName: "studioSyncBtn"
                    Layout.alignment: Qt.AlignVCenter
                    size: "sm"
                    variant: root.synced ? "tonal" : "plain"
                    tone: root.synced ? "primary" : "secondary"
                    icon: root.synced ? "sync" : "desktop_windows"
                    enabled: !root.busy
                    onClicked: root.syncToggled(!root.synced)
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 18
                Layout.alignment: Qt.AlignVCenter
                color: VitrailTokens.solid(VitrailTokens.color("foreground", "#e2e2e9"),
                                           0.12,
                                           VitrailTokens.color("surface", "#111318"))
            }

            // Zone 3: Surface-contextual tools
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.toolsForSurface

                    delegate: VitrailButton {
                        required property var modelData

                        objectName: "studioTool-" + modelData.key
                        Layout.alignment: Qt.AlignVCenter
                        size: "sm"
                        variant: root.tool === modelData.key ? "tonal" : "plain"
                        tone: root.tool === modelData.key ? "primary" : "secondary"
                        icon: modelData.icon
                        text: modelData.label
                        enabled: !root.busy
                        onClicked: root.toolToggled(modelData.key)
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 18
                Layout.alignment: Qt.AlignVCenter
                color: VitrailTokens.solid(VitrailTokens.color("foreground", "#e2e2e9"),
                                           0.12,
                                           VitrailTokens.color("surface", "#111318"))
            }

            // Zone 4: Snap, Undo, Redo, Cancel, Done
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: VitrailTokens.gap("xs")

                VitrailButton {
                    objectName: "studioSnapBtn"
                    Layout.alignment: Qt.AlignVCenter
                    size: "sm"
                    variant: root.snapEnabled ? "tonal" : "plain"
                    tone: root.snapEnabled ? "primary" : "secondary"
                    icon: "grid_view"
                    enabled: !root.busy
                    onClicked: root.snapToggled()
                }

                VitrailButton {
                    objectName: "studioUndoBtn"
                    Layout.alignment: Qt.AlignVCenter
                    size: "sm"
                    variant: "plain"
                    tone: "secondary"
                    icon: "undo"
                    enabled: root.canUndo && !root.busy
                    onClicked: root.undoRequested()
                }

                VitrailButton {
                    objectName: "studioRedoBtn"
                    Layout.alignment: Qt.AlignVCenter
                    size: "sm"
                    variant: "plain"
                    tone: "secondary"
                    icon: "redo"
                    enabled: root.canRedo && !root.busy
                    onClicked: root.redoRequested()
                }

                VitrailButton {
                    objectName: "studioCancelBtn"
                    Layout.alignment: Qt.AlignVCenter
                    size: "sm"
                    variant: "plain"
                    tone: "secondary"
                    icon: "close"
                    text: root.t("desktop.edit.cancel")
                    enabled: !root.busy
                    onClicked: root.cancelRequested()
                }

                VitrailButton {
                    objectName: "studioDoneBtn"
                    Layout.alignment: Qt.AlignVCenter
                    size: "sm"
                    variant: "flat"
                    tone: "primary"
                    icon: "check"
                    text: root.t("desktop.edit.done")
                    enabled: !root.busy
                    onClicked: root.doneRequested()
                }
            }
        }
    }
}
