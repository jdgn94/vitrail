pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../disks/disks.js" as Disks

// Desktop Disks & Storage widget: renders the system root and connected
// removable/internal drives across three M3E styles (bars, rings, compact)
// with customizable opacity, section toggles, quick drive actions, and
// sample preview mode.
Item {
    id: root

    property var rootDisk: ({})
    property var disksSnapshot: ({})
    property string ignoreText: ""
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showRoot: true
    property bool showUnmounted: true
    property bool showActions: true
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal openRequested(string mountpoint)
    signal mountRequested(string device)
    signal unmountRequested(string device)
    signal ejectRequested(string device)
    signal refreshRequested()

    readonly property var realDrives: Disks.combineDisks(
        root.rootDisk, root.disksSnapshot, root.ignoreText,
        root.showRoot, root.showUnmounted, root.strings)
    readonly property bool usingSample: root.previewSample && root.realDrives.length === 0
    readonly property var drives: root.usingSample ? Disks.sampleDisks(root.strings) : root.realDrives
    readonly property string effectiveStyle: (root.variant === "rings" || root.variant === "compact")
                                           ? root.variant : "bars"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real ringDiameter: root.size === "sm" ? 64 : (root.size === "lg" ? 84 : 74)
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")

    implicitWidth: root.effectiveStyle === "compact" ? 320 : 340
    implicitHeight: bodyCol.implicitHeight + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function toneColor(tone) {
        var family = VitrailVariants.tone[tone] || VitrailVariants.tone.primary
        return VitrailTokens.color(family.role, VitrailTokens.color("foreground", "#e3e2e9"))
    }

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: VitrailTokens.radius
        opacity: root.clampedBgOpacity
        visible: opacity > 0.01
        color: VitrailTokens.color("surface", "#1d2024")
        border.width: opacity > 0.05 ? 1 : 0
        border.color: VitrailTokens.solid("foreground", 0.14)

        Behavior on opacity {
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    ColumnLayout {
        id: bodyCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")

        // Empty state
        RowLayout {
            objectName: "desktopDisksEmpty"
            Layout.fillWidth: true
            visible: root.drives.length === 0
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                pixelSize: 18
                container: false
                icon: "storage"
                color: VitrailTokens.color("muted", "#9aa0a6")
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                wrapMode: Text.WordWrap
                color: VitrailTokens.color("muted", "#9aa0a6")
                text: root.t("disks.widget.empty")
            }
        }

        // Shared header for bars & rings styles
        RowLayout {
            Layout.fillWidth: true
            visible: root.drives.length > 0 && (root.effectiveStyle === "bars" || root.effectiveStyle === "rings")
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: Qt.alpha(root.primaryColor, 0.16)

                VitrailIcon {
                    anchors.centerIn: parent
                    pixelSize: 16
                    container: false
                    icon: "storage"
                    color: root.primaryColor
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "body"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.t("panel.widget.disks")
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: Math.max(20, countText.implicitHeight + 4)
                implicitWidth: Math.max(22, countText.implicitWidth + 12)
                radius: height / 2
                color: VitrailTokens.solid("foreground", 0.10)

                VitrailText {
                    id: countText

                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    font.features: ({ "tnum": 1 })
                    text: String(root.drives.length)
                }
            }

            VitrailButton {
                objectName: "desktopDisksRefresh"
                Layout.alignment: Qt.AlignVCenter
                visible: root.interactive
                variant: "plain"
                tone: "secondary"
                size: "sm"
                icon: "refresh"
                onClicked: root.refreshRequested()
            }
        }

        // 1. Bars style (max 5 rows)
        ColumnLayout {
            id: barsList

            objectName: "desktopDisksBars"
            Layout.fillWidth: true
            visible: root.drives.length > 0 && root.effectiveStyle === "bars"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.effectiveStyle === "bars" ? root.drives.slice(0, 5) : []

                delegate: Rectangle {
                    id: barRow

                    required property var modelData
                    required property int index

                    readonly property int pct: Disks.percent(barRow.modelData)
                    readonly property string devTone: Disks.tone(barRow.modelData)
                    readonly property color devColor: root.toneColor(barRow.devTone)
                    readonly property real fillShare: barRow.pct >= 0 ? Math.max(0, Math.min(1, barRow.pct / 100)) : 0

                    objectName: "desktopDiskBar-" + barRow.index
                    Layout.fillWidth: true
                    implicitHeight: barRowCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: barRowCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("xs")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 28
                                implicitHeight: 28
                                radius: 14
                                color: Qt.alpha(barRow.devColor, 0.16)

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: Disks.driveIcon(barRow.modelData)
                                    pixelSize: 16
                                    container: false
                                    color: barRow.devColor
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: Disks.nameOf(barRow.modelData)
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    font.features: ({ "tnum": 1 })
                                    text: barRow.modelData.mounted
                                          ? Disks.space(barRow.modelData)
                                          : (Disks.humanSize(barRow.modelData.size) + " · " + root.t("disks.widget.unmounted"))
                                }
                            }

                            VitrailText {
                                Layout.alignment: Qt.AlignVCenter
                                variant: "body"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                color: barRow.pct >= 0
                                       ? VitrailTokens.color("foreground", "#e3e2e9")
                                       : VitrailTokens.color("muted", "#9aa0a6")
                                opacity: 1
                                text: barRow.pct >= 0 ? (barRow.pct + "%") : "--"
                            }

                            VitrailButton {
                                objectName: "desktopDiskOpen-" + barRow.index
                                Layout.alignment: Qt.AlignVCenter
                                visible: root.showActions && root.interactive
                                         && !!barRow.modelData.mounted && !!barRow.modelData.mountpoint
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "folder_open"
                                onClicked: root.openRequested(barRow.modelData.mountpoint)
                            }

                            VitrailButton {
                                objectName: "desktopDiskEject-" + barRow.index
                                Layout.alignment: Qt.AlignVCenter
                                visible: root.showActions && root.interactive
                                         && !!barRow.modelData.mounted && !barRow.modelData.isRoot
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "eject"
                                onClicked: barRow.modelData.removable
                                           ? root.ejectRequested(barRow.modelData.name)
                                           : root.unmountRequested(barRow.modelData.name)
                            }

                            VitrailButton {
                                objectName: "desktopDiskMount-" + barRow.index
                                Layout.alignment: Qt.AlignVCenter
                                visible: root.showActions && root.interactive && !barRow.modelData.mounted
                                variant: "plain"
                                tone: "primary"
                                size: "sm"
                                icon: "play_arrow"
                                onClicked: root.mountRequested(barRow.modelData.name)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            visible: !!barRow.modelData.mounted && barRow.pct >= 0
                            implicitHeight: 5
                            radius: 2.5
                            color: VitrailTokens.solid("foreground", 0.10)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: barRow.fillShare > 0
                                       ? Math.max(height, Math.round(parent.width * barRow.fillShare))
                                       : 0
                                radius: height / 2
                                color: barRow.devColor

                                Behavior on width {
                                    NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 2. Rings style (max 4 tiles in 2-column grid)
        GridLayout {
            id: ringsGrid

            objectName: "desktopDisksRings"
            Layout.fillWidth: true
            visible: root.drives.length > 0 && root.effectiveStyle === "rings"
            columns: root.drives.length === 1 ? 1 : 2
            columnSpacing: VitrailTokens.popup.cardGap
            rowSpacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.effectiveStyle === "rings" ? root.drives.slice(0, 4) : []

                delegate: Rectangle {
                    id: ringTile

                    required property var modelData
                    required property int index

                    readonly property int pct: Disks.percent(ringTile.modelData)
                    readonly property string devTone: Disks.tone(ringTile.modelData)
                    readonly property color devColor: root.toneColor(ringTile.devTone)

                    objectName: "desktopDiskRing-" + ringTile.index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: ringTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: ringTileCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("xs")

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: root.ringDiameter
                            implicitHeight: root.ringDiameter

                            VitrailRing {
                                anchors.fill: parent
                                startAngle: 135
                                sweepSpan: 270
                                strokeWidth: root.size === "sm" ? 5 : (root.size === "lg" ? 7 : 6)
                                value: ringTile.pct >= 0 ? ringTile.pct / 100 : -1
                                tone: ringTile.devTone
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 1

                                VitrailIcon {
                                    Layout.alignment: Qt.AlignHCenter
                                    icon: Disks.driveIcon(ringTile.modelData)
                                    pixelSize: root.size === "sm" ? 15 : (root.size === "lg" ? 20 : 17)
                                    container: false
                                    color: ringTile.devColor
                                }

                                VitrailText {
                                    Layout.alignment: Qt.AlignHCenter
                                    variant: root.size === "sm" ? "label" : "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: ringTile.pct >= 0
                                           ? VitrailTokens.color("foreground", "#e3e2e9")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                    opacity: 1
                                    text: ringTile.pct >= 0 ? (ringTile.pct + "%") : "--"
                                }
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: Disks.nameOf(ringTile.modelData)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.features: ({ "tnum": 1 })
                            text: Disks.space(ringTile.modelData)
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            visible: root.showActions && root.interactive
                            spacing: VitrailTokens.gap("xs")

                            VitrailButton {
                                visible: !!ringTile.modelData.mounted && !!ringTile.modelData.mountpoint
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "folder_open"
                                onClicked: root.openRequested(ringTile.modelData.mountpoint)
                            }

                            VitrailButton {
                                visible: !!ringTile.modelData.mounted && !ringTile.modelData.isRoot
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "eject"
                                onClicked: ringTile.modelData.removable
                                           ? root.ejectRequested(ringTile.modelData.name)
                                           : root.unmountRequested(ringTile.modelData.name)
                            }

                            VitrailButton {
                                visible: !ringTile.modelData.mounted
                                variant: "plain"
                                tone: "primary"
                                size: "sm"
                                icon: "play_arrow"
                                onClicked: root.mountRequested(ringTile.modelData.name)
                            }
                        }
                    }
                }
            }
        }

        // 3. Compact style
        Flow {
            id: compactFlow

            objectName: "desktopDisksCompact"
            Layout.fillWidth: true
            visible: root.drives.length > 0 && root.effectiveStyle === "compact"
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.effectiveStyle === "compact" ? root.drives : []

                delegate: Rectangle {
                    id: pill

                    required property var modelData
                    required property int index

                    readonly property int pct: Disks.percent(pill.modelData)
                    readonly property string devTone: Disks.tone(pill.modelData)
                    readonly property color devColor: root.toneColor(pill.devTone)
                    readonly property bool canOpen: root.interactive
                                                    && !!pill.modelData.mounted && !!pill.modelData.mountpoint

                    objectName: "desktopDiskPill-" + pill.index
                    implicitHeight: pillRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: pillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: implicitHeight / 2
                    color: Qt.alpha(pill.devColor, pillHover.containsMouse && pill.canOpen ? 0.24 : 0.16)
                    border.width: 1
                    border.color: Qt.alpha(pill.devColor, 0.32)

                    Behavior on color {
                        ColorAnimation { duration: VitrailTokens.duration("fast") }
                    }

                    RowLayout {
                        id: pillRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: Disks.driveIcon(pill.modelData)
                            pixelSize: 15
                            container: false
                            color: pill.devColor
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: Disks.nameOf(pill.modelData)
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            color: pill.pct >= 0
                                   ? VitrailTokens.color("foreground", "#e3e2e9")
                                   : VitrailTokens.color("muted", "#9aa0a6")
                            opacity: 1
                            text: pill.pct >= 0 ? (pill.pct + "%") : Disks.humanSize(pill.modelData.size)
                        }
                    }

                    MouseArea {
                        id: pillHover

                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: pill.canOpen
                        cursorShape: pill.canOpen ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.openRequested(pill.modelData.mountpoint)
                    }
                }
            }
        }
    }
}
