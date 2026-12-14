import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../workspaces/workspaces.js" as Workspaces
import "dock.js" as Dock

// The dock app's right-click context menu: app status header, segmented M3E
// action rows and an "Open to" drill-in workspace batch picker.
Item {
    id: root

    property var app: null
    property bool pinned: false
    property bool canLaunch: true
    property string iconSource: ""
    property int activeWorkspace: 1
    property int maxWorkspaces: 10
    property var workspaces: []
    property string numerals: "arabic"
    property var strings: ({})
    // main / workspaces: one card, the sub-page replaces the main view.
    property string page: "main"
    // -1 follows the active workspace's batch; >= 0 steps across batches.
    property int batchIndex: -1

    signal openRequested(var app)
    signal focusRequested(var app)
    signal openToWorkspaceRequested(var app, int workspaceId)
    signal togglePinRequested(var app)
    signal closeRequested(var app)
    signal editDockRequested()
    signal moveWidgetRequested(string id, string position)
    signal removeWidgetRequested(string id)
    signal dismissed()

    implicitWidth: VitrailTokens.desktopEdit.menu
    implicitHeight: card.implicitHeight + 2 * VitrailTokens.desktopEdit.menuPad
    width: implicitWidth
    height: implicitHeight
    focus: true

    readonly property var rowTokens: VitrailTokens.desktopEdit.menuRow
    readonly property real contentWidth: VitrailTokens.desktopEdit.menu - 2 * VitrailTokens.desktopEdit.menuPad
    readonly property color inkColor: VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: VitrailTokens.color("muted", "#9aa0a6")
    readonly property color rowBase: VitrailTokens.color("surfaceHigh", "#282a2f")
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")
    readonly property color accentInk: VitrailTokens.color("accentForeground", "#003258")
    readonly property color errorColor: VitrailTokens.color("error", "#ba1a1a")
    readonly property color hoverBorder: VitrailTokens.solid("foreground", 0.12, root.rowBase)

    readonly property bool isWidget: !!(root.app && root.app.kind === "widget")
    readonly property string widgetPosition: root.isWidget && root.app && root.app.position === "start" ? "start" : "end"
    readonly property bool isOpen: !root.isWidget && !!(root.app && root.app.open)
    readonly property bool appActive: !!(root.app && root.app.active)
    readonly property int appWorkspace: root.app ? (Number(root.app.workspace) || 0) : 0
    readonly property string appName: root.app && root.app.name ? String(root.app.name) : ""
    readonly property string statusSubtitle: {
        if (root.isWidget)
            return root.t("dock.widget.position." + root.widgetPosition)
        if (root.isOpen) {
            if (root.appWorkspace > 0) {
                return root.t("dock.menu.openStatus") + " · " + root.t("dock.menu.workspace")
                       + " " + Workspaces.numberLabel(root.appWorkspace, root.numerals)
            }
            return root.t("dock.menu.openStatus")
        }
        return root.pinned ? root.t("dock.menu.pinned") : ""
    }
    readonly property var batch: Dock.workspaceBatch(
        root.activeWorkspace,
        root.maxWorkspaces,
        root.workspaces,
        root.batchIndex >= 0 ? root.batchIndex : null
    )
    readonly property var actionRows: {
        var rows = []
        if (root.isWidget) {
            var toStart = root.widgetPosition !== "start"
            rows.push({
                action: toStart ? "moveToStart" : "moveToEnd",
                icon: "swap_horiz",
                label: root.t(toStart ? "dock.menu.moveToStart" : "dock.menu.moveToEnd"),
                chevron: false,
                destructive: false
            })
            rows.push({
                action: "editDock",
                icon: "edit",
                label: root.t("dock.menu.editDock"),
                chevron: false,
                destructive: false
            })
            rows.push({
                action: "hideWidget",
                icon: "visibility_off",
                label: root.t("dock.menu.hideWidget"),
                chevron: false,
                destructive: true
            })
            return rows
        }
        if (root.isOpen) {
            if (!root.appActive || !root.canLaunch) {
                rows.push({
                    action: "focus",
                    icon: "tab",
                    label: root.t("dock.menu.focus"),
                    chevron: false,
                    destructive: false
                })
            }
            if (root.canLaunch) {
                rows.push({
                    action: "newWindow",
                    icon: "add",
                    label: root.t("dock.menu.newWindow"),
                    chevron: false,
                    destructive: false
                })
            }
            rows.push({
                action: "openTo",
                icon: "grid_view",
                label: root.t("dock.menu.openTo"),
                chevron: true,
                destructive: false
            })
            rows.push({
                action: "togglePin",
                icon: root.pinned ? "keep_off" : "keep",
                label: root.pinned ? root.t("dock.menu.unpin") : root.t("dock.menu.pin"),
                chevron: false,
                destructive: false
            })
            rows.push({
                action: "close",
                icon: "close",
                label: root.t("dock.menu.close"),
                chevron: false,
                destructive: true
            })
        } else {
            if (root.canLaunch) {
                rows.push({
                    action: "open",
                    icon: "open_in_new",
                    label: root.t("dock.menu.open"),
                    chevron: false,
                    destructive: false
                })
            }
            rows.push({
                action: "openTo",
                icon: "grid_view",
                label: root.t("dock.menu.openTo"),
                chevron: true,
                destructive: false
            })
            rows.push({
                action: "togglePin",
                icon: root.pinned ? "keep_off" : "keep",
                label: root.pinned ? root.t("dock.menu.unpin") : root.t("dock.menu.pin"),
                chevron: false,
                destructive: false
            })
            rows.push({
                action: "editDock",
                icon: "edit",
                label: root.t("dock.menu.editDock"),
                chevron: false,
                destructive: false
            })
        }
        return rows
    }

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function reset() {
        root.page = "main"
        root.batchIndex = -1
    }

    function act(action) {
        if (action === "open" || action === "newWindow") {
            root.openRequested(root.app)
        } else if (action === "focus") {
            root.focusRequested(root.app)
        } else if (action === "openTo") {
            root.batchIndex = -1
            root.page = "workspaces"
        } else if (action === "togglePin") {
            root.togglePinRequested(root.app)
        } else if (action === "close") {
            root.closeRequested(root.app)
        } else if (action === "editDock") {
            root.editDockRequested()
        } else if (action === "moveToStart" || action === "moveToEnd") {
            var targetPosition = root.widgetPosition === "start" ? "end" : "start"
            root.moveWidgetRequested(String((root.app && root.app.id) || "clock"), targetPosition)
        } else if (action === "hideWidget") {
            root.removeWidgetRequested(String((root.app && root.app.id) || "clock"))
        }
    }

    Keys.onEscapePressed: {
        if (root.page !== "main")
            root.page = "main"
        else
            root.dismissed()
    }

    VitrailSurface {
        anchors.fill: parent
        radius: VitrailTokens.desktopEdit.menuRadius
        tint: VitrailTokens.color("surface", "#1a1b20")
    }

    Rectangle {
        anchors.fill: parent
        radius: VitrailTokens.desktopEdit.menuRadius
        color: "transparent"
        border.width: 1
        border.color: VitrailTokens.color("outline", "#3a3d44")
    }

    ColumnLayout {
        id: card

        anchors.fill: parent
        anchors.margins: VitrailTokens.desktopEdit.menuPad
        spacing: VitrailTokens.desktopEdit.menuPad

        // --- app header card -------------------------------------------------
        Item {
            objectName: "dockMenuHeader"

            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(root.rowTokens.height, headerRow.implicitHeight + 2 * VitrailTokens.gap("sm"))
            implicitWidth: root.contentWidth
            implicitHeight: Layout.preferredHeight
            visible: root.page === "main"

            Rectangle {
                anchors.fill: parent
                radius: root.rowTokens.radiusOuter
                color: VitrailTokens.solid("foreground", 0.055, root.rowBase)
            }

            RowLayout {
                id: headerRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10
                anchors.rightMargin: 12
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: root.rowTokens.badge
                    Layout.preferredHeight: root.rowTokens.badge
                    radius: width / 2
                    color: VitrailTokens.solid("foreground", 0.08, root.rowBase)

                    Image {
                        id: headerImage

                        anchors.fill: parent
                        anchors.margins: VitrailTokens.gap("xs")
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        sourceSize: Qt.size(width, height)
                        source: root.isWidget ? "" : root.iconSource
                        visible: status === Image.Ready
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        visible: !headerImage.visible
                        icon: root.isWidget ? ((root.app && root.app.icon) || "schedule") : "apps"
                        pixelSize: root.rowTokens.icon
                        color: root.inkColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        font.weight: Font.DemiBold
                        color: root.inkColor
                        elide: Text.ElideRight
                        text: root.appName
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        visible: root.statusSubtitle !== ""
                        variant: "label"
                        color: root.mutedColor
                        elide: Text.ElideRight
                        text: root.statusSubtitle
                    }
                }

                Rectangle {
                    visible: root.isOpen
                    Layout.preferredWidth: VitrailTokens.tray.dot
                    Layout.preferredHeight: VitrailTokens.tray.dot
                    radius: width / 2
                    color: root.appActive ? root.primaryColor
                                          : VitrailTokens.solid("primary", 0.55, root.rowBase)
                }
            }
        }

        // --- main segmented rows ---------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.page === "main"
            spacing: root.rowTokens.gap

            Repeater {
                id: mainRows

                model: root.actionRows

                delegate: Item {
                    required property var modelData
                    required property int index

                    readonly property bool destructive: modelData.destructive === true

                    Layout.fillWidth: true
                    Layout.preferredHeight: root.rowTokens.height
                    implicitWidth: root.contentWidth
                    implicitHeight: root.rowTokens.height
                    objectName: "dockMenuAction." + modelData.action

                    HoverHandler {
                        id: rowHover
                    }

                    Rectangle {
                        objectName: "rowBg"
                        anchors.fill: parent

                        readonly property real rTop: index === 0 ? root.rowTokens.radiusOuter : root.rowTokens.radiusInner
                        readonly property real rBot: index === mainRows.count - 1
                                                     ? root.rowTokens.radiusOuter : root.rowTokens.radiusInner

                        topLeftRadius: rTop
                        topRightRadius: rTop
                        bottomLeftRadius: rBot
                        bottomRightRadius: rBot
                        color: destructive
                               ? VitrailTokens.solid("error", rowHover.hovered ? 0.16 : 0.08, root.rowBase)
                               : VitrailTokens.solid("foreground", rowHover.hovered ? 0.12 : 0.055, root.rowBase)
                        border.width: rowHover.hovered ? 1 : 0
                        border.color: destructive
                                      ? VitrailTokens.solid("error", 0.32, root.rowBase)
                                      : root.hoverBorder

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 12
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: root.rowTokens.badge
                            Layout.preferredHeight: root.rowTokens.badge
                            radius: width / 2
                            color: destructive
                                   ? VitrailTokens.solid("error", rowHover.hovered ? 0.24 : 0.14, root.rowBase)
                                   : VitrailTokens.solid("foreground", rowHover.hovered ? 0.14 : 0.08, root.rowBase)

                            VitrailIcon {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                pixelSize: root.rowTokens.icon
                                color: destructive ? root.errorColor : root.inkColor
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "body"
                            fontWeight: "medium"
                            color: destructive ? root.errorColor : root.inkColor
                            elide: Text.ElideRight
                            text: modelData.label
                        }

                        VitrailIcon {
                            visible: modelData.chevron === true
                            icon: "chevron_right"
                            size: "sm"
                            tone: "muted"
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.act(modelData.action)
                    }
                }
            }
        }

        // --- workspaces sub-page ---------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.page === "workspaces"
            spacing: root.rowTokens.gap

            Item {
                objectName: "dockMenuBack"

                Layout.fillWidth: true
                Layout.preferredHeight: root.rowTokens.height
                implicitWidth: root.contentWidth
                implicitHeight: root.rowTokens.height

                HoverHandler {
                    id: backHover
                }

                Rectangle {
                    objectName: "rowBg"
                    anchors.fill: parent
                    topLeftRadius: root.rowTokens.radiusOuter
                    topRightRadius: root.rowTokens.radiusOuter
                    bottomLeftRadius: root.rowTokens.radiusInner
                    bottomRightRadius: root.rowTokens.radiusInner
                    color: VitrailTokens.solid("foreground", backHover.hovered ? 0.12 : 0.055, root.rowBase)
                    border.width: backHover.hovered ? 1 : 0
                    border.color: root.hoverBorder

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.page = "main"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        Layout.preferredWidth: root.rowTokens.badge
                        Layout.preferredHeight: root.rowTokens.badge
                        radius: width / 2
                        color: VitrailTokens.solid("foreground", backHover.hovered ? 0.14 : 0.08, root.rowBase)

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "arrow_back"
                            pixelSize: root.rowTokens.icon
                            color: root.inkColor
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        fontWeight: "medium"
                        color: root.inkColor
                        elide: Text.ElideRight
                        text: root.t("dock.menu.openTo")
                    }

                    Rectangle {
                        objectName: "dockMenuBatchRange"

                        Layout.preferredHeight: VitrailTokens.popup.pillHeight
                        Layout.preferredWidth: rangeLabel.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                        radius: height / 2
                        color: VitrailTokens.solid("foreground", 0.08, root.rowBase)

                        VitrailText {
                            id: rangeLabel

                            anchors.centerIn: parent
                            variant: "label"
                            fontWeight: "medium"
                            color: root.mutedColor
                            text: root.batch.start + "–" + root.batch.end
                        }
                    }

                    Item {
                        objectName: "dockMenuBatchPrev"
                        visible: root.batch.totalBlocks > 1
                        Layout.preferredWidth: VitrailTokens.popup.pillHeight
                        Layout.preferredHeight: VitrailTokens.popup.pillHeight

                        HoverHandler {
                            id: prevHover
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: VitrailTokens.solid("foreground", prevHover.hovered ? 0.14 : 0.08, root.rowBase)
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "chevron_left"
                            size: "sm"
                            color: root.inkColor
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.batchIndex = (root.batch.block - 1 + root.batch.totalBlocks)
                                                        % root.batch.totalBlocks
                        }
                    }

                    Item {
                        objectName: "dockMenuBatchNext"
                        visible: root.batch.totalBlocks > 1
                        Layout.preferredWidth: VitrailTokens.popup.pillHeight
                        Layout.preferredHeight: VitrailTokens.popup.pillHeight

                        HoverHandler {
                            id: nextHover
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: VitrailTokens.solid("foreground", nextHover.hovered ? 0.14 : 0.08, root.rowBase)
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "chevron_right"
                            size: "sm"
                            color: root.inkColor
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.batchIndex = (root.batch.block + 1) % root.batch.totalBlocks
                        }
                    }
                }
            }

            Grid {
                id: wsGrid

                Layout.fillWidth: true
                Layout.preferredHeight: wsGrid.implicitHeight
                columns: 2
                columnSpacing: root.rowTokens.gap
                rowSpacing: root.rowTokens.gap

                Repeater {
                    model: root.batch.items

                    delegate: Item {
                        id: wsTile

                        required property var modelData
                        required property int index

                        readonly property bool isCurrent: modelData.active === true
                        readonly property bool isOccupied: modelData.occupied === true
                        readonly property string numLabel: Workspaces.numberLabel(modelData.id, root.numerals)

                        objectName: "dockMenuWorkspace." + modelData.id
                        width: (root.contentWidth - root.rowTokens.gap) / 2
                        height: 42

                        HoverHandler {
                            id: wsHover
                        }

                        Rectangle {
                            objectName: "tileBg"
                            anchors.fill: parent
                            topLeftRadius: root.rowTokens.radiusInner
                            topRightRadius: root.rowTokens.radiusInner
                            bottomLeftRadius: index === 8 ? root.rowTokens.radiusOuter : root.rowTokens.radiusInner
                            bottomRightRadius: index === 9 ? root.rowTokens.radiusOuter : root.rowTokens.radiusInner
                            color: wsTile.isCurrent
                                   ? VitrailTokens.solid("primary", wsHover.hovered ? 0.24 : 0.16, root.rowBase)
                                   : VitrailTokens.solid("foreground", wsHover.hovered ? 0.12 : 0.055, root.rowBase)
                            border.width: wsTile.isCurrent || wsHover.hovered ? 1 : 0
                            border.color: wsTile.isCurrent
                                          ? VitrailTokens.solid("primary", 0.5, root.rowBase)
                                          : root.hoverBorder

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 10
                            spacing: 8

                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                radius: width / 2
                                color: wsTile.isCurrent
                                       ? root.primaryColor
                                       : VitrailTokens.solid("foreground", wsHover.hovered ? 0.14 : 0.08, root.rowBase)

                                VitrailText {
                                    anchors.centerIn: parent
                                    variant: "label"
                                    font.weight: Font.DemiBold
                                    color: wsTile.isCurrent ? root.accentInk : root.inkColor
                                    text: wsTile.numLabel
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                fontWeight: wsTile.isCurrent ? "bold" : "medium"
                                color: root.inkColor
                                elide: Text.ElideRight
                                text: root.t("dock.menu.workspace") + " " + wsTile.numLabel
                            }

                            Rectangle {
                                visible: wsTile.isOccupied && !wsTile.isCurrent
                                Layout.preferredWidth: VitrailTokens.tray.dot
                                Layout.preferredHeight: VitrailTokens.tray.dot
                                radius: width / 2
                                color: root.primaryColor
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openToWorkspaceRequested(root.app, wsTile.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
