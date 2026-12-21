pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../layouts.js" as Layouts
import "../elements.js" as Elements
import "../dock/dock.js" as Dock

// Interactive live Bar or Dock strip rendered along the screen's real edge
// inside the Studio Editor: preserves exact real Bar (full strip, 3 islands,
// centered strip, centered island; docked or floating) and Dock (attached or
// floating) chrome using VitrailSurface, with removable `×` badges (omitted on
// fixed bar elements and during previewMode), click-to-configure, and `+`.
Item {
    id: root

    property string kind: "bar"
    property string edge: "top"
    property string barVariant: "docked"
    property real barThickness: VitrailTokens.bar
    property real opacityLevel: VitrailTokens.opacity
    property bool dockAttached: true
    property var iconProvider: null
    property var barDoc: null
    property var dockPinned: []
    property var dockWidgets: []
    property var strings: ({})
    property var componentFor: function (id) { return null }
    property var entryVisible: function (entry) { return true }
    property bool busy: false
    property bool previewMode: false

    signal removeItem(string id)
    signal configureItem(string id)
    signal addRequested()

    readonly property bool vertical: root.edge === "left" || root.edge === "right"
    readonly property var barStyle: VitrailStyle.resolve("bar", root.barVariant)
    readonly property bool docked: root.kind === "bar" ? !!root.barStyle.docked : root.dockAttached
    readonly property bool islands: root.kind === "bar" && !!root.barStyle.islands
    readonly property bool centered: root.kind === "bar" && !!root.barStyle.centered
    readonly property var effectiveBarDoc: {
        if (root.barDoc && typeof root.barDoc === "object" && root.barDoc.order)
            return root.barDoc
        if (typeof root.barDoc === "string" && root.barDoc.trim() !== "")
            return Layouts.effective(root.barDoc, "", null, "bar")
        return Layouts.defaults("bar")
    }
    readonly property var effectiveDockItems: {
        if (typeof root.dockPinned === "string")
            return Dock.parsePinned(root.dockPinned)
        if (root.dockPinned && typeof root.dockPinned.length === "number") {
            var list = []
            for (var i = 0; i < root.dockPinned.length; i++)
                list.push(root.dockPinned[i])
            return Dock.parsePinned(JSON.stringify(list))
        }
        return []
    }
    readonly property real densityScale: root.kind === "bar" && root.effectiveBarDoc
                                         && VitrailTokens.density[root.effectiveBarDoc.density] !== undefined
                                         ? VitrailTokens.density[root.effectiveBarDoc.density]
                                         : 1
    readonly property int itemGap: root.kind === "dock"
                                   ? VitrailTokens.gap(VitrailTokens.dock.gap)
                                   : Math.max(2, Math.round(VitrailTokens.gap(root.barStyle.gap || "sm") * root.densityScale))
    readonly property int islandPad: Math.max(4, Math.round(VitrailTokens.gap("sm") * root.densityScale))
    readonly property int edgePad: root.kind === "dock"
                                   ? VitrailTokens.gap(VitrailTokens.dock.pad)
                                   : root.islandPad

    readonly property bool flushToEdge: (root.kind === "bar" && !!root.barStyle.docked)
                                        || (root.kind === "dock" && root.dockAttached)
    readonly property real cornerTL: (root.flushToEdge
                                      && ((root.kind === "bar" && !root.islands)
                                          || root.edge === "top" || root.edge === "left"))
                                     ? 0 : VitrailTokens.radius
    readonly property real cornerTR: (root.flushToEdge
                                      && ((root.kind === "bar" && !root.islands)
                                          || root.edge === "top" || root.edge === "right"))
                                     ? 0 : VitrailTokens.radius
    readonly property real cornerBL: (root.flushToEdge
                                      && ((root.kind === "bar" && !root.islands)
                                          || root.edge === "bottom" || root.edge === "left"))
                                     ? 0 : VitrailTokens.radius
    readonly property real cornerBR: (root.flushToEdge
                                      && ((root.kind === "bar" && !root.islands)
                                          || root.edge === "bottom" || root.edge === "right"))
                                     ? 0 : VitrailTokens.radius

    readonly property int dockIconSize: {
        var avail = root.vertical ? root.height : root.width
        var widgetCount = root.dockWidgets && typeof root.dockWidgets.length === "number" ? root.dockWidgets.length : 0
        var count = root.effectiveDockItems.length + widgetCount + (root.previewMode ? 0 : 1)
        if (avail > 0 && count > 0 && count * (VitrailTokens.dock.icon + 12) + 2 * root.edgePad > avail)
            return 36
        return VitrailTokens.dock.icon
    }

    readonly property var startNodes: root.kind === "bar" ? root.buildBarGroupNodes("start") : []
    readonly property var centerNodes: root.kind === "bar" ? root.buildBarGroupNodes("center") : []
    readonly property var endNodes: root.kind === "bar" ? root.buildBarGroupNodes("end") : []
    readonly property var dockNodes: root.kind === "dock" ? root.buildDockNodes() : []

    readonly property real startLen: root.vertical ? startGroup.implicitHeight : startGroup.implicitWidth
    readonly property real centerLen: root.vertical ? centerGroup.implicitHeight : centerGroup.implicitWidth
    readonly property real endLen: root.vertical ? endGroup.implicitHeight : endGroup.implicitWidth
    readonly property int activeGroups: (root.startLen > 0 ? 1 : 0)
                                        + (root.centerLen > 0 ? 1 : 0)
                                        + (root.endLen > 0 ? 1 : 0)
    readonly property real clusterLen: root.startLen + root.centerLen + root.endLen
                                       + Math.max(0, root.activeGroups - 1) * root.itemGap
    readonly property real barSpan: root.vertical ? barContent.height : barContent.width
    readonly property real clusterStart: Math.round((root.barSpan - root.clusterLen) / 2)
    readonly property real startClusterPos: root.clusterStart
    readonly property real centerClusterPos: Math.round(root.clusterStart
                                                        + (root.startLen > 0 ? root.startLen + root.itemGap : 0))
    readonly property real endClusterPos: Math.round(root.centerClusterPos
                                                     + (root.centerLen > 0 ? root.centerLen + root.itemGap : 0))

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function buildBarGroupNodes(groupName) {
        var nodes = []
        var doc = root.effectiveBarDoc
        var orderGroup = (doc && doc.order && doc.order[groupName]) || []
        var hidden = (doc && doc.hidden) || []
        var chips = (doc && doc.chips) || ({})
        var visibleList = Layouts.visible(orderGroup, hidden)
        for (var e = 0; e < visibleList.length; e++) {
            var id = visibleList[e]
            var entry = null
            if (Layouts.isChipToken(id)) {
                var name = Layouts.chipName(id)
                var chip = Layouts.chipEntry(chips, name)
                if (!chip)
                    continue
                var ids = Layouts.visible(chip.members, hidden)
                if (ids.length === 0 && root.previewMode)
                    continue
                entry = { chip: name, ids: ids }
            } else if (Layouts.isDivider(id)) {
                entry = { id: id, divider: true }
            } else {
                entry = { id: id }
            }
            if (root.entryVisible && !root.entryVisible(entry))
                continue
            if (entry.chip !== undefined) {
                nodes.push({
                    isDock: false,
                    isChip: true,
                    emptyChip: entry.ids.length === 0,
                    isDivider: false,
                    itemId: "@" + entry.chip,
                    label: entry.chip,
                    iconName: "",
                    app: null,
                    ids: entry.ids,
                    fixed: false
                })
            } else if (entry.divider === true) {
                nodes.push({
                    isDock: false,
                    isChip: false,
                    emptyChip: false,
                    isDivider: true,
                    itemId: entry.id,
                    label: "",
                    iconName: "",
                    app: null,
                    ids: [],
                    fixed: false
                })
            } else {
                nodes.push({
                    isDock: false,
                    isChip: false,
                    emptyChip: false,
                    isDivider: false,
                    itemId: entry.id,
                    label: entry.id,
                    iconName: Elements.icon(entry.id),
                    app: null,
                    ids: [],
                    fixed: Layouts.isFixed(entry.id, "bar")
                })
            }
        }
        return nodes
    }

    function buildDockNodes() {
        var nodes = []
        var startWidgets = Dock.widgetsAt(root.dockWidgets, "start")
        for (var s = 0; s < startWidgets.length; s++) {
            var sw = startWidgets[s]
            nodes.push({
                isDock: true,
                isWidget: true,
                isChip: false,
                isDivider: false,
                itemId: "dockWidget-" + sw.id,
                label: sw.id === "clock" ? root.t("panel.widget.clock") : root.t("panel.widget.media"),
                iconName: sw.id === "clock" ? "schedule" : "play_circle",
                app: null,
                ids: [],
                fixed: false
            })
        }
        var pinned = root.effectiveDockItems
        for (var d = 0; d < pinned.length; d++) {
            var app = pinned[d]
            nodes.push({
                isDock: true,
                isWidget: false,
                isChip: false,
                isDivider: false,
                itemId: app.id,
                label: app.name || app.id,
                iconName: app.icon || "",
                app: app,
                ids: [],
                fixed: false
            })
        }
        var endWidgets = Dock.widgetsAt(root.dockWidgets, "end")
        for (var e = 0; e < endWidgets.length; e++) {
            var ew = endWidgets[e]
            nodes.push({
                isDock: true,
                isWidget: true,
                isChip: false,
                isDivider: false,
                itemId: "dockWidget-" + ew.id,
                label: ew.id === "clock" ? root.t("panel.widget.clock") : root.t("panel.widget.media"),
                iconName: ew.id === "clock" ? "schedule" : "play_circle",
                app: null,
                ids: [],
                fixed: false
            })
        }
        return nodes
    }

    function hasLiveComponent(id) {
        return root.componentFor && root.componentFor(id) !== null
    }

    function hasChipLiveComponents(ids) {
        if (!ids || ids.length === 0 || !root.componentFor)
            return false
        for (var i = 0; i < ids.length; i++) {
            if (root.componentFor(ids[i]) !== null)
                return true
        }
        return false
    }

    function isImagePath(source) {
        return /^(\/|file:|qrc:)/.test(String(source || ""))
    }

    function resolveDockIcon(app) {
        if (!app)
            return ""
        if (root.iconProvider) {
            var provided = root.iconProvider(app)
            if (provided && String(provided) !== "")
                return String(provided)
        }
        var raw = String(app.icon || "")
        return root.isImagePath(raw) ? raw : ""
    }

    implicitWidth: root.kind === "dock"
                   ? dockGroup.implicitWidth + 2 * root.edgePad
                   : (root.vertical
                      ? Math.max(root.barThickness,
                                 Math.max(startGroup.implicitWidth,
                                          Math.max(centerGroup.implicitWidth, endGroup.implicitWidth))
                                 + 2 * root.islandPad)
                      : root.clusterLen + 2 * root.islandPad + (root.centered ? 0 : 2 * VitrailTokens.gap("md")))
    implicitHeight: root.kind === "dock"
                    ? dockGroup.implicitHeight + 2 * root.edgePad
                    : (root.vertical
                       ? root.clusterLen + 2 * root.islandPad + (root.centered ? 0 : 2 * VitrailTokens.gap("md"))
                       : Math.max(root.barThickness,
                                  Math.max(startGroup.implicitHeight,
                                           Math.max(centerGroup.implicitHeight, endGroup.implicitHeight))
                                  + 2 * root.islandPad))

    Component {
        id: stripItemDelegate

        Item {
            id: cell

            required property var modelData
            required property int index

            readonly property bool liveElement: !cell.modelData.isDock && !cell.modelData.isChip
                                                && !cell.modelData.isDivider
                                                && root.hasLiveComponent(cell.modelData.itemId)
            readonly property bool liveChip: cell.modelData.isChip
                                             && root.hasChipLiveComponents(cell.modelData.ids)
            readonly property string dockIconSource: cell.modelData.isDock
                                                     ? root.resolveDockIcon(cell.modelData.app) : ""

            objectName: "studioStripItem-" + cell.modelData.itemId
            Layout.alignment: Qt.AlignCenter
            implicitWidth: Math.max(cell.modelData.isDivider ? (root.vertical ? 24 : 14) : 26,
                                    contentLayer.implicitWidth)
            implicitHeight: Math.max(cell.modelData.isDivider ? (root.vertical ? 14 : 24) : 26,
                                     contentLayer.implicitHeight)

            // Subtle hover tint only — live bar & dock items stay clean at rest.
            Rectangle {
                anchors.fill: parent
                radius: Math.max(6, Math.round(VitrailTokens.radius * 0.6))
                color: !root.previewMode && itemHover.hovered
                       ? VitrailTokens.solid("primary", VitrailTokens.popup.cardHoverAlpha)
                       : "transparent"
                border.width: !root.previewMode && itemHover.hovered ? 1 : 0
                border.color: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
            }

            HoverHandler {
                id: itemHover
                enabled: !root.busy
            }

            Item {
                id: contentLayer

                anchors.centerIn: parent
                implicitWidth: cell.modelData.isDivider ? dividerFace.implicitWidth
                             : (cell.liveElement ? liveBarEntry.implicitWidth
                             : (cell.liveChip ? liveBarChip.implicitWidth
                             : (cell.modelData.isChip ? fallbackChip.implicitWidth
                             : (cell.modelData.isDock ? dockTileFace.implicitWidth : fallbackPill.implicitWidth))))
                implicitHeight: cell.modelData.isDivider ? dividerFace.implicitHeight
                              : (cell.liveElement ? liveBarEntry.implicitHeight
                              : (cell.liveChip ? liveBarChip.implicitHeight
                              : (cell.modelData.isChip ? fallbackChip.implicitHeight
                              : (cell.modelData.isDock ? dockTileFace.implicitHeight : fallbackPill.implicitHeight))))

                BarDivider {
                    id: dividerFace

                    anchors.centerIn: parent
                    visible: cell.modelData.isDivider
                    vertical: root.vertical
                }

                BarEntry {
                    id: liveBarEntry

                    anchors.centerIn: parent
                    active: cell.liveElement
                    vertical: root.vertical
                    sourceComponent: cell.liveElement ? root.componentFor(cell.modelData.itemId) : null
                }

                BarChip {
                    id: liveBarChip

                    anchors.centerIn: parent
                    visible: cell.liveChip
                    vertical: root.vertical
                    ids: cell.liveChip ? cell.modelData.ids : []
                    componentFor: root.componentFor
                }

                // Fallback chip when live bar components aren't injected (including empty-chip edit placeholder)
                Rectangle {
                    id: fallbackChip

                    anchors.centerIn: parent
                    visible: cell.modelData.isChip && !cell.liveChip
                    implicitWidth: (cell.modelData.emptyChip ? emptyChipRow.implicitWidth : chipRow.implicitWidth)
                                   + 2 * VitrailTokens.gap("xs")
                    implicitHeight: (cell.modelData.emptyChip ? emptyChipRow.implicitHeight : chipRow.implicitHeight)
                                    + 2 * VitrailTokens.gap("xs")
                    radius: height / 2
                    color: VitrailTokens.solid("primary", cell.modelData.emptyChip ? 0.10 : 0.14)
                    border.width: cell.modelData.emptyChip ? 1 : 0
                    border.color: VitrailTokens.solid("primary", 0.42)

                    RowLayout {
                        id: emptyChipRow

                        anchors.centerIn: parent
                        visible: cell.modelData.emptyChip === true
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "link"
                            size: "sm"
                            tone: "primary"
                        }

                        VitrailText {
                            visible: !root.vertical
                            variant: "label"
                            fontWeight: "medium"
                            color: VitrailTokens.color("primary", "#a8c7fa")
                            text: root.t("bar.editor.chip")
                        }
                    }

                    GridLayout {
                        id: chipRow

                        anchors.centerIn: parent
                        visible: !cell.modelData.emptyChip
                        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                        rowSpacing: VitrailTokens.gap("xs")
                        columnSpacing: VitrailTokens.gap("xs")

                        Repeater {
                            model: cell.modelData.isChip ? cell.modelData.ids : []

                            delegate: VitrailIcon {
                                id: chipIconItem

                                required property string modelData

                                icon: Elements.icon(chipIconItem.modelData)
                                size: "sm"
                                tone: "primary"
                            }
                        }
                    }
                }

                // Fallback bar element pill when componentFor returns null
                Item {
                    id: fallbackPill

                    anchors.centerIn: parent
                    visible: !cell.modelData.isDock && !cell.modelData.isChip
                             && !cell.modelData.isDivider && !cell.liveElement
                    implicitWidth: fallbackIcon.implicitWidth + 2 * VitrailTokens.gap("xs")
                    implicitHeight: fallbackIcon.implicitHeight + 2 * VitrailTokens.gap("xs")

                    VitrailIcon {
                        id: fallbackIcon

                        anchors.centerIn: parent
                        icon: cell.modelData.iconName !== "" ? cell.modelData.iconName : "widgets"
                        size: "sm"
                        tone: cell.modelData.fixed ? "muted" : "primary"
                    }
                }

                // Dock app icon tile
                Item {
                    id: dockTileFace

                    anchors.centerIn: parent
                    visible: cell.modelData.isDock
                    implicitWidth: root.dockIconSize + 2 * VitrailTokens.gap("xs")
                    implicitHeight: root.dockIconSize + 2 * VitrailTokens.gap("xs")

                    Item {
                        id: dockArt

                        anchors.centerIn: parent
                        width: root.dockIconSize
                        height: root.dockIconSize
                        scale: !root.previewMode && itemHover.hovered ? 1.08 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic }
                        }

                        Image {
                            id: dockAppImage

                            anchors.fill: parent
                            visible: cell.modelData.isDock
                                     && cell.dockIconSource !== ""
                                     && status === Image.Ready
                            source: cell.modelData.isDock ? cell.dockIconSource : ""
                            sourceSize: Qt.size(root.dockIconSize, root.dockIconSize)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: cell.modelData.isDock && !dockAppImage.visible
                            radius: Math.round(width * 0.28)
                            color: VitrailTokens.solid("primary", 0.14)
                            border.width: 1
                            border.color: VitrailTokens.solid("primary", 0.30)

                            VitrailIcon {
                                anchors.centerIn: parent
                                icon: VitrailIcons.available(cell.modelData.iconName)
                                      ? cell.modelData.iconName : "apps"
                                pixelSize: Math.round(root.dockIconSize * 0.56)
                                tone: "primary"
                                container: false
                            }
                        }
                    }

                    // Running indicator dot on the edge side
                    Rectangle {
                        readonly property real dot: VitrailTokens.dock.indicator

                        visible: cell.modelData.isDock && !cell.modelData.isWidget && cell.index === 0
                        width: dot
                        height: dot
                        radius: dot / 2
                        color: VitrailTokens.color("primary", "#a8c7fa")
                        x: root.edge === "left" ? 0
                           : root.edge === "right" ? dockTileFace.width - width
                                                   : (dockTileFace.width - width) / 2
                        y: root.edge === "top" ? 0
                           : root.edge === "bottom" ? dockTileFace.height - height
                                                    : (dockTileFace.height - height) / 2
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                z: 5
                enabled: !root.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: root.configureItem(cell.modelData.itemId)
            }

            // Crisp `×` remove badge (hidden for fixed items and during previewMode)
            Rectangle {
                objectName: "studioStripRemove-" + cell.modelData.itemId
                visible: !root.previewMode && !cell.modelData.fixed
                z: 10
                width: 16
                height: 16
                radius: 8
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: cell.modelData.isDock ? 0 : -3
                anchors.rightMargin: cell.modelData.isDock ? 0 : -3
                color: VitrailTokens.solid("error", 0.92)
                border.width: 1
                border.color: VitrailTokens.color("surface", "#1d2024")

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: "close"
                    pixelSize: 10
                    color: VitrailTokens.color("errorForeground", "#ffffff")
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.busy
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.removeItem(cell.modelData.itemId)
                }
            }
        }
    }

    // --- Bar Mode: Full strip / 3 Islands / Centered strip / Centered island ---
    Item {
        id: barContent

        anchors.fill: parent
        visible: root.kind === "bar"

        VitrailSurface {
            id: fullBarSurface

            objectName: "studioStripBarSurface"
            anchors.fill: parent
            visible: root.kind === "bar" && !root.islands
            style: VitrailTokens.surfaceMode
            tint: VitrailTokens.color("surface", "#1d2024")
            opacityLevel: root.opacityLevel
            radius: root.barStyle.docked ? 0 : VitrailTokens.radius
            topLeftRadius: root.cornerTL
            topRightRadius: root.cornerTR
            bottomLeftRadius: root.cornerBL
            bottomRightRadius: root.cornerBR
        }

        VitrailSurface {
            id: startIslandSurface

            objectName: "studioStripIsland-start"
            visible: root.kind === "bar" && root.islands && !root.centered && root.startLen > 0
            x: 0
            y: 0
            width: root.vertical ? barContent.width : startGroup.width + 2 * root.islandPad
            height: root.vertical ? startGroup.height + 2 * root.islandPad : barContent.height
            style: VitrailTokens.surfaceMode
            tint: VitrailTokens.color("surface", "#1d2024")
            opacityLevel: root.opacityLevel
            topLeftRadius: root.cornerTL
            topRightRadius: root.cornerTR
            bottomLeftRadius: root.cornerBL
            bottomRightRadius: root.cornerBR
        }

        VitrailSurface {
            id: centerIslandSurface

            objectName: "studioStripIsland-center"
            visible: root.kind === "bar" && root.islands && !root.centered && root.centerLen > 0
            x: root.vertical ? 0 : centerGroup.x - root.islandPad
            y: root.vertical ? centerGroup.y - root.islandPad : 0
            width: root.vertical ? barContent.width : centerGroup.width + 2 * root.islandPad
            height: root.vertical ? centerGroup.height + 2 * root.islandPad : barContent.height
            style: VitrailTokens.surfaceMode
            tint: VitrailTokens.color("surface", "#1d2024")
            opacityLevel: root.opacityLevel
            topLeftRadius: root.cornerTL
            topRightRadius: root.cornerTR
            bottomLeftRadius: root.cornerBL
            bottomRightRadius: root.cornerBR
        }

        VitrailSurface {
            id: endIslandSurface

            objectName: "studioStripIsland-end"
            visible: root.kind === "bar" && root.islands && !root.centered && root.endLen > 0
            x: root.vertical ? 0 : barContent.width - width
            y: root.vertical ? barContent.height - height : 0
            width: root.vertical ? barContent.width : endGroup.width + 2 * root.islandPad
            height: root.vertical ? endGroup.height + 2 * root.islandPad : barContent.height
            style: VitrailTokens.surfaceMode
            tint: VitrailTokens.color("surface", "#1d2024")
            opacityLevel: root.opacityLevel
            topLeftRadius: root.cornerTL
            topRightRadius: root.cornerTR
            bottomLeftRadius: root.cornerBL
            bottomRightRadius: root.cornerBR
        }

        VitrailSurface {
            id: centeredIslandSurface

            objectName: "studioStripCenteredIsland"
            visible: root.kind === "bar" && root.islands && root.centered && root.clusterLen > 0
            x: root.vertical ? 0 : Math.round((barContent.width - width) / 2)
            y: root.vertical ? Math.round((barContent.height - height) / 2) : 0
            width: root.vertical ? barContent.width : Math.min(barContent.width, root.clusterLen + 2 * root.islandPad)
            height: root.vertical ? Math.min(barContent.height, root.clusterLen + 2 * root.islandPad) : barContent.height
            style: VitrailTokens.surfaceMode
            tint: VitrailTokens.color("surface", "#1d2024")
            opacityLevel: root.opacityLevel
            topLeftRadius: root.cornerTL
            topRightRadius: root.cornerTR
            bottomLeftRadius: root.cornerBL
            bottomRightRadius: root.cornerBR
        }

        GridLayout {
            id: startGroup

            objectName: "studioStripGroup-start"
            x: root.vertical ? Math.round((barContent.width - width) / 2)
                             : (root.centered ? root.startClusterPos : root.islandPad)
            y: root.vertical ? (root.centered ? root.startClusterPos : root.islandPad)
                             : Math.round((barContent.height - height) / 2)
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            columnSpacing: root.itemGap
            rowSpacing: root.itemGap

            Repeater {
                model: root.startNodes
                delegate: stripItemDelegate
            }
        }

        GridLayout {
            id: centerGroup

            objectName: "studioStripGroup-center"
            x: root.vertical ? Math.round((barContent.width - width) / 2)
                             : (root.centered ? root.centerClusterPos : Math.round((barContent.width - width) / 2))
            y: root.vertical ? (root.centered ? root.centerClusterPos : Math.round((barContent.height - height) / 2))
                             : Math.round((barContent.height - height) / 2)
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            columnSpacing: root.itemGap
            rowSpacing: root.itemGap

            Repeater {
                model: root.centerNodes
                delegate: stripItemDelegate
            }
        }

        GridLayout {
            id: endGroup

            objectName: "studioStripGroup-end"
            x: root.vertical ? Math.round((barContent.width - width) / 2)
                             : (root.centered ? root.endClusterPos : barContent.width - width - root.islandPad)
            y: root.vertical ? (root.centered ? root.endClusterPos : barContent.height - height - root.islandPad)
                             : Math.round((barContent.height - height) / 2)
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            columnSpacing: root.itemGap
            rowSpacing: root.itemGap

            Repeater {
                model: root.endNodes
                delegate: stripItemDelegate
            }

            VitrailButton {
                id: barAddButton

                objectName: root.kind === "bar" ? "studioStripAdd" : ""
                Layout.alignment: Qt.AlignCenter
                visible: root.kind === "bar" && !root.previewMode
                variant: "tonal"
                size: "sm"
                icon: "add"
                text: root.vertical ? "" : root.t("studio.strip.add")
                enabled: !root.busy
                onClicked: root.addRequested()
            }
        }
    }

    // --- Dock Mode: Attached (edge-flush) or Floating pill -------------------
    Item {
        id: dockContent

        anchors.fill: parent
        visible: root.kind === "dock"

        VitrailSurface {
            id: dockSurface

            objectName: "studioStripDockSurface"
            anchors.centerIn: parent
            width: Math.min(dockContent.width, dockGroup.implicitWidth + 2 * root.edgePad)
            height: Math.min(dockContent.height, dockGroup.implicitHeight + 2 * root.edgePad)
            style: VitrailTokens.surfaceMode
            tint: VitrailTokens.color("surface", "#1d2024")
            opacityLevel: root.opacityLevel
            radius: root.dockAttached ? 0 : VitrailTokens.radius
            topLeftRadius: root.cornerTL
            topRightRadius: root.cornerTR
            bottomLeftRadius: root.cornerBL
            bottomRightRadius: root.cornerBR

            GridLayout {
                id: dockGroup

                anchors.centerIn: parent
                flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                columnSpacing: root.itemGap
                rowSpacing: root.itemGap

                Repeater {
                    model: root.dockNodes
                    delegate: stripItemDelegate
                }

                Item {
                    id: dockAddTile

                    Layout.alignment: Qt.AlignCenter
                    visible: root.kind === "dock" && !root.previewMode
                    implicitWidth: root.dockIconSize + 2 * VitrailTokens.gap("xs")
                    implicitHeight: root.dockIconSize + 2 * VitrailTokens.gap("xs")

                    Rectangle {
                        id: dockAddButton

                        objectName: root.kind === "dock" ? "studioStripAdd" : ""
                        anchors.centerIn: parent
                        width: root.dockIconSize
                        height: root.dockIconSize
                        radius: Math.round(width * 0.28)
                        scale: dockAddHover.hovered && !root.busy ? 1.06 : 1.0
                        color: VitrailTokens.solid("primary", dockAddHover.hovered && !root.busy ? 0.22 : 0.14)
                        border.width: 1
                        border.color: VitrailTokens.solid("primary", dockAddHover.hovered && !root.busy ? 0.45 : 0.30)

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                        Behavior on scale {
                            NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic }
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "add"
                            pixelSize: Math.round(root.dockIconSize * 0.55)
                            tone: "primary"
                            container: false
                        }

                        HoverHandler {
                            id: dockAddHover

                            enabled: !root.busy
                            cursorShape: Qt.PointingHandCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !root.busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.addRequested()
                        }
                    }
                }
            }
        }
    }
}
