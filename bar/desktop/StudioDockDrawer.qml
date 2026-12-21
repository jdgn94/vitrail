pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../dock"
import "../dock/dock.js" as Dock
import "../kit"
import "../kit/base"

// Right-side floating rounded M3E drawer for the Studio Editor's Dock tool:
// enable toggle, 4-edge visual selector, attached/floating look, auto-hide,
// notification badges, magnification mode & live preview, dock clock widget,
// and pinned apps list with reorder/unpin actions.
Rectangle {
    id: root

    property var strings: ({})
    property var dock: ({})
    property bool busy: false

    property var pending: ({})

    signal prefChanged(string key, var value)
    signal closeRequested()

    readonly property bool dockEnabled: root.boolVal("dockEnabled", "enabled", false)
    readonly property string dockEdge: String(root.val("dockEdge", "edge", "bottom"))
    readonly property bool dockAttached: root.boolVal("dockAttached", "attached", true)
    readonly property bool dockAutohide: root.boolVal("dockAutohide", "autohide", false)
    readonly property bool dockNotify: root.boolVal("dockNotify", "notify", true)
    readonly property string dockMagnifyStyle: Dock.magnifyStyle(root.val("dockMagnify", "magnify", "planet"))
    readonly property int dockMagnifyRange: Math.max(VitrailTokens.ranges.dockMagnifyRange.min,
                                                     Math.min(VitrailTokens.ranges.dockMagnifyRange.max,
                                                              Math.round(root.numVal("dockMagnifyRange", "magnifyRange",
                                                                                     VitrailTokens.dock.magnify.range))))
    readonly property real dockMagnifyScale: Math.max(VitrailTokens.ranges.dockMagnifyScale.min,
                                                      Math.min(VitrailTokens.ranges.dockMagnifyScale.max,
                                                               root.numVal("dockMagnifyScale", "magnifyScale",
                                                                           VitrailTokens.dock.magnify.scale)))
    readonly property var dockWidgetsList: Dock.parseWidgets(root.val("dockWidgets", "widgets", ""))
    readonly property bool dockClockEnabled: Dock.hasWidget(root.dockWidgetsList, "clock")
    readonly property string dockClockPosition: Dock.widgetPosition(root.dockWidgetsList, "clock")
    readonly property bool dockMediaEnabled: Dock.hasWidget(root.dockWidgetsList, "media")
    readonly property string dockMediaPosition: Dock.widgetPosition(root.dockWidgetsList, "media")
    readonly property var dockPinnedList: Dock.parsePinned(root.val("dockPinned", "pinned", ""))

    implicitWidth: 344
    implicitHeight: Math.min(720, header.implicitHeight + contentCol.implicitHeight + 3 * VitrailTokens.gap("md"))
    radius: Math.round(VitrailTokens.radius * 1.25)
    color: VitrailTokens.solid("surface", 0.96)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", 0.14)
    clip: true

    onDockChanged: {
        var fieldMap = {
            dockEnabled: "enabled",
            dockEdge: "edge",
            dockAttached: "attached",
            dockAutohide: "autohide",
            dockNotify: "notify",
            dockMagnify: "magnify",
            dockMagnifyRange: "magnifyRange",
            dockMagnifyScale: "magnifyScale",
            dockWidgets: "widgets",
            dockPinned: "pinned"
        }
        var next = Object.assign({}, root.pending)
        var changed = false
        for (var key in next) {
            var field = fieldMap[key]
            if (field && root.dock && String(next[key]) === String(root.dock[field])) {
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

    function val(prefKey, dockField, fallback) {
        if (root.pending[prefKey] !== undefined)
            return root.pending[prefKey]
        var value = root.dock ? root.dock[dockField] : undefined
        return value === undefined || value === "" ? fallback : value
    }

    function boolVal(prefKey, dockField, fallback) {
        var value = root.val(prefKey, dockField, undefined)
        if (value === undefined)
            return fallback
        if (typeof value === "boolean")
            return value
        return String(value).toLowerCase() === "true"
    }

    function numVal(prefKey, dockField, fallback) {
        var value = Number(root.val(prefKey, dockField, fallback))
        return isFinite(value) ? value : fallback
    }

    function choose(key, value) {
        var next = Object.assign({}, root.pending)
        next[key] = value
        root.pending = next
        root.prefChanged(key, value)
    }

    function setDockClock(enabled) {
        root.choose("dockWidgets",
                    Dock.serializeWidgets(Dock.setWidget(root.dockWidgetsList, "clock",
                                                         enabled, root.dockClockPosition)))
    }

    function setDockClockPosition(position) {
        root.choose("dockWidgets",
                    Dock.serializeWidgets(Dock.setWidget(root.dockWidgetsList, "clock",
                                                         true, position)))
    }

    function setDockMedia(enabled) {
        root.choose("dockWidgets",
                    Dock.serializeWidgets(Dock.setWidget(root.dockWidgetsList, "media",
                                                         enabled, root.dockMediaPosition)))
    }

    function setDockMediaPosition(position) {
        root.choose("dockWidgets",
                    Dock.serializeWidgets(Dock.setWidget(root.dockWidgetsList, "media",
                                                         true, position)))
    }

    function movePin(index, delta) {
        root.choose("dockPinned",
                    Dock.serializePinned(Dock.move(root.dockPinnedList, index, index + delta)))
    }

    function removePin(entry) {
        root.choose("dockPinned",
                    Dock.serializePinned(Dock.togglePin(root.dockPinnedList, entry)))
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            id: header

            icon: "dock"
            title: root.t("desktop.edit.tab.dock")
            subtitle: (root.dockEnabled ? root.t("studio.dock.enabled") : root.t("studio.dock.disabled"))
                      + " · " + root.t("dock.edge." + root.dockEdge)

            VitrailButton {
                objectName: "studioDockClose"
                variant: "plain"
                size: "sm"
                icon: "close"
                enabled: !root.busy
                onClicked: root.closeRequested()
            }
        }

        Flickable {
            id: scroller

            objectName: "studioDockScroller"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: contentCol

                width: scroller.width > 0 ? scroller.width : root.implicitWidth - 2 * VitrailTokens.gap("md")
                spacing: VitrailTokens.gap("sm")

                // 1. Enable dock
                PopupCard {
                    icon: "dock"
                    active: root.dockEnabled
                    title: root.t("dock.enabled")

                    trailing: VitrailSwitch {
                        objectName: "studioDockEnabled"
                        enabled: !root.busy
                        checked: root.dockEnabled
                        onToggled: (value) => root.choose("dockEnabled", value)
                    }
                }

                // 2. Position 4-edge visual selector
                VitrailText {
                    Layout.fillWidth: true
                    Layout.topMargin: VitrailTokens.gap("xs")
                    variant: "label"
                    fontWeight: "demibold"
                    opacity: 0.8
                    text: root.t("dock.edge")
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: VitrailTokens.gap("sm")
                    rowSpacing: VitrailTokens.gap("sm")

                    Repeater {
                        model: [
                            { key: "bottom", icon: "bottom_panel_open", label: root.t("dock.edge.bottom") },
                            { key: "top", icon: "top_panel_open", label: root.t("dock.edge.top") },
                            { key: "left", icon: "left_panel_open", label: root.t("dock.edge.left") },
                            { key: "right", icon: "right_panel_open", label: root.t("dock.edge.right") }
                        ]

                        delegate: Rectangle {
                            id: dockEdgeTile

                            required property var modelData

                            readonly property bool active: root.dockEdge === dockEdgeTile.modelData.key

                            objectName: "studioDockEdge-" + dockEdgeTile.modelData.key
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 46
                            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                            color: dockEdgeTile.active
                                   ? VitrailTokens.solid("primary", dockEdgeHover.hovered
                                                                    ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                    : VitrailTokens.popup.cardActiveAlpha)
                                   : VitrailTokens.solid("foreground", dockEdgeHover.hovered
                                                                       ? VitrailTokens.popup.cardHoverAlpha
                                                                       : VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: dockEdgeTile.active
                                          ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                          : (dockEdgeHover.hovered
                                             ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                             : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                            HoverHandler {
                                id: dockEdgeHover
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: dockEdgeTile.modelData.icon
                                    size: "sm"
                                    tone: dockEdgeTile.active ? "primary" : "muted"
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    fontWeight: dockEdgeTile.active ? "demibold" : "medium"
                                    elide: Text.ElideRight
                                    text: dockEdgeTile.modelData.label
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.choose("dockEdge", dockEdgeTile.modelData.key)
                            }
                        }
                    }
                }

                // 3. Style & behavior
                VitrailText {
                    Layout.fillWidth: true
                    Layout.topMargin: VitrailTokens.gap("xs")
                    variant: "label"
                    fontWeight: "demibold"
                    opacity: 0.8
                    text: root.t("studio.dock.look")
                }

                VitrailSegmented {
                    objectName: "studioDockAttachedSeg"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    enabled: !root.busy
                    options: [
                        { key: "attached", label: root.t("dock.attached") },
                        { key: "floating", label: root.t("dock.floating") }
                    ]
                    current: root.dockAttached ? "attached" : "floating"
                    onSelected: (key) => root.choose("dockAttached", key === "attached")
                }

                PopupCard {
                    icon: "visibility_off"
                    active: root.dockAutohide
                    title: root.t("dock.autohide")

                    trailing: VitrailSwitch {
                        objectName: "studioDockAutohideSwitch"
                        enabled: !root.busy
                        checked: root.dockAutohide
                        onToggled: (value) => root.choose("dockAutohide", value)
                    }
                }

                PopupCard {
                    icon: "notifications"
                    active: root.dockNotify
                    title: root.t("dock.notify")
                    caption: root.t("dock.notify.help")

                    trailing: VitrailSwitch {
                        objectName: "studioDockNotifySwitch"
                        enabled: !root.busy
                        checked: root.dockNotify
                        onToggled: (value) => root.choose("dockNotify", value)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                // 4. Magnification
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailIcon {
                        icon: "open_in_full"
                        size: "sm"
                        tone: "primary"
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        fontWeight: "demibold"
                        text: root.t("dock.magnify")
                    }
                }

                VitrailSegmented {
                    objectName: "studioDockMagnifySeg"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    enabled: !root.busy
                    options: [
                        { key: "none", label: root.t("dock.magnify.none") },
                        { key: "planet", label: root.t("dock.magnify.planet") },
                        { key: "individual", label: root.t("dock.magnify.individual") }
                    ]
                    current: root.dockMagnifyStyle
                    onSelected: (key) => root.choose("dockMagnify", key)
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: root.dockMagnifyStyle !== "none"
                    clip: false
                    implicitHeight: magnifyPreview.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    DockMagnifyPreview {
                        id: magnifyPreview

                        objectName: "studioDockMagnifyPreview"
                        anchors.centerIn: parent
                        style: root.dockMagnifyStyle
                        range: root.dockMagnifyRange
                        factor: root.dockMagnifyScale
                    }
                }

                VitrailSlider {
                    objectName: "studioDockMagnifyRangeSlider"
                    Layout.fillWidth: true
                    size: "sm"
                    visible: root.dockMagnifyStyle === "planet"
                    enabled: !root.busy
                    label: root.t("dock.magnifyRange")
                    from: VitrailTokens.ranges.dockMagnifyRange.min
                    to: VitrailTokens.ranges.dockMagnifyRange.max
                    stepSize: VitrailTokens.ranges.dockMagnifyRange.step
                    value: root.dockMagnifyRange
                    onMoved: (value) => root.choose("dockMagnifyRange", Math.round(value))
                }

                VitrailSlider {
                    objectName: "studioDockMagnifyScaleSlider"
                    Layout.fillWidth: true
                    size: "sm"
                    visible: root.dockMagnifyStyle !== "none"
                    enabled: !root.busy
                    label: root.t("dock.magnifyScale")
                    suffix: "%"
                    from: Math.round(VitrailTokens.ranges.dockMagnifyScale.min * 100)
                    to: Math.round(VitrailTokens.ranges.dockMagnifyScale.max * 100)
                    stepSize: Math.round(VitrailTokens.ranges.dockMagnifyScale.step * 100)
                    value: Math.round(root.dockMagnifyScale * 100)
                    onMoved: (value) => root.choose("dockMagnifyScale", Math.round(value) / 100)
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                // 5. Dock widgets (clock & media)
                PopupCard {
                    icon: "schedule"
                    active: root.dockClockEnabled
                    title: root.t("dock.widgets")
                    caption: root.t("panel.widget.clock")

                    trailing: VitrailSwitch {
                        objectName: "studioDockClockSwitch"
                        enabled: !root.busy
                        checked: root.dockClockEnabled
                        onToggled: (value) => root.setDockClock(value)
                    }

                    VitrailSegmented {
                        objectName: "studioDockClockPosSeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        visible: root.dockClockEnabled
                        enabled: !root.busy
                        options: [
                            { key: "start", label: root.t("dock.widget.position.start") },
                            { key: "end", label: root.t("dock.widget.position.end") }
                        ]
                        current: root.dockClockPosition
                        onSelected: (key) => root.setDockClockPosition(key)
                    }
                }

                PopupCard {
                    icon: "play_circle"
                    active: root.dockMediaEnabled
                    title: root.t("panel.widget.media")
                    caption: root.t("dock.widget.media.help")

                    trailing: VitrailSwitch {
                        objectName: "studioDockMediaSwitch"
                        enabled: !root.busy
                        checked: root.dockMediaEnabled
                        onToggled: (value) => root.setDockMedia(value)
                    }

                    VitrailSegmented {
                        objectName: "studioDockMediaPosSeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        visible: root.dockMediaEnabled
                        enabled: !root.busy
                        options: [
                            { key: "start", label: root.t("dock.widget.position.start") },
                            { key: "end", label: root.t("dock.widget.position.end") }
                        ]
                        current: root.dockMediaPosition
                        onSelected: (key) => root.setDockMediaPosition(key)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                // 6. Pinned apps
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailIcon {
                        icon: "apps"
                        size: "sm"
                        tone: "primary"
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        fontWeight: "demibold"
                        text: root.t("dock.pinned")
                    }

                    Rectangle {
                        implicitHeight: VitrailTokens.popup.pillHeight
                        implicitWidth: pinCountText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                        radius: height / 2
                        color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                        VitrailText {
                            id: pinCountText

                            anchors.centerIn: parent
                            variant: "label"
                            fontWeight: "demibold"
                            color: VitrailTokens.color("primary")
                            text: String(root.dockPinnedList.length)
                        }
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.dockPinnedList.length === 0
                    variant: "label"
                    opacity: 0.65
                    wrapMode: Text.WordWrap
                    text: root.t("dock.pinned.empty")
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.dockPinnedList.length > 0
                    spacing: VitrailTokens.popup.rowGap

                    Repeater {
                        model: root.dockPinnedList

                        delegate: Rectangle {
                            id: pinRow

                            required property var modelData
                            required property int index

                            readonly property bool isFirst: pinRow.index === 0
                            readonly property bool isLast: pinRow.index === root.dockPinnedList.length - 1

                            objectName: "studioDockPinRow-" + pinRow.index
                            Layout.fillWidth: true
                            implicitHeight: VitrailTokens.popup.rowHeight
                            topLeftRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            topRightRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            bottomLeftRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            bottomRightRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: VitrailTokens.gap("sm")
                                anchors.rightMargin: VitrailTokens.gap("xs")
                                spacing: 2

                                VitrailIcon {
                                    icon: "apps"
                                    pixelSize: VitrailTokens.popup.rowIcon
                                    tone: "primary"
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: VitrailTokens.gap("xs")
                                    variant: "label"
                                    fontWeight: "medium"
                                    elide: Text.ElideRight
                                    text: pinRow.modelData.name
                                }

                                VitrailButton {
                                    objectName: "studioDockPinUp-" + pinRow.index
                                    variant: "text"
                                    size: "sm"
                                    icon: "arrow_upward"
                                    enabled: !root.busy && pinRow.index > 0
                                    onClicked: root.movePin(pinRow.index, -1)
                                }

                                VitrailButton {
                                    objectName: "studioDockPinDown-" + pinRow.index
                                    variant: "text"
                                    size: "sm"
                                    icon: "arrow_downward"
                                    enabled: !root.busy && pinRow.index < root.dockPinnedList.length - 1
                                    onClicked: root.movePin(pinRow.index, 1)
                                }

                                VitrailButton {
                                    objectName: "studioDockPinRemove-" + pinRow.index
                                    variant: "text"
                                    tone: "error"
                                    size: "sm"
                                    icon: "close"
                                    enabled: !root.busy
                                    onClicked: root.removePin(pinRow.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Global busy lock overlay
    Item {
        id: busyOverlay

        objectName: "studioDockBusyOverlay"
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
