pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../shortcuts/shortcuts.js" as Shortcuts

// Desktop Shortcuts widget: customizable quick-launch grid, dock strip, or list
// of apps, folders, and commands with inline add/reorder/remove management
// (zero external modal), custom opacity, and Studio sample preview.
Item {
    id: root

    property string shortcutsText: ""
    property var shortcutIcons: ({})
    property var availableApps: []
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property int columns: 3
    property bool showLabels: true
    property bool showTitle: true
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    // Inline management state (accessible from header button or tests).
    property bool managing: false
    property string draftKind: "app"
    property string draftLabel: ""
    property string draftTarget: ""
    property string draftIcon: ""
    property bool appPickerOpen: false
    property string appSearchQuery: ""

    onManagingChanged: {
        if (!root.managing) {
            root.appPickerOpen = false
            root.appSearchQuery = ""
        }
    }
    onDraftKindChanged: {
        root.appPickerOpen = false
        root.appSearchQuery = ""
        if (root.draftKind !== "app")
            root.draftIcon = ""
    }

    signal launchRequested(string kind, string target, string label)
    signal itemAdded(string kind, string label, string target, string icon)
    signal itemRemoved(string id)
    signal itemMoved(int fromIndex, int toIndex)
    signal pickFolderRequested()

    readonly property var liveItems: Shortcuts.parseItems(root.shortcutsText)
    readonly property bool hasLiveItems: root.liveItems.length > 0
    readonly property bool usingSample: root.previewSample && !root.hasLiveItems
    readonly property var items: root.usingSample ? Shortcuts.sampleItems() : root.liveItems
    readonly property string effectiveStyle: (root.variant === "dock" || root.variant === "list") ? root.variant : "grid"
    readonly property int effectiveColumns: Math.max(2, Math.min(4, root.columns > 0 ? root.columns : 3))
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")
    readonly property int dockTileSize: root.size === "sm" ? 42 : (root.size === "lg" ? 56 : 48)
    readonly property int badgeSize: root.size === "sm" ? 30 : (root.size === "lg" ? 40 : 34)
    readonly property int iconPixelSize: root.size === "sm" ? 17 : (root.size === "lg" ? 22 : 19)
    readonly property var filteredApps: Shortcuts.filterApps(root.availableApps, root.appSearchQuery, 24)
    readonly property bool canAddMore: root.liveItems.length < Shortcuts.MAX_ITEMS

    implicitWidth: root.effectiveStyle === "dock"
                   ? Math.max(220, Math.min(640, dockRow.implicitWidth + 2 * root.pad))
                   : (root.effectiveStyle === "list" ? 320 : 340)
    implicitHeight: bodyCol.implicitHeight + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function resolvedIconPath(item) {
        if (!item || item.kind !== "app")
            return ""
        if (root.shortcutIcons) {
            var path = root.shortcutIcons[item.target]
            if (typeof path === "string" && path !== "")
                return path
        }
        var rawIcon = String(item.icon || "")
        if (/^(\/|file:|qrc:)/.test(rawIcon))
            return rawIcon
        var apps = Shortcuts.toArray(root.availableApps)
        for (var i = 0; i < apps.length; i++) {
            var app = apps[i]
            if (app && (app.id === item.target || app.name === item.label) && app.iconPath)
                return String(app.iconPath)
        }
        return ""
    }

    function pickApp(app) {
        if (!app)
            return
        root.draftKind = "app"
        root.draftLabel = String(app.name || app.id || "")
        root.draftTarget = String(app.id || "")
        root.draftIcon = String(app.icon || "")
        root.appPickerOpen = false
        root.appSearchQuery = ""
    }

    function placeholderForKind(kind) {
        if (kind === "folder")
            return root.t("shortcuts.widget.targetFolderPlaceholder")
        if (kind === "command")
            return root.t("shortcuts.widget.targetCommandPlaceholder")
        return root.t("shortcuts.widget.targetAppPlaceholder")
    }

    function submitDraft() {
        var target = String(root.draftTarget || "").trim()
        if (target === "" || !root.canAddMore)
            return
        var kind = Shortcuts.cleanKind(root.draftKind)
        var label = String(root.draftLabel || "").trim()
        if (label === "")
            label = Shortcuts.deriveLabel(kind, target)
        var icon = (kind === "app" && String(root.draftIcon || "").trim() !== "")
                   ? String(root.draftIcon).trim()
                   : Shortcuts.defaultIcon(kind)
        root.itemAdded(kind, label, target, icon)
        root.draftLabel = ""
        root.draftTarget = ""
        root.draftIcon = ""
        root.appPickerOpen = false
        root.appSearchQuery = ""
    }

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: root.effectiveStyle === "dock" && !root.managing
                ? Math.min(VitrailTokens.radius * 1.4, height / 2)
                : VitrailTokens.radius
        opacity: root.clampedBgOpacity
        visible: opacity > 0.01
        color: VitrailTokens.color("surface", "#1d2024")
        border.width: opacity > 0.05 ? 1 : 0
        border.color: VitrailTokens.solid("foreground", 0.14)

        Behavior on opacity {
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
        Behavior on radius {
            NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic }
        }
    }

    ColumnLayout {
        id: bodyCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")

        // Header (shown for grid/list when showTitle or managing, or always when empty)
        RowLayout {
            Layout.fillWidth: true
            visible: root.managing
                     || root.items.length === 0
                     || (root.effectiveStyle !== "dock" && root.showTitle)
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
                    icon: "apps"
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
                text: root.managing ? root.t("shortcuts.widget.manage") : root.t("panel.widget.shortcuts")
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                visible: !root.managing && root.items.length > 0
                implicitHeight: Math.max(20, countText.implicitHeight + 6)
                implicitWidth: Math.max(28, countText.implicitWidth + 12)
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
                    text: String(root.items.length)
                }
            }

            VitrailButton {
                objectName: "desktopShortcutsManageBtn"
                Layout.alignment: Qt.AlignVCenter
                visible: root.interactive
                variant: root.managing ? "tonal" : "plain"
                tone: root.managing ? "primary" : "secondary"
                size: "sm"
                icon: root.managing ? "check" : "edit"
                onClicked: root.managing = !root.managing
            }
        }

        // Empty state
        RowLayout {
            objectName: "desktopShortcutsEmpty"
            Layout.fillWidth: true
            visible: !root.managing && root.items.length === 0
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                pixelSize: 18
                container: false
                icon: "apps"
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
                text: root.t("shortcuts.widget.empty")
            }
        }

        // 1. Grid style
        GridLayout {
            id: gridView

            objectName: "desktopShortcutsGrid"
            Layout.fillWidth: true
            visible: !root.managing && root.items.length > 0 && root.effectiveStyle === "grid"
            columns: root.effectiveColumns
            columnSpacing: VitrailTokens.gap("xs")
            rowSpacing: VitrailTokens.gap("xs")

            Repeater {
                model: !root.managing && root.effectiveStyle === "grid" ? root.items : []

                delegate: Rectangle {
                    id: tile

                    required property var modelData
                    readonly property string appIcon: root.resolvedIconPath(tile.modelData)

                    objectName: "desktopShortcutTile-" + tile.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: tileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: tileHover.hovered
                           ? VitrailTokens.solid("primary", 0.16)
                           : VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: tileHover.hovered
                                  ? VitrailTokens.solid("primary", 0.35)
                                  : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)
                    scale: tileTap.pressed ? 0.96 : 1.0

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }

                    ColumnLayout {
                        id: tileCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: VitrailTokens.gap("xs")
                        anchors.rightMargin: VitrailTokens.gap("xs")
                        spacing: VitrailTokens.gap("xs")

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: root.badgeSize
                            implicitHeight: root.badgeSize

                            Rectangle {
                                anchors.fill: parent
                                radius: Math.round(root.badgeSize * 0.32)
                                color: tile.appIcon !== "" ? "transparent" : Qt.alpha(root.primaryColor, 0.16)
                            }

                            Image {
                                anchors.fill: parent
                                visible: tile.appIcon !== ""
                                source: tile.appIcon
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: true
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: tile.appIcon === ""
                                pixelSize: root.iconPixelSize
                                container: false
                                icon: tile.modelData.icon || Shortcuts.defaultIcon(tile.modelData.kind)
                                color: root.primaryColor
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            visible: root.showLabels
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: tile.modelData.label || ""
                        }
                    }

                    HoverHandler {
                        id: tileHover
                        enabled: root.interactive
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: tileTap
                        enabled: root.interactive
                        onTapped: root.launchRequested(tile.modelData.kind, tile.modelData.target, tile.modelData.label)
                    }
                }
            }
        }

        // 2. Dock style (horizontal strip)
        RowLayout {
            id: dockRow

            objectName: "desktopShortcutsDock"
            Layout.alignment: Qt.AlignHCenter
            visible: !root.managing && root.items.length > 0 && root.effectiveStyle === "dock"
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: !root.managing && root.effectiveStyle === "dock" ? root.items.slice(0, 8) : []

                delegate: Rectangle {
                    id: dockBtn

                    required property var modelData
                    readonly property string appIcon: root.resolvedIconPath(dockBtn.modelData)

                    objectName: "desktopShortcutDock-" + dockBtn.modelData.id
                    implicitWidth: root.dockTileSize
                    implicitHeight: dockInner.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: Math.round(VitrailTokens.radius * 0.75)
                    color: dockHover.hovered
                           ? VitrailTokens.solid("primary", 0.18)
                           : "transparent"
                    scale: dockTap.pressed ? 0.92 : (dockHover.hovered ? 1.08 : 1.0)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on scale { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }

                    ColumnLayout {
                        id: dockInner

                        anchors.centerIn: parent
                        width: dockBtn.width - 4
                        spacing: 2

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: root.badgeSize
                            implicitHeight: root.badgeSize

                            Rectangle {
                                anchors.fill: parent
                                radius: Math.round(root.badgeSize * 0.34)
                                color: dockBtn.appIcon !== "" ? "transparent" : Qt.alpha(root.primaryColor, 0.18)
                            }

                            Image {
                                anchors.fill: parent
                                visible: dockBtn.appIcon !== ""
                                source: dockBtn.appIcon
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: true
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: dockBtn.appIcon === ""
                                pixelSize: root.iconPixelSize
                                container: false
                                icon: dockBtn.modelData.icon || Shortcuts.defaultIcon(dockBtn.modelData.kind)
                                color: root.primaryColor
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            visible: root.showLabels
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: dockBtn.modelData.label || ""
                        }
                    }

                    HoverHandler {
                        id: dockHover
                        enabled: root.interactive
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: dockTap
                        enabled: root.interactive
                        onTapped: root.launchRequested(dockBtn.modelData.kind, dockBtn.modelData.target, dockBtn.modelData.label)
                    }
                }
            }

            VitrailButton {
                Layout.alignment: Qt.AlignVCenter
                visible: root.interactive
                variant: "plain"
                tone: "secondary"
                size: "sm"
                icon: "edit"
                onClicked: root.managing = true
            }
        }

        // 3. List style
        ColumnLayout {
            id: listView

            objectName: "desktopShortcutsList"
            Layout.fillWidth: true
            visible: !root.managing && root.items.length > 0 && root.effectiveStyle === "list"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: !root.managing && root.effectiveStyle === "list" ? root.items : []

                delegate: Rectangle {
                    id: listRow

                    required property var modelData
                    readonly property string appIcon: root.resolvedIconPath(listRow.modelData)

                    objectName: "desktopShortcutRow-" + listRow.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: listContent.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: listHover.hovered
                           ? VitrailTokens.solid("primary", 0.14)
                           : VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: listHover.hovered
                                  ? VitrailTokens.solid("primary", 0.32)
                                  : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                    RowLayout {
                        id: listContent

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("sm")

                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28

                            Rectangle {
                                anchors.fill: parent
                                radius: 9
                                color: listRow.appIcon !== "" ? "transparent" : Qt.alpha(root.primaryColor, 0.16)
                            }

                            Image {
                                anchors.fill: parent
                                visible: listRow.appIcon !== ""
                                source: listRow.appIcon
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: true
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: listRow.appIcon === ""
                                pixelSize: 16
                                container: false
                                icon: listRow.modelData.icon || Shortcuts.defaultIcon(listRow.modelData.kind)
                                color: root.primaryColor
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 0

                            VitrailText {
                                Layout.fillWidth: true
                                variant: root.size === "sm" ? "label" : "body"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: listRow.modelData.label || ""
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                visible: root.showLabels
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: root.t(Shortcuts.kindLabelKey(listRow.modelData.kind)) + " · " + Shortcuts.displayTarget(listRow.modelData)
                            }
                        }

                        VitrailIcon {
                            Layout.alignment: Qt.AlignVCenter
                            icon: "open_in_new"
                            pixelSize: 14
                            container: false
                            color: VitrailTokens.color("muted", "#9aa0a6")
                        }
                    }

                    HoverHandler {
                        id: listHover
                        enabled: root.interactive
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        enabled: root.interactive
                        onTapped: root.launchRequested(listRow.modelData.kind, listRow.modelData.target, listRow.modelData.label)
                    }
                }
            }
        }

        // 4. Inline Manage / Add view (animated transition, zero external modal)
        ColumnLayout {
            id: managePane

            objectName: "desktopShortcutsManagePane"
            Layout.fillWidth: true
            visible: root.managing
            spacing: VitrailTokens.gap("sm")

            // Add form
            VitrailSegmented {
                Layout.fillWidth: true
                options: [
                    { key: "app", label: root.t("shortcuts.kind.app") },
                    { key: "folder", label: root.t("shortcuts.kind.folder") },
                    { key: "command", label: root.t("shortcuts.kind.command") }
                ]
                current: root.draftKind
                onSelected: function (key) { root.draftKind = String(key) }
            }

            VitrailField {
                objectName: "desktopShortcutsLabelField"
                Layout.fillWidth: true
                size: "sm"
                label: root.t("shortcuts.widget.labelPlaceholder")
                text: root.draftLabel
                onTextChanged: if (root.draftLabel !== text) root.draftLabel = text
            }

            VitrailField {
                objectName: "desktopShortcutsTargetField"
                Layout.fillWidth: true
                size: "sm"
                readOnly: root.draftKind === "folder" || root.draftKind === "app"
                leadingIcon: root.draftKind === "folder"
                             ? "folder_open"
                             : (root.draftKind === "command" ? "terminal" : "apps")
                label: root.placeholderForKind(root.draftKind)
                text: root.draftTarget
                onTextChanged: if (root.draftKind === "command" && root.draftTarget !== text) root.draftTarget = text

                MouseArea {
                    objectName: "desktopShortcutsFolderClickArea"
                    anchors.fill: parent
                    visible: root.draftKind === "folder"
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pickFolderRequested()
                }

                MouseArea {
                    objectName: "desktopShortcutsAppClickArea"
                    anchors.fill: parent
                    visible: root.draftKind === "app"
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.appPickerOpen = !root.appPickerOpen
                }
            }

            // Inline launcher-style searchable app picker
            Rectangle {
                id: appPickerCard

                objectName: "desktopShortcutsAppPicker"
                Layout.fillWidth: true
                visible: root.draftKind === "app" && root.appPickerOpen
                implicitHeight: appPickerCol.implicitHeight + 2 * VitrailTokens.gap("xs")
                radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                color: VitrailTokens.solid("surfaceHigh", 0.96)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", 0.14)

                ColumnLayout {
                    id: appPickerCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: VitrailTokens.gap("xs")
                    spacing: VitrailTokens.gap("xs")

                    VitrailField {
                        objectName: "desktopShortcutsAppSearch"
                        Layout.fillWidth: true
                        size: "sm"
                        leadingIcon: "search"
                        label: root.t("shortcuts.widget.searchApps")
                        text: root.appSearchQuery
                        onTextChanged: if (root.appSearchQuery !== text) root.appSearchQuery = text
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        visible: root.filteredApps.length === 0
                        variant: "label"
                        horizontalAlignment: Text.AlignHCenter
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("shortcuts.widget.noAppsFound")
                    }

                    ListView {
                        objectName: "desktopShortcutsAppList"
                        Layout.fillWidth: true
                        implicitHeight: Math.min(180, Math.max(0, contentHeight))
                        visible: root.filteredApps.length > 0
                        clip: true
                        spacing: 2
                        model: root.filteredApps

                        delegate: Rectangle {
                            id: appPickRow

                            required property var modelData

                            objectName: "desktopShortcutAppOption-" + appPickRow.modelData.id
                            width: ListView.view.width
                            height: appPickRowContent.implicitHeight + 2 * VitrailTokens.gap("xs")
                            radius: Math.round(VitrailTokens.radius * 0.5)
                            color: appPickHover.hovered
                                   ? VitrailTokens.solid("primary", 0.16)
                                   : "transparent"

                            RowLayout {
                                id: appPickRowContent

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: VitrailTokens.gap("xs")
                                anchors.rightMargin: VitrailTokens.gap("xs")
                                spacing: VitrailTokens.gap("xs")

                                Item {
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: 24
                                    implicitHeight: 24

                                    Image {
                                        anchors.fill: parent
                                        visible: !!(appPickRow.modelData.iconPath && appPickRow.modelData.iconPath !== "")
                                        source: appPickRow.modelData.iconPath || ""
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: true
                                    }

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        visible: !(appPickRow.modelData.iconPath && appPickRow.modelData.iconPath !== "")
                                        pixelSize: 16
                                        container: false
                                        icon: "apps"
                                        color: root.primaryColor
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "label"
                                        fontWeight: "bold"
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        text: appPickRow.modelData.name || appPickRow.modelData.id || ""
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        visible: !!(appPickRow.modelData.subtitle && appPickRow.modelData.subtitle !== "")
                                        variant: "label"
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        text: appPickRow.modelData.subtitle || ""
                                    }
                                }
                            }

                            HoverHandler {
                                id: appPickHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: root.pickApp(appPickRow.modelData)
                            }
                        }
                    }
                }
            }

            VitrailButton {
                objectName: "desktopShortcutsAddBtn"
                Layout.fillWidth: true
                size: "sm"
                variant: "filled"
                tone: "primary"
                icon: "add"
                enabled: root.canAddMore && String(root.draftTarget || "").trim() !== ""
                text: root.t("shortcuts.widget.add")
                onClicked: root.submitDraft()
            }

            // Reorder & remove list
            ColumnLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.popup.cardGap

                Repeater {
                    model: root.managing ? root.items : []

                    delegate: Rectangle {
                        id: manageRow

                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        implicitHeight: manageRowContent.implicitHeight + 2 * VitrailTokens.gap("xs")
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                        border.width: 1
                        border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                        RowLayout {
                            id: manageRowContent

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: VitrailTokens.gap("xs")
                            spacing: VitrailTokens.gap("xs")

                            Item {
                                readonly property string rowAppIcon: root.resolvedIconPath(manageRow.modelData)

                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 20
                                implicitHeight: 20

                                Image {
                                    anchors.fill: parent
                                    visible: parent.rowAppIcon !== ""
                                    source: parent.rowAppIcon
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    cache: true
                                }

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    visible: parent.rowAppIcon === ""
                                    icon: manageRow.modelData.icon || Shortcuts.defaultIcon(manageRow.modelData.kind)
                                    pixelSize: 16
                                    container: false
                                    color: root.primaryColor
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: manageRow.modelData.label || ""
                            }

                            VitrailButton {
                                objectName: "desktopShortcutMoveUp-" + manageRow.index
                                Layout.alignment: Qt.AlignVCenter
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "arrow_upward"
                                enabled: manageRow.index > 0
                                onClicked: root.itemMoved(manageRow.index, manageRow.index - 1)
                            }

                            VitrailButton {
                                objectName: "desktopShortcutMoveDown-" + manageRow.index
                                Layout.alignment: Qt.AlignVCenter
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "arrow_downward"
                                enabled: manageRow.index < root.items.length - 1
                                onClicked: root.itemMoved(manageRow.index, manageRow.index + 1)
                            }

                            VitrailButton {
                                objectName: "desktopShortcutRemove-" + manageRow.modelData.id
                                Layout.alignment: Qt.AlignVCenter
                                variant: "plain"
                                tone: "error"
                                size: "sm"
                                icon: "delete"
                                onClicked: root.itemRemoved(manageRow.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
