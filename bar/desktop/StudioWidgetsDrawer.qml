pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../kit/clock.js" as Clock
import "../layouts.js" as Layouts
import "../widgets.js" as Registry

// Right-side floating rounded M3E drawer for the Studio Editor's Widgets tool
// across Desktop, Lockscreen, and Always-On Display surfaces: mirror/copy on
// lockscreen, selected widget inspector, and surface-filtered widget catalog.
Rectangle {
    id: root

    property var strings: ({})
    property string surface: "desktop"
    property var placed: []
    property string selection: ""
    property var selectedEntry: null
    property var fonts: []
    property var clock: ({})
    property bool lockscreenSyncDesktop: false
    property bool busy: false
    property bool legacyPickerOpen: false

    onSelectionChanged: if (root.selection !== "") scroller.contentY = 0
    onSelectedEntryChanged: if (root.selectedEntry !== null) scroller.contentY = 0

    signal addWidget(string id, string style)
    signal selectWidget(string id)
    signal removeWidget(string id)
    signal clearAllRequested()
    signal copyDesktopToLockscreenRequested()
    signal lockscreenSyncDesktopToggled(bool value)
    signal setScale(string id, real scale)
    signal setDimensions(string id, real w, real h)
    signal setStyle(string id, string style)
    signal setFont(string id, string font)
    signal setWeight(string id, string weight)
    signal setItalic(string id, bool italic)
    signal setClockOption(string id, var patch)
    signal closeRequested()

    readonly property bool isMirroredLockscreen: root.surface === "lockscreen" && root.lockscreenSyncDesktop
    readonly property var availableWidgets: Registry.on(root.surface)
    readonly property string selectedId: root.selectedEntry
                                       ? String(root.selectedEntry.id || "")
                                       : (root.selection !== "" ? root.selection : "")
    readonly property var selectedMeta: root.selectedId !== "" ? Registry.find(root.selectedId, root.surface) : null
    readonly property real selectedScale: root.selectedEntry && root.selectedEntry.scale !== undefined
                                          ? Number(root.selectedEntry.scale) : 1.0
    readonly property real selectedCustomWidth: root.selectedEntry && root.selectedEntry.w > 0
                                                ? Number(root.selectedEntry.w) : 0
    readonly property real selectedCustomHeight: root.selectedEntry && root.selectedEntry.h > 0
                                                 ? Number(root.selectedEntry.h) : 0
    readonly property bool hasCustomDimensions: root.selectedCustomWidth > 0 || root.selectedCustomHeight > 0
    readonly property real inspectorWidthValue: root.selectedCustomWidth > 0
                                                ? root.selectedCustomWidth
                                                : (root.selectedId !== ""
                                                   ? Math.round(Registry.widthOf(root.selectedId, "md") * root.selectedScale)
                                                   : Layouts.WIDGET_MIN_W)
    readonly property real inspectorHeightValue: root.selectedCustomHeight > 0
                                                 ? root.selectedCustomHeight
                                                 : Math.max(Layouts.WIDGET_MIN_H,
                                                            Math.min(Layouts.WIDGET_MAX_H,
                                                                     Math.round(VitrailTokens.desktopEdit.cardMd * root.selectedScale)))
    readonly property string selectedStyle: root.selectedEntry && root.selectedEntry.style
                                            ? String(root.selectedEntry.style) : ""
    readonly property string selectedClockStyle: root.selectedId === "clock" && root.selectedEntry !== null
                                                 ? (root.selectedStyle !== ""
                                                    ? root.selectedStyle
                                                    : ((root.clock && root.clock.style) || "full"))
                                                 : "full"
    readonly property string selectedClockMode: Clock.modeOf(root.selectedClockStyle)
    readonly property bool clockSelectedAnalog: root.selectedId === "clock"
                                                && root.selectedEntry !== null
                                                && Clock.isAnalog(root.selectedClockStyle)
    readonly property string selectedClockBg: root.selectedEntry && root.selectedEntry.analogBg
                                              ? String(root.selectedEntry.analogBg)
                                              : ((root.clock && root.clock.analogBg) || "circle")
    readonly property string selectedClockHands: root.selectedEntry && root.selectedEntry.analogHands
                                                 ? String(root.selectedEntry.analogHands)
                                                 : ((root.clock && root.clock.analogHands) || "classic")
    readonly property real selectedClockBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && root.selectedEntry.bgOpacity >= 0
                                                   ? Number(root.selectedEntry.bgOpacity)
                                                   : (root.clock && root.clock.bgOpacity !== undefined
                                                      ? Number(root.clock.bgOpacity) : 1)
    readonly property real selectedClockMargin: root.selectedEntry
                                                && root.selectedEntry.edgeMargin !== undefined
                                                && root.selectedEntry.edgeMargin >= 0
                                                ? Number(root.selectedEntry.edgeMargin)
                                                : (root.clock && root.clock.analogMargin !== undefined
                                                   ? Number(root.clock.analogMargin) : 0.5)
    readonly property bool selectedClockShowDate: root.selectedEntry
                                                  && (root.selectedEntry.showDate === true
                                                      || root.selectedEntry.showDate === false)
                                                  ? root.selectedEntry.showDate
                                                  : (!root.clock || root.clock.showDate !== false)
    readonly property bool selectedClockShowSeconds: root.selectedEntry
                                                     && (root.selectedEntry.showSeconds === true
                                                         || root.selectedEntry.showSeconds === false)
                                                     ? root.selectedEntry.showSeconds
                                                     : (!root.clock || root.clock.showSeconds !== false)
    readonly property bool clockSelectedHasSurface: root.selectedId === "clock"
                                                     && root.selectedEntry !== null
                                                     && Clock.hasSurface(root.selectedClockStyle, root.selectedClockBg)
    readonly property bool clockSelectedSupportsSeconds: root.selectedId === "clock"
                                                         && root.selectedEntry !== null
                                                         && Clock.supportsSeconds(root.selectedClockStyle)

    readonly property var selectedStyleOptions: root.styleOptionsFor(root.selectedId)
    readonly property var fontSelectOptions: root.buildFontOptions()
    readonly property var weightSelectOptions: root.buildWeightOptions()

    implicitWidth: 344
    implicitHeight: Math.min(720, header.implicitHeight + contentCol.implicitHeight + 3 * VitrailTokens.gap("md"))
    radius: Math.round(VitrailTokens.radius * 1.25)
    color: VitrailTokens.solid("surface", 0.96)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", 0.14)
    clip: true

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function surfaceLabel() {
        if (root.surface === "lockscreen")
            return root.t("desktop.edit.surface.lockscreen")
        if (root.surface === "aod")
            return root.t("desktop.edit.surface.aod")
        return root.t("desktop.edit.surface.desktop")
    }

    function isPlaced(id) {
        var list = root.placed || []
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === id)
                return true
        }
        return false
    }

    function styleOptionsFor(id) {
        if (!id)
            return []
        var widget = Registry.find(id, root.surface)
        if (!widget || !widget.styles || widget.styles.length === 0)
            return []
        return [{ key: "", label: root.t("panel.editor.style.default") }].concat(
            widget.styles.map(function (style) {
                return { key: style, label: root.t("panel.editor.style." + style) }
            }))
    }

    function clockStyleOptions(mode) {
        return Clock.stylesForMode(mode).map(function (style) {
            return { key: style, label: root.t("panel.editor.style." + style) }
        })
    }

    function clockBgOptions() {
        return Clock.ANALOG_BACKGROUNDS.map(function (k) {
            return { key: k, label: root.t("datetime.clock.analogBg." + k) }
        })
    }

    function clockHandsOptions() {
        return Clock.ANALOG_HANDS.map(function (k) {
            return { key: k, label: root.t("datetime.clock.analogHands." + k) }
        })
    }

    function buildFontOptions() {
        return [{ key: "", label: root.t("desktop.editor.font.inherit") }].concat(
            (root.fonts || []).map(function (family) {
                return { key: family, label: family }
            }))
    }

    function buildWeightOptions() {
        return ["", "regular", "medium", "bold"].map(function (weight) {
            return {
                key: weight,
                label: root.t("desktop.editor.weight." + (weight === "" ? "inherit" : weight))
            }
        })
    }

    Item {
        objectName: "desktopAddWidgetPanel"
        anchors.fill: parent
        visible: root.visible && root.legacyPickerOpen
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            id: header

            icon: "widgets"
            title: root.t("desktop.edit.palette")
            subtitle: root.surfaceLabel() + " · " + (root.placed ? root.placed.length : 0)

            VitrailButton {
                objectName: "studioWidgetsClose"
                variant: "plain"
                size: "sm"
                icon: "close"
                enabled: !root.busy
                onClicked: root.closeRequested()
            }
        }

        Flickable {
            id: scroller

            objectName: "studioWidgetsScroller"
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

                // --- Lockscreen Mirror Controls ------------------------------
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.surface === "lockscreen"
                    spacing: VitrailTokens.gap("sm")

                    PopupCard {
                        icon: "sync"
                        active: root.lockscreenSyncDesktop
                        title: root.t("desktop.edit.lockscreen.syncDesktop")
                        caption: root.t("desktop.edit.lockscreen.syncDesktop.help")

                        trailing: VitrailSwitch {
                            objectName: "studioWidgetsLockMirror"
                            enabled: !root.busy
                            checked: root.lockscreenSyncDesktop
                            onToggled: (value) => root.lockscreenSyncDesktopToggled(value)
                        }
                    }

                    VitrailButton {
                        objectName: "studioWidgetsCopyDesktop"
                        Layout.fillWidth: true
                        visible: !root.lockscreenSyncDesktop
                        variant: "tonal"
                        size: "sm"
                        icon: "content_copy"
                        text: root.t("desktop.edit.lockscreen.copyDesktop")
                        enabled: !root.busy
                        onClicked: root.copyDesktopToLockscreenRequested()
                    }
                }

                // --- Selected Widget Inspector -------------------------------
                PopupCard {
                    objectName: "studioWidgetInspector"
                    visible: root.selectedEntry !== null && !root.isMirroredLockscreen
                    active: true
                    icon: root.selectedMeta ? root.selectedMeta.icon : "widgets"
                    title: root.selectedMeta ? root.t(root.selectedMeta.labelKey) : root.selectedId
                    caption: root.t("desktop.edit.selected")

                    trailing: VitrailButton {
                        objectName: "studioWidgetDeleteBtn"
                        variant: "text"
                        tone: "error"
                        size: "sm"
                        icon: "delete"
                        enabled: !root.busy
                        onClicked: root.removeWidget(root.selectedId)
                    }

                    VitrailSlider {
                        objectName: "studioWidgetScaleSlider"
                        Layout.fillWidth: true
                        size: "sm"
                        enabled: !root.busy
                        label: root.t("desktop.edit.scale")
                        suffix: "×"
                        decimals: 2
                        from: Layouts.SCALE_MIN
                        to: Layouts.SCALE_MAX
                        stepSize: 0.05
                        value: root.selectedScale
                        onMoved: (value) => root.setScale(root.selectedId, Math.round(value * 100) / 100)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioWidgetWidthSlider"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("studio.widgets.width")
                            suffix: " px"
                            from: Layouts.WIDGET_MIN_W
                            to: Layouts.WIDGET_MAX_W
                            stepSize: 8
                            value: root.inspectorWidthValue
                            onMoved: (value) => root.setDimensions(root.selectedId, Math.round(value), root.selectedCustomHeight)
                        }

                        VitrailSlider {
                            objectName: "studioWidgetHeightSlider"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("studio.widgets.height")
                            suffix: " px"
                            from: Layouts.WIDGET_MIN_H
                            to: Layouts.WIDGET_MAX_H
                            stepSize: 8
                            value: root.inspectorHeightValue
                            onMoved: (value) => root.setDimensions(root.selectedId, root.selectedCustomWidth, Math.round(value))
                        }
                    }

                    VitrailButton {
                        objectName: "studioWidgetResetSize"
                        Layout.alignment: Qt.AlignRight
                        visible: root.hasCustomDimensions
                        variant: "plain"
                        size: "sm"
                        icon: "refresh"
                        text: root.t("studio.widgets.resetSize")
                        enabled: !root.busy
                        onClicked: root.setDimensions(root.selectedId, 0, 0)
                    }

                    // Non-clock style picker (segmented when compact, dropdown when long)
                    VitrailSegmented {
                        objectName: "studioWidgetStyleSeg"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        visible: root.selectedId !== "clock"
                                 && root.selectedStyleOptions.length > 1
                                 && root.selectedStyleOptions.length <= 4
                        enabled: !root.busy
                        options: root.selectedStyleOptions
                        current: root.selectedStyle
                        onSelected: (key) => root.setStyle(root.selectedId, key)
                    }

                    VitrailSelect {
                        objectName: "studioWidgetStyleSelect"
                        Layout.fillWidth: true
                        visible: root.selectedId !== "clock" && root.selectedStyleOptions.length > 4
                        enabled: !root.busy
                        label: root.t("panel.editor.style")
                        options: root.selectedStyleOptions
                        current: root.selectedStyle
                        onSelected: (key) => root.setStyle(root.selectedId, key)
                    }

                    // Clock-specific controls
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: root.selectedId === "clock"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSegmented {
                            objectName: "studioClockModeSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: [
                                { key: "digital", label: root.t("datetime.clock.type.digital") },
                                { key: "analog", label: root.t("datetime.clock.type.analog") }
                            ]
                            current: root.selectedClockMode
                            onSelected: (key) => {
                                if (key !== root.selectedClockMode)
                                    root.setStyle("clock", Clock.defaultStyleForMode(key))
                            }
                        }

                        VitrailSelect {
                            objectName: "studioClockStyleSelect"
                            Layout.fillWidth: true
                            enabled: !root.busy
                            label: root.t("datetime.clock.style")
                            options: root.clockStyleOptions(root.selectedClockMode)
                            current: root.selectedClockStyle
                            onSelected: (key) => root.setStyle("clock", key)
                        }

                        VitrailSelect {
                            objectName: "studioClockBgSelect"
                            Layout.fillWidth: true
                            visible: root.clockSelectedAnalog
                            enabled: !root.busy
                            label: root.t("datetime.clock.analogBg")
                            options: root.clockBgOptions()
                            current: root.selectedClockBg
                            onSelected: (key) => root.setClockOption("clock", { analogBg: key })
                        }

                        VitrailSelect {
                            objectName: "studioClockHandsSelect"
                            Layout.fillWidth: true
                            visible: root.clockSelectedAnalog
                            enabled: !root.busy
                            label: root.t("datetime.clock.analogHands")
                            options: root.clockHandsOptions()
                            current: root.selectedClockHands
                            onSelected: (key) => root.setClockOption("clock", { analogHands: key })
                        }

                        VitrailSlider {
                            objectName: "studioClockBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.clockSelectedHasSurface
                            enabled: !root.busy
                            label: root.t("datetime.clock.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedClockBgOpacity * 100)
                            onMoved: (value) => root.setClockOption("clock", { bgOpacity: Math.round(value) / 100 })
                        }

                        VitrailSlider {
                            objectName: "studioClockMarginSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.clockSelectedAnalog
                            enabled: !root.busy
                            label: root.t("datetime.clock.analogMargin")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedClockMargin * 100)
                            onMoved: (value) => root.setClockOption("clock", { edgeMargin: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("datetime.clock.showDate")
                            }

                            VitrailSwitch {
                                objectName: "studioClockShowDateSwitch"
                                enabled: !root.busy
                                checked: root.selectedClockShowDate
                                onToggled: (value) => root.setClockOption("clock", { showDate: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.clockSelectedSupportsSeconds
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("datetime.clock.showSeconds")
                            }

                            VitrailSwitch {
                                objectName: "studioClockShowSecondsSwitch"
                                enabled: !root.busy
                                checked: root.selectedClockShowSeconds
                                onToggled: (value) => root.setClockOption("clock", { showSeconds: value })
                            }
                        }
                    }

                    // Typography controls
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailSelect {
                            objectName: "studioWidgetFontSelect"
                            Layout.fillWidth: true
                            visible: root.fonts && root.fonts.length > 0
                            enabled: !root.busy
                            label: root.t("desktop.editor.font")
                            options: root.fontSelectOptions
                            current: root.selectedEntry && root.selectedEntry.font ? String(root.selectedEntry.font) : ""
                            onSelected: (key) => root.setFont(root.selectedId, key)
                        }

                        VitrailSegmented {
                            objectName: "studioWidgetWeightSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: root.weightSelectOptions
                            current: root.selectedEntry && root.selectedEntry.weight ? String(root.selectedEntry.weight) : ""
                            onSelected: (key) => root.setWeight(root.selectedId, key)
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "format_italic"
                                size: "sm"
                                tone: "muted"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("desktop.editor.italic")
                            }

                            VitrailSwitch {
                                objectName: "studioWidgetItalicSwitch"
                                enabled: !root.busy
                                checked: root.selectedEntry ? root.selectedEntry.italic === true : false
                                onToggled: (value) => root.setItalic(root.selectedId, value)
                            }
                        }
                    }
                }

                // --- Widgets Catalog -----------------------------------------
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: VitrailTokens.gap("xs")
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
                        text: root.t("studio.widgets.catalog")
                    }

                    Rectangle {
                        implicitHeight: VitrailTokens.popup.pillHeight
                        implicitWidth: catalogCountText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                        radius: height / 2
                        color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                        VitrailText {
                            id: catalogCountText

                            anchors.centerIn: parent
                            variant: "label"
                            fontWeight: "demibold"
                            color: VitrailTokens.color("primary")
                            text: String(root.availableWidgets.length)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.popup.rowGap

                    Repeater {
                        model: root.availableWidgets

                        delegate: Rectangle {
                            id: catalogCard

                            required property var modelData
                            required property int index

                            readonly property bool added: root.isPlaced(catalogCard.modelData.id)
                            readonly property bool selected: root.selectedId === catalogCard.modelData.id
                            readonly property bool active: catalogCard.selected || (catalogCard.added && root.selectedId === "")
                            readonly property bool isFirst: catalogCard.index === 0
                            readonly property bool isLast: catalogCard.index === root.availableWidgets.length - 1

                            objectName: "studioWidgetCatalog-" + catalogCard.modelData.id
                            Layout.fillWidth: true
                            implicitHeight: catalogRow.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                            topLeftRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            topRightRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            bottomLeftRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            bottomRightRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            color: catalogCard.active
                                   ? VitrailTokens.solid("primary", catalogHover.hovered
                                                                    ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                    : VitrailTokens.popup.cardActiveAlpha)
                                   : VitrailTokens.solid("foreground", catalogHover.hovered
                                                                       ? VitrailTokens.popup.cardHoverAlpha
                                                                       : VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: catalogCard.selected
                                          ? VitrailTokens.color("primary")
                                          : (catalogCard.added
                                             ? VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)
                                             : (catalogHover.hovered
                                                ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                                : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)))

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                            HoverHandler {
                                id: catalogHover
                                enabled: !root.busy && !root.isMirroredLockscreen
                                cursorShape: Qt.PointingHandCursor
                            }

                            RowLayout {
                                id: catalogRow

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: VitrailTokens.gap("md")
                                anchors.rightMargin: VitrailTokens.gap("xs")
                                spacing: VitrailTokens.gap("sm")

                                Item {
                                    objectName: "desktopAddItem." + catalogCard.modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: catalogLeftRow.implicitHeight

                                    RowLayout {
                                        id: catalogLeftRow

                                        anchors.fill: parent
                                        spacing: VitrailTokens.gap("sm")

                                        Item {
                                            Layout.alignment: Qt.AlignVCenter
                                            implicitWidth: VitrailTokens.popup.cardBadge
                                            implicitHeight: implicitWidth

                                            VitrailShape {
                                                visible: catalogCard.added
                                                anchors.fill: parent
                                                kind: "cookie9"
                                                fill: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)
                                            }

                                            Rectangle {
                                                visible: !catalogCard.added
                                                anchors.fill: parent
                                                radius: width / 2
                                                color: VitrailTokens.solid("foreground", VitrailTokens.popup.badgeInactiveAlpha)
                                            }

                                            VitrailIcon {
                                                anchors.centerIn: parent
                                                pixelSize: VitrailTokens.popup.cardIcon
                                                icon: catalogCard.modelData.icon
                                                tone: catalogCard.added ? "primary" : "muted"
                                            }
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "body"
                                            fontWeight: catalogCard.added ? "demibold" : "medium"
                                            elide: Text.ElideRight
                                            text: root.t(catalogCard.modelData.labelKey)
                                        }

                                        Rectangle {
                                            visible: catalogCard.added
                                            Layout.alignment: Qt.AlignVCenter
                                            implicitHeight: VitrailTokens.popup.pillHeight
                                            implicitWidth: addedBadgeRow.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                                            radius: height / 2
                                            color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                                            Row {
                                                id: addedBadgeRow

                                                anchors.centerIn: parent
                                                spacing: 3

                                                VitrailIcon {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    icon: "check"
                                                    pixelSize: 12
                                                    tone: "primary"
                                                }

                                                VitrailText {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    variant: "label"
                                                    fontWeight: "demibold"
                                                    color: VitrailTokens.color("primary")
                                                    text: root.t("studio.widgets.added")
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.busy && !root.isMirroredLockscreen
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (catalogCard.added)
                                                root.selectWidget(catalogCard.modelData.id)
                                            else
                                                root.addWidget(catalogCard.modelData.id, "")
                                        }
                                    }
                                }

                                VitrailButton {
                                    objectName: "studioWidgetCatalogAction-" + catalogCard.modelData.id
                                    variant: catalogCard.added ? "text" : "tonal"
                                    tone: catalogCard.added ? "error" : "primary"
                                    size: "sm"
                                    icon: catalogCard.added ? "close" : "add"
                                    enabled: !root.busy && !root.isMirroredLockscreen
                                    onClicked: {
                                        if (catalogCard.added)
                                            root.removeWidget(catalogCard.modelData.id)
                                        else
                                            root.addWidget(catalogCard.modelData.id, "")
                                    }
                                }
                            }
                        }
                    }
                }

                // --- Footer Clear All ----------------------------------------
                VitrailButton {
                    objectName: "studioWidgetsClearAll"
                    Layout.fillWidth: true
                    visible: root.placed && root.placed.length > 0 && !root.isMirroredLockscreen
                    variant: "plain"
                    tone: "error"
                    size: "sm"
                    icon: "delete_sweep"
                    text: root.t("desktop.edit.clear")
                    enabled: !root.busy
                    onClicked: root.clearAllRequested()
                }
            }
        }
    }

    // Global busy lock overlay
    Item {
        id: busyOverlay

        objectName: "studioWidgetsBusyOverlay"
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
