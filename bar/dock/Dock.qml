import QtQuick
import QtQuick.Layouts
import "../kit"
import "dock.js" as Dock

// The dock itself: pinned apps in their stored order, then the open windows
// that are not pinned. Attached it is flush with the edge; floating it keeps a
// margin and round corners. An auto-hidden dock slides back in when `revealed`
// turns true.
Item {
    id: root

    property var pinned: []
    property var windows: []
    property var widgets: []
    property var alerts: []
    property var openOrder: []
    property bool notify: true
    property date now: new Date()
    property string language: "en"
    property var clock: ({ format: "24h", amPm: true, dateFormat: "long", dateFormatCustom: "", style: "full", analogBg: "circle", analogHands: "classic", font: "", weight: "", italic: false })
    property var mediaPlayer: null
    property var mediaOptions: ({})
    property string mediaBarStyle: "nowbar"
    property bool previewMode: false
    property string edge: "bottom"
    property bool attached: true
    // Docked into the screen frame (like the bar): the frame draws the band,
    // so the dock's own surface steps aside instead of doubling it.
    property bool framed: false
    property bool autohide: false
    property bool revealed: false
    property bool forceShown: false
    property string magnify: "planet"
    property int magnifyRange: VitrailTokens.dock.magnify.range
    property real magnifyScale: VitrailTokens.dock.magnify.scale
    property var strings: ({})
    property real opacityLevel: VitrailTokens.opacity
    // Maps an app icon name to a theme file; the layer supplies it.
    property var iconProvider: null
    property real tooltipOriginX: 0
    property real tooltipOriginY: 0
    property int hoveredIndex: -1
    property bool dragging: false
    property int dragFrom: -1
    property int dragTo: -1
    property bool menuOpen: false

    readonly property var look: VitrailStyle.resolve("dock", root.attached ? "attached" : "floating")
    readonly property var metrics: VitrailTokens.dock
    readonly property bool vertical: Dock.vertical(root.edge)
    readonly property var items: Dock.model(root.pinned, root.windows, root.alerts, root.openOrder)
    readonly property int count: root.items.length
    readonly property var startWidgets: Dock.widgetsAt(root.widgets, "start")
    readonly property var endWidgets: Dock.widgetsAt(root.widgets, "end")
    readonly property bool hasStartClock: Dock.hasWidget(root.startWidgets, "clock")
    readonly property bool hasEndClock: Dock.hasWidget(root.endWidgets, "clock")
    readonly property bool hasStartMedia: Dock.hasWidget(root.startWidgets, "media")
    readonly property bool hasEndMedia: Dock.hasWidget(root.endWidgets, "media")
    readonly property bool hasStartWidgets: root.startWidgets.length > 0
    readonly property bool hasEndWidgets: root.endWidgets.length > 0
    readonly property int widgetCount: root.startWidgets.length + root.endWidgets.length
    readonly property bool hasContent: root.count > 0 || root.widgetCount > 0
    readonly property bool shown: Dock.shown(root.autohide, root.revealed,
                                             root.forceShown || root.dragging || root.menuOpen)
    property real progress: root.shown ? 1 : 0
    readonly property real pad: VitrailTokens.gap(root.metrics.pad)
    readonly property real gap: VitrailTokens.gap(root.metrics.gap)
    readonly property real cell: root.metrics.icon + 2 * VitrailTokens.gap("xs")
    readonly property real contentWidth: root.vertical || root.count === 0
                                          ? root.cell
                                          : root.count * root.cell + (root.count - 1) * root.gap
    readonly property real contentHeight: !root.vertical || root.count === 0
                                           ? root.cell
                                           : root.count * root.cell + (root.count - 1) * root.gap
    readonly property real margin: Dock.margin(root.attached, VitrailTokens.gap(root.look.margin || "md"))

    signal launchRequested(var app, var rect)
    signal focusRequested(var app)
    signal contextMenuRequested(var app, var rect)
    signal mediaClicked(var item, var rect)
    signal reordered(string text)
    signal openReordered(var order)
    signal hovered(var item, bool on)

    implicitWidth: (root.hasContent ? dockStrip.implicitWidth : root.cell) + 2 * root.pad
    implicitHeight: (root.hasContent ? dockStrip.implicitHeight : root.cell) + 2 * root.pad

    Behavior on progress {
        NumberAnimation { duration: VitrailTokens.duration(root.look.motion); easing.type: Easing.OutCubic }
    }

    function activate(app, item) {
        if (Dock.activates(app))
            root.focusRequested(app)
        else
            root.launchRequested(app, root.itemRect(item))
    }

    // The tile's rect in this window (the dock's band), for the launch drop.
    function itemRect(item) {
        if (!item)
            return null
        var point = item.mapToItem(null, 0, 0)
        return { x: point.x, y: point.y, width: item.width, height: item.height }
    }

    // A drag ends on a whole cell: the caller stores the new document.
    function movePinned(from, to) {
        root.reordered(Dock.serializePinned(Dock.move(root.pinned, from, to)))
    }

    VitrailSurface {
        anchors.fill: parent
        visible: !root.framed
        radius: Dock.radius(root.attached, VitrailTokens.radius * (root.look.radius || 0))
        tint: VitrailTokens.color("surfaceHigh", "#282a2f")
        opacityLevel: root.opacityLevel
    }

    GridLayout {
        id: dockStrip

        x: root.pad
        y: root.pad
        columns: root.vertical ? 1 : 7
        rows: root.vertical ? 7 : 1
        columnSpacing: root.gap
        rowSpacing: root.gap

        DockClock {
            id: startClock

            objectName: "dockClockStart"
            visible: root.hasStartClock
            Layout.alignment: Qt.AlignCenter
            now: root.now
            language: root.language
            clock: root.clock
            cellSize: root.cell
            vertical: root.vertical
            tooltipOriginX: root.tooltipOriginX
            tooltipOriginY: root.tooltipOriginY
            onHoverChanged: function (on) { root.hovered(startClock, on) }
            onContextMenuRequested: root.contextMenuRequested(
                {
                    kind: "widget",
                    id: "clock",
                    name: (root.strings && root.strings["panel.widget.clock"]) || "Clock",
                    position: "start",
                    icon: "schedule"
                },
                root.itemRect(startClock)
            )
        }

        DockMedia {
            id: startMedia

            objectName: "dockMediaStart"
            visible: root.hasStartMedia
            Layout.alignment: Qt.AlignCenter
            player: root.mediaPlayer
            mediaOptions: root.mediaOptions
            barStyle: root.mediaBarStyle
            strings: root.strings
            cellSize: root.cell
            vertical: root.vertical
            previewMode: root.previewMode
            tooltipOriginX: root.tooltipOriginX
            tooltipOriginY: root.tooltipOriginY
            onHoverChanged: function (on) { root.hovered(startMedia, on) }
            onClicked: root.mediaClicked(startMedia, root.itemRect(startMedia))
            onContextMenuRequested: root.contextMenuRequested(
                {
                    kind: "widget",
                    id: "media",
                    name: (root.strings && root.strings["panel.widget.media"]) || "Media player",
                    position: "start",
                    icon: "play_circle"
                },
                root.itemRect(startMedia)
            )
        }

        Rectangle {
            objectName: "dockStartDivider"
            visible: root.hasStartWidgets && root.count > 0
            Layout.alignment: Qt.AlignCenter
            implicitWidth: root.vertical ? Math.round(root.cell * 0.6) : 1
            implicitHeight: root.vertical ? 1 : Math.round(root.cell * 0.6)
            color: VitrailTokens.solid("foreground", 0.18)
        }

        Grid {
            id: grid

            visible: root.count > 0
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: root.contentWidth
            Layout.preferredHeight: root.contentHeight
            columns: root.vertical ? 1 : Math.max(1, root.count)
            rows: root.vertical ? Math.max(1, root.count) : 1
            flow: root.vertical ? Grid.TopToBottom : Grid.LeftToRight
            rowSpacing: root.gap
            columnSpacing: root.gap

            Repeater {
                model: root.items

                delegate: DockApp {
                    id: tile

                    required property var modelData
                    required property int index

                    objectName: "dockItem." + modelData.key
                    app: modelData
                    slot: index
                    iconSize: root.metrics.icon
                    iconSource: root.iconProvider && modelData.icon ? root.iconProvider(modelData.icon) : ""
                    tooltipOriginX: root.tooltipOriginX
                    tooltipOriginY: root.tooltipOriginY
                    cellSize: root.cell
                    step: root.cell + root.gap
                    count: root.count
                    edge: root.edge
                    magnify: root.magnify
                    magnifyRange: root.magnifyRange
                    magnifyScale: root.magnifyScale
                    hoveredIndex: root.hoveredIndex
                    pinned: modelData.kind === "pinned"
                    pinnedCount: root.pinned.length
                    dragFrom: root.dragFrom
                    dragTo: root.dragTo
                    notify: root.notify
                    strings: root.strings
                    onClicked: root.activate(modelData, tile)
                    onContextMenuRequested: root.contextMenuRequested(modelData, root.itemRect(tile))
                    onHoverChanged: function (on) {
                        if (on)
                            root.hoveredIndex = tile.index
                        else if (root.hoveredIndex === tile.index)
                            root.hoveredIndex = -1
                        root.hovered(tile, on)
                    }
                    onDragStarted: {
                        root.dragging = true
                        root.dragFrom = tile.index
                        root.dragTo = tile.index
                    }
                    onDragMoved: function (from, to) {
                        root.dragFrom = from
                        root.dragTo = to
                    }
                    onDragEnded: {
                        root.dragging = false
                        root.dragFrom = -1
                        root.dragTo = -1
                    }
                    onDragFinished: function (from, to) {
                        if (from < root.pinned.length)
                            root.movePinned(from, to)
                        else
                            root.openReordered(Dock.moveOpen(root.items, root.pinned.length, from, to))
                    }
                }
            }
        }

        Rectangle {
            objectName: "dockEndDivider"
            visible: root.hasEndWidgets && (root.count > 0 || root.hasStartWidgets)
            Layout.alignment: Qt.AlignCenter
            implicitWidth: root.vertical ? Math.round(root.cell * 0.6) : 1
            implicitHeight: root.vertical ? 1 : Math.round(root.cell * 0.6)
            color: VitrailTokens.solid("foreground", 0.18)
        }

        DockMedia {
            id: endMedia

            objectName: "dockMediaEnd"
            visible: root.hasEndMedia
            Layout.alignment: Qt.AlignCenter
            player: root.mediaPlayer
            mediaOptions: root.mediaOptions
            barStyle: root.mediaBarStyle
            strings: root.strings
            cellSize: root.cell
            vertical: root.vertical
            previewMode: root.previewMode
            tooltipOriginX: root.tooltipOriginX
            tooltipOriginY: root.tooltipOriginY
            onHoverChanged: function (on) { root.hovered(endMedia, on) }
            onClicked: root.mediaClicked(endMedia, root.itemRect(endMedia))
            onContextMenuRequested: root.contextMenuRequested(
                {
                    kind: "widget",
                    id: "media",
                    name: (root.strings && root.strings["panel.widget.media"]) || "Media player",
                    position: "end",
                    icon: "play_circle"
                },
                root.itemRect(endMedia)
            )
        }

        DockClock {
            id: endClock

            objectName: "dockClockEnd"
            visible: root.hasEndClock
            Layout.alignment: Qt.AlignCenter
            now: root.now
            language: root.language
            clock: root.clock
            cellSize: root.cell
            vertical: root.vertical
            tooltipOriginX: root.tooltipOriginX
            tooltipOriginY: root.tooltipOriginY
            onHoverChanged: function (on) { root.hovered(endClock, on) }
            onContextMenuRequested: root.contextMenuRequested(
                {
                    kind: "widget",
                    id: "clock",
                    name: (root.strings && root.strings["panel.widget.clock"]) || "Clock",
                    position: "end",
                    icon: "schedule"
                },
                root.itemRect(endClock)
            )
        }
    }
}
