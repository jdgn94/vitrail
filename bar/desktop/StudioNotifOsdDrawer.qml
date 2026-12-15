pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../layouts.js" as Layouts
import "../barview.js" as BarView
import "../widgets.js" as Registry
import "../notifications/notifications.js" as Notifications
import "../osd/osd.js" as Osd

// Right-side floating rounded M3E drawer for Studio Editor notifications
// (toasts + notification panel) and volume/brightness OSD settings.
Rectangle {
    id: root

    property var strings: ({})
    property var prefs: ({})
    property string mode: "notifications"
    property string monitorName: ""
    property string positionsText: ""
    property string panelText: ""
    property bool busy: false

    property var pending: ({})
    property string localPanelText: ""
    property string pendingSide: ""
    property string pendingOsdEdge: ""

    signal prefChanged(string key, var value)
    signal positionChanged(string field, string value)
    signal panelLayoutChanged(string text)
    signal closeRequested()

    readonly property var panelDoc: Layouts.sanitize(root.localPanelText, "panel")
    readonly property var posDoc: BarView.document(root.positionsText)
    readonly property var posEntry: root.monitorName !== "" ? BarView.override(root.posDoc, root.monitorName) : null
    readonly property string effectiveBarEdge: {
        if (root.posEntry && typeof root.posEntry.edge === "string" && root.posEntry.edge !== "")
            return root.posEntry.edge
        return String(root.current("barEdge", "left"))
    }
    readonly property string activeNotifPos: String(root.current("notificationPosition", "top-right"))
    readonly property string activePanelSide: {
        if (root.pendingSide !== "")
            return root.pendingSide
        if (root.posEntry && typeof root.posEntry.notificationSide === "string" && root.posEntry.notificationSide !== "")
            return root.posEntry.notificationSide
        return Notifications.sideFor(root.activeNotifPos, root.effectiveBarEdge)
    }
    readonly property string activeOsdEdge: {
        if (root.pendingOsdEdge !== "")
            return root.pendingOsdEdge
        if (root.posEntry && typeof root.posEntry.osdEdge === "string" && root.posEntry.osdEdge !== "")
            return root.posEntry.osdEdge
        return Osd.edgeFor(root.activeNotifPos, root.effectiveBarEdge)
    }

    readonly property bool notifSnooze: root.boolPref("notificationSnooze", true)
    readonly property bool notifDnd: root.boolPref("notificationDnd", false)
    readonly property bool osdKeys: root.boolPref("osdKeys", true)

    implicitWidth: 344
    implicitHeight: Math.min(720, header.implicitHeight + contentCol.implicitHeight + 3 * VitrailTokens.gap("md"))
    radius: Math.round(VitrailTokens.radius * 1.25)
    color: VitrailTokens.solid("surface", 0.96)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", 0.14)
    clip: true

    Component.onCompleted: root.localPanelText = root.panelText
    onPanelTextChanged: root.localPanelText = root.panelText
    onPositionsTextChanged: {
        root.pendingSide = ""
        root.pendingOsdEdge = ""
    }
    onPrefsChanged: {
        var next = Object.assign({}, root.pending)
        var changed = false
        for (var key in next) {
            if (root.prefs && String(next[key]) === String(root.prefs[key])) {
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

    function current(key, fallback) {
        if (root.pending[key] !== undefined)
            return root.pending[key]
        var value = root.prefs ? root.prefs[key] : undefined
        return value === undefined || value === "" ? fallback : value
    }

    function boolPref(key, fallback) {
        var value = root.current(key, undefined)
        if (value === undefined)
            return fallback
        if (typeof value === "boolean")
            return value
        return String(value).toLowerCase() === "true"
    }

    function numPref(key, fallback) {
        var value = Number(root.current(key, fallback))
        return isFinite(value) ? value : fallback
    }

    function choose(key, value) {
        var next = Object.assign({}, root.pending)
        next[key] = value
        root.pending = next
        root.prefChanged(key, value)
    }

    function setPosition(field, value) {
        if (field === "notificationSide")
            root.pendingSide = value
        else if (field === "osdEdge")
            root.pendingOsdEdge = value
        root.positionChanged(field, value)
    }

    function togglePanelWidget(id) {
        var nextHidden = Layouts.toggle(root.panelDoc.hidden, id)
        var text = Layouts.write(root.localPanelText, "", { hidden: nextHidden }, "panel")
        if (text !== null) {
            root.localPanelText = text
            root.panelLayoutChanged(text)
        }
    }

    function movePanelWidget(id, delta) {
        var nextOrder = Layouts.move(root.panelDoc.order, id, delta)
        var text = Layouts.write(root.localPanelText, "", { order: nextOrder }, "panel")
        if (text !== null) {
            root.localPanelText = text
            root.panelLayoutChanged(text)
        }
    }

    function widgetMeta(id) {
        return Registry.find(id, "panel")
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            id: header

            icon: root.mode === "osd" ? "volume_up" : "notifications"
            title: root.mode === "osd" ? root.t("studio.osd.title") : root.t("studio.notif.title")
            subtitle: root.mode === "osd" ? root.t("studio.osd.subtitle") : root.t("studio.notif.subtitle")

            VitrailButton {
                objectName: "studioNotifClose"
                variant: "plain"
                size: "sm"
                icon: "close"
                enabled: !root.busy
                onClicked: root.closeRequested()
            }
        }

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: contentCol

                width: scroller.width > 0 ? scroller.width : root.implicitWidth - 2 * VitrailTokens.gap("md")
                spacing: VitrailTokens.gap("md")

                // --- NOTIFICATIONS MODE --------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.mode === "notifications"
                    spacing: VitrailTokens.gap("md")

                    // 1. Toast popups
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "notifications_active"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.notif.toasts")
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            opacity: 0.72
                            text: root.t("studio.notif.corner")
                        }

                        // Visual 2x2 corner selector
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: VitrailTokens.gap("sm")
                            rowSpacing: VitrailTokens.gap("sm")

                            Repeater {
                                model: [
                                    { key: "top-left", atTop: true, atLeft: true, label: root.t("studio.notif.corner.top-left") },
                                    { key: "top-right", atTop: true, atLeft: false, label: root.t("studio.notif.corner.top-right") },
                                    { key: "bottom-left", atTop: false, atLeft: true, label: root.t("studio.notif.corner.bottom-left") },
                                    { key: "bottom-right", atTop: false, atLeft: false, label: root.t("studio.notif.corner.bottom-right") }
                                ]

                                delegate: Rectangle {
                                    id: cornerTile

                                    required property var modelData

                                    readonly property bool active: root.activeNotifPos === modelData.key

                                    objectName: "studioNotifCorner-" + modelData.key
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: 62
                                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                                    color: cornerTile.active
                                           ? VitrailTokens.solid("primary", cornerHover.hovered
                                                                            ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                            : VitrailTokens.popup.cardActiveAlpha)
                                           : VitrailTokens.solid("foreground", cornerHover.hovered
                                                                               ? VitrailTokens.popup.cardHoverAlpha
                                                                               : VitrailTokens.popup.cardFillAlpha)
                                    border.width: 1
                                    border.color: cornerTile.active
                                                  ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                                  : (cornerHover.hovered
                                                     ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                                     : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                    HoverHandler {
                                        id: cornerHover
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

                                            Rectangle {
                                                width: 18
                                                height: 6
                                                radius: 3
                                                x: cornerTile.modelData.atLeft ? 5 : parent.width - width - 5
                                                y: cornerTile.modelData.atTop ? 5 : parent.height - height - 5
                                                color: cornerTile.active
                                                       ? VitrailTokens.color("primary")
                                                       : VitrailTokens.solid("foreground", 0.38)
                                            }
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            variant: "label"
                                            fontWeight: cornerTile.active ? "demibold" : "medium"
                                            elide: Text.ElideRight
                                            text: cornerTile.modelData.label
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.choose("notificationPosition", cornerTile.modelData.key)
                                    }
                                }
                            }
                        }

                        VitrailSlider {
                            objectName: "studioNotifMaxSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.notifications.max")
                            from: VitrailTokens.ranges.notifications.min
                            to: VitrailTokens.ranges.notifications.max
                            stepSize: VitrailTokens.ranges.notifications.step
                            value: root.numPref("notificationMax", VitrailTokens.ranges.notifications.value)
                            onMoved: (value) => root.choose("notificationMax", Math.round(value))
                        }

                        PopupCard {
                            icon: "snooze"
                            active: root.notifSnooze
                            title: root.t("bar.notifications.snooze")

                            trailing: VitrailSwitch {
                                objectName: "studioNotifSnoozeSwitch"
                                enabled: !root.busy
                                checked: root.notifSnooze
                                onToggled: (value) => root.choose("notificationSnooze", value)
                            }
                        }

                        PopupCard {
                            icon: "notifications_off"
                            active: root.notifDnd
                            tone: root.notifDnd ? "warning" : "muted"
                            title: root.t("studio.notif.dnd")
                            caption: root.t("studio.notif.dndHelp")

                            trailing: VitrailSwitch {
                                objectName: "studioNotifDndSwitch"
                                enabled: !root.busy
                                checked: root.notifDnd
                                onToggled: (value) => root.choose("notificationDnd", value)
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    // 2. Notification panel
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "view_sidebar"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.notif.panel")
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            opacity: 0.72
                            text: root.t("studio.notif.panelSide")
                        }

                        VitrailSegmented {
                            objectName: "studioPanelSideSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: [
                                { key: "left", icon: "left_panel_open", label: root.t("bar.edge.left") },
                                { key: "right", icon: "right_panel_open", label: root.t("bar.edge.right") }
                            ]
                            current: root.activePanelSide
                            onSelected: (key) => root.setPosition("notificationSide", key)
                        }

                        VitrailSlider {
                            objectName: "studioPanelSizeSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.panelSize")
                            suffix: " px"
                            from: VitrailTokens.ranges.panel.min
                            to: VitrailTokens.ranges.panel.max
                            stepSize: VitrailTokens.ranges.panel.step
                            value: root.numPref("panelSize", VitrailTokens.ranges.panel.value)
                            onMoved: (value) => root.choose("panelSize", Math.round(value))
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            opacity: 0.72
                            text: root.t("studio.notif.panelWidgets")
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.popup.rowGap

                            Repeater {
                                model: root.panelDoc.order

                                delegate: Rectangle {
                                    id: widgetRow

                                    required property string modelData
                                    required property int index

                                    readonly property var meta: root.widgetMeta(modelData)
                                    readonly property bool shown: root.panelDoc.hidden.indexOf(modelData) < 0
                                    readonly property bool isFirst: index === 0
                                    readonly property bool isLast: index === root.panelDoc.order.length - 1

                                    objectName: "studioPanelWidgetRow-" + modelData
                                    Layout.fillWidth: true
                                    implicitHeight: VitrailTokens.popup.rowHeight + 6
                                    topLeftRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    topRightRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    bottomLeftRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    bottomRightRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    color: VitrailTokens.solid("foreground",
                                                               widgetRow.shown ? VitrailTokens.popup.cardFillAlpha
                                                                               : VitrailTokens.popup.badgeInactiveAlpha * 0.5)
                                    border.width: 1
                                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: VitrailTokens.gap("sm")
                                        anchors.rightMargin: VitrailTokens.gap("xs")
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailIcon {
                                            icon: widgetRow.meta ? widgetRow.meta.icon : "widgets"
                                            pixelSize: VitrailTokens.popup.rowIcon
                                            tone: widgetRow.shown ? "primary" : "muted"
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "label"
                                            fontWeight: "medium"
                                            opacity: widgetRow.shown ? 1 : 0.58
                                            elide: Text.ElideRight
                                            text: root.t(widgetRow.meta ? widgetRow.meta.labelKey : widgetRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioPanelWidgetUp-" + widgetRow.modelData
                                            variant: "text"
                                            size: "sm"
                                            icon: "arrow_upward"
                                            enabled: !root.busy && widgetRow.index > 0
                                            onClicked: root.movePanelWidget(widgetRow.modelData, -1)
                                        }

                                        VitrailButton {
                                            objectName: "studioPanelWidgetDown-" + widgetRow.modelData
                                            variant: "text"
                                            size: "sm"
                                            icon: "arrow_downward"
                                            enabled: !root.busy && widgetRow.index < root.panelDoc.order.length - 1
                                            onClicked: root.movePanelWidget(widgetRow.modelData, 1)
                                        }

                                        VitrailSwitch {
                                            objectName: "studioPanelWidgetToggle-" + widgetRow.modelData
                                            enabled: !root.busy
                                            checked: widgetRow.shown
                                            onToggled: () => root.togglePanelWidget(widgetRow.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // --- OSD MODE ------------------------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.mode === "osd"
                    spacing: VitrailTokens.gap("md")

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "tune"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                fontWeight: "demibold"
                                text: root.t("studio.osd.edge")
                            }
                        }

                        // Visual 4-edge selector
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
                                    id: edgeTile

                                    required property var modelData

                                    readonly property bool active: root.activeOsdEdge === modelData.key

                                    objectName: "studioOsdEdge-" + modelData.key
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: 46
                                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                                    color: edgeTile.active
                                           ? VitrailTokens.solid("primary", edgeHover.hovered
                                                                            ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                            : VitrailTokens.popup.cardActiveAlpha)
                                           : VitrailTokens.solid("foreground", edgeHover.hovered
                                                                               ? VitrailTokens.popup.cardHoverAlpha
                                                                               : VitrailTokens.popup.cardFillAlpha)
                                    border.width: 1
                                    border.color: edgeTile.active
                                                  ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                                  : (edgeHover.hovered
                                                     ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                                     : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                    HoverHandler {
                                        id: edgeHover
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: VitrailTokens.gap("sm")
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailIcon {
                                            icon: edgeTile.modelData.icon
                                            size: "sm"
                                            tone: edgeTile.active ? "primary" : "muted"
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "label"
                                            fontWeight: edgeTile.active ? "demibold" : "medium"
                                            elide: Text.ElideRight
                                            text: edgeTile.modelData.label
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.setPosition("osdEdge", edgeTile.modelData.key)
                                    }
                                }
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            opacity: 0.72
                            text: root.t("bar.osd.size")
                        }

                        VitrailSegmented {
                            objectName: "studioOsdSizeSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: [
                                { key: "sm", label: root.t("bar.osd.size.sm") },
                                { key: "md", label: root.t("bar.osd.size.md") },
                                { key: "lg", label: root.t("bar.osd.size.lg") }
                            ]
                            current: String(root.current("osdSize", VitrailTokens.osd.size))
                            onSelected: (key) => root.choose("osdSize", key)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        PopupCard {
                            icon: "volume_up"
                            active: root.osdKeys
                            title: root.t("bar.osd.keys")

                            trailing: VitrailSwitch {
                                objectName: "studioOsdKeysSwitch"
                                enabled: !root.busy
                                checked: root.osdKeys
                                onToggled: (value) => root.choose("osdKeys", value)
                            }
                        }

                        VitrailSlider {
                            objectName: "studioOsdKeyTimeSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.osd.keyTime")
                            suffix: " ms"
                            from: VitrailTokens.ranges.osdKey.min
                            to: VitrailTokens.ranges.osdKey.max
                            stepSize: VitrailTokens.ranges.osdKey.step
                            value: root.numPref("osdKeyTime", VitrailTokens.ranges.osdKey.value)
                            onMoved: (value) => root.choose("osdKeyTime", Math.round(value))
                        }

                        VitrailSlider {
                            objectName: "studioOsdHotZoneSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.osd.hotZone")
                            suffix: " px"
                            from: VitrailTokens.ranges.osdHot.min
                            to: VitrailTokens.ranges.osdHot.max
                            stepSize: VitrailTokens.ranges.osdHot.step
                            value: root.numPref("osdHotZone", VitrailTokens.ranges.osdHot.value)
                            onMoved: (value) => root.choose("osdHotZone", Math.round(value))
                        }

                        VitrailSlider {
                            objectName: "studioOsdStepSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.osd.step")
                            suffix: "%"
                            from: VitrailTokens.ranges.osdStep.min
                            to: VitrailTokens.ranges.osdStep.max
                            stepSize: VitrailTokens.ranges.osdStep.step
                            value: root.numPref("osdStep", VitrailTokens.ranges.osdStep.value)
                            onMoved: (value) => root.choose("osdStep", Math.round(value))
                        }

                        VitrailSlider {
                            objectName: "studioOsdBrightnessStepSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("bar.osd.brightnessStep")
                            suffix: "%"
                            from: VitrailTokens.ranges.osdBrightnessStep.min
                            to: VitrailTokens.ranges.osdBrightnessStep.max
                            stepSize: VitrailTokens.ranges.osdBrightnessStep.step
                            value: root.numPref("osdBrightnessStep", VitrailTokens.ranges.osdBrightnessStep.value)
                            onMoved: (value) => root.choose("osdBrightnessStep", Math.round(value))
                        }
                    }
                }
            }
        }
    }

    // Global busy lock overlay
    Item {
        id: busyOverlay

        objectName: "studioNotifBusyOverlay"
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
