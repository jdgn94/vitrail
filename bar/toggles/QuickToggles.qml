pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "toggles.js" as Toggles

// Quick toggles widget: Wi-Fi, Bluetooth, Mic, Airplane, DND, Caffeine, Dark,
// VPN, and Modes, rendered in M3E grid, pill, or compact styles for both the
// notification panel and the desktop.
Item {
    id: root

    property bool wifiOn: false
    property bool bluetoothOn: false
    property bool bluetoothPresent: false
    property bool micMuted: false
    property bool dnd: false
    property bool airplaneOn: false
    property bool caffeineOn: false
    property bool darkOn: VitrailTokens.dark
    property bool vpnOn: false
    property bool modeActive: false
    property string activeModeName: ""

    property string size: "md"
    property string style: ""
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    property real bgOpacity: 1.0
    property bool framed: false
    property var items: null
    property int columns: -1
    property bool showLabels: true
    property bool interactive: true
    property bool previewSample: false
    property var strings: ({})

    signal toggled(string key)

    readonly property string effectiveStyle: root.style !== ""
                                           ? root.style
                                           : (root.framed ? "grid" : "pill")
    readonly property var defaultItems: root.framed
                                        ? Toggles.DEFAULT_DESKTOP_ITEMS
                                        : Toggles.DEFAULT_PANEL_ITEMS
    readonly property var effectiveItems: Toggles.cleanItems(root.items, root.defaultItems)
    readonly property var visibleKeys: {
        var list = root.effectiveItems
        var out = []
        for (var i = 0; i < list.length; i++) {
            var key = list[i]
            if (key === "bluetooth" && !root.bluetoothPresent && !root.previewSample)
                continue
            out.push(key)
        }
        return out
    }
    readonly property int effectiveColumns: root.columns >= 2 && root.columns <= 4
                                            ? root.columns
                                            : (root.visibleKeys.length <= 4 ? 2 : 3)

    implicitWidth: root.effectiveStyle === "grid" ? gridBox.implicitWidth
                 : (root.effectiveStyle === "pill" ? pillBox.implicitWidth : compactBox.implicitWidth)
    implicitHeight: root.effectiveStyle === "grid" ? gridBox.implicitHeight
                  : (root.effectiveStyle === "pill" ? pillBox.implicitHeight : compactBox.implicitHeight)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function isKeyActive(key) {
        if (root.previewSample)
            return key === "wifi" || key === "bluetooth" || key === "dark"
        if (key === "wifi") return root.wifiOn
        if (key === "bluetooth") return root.bluetoothOn
        if (key === "mic") return root.micMuted
        if (key === "airplane") return root.airplaneOn
        if (key === "dnd") return root.dnd
        if (key === "caffeine") return root.caffeineOn
        if (key === "dark") return root.darkOn
        if (key === "vpn") return root.vpnOn
        if (key === "modes") return root.modeActive
        return false
    }

    function stateTextFor(key, active) {
        if (key === "modes" && active && root.activeModeName !== "")
            return root.activeModeName
        return active ? root.t("toggles.state.on") : root.t("toggles.state.off")
    }

    // --- Grid style ----------------------------------------------------------
    Item {
        id: gridBox

        readonly property real pad: root.framed ? VitrailTokens.gap("md") : 0

        anchors.fill: parent
        visible: root.effectiveStyle === "grid"
        implicitWidth: 380
        implicitHeight: gridLayout.implicitHeight + 2 * gridBox.pad

        Rectangle {
            anchors.fill: parent
            visible: root.framed
            radius: Math.round(VitrailTokens.radius * 0.9)
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        GridLayout {
            id: gridLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: gridBox.pad
            columns: root.effectiveColumns
            columnSpacing: VitrailTokens.gap("sm")
            rowSpacing: VitrailTokens.gap("sm")

            Repeater {
                model: root.effectiveStyle === "grid" ? root.visibleKeys : []

                delegate: Rectangle {
                    id: gridTile

                    required property string modelData

                    readonly property string key: gridTile.modelData
                    readonly property var info: Toggles.meta(gridTile.key)
                    readonly property bool active: root.isKeyActive(gridTile.key)
                    readonly property string toneRole: gridTile.info.toneOn || "primary"
                    readonly property string iconName: gridTile.active ? gridTile.info.iconOn : gridTile.info.iconOff
                    readonly property real padY: root.size === "sm" ? VitrailTokens.gap("xs")
                                               : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm"))

                    objectName: "quickToggle_" + gridTile.key
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    implicitHeight: Math.max(44, gridTileRow.implicitHeight + 2 * gridTile.padY)
                    radius: Math.round(VitrailTokens.radius * 0.85)
                    color: gridTile.active
                           ? VitrailTokens.solid(gridTile.toneRole, gridTileHover.hovered ? 0.28 : 0.22)
                           : VitrailTokens.solid("foreground", gridTileHover.hovered ? 0.11 : 0.06)
                    border.width: 1
                    border.color: gridTile.active
                                  ? VitrailTokens.solid(gridTile.toneRole, 0.42)
                                  : VitrailTokens.solid("foreground", 0.10)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    RowLayout {
                        id: gridTileRow

                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: root.showLabels ? parent.left : undefined
                        anchors.right: root.showLabels ? parent.right : undefined
                        anchors.horizontalCenter: root.showLabels ? undefined : parent.horizontalCenter
                        anchors.leftMargin: VitrailTokens.gap("sm")
                        anchors.rightMargin: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("sm")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: gridTile.active
                                   ? Qt.alpha(VitrailTokens.color(gridTile.toneRole, VitrailTokens.color("primary", "#a8c7fa")), 0.20)
                                   : VitrailTokens.solid("foreground", 0.08)

                            VitrailIcon {
                                anchors.centerIn: parent
                                pixelSize: 16
                                container: false
                                icon: gridTile.iconName
                                color: gridTile.active
                                       ? VitrailTokens.color(gridTile.toneRole, VitrailTokens.color("primary", "#a8c7fa"))
                                       : VitrailTokens.color("muted", "#9aa0a6")
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.showLabels
                            spacing: 0

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight
                                          : (gridTile.active ? "medium" : "regular")
                                italic: root.italic
                                color: gridTile.active
                                       ? VitrailTokens.color("foreground", "#e2e2e9")
                                       : VitrailTokens.color("muted", "#9aa0a6")
                                elide: Text.ElideRight
                                text: root.t(gridTile.info.labelKey)
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                font.pixelSize: Math.max(10, VitrailTokens.size("label") - 1)
                                opacity: gridTile.active ? 0.92 : 0.65
                                color: gridTile.active
                                       ? VitrailTokens.color(gridTile.toneRole, VitrailTokens.color("primary", "#a8c7fa"))
                                       : VitrailTokens.color("muted", "#9aa0a6")
                                elide: Text.ElideRight
                                text: root.stateTextFor(gridTile.key, gridTile.active)
                            }
                        }
                    }

                    HoverHandler {
                        id: gridTileHover
                        enabled: root.interactive
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.interactive) root.toggled(gridTile.key)
                    }
                }
            }
        }
    }

    // --- Pill style ----------------------------------------------------------
    Item {
        id: pillBox

        readonly property real pad: root.framed ? VitrailTokens.gap("xs") : 0

        anchors.fill: parent
        visible: root.effectiveStyle === "pill"
        implicitWidth: Math.max(240, root.visibleKeys.length * 48 + 2 * pillBox.pad)
        implicitHeight: pillRow.implicitHeight + 2 * pillBox.pad

        Rectangle {
            anchors.fill: parent
            visible: root.framed
            radius: height / 2
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        RowLayout {
            id: pillRow

            anchors.fill: parent
            anchors.margins: pillBox.pad
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.effectiveStyle === "pill" ? root.visibleKeys : []

                delegate: Rectangle {
                    id: pillTile

                    required property string modelData

                    readonly property string key: pillTile.modelData
                    readonly property var info: Toggles.meta(pillTile.key)
                    readonly property bool active: root.isKeyActive(pillTile.key)
                    readonly property string toneRole: pillTile.info.toneOn || "primary"
                    readonly property string iconName: pillTile.active ? pillTile.info.iconOn : pillTile.info.iconOff

                    objectName: "quickToggle_" + pillTile.key
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    implicitHeight: root.size === "sm" ? 32 : (root.size === "lg" ? 44 : 38)
                    radius: height / 2
                    color: pillTile.active
                           ? VitrailTokens.solid(pillTile.toneRole, pillTileHover.hovered ? 0.28 : 0.22)
                           : VitrailTokens.solid("foreground", pillTileHover.hovered ? 0.11 : 0.06)
                    border.width: 1
                    border.color: pillTile.active
                                  ? VitrailTokens.solid(pillTile.toneRole, 0.42)
                                  : VitrailTokens.solid("foreground", 0.08)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: root.size === "sm" ? 16 : (root.size === "lg" ? 20 : 18)
                        container: false
                        icon: pillTile.iconName
                        color: pillTile.active
                               ? VitrailTokens.color(pillTile.toneRole, VitrailTokens.color("primary", "#a8c7fa"))
                               : VitrailTokens.color("muted", "#9aa0a6")
                    }

                    HoverHandler {
                        id: pillTileHover
                        enabled: root.interactive
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.interactive) root.toggled(pillTile.key)
                    }
                }
            }
        }
    }

    // --- Compact style -------------------------------------------------------
    Item {
        id: compactBox

        readonly property real pad: root.framed ? VitrailTokens.gap("xs") : 0

        anchors.centerIn: parent
        width: implicitWidth
        height: implicitHeight
        visible: root.effectiveStyle === "compact"
        implicitWidth: compactGrid.implicitWidth + 2 * compactBox.pad
        implicitHeight: compactGrid.implicitHeight + 2 * compactBox.pad

        Rectangle {
            anchors.fill: parent
            visible: root.framed
            radius: Math.round(VitrailTokens.radius * 0.8)
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        GridLayout {
            id: compactGrid

            anchors.centerIn: parent
            columns: Math.min(Math.max(1, root.visibleKeys.length), Math.max(3, root.effectiveColumns))
            columnSpacing: VitrailTokens.gap("xs")
            rowSpacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.effectiveStyle === "compact" ? root.visibleKeys : []

                delegate: Rectangle {
                    id: compactTile

                    required property string modelData

                    readonly property string key: compactTile.modelData
                    readonly property var info: Toggles.meta(compactTile.key)
                    readonly property bool active: root.isKeyActive(compactTile.key)
                    readonly property string toneRole: compactTile.info.toneOn || "primary"
                    readonly property string iconName: compactTile.active ? compactTile.info.iconOn : compactTile.info.iconOff

                    objectName: "quickToggle_" + compactTile.key
                    implicitWidth: 38
                    implicitHeight: 38
                    radius: Math.round(VitrailTokens.radius * 0.65)
                    color: compactTile.active
                           ? VitrailTokens.solid(compactTile.toneRole, compactTileHover.hovered ? 0.28 : 0.22)
                           : VitrailTokens.solid("foreground", compactTileHover.hovered ? 0.12 : 0.06)
                    border.width: 1
                    border.color: compactTile.active
                                  ? VitrailTokens.solid(compactTile.toneRole, 0.42)
                                  : VitrailTokens.solid("foreground", 0.10)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 18
                        container: false
                        icon: compactTile.iconName
                        color: compactTile.active
                               ? VitrailTokens.color(compactTile.toneRole, VitrailTokens.color("primary", "#a8c7fa"))
                               : VitrailTokens.color("muted", "#9aa0a6")
                    }

                    HoverHandler {
                        id: compactTileHover
                        enabled: root.interactive
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.interactive) root.toggled(compactTile.key)
                    }
                }
            }
        }
    }
}
