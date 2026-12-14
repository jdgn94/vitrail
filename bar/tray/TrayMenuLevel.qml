pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../kit"
import "../kit/base"
import "trayMenu.js" as TrayMenuJs

// One level of a tray app's M3E context menu: optional back header for nested
// submenus, followed by segmented card groups separated by clean section gaps.
ColumnLayout {
    id: level

    property var handle
    property bool nested: false
    property var strings: ({})

    signal submenuRequested(var entry)
    signal backRequested()
    signal done()

    readonly property var rowTokens: VitrailTokens.desktopEdit.menuRow
    readonly property real rowWidth: Math.max(VitrailTokens.tray.menu, VitrailTokens.desktopEdit.menu - 2 * VitrailTokens.desktopEdit.menuPad)
    readonly property color hoverBorder: VitrailTokens.solid("foreground", 0.12)
    readonly property color checkedBorder: VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

    spacing: level.rowTokens.gap

    StackView.onRemoved: level.destroy()

    function t(key) {
        var value = level.strings[key]
        return value === undefined ? key : value
    }

    QsMenuOpener {
        id: opener

        menu: level.handle
    }

    // Back to the parent menu.
    Item {
        id: backRow

        objectName: "trayMenuBack"
        visible: level.nested
        Layout.preferredWidth: level.rowWidth
        Layout.preferredHeight: Math.round(level.rowTokens.height * 0.88)
        implicitWidth: level.rowWidth
        implicitHeight: Math.round(level.rowTokens.height * 0.88)

        HoverHandler {
            id: backHover
        }

        Rectangle {
            objectName: "rowBg"
            anchors.fill: parent
            topLeftRadius: level.rowTokens.radiusOuter
            topRightRadius: level.rowTokens.radiusOuter
            bottomLeftRadius: level.rowTokens.radiusInner
            bottomRightRadius: level.rowTokens.radiusInner
            color: VitrailTokens.solid("foreground", backHover.hovered ? 0.12 : 0.055)
            border.width: backHover.hovered ? 1 : 0
            border.color: level.hoverBorder

            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: VitrailTokens.popup.cardPadY
            anchors.rightMargin: VitrailTokens.gap("md")
            spacing: VitrailTokens.gap("md")

            Rectangle {
                Layout.preferredWidth: level.rowTokens.badge - 4
                Layout.preferredHeight: level.rowTokens.badge - 4
                radius: width / 2
                color: VitrailTokens.solid("foreground", backHover.hovered ? 0.14 : 0.08)

                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: "arrow_back"
                    pixelSize: VitrailTokens.popup.rowIcon
                    tone: "foreground"
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "body"
                fontWeight: "medium"
                elide: Text.ElideRight
                text: level.t("tray.back")
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: level.nested
            cursorShape: Qt.PointingHandCursor
            onClicked: level.backRequested()
        }
    }

    Repeater {
        model: opener.children

        delegate: Item {
            id: row

            required property var modelData
            required property int index

            readonly property bool isSeparator: !!row.modelData.isSeparator
            readonly property bool hasIcon: String(row.modelData.icon || "") !== ""
            readonly property bool isCheckable: row.modelData.buttonType !== QsMenuButtonType.None
            readonly property bool checked: row.isCheckable && row.modelData.checkState === Qt.Checked
            readonly property bool isHovered: hover.hovered && row.modelData.enabled
            readonly property var itemsList: opener.children && opener.children.values !== undefined
                                             && typeof opener.children.values !== "function"
                                             ? opener.children.values : opener.children
            readonly property var corners: TrayMenuJs.rowCorners(
                row.itemsList, row.index, level.rowTokens.radiusOuter, level.rowTokens.radiusInner
            )

            objectName: "trayMenuRow." + row.index
            Layout.preferredWidth: level.rowWidth
            Layout.preferredHeight: row.isSeparator
                                    ? Math.max(0, VitrailTokens.gap("sm") - level.rowTokens.gap)
                                    : VitrailTokens.popup.rowHeight
            implicitWidth: level.rowWidth
            implicitHeight: Layout.preferredHeight

            HoverHandler {
                id: hover
            }

            Rectangle {
                objectName: "rowBg"
                anchors.fill: parent
                visible: !row.isSeparator
                topLeftRadius: row.corners.top
                topRightRadius: row.corners.top
                bottomLeftRadius: row.corners.bottom
                bottomRightRadius: row.corners.bottom
                color: row.checked
                       ? VitrailTokens.solid("primary", row.isHovered ? 0.20 : 0.14)
                       : VitrailTokens.solid("foreground", row.isHovered ? 0.12 : 0.055)
                border.width: row.checked || row.isHovered ? 1 : 0
                border.color: row.checked ? level.checkedBorder : level.hoverBorder

                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
            }

            RowLayout {
                id: line

                anchors.fill: parent
                anchors.leftMargin: VitrailTokens.popup.cardPadY
                anchors.rightMargin: VitrailTokens.gap("md")
                visible: !row.isSeparator
                spacing: VitrailTokens.gap("md")
                opacity: row.modelData.enabled ? 1 : 0.45

                Rectangle {
                    visible: row.hasIcon || row.isCheckable
                    Layout.preferredWidth: VitrailTokens.popup.rowBadge
                    Layout.preferredHeight: VitrailTokens.popup.rowBadge
                    radius: width / 2
                    color: row.checked
                           ? VitrailTokens.color("primary")
                           : VitrailTokens.solid("foreground", row.isHovered ? 0.14 : 0.08)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    IconImage {
                        anchors.centerIn: parent
                        visible: row.hasIcon && !row.isCheckable
                        implicitSize: VitrailTokens.popup.rowIcon
                        source: row.modelData.icon
                        asynchronous: true
                    }

                    // Checkbox and radio entries: a check or radio glyph inside the badge.
                    VitrailIcon {
                        anchors.centerIn: parent
                        visible: row.isCheckable
                        pixelSize: VitrailTokens.popup.rowIcon
                        icon: row.modelData.buttonType === QsMenuButtonType.RadioButton
                              ? (row.checked ? "radio_button_checked" : "radio_button_unchecked")
                              : (row.checked ? "check_box" : "check_box_outline_blank")
                        color: row.checked ? VitrailTokens.color("accentForeground") : VitrailTokens.color("muted")
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "body"
                    fontWeight: "medium"
                    elide: Text.ElideRight
                    text: TrayMenuJs.cleanLabel(row.modelData.text)
                }

                VitrailIcon {
                    visible: row.modelData.hasChildren
                    icon: "chevron_right"
                    size: "sm"
                    tone: "muted"
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: !row.isSeparator && row.modelData.enabled
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (row.modelData.hasChildren) {
                        level.submenuRequested(row.modelData)
                    } else {
                        row.modelData.triggered()
                        level.done()
                    }
                }
            }
        }
    }
}
