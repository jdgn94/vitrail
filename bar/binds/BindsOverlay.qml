pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "binds.js" as Binds

// The keybind cheatsheet: a search field and category filter chips over the
// shortcuts Hyprland reports, then the filtered list with keycap badges. The
// field keeps the keyboard: up and down move, Enter does nothing, Escape
// closes. Only kit components and tokens draw it.
Item {
    id: root

    property var strings: ({})
    // `[{mods, key, dispatcher, arg, description}]` from vitrail/binds.py.
    property var rows: []
    // False when hyprctl could not read Hyprland's binds.
    property bool available: true
    property alias query: field.text
    property string activeGroup: "all"
    property int current: 0

    signal dismissed()

    readonly property var groupOptions: Binds.groups(root.rows, root.t)
    readonly property var filtered: Binds.filterByGroup(root.rows, root.activeGroup, root.query)
    readonly property real listMax: VitrailTokens.field.height.md * 7

    implicitWidth: 520
    implicitHeight: body.implicitHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function move(step) {
        var count = root.filtered.length
        if (count === 0)
            return
        root.current = Math.max(0, Math.min(count - 1, root.current + step))
    }

    // The keys the field hands over before the text sees them.
    function handleKey(event) {
        switch (event.key) {
        case Qt.Key_Down:
            root.move(1)
            event.accepted = true
            return
        case Qt.Key_Up:
            root.move(-1)
            event.accepted = true
            return
        case Qt.Key_PageDown:
            root.move(5)
            event.accepted = true
            return
        case Qt.Key_PageUp:
            root.move(-5)
            event.accepted = true
            return
        case Qt.Key_Return:
        case Qt.Key_Enter:
            // Nothing to run here: the cheatsheet is a reference.
            event.accepted = true
            return
        case Qt.Key_Escape:
            event.accepted = true
            root.dismissed()
            return
        }
    }

    onQueryChanged: {
        root.current = 0
        list.positionViewAtBeginning()
    }
    onActiveGroupChanged: {
        root.current = 0
        list.positionViewAtBeginning()
    }
    onFilteredChanged: root.current = Math.min(root.current, Math.max(0, root.filtered.length - 1))
    onCurrentChanged: if (root.filtered.length > 0) list.positionViewAtIndex(root.current, ListView.Contain)

    Component.onCompleted: field.forceActiveFocus()

    Keys.onEscapePressed: root.dismissed()

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("md")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                Layout.alignment: Qt.AlignVCenter
                icon: "keyboard"
                tone: "primary"
            }

            VitrailText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                variant: "subtitle"
                font.weight: Font.DemiBold
                text: root.t("binds.title")
            }

            Rectangle {
                visible: root.available
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: VitrailTokens.popup.pillHeight
                implicitWidth: countBadgeText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                radius: height / 2
                color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                VitrailText {
                    id: countBadgeText

                    anchors.centerIn: parent
                    variant: "label"
                    font.weight: Font.DemiBold
                    color: VitrailTokens.color("primary")
                    text: root.t("binds.count").arg(root.filtered.length)
                }
            }
        }

        VitrailField {
            id: field

            Layout.fillWidth: true
            size: "md"
            leadingIcon: "search"
            placeholder: root.t("binds.search")
            onKeyPressed: function (event) { root.handleKey(event) }
        }

        Flickable {
            id: groupStrip

            objectName: "bindsGroups"
            Layout.fillWidth: true
            Layout.preferredHeight: groupRow.implicitHeight
            visible: root.available && root.groupOptions.length > 2
            clip: true
            contentWidth: groupRow.implicitWidth
            contentHeight: groupRow.implicitHeight
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds

            RowLayout {
                id: groupRow

                spacing: VitrailTokens.gap("xs")

                Repeater {
                    model: root.groupOptions

                    delegate: Rectangle {
                        id: chip

                        required property var modelData
                        readonly property bool active: root.activeGroup === chip.modelData.key

                        objectName: "bindsGroup_" + chip.modelData.key
                        implicitWidth: chipText.implicitWidth + 2 * VitrailTokens.gap("md")
                        implicitHeight: chipText.implicitHeight + VitrailTokens.gap("sm")
                        radius: height / 2
                        color: chip.active
                               ? VitrailTokens.color("primary")
                               : (chipMouse.containsMouse
                                  ? VitrailTokens.solid("foreground", 0.14)
                                  : VitrailTokens.solid("foreground", 0.08))
                        border.width: chip.active ? 0 : 1
                        border.color: VitrailTokens.solid("foreground", 0.14)

                        Behavior on color {
                            ColorAnimation { duration: VitrailTokens.duration("fast") }
                        }

                        VitrailText {
                            id: chipText

                            anchors.centerIn: parent
                            variant: "label"
                            font.weight: chip.active ? Font.DemiBold : Font.Medium
                            color: chip.active
                                   ? VitrailTokens.color("accentForeground")
                                   : VitrailTokens.color("foreground")
                            text: chip.modelData.label + " (" + chip.modelData.count + ")"
                        }

                        MouseArea {
                            id: chipMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.activeGroup = chip.modelData.key
                                root.current = 0
                            }
                        }
                    }
                }
            }
        }

        VitrailText {
            objectName: "bindsUnavailable"

            Layout.fillWidth: true
            Layout.preferredHeight: VitrailTokens.field.height.md
            visible: !root.available
            verticalAlignment: Text.AlignVCenter
            variant: "content"
            text: root.t("binds.unavailable")
        }

        VitrailText {
            objectName: "bindsEmpty"

            Layout.fillWidth: true
            Layout.preferredHeight: VitrailTokens.field.height.md
            visible: root.available && root.filtered.length === 0
            verticalAlignment: Text.AlignVCenter
            variant: "content"
            text: root.t("binds.empty")
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, root.listMax)
            visible: root.filtered.length > 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.filtered
            currentIndex: root.current
            spacing: VitrailTokens.gap("xs")

            delegate: Item {
                id: row

                required property var modelData
                required property int index

                readonly property bool selected: row.index === root.current

                width: ListView.view.width
                implicitHeight: Math.max(line.implicitHeight + 2 * VitrailTokens.gap("sm"),
                                        VitrailTokens.field.height.sm)

                Rectangle {
                    anchors.fill: parent
                    visible: row.selected
                    radius: Math.round(VitrailTokens.radius * 0.65)
                    color: VitrailTokens.solid("primary", 0.14)
                    border.width: 1
                    border.color: VitrailTokens.solid("primary", 0.34)
                }

                HoverHandler {
                    id: hover

                    onHoveredChanged: if (hover.hovered) root.current = row.index
                }

                RowLayout {
                    id: line

                    anchors.fill: parent
                    anchors.leftMargin: VitrailTokens.gap("sm")
                    anchors.rightMargin: VitrailTokens.gap("sm")
                    spacing: VitrailTokens.gap("md")

                    Item {
                        Layout.preferredWidth: Math.max(185, keysRow.implicitWidth)
                        Layout.minimumWidth: 185
                        Layout.alignment: Qt.AlignVCenter
                        implicitHeight: keysRow.implicitHeight

                        Row {
                            id: keysRow

                            anchors.verticalCenter: parent.verticalCenter
                            spacing: VitrailTokens.gap("xs")

                            Repeater {
                                model: Binds.keysOf(row.modelData)

                                delegate: Rectangle {
                                    id: keycap

                                    required property string modelData

                                    implicitWidth: capLabel.implicitWidth + 2 * VitrailTokens.gap("sm")
                                    implicitHeight: capLabel.implicitHeight + VitrailTokens.gap("xs")
                                    radius: Math.round(VitrailTokens.radius * 0.45)
                                    color: row.selected
                                           ? VitrailTokens.solid("primary", 0.22)
                                           : VitrailTokens.solid("foreground", 0.10)
                                    border.width: 1
                                    border.color: row.selected
                                                  ? VitrailTokens.solid("primary", 0.48)
                                                  : VitrailTokens.solid("foreground", 0.18)

                                    VitrailText {
                                        id: capLabel

                                        anchors.centerIn: parent
                                        variant: "label"
                                        font.weight: Font.DemiBold
                                        color: row.selected
                                               ? VitrailTokens.color("primary")
                                               : VitrailTokens.color("foreground")
                                        text: keycap.modelData
                                    }
                                }
                            }
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        variant: "content"
                        color: row.selected ? VitrailTokens.color("primary") : VitrailTokens.color("foreground")
                        elide: Text.ElideRight
                        text: Binds.label(row.modelData, root.t)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            VitrailText {
                variant: "label"
                text: root.t("binds.hint.navigate")
            }

            Item {
                Layout.fillWidth: true
            }

            VitrailText {
                variant: "label"
                text: root.t("binds.hint.close")
            }
        }
    }
}
