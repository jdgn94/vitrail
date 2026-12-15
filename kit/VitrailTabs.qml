import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "base"
import "shapes.js" as Shapes

// Horizontal subcategory tabs. Supports `underline` (default, sliding bar
// underneath) and `pills` (tonal active pill, dashed outline when inactive).
// A tab is { key, label, icon, count }: `icon` is an optional Material Symbol
// before the label, drawn in the label's colour and opacity (accent when the
// tab is current, never filled).
//
// When the tabs do not fit the width the control was given, the row scrolls
// sideways under the indicator (wheel, drag or touch): nothing is cut off.
//
// Keyboard: one stop for the group; Left / Right move the current tab.
Item {
    id: root

    property var tabs: []
    property string current: ""
    property string variant: ""
    property bool stretch: false
    property color foreground: VitrailTokens.color("foreground", "#e2e2e9")
    property color accent: VitrailTokens.color("primary", "#a8c7fa")

    signal selected(string key)

    readonly property var style: VitrailStyle.resolve("tabs", root.variant)
    readonly property int currentIndex: root.tabs.findIndex(function (tab) {
        return tab.key === root.current
    })
    readonly property Item currentItem: items.count > 0 && root.currentIndex >= 0
                                        ? items.itemAt(root.currentIndex) : null
    property bool settled: false

    readonly property real naturalWidth: {
        var sum = 0
        var count = 0
        for (var i = 0; i < row.children.length; i++) {
            var child = row.children[i]
            if (child.isTab === true) {
                sum += child.implicitWidth
                count++
            }
        }
        return count > 0 ? sum + row.spacing * (count - 1) : 0
    }

    implicitHeight: root.style.pill ? VitrailTokens.swatch.filterPill + 4 : 40
    // What the tabs need; the row scrolls when the control is narrower.
    implicitWidth: root.stretch ? root.naturalWidth : row.implicitWidth
    // The scroll position, for a caller that draws its own affordance.
    readonly property real contentX: flick.contentX
    readonly property real contentWidth: row.width

    Component.onCompleted: Qt.callLater(function () { root.settled = true })
    // The chosen tab is always brought into view, however far the row was
    // scrolled.
    onCurrentChanged: revealing.restart()
    // The chosen item is shown again once the control has a width (a tab set
    // before the row was laid out).
    onWidthChanged: revealing.restart()

    // One tick after the change, so the items have their new positions. A timer
    // of our own, not Qt.callLater: a delayed call outlives the object it was
    // meant for and throws when the bar reloads.
    Timer {
        id: revealing

        interval: 0
        onTriggered: root.reveal(root.currentItem)
    }

    function reveal(item) {
        // Before the first layout there is no view to scroll in: the row would
        // end up scrolled past its own first item.
        if (!item || flick.width <= 0)
            return
        // Everything fits: there is nothing to reveal, and a row that was
        // scrolled while the control was narrower goes back to its start.
        if (flick.contentWidth <= flick.width) {
            flick.contentX = 0
            return
        }
        var left = item.x
        var right = item.x + item.width
        if (left < flick.contentX)
            flick.contentX = left
        else if (right > flick.contentX + flick.width)
            flick.contentX = right - flick.width
    }

    function step(delta) {
        if (root.tabs.length === 0)
            return
        var index = root.currentIndex < 0 ? 0
                                           : (root.currentIndex + delta + root.tabs.length) % root.tabs.length
        root.selected(root.tabs[index].key)
    }

    activeFocusOnTab: root.enabled
    Keys.onLeftPressed: root.step(-1)
    Keys.onRightPressed: root.step(1)

    Flickable {
        id: flick

        anchors.fill: parent
        clip: true
        contentWidth: row.width
        contentHeight: height
        interactive: contentWidth > width
        boundsBehavior: Flickable.StopAtBounds

        Behavior on contentX { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        WheelHandler {
            onWheel: function (event) {
                flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width,
                                                      flick.contentX - event.angleDelta.y - event.angleDelta.x))
            }
        }

        RowLayout {
            id: row

            width: Math.max(root.stretch ? root.naturalWidth : implicitWidth, flick.width)
            height: flick.height
            spacing: root.style.pill ? VitrailTokens.gap("sm") : 22

            Repeater {
                id: items

                model: root.tabs

                delegate: Item {
                    objectName: "tab" + index
                    id: tab

                    required property var modelData
                    required property int index

                    readonly property bool isTab: true
                    readonly property bool chosen: root.current === tab.modelData.key

                    Layout.fillHeight: !root.style.pill
                    Layout.fillWidth: root.stretch
                    Layout.minimumWidth: root.stretch ? tab.implicitWidth : -1
                    Layout.preferredWidth: root.stretch
                                           ? (flick.width > root.naturalWidth && root.tabs.length > 0
                                              ? Math.max(tab.implicitWidth, (flick.width - row.spacing * (root.tabs.length - 1)) / root.tabs.length)
                                              : tab.implicitWidth)
                                           : -1
                    Layout.preferredHeight: root.style.pill ? VitrailTokens.swatch.filterPill : -1
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: content.implicitWidth + (root.style.pill ? 2 * VitrailTokens.gap("md") : 0)

                    HoverHandler { id: tabHover }

                    Rectangle {
                        anchors.fill: parent
                        visible: root.style.pill
                        radius: height / 2
                        color: tab.chosen
                               ? VitrailTokens.solid(root.accent, VitrailTokens.card.pillFillAlpha, VitrailTokens.color("surfaceHigh", "#282a2f"))
                               : (tabHover.hovered
                                  ? VitrailTokens.solid("foreground", VitrailTokens.card.pillHoverAlpha, VitrailTokens.color("surfaceHigh", "#282a2f"))
                                  : "transparent")
                        border.width: tab.chosen ? 1 : 0
                        border.color: tab.chosen ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.34) : "transparent"

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    }

                    Shape {
                        anchors.fill: parent
                        visible: root.style.pill && root.style.dashed && !tab.chosen && tab.width > 0 && tab.height > 0
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            fillColor: "transparent"
                            strokeWidth: 1
                            strokeStyle: ShapePath.DashLine
                            dashPattern: [3, 3]
                            strokeColor: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, VitrailTokens.card.dashAlpha)

                            PathSvg { path: Shapes.outlinePath(tab.width, tab.height, tab.height / 2, 0, 0) }
                        }
                    }

                    Row {
                        id: content

                        anchors.centerIn: parent
                        spacing: root.style.pill ? VitrailTokens.gap("xs") : VitrailTokens.gap("sm")
                        opacity: tab.chosen ? 1 : 0.6

                        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("base") } }

                        VitrailIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: (tab.modelData.icon || "") !== ""
                            icon: tab.modelData.icon || ""
                            color: tab.chosen ? root.accent : root.foreground
                            pixelSize: root.style.pill ? VitrailTokens.size("body") : 18

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("base") } }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: tab.modelData.label
                            color: tab.chosen ? (root.style.pill ? root.foreground : root.accent) : root.foreground
                            font.pixelSize: root.style.pill ? VitrailTokens.size("label") : 13
                            font.weight: root.style.pill && tab.chosen ? Font.DemiBold : Font.Medium
                            font.family: VitrailTokens.fontFamily

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("base") } }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.style.pill && tab.modelData.count !== undefined && String(tab.modelData.count) !== ""
                            implicitWidth: countLabel.implicitWidth + 10
                            implicitHeight: countLabel.implicitHeight + 4
                            radius: height / 2
                            color: tab.chosen
                                   ? VitrailTokens.solid("foreground", 0.14, VitrailTokens.color("surfaceHigh", "#282a2f"))
                                   : VitrailTokens.solid("foreground", 0.08, VitrailTokens.color("surfaceHigh", "#282a2f"))

                            Text {
                                id: countLabel

                                anchors.centerIn: parent
                                text: tab.modelData.count !== undefined ? String(tab.modelData.count) : ""
                                color: root.foreground
                                font.pixelSize: Math.max(9, VitrailTokens.size("label") - 1)
                                font.family: VitrailTokens.fontFamily
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selected(tab.modelData.key)
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                visible: !root.stretch
            }
        }

        Rectangle {
            x: root.currentItem ? root.currentItem.x : 0
            y: flick.height - height
            width: root.currentItem ? root.currentItem.width : 0
            height: 3
            radius: height / 2
            visible: !root.style.pill && root.currentItem !== null
            color: root.accent

            Behavior on x { enabled: root.settled; NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }
            Behavior on width { enabled: root.settled; NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }
        }

        // Where the keyboard is.
        Rectangle {
            x: root.style.pill
               ? (root.currentItem ? root.currentItem.x : 0) - 2
               : (root.currentItem ? root.currentItem.x : 0) - VitrailTokens.gap("sm")
            y: root.style.pill
               ? (root.currentItem ? root.currentItem.y : 0) - 2
               : 2
            width: root.style.pill
                   ? (root.currentItem ? root.currentItem.width : 0) + 4
                   : (root.currentItem ? root.currentItem.width : 0) + 2 * VitrailTokens.gap("sm")
            height: root.style.pill
                    ? (root.currentItem ? root.currentItem.height : 0) + 4
                    : flick.height - 4
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: root.accent
            visible: root.activeFocus && root.currentItem !== null
        }
    }
}
