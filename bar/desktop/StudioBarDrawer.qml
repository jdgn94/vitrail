pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../layouts.js" as Layouts
import "../barview.js" as BarView
import "../dragdrop.js" as DragDrop
import "../elements.js" as Elements
import "../elements/registry.js" as ElementsRegistry

// Right-side floating rounded M3E drawer for the Studio Editor's Bar tool:
// Look (screen edge, attachment, 2x2 distribution, density, size, opacity,
// fullscreen, monitors), Elements (grouped start/center/end list with show/hide,
// reorder, group move, chip/divider add, and element settings), and Options.
Rectangle {
    id: root

    property var strings: ({})
    property string barText: ""
    property string positionsText: ""
    property string monitorName: ""
    property var bar: ({})
    property bool busy: false
    property string subTab: "look"

    property var pending: ({})
    property string localBarText: ""
    property string pendingEdge: ""
    property var expandedChips: ({})
    property bool hiddenExpanded: true
    property string highlightedEntry: ""
    property string dragId: ""
    property bool dragFromHidden: false
    property real dragPointerX: 0
    property real dragPointerY: 0
    property var dropTarget: null
    property var activePreviewItem: null
    property string autoExpandChipId: ""
    property var groupEntries: ({})

    signal barLayoutChanged(string text)
    signal prefChanged(string key, var value)
    signal positionChanged(string field, string value)
    signal configureElementRequested(string id)
    signal closeRequested()

    readonly property var barDoc: Layouts.effective(root.localBarText, "", null, "bar")
    readonly property var posDoc: BarView.document(root.positionsText)
    readonly property var posEntry: root.monitorName !== "" ? BarView.override(root.posDoc, root.monitorName) : null
    readonly property string edgeOverride: {
        if (root.pendingEdge === "__CLEAR__")
            return ""
        if (root.pendingEdge !== "")
            return root.pendingEdge
        return root.posEntry && typeof root.posEntry.edge === "string" ? root.posEntry.edge : ""
    }
    readonly property string globalEdge: String(root.val("barEdge", "edge", "left"))
    readonly property string effectiveEdge: root.edgeOverride !== "" ? root.edgeOverride : root.globalEdge

    readonly property string activeBarStyle: String(root.val("barStyle", "style", "") || VitrailStyle.defaults.bar)
    readonly property var styleParts: BarView.barStyleParts(root.activeBarStyle)
    readonly property real barSize: Number(root.val("barSize", "size", VitrailTokens.ranges.bar.value))
    readonly property bool opacityFollow: root.boolVal("barOpacityFollow", "opacityFollow", true)
    readonly property real barOpacity: Number(root.val("barOpacity", "opacity", VitrailTokens.ranges.opacity.value))
    readonly property string barScreens: String(root.val("barScreens", "screens", "primary"))
    readonly property string trayStyle: String(root.val("trayStyle", "trayStyle", "inline"))
    readonly property string trayExpandSide: String(root.val("trayExpandSide", "trayExpandSide", "start"))
    readonly property bool barIsVertical: root.effectiveEdge === "left" || root.effectiveEdge === "right"
    readonly property bool batteryChip: root.boolVal("barBatteryChip", "batteryChip", true)
    readonly property bool bluetoothChip: root.boolVal("barBluetoothChip", "bluetoothChip", true)
    readonly property bool keyboardChip: root.boolVal("barKeyboard", "keyboard", true)
    readonly property bool dragReorder: root.boolVal("barDragReorder", "dragReorder", true)

    implicitWidth: 344
    implicitHeight: Math.min(720, header.implicitHeight + subTabs.implicitHeight
                                  + contentCol.implicitHeight + 4 * VitrailTokens.gap("md"))
    radius: Math.round(VitrailTokens.radius * 1.25)
    color: VitrailTokens.solid("surface", 0.96)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", 0.14)
    clip: true

    Component.onCompleted: root.localBarText = root.barText
    onBarTextChanged: root.localBarText = root.barText
    onPositionsTextChanged: root.pendingEdge = ""
    onBarChanged: {
        var fieldMap = {
            barEdge: "edge",
            barStyle: "style",
            barSize: "size",
            barOpacityFollow: "opacityFollow",
            barOpacity: "opacity",
            barScreens: "screens",
            trayStyle: "trayStyle",
            trayExpandSide: "trayExpandSide",
            barBatteryChip: "batteryChip",
            barBluetoothChip: "bluetoothChip",
            barKeyboard: "keyboard",
            barDragReorder: "dragReorder"
        }
        var next = Object.assign({}, root.pending)
        var changed = false
        for (var key in next) {
            var field = fieldMap[key]
            if (field && root.bar && String(next[key]) === String(root.bar[field])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pending = next
    }

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function val(prefKey, barField, fallback) {
        if (root.pending[prefKey] !== undefined)
            return root.pending[prefKey]
        var value = root.bar ? root.bar[barField] : undefined
        return value === undefined || value === "" ? fallback : value
    }

    function boolVal(prefKey, barField, fallback) {
        var value = root.val(prefKey, barField, undefined)
        if (value === undefined)
            return fallback
        if (typeof value === "boolean")
            return value
        return String(value).toLowerCase() === "true"
    }

    function choosePref(key, value) {
        var next = Object.assign({}, root.pending)
        next[key] = value
        root.pending = next
        root.prefChanged(key, value)
    }

    function setEdge(key) {
        if (root.monitorName !== "") {
            root.pendingEdge = key
            root.positionChanged("edge", key)
        } else {
            root.choosePref("barEdge", key)
        }
    }

    function clearEdgeOverride() {
        if (root.monitorName === "")
            return
        root.pendingEdge = "__CLEAR__"
        root.positionChanged("edge", "")
    }

    function commitBar(patch) {
        var text = Layouts.write(root.localBarText, "", patch, "bar")
        if (text !== null) {
            root.localBarText = text
            root.barLayoutChanged(text)
        }
    }

    function toggleElement(id) {
        root.commitBar({ hidden: Layouts.toggle(root.barDoc.hidden, id) })
    }

    function isChipExpanded(id) {
        return !!(root.expandedChips && root.expandedChips[id])
    }

    function setChipExpanded(id, on) {
        var next = Object.assign({}, root.expandedChips || {})
        if (on)
            next[id] = true
        else
            delete next[id]
        root.expandedChips = next
    }

    function toggleChipExpanded(id) {
        root.setChipExpanded(id, !root.isChipExpanded(id))
    }

    function chipMembers(chipId) {
        var chip = Layouts.chipEntry(root.barDoc.chips, chipId)
        return chip && chip.members ? chip.members : []
    }

    function flashHighlight(entryId) {
        root.highlightedEntry = entryId
        highlightClearTimer.restart()
    }

    function findEntryItem(entryId) {
        var groupNames = Layouts.groups("bar")
        for (var g = 0; g < groupNames.length; g++) {
            var gEntry = root.groupEntries[groupNames[g]]
            if (!gEntry || !gEntry.repeater)
                continue
            var rowsRep = gEntry.repeater
            for (var r = 0; r < rowsRep.count; r++) {
                var row = rowsRep.itemAt(r)
                if (!row)
                    continue
                if (row.modelData === entryId)
                    return row
                if (row.isChip && row.expanded) {
                    for (var m = 0; m < row.memberRepeater.count; m++) {
                        var mem = row.memberRepeater.itemAt(m)
                        if (mem && mem.modelData === entryId)
                            return mem
                    }
                }
            }
        }
        if (root.hiddenExpanded) {
            for (var h = 0; h < hiddenRepeater.count; h++) {
                var hid = hiddenRepeater.itemAt(h)
                if (hid && hid.modelData === entryId)
                    return hid
            }
        }
        return null
    }

    function scrollToEntry(entryId) {
        var item = root.findEntryItem(entryId)
        if (!item || scroller.height <= 0)
            return
        var pt = item.mapToItem(contentCol, 0, 0)
        var pad = VitrailTokens.gap("sm")
        var maxY = Math.max(0, contentCol.implicitHeight - scroller.height)
        if (pt.y < scroller.contentY + pad) {
            scroller.contentY = Math.max(0, pt.y - pad)
        } else if (pt.y + item.height > scroller.contentY + scroller.height - pad) {
            scroller.contentY = Math.max(0, Math.min(maxY, pt.y + item.height - scroller.height + pad))
        }
    }

    function clearAutoExpand() {
        autoExpandTimer.stop()
        root.autoExpandChipId = ""
    }

    function scheduleAutoExpand(chipId) {
        if (root.autoExpandChipId === chipId && autoExpandTimer.running)
            return
        root.autoExpandChipId = chipId
        autoExpandTimer.restart()
    }

    function beginDrag(id, fromHidden) {
        if (root.busy || !id)
            return
        root.dragId = id
        root.dragFromHidden = !!fromHidden
        root.dropTarget = null
        root.activePreviewItem = null
        root.clearAutoExpand()
    }

    function dragMovedPastThreshold(area, mouse, id, fromHidden) {
        if (!area.pressed)
            return
        if (!area.draggingMe) {
            var dx = mouse.x - area.pressX
            var dy = mouse.y - area.pressY
            if (Math.hypot(dx, dy) < 6)
                return
            area.draggingMe = true
            root.beginDrag(id, fromHidden)
        }
        var pt = area.mapToItem(root, mouse.x, mouse.y)
        root.updateDrag(pt.x, pt.y)
    }

    function hitTestDropTarget(drawerX, drawerY) {
        var inScroller = scroller.mapFromItem(root, drawerX, drawerY)
        if (inScroller.x < 0 || inScroller.x > scroller.width
                || inScroller.y < 0 || inScroller.y > scroller.height) {
            root.clearAutoExpand()
            return null
        }

        var groupNames = Layouts.groups("bar")
        for (var g = 0; g < groupNames.length; g++) {
            var groupName = groupNames[g]
            var gEntry = root.groupEntries[groupName]
            var grp = gEntry ? gEntry.section : null
            var rowsRep = gEntry ? gEntry.repeater : null
            if (!grp || !grp.visible || !rowsRep)
                continue
            var ptGrp = grp.mapFromItem(root, drawerX, drawerY)
            if (ptGrp.x < 0 || ptGrp.x > grp.width || ptGrp.y < 0 || ptGrp.y > grp.height)
                continue

            var orderGroup = root.barDoc.order[groupName] || []
            var hiddenList = root.barDoc.hidden || []
            var count = rowsRep.count

            if (count === 0) {
                root.clearAutoExpand()
                return {
                    kind: "group",
                    group: groupName,
                    visibleIndex: 0,
                    docIndex: DragDrop.documentIndex(orderGroup, hiddenList, 0)
                }
            }

            for (var r = 0; r < count; r++) {
                var row = rowsRep.itemAt(r)
                if (!row || !row.visible)
                    continue
                var card = row.rowCardItem
                var ptRow = card.mapFromItem(root, drawerX, drawerY)
                if (ptRow.y > card.height + VitrailTokens.popup.rowGap)
                    continue

                if (ptRow.y < 0 && r === 0) {
                    root.clearAutoExpand()
                    return {
                        kind: "group",
                        group: groupName,
                        visibleIndex: 0,
                        docIndex: DragDrop.documentIndex(orderGroup, hiddenList, 0)
                    }
                }

                if (row.isChip) {
                    var hdr = row.chipHeaderItem
                    var ptHdr = hdr.mapFromItem(root, drawerX, drawerY)
                    if (ptHdr.y <= hdr.height) {
                        var canJoin = DragDrop.target(root.barDoc, root.dragId, {
                            kind: "chip",
                            chip: row.chipId,
                            index: 0
                        }).valid
                        if (!row.expanded) {
                            if (canJoin && ptHdr.y >= hdr.height * 0.25 && ptHdr.y <= hdr.height * 0.75) {
                                root.scheduleAutoExpand(row.chipId)
                                return { kind: "chip", chip: row.chipId, index: row.members.length }
                            }
                            root.clearAutoExpand()
                            var vIdxCollapsed = DragDrop.insertion(r, ptHdr.y, hdr.height)
                            return {
                                kind: "group",
                                group: groupName,
                                visibleIndex: vIdxCollapsed,
                                docIndex: DragDrop.documentIndex(orderGroup, hiddenList, vIdxCollapsed)
                            }
                        }
                        root.clearAutoExpand()
                        if (canJoin && ptHdr.y >= hdr.height * 0.6)
                            return { kind: "chip", chip: row.chipId, index: 0 }
                        var vIdxExpanded = DragDrop.insertion(r, ptHdr.y, hdr.height)
                        return {
                            kind: "group",
                            group: groupName,
                            visibleIndex: vIdxExpanded,
                            docIndex: DragDrop.documentIndex(orderGroup, hiddenList, vIdxExpanded)
                        }
                    }

                    root.clearAutoExpand()
                    if (row.expanded) {
                        if (row.members.length === 0)
                            return { kind: "chip", chip: row.chipId, index: 0 }
                        for (var m = 0; m < row.memberRepeater.count; m++) {
                            var mem = row.memberRepeater.itemAt(m)
                            if (!mem || !mem.visible)
                                continue
                            var mCard = mem.memberCardItem
                            var ptMem = mCard.mapFromItem(root, drawerX, drawerY)
                            if (ptMem.y <= mCard.height + VitrailTokens.popup.rowGap) {
                                return {
                                    kind: "chip",
                                    chip: row.chipId,
                                    index: DragDrop.insertion(m, ptMem.y, mCard.height)
                                }
                            }
                        }
                        return { kind: "chip", chip: row.chipId, index: row.members.length }
                    }
                }

                root.clearAutoExpand()
                var vIdx = DragDrop.insertion(r, ptRow.y, card.height)
                return {
                    kind: "group",
                    group: groupName,
                    visibleIndex: vIdx,
                    docIndex: DragDrop.documentIndex(orderGroup, hiddenList, vIdx)
                }
            }

            root.clearAutoExpand()
            return {
                kind: "group",
                group: groupName,
                visibleIndex: count,
                docIndex: DragDrop.documentIndex(orderGroup, hiddenList, count)
            }
        }

        root.clearAutoExpand()
        return null
    }

    function updateDrag(drawerX, drawerY) {
        if (root.dragId === "")
            return
        root.dragPointerX = drawerX
        root.dragPointerY = drawerY

        if (root.dropTarget && root.dropTarget.valid
                && root.activePreviewItem && root.activePreviewItem.visible) {
            var inPrev = root.activePreviewItem.mapFromItem(root, drawerX, drawerY)
            if (inPrev.x >= 0 && inPrev.x <= root.activePreviewItem.width
                    && inPrev.y >= 0 && inPrev.y <= root.activePreviewItem.height) {
                return
            }
        }

        var raw = root.hitTestDropTarget(drawerX, drawerY)
        if (!raw) {
            root.dropTarget = null
            return
        }

        if (raw.kind === "chip") {
            var chipChecked = DragDrop.target(root.barDoc, root.dragId, {
                kind: "chip",
                chip: raw.chip,
                index: raw.index
            })
            root.dropTarget = chipChecked.valid
                ? {
                    valid: true,
                    kind: "chip",
                    group: "",
                    chip: raw.chip,
                    index: chipChecked.index,
                    visibleIndex: chipChecked.index,
                    docIndex: chipChecked.index,
                    reason: ""
                }
                : {
                    valid: false,
                    kind: "chip",
                    group: "",
                    chip: raw.chip,
                    index: raw.index,
                    visibleIndex: raw.index,
                    docIndex: raw.index,
                    reason: chipChecked.reason || "structural"
                }
            return
        }

        var groupChecked = DragDrop.target(root.barDoc, root.dragId, {
            kind: "group",
            group: raw.group,
            index: raw.docIndex
        })
        root.dropTarget = groupChecked.valid
            ? {
                valid: true,
                kind: "group",
                group: raw.group,
                chip: "",
                index: raw.visibleIndex,
                visibleIndex: raw.visibleIndex,
                docIndex: groupChecked.index,
                reason: ""
            }
            : {
                valid: false,
                kind: "group",
                group: raw.group,
                chip: "",
                index: raw.visibleIndex,
                visibleIndex: raw.visibleIndex,
                docIndex: raw.docIndex,
                reason: groupChecked.reason || "target"
            }
    }

    function finishDrag() {
        var id = root.dragId
        var fromHidden = root.dragFromHidden
        var place = root.dropTarget
        root.cancelDrag()
        if (id === "" || !place || !place.valid)
            return false
        var raw = place.kind === "chip"
                  ? { kind: "chip", chip: place.chip, index: place.index }
                  : { kind: "group", group: place.group, index: place.docIndex }
        var result = DragDrop.apply(root.barDoc, id, raw)
        if (result === null)
            return false
        if (fromHidden) {
            var nextHidden = (root.barDoc.hidden || []).filter(function (entry) {
                return entry !== id
            })
            root.commitBar({ hidden: nextHidden, order: result.order, chips: result.chips })
        } else {
            root.commitBar({ order: result.order, chips: result.chips })
        }
        return true
    }

    function cancelDrag() {
        root.clearAutoExpand()
        root.dragId = ""
        root.dragFromHidden = false
        root.dropTarget = null
        root.activePreviewItem = null
    }

    function addDivider() {
        var divId = Layouts.nextDividerId(root.barDoc.order)
        root.commitBar({ order: Layouts.addDivider(root.barDoc.order, "center", undefined, "bar") })
        root.flashHighlight(divId)
        Qt.callLater(function () { root.scrollToEntry(divId) })
    }

    function addChip() {
        var res = Layouts.newChip(root.barDoc.order, root.barDoc.chips, "end", "bar")
        root.commitBar({ order: res.order, chips: res.chips })
        root.setChipExpanded(res.id, true)
        root.flashHighlight("@" + res.id)
        Qt.callLater(function () { root.scrollToEntry("@" + res.id) })
    }

    function removeEntry(entry) {
        if (Layouts.isChipToken(entry)) {
            var chipId = Layouts.chipName(entry)
            var res = Layouts.removeChip(root.barDoc.order, root.barDoc.chips, chipId)
            root.setChipExpanded(chipId, false)
            root.commitBar({ order: res.order, chips: res.chips })
        } else if (Layouts.isDivider(entry)) {
            root.commitBar({ order: Layouts.removeDivider(root.barDoc.order, entry) })
        }
    }

    function entryFixed(entry) {
        return !Layouts.isChipToken(entry) && !Layouts.isDivider(entry) && Layouts.isFixed(entry, "bar")
    }

    function entryIcon(entry) {
        if (Layouts.isChipToken(entry))
            return "link"
        return Elements.icon(entry)
    }

    function entryLabel(entry) {
        if (Layouts.isChipToken(entry))
            return root.t("bar.editor.chip")
        var widget = Layouts.find(entry, "bar")
        return root.t(widget ? widget.labelKey : entry)
    }

    Timer {
        id: highlightClearTimer

        interval: VitrailTokens.duration("slow") * 4
        repeat: false
        onTriggered: root.highlightedEntry = ""
    }

    Timer {
        id: autoExpandTimer

        interval: 350
        repeat: false
        onTriggered: {
            if (root.dragId !== "" && root.autoExpandChipId !== "") {
                var cid = root.autoExpandChipId
                root.autoExpandChipId = ""
                root.setChipExpanded(cid, true)
                Qt.callLater(function () {
                    if (root.dragId !== "")
                        root.updateDrag(root.dragPointerX, root.dragPointerY)
                })
            }
        }
    }

    Timer {
        id: autoScrollTimer

        interval: 16
        repeat: true
        running: root.dragId !== "" && root.subTab === "elements"
        onTriggered: {
            if (scroller.contentHeight <= scroller.height)
                return
            var pt = scroller.mapFromItem(root, root.dragPointerX, root.dragPointerY)
            var zone = 44
            var delta = 0
            if (pt.y >= 0 && pt.y < zone)
                delta = -Math.max(2, Math.round((zone - pt.y) / 6))
            else if (pt.y > scroller.height - zone && pt.y <= scroller.height)
                delta = Math.max(2, Math.round((pt.y - (scroller.height - zone)) / 6))
            if (delta === 0)
                return
            var maxY = Math.max(0, contentCol.implicitHeight - scroller.height)
            var nextY = Math.max(0, Math.min(maxY, scroller.contentY + delta))
            if (nextY !== scroller.contentY) {
                scroller.contentY = nextY
                root.updateDrag(root.dragPointerX, root.dragPointerY)
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            id: header

            icon: "toolbar"
            title: root.t("desktop.edit.tab.bar")
            subtitle: root.monitorName !== "" ? root.monitorName : root.t("bar.editor.global")

            VitrailButton {
                objectName: "studioBarClose"
                variant: "plain"
                size: "sm"
                icon: "close"
                enabled: !root.busy
                onClicked: root.closeRequested()
            }
        }

        VitrailTabs {
            id: subTabs

            objectName: "studioBarSubTabs"
            Layout.fillWidth: true
            variant: "pills"
            stretch: true
            enabled: !root.busy
            tabs: [
                { key: "look", icon: "style", label: root.t("studio.bar.tab.look") },
                { key: "elements", icon: "widgets", label: root.t("desktop.edit.bar.elements") },
                { key: "options", icon: "tune", label: root.t("studio.bar.tab.options") }
            ]
            current: root.subTab
            onSelected: (key) => root.subTab = key
        }

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: root.dragId === ""
            clip: true

            ColumnLayout {
                id: contentCol

                width: scroller.width > 0 ? scroller.width : root.implicitWidth - 2 * VitrailTokens.gap("md")
                spacing: VitrailTokens.gap("sm")

                // --- SUBTAB: LOOK --------------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.subTab === "look"
                    spacing: VitrailTokens.gap("sm")

                    // 1. Position on this screen
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            fontWeight: "demibold"
                            opacity: 0.8
                            text: root.t("studio.bar.edgeScreen")
                        }

                        VitrailButton {
                            objectName: "studioBarEdgeReset"
                            visible: root.monitorName !== "" && root.edgeOverride !== ""
                            variant: "text"
                            size: "sm"
                            icon: "public"
                            text: root.t("studio.bar.followGlobal")
                            enabled: !root.busy
                            onClicked: root.clearEdgeOverride()
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: VitrailTokens.gap("sm")
                        rowSpacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: [
                                { key: "top", icon: "top_panel_open", label: root.t("bar.edge.top") },
                                { key: "bottom", icon: "bottom_panel_open", label: root.t("bar.edge.bottom") },
                                { key: "left", icon: "left_panel_open", label: root.t("bar.edge.left") },
                                { key: "right", icon: "right_panel_open", label: root.t("bar.edge.right") }
                            ]

                            delegate: Rectangle {
                                id: barEdgeTile

                                required property var modelData

                                readonly property bool active: root.effectiveEdge === barEdgeTile.modelData.key

                                objectName: "studioBarEdge-" + barEdgeTile.modelData.key
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 46
                                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                                color: barEdgeTile.active
                                       ? VitrailTokens.solid("primary", barEdgeHover.hovered
                                                                        ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                        : VitrailTokens.popup.cardActiveAlpha)
                                       : VitrailTokens.solid("foreground", barEdgeHover.hovered
                                                                           ? VitrailTokens.popup.cardHoverAlpha
                                                                           : VitrailTokens.popup.cardFillAlpha)
                                border.width: 1
                                border.color: barEdgeTile.active
                                              ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                              : (barEdgeHover.hovered
                                                 ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                                 : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                HoverHandler {
                                    id: barEdgeHover
                                    enabled: !root.busy
                                    cursorShape: Qt.PointingHandCursor
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: VitrailTokens.gap("sm")
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailIcon {
                                        icon: barEdgeTile.modelData.icon
                                        size: "sm"
                                        tone: barEdgeTile.active ? "primary" : "muted"
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "label"
                                        fontWeight: barEdgeTile.active ? "demibold" : "medium"
                                        elide: Text.ElideRight
                                        text: barEdgeTile.modelData.label
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !root.busy
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setEdge(barEdgeTile.modelData.key)
                                }
                            }
                        }
                    }

                    // 2. Attachment
                    VitrailText {
                        Layout.fillWidth: true
                        Layout.topMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        fontWeight: "demibold"
                        opacity: 0.8
                        text: root.t("bar.attachment")
                    }

                    VitrailSegmented {
                        objectName: "studioBarAttachment"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        enabled: !root.busy
                        options: [
                            { key: "docked", label: root.t("studio.bar.attachedEdge") },
                            { key: "floating", label: root.t("bar.attachment.floating") }
                        ]
                        current: root.styleParts.docked ? "docked" : "floating"
                        onSelected: (key) => root.choosePref("barStyle",
                            BarView.barStyleName(key === "docked", root.styleParts.distribution))
                    }

                    // 3. Distribution (2x2 visual M3E card grid)
                    VitrailText {
                        Layout.fillWidth: true
                        Layout.topMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        fontWeight: "demibold"
                        opacity: 0.8
                        text: root.t("bar.distribution")
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: VitrailTokens.gap("sm")
                        rowSpacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: [
                                { key: "full", label: root.t("bar.distribution.full") },
                                { key: "islands", label: root.t("studio.bar.dist.islands") },
                                { key: "centeredStrip", label: root.t("bar.distribution.centeredStrip") },
                                { key: "centeredIsland", label: root.t("studio.bar.dist.centeredIsland") }
                            ]

                            delegate: Rectangle {
                                id: distTile

                                required property var modelData

                                readonly property bool active: root.styleParts.distribution === distTile.modelData.key

                                objectName: "studioBarDist-" + distTile.modelData.key
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 62
                                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                                color: distTile.active
                                       ? VitrailTokens.solid("primary", distHover.hovered
                                                                        ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                        : VitrailTokens.popup.cardActiveAlpha)
                                       : VitrailTokens.solid("foreground", distHover.hovered
                                                                           ? VitrailTokens.popup.cardHoverAlpha
                                                                           : VitrailTokens.popup.cardFillAlpha)
                                border.width: 1
                                border.color: distTile.active
                                              ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                              : (distHover.hovered
                                                 ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                                 : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                HoverHandler {
                                    id: distHover
                                    enabled: !root.busy
                                    cursorShape: Qt.PointingHandCursor
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: VitrailTokens.gap("xs")
                                    spacing: 4

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: Math.max(4, Math.round(VitrailTokens.radius * 0.45))
                                        color: VitrailTokens.solid("surfaceHigh", 0.72)
                                        border.width: 1
                                        border.color: VitrailTokens.solid("foreground", 0.10)

                                        // Full strip
                                        Rectangle {
                                            visible: distTile.modelData.key === "full"
                                                     || distTile.modelData.key === "centeredStrip"
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 4
                                            height: 8
                                            radius: 4
                                            color: distTile.active
                                                   ? VitrailTokens.solid("primary", 0.35)
                                                   : VitrailTokens.solid("foreground", 0.18)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 4
                                                anchors.rightMargin: 4

                                                Rectangle {
                                                    width: distTile.modelData.key === "full" ? 14 : 6
                                                    height: 4
                                                    radius: 2
                                                    Layout.alignment: distTile.modelData.key === "centeredStrip"
                                                                      ? Qt.AlignHCenter : Qt.AlignLeft
                                                    color: distTile.active
                                                           ? VitrailTokens.color("primary")
                                                           : VitrailTokens.solid("foreground", 0.45)
                                                }

                                                Item {
                                                    Layout.fillWidth: distTile.modelData.key === "full"
                                                    visible: distTile.modelData.key === "full"
                                                }

                                                Rectangle {
                                                    width: 12
                                                    height: 4
                                                    radius: 2
                                                    color: distTile.active
                                                           ? VitrailTokens.color("primary")
                                                           : VitrailTokens.solid("foreground", 0.45)
                                                }

                                                Item {
                                                    Layout.fillWidth: distTile.modelData.key === "full"
                                                    visible: distTile.modelData.key === "full"
                                                }

                                                Rectangle {
                                                    width: distTile.modelData.key === "full" ? 14 : 6
                                                    height: 4
                                                    radius: 2
                                                    color: distTile.active
                                                           ? VitrailTokens.color("primary")
                                                           : VitrailTokens.solid("foreground", 0.45)
                                                }
                                            }
                                        }

                                        // Separate islands
                                        RowLayout {
                                            visible: distTile.modelData.key === "islands"
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 4
                                            height: 8
                                            spacing: 4

                                            Rectangle {
                                                Layout.fillWidth: true
                                                height: 8
                                                radius: 4
                                                color: distTile.active
                                                       ? VitrailTokens.color("primary")
                                                       : VitrailTokens.solid("foreground", 0.38)
                                            }
                                            Rectangle {
                                                Layout.fillWidth: true
                                                height: 8
                                                radius: 4
                                                color: distTile.active
                                                       ? VitrailTokens.color("primary")
                                                       : VitrailTokens.solid("foreground", 0.38)
                                            }
                                            Rectangle {
                                                Layout.fillWidth: true
                                                height: 8
                                                radius: 4
                                                color: distTile.active
                                                       ? VitrailTokens.color("primary")
                                                       : VitrailTokens.solid("foreground", 0.38)
                                            }
                                        }

                                        // Single centered island
                                        Rectangle {
                                            visible: distTile.modelData.key === "centeredIsland"
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.top: parent.top
                                            anchors.topMargin: 4
                                            width: parent.width * 0.54
                                            height: 8
                                            radius: 4
                                            color: distTile.active
                                                   ? VitrailTokens.color("primary")
                                                   : VitrailTokens.solid("foreground", 0.38)
                                        }
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        variant: "label"
                                        fontWeight: distTile.active ? "demibold" : "medium"
                                        elide: Text.ElideRight
                                        text: distTile.modelData.label
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !root.busy
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.choosePref("barStyle",
                                        BarView.barStyleName(root.styleParts.docked, distTile.modelData.key))
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    // 4. Density, Size, Opacity, Hide fullscreen, Screens
                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        fontWeight: "demibold"
                        opacity: 0.8
                        text: root.t("bar.editor.density")
                    }

                    VitrailSegmented {
                        objectName: "studioBarDensitySeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        enabled: !root.busy
                        options: [
                            { key: "comfortable", icon: "density_medium", label: root.t("bar.editor.density.comfortable") },
                            { key: "compact", icon: "density_small", label: root.t("bar.editor.density.compact") }
                        ]
                        current: root.barDoc.density
                        onSelected: (key) => root.commitBar({ density: key })
                    }

                    VitrailSlider {
                        objectName: "studioBarSizeSlider"
                        Layout.fillWidth: true
                        size: "sm"
                        enabled: !root.busy
                        label: root.t("bar.size")
                        suffix: " px"
                        from: VitrailTokens.ranges.bar.min
                        to: VitrailTokens.ranges.bar.max
                        stepSize: VitrailTokens.ranges.bar.step
                        value: root.barSize
                        onMoved: (value) => root.choosePref("barSize", Math.round(value))
                    }

                    PopupCard {
                        icon: "opacity"
                        active: root.opacityFollow
                        title: root.t("bar.opacity.follow")

                        trailing: VitrailSwitch {
                            objectName: "studioBarOpacityFollowSwitch"
                            enabled: !root.busy
                            checked: root.opacityFollow
                            onToggled: (value) => root.choosePref("barOpacityFollow", value)
                        }
                    }

                    VitrailSlider {
                        objectName: "studioBarOpacitySlider"
                        Layout.fillWidth: true
                        size: "sm"
                        visible: !root.opacityFollow
                        enabled: !root.busy
                        label: root.t("bar.opacity.value")
                        suffix: "%"
                        from: Math.round(VitrailTokens.ranges.opacity.min * 100)
                        to: Math.round(VitrailTokens.ranges.opacity.max * 100)
                        stepSize: Math.round(VitrailTokens.ranges.opacity.step * 100)
                        value: Math.round(root.barOpacity * 100)
                        onMoved: (value) => root.choosePref("barOpacity", Math.round(value) / 100)
                    }

                    PopupCard {
                        icon: "fullscreen"
                        active: root.barDoc.hideFullscreen
                        title: root.t("bar.editor.fullscreen")

                        trailing: VitrailSwitch {
                            objectName: "studioBarFullscreenSwitch"
                            enabled: !root.busy
                            checked: root.barDoc.hideFullscreen
                            onToggled: (value) => root.commitBar({ hideFullscreen: value })
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        fontWeight: "demibold"
                        opacity: 0.8
                        text: root.t("bar.screens")
                    }

                    VitrailSegmented {
                        objectName: "studioBarScreensSeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        enabled: !root.busy
                        options: [
                            { key: "primary", icon: "monitor", label: root.t("bar.screens.primary") },
                            { key: "all", icon: "devices", label: root.t("bar.screens.all") }
                        ]
                        current: root.barScreens
                        onSelected: (key) => root.choosePref("barScreens", key)
                    }
                }

                // --- SUBTAB: ELEMENTS ----------------------------------------
                ColumnLayout {
                    id: elementsCol

                    Layout.fillWidth: true
                    visible: root.subTab === "elements"
                    spacing: VitrailTokens.gap("sm")

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailButton {
                            objectName: "studioBarAddDividerBtn"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            variant: "tonal"
                            size: "sm"
                            icon: "horizontal_rule"
                            text: root.t("bar.editor.divider.add")
                            enabled: !root.busy
                            onClicked: root.addDivider()
                        }

                        VitrailButton {
                            objectName: "studioBarAddChipBtn"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            variant: "tonal"
                            size: "sm"
                            icon: "link"
                            text: root.t("bar.editor.chip.add")
                            enabled: !root.busy
                            onClicked: root.addChip()
                        }
                    }

                    Repeater {
                        id: groupsRepeater

                        model: Layouts.groups("bar")

                        delegate: ColumnLayout {
                            id: groupSection

                            required property string modelData

                            readonly property var activeItems: DragDrop.activeEntries(
                                root.barDoc.order[groupSection.modelData] || [],
                                root.barDoc.hidden || [])
                            readonly property alias rowsRepeater: groupRowsRepeater

                            Layout.fillWidth: true
                            spacing: VitrailTokens.popup.rowGap

                            Component.onCompleted: {
                                var next = Object.assign({}, root.groupEntries)
                                next[groupSection.modelData] = { section: groupSection, repeater: groupRowsRepeater }
                                root.groupEntries = next
                            }
                            Component.onDestruction: {
                                if (root.groupEntries[groupSection.modelData]
                                        && root.groupEntries[groupSection.modelData].section === groupSection) {
                                    var next = Object.assign({}, root.groupEntries)
                                    delete next[groupSection.modelData]
                                    root.groupEntries = next
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                Layout.topMargin: VitrailTokens.gap("xs")
                                variant: "label"
                                fontWeight: "demibold"
                                color: VitrailTokens.color("primary")
                                text: root.t("bar.editor.group." + groupSection.modelData)
                            }

                            Repeater {
                                id: groupRowsRepeater

                                model: groupSection.activeItems

                                delegate: ColumnLayout {
                                    id: elementWrapper

                                    required property string modelData
                                    required property int index

                                    readonly property bool isChip: Layouts.isChipToken(elementWrapper.modelData)
                                    readonly property bool isDivider: Layouts.isDivider(elementWrapper.modelData)
                                    readonly property bool isFixed: root.entryFixed(elementWrapper.modelData)
                                    readonly property string chipId: elementWrapper.isChip
                                                                     ? Layouts.chipName(elementWrapper.modelData) : ""
                                    readonly property bool expanded: elementWrapper.isChip
                                                                     && root.isChipExpanded(elementWrapper.chipId)
                                    readonly property var members: elementWrapper.isChip
                                                                   ? root.chipMembers(elementWrapper.chipId) : []
                                    readonly property bool hasSettings: !elementWrapper.isChip
                                                                        && !elementWrapper.isDivider
                                                                        && ElementsRegistry.has(elementWrapper.modelData)
                                    readonly property bool isFirst: elementWrapper.index === 0
                                    readonly property bool isLast: elementWrapper.index === groupSection.activeItems.length - 1
                                    readonly property bool isDraggingMe: root.dragId === elementWrapper.modelData
                                    readonly property bool isHighlighted: root.highlightedEntry === elementWrapper.modelData
                                    readonly property bool isPreviewBefore: root.dropTarget !== null
                                                                            && root.dropTarget.valid
                                                                            && root.dropTarget.kind === "group"
                                                                            && root.dropTarget.group === groupSection.modelData
                                                                            && root.dropTarget.visibleIndex === elementWrapper.index
                                    readonly property bool isCollapsedChipHover: elementWrapper.isChip
                                                                                 && !elementWrapper.expanded
                                                                                 && root.dropTarget !== null
                                                                                 && root.dropTarget.valid
                                                                                 && root.dropTarget.kind === "chip"
                                                                                 && root.dropTarget.chip === elementWrapper.chipId
                                    readonly property alias rowCardItem: elementCard
                                    readonly property alias chipHeaderItem: chipHeader
                                    readonly property alias memberRepeater: chipMemberRepeater

                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.popup.rowGap

                                    Rectangle {
                                        id: preGroupPreview

                                        objectName: visible ? "studioBarDropPreview" : ""
                                        visible: elementWrapper.isPreviewBefore
                                        Layout.fillWidth: true
                                        implicitHeight: VitrailTokens.popup.rowHeight - 4
                                        radius: VitrailTokens.popup.rowRadiusOuter
                                        color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                        border.width: 1
                                        border.color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                                        onVisibleChanged: {
                                            if (visible)
                                                root.activePreviewItem = preGroupPreview
                                            else if (root.activePreviewItem === preGroupPreview)
                                                root.activePreviewItem = null
                                        }
                                        Component.onDestruction: {
                                            if (root.activePreviewItem === preGroupPreview)
                                                root.activePreviewItem = null
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: VitrailTokens.gap("sm")
                                            anchors.rightMargin: VitrailTokens.gap("sm")
                                            spacing: VitrailTokens.gap("xs")

                                            VitrailIcon {
                                                icon: root.dragId !== "" ? root.entryIcon(root.dragId) : "widgets"
                                                pixelSize: VitrailTokens.popup.rowIcon
                                                tone: "primary"
                                            }

                                            VitrailText {
                                                Layout.fillWidth: true
                                                variant: "label"
                                                fontWeight: "demibold"
                                                color: VitrailTokens.color("primary")
                                                elide: Text.ElideRight
                                                text: root.dragId !== "" ? root.entryLabel(root.dragId) : ""
                                            }
                                        }
                                    }

                                    Rectangle {
                                        id: elementCard

                                        objectName: elementWrapper.isChip ? "" : ("studioBarElementRow-" + elementWrapper.modelData)
                                        Layout.fillWidth: true
                                        implicitHeight: elementWrapper.isChip
                                                        ? chipCardCol.implicitHeight
                                                        : VitrailTokens.popup.rowHeight
                                        topLeftRadius: (elementWrapper.isChip || elementWrapper.isFirst)
                                                       ? VitrailTokens.popup.rowRadiusOuter
                                                       : VitrailTokens.popup.rowRadiusInner
                                        topRightRadius: (elementWrapper.isChip || elementWrapper.isFirst)
                                                        ? VitrailTokens.popup.rowRadiusOuter
                                                        : VitrailTokens.popup.rowRadiusInner
                                        bottomLeftRadius: (elementWrapper.isChip || elementWrapper.isLast)
                                                          ? VitrailTokens.popup.rowRadiusOuter
                                                          : VitrailTokens.popup.rowRadiusInner
                                        bottomRightRadius: (elementWrapper.isChip || elementWrapper.isLast)
                                                           ? VitrailTokens.popup.rowRadiusOuter
                                                           : VitrailTokens.popup.rowRadiusInner
                                        opacity: elementWrapper.isDraggingMe ? 0.35 : 1.0
                                        color: (elementWrapper.isHighlighted || elementWrapper.isCollapsedChipHover)
                                               ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                               : VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                                        border.width: 1
                                        border.color: (elementWrapper.isHighlighted || elementWrapper.isCollapsedChipHover)
                                                      ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                                      : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                        // Standard / Divider row
                                        Item {
                                            anchors.fill: parent
                                            visible: !elementWrapper.isChip

                                            MouseArea {
                                                id: rowDragArea

                                                anchors.fill: parent
                                                enabled: !root.busy && !elementWrapper.isChip
                                                preventStealing: true
                                                acceptedButtons: Qt.LeftButton
                                                cursorShape: elementWrapper.isDraggingMe ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                                                property real pressX: 0
                                                property real pressY: 0
                                                property bool draggingMe: false

                                                onPressed: (mouse) => {
                                                    rowDragArea.pressX = mouse.x
                                                    rowDragArea.pressY = mouse.y
                                                    rowDragArea.draggingMe = false
                                                }
                                                onPositionChanged: (mouse) => root.dragMovedPastThreshold(
                                                    rowDragArea, mouse, elementWrapper.modelData, false)
                                                onReleased: {
                                                    if (rowDragArea.draggingMe) {
                                                        rowDragArea.draggingMe = false
                                                        root.finishDrag()
                                                    }
                                                }
                                                onCanceled: {
                                                    if (rowDragArea.draggingMe) {
                                                        rowDragArea.draggingMe = false
                                                        root.cancelDrag()
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: VitrailTokens.gap("sm")
                                                anchors.rightMargin: VitrailTokens.gap("xs")
                                                spacing: 2

                                                VitrailIcon {
                                                    icon: root.entryIcon(elementWrapper.modelData)
                                                    pixelSize: VitrailTokens.popup.rowIcon
                                                    tone: "primary"
                                                }

                                                VitrailText {
                                                    Layout.fillWidth: true
                                                    Layout.leftMargin: VitrailTokens.gap("xs")
                                                    variant: "label"
                                                    fontWeight: "medium"
                                                    elide: Text.ElideRight
                                                    text: root.entryLabel(elementWrapper.modelData)
                                                }

                                                VitrailButton {
                                                    objectName: "studioBarElementGear-" + elementWrapper.modelData
                                                    visible: elementWrapper.hasSettings
                                                    variant: "text"
                                                    size: "sm"
                                                    icon: "settings"
                                                    enabled: !root.busy
                                                    onClicked: root.configureElementRequested(elementWrapper.modelData)
                                                }

                                                VitrailButton {
                                                    objectName: "studioBarElementToggle-" + elementWrapper.modelData
                                                    visible: !elementWrapper.isChip
                                                    variant: "text"
                                                    tone: "primary"
                                                    size: "sm"
                                                    icon: "visibility"
                                                    enabled: !root.busy
                                                    onClicked: root.toggleElement(elementWrapper.modelData)
                                                }

                                                VitrailButton {
                                                    objectName: "studioBarElementRemove-" + elementWrapper.modelData
                                                    visible: elementWrapper.isDivider
                                                    variant: "text"
                                                    tone: "error"
                                                    size: "sm"
                                                    icon: "delete"
                                                    enabled: !root.busy
                                                    onClicked: root.removeEntry(elementWrapper.modelData)
                                                }
                                            }
                                        }

                                        // Collapsible Chip Card
                                        ColumnLayout {
                                            id: chipCardCol

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            visible: elementWrapper.isChip
                                            spacing: 0

                                            Item {
                                                id: chipHeader

                                                objectName: elementWrapper.isChip ? ("studioBarElementRow-" + elementWrapper.modelData) : ""
                                                Layout.fillWidth: true
                                                implicitHeight: VitrailTokens.popup.rowHeight

                                                MouseArea {
                                                    id: chipDragArea

                                                    anchors.fill: parent
                                                    enabled: !root.busy && elementWrapper.isChip
                                                    preventStealing: true
                                                    acceptedButtons: Qt.LeftButton
                                                    cursorShape: elementWrapper.isDraggingMe ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                                                    property real pressX: 0
                                                    property real pressY: 0
                                                    property bool draggingMe: false

                                                    onPressed: (mouse) => {
                                                        chipDragArea.pressX = mouse.x
                                                        chipDragArea.pressY = mouse.y
                                                        chipDragArea.draggingMe = false
                                                    }
                                                    onPositionChanged: (mouse) => root.dragMovedPastThreshold(
                                                        chipDragArea, mouse, elementWrapper.modelData, false)
                                                    onReleased: {
                                                        if (chipDragArea.draggingMe) {
                                                            chipDragArea.draggingMe = false
                                                            root.finishDrag()
                                                        } else {
                                                            root.toggleChipExpanded(elementWrapper.chipId)
                                                        }
                                                    }
                                                    onCanceled: {
                                                        if (chipDragArea.draggingMe) {
                                                            chipDragArea.draggingMe = false
                                                            root.cancelDrag()
                                                        }
                                                    }
                                                }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: VitrailTokens.gap("sm")
                                                    anchors.rightMargin: VitrailTokens.gap("xs")
                                                    spacing: VitrailTokens.gap("xs")

                                                    VitrailIcon {
                                                        icon: "link"
                                                        pixelSize: VitrailTokens.popup.rowIcon
                                                        tone: "primary"
                                                    }

                                                    VitrailText {
                                                        Layout.fillWidth: true
                                                        variant: "label"
                                                        fontWeight: "demibold"
                                                        elide: Text.ElideRight
                                                        text: root.t("bar.editor.chip")
                                                    }

                                                    Rectangle {
                                                        implicitWidth: Math.max(VitrailTokens.popup.pillHeight,
                                                                                chipCountText.implicitWidth + 2 * VitrailTokens.popup.pillPadX)
                                                        implicitHeight: VitrailTokens.popup.pillHeight
                                                        radius: height / 2
                                                        color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)

                                                        VitrailText {
                                                            id: chipCountText

                                                            anchors.centerIn: parent
                                                            variant: "label"
                                                            fontWeight: "demibold"
                                                            color: VitrailTokens.color("primary")
                                                            text: String(elementWrapper.members.length)
                                                        }
                                                    }

                                                    VitrailButton {
                                                        objectName: elementWrapper.isChip ? ("studioBarChipExpand-" + elementWrapper.chipId) : ""
                                                        variant: "text"
                                                        size: "sm"
                                                        icon: "expand_more"
                                                        enabled: !root.busy
                                                        rotation: elementWrapper.expanded ? 180 : 0
                                                        onClicked: root.toggleChipExpanded(elementWrapper.chipId)

                                                        Behavior on rotation {
                                                            NumberAnimation {
                                                                duration: VitrailTokens.duration("fast")
                                                                easing.type: Easing.OutCubic
                                                            }
                                                        }
                                                    }

                                                    VitrailButton {
                                                        objectName: elementWrapper.isChip ? ("studioBarElementRemove-" + elementWrapper.modelData) : ""
                                                        variant: "text"
                                                        tone: "error"
                                                        size: "sm"
                                                        icon: "delete"
                                                        enabled: !root.busy
                                                        onClicked: root.removeEntry(elementWrapper.modelData)
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                id: collapsedChipPreview

                                                objectName: visible ? "studioBarDropPreview" : ""
                                                visible: elementWrapper.isCollapsedChipHover
                                                Layout.fillWidth: true
                                                Layout.leftMargin: VitrailTokens.gap("sm")
                                                Layout.rightMargin: VitrailTokens.gap("sm")
                                                Layout.bottomMargin: VitrailTokens.gap("xs")
                                                implicitHeight: VitrailTokens.popup.rowHeight - 6
                                                radius: VitrailTokens.popup.rowRadiusInner
                                                color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                                border.width: 1
                                                border.color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                                                onVisibleChanged: {
                                                    if (visible)
                                                        root.activePreviewItem = collapsedChipPreview
                                                    else if (root.activePreviewItem === collapsedChipPreview)
                                                        root.activePreviewItem = null
                                                }
                                                Component.onDestruction: {
                                                    if (root.activePreviewItem === collapsedChipPreview)
                                                        root.activePreviewItem = null
                                                }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: VitrailTokens.gap("sm")
                                                    anchors.rightMargin: VitrailTokens.gap("sm")
                                                    spacing: VitrailTokens.gap("xs")

                                                    VitrailIcon {
                                                        icon: root.dragId !== "" ? root.entryIcon(root.dragId) : "widgets"
                                                        pixelSize: VitrailTokens.popup.rowIcon
                                                        tone: "primary"
                                                    }

                                                    VitrailText {
                                                        Layout.fillWidth: true
                                                        variant: "label"
                                                        fontWeight: "demibold"
                                                        color: VitrailTokens.color("primary")
                                                        elide: Text.ElideRight
                                                        text: root.dragId !== "" ? root.entryLabel(root.dragId) : ""
                                                    }
                                                }
                                            }

                                            ColumnLayout {
                                                id: chipBody

                                                objectName: elementWrapper.isChip ? ("studioBarChipBody-" + elementWrapper.chipId) : ""
                                                visible: elementWrapper.expanded
                                                Layout.fillWidth: true
                                                Layout.leftMargin: VitrailTokens.gap("sm")
                                                Layout.rightMargin: VitrailTokens.gap("sm")
                                                Layout.bottomMargin: VitrailTokens.gap("sm")
                                                spacing: VitrailTokens.popup.rowGap

                                                Repeater {
                                                    id: chipMemberRepeater

                                                    model: elementWrapper.members

                                                    delegate: ColumnLayout {
                                                        id: memberWrapper

                                                        required property string modelData
                                                        required property int index

                                                        readonly property bool shown: root.barDoc.hidden.indexOf(memberWrapper.modelData) < 0
                                                        readonly property bool hasSettings: ElementsRegistry.has(memberWrapper.modelData)
                                                        readonly property bool isDraggingMe: root.dragId === memberWrapper.modelData
                                                        readonly property bool isPreviewBefore: root.dropTarget !== null
                                                                                                && root.dropTarget.valid
                                                                                                && root.dropTarget.kind === "chip"
                                                                                                && root.dropTarget.chip === elementWrapper.chipId
                                                                                                && root.dropTarget.index === memberWrapper.index
                                                        readonly property alias memberCardItem: memberCard

                                                        Layout.fillWidth: true
                                                        spacing: VitrailTokens.popup.rowGap

                                                        Rectangle {
                                                            id: memPrePreview

                                                            objectName: visible ? "studioBarDropPreview" : ""
                                                            visible: memberWrapper.isPreviewBefore
                                                            Layout.fillWidth: true
                                                            implicitHeight: VitrailTokens.popup.rowHeight - 6
                                                            radius: VitrailTokens.popup.rowRadiusInner
                                                            color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                                            border.width: 1
                                                            border.color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                                                            onVisibleChanged: {
                                                                if (visible)
                                                                    root.activePreviewItem = memPrePreview
                                                                else if (root.activePreviewItem === memPrePreview)
                                                                    root.activePreviewItem = null
                                                            }
                                                            Component.onDestruction: {
                                                                if (root.activePreviewItem === memPrePreview)
                                                                    root.activePreviewItem = null
                                                            }

                                                            RowLayout {
                                                                anchors.fill: parent
                                                                anchors.leftMargin: VitrailTokens.gap("sm")
                                                                anchors.rightMargin: VitrailTokens.gap("sm")
                                                                spacing: VitrailTokens.gap("xs")

                                                                VitrailIcon {
                                                                    icon: root.dragId !== "" ? root.entryIcon(root.dragId) : "widgets"
                                                                    pixelSize: VitrailTokens.popup.rowIcon
                                                                    tone: "primary"
                                                                }

                                                                VitrailText {
                                                                    Layout.fillWidth: true
                                                                    variant: "label"
                                                                    fontWeight: "demibold"
                                                                    color: VitrailTokens.color("primary")
                                                                    elide: Text.ElideRight
                                                                    text: root.dragId !== "" ? root.entryLabel(root.dragId) : ""
                                                                }
                                                            }
                                                        }

                                                        Rectangle {
                                                            id: memberCard

                                                            objectName: "studioBarChipMember-" + memberWrapper.modelData
                                                            Layout.fillWidth: true
                                                            implicitHeight: VitrailTokens.popup.rowHeight - 4
                                                            radius: VitrailTokens.popup.rowRadiusInner
                                                            opacity: memberWrapper.isDraggingMe ? 0.35 : 1.0
                                                            color: VitrailTokens.solid("surfaceHigh",
                                                                                       memberWrapper.shown
                                                                                       ? VitrailTokens.popup.cardHoverAlpha * 4
                                                                                       : VitrailTokens.popup.badgeInactiveAlpha * 2)
                                                            border.width: 1
                                                            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                                            MouseArea {
                                                                id: memDragArea

                                                                anchors.fill: parent
                                                                enabled: !root.busy
                                                                preventStealing: true
                                                                acceptedButtons: Qt.LeftButton
                                                                cursorShape: memberWrapper.isDraggingMe ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                                                                property real pressX: 0
                                                                property real pressY: 0
                                                                property bool draggingMe: false

                                                                onPressed: (mouse) => {
                                                                    memDragArea.pressX = mouse.x
                                                                    memDragArea.pressY = mouse.y
                                                                    memDragArea.draggingMe = false
                                                                }
                                                                onPositionChanged: (mouse) => root.dragMovedPastThreshold(
                                                                    memDragArea, mouse, memberWrapper.modelData, false)
                                                                onReleased: {
                                                                    if (memDragArea.draggingMe) {
                                                                        memDragArea.draggingMe = false
                                                                        root.finishDrag()
                                                                    }
                                                                }
                                                                onCanceled: {
                                                                    if (memDragArea.draggingMe) {
                                                                        memDragArea.draggingMe = false
                                                                        root.cancelDrag()
                                                                    }
                                                                }
                                                            }

                                                            RowLayout {
                                                                anchors.fill: parent
                                                                anchors.leftMargin: VitrailTokens.gap("sm")
                                                                anchors.rightMargin: VitrailTokens.gap("xs")
                                                                spacing: 2

                                                                VitrailIcon {
                                                                    icon: root.entryIcon(memberWrapper.modelData)
                                                                    pixelSize: VitrailTokens.popup.rowIcon
                                                                    tone: memberWrapper.shown ? "primary" : "muted"
                                                                }

                                                                VitrailText {
                                                                    Layout.fillWidth: true
                                                                    Layout.leftMargin: VitrailTokens.gap("xs")
                                                                    variant: "label"
                                                                    fontWeight: "medium"
                                                                    opacity: memberWrapper.shown ? 1 : 0.55
                                                                    elide: Text.ElideRight
                                                                    text: root.entryLabel(memberWrapper.modelData)
                                                                }

                                                                VitrailButton {
                                                                    objectName: "studioBarElementGear-" + memberWrapper.modelData
                                                                    visible: memberWrapper.hasSettings
                                                                    variant: "text"
                                                                    size: "sm"
                                                                    icon: "settings"
                                                                    enabled: !root.busy
                                                                    onClicked: root.configureElementRequested(memberWrapper.modelData)
                                                                }

                                                                VitrailButton {
                                                                    objectName: "studioBarElementToggle-" + memberWrapper.modelData
                                                                    variant: "text"
                                                                    tone: memberWrapper.shown ? "primary" : "secondary"
                                                                    size: "sm"
                                                                    icon: memberWrapper.shown ? "visibility" : "visibility_off"
                                                                    enabled: !root.busy
                                                                    onClicked: root.toggleElement(memberWrapper.modelData)
                                                                }
                                                            }
                                                        }
                                                    }
                                                }

                                                Rectangle {
                                                    id: memEndPreview

                                                    readonly property bool active: elementWrapper.expanded
                                                                                   && root.dropTarget !== null
                                                                                   && root.dropTarget.valid
                                                                                   && root.dropTarget.kind === "chip"
                                                                                   && root.dropTarget.chip === elementWrapper.chipId
                                                                                   && root.dropTarget.index === elementWrapper.members.length

                                                    objectName: visible ? "studioBarDropPreview" : ""
                                                    visible: memEndPreview.active
                                                    Layout.fillWidth: true
                                                    implicitHeight: VitrailTokens.popup.rowHeight - 6
                                                    radius: VitrailTokens.popup.rowRadiusInner
                                                    color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                                    border.width: 1
                                                    border.color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                                                    onVisibleChanged: {
                                                        if (visible)
                                                            root.activePreviewItem = memEndPreview
                                                        else if (root.activePreviewItem === memEndPreview)
                                                            root.activePreviewItem = null
                                                    }
                                                    Component.onDestruction: {
                                                        if (root.activePreviewItem === memEndPreview)
                                                            root.activePreviewItem = null
                                                    }

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: VitrailTokens.gap("sm")
                                                        anchors.rightMargin: VitrailTokens.gap("sm")
                                                        spacing: VitrailTokens.gap("xs")

                                                        VitrailIcon {
                                                            icon: root.dragId !== "" ? root.entryIcon(root.dragId) : "widgets"
                                                            pixelSize: VitrailTokens.popup.rowIcon
                                                            tone: "primary"
                                                        }

                                                        VitrailText {
                                                            Layout.fillWidth: true
                                                            variant: "label"
                                                            fontWeight: "demibold"
                                                            color: VitrailTokens.color("primary")
                                                            elide: Text.ElideRight
                                                            text: root.dragId !== "" ? root.entryLabel(root.dragId) : ""
                                                        }
                                                    }
                                                }

                                                Rectangle {
                                                    id: chipEmptyZone

                                                    readonly property bool hoveredTarget: root.dropTarget !== null
                                                                                          && root.dropTarget.valid
                                                                                          && root.dropTarget.kind === "chip"
                                                                                          && root.dropTarget.chip === elementWrapper.chipId

                                                    objectName: elementWrapper.isChip ? ("studioBarChipEmpty-" + elementWrapper.chipId) : ""
                                                    visible: elementWrapper.members.length === 0
                                                    Layout.fillWidth: true
                                                    implicitHeight: VitrailTokens.popup.rowHeight - 4
                                                    radius: VitrailTokens.popup.rowRadiusInner
                                                    color: chipEmptyZone.hoveredTarget
                                                           ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                                           : VitrailTokens.solid("foreground", VitrailTokens.popup.badgeInactiveAlpha * 0.6)
                                                    border.width: 1
                                                    border.color: chipEmptyZone.hoveredTarget
                                                                  ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                                                  : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                                    VitrailText {
                                                        anchors.centerIn: parent
                                                        variant: "label"
                                                        color: chipEmptyZone.hoveredTarget
                                                               ? VitrailTokens.color("primary")
                                                               : VitrailTokens.color("muted")
                                                        text: root.t("bar.editor.chip.dropHint")
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                id: groupEndPreview

                                readonly property bool active: root.dropTarget !== null
                                                               && root.dropTarget.valid
                                                               && root.dropTarget.kind === "group"
                                                               && root.dropTarget.group === groupSection.modelData
                                                               && root.dropTarget.visibleIndex === groupSection.activeItems.length

                                objectName: visible ? "studioBarDropPreview" : ""
                                visible: groupEndPreview.active
                                Layout.fillWidth: true
                                implicitHeight: VitrailTokens.popup.rowHeight - 4
                                radius: VitrailTokens.popup.rowRadiusOuter
                                color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                border.width: 1
                                border.color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                                onVisibleChanged: {
                                    if (visible)
                                        root.activePreviewItem = groupEndPreview
                                    else if (root.activePreviewItem === groupEndPreview)
                                        root.activePreviewItem = null
                                }
                                Component.onDestruction: {
                                    if (root.activePreviewItem === groupEndPreview)
                                        root.activePreviewItem = null
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: VitrailTokens.gap("sm")
                                    anchors.rightMargin: VitrailTokens.gap("sm")
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailIcon {
                                        icon: root.dragId !== "" ? root.entryIcon(root.dragId) : "widgets"
                                        pixelSize: VitrailTokens.popup.rowIcon
                                        tone: "primary"
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "label"
                                        fontWeight: "demibold"
                                        color: VitrailTokens.color("primary")
                                        elide: Text.ElideRight
                                        text: root.dragId !== "" ? root.entryLabel(root.dragId) : ""
                                    }
                                }
                            }

                            Rectangle {
                                id: groupEmptyBox

                                readonly property bool hoveredTarget: root.dropTarget !== null
                                                                      && root.dropTarget.valid
                                                                      && root.dropTarget.kind === "group"
                                                                      && root.dropTarget.group === groupSection.modelData

                                objectName: "studioBarGroupEmpty-" + groupSection.modelData
                                visible: groupSection.activeItems.length === 0 && !groupEndPreview.visible
                                Layout.fillWidth: true
                                implicitHeight: VitrailTokens.popup.rowHeight - 4
                                radius: VitrailTokens.popup.rowRadiusOuter
                                color: groupEmptyBox.hoveredTarget
                                       ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha)
                                       : VitrailTokens.solid("foreground", VitrailTokens.popup.badgeInactiveAlpha * 0.5)
                                border.width: 1
                                border.color: groupEmptyBox.hoveredTarget
                                              ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                              : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                VitrailText {
                                    anchors.centerIn: parent
                                    variant: "label"
                                    color: groupEmptyBox.hoveredTarget
                                           ? VitrailTokens.color("primary")
                                           : VitrailTokens.color("muted")
                                    text: root.t("studio.bar.emptyGroup")
                                }
                            }
                        }
                    }

                    // Collapsible Available / Hidden section
                    ColumnLayout {
                        id: hiddenSection

                        readonly property var hiddenItems: DragDrop.hiddenEntries(root.barDoc)

                        objectName: "studioBarHiddenSection"
                        Layout.fillWidth: true
                        Layout.topMargin: VitrailTokens.gap("xs")
                        spacing: VitrailTokens.popup.rowGap
                        visible: hiddenSection.hiddenItems.length > 0

                        Rectangle {
                            id: hiddenHeader

                            objectName: "studioBarHiddenHeader"
                            Layout.fillWidth: true
                            implicitHeight: VitrailTokens.popup.rowHeight - 2
                            radius: VitrailTokens.popup.rowRadiusOuter
                            color: VitrailTokens.solid("foreground",
                                                       hiddenHeaderHover.hovered
                                                       ? VitrailTokens.popup.cardHoverAlpha
                                                       : VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                            HoverHandler {
                                id: hiddenHeaderHover
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.hiddenExpanded = !root.hiddenExpanded
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: VitrailTokens.gap("sm")
                                anchors.rightMargin: VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: "visibility_off"
                                    pixelSize: VitrailTokens.popup.rowIcon
                                    tone: "muted"
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    fontWeight: "demibold"
                                    elide: Text.ElideRight
                                    text: root.t("studio.bar.hidden")
                                }

                                Rectangle {
                                    implicitWidth: Math.max(VitrailTokens.popup.pillHeight,
                                                            hiddenCountText.implicitWidth + 2 * VitrailTokens.popup.pillPadX)
                                    implicitHeight: VitrailTokens.popup.pillHeight
                                    radius: height / 2
                                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.badgeAlpha)

                                    VitrailText {
                                        id: hiddenCountText

                                        anchors.centerIn: parent
                                        variant: "label"
                                        fontWeight: "demibold"
                                        color: VitrailTokens.color("muted")
                                        text: String(hiddenSection.hiddenItems.length)
                                    }
                                }

                                VitrailIcon {
                                    icon: "expand_more"
                                    pixelSize: VitrailTokens.popup.rowIcon
                                    tone: "muted"
                                    rotation: root.hiddenExpanded ? 180 : 0

                                    Behavior on rotation {
                                        NumberAnimation {
                                            duration: VitrailTokens.duration("fast")
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.hiddenExpanded
                            spacing: VitrailTokens.popup.rowGap

                            Repeater {
                                id: hiddenRepeater

                                model: hiddenSection.hiddenItems

                                delegate: Rectangle {
                                    id: hiddenRow

                                    required property string modelData
                                    required property int index

                                    readonly property bool hasSettings: ElementsRegistry.has(hiddenRow.modelData)
                                    readonly property bool isFirst: hiddenRow.index === 0
                                    readonly property bool isLast: hiddenRow.index === hiddenSection.hiddenItems.length - 1
                                    readonly property bool isDraggingMe: root.dragId === hiddenRow.modelData

                                    objectName: "studioBarElementRow-" + hiddenRow.modelData
                                    Layout.fillWidth: true
                                    implicitHeight: VitrailTokens.popup.rowHeight
                                    topLeftRadius: hiddenRow.isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    topRightRadius: hiddenRow.isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    bottomLeftRadius: hiddenRow.isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    bottomRightRadius: hiddenRow.isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    opacity: hiddenRow.isDraggingMe ? 0.35 : 1.0
                                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.badgeInactiveAlpha * 0.5)
                                    border.width: 1
                                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                    MouseArea {
                                        id: hiddenDragArea

                                        anchors.fill: parent
                                        enabled: !root.busy
                                        preventStealing: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: hiddenRow.isDraggingMe ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                                        property real pressX: 0
                                        property real pressY: 0
                                        property bool draggingMe: false

                                        onPressed: (mouse) => {
                                            hiddenDragArea.pressX = mouse.x
                                            hiddenDragArea.pressY = mouse.y
                                            hiddenDragArea.draggingMe = false
                                        }
                                        onPositionChanged: (mouse) => root.dragMovedPastThreshold(
                                            hiddenDragArea, mouse, hiddenRow.modelData, true)
                                        onReleased: {
                                            if (hiddenDragArea.draggingMe) {
                                                hiddenDragArea.draggingMe = false
                                                root.finishDrag()
                                            }
                                        }
                                        onCanceled: {
                                            if (hiddenDragArea.draggingMe) {
                                                hiddenDragArea.draggingMe = false
                                                root.cancelDrag()
                                            }
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: VitrailTokens.gap("sm")
                                        anchors.rightMargin: VitrailTokens.gap("xs")
                                        spacing: 2

                                        VitrailIcon {
                                            icon: root.entryIcon(hiddenRow.modelData)
                                            pixelSize: VitrailTokens.popup.rowIcon
                                            tone: "muted"
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: VitrailTokens.gap("xs")
                                            variant: "label"
                                            fontWeight: "medium"
                                            opacity: 0.7
                                            elide: Text.ElideRight
                                            text: root.entryLabel(hiddenRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementGear-" + hiddenRow.modelData
                                            visible: hiddenRow.hasSettings
                                            variant: "text"
                                            size: "sm"
                                            icon: "settings"
                                            enabled: !root.busy
                                            onClicked: root.configureElementRequested(hiddenRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementToggle-" + hiddenRow.modelData
                                            variant: "text"
                                            tone: "primary"
                                            size: "sm"
                                            icon: "add"
                                            enabled: !root.busy
                                            onClicked: root.toggleElement(hiddenRow.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // --- SUBTAB: OPTIONS -----------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.subTab === "options"
                    spacing: VitrailTokens.gap("sm")

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        fontWeight: "demibold"
                        opacity: 0.8
                        text: root.t("bar.trayStyle")
                    }

                    VitrailSegmented {
                        objectName: "studioBarTrayStyleSeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        enabled: !root.busy
                        options: [
                            { key: "inline", label: root.t("bar.trayStyle.inline") },
                            { key: "popup", label: root.t("bar.trayStyle.popup") }
                        ]
                        current: root.trayStyle
                        onSelected: (key) => root.choosePref("trayStyle", key)
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        visible: root.trayStyle === "inline"
                        variant: "label"
                        fontWeight: "demibold"
                        opacity: 0.8
                        text: root.t("bar.trayExpandSide")
                    }

                    VitrailSegmented {
                        objectName: "studioBarTrayExpandSideSeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        visible: root.trayStyle === "inline"
                        enabled: !root.busy
                        options: root.barIsVertical
                                 ? [
                                     { key: "start", icon: "arrow_upward", label: root.t("bar.trayExpandSide.up") },
                                     { key: "end", icon: "arrow_downward", label: root.t("bar.trayExpandSide.down") }
                                 ]
                                 : [
                                     { key: "start", icon: "chevron_left", label: root.t("bar.trayExpandSide.left") },
                                     { key: "end", icon: "chevron_right", label: root.t("bar.trayExpandSide.right") }
                                 ]
                        current: root.trayExpandSide === "end" ? "end" : "start"
                        onSelected: (key) => root.choosePref("trayExpandSide", key)
                    }

                    PopupCard {
                        icon: "battery_full"
                        active: root.batteryChip
                        title: root.t("bar.batteryChip")
                        caption: root.t("bar.batteryChip.help")

                        trailing: VitrailSwitch {
                            objectName: "studioBarBatteryChipSwitch"
                            enabled: !root.busy
                            checked: root.batteryChip
                            onToggled: (value) => root.choosePref("barBatteryChip", value)
                        }
                    }

                    PopupCard {
                        icon: "bluetooth"
                        active: root.bluetoothChip
                        title: root.t("bar.bluetoothChip")
                        caption: root.t("bar.bluetoothChip.help")

                        trailing: VitrailSwitch {
                            objectName: "studioBarBluetoothChipSwitch"
                            enabled: !root.busy
                            checked: root.bluetoothChip
                            onToggled: (value) => root.choosePref("barBluetoothChip", value)
                        }
                    }

                    PopupCard {
                        icon: "keyboard"
                        active: root.keyboardChip
                        title: root.t("bar.keyboardChip")
                        caption: root.t("bar.keyboardChip.help")

                        trailing: VitrailSwitch {
                            objectName: "studioBarKeyboardSwitch"
                            enabled: !root.busy
                            checked: root.keyboardChip
                            onToggled: (value) => root.choosePref("barKeyboard", value)
                        }
                    }

                    PopupCard {
                        icon: "drag_indicator"
                        active: root.dragReorder
                        title: root.t("bar.editor.drag")
                        caption: root.t("bar.editor.drag.help")

                        trailing: VitrailSwitch {
                            objectName: "studioBarDragReorderSwitch"
                            enabled: !root.busy
                            checked: root.dragReorder
                            onToggled: (value) => root.choosePref("barDragReorder", value)
                        }
                    }
                }
            }
        }
    }

    // Floating drag ghost + optional invalid-drop badge
    Item {
        id: dragGhost

        readonly property bool invalidTarget: root.dropTarget !== null && !root.dropTarget.valid

        objectName: "studioBarDragGhost"
        visible: root.dragId !== "" && root.subTab === "elements"
        z: 60
        width: Math.min(root.width - 2 * VitrailTokens.gap("md"), ghostPill.implicitWidth)
        height: ghostPill.height + (invalidBadge.visible ? invalidBadge.height + VitrailTokens.gap("xs") : 0)
        x: Math.max(VitrailTokens.gap("xs"), Math.min(root.width - width - VitrailTokens.gap("xs"),
                                                      root.dragPointerX - width / 2))
        y: Math.max(VitrailTokens.gap("xs"), Math.min(root.height - height - VitrailTokens.gap("xs"),
                                                      root.dragPointerY - ghostPill.height / 2))

        Rectangle {
            id: ghostPill

            width: Math.min(root.width - 2 * VitrailTokens.gap("md"), ghostRow.implicitWidth + 2 * VitrailTokens.gap("md"))
            height: VitrailTokens.popup.rowHeight - 2
            radius: height / 2
            color: VitrailTokens.solid("surfaceHigh", 0.96)
            border.width: 1.5
            border.color: dragGhost.invalidTarget ? VitrailTokens.color("error") : VitrailTokens.color("primary")

            RowLayout {
                id: ghostRow

                anchors.centerIn: parent
                spacing: VitrailTokens.gap("xs")

                VitrailIcon {
                    icon: root.dragId !== "" ? root.entryIcon(root.dragId) : "widgets"
                    pixelSize: VitrailTokens.popup.rowIcon
                    tone: dragGhost.invalidTarget ? "error" : "primary"
                }

                VitrailText {
                    variant: "label"
                    fontWeight: "demibold"
                    color: dragGhost.invalidTarget ? VitrailTokens.color("error") : VitrailTokens.color("foreground")
                    elide: Text.ElideRight
                    text: root.dragId !== "" ? root.entryLabel(root.dragId) : ""
                }
            }
        }

        Rectangle {
            id: invalidBadge

            visible: dragGhost.invalidTarget
            anchors.top: ghostPill.bottom
            anchors.topMargin: VitrailTokens.gap("xs")
            anchors.horizontalCenter: ghostPill.horizontalCenter
            implicitWidth: invalidText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
            implicitHeight: VitrailTokens.popup.pillHeight
            radius: height / 2
            color: VitrailTokens.solid("error", VitrailTokens.popup.cardActiveAlpha)
            border.width: 1
            border.color: VitrailTokens.solid("error", VitrailTokens.popup.cardActiveBorderAlpha)

            VitrailText {
                id: invalidText

                anchors.centerIn: parent
                variant: "label"
                fontWeight: "medium"
                color: VitrailTokens.color("error")
                text: root.dropTarget && root.dropTarget.reason === "fixed"
                      ? root.t("bar.editor.fixed")
                      : root.t("bar.editor.drop.invalid")
            }
        }
    }

    // Global busy lock overlay
    Item {
        id: busyOverlay

        objectName: "studioBarBusyOverlay"
        anchors.fill: parent
        z: 50
        visible: root.busy

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: Qt.alpha(VitrailTokens.color("surface"), 0.72)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
        }

        VitrailBusy {
            anchors.centerIn: parent
            running: root.busy
            contained: true
        }
    }
}
