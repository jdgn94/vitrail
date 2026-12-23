import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import "base"
import "shapes.js" as Shapes

// Dropdown for a list of { key, label, icon?, iconPath? } entries, in the look
// of VitrailField: an outlined box with the label in the notch, the current
// value and a chevron that turns when the menu is open. An option with an
// `iconPath` (an application icon file) draws that picture instead of the
// Material `icon`.
//
// The menu is born on the field: the current option sits at the field's
// height, the ones before it above and the rest below, so opening it never
// cuts the list against the window. It is as wide as its longest option and
// slides back inside the window's margin when it would not fit. Its rows are
// pills like the tray menu's, with a check on the current one.
//
// Keys (box focused): Down / Up / Enter / Space open it; with it open, Up /
// Down / Home / End move the highlight, Enter picks, Escape closes, and
// typing letters jumps to the option that starts with them.
FocusScope {
    id: root

    property string label: ""
    property var options: []
    property string current: ""
    // Field variant (outline / filled); empty inherits the style default.
    property string variant: ""
    property color foreground: VitrailTokens.color("foreground", "#e2e2e9")
    property color accent: VitrailTokens.color("primary", "#a8c7fa")
    property color panel: VitrailTokens.color("surfaceHigh", "#1d2024")

    signal selected(string key)

    readonly property var style: VitrailStyle.resolve("field", root.variant)
    readonly property int currentIndex: root.indexOfKey(root.current)
    readonly property var currentOption: root.currentIndex >= 0 ? root.options[root.currentIndex] : null
    readonly property string currentLabel: root.currentOption ? root.currentOption.label : ""
    readonly property string currentIconPath: root.currentOption && root.currentOption.iconPath
                                                 ? String(root.currentOption.iconPath) : ""
    readonly property bool currentHasIcon: root.currentOption !== null
                                           && (!!root.currentOption.icon || root.currentIconPath !== "")
    // The menu is shown (set as it starts to open, cleared as it starts to close).
    property bool expanded: false
    // Row under the keyboard or the pointer.
    property int highlighted: -1
    readonly property bool active: root.expanded || root.activeFocus
    readonly property bool hasLabel: root.label !== ""
    readonly property bool floated: root.hasLabel && (root.active || root.currentLabel !== "")
    readonly property int duration: VitrailTokens.duration(root.style.motion)
    readonly property real padX: VitrailTokens.gap("md")
    readonly property real boxHeight: VitrailTokens.field.height.md
    readonly property real radius: Math.min(VitrailTokens.radius, root.boxHeight / 2)
    readonly property real iconPx: VitrailTokens.size("subtitle")
    readonly property color ink: root.foreground
    readonly property color ring: root.active ? root.accent : VitrailTokens.color("muted")
    readonly property int maxRows: 8
    readonly property var surface: VitrailVariants.surface[VitrailTokens.surfaceMode] || VitrailVariants.surface.glass
    // The menu is born on the field: the current option sits at the field's
    // height, the options before it above and the rest below. Its width comes
    // from the longest option and both sides stop at the window's margin.
    readonly property real popupPad: VitrailTokens.gap("xs")
    readonly property real menuMargin: VitrailTokens.gap("sm")
    readonly property real rowHeight: VitrailTokens.size("body") + 2 * VitrailTokens.gap("sm")
                                      + VitrailTokens.gap("xs")
    readonly property int anchorIndex: Math.max(0, root.currentIndex)
    readonly property real windowWidth: root.Window.window ? root.Window.window.width : 600
    readonly property real windowHeight: root.Window.window ? root.Window.window.height : 600
    readonly property real widestRow: {
        var widest = 0
        for (var i = 0; i < root.options.length; i++) {
            var label = root.options[i].label === undefined ? "" : String(root.options[i].label)
            widest = Math.max(widest, rowMetrics.advanceWidth(label))
        }
        return widest + 2 * root.iconPx + 2 * VitrailTokens.gap("sm") + 2 * VitrailTokens.gap("md")
    }
    readonly property real menuWidth: {
        var limit = root.windowWidth - 2 * root.menuMargin
        return Math.min(limit, Math.max(root.width, root.widestRow + 2 * root.popupPad))
    }
    readonly property real menuHeight: {
        var rows = Math.min(root.options.length, root.maxRows)
        var fit = Math.floor((root.windowHeight - 2 * root.menuMargin) / root.rowHeight)
        return Math.max(1, Math.min(rows, fit)) * root.rowHeight
    }
    // Where the current row ends up inside the menu: the list is scrolled to
    // centre it (ListView.Center) and stops at the ends, so a long list still
    // puts the option in use on the field. Mirrors ListView's clamps.
    readonly property real anchorOffset: {
        var total = root.options.length * root.rowHeight
        var at = root.anchorIndex * root.rowHeight
        if (total <= root.menuHeight)
            return at
        var scroll = Math.max(0, Math.min(total - root.menuHeight,
                                          at - (root.menuHeight - root.rowHeight) / 2))
        return at - scroll
    }

    // 0 = label resting in the box, 1 = floating on the border.
    property real labelLift: root.floated ? 1 : 0
    property string typed: ""
    // Bumped when the menu opens, so its position is measured against where
    // the field is now (a page may have scrolled since the last time).
    property int menuEpoch: 0

    // An icon file path as an Image source, leaving absolute/file/qrc URLs be.
    function iconSource(path) {
        var value = String(path || "")
        if (value === "")
            return ""
        return /^(\/|file:|qrc:)/.test(value) ? value : "file://" + value
    }

    function indexOfKey(key) {
        for (var i = 0; i < root.options.length; i++) {
            if (root.options[i].key === key)
                return i
        }
        return -1
    }

    function open() {
        if (root.expanded || root.options.length === 0)
            return
        root.highlighted = Math.max(0, root.currentIndex)
        root.menuEpoch += 1
        popup.open()
    }

    // The popup's y so that the current row is centred on the field, then
    // clamped to stay inside the window. `epoch` is the binding's trigger.
    function menuY(epoch) {
        var wanted = root.boxHeight / 2
                     - (root.popupPad + root.anchorOffset + root.rowHeight / 2)
        var top = root.mapToItem(null, 0, 0).y
        var limit = root.windowHeight - root.menuMargin - root.menuHeight - 2 * root.popupPad - top
        return Math.max(root.menuMargin - top, Math.min(wanted, limit))
    }

    // Left edges flush; a menu wider than the space to its right slides back
    // until both sides are inside the window.
    function menuX(epoch) {
        var left = root.mapToItem(null, 0, 0).x
        var limit = root.windowWidth - root.menuMargin - root.menuWidth - left
        return Math.max(root.menuMargin - left, Math.min(0, limit))
    }

    // Once the menu is placed, the list scrolls so the current row sits on the
    // field even when the window forced the menu above it; the ends of the
    // list are as far as it goes. Runs after the popup is on screen.
    function placeList() {
        if (root.options.length === 0)
            return
        var total = root.options.length * root.rowHeight
        var maxScroll = Math.max(0, total - root.menuHeight)
        var offset = root.boxHeight / 2 - popup.y
        var wanted = root.popupPad + root.anchorIndex * root.rowHeight + root.rowHeight / 2 - offset
        list.contentY = Math.max(0, Math.min(maxScroll, wanted))
    }

    function close() {
        popup.close()
    }

    function pick(index) {
        if (index < 0 || index >= root.options.length)
            return
        root.selected(root.options[index].key)
        root.close()
    }

    function move(index) {
        root.highlighted = Math.max(0, Math.min(root.options.length - 1, index))
        list.positionViewAtIndex(root.highlighted, ListView.Contain)
    }

    // Jumps to the first option whose label starts with what was typed.
    function jump(text) {
        root.typed += text.toLowerCase()
        typing.restart()
        for (var i = 0; i < root.options.length; i++) {
            if (String(root.options[i].label).toLowerCase().indexOf(root.typed) === 0) {
                if (root.expanded)
                    root.move(i)
                else
                    root.selected(root.options[i].key)
                return
            }
        }
    }

    implicitWidth: VitrailTokens.size("display") * 8
    implicitHeight: root.boxHeight
    activeFocusOnTab: true
    opacity: root.enabled ? 1 : 0.45

    Behavior on labelLift { NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic } }

    Keys.onPressed: function (event) {
        var key = event.key
        event.accepted = true
        if (key === Qt.Key_Escape && root.expanded) {
            root.close()
        } else if (!root.expanded && (key === Qt.Key_Down || key === Qt.Key_Up || key === Qt.Key_Return
                                      || key === Qt.Key_Enter || key === Qt.Key_Space || key === Qt.Key_F4)) {
            root.open()
        } else if (root.expanded && key === Qt.Key_Down) {
            root.move(root.highlighted + 1)
        } else if (root.expanded && key === Qt.Key_Up) {
            root.move(root.highlighted - 1)
        } else if (root.expanded && key === Qt.Key_Home) {
            root.move(0)
        } else if (root.expanded && key === Qt.Key_End) {
            root.move(root.options.length - 1)
        } else if (root.expanded && (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space)) {
            root.pick(root.highlighted)
        } else if (event.text.length === 1 && event.text.trim() !== "" && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
            root.jump(event.text)
        } else {
            event.accepted = false
        }
    }

    Timer {
        id: typing

        interval: VitrailTokens.duration("typeahead")
        onTriggered: root.typed = ""
    }

    FontMetrics {
        id: labelMetrics

        font.pixelSize: VitrailTokens.size("label")
        font.family: VitrailTokens.fontFamily
    }

    FontMetrics {
        id: rowMetrics

        font.pixelSize: VitrailTokens.size("body")
        font.family: VitrailTokens.fontFamily
    }

    Item {
        id: box

        width: root.width
        height: root.boxHeight

        Rectangle {
            id: fill

            anchors.fill: parent
            topLeftRadius: root.radius
            topRightRadius: root.radius
            bottomLeftRadius: root.style.indicator ? 0 : root.radius
            bottomRightRadius: root.style.indicator ? 0 : root.radius
            color: {
                var c = VitrailTokens.color(root.style.role)
                return Qt.rgba(c.r, c.g, c.b, root.style.fill)
            }
        }

        // The state layer under the pointer.
        Rectangle {
            anchors.fill: parent
            topLeftRadius: fill.topLeftRadius
            topRightRadius: fill.topRightRadius
            bottomLeftRadius: fill.bottomLeftRadius
            bottomRightRadius: fill.bottomRightRadius
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, hover.hovered && !root.active ? root.style.hover : 0)

            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
        }

        Shape {
            id: outline

            readonly property real inset: root.style.focus / 2
            readonly property real notchPad: VitrailTokens.gap("xs")
            property real stroke: root.active ? root.style.focus : root.style.border

            visible: !root.style.indicator
            x: outline.inset
            y: outline.inset
            width: box.width - 2 * outline.inset
            height: box.height - 2 * outline.inset
            preferredRendererType: Shape.CurveRenderer

            Behavior on stroke { NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic } }

            ShapePath {
                fillColor: "transparent"
                strokeWidth: outline.stroke
                strokeColor: root.active ? root.accent : hover.hovered ? root.ink : VitrailTokens.color("muted")

                Behavior on strokeColor { ColorAnimation { duration: root.duration } }

                PathSvg {
                    path: Shapes.outlinePath(outline.width, outline.height, root.radius - outline.inset,
                                             floatingLabel.x - outline.notchPad - outline.inset,
                                             root.hasLabel && root.style.notch
                                             ? (floatingLabel.width + 2 * outline.notchPad) * root.labelLift : 0)
                }
            }
        }

        // Filled variant: a line along the bottom, the accent on focus.
        Rectangle {
            visible: root.style.indicator
            y: box.height - (root.active ? root.style.focus : root.style.border)
            width: box.width
            height: root.active ? root.style.focus : root.style.border
            color: root.ring
        }

        HoverHandler {
            id: hover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: {
                root.forceActiveFocus()
                if (root.expanded)
                    root.close()
                else
                    root.open()
            }
        }

        Item {
            id: leading

            readonly property string iconPath: root.currentIconPath

            visible: root.currentHasIcon
            x: root.padX
            width: root.iconPx
            height: root.iconPx
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: leadingImage

                objectName: "leadingImage"
                anchors.fill: parent
                source: root.iconSource(leading.iconPath)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                visible: source != "" && status === Image.Ready
            }

            VitrailIcon {
                anchors.centerIn: parent
                visible: !(leadingImage.source != "" && leadingImage.status === Image.Ready)
                pixelSize: root.iconPx
                icon: root.currentOption && root.currentOption.icon ? root.currentOption.icon : ""
                color: root.ink
            }
        }

        VitrailText {
            id: valueText

            x: root.padX + (leading.visible ? root.iconPx + VitrailTokens.gap("sm") : 0)
            anchors.verticalCenter: parent.verticalCenter
            width: chevron.x - x - VitrailTokens.gap("xs")
            elide: Text.ElideRight
            family: root.currentOption && root.currentOption.fontFamily ? root.currentOption.fontFamily : ""
            color: root.ink
            // Under a resting label the value waits for the label to rise.
            opacity: root.hasLabel ? root.labelLift : 1
            text: root.currentLabel
        }

        VitrailText {
            id: floatingLabel

            readonly property real restY: (root.boxHeight - labelMetrics.height) / 2
            readonly property real floatY: root.style.notch ? -labelMetrics.height / 2 : VitrailTokens.gap("xs")

            visible: root.hasLabel
            x: root.padX + (root.style.notch ? Math.max(root.padX, root.radius + outline.notchPad) - root.padX : 0) * root.labelLift
            y: restY + (floatY - restY) * root.labelLift
            width: Math.min(implicitWidth, chevron.x - x - VitrailTokens.gap("xs"))
            elide: Text.ElideRight
            font.pixelSize: Math.round(VitrailTokens.size("body") + (VitrailTokens.size("label") - VitrailTokens.size("body")) * root.labelLift)
            color: root.active ? root.accent : VitrailTokens.color("muted")
            text: root.label

            Behavior on color { ColorAnimation { duration: root.duration } }
        }

        VitrailIcon {
            id: chevron

            objectName: "chevron"
            anchors.right: parent.right
            anchors.rightMargin: VitrailTokens.gap("sm")
            anchors.verticalCenter: parent.verticalCenter
            pixelSize: root.iconPx
            icon: "expand_more"
            color: root.active ? root.accent : VitrailTokens.color("muted")
            rotation: root.expanded ? 180 : 0

            Behavior on rotation { NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: root.duration } }
        }
    }

    Popup {
        id: popup

        objectName: "popup"
        x: root.menuX(root.menuEpoch)
        y: root.menuY(root.menuEpoch)
        width: root.menuWidth
        padding: root.popupPad
        focus: false
        closePolicy: Popup.CloseOnPressOutsideParent | Popup.CloseOnEscape
        transformOrigin: Popup.Center
        implicitHeight: root.menuHeight + 2 * root.popupPad
        onAboutToShow: {
            root.expanded = true
            // The list scrolls to the option in use once the menu is placed.
            Qt.callLater(root.placeList)
        }
        onAboutToHide: root.expanded = false

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.duration; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: VitrailTokens.motion.smooth.scale; to: 1; duration: root.duration; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
            NumberAnimation { property: "scale"; to: VitrailTokens.motion.smooth.scale; duration: VitrailTokens.duration("fast") }
        }

        background: Rectangle {
            radius: root.radius
            color: root.panel
            border.width: root.surface.border
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.surface.edge)
        }

        contentItem: ListView {
            id: list

            readonly property real rowHeight: root.rowHeight

            objectName: "options"
            model: root.options
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            spacing: 0

            delegate: Item {
                id: row

                required property var modelData
                required property int index

                readonly property bool chosen: row.index === root.currentIndex

                width: list.width
                height: list.rowHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: VitrailTokens.gap("xs") / 2
                    radius: height / 2
                    color: root.ink
                    opacity: root.highlighted === row.index ? root.style.hover + root.style.hover : 0

                    Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("fast") } }
                }

                RowLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    x: VitrailTokens.gap("md")
                    width: parent.width - 2 * VitrailTokens.gap("md")
                    spacing: VitrailTokens.gap("sm")

                    Item {
                        id: rowIcon

                        readonly property string iconPath: row.modelData && row.modelData.iconPath
                                                           ? String(row.modelData.iconPath) : ""

                        visible: !!row.modelData.icon || rowIcon.iconPath !== ""
                        Layout.preferredWidth: root.iconPx
                        Layout.preferredHeight: root.iconPx

                        Image {
                            id: rowImage

                            objectName: "rowImage"
                            anchors.fill: parent
                            source: root.iconSource(rowIcon.iconPath)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            cache: true
                            visible: source != "" && status === Image.Ready
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            visible: !(rowImage.source != "" && rowImage.status === Image.Ready)
                            pixelSize: root.iconPx
                            icon: row.modelData.icon || ""
                            color: row.chosen ? root.accent : root.ink
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        family: row.modelData.fontFamily ? row.modelData.fontFamily : ""
                        color: row.chosen ? root.accent : root.ink
                        font.weight: row.chosen ? Font.DemiBold : Font.Normal
                        text: row.modelData.label
                    }

                    VitrailIcon {
                        visible: row.chosen
                        pixelSize: root.iconPx
                        icon: "check"
                        color: root.accent
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.highlighted = row.index
                    onClicked: root.pick(row.index)
                }
            }
        }
    }
}
