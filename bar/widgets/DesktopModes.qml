pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../kit/modes.js" as ModesJS
import "../modes/modes_ui.js" as ModesUI

// Desktop System Modes widget: displays active mode state and lets the user
// toggle a manual mode or return to automatic switching across three M3E
// styles (grid, pills, compact).
Item {
    id: root

    property var modes: []
    property var activeMode: null
    property string activeId: ""
    property string reason: "none"
    property string manualId: ""
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property int columns: -1
    property bool showReason: true
    property bool showCaptions: true
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal modeToggled(string id)
    signal clearManualRequested()

    readonly property bool usingSample: root.previewSample && (!root.modes || root.modes.length === 0)
    readonly property var effectiveModes: root.usingSample ? ModesJS.DEFAULTS : (root.modes || [])
    readonly property var effectiveActiveMode: root.usingSample ? ModesJS.DEFAULTS[1] : root.activeMode
    readonly property string effectiveActiveId: root.usingSample ? "work" : root.activeId
    readonly property string effectiveReason: root.usingSample ? "manual" : root.reason
    readonly property string effectiveManualId: root.usingSample ? "work" : root.manualId
    readonly property string effectiveStyle: (root.variant === "pills" || root.variant === "compact")
                                           ? root.variant : "grid"
    readonly property int effectiveColumns: (root.columns === 2 || root.columns === 3) ? root.columns : 2
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm") : VitrailTokens.gap("md")

    implicitWidth: root.effectiveStyle === "grid" ? gridBox.implicitWidth
                 : (root.effectiveStyle === "pills" ? pillsBox.implicitWidth : compactBox.implicitWidth)
    implicitHeight: root.effectiveStyle === "grid" ? gridBox.implicitHeight
                  : (root.effectiveStyle === "pills" ? pillsBox.implicitHeight : compactBox.implicitHeight)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    // --- Grid style ----------------------------------------------------------
    Item {
        id: gridBox

        anchors.fill: parent
        visible: root.effectiveStyle === "grid"
        implicitWidth: 320
        implicitHeight: gridCol.implicitHeight + 2 * root.pad

        Rectangle {
            anchors.fill: parent
            radius: VitrailTokens.radius
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        ColumnLayout {
            id: gridCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.pad
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 12
                    color: root.effectiveActiveMode
                           ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.20)
                           : VitrailTokens.solid("foreground", 0.08)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 15
                        container: false
                        icon: ModesUI.iconOf(root.effectiveActiveMode)
                        color: root.effectiveActiveMode
                               ? VitrailTokens.color("primary", "#a8c7fa")
                               : VitrailTokens.color("muted", "#9aa0a6")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.t("bar.widget.modes")
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        visible: root.showReason
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: root.effectiveActiveMode
                               ? VitrailTokens.color("primary", "#a8c7fa")
                               : VitrailTokens.color("muted", "#9aa0a6")
                        elide: Text.ElideRight
                        text: root.effectiveActiveMode
                              ? ModesUI.reasonLabel(root.effectiveReason, root.t)
                              : root.t("bar.modes.auto")
                    }
                }

                Rectangle {
                    id: gridClearBtn

                    objectName: root.effectiveStyle === "grid" ? "desktopModesClearManual" : ""
                    visible: root.effectiveManualId !== ""
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 13
                    color: VitrailTokens.solid("primary", gridClearHover.hovered ? 0.26 : 0.16)
                    border.width: 1
                    border.color: VitrailTokens.solid("primary", 0.36)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 14
                        container: false
                        icon: "auto_awesome"
                        color: VitrailTokens.color("primary", "#a8c7fa")
                    }

                    HoverHandler {
                        id: gridClearHover
                        enabled: root.interactive
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.interactive) root.clearManualRequested()
                    }
                }
            }

            VitrailText {
                Layout.fillWidth: true
                visible: root.effectiveModes.length === 0
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: VitrailTokens.color("muted", "#9aa0a6")
                wrapMode: Text.WordWrap
                text: root.t("bar.modes.empty")
            }

            GridLayout {
                Layout.fillWidth: true
                visible: root.effectiveModes.length > 0
                columns: root.effectiveColumns
                columnSpacing: VitrailTokens.gap("xs")
                rowSpacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.effectiveStyle === "grid" ? root.effectiveModes : []

                    delegate: Rectangle {
                        id: gridTile

                        required property var modelData

                        readonly property bool active: gridTile.modelData.id === root.effectiveActiveId
                        readonly property real padY: root.size === "sm" ? VitrailTokens.gap("xs")
                                                   : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm"))

                        objectName: "desktopModeItem-" + gridTile.modelData.id
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        implicitHeight: Math.max(42, gridTileRow.implicitHeight + 2 * gridTile.padY)
                        radius: Math.round(VitrailTokens.radius * 0.8)
                        color: gridTile.active
                               ? VitrailTokens.solid("primary", gridTileHover.hovered ? 0.28 : 0.22)
                               : VitrailTokens.solid("foreground", gridTileHover.hovered ? 0.11 : 0.06)
                        border.width: 1
                        border.color: gridTile.active
                                      ? VitrailTokens.solid("primary", 0.44)
                                      : VitrailTokens.solid("foreground", 0.10)

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                        RowLayout {
                            id: gridTileRow

                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: VitrailTokens.gap("sm")
                            anchors.rightMargin: VitrailTokens.gap("sm")
                            spacing: VitrailTokens.gap("xs")

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 26
                                implicitHeight: 26
                                radius: 13
                                color: gridTile.active
                                       ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.22)
                                       : VitrailTokens.solid("foreground", 0.08)

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    pixelSize: 15
                                    container: false
                                    icon: ModesUI.iconOf(gridTile.modelData)
                                    color: gridTile.active
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight
                                              : (gridTile.active ? "bold" : "medium")
                                    italic: root.italic
                                    color: gridTile.active
                                           ? VitrailTokens.color("foreground", "#e2e2e9")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                    elide: Text.ElideRight
                                    text: ModesUI.labelOf(gridTile.modelData, root.t)
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: root.showCaptions
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    font.pixelSize: Math.max(10, VitrailTokens.size("label") - 1)
                                    opacity: gridTile.active ? 0.92 : 0.68
                                    color: gridTile.active
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                    elide: Text.ElideRight
                                    text: ModesUI.modeCaption(gridTile.modelData, root.t)
                                }
                            }
                        }

                        HoverHandler {
                            id: gridTileHover
                            enabled: root.interactive
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.interactive
                            cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: if (root.interactive) root.modeToggled(gridTile.modelData.id)
                        }
                    }
                }
            }
        }
    }

    // --- Pills style ---------------------------------------------------------
    Item {
        id: pillsBox

        anchors.fill: parent
        visible: root.effectiveStyle === "pills"
        implicitWidth: 320
        implicitHeight: pillsCol.implicitHeight + 2 * root.pad

        Rectangle {
            anchors.fill: parent
            radius: VitrailTokens.radius
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        ColumnLayout {
            id: pillsCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.pad
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                visible: root.showReason || root.effectiveManualId !== ""
                spacing: VitrailTokens.gap("xs")

                VitrailIcon {
                    pixelSize: 15
                    container: false
                    icon: ModesUI.iconOf(root.effectiveActiveMode)
                    color: root.effectiveActiveMode
                           ? VitrailTokens.color("primary", "#a8c7fa")
                           : VitrailTokens.color("muted", "#9aa0a6")
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.showReason
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                    italic: root.italic
                    color: root.effectiveActiveMode
                           ? VitrailTokens.color("primary", "#a8c7fa")
                           : VitrailTokens.color("muted", "#9aa0a6")
                    elide: Text.ElideRight
                    text: root.effectiveActiveMode
                          ? ModesUI.reasonLabel(root.effectiveReason, root.t)
                          : root.t("bar.modes.auto")
                }

                Item {
                    Layout.fillWidth: true
                    visible: !root.showReason
                }

                Rectangle {
                    objectName: root.effectiveStyle === "pills" ? "desktopModesClearManual" : ""
                    visible: root.effectiveManualId !== ""
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 12
                    color: VitrailTokens.solid("primary", pillsClearHover.hovered ? 0.26 : 0.16)
                    border.width: 1
                    border.color: VitrailTokens.solid("primary", 0.36)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 13
                        container: false
                        icon: "auto_awesome"
                        color: VitrailTokens.color("primary", "#a8c7fa")
                    }

                    HoverHandler {
                        id: pillsClearHover
                        enabled: root.interactive
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.interactive) root.clearManualRequested()
                    }
                }
            }

            VitrailText {
                Layout.fillWidth: true
                visible: root.effectiveModes.length === 0
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: VitrailTokens.color("muted", "#9aa0a6")
                wrapMode: Text.WordWrap
                text: root.t("bar.modes.empty")
            }

            Flow {
                Layout.fillWidth: true
                visible: root.effectiveModes.length > 0
                spacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.effectiveStyle === "pills" ? root.effectiveModes : []

                    delegate: Rectangle {
                        id: pillBtn

                        required property var modelData

                        readonly property bool active: pillBtn.modelData.id === root.effectiveActiveId
                        readonly property real padX: root.size === "sm" ? VitrailTokens.gap("sm") : VitrailTokens.gap("md")
                        readonly property real pillH: root.size === "sm" ? 28 : (root.size === "lg" ? 36 : 32)

                        objectName: "desktopModeItem-" + pillBtn.modelData.id
                        implicitWidth: pillBtnRow.implicitWidth + 2 * pillBtn.padX
                        implicitHeight: Math.max(pillBtn.pillH, pillBtnRow.implicitHeight + VitrailTokens.gap("xs"))
                        radius: height / 2
                        color: pillBtn.active
                               ? VitrailTokens.color("primary", "#a8c7fa")
                               : VitrailTokens.solid("foreground", pillBtnHover.hovered ? 0.12 : 0.07)
                        border.width: 1
                        border.color: pillBtn.active
                                      ? VitrailTokens.color("primary", "#a8c7fa")
                                      : VitrailTokens.solid("foreground", 0.12)

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                        RowLayout {
                            id: pillBtnRow

                            anchors.centerIn: parent
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                pixelSize: 15
                                container: false
                                icon: ModesUI.iconOf(pillBtn.modelData)
                                color: pillBtn.active
                                       ? VitrailTokens.color("accentForeground", "#002f65")
                                       : VitrailTokens.color("muted", "#9aa0a6")
                            }

                            VitrailText {
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight
                                          : (pillBtn.active ? "bold" : "medium")
                                italic: root.italic
                                color: pillBtn.active
                                       ? VitrailTokens.color("accentForeground", "#002f65")
                                       : VitrailTokens.color("foreground", "#e2e2e9")
                                text: ModesUI.labelOf(pillBtn.modelData, root.t)
                            }
                        }

                        HoverHandler {
                            id: pillBtnHover
                            enabled: root.interactive
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.interactive
                            cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: if (root.interactive) root.modeToggled(pillBtn.modelData.id)
                        }
                    }
                }
            }
        }
    }

    // --- Compact capsule style -----------------------------------------------
    Item {
        id: compactBox

        readonly property real padX: root.size === "sm" ? VitrailTokens.gap("xs") : VitrailTokens.gap("sm")
        readonly property real padY: VitrailTokens.gap("xs")

        anchors.centerIn: parent
        width: implicitWidth
        height: implicitHeight
        visible: root.effectiveStyle === "compact"
        implicitWidth: compactRow.implicitWidth + 2 * compactBox.padX
        implicitHeight: compactRow.implicitHeight + 2 * compactBox.padY

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        RowLayout {
            id: compactRow

            anchors.centerIn: parent
            spacing: VitrailTokens.gap("xs")

            VitrailText {
                visible: root.effectiveModes.length === 0
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: VitrailTokens.color("muted", "#9aa0a6")
                text: root.t("bar.modes.auto")
            }

            Repeater {
                model: root.effectiveStyle === "compact" ? root.effectiveModes : []

                delegate: Rectangle {
                    id: compactChip

                    required property var modelData

                    readonly property bool active: compactChip.modelData.id === root.effectiveActiveId
                    readonly property real chipH: root.size === "sm" ? 26 : (root.size === "lg" ? 34 : 30)

                    objectName: "desktopModeItem-" + compactChip.modelData.id
                    implicitWidth: compactChipRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    implicitHeight: compactChip.chipH
                    radius: height / 2
                    color: compactChip.active
                           ? VitrailTokens.color("primary", "#a8c7fa")
                           : VitrailTokens.solid("foreground", compactChipHover.hovered ? 0.12 : 0.05)
                    border.width: 1
                    border.color: compactChip.active
                                  ? VitrailTokens.color("primary", "#a8c7fa")
                                  : VitrailTokens.solid("foreground", 0.08)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    RowLayout {
                        id: compactChipRow

                        anchors.centerIn: parent
                        spacing: 4

                        VitrailIcon {
                            pixelSize: 14
                            container: false
                            icon: ModesUI.iconOf(compactChip.modelData)
                            color: compactChip.active
                                   ? VitrailTokens.color("accentForeground", "#002f65")
                                   : VitrailTokens.color("muted", "#9aa0a6")
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight
                                      : (compactChip.active ? "bold" : "medium")
                            italic: root.italic
                            font.pixelSize: Math.max(10, VitrailTokens.size("label") - 1)
                            color: compactChip.active
                                   ? VitrailTokens.color("accentForeground", "#002f65")
                                   : VitrailTokens.color("foreground", "#e2e2e9")
                            text: ModesUI.labelOf(compactChip.modelData, root.t)
                        }
                    }

                    HoverHandler {
                        id: compactChipHover
                        enabled: root.interactive
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.interactive) root.modeToggled(compactChip.modelData.id)
                    }
                }
            }

            Rectangle {
                objectName: root.effectiveStyle === "compact" ? "desktopModesClearManual" : ""
                visible: root.effectiveManualId !== ""
                implicitWidth: root.size === "sm" ? 24 : (root.size === "lg" ? 32 : 28)
                implicitHeight: implicitWidth
                radius: height / 2
                color: VitrailTokens.solid("primary", compactClearHover.hovered ? 0.26 : 0.16)
                border.width: 1
                border.color: VitrailTokens.solid("primary", 0.36)

                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                VitrailIcon {
                    anchors.centerIn: parent
                    pixelSize: 13
                    container: false
                    icon: "auto_awesome"
                    color: VitrailTokens.color("primary", "#a8c7fa")
                }

                HoverHandler {
                    id: compactClearHover
                    enabled: root.interactive
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.interactive
                    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.interactive) root.clearManualRequested()
                }
            }
        }
    }
}
