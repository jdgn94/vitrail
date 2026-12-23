import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import "../../kit"
import "../../kit/base"
import "../../bar/lock"
import "../../bar/lock/lock.js" as Lock
import "../../bar/screensaver"
import "../../bar/screensaver/screensaver.js" as ScreensaverJS

// Lock screen, Always-On Display, display power-off, final PC idle power
// action and screensaver preferences.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string tab: "lock"

    onTabChanged: scroller.contentY = 0

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")

        VitrailTabs {
            Layout.fillWidth: true
            variant: "pills"
            tabs: [
                { key: "lock", icon: "lock", label: page.t("lockpower.tab.lock") },
                { key: "power", icon: "power_settings_new", label: page.t("lockpower.tab.power") },
                { key: "screensaver", icon: "auto_awesome", label: page.t("lockpower.tab.screensaver") }
            ]
            current: page.tab
            foreground: page.palette.foreground
            accent: page.palette.primary
            onSelected: page.tab = key
        }

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: column.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: column

                width: parent.width
                spacing: VitrailTokens.gap("xl")

                // --- TAB 1: LOCK SCREEN -------------------------------------
                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "lock"
                    icon: "lock"
                    title: page.t("bar.section.lockscreen")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "schedule"
                        label: page.t("bar.lockscreen.autoLock")
                        description: page.t("bar.lockscreen.autoLock.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenAutoLock === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenAutoLock = value }
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("bar.lockscreen.timeout")
                        options: Lock.timerOptions(Lock.LOCK_TIMEOUTS)
                        current: Lock.nearestPresetKey(
                                     page.prefs.lockscreenTimeout !== undefined
                                     ? page.prefs.lockscreenTimeout
                                     : VitrailTokens.ranges.lockscreenTimeout.value,
                                     Lock.LOCK_TIMEOUTS)
                        enabled: page.prefs.lockscreenAutoLock === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.lockscreenTimeout = Number(key) }
                    }

                    VitrailSettingRow {
                        icon: "monitor"
                        label: page.t("bar.lockscreen.syncMonitors")
                        description: page.t("bar.lockscreen.syncMonitors.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenSyncMonitors === undefined || page.prefs.lockscreenSyncMonitors === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenSyncMonitors = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "wallpaper"
                        label: page.t("bar.lockscreen.syncWallpaper")
                        description: page.t("bar.lockscreen.syncWallpaper.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenSyncWallpaper === undefined || page.prefs.lockscreenSyncWallpaper === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenSyncWallpaper = value }
                        }
                    }

                    VitrailSettingRow {
                        visible: page.prefs.lockscreenSyncWallpaper === false
                        icon: "image"
                        label: page.t("studio.lock.wallpaper")
                        description: page.prefs.lockscreenWallpaper
                                     ? String(page.prefs.lockscreenWallpaper).split("/").pop()
                                     : page.t("appearance.lockScreen.same")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailButton {
                            variant: "tonal"
                            tone: "primary"
                            size: "sm"
                            icon: "folder_open"
                            text: page.t("appearance.pick.browse")
                            onClicked: lockscreenWallpaperDialog.open()
                        }

                        VitrailButton {
                            visible: Boolean(page.prefs.lockscreenWallpaper)
                            variant: "plain"
                            tone: "secondary"
                            size: "sm"
                            icon: "restart_alt"
                            onClicked: page.prefs.lockscreenWallpaper = ""
                        }
                    }

                    VitrailSettingRow {
                        icon: "pause"
                        label: page.t("bar.lockscreen.videoPause")
                        description: page.t("bar.lockscreen.videoPause.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenVideoPause === undefined || page.prefs.lockscreenVideoPause === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenVideoPause = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "visibility_off"
                        label: page.t("bar.lockscreen.privacy")
                        description: page.t("bar.lockscreen.privacy.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenPrivacy === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenPrivacy = value }
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.lockscreen.blur")
                        from: VitrailTokens.ranges.lockscreenBlur.min
                        to: VitrailTokens.ranges.lockscreenBlur.max
                        stepSize: VitrailTokens.ranges.lockscreenBlur.step
                        value: page.prefs.lockscreenBlur !== undefined ? page.prefs.lockscreenBlur : VitrailTokens.ranges.lockscreenBlur.value
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.lockscreenBlur = value }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.lockscreen.dim")
                        suffix: "%"
                        from: VitrailTokens.ranges.lockscreenDim.min * 100
                        to: VitrailTokens.ranges.lockscreenDim.max * 100
                        stepSize: VitrailTokens.ranges.lockscreenDim.step * 100
                        value: Math.round((page.prefs.lockscreenDim !== undefined ? page.prefs.lockscreenDim : VitrailTokens.ranges.lockscreenDim.value) * 100)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.lockscreenDim = Math.round(value) / 100 }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "lock"
                    icon: "key"
                    title: page.t("lock.field.section")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    // Live miniature unlock field & card preview
                    Item {
                        id: previewStage

                        readonly property var cardMeta: Lock.cardMetrics(page.prefs.lockscreenCardStyle || "glass")
                        readonly property real cardOpacity: page.prefs.lockscreenCardOpacity !== undefined ? Number(page.prefs.lockscreenCardOpacity) : 1.0
                        readonly property bool showUser: page.prefs.lockscreenShowUser === undefined || page.prefs.lockscreenShowUser === true
                        readonly property string avatarLayout: Lock.normalizeAvatarLayout(page.prefs.lockscreenAvatarLayout || "top")
                        readonly property bool sideBySide: previewStage.showUser && previewStage.avatarLayout !== "top"

                        Layout.fillWidth: true
                        implicitHeight: Math.max(120, previewCardBox.height + 2 * VitrailTokens.gap("md"))

                        Rectangle {
                            id: previewCardBox

                            anchors.centerIn: parent
                            width: Math.min(parent.width, previewStage.cardMeta.width + (previewStage.sideBySide ? 84 : 0))
                            height: previewGrid.implicitHeight + 2 * previewStage.cardMeta.pad
                            radius: previewStage.cardMeta.pill
                                    ? Math.min(height / 2, VitrailTokens.radius * 2)
                                    : Math.round(VitrailTokens.radius * previewStage.cardMeta.radiusScale)
                            color: previewStage.cardMeta.fillScale <= 0
                                   ? "transparent"
                                   : Qt.rgba(page.palette.surface.r, page.palette.surface.g, page.palette.surface.b, 0.92 * previewStage.cardOpacity)
                            border.width: previewStage.cardOpacity <= 0.05 ? 0 : previewStage.cardMeta.borderWidth
                            border.color: {
                                var c = previewStage.cardMeta.borderRole === "primary" ? page.palette.primary : page.palette.foreground
                                return Qt.rgba(c.r, c.g, c.b, previewStage.cardMeta.borderAlpha)
                            }

                            Rectangle {
                                visible: previewStage.cardMeta.glow && previewStage.cardOpacity > 0.05
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: Math.round(parent.radius * 0.7)
                                anchors.rightMargin: Math.round(parent.radius * 0.7)
                                height: 2
                                radius: 1
                                color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.75)
                            }

                            GridLayout {
                                id: previewGrid

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: previewStage.cardMeta.pad
                                columns: previewStage.sideBySide ? 2 : 1
                                rowSpacing: VitrailTokens.gap("sm")
                                columnSpacing: VitrailTokens.gap("md")

                                Rectangle {
                                    visible: previewStage.showUser
                                    Layout.row: 0
                                    Layout.column: previewStage.avatarLayout === "right" ? 1 : 0
                                    Layout.fillWidth: !previewStage.sideBySide && previewStage.cardMeta.bento
                                    Layout.fillHeight: previewStage.sideBySide && previewStage.cardMeta.bento
                                    Layout.alignment: previewStage.sideBySide ? Qt.AlignVCenter : Qt.AlignHCenter
                                    implicitWidth: previewAvatarCol.implicitWidth + (previewStage.cardMeta.bento ? 2 * VitrailTokens.gap("sm") : 0)
                                    implicitHeight: previewAvatarCol.implicitHeight + (previewStage.cardMeta.bento ? 2 * VitrailTokens.gap("sm") : 0)
                                    radius: Math.round(VitrailTokens.radius * 0.9)
                                    color: previewStage.cardMeta.bento
                                           ? VitrailTokens.solid(page.palette.foreground, 0.06, page.palette.surfaceHigh)
                                           : "transparent"
                                    border.width: previewStage.cardMeta.bento ? 1 : 0
                                    border.color: VitrailTokens.solid(page.palette.foreground, 0.10, page.palette.surfaceHigh)

                                    ColumnLayout {
                                        id: previewAvatarCol

                                        anchors.centerIn: parent
                                        spacing: 4

                                        UnlockAvatar {
                                            Layout.alignment: Qt.AlignHCenter
                                            avatarPath: page.prefs.lockscreenAvatarPath || ""
                                            shape: page.prefs.lockscreenAvatarShape || "circle"
                                            sizeKey: page.prefs.lockscreenAvatarSize || "md"
                                            primary: page.palette.primary
                                            accentForeground: page.palette.accentForeground
                                        }

                                        VitrailText {
                                            Layout.alignment: Qt.AlignHCenter
                                            visible: previewStage.showUser
                                                     && (!previewStage.sideBySide || previewStage.cardMeta.bento)
                                                     && previewStage.cardMeta.key !== "compact"
                                            horizontalAlignment: Text.AlignHCenter
                                            variant: "label"
                                            fontWeight: "bold"
                                            text: page.t("lock.field.previewUser")
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.row: previewStage.sideBySide ? 0 : 1
                                    Layout.column: previewStage.avatarLayout === "right" ? 0 : (previewStage.sideBySide ? 1 : 0)
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailText {
                                        Layout.fillWidth: true
                                        visible: previewStage.showUser && previewStage.sideBySide
                                                 && !previewStage.cardMeta.bento && previewStage.cardMeta.key !== "compact"
                                        horizontalAlignment: previewStage.avatarLayout === "right" ? Text.AlignRight : Text.AlignLeft
                                        variant: "label"
                                        fontWeight: "bold"
                                        text: page.t("lock.field.previewUser")
                                    }

                                    VitrailField {
                                        Layout.fillWidth: true
                                        type: "password"
                                        variant: page.prefs.lockscreenFieldStyle || "outline"
                                        maskMode: page.prefs.lockscreenFieldMask || "shapes"
                                        placeholder: String(page.prefs.lockscreenFieldPlaceholder || "").trim() !== ""
                                                     ? String(page.prefs.lockscreenFieldPlaceholder).trim()
                                                     : page.t("auth.password")
                                        text: "vitrail"
                                    }
                                }
                            }
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("lock.field.cardStyle")
                        options: [
                            { key: "glass", label: page.t("lock.field.card.glass") },
                            { key: "compact", label: page.t("lock.field.card.compact") },
                            { key: "transparent", label: page.t("lock.field.card.transparent") },
                            { key: "spotlight", label: page.t("lock.field.card.spotlight") },
                            { key: "bento", label: page.t("lock.field.card.bento") },
                            { key: "bordered", label: page.t("lock.field.card.bordered") }
                        ]
                        current: Lock.normalizeCardStyle(page.prefs.lockscreenCardStyle || "glass")
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.lockscreenCardStyle = String(key) }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        visible: (page.prefs.lockscreenCardStyle || "glass") !== "transparent"
                        label: page.t("lock.field.cardOpacity")
                        suffix: "%"
                        from: 0
                        to: 100
                        stepSize: 5
                        value: Math.round((page.prefs.lockscreenCardOpacity !== undefined ? page.prefs.lockscreenCardOpacity : 1.0) * 100)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.lockscreenCardOpacity = Math.round(value) / 100 }
                    }

                    VitrailSettingRow {
                        icon: "person"
                        label: page.t("lock.field.showUser")
                        description: page.t("lock.field.showUser.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenShowUser === undefined || page.prefs.lockscreenShowUser === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenShowUser = value }
                        }
                    }

                    VitrailSettingRow {
                        visible: page.prefs.lockscreenShowUser === undefined || page.prefs.lockscreenShowUser === true
                        icon: "image"
                        label: page.t("lock.field.avatar")
                        description: page.prefs.lockscreenAvatarPath
                                     ? String(page.prefs.lockscreenAvatarPath).split("/").pop()
                                     : page.t("lock.field.avatarDefault")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailButton {
                            variant: "tonal"
                            tone: "primary"
                            size: "sm"
                            icon: "folder_open"
                            text: page.t("appearance.pick.browse")
                            onClicked: lockscreenAvatarDialog.open()
                        }

                        VitrailButton {
                            visible: Boolean(page.prefs.lockscreenAvatarPath)
                            variant: "plain"
                            tone: "secondary"
                            size: "sm"
                            icon: "restart_alt"
                            onClicked: page.prefs.lockscreenAvatarPath = ""
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        visible: page.prefs.lockscreenShowUser === undefined || page.prefs.lockscreenShowUser === true
                        label: page.t("lock.field.avatarShape")
                        options: [
                            { key: "circle", label: page.t("lock.field.shape.circle") },
                            { key: "rounded", label: page.t("lock.field.shape.rounded") },
                            { key: "cookie", label: page.t("lock.field.shape.cookie") },
                            { key: "clover", label: page.t("lock.field.shape.clover") },
                            { key: "hexagon", label: page.t("lock.field.shape.hexagon") }
                        ]
                        current: Lock.normalizeAvatarShape(page.prefs.lockscreenAvatarShape || "circle")
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.lockscreenAvatarShape = String(key) }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: page.prefs.lockscreenShowUser === undefined || page.prefs.lockscreenShowUser === true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            variant: "label"
                            color: page.palette.muted
                            text: page.t("lock.field.avatarSize")
                        }

                        VitrailSegmented {
                            Layout.fillWidth: true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            options: [
                                { key: "sm", label: page.t("lock.field.avatarSize.sm") },
                                { key: "md", label: page.t("lock.field.avatarSize.md") },
                                { key: "lg", label: page.t("lock.field.avatarSize.lg") }
                            ]
                            current: Lock.normalizeAvatarSize(page.prefs.lockscreenAvatarSize || "md")
                            onSelected: function (key) { page.prefs.lockscreenAvatarSize = String(key) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: page.prefs.lockscreenShowUser === undefined || page.prefs.lockscreenShowUser === true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            variant: "label"
                            color: page.palette.muted
                            text: page.t("lock.field.avatarLayout")
                        }

                        VitrailSegmented {
                            Layout.fillWidth: true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            options: [
                                { key: "top", label: page.t("lock.field.layout.top") },
                                { key: "left", label: page.t("lock.field.layout.left") },
                                { key: "right", label: page.t("lock.field.layout.right") }
                            ]
                            current: Lock.normalizeAvatarLayout(page.prefs.lockscreenAvatarLayout || "top")
                            onSelected: function (key) { page.prefs.lockscreenAvatarLayout = String(key) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            variant: "label"
                            color: page.palette.muted
                            text: page.t("lock.field.style")
                        }

                        VitrailSegmented {
                            Layout.fillWidth: true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            options: [
                                { key: "outline", label: page.t("lock.field.style.outline") },
                                { key: "filled", label: page.t("lock.field.style.filled") },
                                { key: "pill", label: page.t("lock.field.style.pill") },
                                { key: "minimal", label: page.t("lock.field.style.minimal") }
                            ]
                            current: page.prefs.lockscreenFieldStyle || "outline"
                            onSelected: function (key) { page.prefs.lockscreenFieldStyle = String(key) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            variant: "label"
                            color: page.palette.muted
                            text: page.t("lock.field.mask")
                        }

                        VitrailSegmented {
                            Layout.fillWidth: true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            options: [
                                { key: "shapes", label: page.t("lock.field.mask.shapes") },
                                { key: "dots", label: page.t("lock.field.mask.dots") },
                                { key: "hidden", label: page.t("lock.field.mask.hidden") }
                            ]
                            current: page.prefs.lockscreenFieldMask || "shapes"
                            onSelected: function (key) { page.prefs.lockscreenFieldMask = String(key) }
                        }
                    }

                    VitrailField {
                        Layout.fillWidth: true
                        label: page.t("lock.field.placeholder")
                        placeholder: page.t("auth.password")
                        text: page.prefs.lockscreenFieldPlaceholder || ""
                        onTextChanged: {
                            var cleaned = String(text || "").slice(0, 48)
                            if (cleaned !== String(page.prefs.lockscreenFieldPlaceholder || ""))
                                page.prefs.lockscreenFieldPlaceholder = cleaned
                        }
                    }
                }

                // --- TAB 2: AOD & POWER -------------------------------------
                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "power"
                    icon: "bedtime"
                    title: page.t("bar.aod.section")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "bedtime"
                        label: page.t("bar.aod.enabled")
                        description: page.t("bar.aod.enabled.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.aodEnabled === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.aodEnabled = value }
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("bar.aod.timeout")
                        options: Lock.timerOptions(Lock.AOD_TIMEOUTS)
                        current: Lock.nearestPresetKey(
                                     page.prefs.aodTimeout !== undefined
                                     ? page.prefs.aodTimeout
                                     : VitrailTokens.ranges.aodTimeout.value,
                                     Lock.AOD_TIMEOUTS)
                        enabled: page.prefs.aodEnabled === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.aodTimeout = Number(key) }
                    }

                    VitrailSettingRow {
                        icon: "monitor"
                        label: page.t("bar.aod.syncMonitors")
                        description: page.t("bar.aod.syncMonitors.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.aodSyncMonitors === undefined || page.prefs.aodSyncMonitors === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.aodSyncMonitors = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "visibility_off"
                        label: page.t("bar.aod.privacy")
                        description: page.t("bar.aod.privacy.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.aodPrivacy === undefined || page.prefs.aodPrivacy === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.aodPrivacy = value }
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.aod.brightness")
                        suffix: "%"
                        from: VitrailTokens.ranges.aodBrightness.min * 100
                        to: VitrailTokens.ranges.aodBrightness.max * 100
                        stepSize: VitrailTokens.ranges.aodBrightness.step * 100
                        value: Math.round((page.prefs.aodBrightness !== undefined ? page.prefs.aodBrightness : VitrailTokens.ranges.aodBrightness.value) * 100)
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.aodBrightness = Math.round(value) / 100 }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "power"
                    icon: "monitor"
                    title: page.t("bar.displayOff.section")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "monitor"
                        label: page.t("bar.displayOff.enabled")
                        description: page.t("bar.displayOff.enabled.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.displayOffEnabled === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.displayOffEnabled = value }
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("bar.displayOff.timeout")
                        options: Lock.timerOptions(Lock.DISPLAY_OFF_TIMEOUTS)
                        current: Lock.nearestPresetKey(
                                     page.prefs.displayOffTimeout !== undefined
                                     ? page.prefs.displayOffTimeout
                                     : VitrailTokens.ranges.displayOffTimeout.value,
                                     Lock.DISPLAY_OFF_TIMEOUTS)
                        enabled: page.prefs.displayOffEnabled === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.displayOffTimeout = Number(key) }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "power"
                    icon: "power_settings_new"
                    title: page.t("bar.idlePower.section")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSelect {
                        objectName: "idlePowerActionSelect"
                        Layout.fillWidth: true
                        label: page.t("bar.idlePower.action")
                        options: [
                            { key: "none", icon: "close", label: page.t("bar.idlePower.none") },
                            { key: "suspend", icon: "bedtime", label: page.t("session.suspend") },
                            { key: "hibernate", icon: "downloading", label: page.t("session.hibernate") },
                            { key: "poweroff", icon: "power_settings_new", label: page.t("session.poweroff") }
                        ]
                        current: page.prefs.idlePowerAction || "none"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.idlePowerAction = key }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        wrapMode: Text.WordWrap
                        color: page.palette.muted
                        text: page.t("bar.idlePower.action.help")
                    }

                    VitrailSelect {
                        objectName: "idlePowerTimeoutSelect"
                        Layout.fillWidth: true
                        label: page.t("bar.idlePower.timeout")
                        options: Lock.timerOptions(Lock.IDLE_POWER_TIMEOUTS)
                        current: Lock.nearestPresetKey(
                                     page.prefs.idlePowerTimeout !== undefined
                                     ? page.prefs.idlePowerTimeout
                                     : 1800,
                                     Lock.IDLE_POWER_TIMEOUTS)
                        enabled: (page.prefs.idlePowerAction || "none") !== "none"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.idlePowerTimeout = Number(key) }
                    }
                }

                // --- TAB 3: SCREENSAVER -------------------------------------
                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "screensaver"
                    icon: "auto_awesome"
                    title: page.t("bar.section.screensaver")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 196
                        radius: VitrailTokens.radius
                        clip: true
                        color: VitrailTokens.color("surface")
                        border.width: 1
                        border.color: VitrailTokens.color("outline")

                        ScreensaverView {
                            anchors.fill: parent
                            active: page.tab === "screensaver"
                            interactive: false
                            style: page.prefs.screensaverStyle || "asciiMorph"
                            paletteMode: page.prefs.screensaverPalette || "theme"
                            speed: page.prefs.screensaverSpeed !== undefined ? page.prefs.screensaverSpeed : VitrailTokens.ranges.screensaverSpeed.value
                            showClock: page.prefs.screensaverShowClock !== false
                            wallpaperPath: page.prefs.wallpaper || ""
                            monoFont: page.prefs.fontConsole || "monospace"
                            strings: page.strings
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.margins: VitrailTokens.gap("sm")
                            radius: height / 2
                            implicitWidth: previewBadgeRow.implicitWidth + VitrailTokens.gap("md")
                            implicitHeight: previewBadgeRow.implicitHeight + VitrailTokens.gap("xs")
                            color: VitrailTokens.solid("surface", 0.72)
                            border.width: 1
                            border.color: VitrailTokens.color("outline")

                            RowLayout {
                                id: previewBadgeRow

                                anchors.centerIn: parent
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: "visibility"
                                    pixelSize: 13
                                    color: page.palette.primary
                                }

                                VitrailText {
                                    variant: "label"
                                    text: page.t("screensaver.preview")
                                    color: page.palette.foreground
                                }
                            }
                        }
                    }

                    VitrailSettingRow {
                        icon: "auto_awesome"
                        label: page.t("screensaver.enabled")
                        description: page.t("screensaver.enabled.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.screensaverEnabled === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.screensaverEnabled = value }
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("screensaver.timeout")
                        options: Lock.timerOptions(Lock.SCREENSAVER_TIMEOUTS)
                        current: Lock.nearestPresetKey(
                                     page.prefs.screensaverTimeout !== undefined
                                     ? page.prefs.screensaverTimeout
                                     : VitrailTokens.ranges.screensaverTimeout.value,
                                     Lock.SCREENSAVER_TIMEOUTS)
                        enabled: page.prefs.screensaverEnabled === true
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: function (key) { page.prefs.screensaverTimeout = Number(key) }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "body"
                            text: page.t("screensaver.style")
                            color: page.palette.foreground
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            wrapMode: Text.WordWrap
                            text: page.t("screensaver.style.help")
                            color: page.palette.muted
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: VitrailTokens.gap("sm")
                        columnSpacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: ScreensaverJS.STYLES

                            delegate: Rectangle {
                                id: styleCard

                                required property var modelData

                                readonly property bool selected: (page.prefs.screensaverStyle || "asciiMorph") === styleCard.modelData.id

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 100
                                implicitHeight: cardCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                                radius: VitrailTokens.radius * 0.75
                                color: styleCard.selected
                                       ? VitrailTokens.solid(page.palette.primary, 0.16, VitrailTokens.color("surfaceHigh"))
                                       : VitrailTokens.solid("foreground", styleCardHover.containsMouse ? 0.08 : 0.04, VitrailTokens.color("surfaceHigh"))
                                border.width: styleCard.selected ? 2 : 1
                                border.color: styleCard.selected ? page.palette.primary : VitrailTokens.color("outline")

                                ColumnLayout {
                                    id: cardCol

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: VitrailTokens.gap("sm")
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailIcon {
                                            icon: styleCard.modelData.icon
                                            pixelSize: 18
                                            color: styleCard.selected ? page.palette.primary : page.palette.muted
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "body"
                                            fontWeight: styleCard.selected ? "bold" : "medium"
                                            text: page.t(styleCard.modelData.labelKey)
                                            color: page.palette.foreground
                                            elide: Text.ElideRight
                                        }
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "label"
                                        wrapMode: Text.WordWrap
                                        text: page.t(styleCard.modelData.descKey)
                                        color: page.palette.muted
                                    }
                                }

                                MouseArea {
                                    id: styleCardHover

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: page.prefs.screensaverStyle = styleCard.modelData.id
                                }
                            }
                        }
                    }

                    VitrailSettingRow {
                        icon: "monitor"
                        label: page.t("screensaver.scope")
                        description: page.t("screensaver.scope.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: [
                                { key: "static", icon: "monitor", label: page.t("screensaver.scope.static") },
                                { key: "all", icon: "layers", label: page.t("screensaver.scope.all") }
                            ]
                            current: page.prefs.screensaverScope || "static"
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: function (key) { page.prefs.screensaverScope = key }
                        }
                    }

                    VitrailSettingRow {
                        icon: "palette"
                        label: page.t("screensaver.palette")
                        description: page.t("screensaver.palette.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: [
                                { key: "theme", label: page.t("screensaver.palette.theme") },
                                { key: "mono", label: page.t("screensaver.palette.mono") },
                                { key: "vivid", label: page.t("screensaver.palette.vivid") }
                            ]
                            current: page.prefs.screensaverPalette || "theme"
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: function (key) { page.prefs.screensaverPalette = key }
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("screensaver.speed")
                        suffix: "×"
                        decimals: 2
                        from: VitrailTokens.ranges.screensaverSpeed.min
                        to: VitrailTokens.ranges.screensaverSpeed.max
                        stepSize: VitrailTokens.ranges.screensaverSpeed.step
                        value: page.prefs.screensaverSpeed !== undefined ? page.prefs.screensaverSpeed : VitrailTokens.ranges.screensaverSpeed.value
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: function (value) { page.prefs.screensaverSpeed = Math.round(value * 100) / 100 }
                    }

                    VitrailSettingRow {
                        icon: "schedule"
                        label: page.t("screensaver.showClock")
                        description: page.t("screensaver.showClock.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.screensaverShowClock === undefined || page.prefs.screensaverShowClock === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.screensaverShowClock = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "lock"
                        label: page.t("screensaver.lockOnWake")
                        description: page.t("screensaver.lockOnWake.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.screensaverLockOnWake === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.screensaverLockOnWake = value }
                        }
                    }
                }
            }
        }
    }

    FileDialog {
        id: lockscreenWallpaperDialog

        title: page.t("appearance.pick.browse")
        fileMode: FileDialog.OpenFile
        nameFilters: ["Media (*.png *.jpg *.jpeg *.webp *.bmp *.mp4 *.webm *.mkv)"]
        onAccepted: {
            var local = decodeURIComponent(String(lockscreenWallpaperDialog.selectedFile).replace(/^file:\/\//, ""))
            if (local !== "")
                page.prefs.lockscreenWallpaper = local
        }
    }

    FileDialog {
        id: lockscreenAvatarDialog

        title: page.t("lock.field.pickAvatarTitle")
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif)"]
        onAccepted: {
            var local = decodeURIComponent(String(lockscreenAvatarDialog.selectedFile).replace(/^file:\/\//, ""))
            if (local !== "")
                page.prefs.lockscreenAvatarPath = local
        }
    }
}
