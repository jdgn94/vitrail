pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../layouts.js" as Layouts
import "../barview.js" as BarView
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

    function moveElement(id, delta) {
        root.commitBar({ order: Layouts.move(root.barDoc.order, id, delta) })
    }

    function moveGroupCycle(entry) {
        var groups = Layouts.groups("bar")
        var currentGroup = ""
        for (var i = 0; i < groups.length; i++) {
            var list = root.barDoc.order[groups[i]] || []
            if (list.indexOf(entry) >= 0) {
                currentGroup = groups[i]
                break
            }
        }
        if (currentGroup === "")
            return
        var nextGroup = groups[(groups.indexOf(currentGroup) + 1) % groups.length]
        var at = (root.barDoc.order[nextGroup] || []).length
        root.commitBar({ order: Layouts.moveTo(root.barDoc.order, entry, nextGroup, at, "bar") })
    }

    function addDivider() {
        root.commitBar({ order: Layouts.addDivider(root.barDoc.order, "center", undefined, "bar") })
    }

    function addChip() {
        var res = Layouts.newChip(root.barDoc.order, root.barDoc.chips, "end", "bar")
        root.commitBar({ order: res.order, chips: res.chips })
    }

    function removeEntry(entry) {
        if (Layouts.isChipToken(entry)) {
            var res = Layouts.removeChip(root.barDoc.order, root.barDoc.chips, Layouts.chipName(entry))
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
        if (Layouts.isChipToken(entry)) {
            var chip = Layouts.chipEntry(root.barDoc.chips, Layouts.chipName(entry))
            var count = chip && chip.members ? chip.members.length : 0
            return root.t("bar.editor.chip") + " (" + count + ")"
        }
        var widget = Layouts.find(entry, "bar")
        return root.t(widget ? widget.labelKey : entry)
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
                    Layout.fillWidth: true
                    visible: root.subTab === "elements"
                    spacing: VitrailTokens.gap("sm")

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailButton {
                            objectName: "studioBarAddDividerBtn"
                            Layout.fillWidth: true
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
                            variant: "tonal"
                            size: "sm"
                            icon: "link"
                            text: root.t("bar.editor.chip.add")
                            enabled: !root.busy
                            onClicked: root.addChip()
                        }
                    }

                    Repeater {
                        model: Layouts.groups("bar")

                        delegate: ColumnLayout {
                            id: groupSection

                            required property string modelData

                            readonly property var items: root.barDoc.order[groupSection.modelData] || []

                            Layout.fillWidth: true
                            spacing: VitrailTokens.popup.rowGap

                            VitrailText {
                                Layout.fillWidth: true
                                Layout.topMargin: VitrailTokens.gap("xs")
                                variant: "label"
                                fontWeight: "demibold"
                                color: VitrailTokens.color("primary")
                                text: root.t("bar.editor.group." + groupSection.modelData)
                            }

                            Repeater {
                                model: groupSection.items

                                delegate: Rectangle {
                                    id: elementRow

                                    required property string modelData
                                    required property int index

                                    readonly property bool isChip: Layouts.isChipToken(elementRow.modelData)
                                    readonly property bool isDivider: Layouts.isDivider(elementRow.modelData)
                                    readonly property bool isFixed: root.entryFixed(elementRow.modelData)
                                    readonly property bool shown: elementRow.isChip
                                                                  || root.barDoc.hidden.indexOf(elementRow.modelData) < 0
                                    readonly property bool hasSettings: !elementRow.isChip
                                                                        && !elementRow.isDivider
                                                                        && ElementsRegistry.has(elementRow.modelData)
                                    readonly property bool isFirst: elementRow.index === 0
                                    readonly property bool isLast: elementRow.index === groupSection.items.length - 1

                                    objectName: "studioBarElementRow-" + elementRow.modelData
                                    Layout.fillWidth: true
                                    implicitHeight: VitrailTokens.popup.rowHeight
                                    topLeftRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    topRightRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    bottomLeftRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    bottomRightRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                                    color: VitrailTokens.solid("foreground",
                                                               elementRow.shown ? VitrailTokens.popup.cardFillAlpha
                                                                                : VitrailTokens.popup.badgeInactiveAlpha * 0.5)
                                    border.width: 1
                                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: VitrailTokens.gap("sm")
                                        anchors.rightMargin: VitrailTokens.gap("xs")
                                        spacing: 2

                                        VitrailIcon {
                                            icon: root.entryIcon(elementRow.modelData)
                                            pixelSize: VitrailTokens.popup.rowIcon
                                            tone: elementRow.shown ? "primary" : "muted"
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: VitrailTokens.gap("xs")
                                            variant: "label"
                                            fontWeight: "medium"
                                            opacity: elementRow.shown ? 1 : 0.55
                                            elide: Text.ElideRight
                                            text: root.entryLabel(elementRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementGear-" + elementRow.modelData
                                            visible: elementRow.hasSettings
                                            variant: "text"
                                            size: "sm"
                                            icon: "settings"
                                            enabled: !root.busy
                                            onClicked: root.configureElementRequested(elementRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementGroup-" + elementRow.modelData
                                            visible: !elementRow.isFixed
                                            variant: "text"
                                            size: "sm"
                                            icon: "swap_horiz"
                                            enabled: !root.busy
                                            onClicked: root.moveGroupCycle(elementRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementUp-" + elementRow.modelData
                                            variant: "text"
                                            size: "sm"
                                            icon: "arrow_upward"
                                            enabled: !root.busy && elementRow.index > 0
                                            onClicked: root.moveElement(elementRow.modelData, -1)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementDown-" + elementRow.modelData
                                            variant: "text"
                                            size: "sm"
                                            icon: "arrow_downward"
                                            enabled: !root.busy && elementRow.index < groupSection.items.length - 1
                                            onClicked: root.moveElement(elementRow.modelData, 1)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementToggle-" + elementRow.modelData
                                            visible: !elementRow.isChip
                                            variant: "text"
                                            tone: elementRow.shown ? "primary" : "secondary"
                                            size: "sm"
                                            icon: elementRow.shown ? "visibility" : "visibility_off"
                                            enabled: !root.busy
                                            onClicked: root.toggleElement(elementRow.modelData)
                                        }

                                        VitrailButton {
                                            objectName: "studioBarElementRemove-" + elementRow.modelData
                                            visible: elementRow.isChip || elementRow.isDivider
                                            variant: "text"
                                            tone: "error"
                                            size: "sm"
                                            icon: "delete"
                                            enabled: !root.busy
                                            onClicked: root.removeEntry(elementRow.modelData)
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
