pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "workspaces.js" as Workspaces

// The workspace pills at the start of the bar: one page (a block of ten
// numbers) at a time, the active one in accent, the occupied ones dotted. A
// block shows at least `minVisible` numbers and grows to the highest workspace
// a window or a monitor occupies; the arrows walk the blocks, wrapping at the
// ends. The entry already knows its app class; `iconProvider` maps that class
// to a theme icon path (the shell owns the DesktopEntries lookup, so this file
// loads offscreen).
Item {
    id: root

    // The mapped entries (`Workspaces.collect`): { id, label, active,
    // occupied, exists, klass, title }.
    property var workspaces: []
    property bool vertical: false
    property var strings: ({})
    // Maps a window class to a theme icon path, or "" for no icon.
    property var iconProvider: null

    // The block: ten numbers, at least `minVisible` of them. `maxWorkspaces`
    // is the total navigable range, in steps of ten.
    property int minVisible: 5
    property int maxWorkspaces: 50
    property bool arrows: true
    property bool notify: true
    // number | none, and icon | number | none.
    property string emptyMode: "number"
    property string occupiedMode: "icon"
    // arabic | japanese | roman.
    property string numerals: "arabic"

    signal clicked(int id)
    signal overviewRequested()
    signal hovered(var item, bool on)

    readonly property bool shown: root.workspaces.length > 0
    readonly property int pageCount: Workspaces.blockCount(root.maxWorkspaces)
    readonly property var pageData: Workspaces.page(root.workspaces, root.block,
                                                   root.minVisible, root.maxWorkspaces,
                                                   root.numerals)
    readonly property var pageEntries: root.pageData.entries
    readonly property bool showArrows: root.arrows && root.pageCount > 1
    // The focused workspace, derived from the entries the shell collects: a
    // new block follows it.
    readonly property int activeId: {
        var list = root.workspaces || []
        for (var i = 0; i < list.length; i++) {
            if (list[i].active === true)
                return Number(list[i].id) || 0
        }
        return 0
    }

    // The page the arrows moved to. It snaps back to the active workspace's
    // block when the focus moves (a window or the keyboard changes workspace).
    property int block: 0

    readonly property var prevTip: Workspaces.arrowTooltip(root.strings, false,
                                                           root.pageData.block,
                                                           root.pageCount)
    readonly property var nextTip: Workspaces.arrowTooltip(root.strings, true,
                                                           root.pageData.block,
                                                           root.pageCount)

    onActiveIdChanged: root.block = Workspaces.blockFor(root.activeId, root.maxWorkspaces)
    onMaxWorkspacesChanged: root.block = Workspaces.normalizeBlock(root.block, root.maxWorkspaces)
    Component.onCompleted: root.block = Workspaces.blockFor(root.activeId, root.maxWorkspaces)

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    function step(delta) {
        var count = root.pageCount
        if (count <= 1)
            return
        root.block = ((root.block + delta) % count + count) % count
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: root.overviewRequested()
    }

    GridLayout {
        id: layout

        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: root.vertical ? (root.showArrows ? 3 : 1) : 1
        columns: root.vertical ? 1 : (root.showArrows ? 3 : 1)
        rowSpacing: VitrailTokens.gap("xs")
        columnSpacing: VitrailTokens.gap("xs")

        WorkspaceArrow {
            id: prevArrow

            objectName: "workspacePrev"
            visible: root.showArrows
            Layout.alignment: Qt.AlignCenter
            icon: root.vertical ? "expand_less" : "chevron_left"
            tooltip: root.prevTip.tooltip
            tooltipDetail: root.prevTip.tooltipDetail
            onClicked: root.step(-1)
            onHoveredChanged: root.hovered(prevArrow, prevArrow.hovered)
        }

        TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: root.overviewRequested()
    }

    GridLayout {
            id: pills

            Layout.alignment: Qt.AlignCenter
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rowSpacing: VitrailTokens.gap("xs")
            columnSpacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.pageEntries

                delegate: WorkspacePill {
                    id: pill

                    required property var modelData

                    readonly property string iconPath: root.iconProvider && modelData.klass !== ""
                                                        ? root.iconProvider(modelData.klass) : ""

                    objectName: "workspacePill." + modelData.id
                    label: modelData.label
                    active: modelData.active
                    occupied: modelData.occupied
                    attention: root.notify && modelData.attention === true
                    urgent: modelData.urgent === true
                    iconSource: pill.iconPath
                    showIcon: modelData.occupied && root.occupiedMode === "icon"
                              && pill.iconPath !== ""
                    showNumber: !pill.showIcon
                                && (modelData.occupied ? root.occupiedMode !== "none"
                                                       : root.emptyMode === "number")
                    tooltip: Workspaces.tooltip(modelData, root.strings)
                    tooltipDetail: Workspaces.tooltipDetail(modelData, root.strings)
                    onClicked: root.clicked(modelData.id)
                    onHoveredChanged: root.hovered(pill, pill.hovered)
                }
            }
        }

        WorkspaceArrow {
            id: nextArrow

            objectName: "workspaceNext"
            visible: root.showArrows
            Layout.alignment: Qt.AlignCenter
            icon: root.vertical ? "expand_more" : "chevron_right"
            tooltip: root.nextTip.tooltip
            tooltipDetail: root.nextTip.tooltipDetail
            onClicked: root.step(1)
            onHoveredChanged: root.hovered(nextArrow, nextArrow.hovered)
        }
    }
}
