import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../layouts.js" as Layouts
import "../widgets.js" as Registry
import "../dock"
import "../dock/dock.js" as Dock
import "desktopEditor.js" as Editor

// The in-place desktop editor. The desktop itself shrinks to 85% inside this
// full-screen container while the bar and the notification panel step aside
// (bar/desktop/policy.js). The four tabs edit the bar, the desktop, the dock
// and the notification panel; this phase puts the bar and panel placement here
// instead of in Settings.
//
// The document is the state: every drag, resize, variant or typography change
// goes through bar/layouts.js and is emitted as `layoutChanged`, so nothing is
// applied half-way and closing does not need a "save". An empty or stale
// document is an empty desktop, exactly as the real layer reads it.
Item {
    id: root

    property bool active: false
    property string monitor: ""
    property string layoutText: ""
    property var strings: ({})
    property var fonts: []
    property real screenWidth: 1920
    property real screenHeight: 1080
    // The dock's preferences (dock.ini), edited by the Dock tab.
    property var dock: ({ enabled: false, edge: "bottom", autohide: false,
                          attached: true, magnify: "planet",
                          magnifyRange: VitrailTokens.dock.magnify.range,
                          magnifyScale: VitrailTokens.dock.magnify.scale,
                          pinned: "[]" })
    // The bar and panel documents (bar.ini `barLayout` / `panelLayout`), and
    // the outputs a per-monitor bar override may name.
    property string barLayout: ""
    property string panelLayout: ""
    property var monitors: []
    // The bar's per-monitor placements (bar.ini `barMonitors`) and the output
    // this editor instance is on: the "on this monitor" selectors write it.
    property string positions: ""
    property string screenMonitor: ""
    // Whether every monitor shares one desktop document (bar.ini
    // `desktopSync`); the toggle in the Desktop tab flips it.
    property bool desktopSync: true
    // The bar preferences Settings no longer edits (edge, style, opacity…).
    property var bar: ({ edge: "left", trayStyle: "inline", batteryChip: true,
                         bluetoothChip: true, keyboard: true, dragReorder: true,
                         style: "", screens: "primary", opacityFollow: true,
                         opacity: VitrailTokens.ranges.opacity.value,
                         size: VitrailTokens.ranges.bar.value })
    // The shell's element components and visibility rule, for the previews.
    property var componentFor: function (id) { return null }
    property var entryVisible: function (entry) { return true }
    // The bar's preference model (bar/desktop/editorprefs.js): the settings
    // tabs read and write it. The bar owns it, so a write persists.
    property var prefs
    // ~/.cache/vitrail: the Disks block reads the bar's drive list there.
    property string cacheDir: ""
    // The element whose block the Bar tab's Elements sub-tab has open.
    property string element: ""
    // The live document while the editor is open: a write reaches it before
    // the preference file does, so two quick edits never lose a change.
    property string barText: ""
    property string panelText: ""
    property string positionsText: ""
    property bool sync: root.desktopSync

    onBarLayoutChanged: root.barText = root.barLayout
    onPanelLayoutChanged: root.panelText = root.panelLayout
    onPositionsChanged: root.positionsText = root.positions
    onDesktopSyncChanged: root.sync = root.desktopSync

    // Which tab is up: the desktop is the default and the middle one.
    property string tab: "desktop"
    // The palette family whose variants are shown ("" = none).
    property string paletteWidget: ""
    // The placed widget being edited ("" = none).
    property string selection: ""

    signal layoutChanged(string surface, string text)
    signal prefChanged(string key, var value)
    signal finished()
    // A pick in the tab bar: the shell owns the tab, so every monitor's editor
    // (and the rule that keeps the bar tab on the screen that opened it) reads
    // one value.
    signal tabSelected(string key)

    readonly property var document: Layouts.effective(root.layoutText, root.monitor, null, "desktop", root.sync)
    readonly property var placed: root.document.widgets
    readonly property var selectedEntry: root.entry(root.selection)
    readonly property var paletteWidgets: ["clock", "media", "image", "notes"]
    // 0 closed, 1 open: the container's own scale lives on this number, so the
    // desktop visibly shrinks into place instead of appearing at 85%.
    property real progress: root.active ? 1 : 0

    Behavior on progress {
        NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutCubic }
    }

    visible: root.active || root.progress > 0
    opacity: root.progress
    focus: root.active
    activeFocusOnTab: true

    Keys.onEscapePressed: root.finish()

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function meta(id) {
        return Layouts.find(id, "desktop")
    }

    function labelOf(id) {
        var widget = root.meta(id)
        return root.t(widget ? widget.labelKey : id)
    }

    function entry(id) {
        for (var i = 0; i < root.placed.length; i++) {
            if (root.placed[i].id === id)
                return root.placed[i]
        }
        return null
    }

    // Every edit is one whole document write, as the settings editor does.
    // With the desktop synced, the shared list is the one that changes.
    function commit(widgets) {
        var text = Layouts.write(root.layoutText, root.monitor, { widgets: widgets }, "desktop",
                                 root.sync)
        if (text !== null)
            root.layoutChanged("desktop", text)
    }

    // --- the shared desktop --------------------------------------------------

    function setSync(value) {
        if (value === root.sync)
            return
        root.sync = value
        root.prefChanged("desktopSync", value)
    }

    function setPositions(text) {
        root.positionsText = text
        root.prefChanged("barMonitors", text)
    }

    Component.onCompleted: root.positionsText = root.positions

    // --- the palette ---------------------------------------------------------

    function variants(id) {
        var widget = root.meta(id)
        return widget ? widget.styles : []
    }

    function variantLabel(style) {
        return root.t("panel.editor.style." + style)
    }

    function chooseWidget(id) {
        root.paletteWidget = root.paletteWidget === id ? "" : id
    }

    // The variant that was chosen is placed, or an already placed widget takes
    // the new style. The position is the centre, a little lower each time so
    // two new widgets do not sit exactly on top of each other.
    function chooseVariant(id, style) {
        var count = root.placed.length
        var widgets = Layouts.desktopAdd(root.placed, id, 0.5, 0.35 + Math.min(0.4, count * 0.07))
        widgets = Layouts.desktopConfigure(widgets, id, { style: style })
        root.selection = id
        root.paletteWidget = id
        root.commit(widgets)
    }

    // --- the canvas ----------------------------------------------------------

    function moveWidget(id, x, y, width, height, areaWidth, areaHeight) {
        var point = Editor.moveTo(x, y, width, height, areaWidth, areaHeight)
        root.commit(Layouts.desktopMove(root.placed, id, point.x, point.y))
    }

    function resizeWidget(id, width) {
        root.commit(Layouts.desktopConfigure(root.placed, id,
                                             { size: Editor.sizeForWidth(id, width) }))
    }

    function removeWidget(id) {
        root.commit(Layouts.desktopRemove(root.placed, id))
        if (root.selection === id)
            root.selection = ""
    }

    function selectWidget(id) {
        root.selection = id
    }

    // --- the inspector -------------------------------------------------------

    function sizeOptions(id) {
        var widget = root.meta(id)
        return widget ? widget.sizes.map(function (size) {
            return { key: size, label: root.t("panel.editor.size." + size) }
        }) : []
    }

    function styleOptions(id) {
        var widget = root.meta(id)
        if (!widget)
            return []
        return [{ key: "", label: root.t("panel.editor.style.default") }].concat(
            widget.styles.map(function (style) {
                return { key: style, label: root.variantLabel(style) }
            }))
    }

    function fontOptions() {
        return [{ key: "", label: root.t("desktop.editor.font.inherit") }].concat(
            (root.fonts || []).map(function (family) {
                return { key: family, label: family }
            }))
    }

    function weightOptions() {
        return ["", "regular", "medium", "bold"].map(function (weight) {
            return { key: weight,
                     label: root.t("desktop.editor.weight." + (weight === "" ? "inherit" : weight)) }
        })
    }

    function setSize(id, size) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { size: size }))
    }

    function setStyle(id, style) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { style: style }))
    }

    function setFont(id, font) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { font: font }))
    }

    function setWeight(id, weight) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { weight: weight }))
    }

    function setItalic(id, italic) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { italic: italic }))
    }

    // --- the dock -------------------------------------------------------------

    readonly property var dockPinnedList: Dock.parsePinned(root.dock.pinned || "")
    readonly property var dockEdges: ["bottom", "top", "left", "right"]
    readonly property var dockMagnifyModes: ["none", "planet", "individual"]
    readonly property string dockMagnifyStyle: Dock.magnifyStyle(root.dock.magnify)
    readonly property int dockMagnifyRange: root.dock.magnifyRange !== undefined
                                            ? Math.max(1, Math.min(5, Number(root.dock.magnifyRange)))
                                            : VitrailTokens.dock.magnify.range
    readonly property real dockMagnifyScale: root.dock.magnifyScale !== undefined
                                             ? Math.max(1.1, Math.min(2, Number(root.dock.magnifyScale)))
                                             : VitrailTokens.dock.magnify.scale

    function setDock(key, value) {
        root.prefChanged(key, value)
    }

    function dockEdgeOptions() {
        return root.dockEdges.map(function (key) {
            return { key: key, label: root.t("dock.edge." + key) }
        })
    }

    function dockMagnifyOptions() {
        return root.dockMagnifyModes.map(function (key) {
            return { key: key, label: root.t("dock.magnify." + key) }
        })
    }

    function removeDockPin(entry) {
        root.setDock("dockPinned", Dock.serializePinned(Dock.togglePin(root.dockPinnedList, entry)))
    }

    function moveDockPin(index, delta) {
        root.setDock("dockPinned", Dock.serializePinned(Dock.move(root.dockPinnedList, index, index + delta)))
    }

    function finish() {
        root.finished()
    }

    // The tabs, in display order: the desktop is the middle one.
    readonly property var tabs: [
        { key: "bar", icon: "toolbar", label: root.t("desktop.edit.tab.bar") },
        { key: "desktop", icon: "desktop_windows", label: root.t("desktop.edit.tab.desktop") },
        { key: "dock", icon: "dock", label: root.t("desktop.edit.tab.dock") },
        { key: "panel", icon: "view_sidebar", label: root.t("desktop.edit.tab.panel") }
    ]

    VitrailSurface {
        anchors.fill: parent
        radius: 0
        tint: VitrailTokens.color("surface", "#1d2024")
        opacityLevel: VitrailTokens.opacity * 0.61
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("lg")
        spacing: VitrailTokens.gap("md")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("md")

            VitrailText {
                variant: "title"
                text: root.t("desktop.edit.title")
            }

            Item { Layout.fillWidth: true }

            VitrailTabs {
                objectName: "desktopEditTabs"

                tabs: root.tabs
                current: root.tab
                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                accent: VitrailTokens.color("primary", "#a8c7fa")
                onSelected: root.tabSelected(key)
            }

            Item { Layout.fillWidth: true }

            VitrailButton {
                objectName: "desktopEditDone"

                variant: "filled"
                icon: "check"
                text: root.t("desktop.edit.done")
                onClicked: root.finish()
            }
        }

        // The desktop tab: the desktop at 85%, with the palette below it.
        Item {
            id: desktopTab

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.tab === "desktop"

            VitrailSettingRow {
                id: syncRow

                objectName: "desktopEditSyncRow"
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                icon: "sync"
                label: root.t("desktop.edit.sync")
                description: root.t("desktop.edit.sync.help")

                VitrailSwitch {
                    objectName: "desktopEditSync"

                    checked: root.sync
                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                    accent: VitrailTokens.color("primary", "#a8c7fa")
                    onToggled: root.setSync(value)
                }
            }

            Item {
                id: stage

                anchors {
                    top: syncRow.bottom
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                }

                // The whole desktop, shrunk into the container. The animation
                // starts at 100% and settles at 85%.
                Item {
                    id: desktopFrame

                    anchors.centerIn: parent
                    width: stage.width * (0.85 + 0.15 * (1 - root.progress))
                    height: stage.height * (0.85 + 0.15 * (1 - root.progress))

                    readonly property real desktopScale: root.screenWidth > 0
                                                         ? desktopFrame.width / root.screenWidth : 0.4

                    VitrailSurface {
                        anchors.fill: parent
                        radius: VitrailTokens.radius
                        tint: VitrailTokens.color("surfaceHigh", "#282a2f")
                        opacityLevel: VitrailTokens.opacity * 0.39
                    }

                    Column {
                        anchors.centerIn: parent
                        visible: root.placed.length === 0
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            icon: "widgets"
                            size: "xl"
                            tone: "muted"
                        }

                        VitrailText {
                            variant: "content"
                            text: root.t("desktop.editor.empty")
                        }
                    }

                    Repeater {
                        model: root.placed

                        delegate: Item {
                            id: placedCard

                            required property var modelData
                            required property int index

                            readonly property var widget: root.meta(placedCard.modelData.id)
                            readonly property bool selected: root.selection === placedCard.modelData.id
                            readonly property real naturalWidth: Registry.widthOf(placedCard.modelData.id,
                                                                                  placedCard.modelData.size)
                            readonly property real cardHeight: {
                                var height = placedCard.modelData.size === "sm" ? VitrailTokens.desktopEdit.cardSm
                                           : (placedCard.modelData.size === "lg" ? VitrailTokens.desktopEdit.cardLg
                                                                                : VitrailTokens.desktopEdit.cardMd)
                                return Math.max(36, height * desktopFrame.desktopScale)
                            }
                            property real dragWidth: -1

                            objectName: "desktopEditWidget." + placedCard.modelData.id
                            z: grab.active || resize.active ? 2 : (placedCard.selected ? 1 : 0)
                            width: placedCard.dragWidth > 0 ? placedCard.dragWidth
                                                           : Math.min(desktopFrame.width,
                                                                      placedCard.naturalWidth * desktopFrame.desktopScale)
                            height: placedCard.cardHeight

                            Binding on x {
                                when: !grab.active
                                value: Math.max(0, Math.min(desktopFrame.width - placedCard.width,
                                                            placedCard.modelData.x * desktopFrame.width))
                            }
                            Binding on y {
                                when: !grab.active
                                value: Math.max(0, Math.min(desktopFrame.height - placedCard.height,
                                                            placedCard.modelData.y * desktopFrame.height))
                            }

                            Behavior on x {
                                enabled: !grab.active
                                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                            }
                            Behavior on y {
                                enabled: !grab.active
                                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                            }

                            VitrailSurface {
                                anchors.fill: parent
                                radius: VitrailTokens.radius * 0.75
                                tint: placedCard.selected ? VitrailTokens.color("primary", "#a8c7fa")
                                                          : VitrailTokens.color("surface", "#1d2024")
                                opacityLevel: VitrailTokens.opacity * (placedCard.selected ? 0.31 : 0.83)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: placedCard.widget ? placedCard.widget.icon : "widgets"
                                    size: placedCard.modelData.size === "lg" ? "md" : "sm"
                                    color: placedCard.selected
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("foreground", "#e2e2e9")
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: placedCard.modelData.size === "lg" ? "body" : "label"
                                        elide: Text.ElideRight
                                        text: root.labelOf(placedCard.modelData.id)
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        visible: placedCard.height > 52
                                        variant: "label"
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                        elide: Text.ElideRight
                                        text: root.t("panel.editor.size." + placedCard.modelData.size)
                                              + " · " + (placedCard.modelData.style === ""
                                                         ? root.t("panel.editor.style.default")
                                                         : root.variantLabel(placedCard.modelData.style))
                                    }
                                }
                            }

                            HoverHandler {
                                cursorShape: grab.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            }

                            TapHandler {
                                onTapped: root.selectWidget(placedCard.modelData.id)
                            }

                            DragHandler {
                                id: grab

                                target: placedCard
                                xAxis.minimum: 0
                                xAxis.maximum: Math.max(0, desktopFrame.width - placedCard.width)
                                yAxis.minimum: 0
                                yAxis.maximum: Math.max(0, desktopFrame.height - placedCard.height)

                                onActiveChanged: {
                                    if (!grab.active)
                                        root.moveWidget(placedCard.modelData.id, placedCard.x, placedCard.y,
                                                        placedCard.width, placedCard.height,
                                                        desktopFrame.width, desktopFrame.height)
                                }
                            }

                            // A corner drag asks the registry for the nearest
                            // size; the document never grows a size of its own.
                            Item {
                                objectName: "desktopResizeHandle"

                                property real startWidth: 0
                                visible: placedCard.selected

                                anchors {
                                    right: placedCard.right
                                    bottom: placedCard.bottom
                                    margins: -VitrailTokens.gap("xs")
                                }
                                width: VitrailTokens.desktopEdit.handle
                                height: VitrailTokens.desktopEdit.handle

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: "drag_indicator"
                                    size: "sm"
                                    color: VitrailTokens.color("primary", "#a8c7fa")
                                }

                                DragHandler {
                                    id: resize

                                    target: null

                                    onActiveChanged: {
                                        if (resize.active) {
                                            resize.parent.startWidth = placedCard.width
                                        } else {
                                            root.resizeWidget(placedCard.modelData.id,
                                                              placedCard.width / Math.max(0.01, desktopFrame.desktopScale))
                                            placedCard.dragWidth = -1
                                        }
                                    }

                                    onTranslationChanged: {
                                        if (!resize.active)
                                            return
                                        placedCard.dragWidth = Math.max(48 * desktopFrame.desktopScale,
                                                                        resize.parent.startWidth + resize.activeTranslation.x)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // The dock tab: every dock.ini option, the pinned list, and the place
        // the dock's widgets will take in the next phase.
        VitrailSurface {
            objectName: "desktopEditDock"

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.tab === "dock"
            radius: VitrailTokens.radius
            tint: VitrailTokens.color("surfaceHigh", "#282a2f")
            opacityLevel: VitrailTokens.opacity * 0.39

            Flickable {
                anchors.fill: parent
                anchors.margins: VitrailTokens.gap("md")
                contentHeight: dockColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: dockColumn

                    width: parent.width
                    spacing: VitrailTokens.gap("sm")

                    VitrailSettingRow {
                        icon: "dock"
                        label: root.t("dock.enabled")

                        VitrailSwitch {
                            objectName: "dockEnabled"

                            checked: root.dock.enabled === true
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onToggled: root.setDock("dockEnabled", value)
                        }
                    }

                    VitrailSettingRow {
                        icon: "vertical_align_bottom"
                        label: root.t("dock.edge")

                        VitrailSegmented {
                            objectName: "dockEdge"

                            options: root.dockEdgeOptions()
                            current: root.dock.edge
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onSelected: root.setDock("dockEdge", key)
                        }
                    }

                    VitrailSettingRow {
                        icon: "visibility_off"
                        label: root.t("dock.autohide")

                        VitrailSwitch {
                            objectName: "dockAutohide"

                            checked: root.dock.autohide === true
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onToggled: root.setDock("dockAutohide", value)
                        }
                    }

                    VitrailSettingRow {
                        icon: "space_dashboard"
                        label: root.t("dock.attach")

                        VitrailSegmented {
                            objectName: "dockAttached"

                            options: [{ key: "attached", label: root.t("dock.attached") },
                                      { key: "floating", label: root.t("dock.floating") }]
                            current: root.dock.attached !== false ? "attached" : "floating"
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onSelected: root.setDock("dockAttached", key === "attached")
                        }
                    }

                    VitrailSettingRow {
                        icon: "open_in_full"
                        label: root.t("dock.magnify")

                        VitrailSegmented {
                            objectName: "dockMagnify"

                            options: root.dockMagnifyOptions()
                            current: root.dockMagnifyStyle
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onSelected: root.setDock("dockMagnify", key)
                        }
                    }

                    VitrailSettingRow {
                        objectName: "dockMagnifyRangeRow"

                        icon: "straighten"
                        label: root.t("dock.magnifyRange")
                        // The range is the planet falloff's; individual has no
                        // neighbours to reach.
                        visible: root.dockMagnifyStyle === "planet"

                        VitrailSlider {
                            objectName: "dockMagnifyRange"

                            Layout.preferredWidth: 240
                            from: VitrailTokens.ranges.dockMagnifyRange.min
                            to: VitrailTokens.ranges.dockMagnifyRange.max
                            stepSize: VitrailTokens.ranges.dockMagnifyRange.step
                            value: root.dockMagnifyRange
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onMoved: root.setDock("dockMagnifyRange", value)
                        }
                    }

                    VitrailSettingRow {
                        objectName: "dockMagnifyScaleRow"

                        icon: "photo_size_select_large"
                        label: root.t("dock.magnifyScale")
                        visible: root.dockMagnifyStyle !== "none"

                        VitrailSlider {
                            objectName: "dockMagnifyScale"

                            Layout.preferredWidth: 240
                            from: VitrailTokens.ranges.dockMagnifyScale.min * 100
                            to: VitrailTokens.ranges.dockMagnifyScale.max * 100
                            stepSize: VitrailTokens.ranges.dockMagnifyScale.step * 100
                            value: root.dockMagnifyScale * 100
                            suffix: "%"
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onMoved: root.setDock("dockMagnifyScale", value / 100)
                        }
                    }

                    DockMagnifyPreview {
                        objectName: "dockMagnifyPreview"

                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: VitrailTokens.gap("xs")
                        visible: root.dockMagnifyStyle !== "none"
                        style: root.dockMagnifyStyle
                        range: root.dockMagnifyRange
                        factor: root.dockMagnifyScale
                    }

                    VitrailText {
                        Layout.topMargin: VitrailTokens.gap("sm")
                        variant: "label"
                        font.weight: Font.DemiBold
                        text: root.t("dock.pinned")
                    }

                    VitrailText {
                        visible: root.dockPinnedList.length === 0
                        variant: "label"
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("dock.pinned.empty")
                    }

                    Repeater {
                        model: root.dockPinnedList

                        delegate: RowLayout {
                            id: pinnedRow

                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "apps"
                                size: "sm"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                elide: Text.ElideRight
                                text: pinnedRow.modelData.name
                            }

                            VitrailButton {
                                objectName: "dockPinUp." + pinnedRow.index

                                variant: "plain"
                                size: "sm"
                                icon: "arrow_upward"
                                enabled: pinnedRow.index > 0
                                onClicked: root.moveDockPin(pinnedRow.index, -1)
                            }

                            VitrailButton {
                                objectName: "dockPinDown." + pinnedRow.index

                                variant: "plain"
                                size: "sm"
                                icon: "arrow_downward"
                                enabled: pinnedRow.index < root.dockPinnedList.length - 1
                                onClicked: root.moveDockPin(pinnedRow.index, 1)
                            }

                            VitrailButton {
                                objectName: "dockPinRemove." + pinnedRow.index

                                variant: "text"
                                tone: "error"
                                size: "sm"
                                icon: "delete"
                                onClicked: root.removeDockPin(pinnedRow.modelData)
                            }
                        }
                    }

                    // The widgets' place: prepared here, edited in the next phase.
                    VitrailSurface {
                        objectName: "dockWidgetArea"

                        Layout.fillWidth: true
                        Layout.topMargin: VitrailTokens.gap("sm")
                        implicitHeight: widgetNotice.implicitHeight + 2 * VitrailTokens.gap("md")
                        radius: VitrailTokens.radius * 0.85
                        tint: VitrailTokens.color("surface", "#1d2024")
                        opacityLevel: VitrailTokens.opacity * 0.83

                        Column {
                            id: widgetNotice

                            anchors.centerIn: parent
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                icon: "widgets"
                                size: "lg"
                                tone: "muted"
                            }

                            VitrailText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                variant: "label"
                                text: root.t("dock.widgets")
                            }

                            VitrailText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                variant: "label"
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                text: root.t("dock.widgetsNotice")
                            }
                        }
                    }
                }
            }
        }

        // The bar tab: its own look and the placement of its elements.
        BarLayoutTab {
            objectName: "editorBarTab"

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.tab === "bar"
            strings: root.strings
            prefs: root.prefs
            cacheDir: root.cacheDir
            element: root.element
            bar: root.bar
            monitors: root.monitors
            layoutText: root.barText
            positions: root.positionsText
            screenMonitor: root.screenMonitor !== "" ? root.screenMonitor : root.monitor
            componentFor: root.componentFor
            entryVisible: root.entryVisible
            onCommitted: function (text) {
                root.barText = text
                root.layoutChanged("bar", text)
            }
            onPositionsEdited: function (text) { root.setPositions(text) }
            onPrefChanged: function (key, value) { root.prefChanged(key, value) }
        }

        // The panel tab: one flat list of widgets, with visibility, order,
        // size, style and typography.
        PanelEditTab {
            objectName: "editorPanelTab"

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.tab === "panel"
            strings: root.strings
            fonts: root.fonts
            layoutText: root.panelText
            positions: root.positionsText
            screenMonitor: root.screenMonitor !== "" ? root.screenMonitor : root.monitor
            onCommitted: function (text) {
                root.panelText = text
                root.layoutChanged("panel", text)
            }
            onPositionsEdited: function (text) { root.setPositions(text) }
        }

        // The selected widget's size, variant and typography. The document is
        // the state, so every control is a whole write.
        VitrailSurface {
            objectName: "desktopEditInspector"

            Layout.fillWidth: true
            visible: root.tab === "desktop" && root.selectedEntry !== null
            implicitHeight: inspector.implicitHeight + 2 * VitrailTokens.gap("sm")
            radius: VitrailTokens.radius * 0.85
            tint: VitrailTokens.color("surfaceHigh", "#282a2f")
            opacityLevel: VitrailTokens.opacity * 0.83

            ColumnLayout {
                id: inspector

                anchors.fill: parent
                anchors.margins: VitrailTokens.gap("sm")
                spacing: VitrailTokens.gap("xs")

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailText {
                        variant: "body"
                        elide: Text.ElideRight
                        text: root.t("desktop.edit.selected") + ": "
                              + root.labelOf(root.selection)
                    }

                    VitrailSegmented {
                        objectName: "desktopEditSizes"

                        options: root.sizeOptions(root.selection)
                        current: root.selectedEntry ? root.selectedEntry.size : "md"
                        foreground: VitrailTokens.color("foreground", "#e2e2e9")
                        accent: VitrailTokens.color("primary", "#a8c7fa")
                        onSelected: root.setSize(root.selection, key)
                    }

                    VitrailSegmented {
                        objectName: "desktopEditStyles"

                        visible: root.styleOptions(root.selection).length <= 5
                        options: root.styleOptions(root.selection)
                        current: root.selectedEntry ? root.selectedEntry.style : ""
                        foreground: VitrailTokens.color("foreground", "#e2e2e9")
                        accent: VitrailTokens.color("primary", "#a8c7fa")
                        onSelected: root.setStyle(root.selection, key)
                    }

                    VitrailSelect {
                        objectName: "desktopEditStylesSelect"

                        visible: root.styleOptions(root.selection).length > 5
                        Layout.preferredWidth: 200
                        options: root.styleOptions(root.selection)
                        current: root.selectedEntry ? root.selectedEntry.style : ""
                        foreground: VitrailTokens.color("foreground", "#e2e2e9")
                        accent: VitrailTokens.color("primary", "#a8c7fa")
                        panel: VitrailTokens.color("surfaceHigh", "#282a2f")
                        onSelected: root.setStyle(root.selection, key)
                    }

                    Item { Layout.fillWidth: true }

                    VitrailButton {
                        objectName: "desktopEditRemove"

                        variant: "text"
                        tone: "error"
                        icon: "delete"
                        onClicked: root.removeWidget(root.selection)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailPicker {
                        objectName: "desktopEditFont"

                        Layout.preferredWidth: 240
                        label: root.t("desktop.editor.font")
                        searchHint: root.t("desktop.editor.font.search")
                        current: root.selectedEntry ? root.selectedEntry.font : ""
                        options: root.fontOptions()
                        foreground: VitrailTokens.color("foreground", "#e2e2e9")
                        accent: VitrailTokens.color("primary", "#a8c7fa")
                        panel: VitrailTokens.color("surfaceHigh", "#282a2f")
                        onSelected: root.setFont(root.selection, key)
                    }

                    VitrailSegmented {
                        objectName: "desktopEditWeights"

                        options: root.weightOptions()
                        current: root.selectedEntry ? root.selectedEntry.weight : ""
                        foreground: VitrailTokens.color("foreground", "#e2e2e9")
                        accent: VitrailTokens.color("primary", "#a8c7fa")
                        onSelected: root.setWeight(root.selection, key)
                    }

                    VitrailSwitch {
                        objectName: "desktopEditItalic"

                        checked: root.selectedEntry ? root.selectedEntry.italic : false
                        foreground: VitrailTokens.color("foreground", "#e2e2e9")
                        accent: VitrailTokens.color("primary", "#a8c7fa")
                        onToggled: root.setItalic(root.selection, value)
                    }

                    VitrailText {
                        variant: "label"
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("desktop.editor.italic")
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }

        // The bottom palette: four base widgets, each with its three variants.
        VitrailSurface {
            objectName: "desktopEditPalette"

            Layout.fillWidth: true
            visible: root.tab === "desktop"
            implicitHeight: paletteColumn.implicitHeight + 2 * VitrailTokens.gap("sm")
            radius: VitrailTokens.radius
            tint: VitrailTokens.color("surfaceHigh", "#282a2f")
            opacityLevel: VitrailTokens.opacity * 0.83

            ColumnLayout {
                id: paletteColumn

                anchors.fill: parent
                anchors.margins: VitrailTokens.gap("sm")
                spacing: VitrailTokens.gap("xs")

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailText {
                        variant: "label"
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("desktop.edit.palette")
                    }

                    Repeater {
                        model: root.paletteWidgets

                        delegate: VitrailButton {
                            required property string modelData

                            objectName: "desktopPalette." + modelData
                            variant: root.paletteWidget === modelData ? "tonal" : "text"
                            size: "sm"
                            icon: root.meta(modelData) ? root.meta(modelData).icon : "widgets"
                            text: root.labelOf(modelData)
                            onClicked: root.chooseWidget(modelData)
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")
                    visible: root.paletteWidget !== ""

                    VitrailText {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("desktop.edit.variants")
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        Repeater {
                            model: root.variants(root.paletteWidget)

                            delegate: VitrailButton {
                                required property string modelData

                                objectName: "desktopVariant." + root.paletteWidget + "." + modelData
                                variant: "outlined"
                                size: "sm"
                                text: root.variantLabel(modelData)
                                onClicked: root.chooseVariant(root.paletteWidget, modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
