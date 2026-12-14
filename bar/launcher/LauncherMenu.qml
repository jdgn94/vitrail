import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../workspaces/workspaces.js" as Workspaces
import "../dock/dock.js" as Dock

// The launcher app's right-click context menu: compact app header, segmented
// M3E action rows and an "Open to" drill-in workspace batch picker.
Item {
    id: root

    property var item: null
    property string iconSource: ""
    property var rows: []
    property int selectedIndex: 0
    // main / workspaces: one card, the sub-page replaces the main view.
    property string page: "main"
    // -1 follows the active workspace's batch; >= 0 steps across batches.
    property int batchIndex: -1
    property int activeWorkspace: 1
    property int maxWorkspaces: 10
    property var workspaces: []
    property string numerals: "arabic"
    property var strings: ({})

    signal rowHovered(int index)
    signal rowTriggered(var run)
    signal workspacePicked(int workspaceId)
    signal backRequested()

    implicitWidth: VitrailTokens.desktopEdit.menu
    implicitHeight: card.implicitHeight + 2 * VitrailTokens.desktopEdit.menuPad
    width: implicitWidth
    height: implicitHeight

    readonly property var rowTokens: VitrailTokens.desktopEdit.menuRow
    readonly property real contentWidth: VitrailTokens.desktopEdit.menu - 2 * VitrailTokens.desktopEdit.menuPad
    readonly property color inkColor: VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: VitrailTokens.color("muted", "#9aa0a6")
    readonly property color rowBase: VitrailTokens.color("surfaceHigh", "#282a2f")
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")
    readonly property color accentInk: VitrailTokens.color("accentForeground", "#003258")
    readonly property color hoverBorder: VitrailTokens.solid("foreground", 0.12, root.rowBase)

    readonly property string appName: root.item && root.item.name ? String(root.item.name) : ""
    readonly property var batch: Dock.workspaceBatch(
        root.activeWorkspace,
        root.maxWorkspaces,
        root.workspaces,
        root.batchIndex >= 0 ? root.batchIndex : null
    )

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Keys.onEscapePressed: {
        if (root.page !== "main") {
            root.page = "main"
            root.backRequested()
        }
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

        // --- compact app header card -----------------------------------------
        Item {
            objectName: "launcherMenuHeader"

            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(root.rowTokens.height, headerRow.implicitHeight + 2 * VitrailTokens.gap("sm"))
            implicitWidth: root.contentWidth
            implicitHeight: Layout.preferredHeight
            visible: root.page === "main" && root.item !== null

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
                        source: root.iconSource
                        visible: status === Image.Ready
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        visible: !headerImage.visible
                        icon: "apps"
                        pixelSize: root.rowTokens.icon
                        color: root.inkColor
                    }
                }

                VitrailText {
                    objectName: "launcherMenuTitle"

                    Layout.fillWidth: true
                    variant: "body"
                    font.weight: Font.DemiBold
                    color: root.inkColor
                    elide: Text.ElideRight
                    text: root.appName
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

                model: root.rows

                delegate: Item {
                    required property var modelData
                    required property int index

                    readonly property bool highlighted: rowHover.hovered || root.selectedIndex === index

                    Layout.fillWidth: true
                    Layout.preferredHeight: root.rowTokens.height
                    implicitWidth: root.contentWidth
                    implicitHeight: root.rowTokens.height
                    objectName: "launcherMenuRow." + index

                    HoverHandler {
                        id: rowHover
                        onHoveredChanged: if (hovered) root.rowHovered(index)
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
                        color: highlighted
                               ? VitrailTokens.solid("foreground", 0.12, root.rowBase)
                               : VitrailTokens.solid("foreground", 0.055, root.rowBase)
                        border.width: highlighted ? 1 : 0
                        border.color: root.hoverBorder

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
                            color: VitrailTokens.solid("foreground", highlighted ? 0.14 : 0.08, root.rowBase)

                            Image {
                                id: rowImage

                                anchors.fill: parent
                                anchors.margins: VitrailTokens.gap("xs")
                                asynchronous: true
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(width, height)
                                source: modelData.appIcon || ""
                                visible: status === Image.Ready
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: !rowImage.visible
                                icon: modelData.glyph || "apps"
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
                            text: modelData.title || ""
                        }

                        VitrailIcon {
                            objectName: "rowChevron"
                            visible: modelData.chevron === true
                            icon: "chevron_right"
                            size: "sm"
                            tone: "muted"
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.run && modelData.run.kind === "openTo") {
                                root.batchIndex = -1
                                root.page = "workspaces"
                            }
                            root.rowTriggered(modelData.run)
                        }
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
                objectName: "launcherMenuBack"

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
                    onClicked: {
                        root.page = "main"
                        root.backRequested()
                    }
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
                        objectName: "launcherMenuBatchRange"

                        Layout.preferredHeight: VitrailTokens.popup.pillHeight
                        Layout.preferredWidth: rangeLabel.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                        radius: height / 2
                        color: VitrailTokens.solid("foreground", 0.08, root.rowBase)

                        VitrailText {
                            id: rangeLabel
                            objectName: "launcherMenuBatchRangeLabel"

                            anchors.centerIn: parent
                            variant: "label"
                            fontWeight: "medium"
                            color: root.mutedColor
                            text: root.batch.start + "–" + root.batch.end
                        }
                    }

                    Item {
                        objectName: "launcherMenuBatchPrev"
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
                        objectName: "launcherMenuBatchNext"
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

                        objectName: "launcherMenuWorkspace." + modelData.id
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
                            onClicked: root.workspacePicked(wsTile.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
