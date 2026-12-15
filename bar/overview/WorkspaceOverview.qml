pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../workspaces/workspaces.js" as Workspaces
import "overview.js" as Overview

// Full-screen workspace overview (Expose): shows the active batch of ten
// workspaces in a responsive grid with live window cards, search filtering,
// batch paging, keyboard jump shortcuts, and drag-and-drop window moves.
Item {
    id: root

    property bool open: false
    property var strings: ({})
    property var workspaces: []
    property var windows: []
    property int activeWorkspaceId: 1
    property string monitorName: ""
    property int maxWorkspaces: 50
    property string numerals: "arabic"
    property bool showEmpty: true
    property var iconProvider: null
    property int block: 0
    property string query: ""

    property string dragAddress: ""
    property string dragTitle: ""
    property string dragClass: ""
    property int dragSourceWorkspace: 0
    property int dropTargetId: 0
    property real dragPointerX: 0
    property real dragPointerY: 0

    signal workspaceActivated(int id)
    signal windowActivated(string address, int workspaceId)
    signal windowMoved(string address, int workspaceId)
    signal windowClosed(string address)
    signal dismissed()

    readonly property int pageCount: Workspaces.blockCount(root.maxWorkspaces)
    readonly property var batchData: Overview.batchSlots(
        root.workspaces, root.windows, root.block, root.maxWorkspaces,
        root.numerals, root.showEmpty, root.activeWorkspaceId)
    readonly property var visibleSlots: Overview.filterSlots(root.batchData.slots, root.query)

    function t(key) {
        var value = root.strings ? root.strings[key] : undefined
        return value === undefined ? key : value
    }

    function clearDrag() {
        root.dragAddress = ""
        root.dragTitle = ""
        root.dragClass = ""
        root.dragSourceWorkspace = 0
        root.dropTargetId = 0
    }

    function snapToActive() {
        root.block = Workspaces.blockFor(root.activeWorkspaceId, root.maxWorkspaces)
    }

    function stepBlock(delta) {
        var count = root.pageCount
        if (count <= 1)
            return
        root.block = ((root.block + delta) % count + count) % count
    }

    function updateDropTarget(px, py) {
        var rects = []
        for (var i = 0; i < wsRepeater.count; i++) {
            var card = wsRepeater.itemAt(i)
            var slot = i < root.visibleSlots.length ? root.visibleSlots[i] : null
            if (!card || !card.visible || !slot)
                continue
            var pt = card.mapToItem(root, 0, 0)
            rects.push({
                id: slot.id,
                x: pt.x,
                y: pt.y,
                w: card.width,
                h: card.height
            })
        }
        root.dropTargetId = Overview.dropTargetWorkspace(px, py, rects)
    }

    function handleKey(event) {
        if (!event)
            return
        if (event.key === Qt.Key_Escape) {
            event.accepted = true
            if (root.query !== "")
                root.query = ""
            else
                root.dismissed()
            return
        }
        if (event.key === Qt.Key_PageUp) {
            event.accepted = true
            root.stepBlock(-1)
            return
        }
        if (event.key === Qt.Key_PageDown) {
            event.accepted = true
            root.stepBlock(1)
            return
        }
        if (root.query !== "")
            return
        if (event.key === Qt.Key_Left) {
            event.accepted = true
            root.stepBlock(-1)
            return
        }
        if (event.key === Qt.Key_Right) {
            event.accepted = true
            root.stepBlock(1)
            return
        }
        var mods = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)
        if (mods !== 0)
            return
        var offset = -1
        if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9)
            offset = event.key - Qt.Key_1
        else if (event.key === Qt.Key_0)
            offset = 9
        if (offset >= 0) {
            var targetId = root.batchData.start + offset
            if (targetId <= root.batchData.end) {
                event.accepted = true
                root.workspaceActivated(targetId)
            }
        }
    }

    focus: root.open
    opacity: root.open ? 1 : 0

    Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

    onOpenChanged: {
        root.clearDrag()
        root.query = ""
        root.snapToActive()
        if (root.open)
            root.forceActiveFocus()
    }

    onActiveWorkspaceIdChanged: {
        if (!root.open)
            root.snapToActive()
    }

    onMaxWorkspacesChanged: root.block = Workspaces.normalizeBlock(root.block, root.maxWorkspaces)

    onQueryChanged: {
        if (searchField.text !== root.query)
            searchField.text = root.query
    }

    Component.onCompleted: root.snapToActive()

    Keys.onPressed: function (event) { root.handleKey(event) }

    // Dimmed clickable backdrop.
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(VitrailTokens.color("surface", "transparent"), 0.50)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: root.dismissed()
        }
    }

    VitrailSurface {
        id: panel

        anchors.centerIn: parent
        width: Math.min(root.width - 2 * VitrailTokens.gap("xl"), 1260)
        height: Math.min(root.height - 2 * VitrailTokens.gap("xl"), 740)
        radius: Math.round(VitrailTokens.radius * 1.25)
        tint: VitrailTokens.color("surfaceHigh")
        scale: root.open ? 1.0 : 0.96

        Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        // Absorb clicks on panel chrome so they don't fall through to the backdrop.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: VitrailTokens.gap("lg")
            spacing: VitrailTokens.gap("md")

            // Header bar
            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                VitrailIcon {
                    icon: "grid_view"
                    tone: "primary"
                }

                VitrailText {
                    variant: "subtitle"
                    fontWeight: "bold"
                    text: root.t("overview.title")
                }

                Rectangle {
                    visible: root.monitorName !== ""
                    implicitWidth: monitorRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    implicitHeight: monitorRow.implicitHeight + VitrailTokens.gap("xs")
                    radius: height / 2
                    color: VitrailTokens.solid("foreground", 0.08)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", 0.12)

                    RowLayout {
                        id: monitorRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "monitor"
                            size: "sm"
                            tone: "muted"
                        }

                        VitrailText {
                            variant: "label"
                            fontWeight: "medium"
                            text: root.monitorName
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                RowLayout {
                    objectName: "overviewBatchNav"
                    visible: root.pageCount > 1
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: "overviewPrevBatch"
                        icon: "chevron_left"
                        variant: "plain"
                        size: "sm"
                        onClicked: root.stepBlock(-1)
                    }

                    Rectangle {
                        implicitWidth: rangeText.implicitWidth + 2 * VitrailTokens.gap("md")
                        implicitHeight: rangeText.implicitHeight + VitrailTokens.gap("sm")
                        radius: height / 2
                        color: VitrailTokens.solid("primary", 0.14)
                        border.width: 1
                        border.color: VitrailTokens.solid("primary", 0.28)

                        VitrailText {
                            id: rangeText

                            anchors.centerIn: parent
                            variant: "label"
                            fontWeight: "bold"
                            color: VitrailTokens.color("primary")
                            text: Overview.batchRangeLabel(root.batchData.start, root.batchData.end, root.numerals)
                        }
                    }

                    VitrailButton {
                        objectName: "overviewNextBatch"
                        icon: "chevron_right"
                        variant: "plain"
                        size: "sm"
                        onClicked: root.stepBlock(1)
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                VitrailField {
                    id: searchField

                    objectName: "overviewSearch"
                    Layout.preferredWidth: 210
                    size: "sm"
                    leadingIcon: "search"
                    placeholder: root.t("overview.search")
                    text: root.query
                    onTextChanged: {
                        if (root.query !== text)
                            root.query = text
                    }
                    onKeyPressed: function (ev) { root.handleKey(ev) }
                }

                VitrailButton {
                    objectName: "overviewClose"
                    variant: "plain"
                    size: "sm"
                    icon: "close"
                    onClicked: root.dismissed()
                }
            }

            // Responsive workspace grid
            GridLayout {
                id: grid

                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: Math.min(5, Math.max(2, root.visibleSlots.length))
                rowSpacing: VitrailTokens.gap("md")
                columnSpacing: VitrailTokens.gap("md")

                Repeater {
                    id: wsRepeater

                    model: root.visibleSlots

                    delegate: Rectangle {
                        id: wsCard

                        required property var modelData
                        readonly property bool isDropTarget: root.dragAddress !== "" && root.dropTargetId === wsCard.modelData.id

                        objectName: "overviewWorkspace." + wsCard.modelData.id
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 160
                        radius: Math.round(VitrailTokens.radius * 1.1)
                        color: wsCard.isDropTarget
                               ? VitrailTokens.solid("primary", 0.20)
                               : wsCard.modelData.active
                                 ? VitrailTokens.solid("primary", 0.11)
                                 : VitrailTokens.solid("foreground", 0.05)
                        border.width: wsCard.isDropTarget || wsCard.modelData.active ? 2 : 1
                        border.color: wsCard.isDropTarget || wsCard.modelData.active
                                      ? VitrailTokens.color("primary")
                                      : wsCard.modelData.urgent
                                        ? VitrailTokens.color("error")
                                        : VitrailTokens.solid("foreground", 0.12)
                        scale: wsCard.isDropTarget ? 1.02 : 1.0

                        Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.workspaceActivated(wsCard.modelData.id)
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: VitrailTokens.gap("sm")
                            spacing: VitrailTokens.gap("xs")

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("xs")

                                Rectangle {
                                    implicitWidth: Math.max(implicitHeight, wsNumText.implicitWidth + 2 * VitrailTokens.gap("sm"))
                                    implicitHeight: wsNumText.implicitHeight + VitrailTokens.gap("xs")
                                    radius: height / 2
                                    color: wsCard.modelData.active
                                           ? VitrailTokens.color("primary")
                                           : wsCard.modelData.occupied
                                             ? VitrailTokens.solid("primary", 0.20)
                                             : VitrailTokens.solid("foreground", 0.08)

                                    VitrailText {
                                        id: wsNumText

                                        anchors.centerIn: parent
                                        variant: "label"
                                        fontWeight: "bold"
                                        color: wsCard.modelData.active
                                               ? VitrailTokens.color("accentForeground")
                                               : wsCard.modelData.occupied
                                                 ? VitrailTokens.color("primary")
                                                 : VitrailTokens.color("muted")
                                        text: wsCard.modelData.label
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                VitrailText {
                                    visible: wsCard.modelData.windows.length > 0
                                    variant: "label"
                                    opacity: 0.7
                                    text: root.t("overview.windows").replace("%1", wsCard.modelData.windows.length)
                                }
                            }

                            Flickable {
                                id: winFlick

                                visible: wsCard.modelData.windows.length > 0
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                contentWidth: width
                                contentHeight: winColumn.implicitHeight
                                interactive: contentHeight > height
                                boundsBehavior: Flickable.StopAtBounds

                                ColumnLayout {
                                    id: winColumn

                                    width: winFlick.width
                                    spacing: VitrailTokens.gap("xs")

                                    Repeater {
                                        model: wsCard.modelData.windows

                                        delegate: Rectangle {
                                            id: winItem

                                            required property var modelData
                                            readonly property string iconSource: root.iconProvider && winItem.modelData.klass !== ""
                                                                                 ? (root.iconProvider(winItem.modelData.klass) || "")
                                                                                 : ""
                                            readonly property bool beingDragged: root.dragAddress === winItem.modelData.address

                                            objectName: "overviewWindow." + winItem.modelData.address
                                            Layout.fillWidth: true
                                            implicitHeight: winRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                                            radius: Math.round(VitrailTokens.radius * 0.65)
                                            opacity: winItem.beingDragged ? 0.45 : 1.0
                                            color: winItem.modelData.active
                                                   ? VitrailTokens.solid("primary", 0.18)
                                                   : dragArea.containsMouse
                                                     ? VitrailTokens.solid("foreground", 0.10)
                                                     : VitrailTokens.solid("surface", 0.85)
                                            border.width: 1
                                            border.color: winItem.modelData.urgent
                                                          ? VitrailTokens.color("error")
                                                          : winItem.modelData.active
                                                            ? VitrailTokens.solid("primary", 0.45)
                                                            : VitrailTokens.solid("foreground", 0.14)

                                            MouseArea {
                                                id: dragArea

                                                property real startX: 0
                                                property real startY: 0
                                                property bool dragging: false

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                preventStealing: true
                                                cursorShape: dragArea.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                                                onPressed: function (mouse) {
                                                    var pt = dragArea.mapToItem(root, mouse.x, mouse.y)
                                                    dragArea.startX = pt.x
                                                    dragArea.startY = pt.y
                                                    dragArea.dragging = false
                                                }

                                                onPositionChanged: function (mouse) {
                                                    if (!(mouse.buttons & Qt.LeftButton))
                                                        return
                                                    var pt = dragArea.mapToItem(root, mouse.x, mouse.y)
                                                    if (!dragArea.dragging) {
                                                        var dx = pt.x - dragArea.startX
                                                        var dy = pt.y - dragArea.startY
                                                        if (dx * dx + dy * dy <= 64)
                                                            return
                                                        dragArea.dragging = true
                                                        root.dragAddress = winItem.modelData.address
                                                        root.dragTitle = winItem.modelData.title || winItem.modelData.klass
                                                        root.dragClass = winItem.modelData.klass
                                                        root.dragSourceWorkspace = wsCard.modelData.id
                                                    }
                                                    root.dragPointerX = pt.x
                                                    root.dragPointerY = pt.y
                                                    root.updateDropTarget(pt.x, pt.y)
                                                }

                                                onReleased: function (mouse) {
                                                    if (dragArea.dragging) {
                                                        var pt = dragArea.mapToItem(root, mouse.x, mouse.y)
                                                        root.updateDropTarget(pt.x, pt.y)
                                                        var target = root.dropTargetId
                                                        var addr = root.dragAddress
                                                        var src = root.dragSourceWorkspace
                                                        dragArea.dragging = false
                                                        root.clearDrag()
                                                        if (target > 0 && target !== src && addr !== "")
                                                            root.windowMoved(addr, target)
                                                        return
                                                    }
                                                    root.clearDrag()
                                                    root.windowActivated(winItem.modelData.address, wsCard.modelData.id)
                                                }

                                                onCanceled: {
                                                    dragArea.dragging = false
                                                    root.clearDrag()
                                                }
                                            }

                                            RowLayout {
                                                id: winRow

                                                anchors.fill: parent
                                                anchors.leftMargin: VitrailTokens.gap("sm")
                                                anchors.rightMargin: VitrailTokens.gap("xs")
                                                anchors.topMargin: VitrailTokens.gap("xs")
                                                anchors.bottomMargin: VitrailTokens.gap("xs")
                                                spacing: VitrailTokens.gap("xs")

                                                Item {
                                                    Layout.preferredWidth: VitrailTokens.size("subtitle")
                                                    Layout.preferredHeight: VitrailTokens.size("subtitle")

                                                    Image {
                                                        id: winIconImg

                                                        anchors.fill: parent
                                                        asynchronous: true
                                                        fillMode: Image.PreserveAspectFit
                                                        sourceSize: Qt.size(width, height)
                                                        source: winItem.iconSource
                                                        visible: winItem.iconSource !== "" && status === Image.Ready
                                                    }

                                                    VitrailIcon {
                                                        anchors.centerIn: parent
                                                        visible: !winIconImg.visible
                                                        icon: "apps"
                                                        size: "sm"
                                                        tone: winItem.modelData.active ? "primary" : "muted"
                                                    }
                                                }

                                                VitrailText {
                                                    Layout.fillWidth: true
                                                    variant: "label"
                                                    fontWeight: "medium"
                                                    elide: Text.ElideRight
                                                    text: winItem.modelData.title || winItem.modelData.klass
                                                }

                                                VitrailButton {
                                                    objectName: "overviewWindowClose." + winItem.modelData.address
                                                    icon: "close"
                                                    variant: "plain"
                                                    size: "sm"
                                                    opacity: dragArea.containsMouse ? 1.0 : 0.65
                                                    onClicked: root.windowClosed(winItem.modelData.address)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            VitrailText {
                                visible: wsCard.modelData.windows.length === 0
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                variant: "label"
                                color: wsCard.isDropTarget ? VitrailTokens.color("primary") : VitrailTokens.color("muted")
                                text: wsCard.isDropTarget ? root.t("overview.dropHere") : root.t("overview.empty")
                            }
                        }
                    }
                }
            }

            // Footer hints row
            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("lg")

                VitrailText {
                    variant: "label"
                    opacity: 0.7
                    text: root.t("overview.hint.move")
                }

                VitrailText {
                    variant: "label"
                    opacity: 0.7
                    text: root.t("overview.hint.navigate")
                }

                Item {
                    Layout.fillWidth: true
                }

                VitrailText {
                    variant: "label"
                    opacity: 0.7
                    text: root.t("overview.hint.close")
                }
            }
        }
    }

    // Floating drag ghost following the pointer
    Rectangle {
        id: dragGhost

        readonly property string ghostIcon: root.iconProvider && root.dragClass !== ""
                                            ? (root.iconProvider(root.dragClass) || "")
                                            : ""

        objectName: "overviewDragGhost"
        visible: root.dragAddress !== ""
        z: 50
        x: Math.max(0, Math.min(root.width - width, root.dragPointerX - width / 2))
        y: Math.max(0, Math.min(root.height - height, root.dragPointerY - height / 2))
        width: Math.min(260, ghostRow.implicitWidth + 2 * VitrailTokens.gap("md"))
        height: ghostRow.implicitHeight + 2 * VitrailTokens.gap("sm")
        radius: height / 2
        color: VitrailTokens.solid("primary", 0.24)
        border.width: 2
        border.color: VitrailTokens.color("primary")

        RowLayout {
            id: ghostRow

            anchors.centerIn: parent
            width: Math.min(implicitWidth, dragGhost.width - 2 * VitrailTokens.gap("md"))
            spacing: VitrailTokens.gap("xs")

            Item {
                Layout.preferredWidth: VitrailTokens.size("subtitle")
                Layout.preferredHeight: VitrailTokens.size("subtitle")

                Image {
                    id: ghostIconImg

                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(width, height)
                    source: dragGhost.ghostIcon
                    visible: dragGhost.ghostIcon !== "" && status === Image.Ready
                }

                VitrailIcon {
                    anchors.centerIn: parent
                    visible: !ghostIconImg.visible
                    icon: "apps"
                    size: "sm"
                    tone: "primary"
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "label"
                fontWeight: "bold"
                elide: Text.ElideRight
                text: root.dragTitle
            }
        }
    }
}
