import QtQuick
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../../bar/barview.js" as BarView

// Bar category: everything about the bar that is not where its elements go.
// Placement, chips, dividers, density and the elements' own options are in the
// in-place desktop editor (right-click → Edit → Bar), so this page keeps the
// bar's own chrome: the frame and panels, notifications, the OSD, the widget
// timers, the background visualiser and capture. One block per output carries
// the bar overrides that only that screen uses (edge and style).
//
// An empty preference inherits the family default from VitrailStyle.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string tab: "frame"
    // The languages Translate can write in (code, own name); "" follows the system's.
    readonly property var translateOptions: [{ key: "", label: page.t("bar.capture.translate.system") }].concat([
        ["en", "English"], ["es", "Español"], ["de", "Deutsch"], ["fr", "Français"], ["it", "Italiano"],
        ["pt", "Português"], ["ru", "Русский"], ["ja", "日本語"], ["zh-CN", "中文"], ["ko", "한국어"],
        ["ar", "العربية"], ["nl", "Nederlands"], ["pl", "Polski"], ["tr", "Türkçe"], ["hi", "हिन्दी"],
        ["sv", "Svenska"], ["uk", "Українська"]
    ].map(function (pair) { return { key: pair[0], label: pair[1] } }))
    // Hyprland's outputs as injected at launch; the per-monitor block below
    // only matters when there is more than one.
    property var monitors: ({ available: false, monitors: [] })

    readonly property var live: page.monitors && page.monitors.monitors ? page.monitors.monitors : []

    onTabChanged: scroller.contentY = 0

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    // "top-right" and friends, with the panel's default when unset.
    readonly property string notificationPosition: page.prefs.notificationPosition || "top-right"
    readonly property var notificationEdge: page.notificationPosition.split("-")[0]
    readonly property var notificationSide: page.notificationPosition.split("-")[1]

    function options(prefix, keys, icons) {
        return keys.map(function (key) {
            return { key: key, icon: icons[key], label: page.t(prefix + key) }
        })
    }

    // One output's bar overrides: only the edge and the style may differ from
    // the global bar; "" follows it.
    function barOf(monitor) {
        return BarView.override(BarView.document(page.prefs.barMonitors || ""), monitor.name)
    }

    function barEdgeOf(monitor) {
        var edge = page.barEdgeOverrideOf(monitor)
        return edge !== "" ? edge : (page.prefs.barEdge || "left")
    }

    function barEdgeOverrideOf(monitor) {
        var entry = page.barOf(monitor)
        return entry && typeof entry.edge === "string" ? entry.edge : ""
    }

    function barStyleOf(monitor) {
        var entry = page.barOf(monitor)
        return entry && typeof entry.style === "string" ? entry.style : ""
    }

    function setBar(monitor, patch) {
        var text = BarView.update(page.prefs.barMonitors || "", monitor.name, patch)
        if (text === null)
            return
        page.prefs.barMonitors = text
    }

    readonly property var icons: ({
        frame: { full: "border_outer", corners: "rounded_corner", none: "border_clear" },
        vertical: { top: "vertical_align_top", bottom: "vertical_align_bottom" },
        visualiser: { bars: "bar_chart", reflection: "flip", panel: "crop_free",
                      circle: "radio_button_checked", waves: "waves" }
    })

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")


        VitrailTabs {
            Layout.fillWidth: true
            variant: "pills"
            tabs: [
                { key: "frame", icon: "crop_free", label: page.t("bar.tab.framePanels") },
                { key: "notifications", icon: "notifications", label: page.t("bar.section.notifications") },
                { key: "osd", icon: "tune", label: page.t("bar.section.osd") },
                { key: "widgets", icon: "timer", label: page.t("bar.section.widgets") },
                { key: "background", icon: "graphic_eq", label: page.t("bar.section.background") },
                { key: "capture", icon: "screenshot_monitor", label: page.t("bar.section.capture") },
                { key: "lockscreen", icon: "lock", label: page.t("bar.section.lockscreen") }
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

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "frame"
                    icon: "crop_free"
                    title: page.t("bar.frame")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "rounded_corner"
                        label: page.t("bar.frame")
                        description: page.t("bar.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: page.options("bar.frame.", Object.keys(VitrailVariants.frame), page.icons.frame)
                            current: page.prefs.frameStyle || VitrailStyle.defaults.frame
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.frameStyle = key
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.frameSize")
                        suffix: " px"
                        from: VitrailTokens.ranges.frame.min
                        to: VitrailTokens.ranges.frame.max
                        stepSize: VitrailTokens.ranges.frame.step
                        value: page.prefs.frameSize
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.frameSize = value
                    }
                }

                // One block per output, where the bar lives: its own edge and
                // style, with the global bar as the default.
                Repeater {
                    model: page.live

                    delegate: Section {
                        required property var modelData

                        Layout.fillWidth: true
                        visible: page.tab === "frame" && page.live.length > 1
                        icon: "monitor"
                        title: modelData.name
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailSettingRow {
                            icon: "dock_to_left"
                            label: page.t("bar.monitors.edge")
                            description: page.t("bar.monitors.help")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSegmented {
                                objectName: "barEdge." + modelData.name
                                options: [
                                    { key: "", label: page.t("bar.monitors.edge.global"), icon: "public" },
                                    { key: "left", label: page.t("bar.edge.left"), icon: "left_panel_open" },
                                    { key: "top", label: page.t("bar.edge.top"), icon: "top_panel_open" },
                                    { key: "right", label: page.t("bar.edge.right"), icon: "right_panel_open" },
                                    { key: "bottom", label: page.t("bar.edge.bottom"), icon: "bottom_panel_open" }
                                ]
                                current: page.barEdgeOverrideOf(modelData)
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onSelected: function (key) {
                                    page.setBar(modelData, { edge: key })
                                }
                            }
                        }

                        VitrailSettingRow {
                            icon: "style"
                            label: page.t("bar.monitors.style")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSelect {
                                Layout.preferredWidth: VitrailTokens.size("display") * 8
                                current: page.barStyleOf(modelData)
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                options: [{ key: "", label: page.t("bar.monitors.style.global") }].concat(
                                    Object.keys(VitrailVariants.bar).map(function (key) {
                                        return { key: key, label: page.t("bar.style." + key) }
                                    }))
                                onSelected: function (key) {
                                    page.setBar(modelData, { style: key })
                                }
                            }
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "notifications"
                    icon: "notifications"
                    title: page.t("bar.section.notifications")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.panelSize")
                        suffix: " px"
                        from: VitrailTokens.ranges.panel.min
                        to: VitrailTokens.ranges.panel.max
                        stepSize: VitrailTokens.ranges.panel.step
                        value: page.prefs.panelSize
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.panelSize = value
                    }

                    // "top-right" and friends: one segment picks the edge, the
                    // other where along it.
                    VitrailSettingRow {
                        icon: "vertical_align_center"
                        label: page.t("bar.notifications")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: page.options("bar.edge.", ["top", "bottom"], page.icons.vertical)
                            current: page.notificationEdge
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.notificationPosition = key + "-" + page.notificationSide
                        }

                        VitrailSegmented {
                            options: [
                                { key: "left", icon: "align_horizontal_left", label: page.t("bar.edge.left") },
                                { key: "center", icon: "align_horizontal_center", label: page.t("bar.notifications.center") },
                                { key: "right", icon: "align_horizontal_right", label: page.t("bar.edge.right") }
                            ]
                            current: page.notificationSide
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.notificationPosition = page.notificationEdge + "-" + key
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.notifications.max")
                        from: VitrailTokens.ranges.notifications.min
                        to: VitrailTokens.ranges.notifications.max
                        stepSize: VitrailTokens.ranges.notifications.step
                        value: page.prefs.notificationMax
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.notificationMax = value
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "notifications"
                    icon: "notifications_active"
                    title: page.t("bar.notifications.behaviour")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "snooze"
                        label: page.t("bar.notifications.snooze")
                        description: page.t("bar.notifications.snooze.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.notificationSnooze === undefined || page.prefs.notificationSnooze === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.notificationSnooze = value }
                        }
                    }

                    VitrailField {
                        id: mutedField

                        Layout.fillWidth: true
                        size: "sm"
                        label: page.t("bar.notifications.muted")
                        supportingText: page.t("bar.notifications.muted.help")
                        text: page.prefs.notificationMuted || ""
                        onTextChanged: if (mutedField.text !== (page.prefs.notificationMuted || ""))
                                            page.prefs.notificationMuted = mutedField.text
                    }

                    VitrailField {
                        id: urgentField

                        Layout.fillWidth: true
                        size: "sm"
                        label: page.t("bar.notifications.urgent")
                        supportingText: page.t("bar.notifications.urgent.help")
                        text: page.prefs.notificationUrgentApps || ""
                        onTextChanged: if (urgentField.text !== (page.prefs.notificationUrgentApps || ""))
                                            page.prefs.notificationUrgentApps = urgentField.text
                    }

                    VitrailSettingRow {
                        icon: "priority_high"
                        label: page.t("bar.notifications.urgentBypass")
                        description: page.t("bar.notifications.urgentBypass.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.notificationUrgentBypass === undefined
                                     || page.prefs.notificationUrgentBypass === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.notificationUrgentBypass = value }
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "capture"
                    icon: "screenshot_monitor"
                    title: page.t("bar.section.capture")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailField {
                        Layout.fillWidth: true
                        label: page.t("bar.capture.dir")
                        placeholder: page.t("bar.capture.dirHelp")
                        text: page.prefs.captureDir
                        onTextChanged: page.prefs.captureDir = text
                    }

                    VitrailField {
                        Layout.fillWidth: true
                        label: page.t("bar.capture.recordDir")
                        placeholder: page.t("bar.capture.dirHelp")
                        text: page.prefs.captureRecordDir
                        onTextChanged: page.prefs.captureRecordDir = text
                    }

                    VitrailSettingRow {
                        icon: "crop_free"
                        label: page.t("bar.capture.recordRegion")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.captureRecordRegion
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.captureRecordRegion = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "mic"
                        label: page.t("bar.capture.audio")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.captureRecordAudio
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.captureRecordAudio = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "water_drop"
                        label: page.t("bar.capture.animation")
                        description: page.t("bar.capture.animation.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.captureAnimation === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.captureAnimation = value }
                        }
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("bar.capture.editorTool")
                        options: [
                            { key: "pencil", label: page.t("capture.editor.pencil") },
                            { key: "text", label: page.t("capture.editor.text") },
                            { key: "shape", label: page.t("capture.editor.shape") },
                            { key: "arrow", label: page.t("capture.editor.arrow") }
                        ]
                        current: page.prefs.editorTool || "pencil"
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: page.prefs.editorTool = key
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        wrapMode: Text.WordWrap
                        text: page.t("bar.capture.editorTool.help")
                    }

                    VitrailSettingRow {
                        icon: "history"
                        label: page.t("bar.capture.editorRemember")
                        description: page.t("bar.capture.editorRemember.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.editorRemember === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.editorRemember = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "auto_awesome"
                        label: page.t("bar.capture.ai")
                        description: page.t("bar.capture.ai.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.captureAi === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.captureAi = value }
                        }
                    }

                    VitrailField {
                        Layout.fillWidth: true
                        label: page.t("bar.capture.ocr")
                        placeholder: page.t("bar.capture.ocr.placeholder")
                        supportingText: page.t("bar.capture.ocr.help")
                        text: page.prefs.ocrLanguages
                        onTextChanged: page.prefs.ocrLanguages = text
                    }

                    VitrailSettingRow {
                        icon: "manage_search"
                        label: page.t("bar.capture.detect")
                        description: page.t("bar.capture.detect.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.captureDetect === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.captureDetect = value }
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.capture.palette")
                        from: VitrailTokens.ranges.capturePalette.min
                        to: VitrailTokens.ranges.capturePalette.max
                        stepSize: VitrailTokens.ranges.capturePalette.step
                        value: page.prefs.capturePaletteSize
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.capturePaletteSize = value
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        wrapMode: Text.WordWrap
                        text: page.t("bar.capture.palette.help")
                    }

                    VitrailSelect {
                        Layout.fillWidth: true
                        label: page.t("bar.capture.translate")
                        options: page.translateOptions
                        current: page.prefs.translateTarget || ""
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        panel: page.palette.surfaceHigh
                        onSelected: page.prefs.translateTarget = key
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        wrapMode: Text.WordWrap
                        text: page.t("bar.capture.translate.help")
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "osd"
                    icon: "tune"
                    title: page.t("bar.section.osd")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "keyboard"
                        label: page.t("bar.osd.keys")
                        description: page.t("bar.osd.keys.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.osdKeys === undefined || page.prefs.osdKeys === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.osdKeys = value }
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.osd.keyTime")
                        suffix: " ms"
                        from: VitrailTokens.ranges.osdKey.min
                        to: VitrailTokens.ranges.osdKey.max
                        stepSize: VitrailTokens.ranges.osdKey.step
                        value: page.prefs.osdKeyTime
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.osdKeyTime = value
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.osd.hotZone")
                        suffix: " px"
                        from: VitrailTokens.ranges.osdHot.min
                        to: VitrailTokens.ranges.osdHot.max
                        stepSize: VitrailTokens.ranges.osdHot.step
                        value: page.prefs.osdHotZone
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.osdHotZone = value
                    }

                    VitrailSettingRow {
                        icon: "aspect_ratio"
                        label: page.t("bar.osd.size")
                        description: page.t("bar.osd.size.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: [
                                { key: "sm", label: page.t("bar.osd.size.sm") },
                                { key: "md", label: page.t("bar.osd.size.md") },
                                { key: "lg", label: page.t("bar.osd.size.lg") }
                            ]
                            current: page.prefs.osdSize || VitrailTokens.osd.size
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.osdSize = key
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "widgets"
                    icon: "timer"
                    title: page.t("bar.section.widgets")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.widgets.pomodoroWork")
                        suffix: " min"
                        from: VitrailTokens.ranges.pomodoroWork.min
                        to: VitrailTokens.ranges.pomodoroWork.max
                        stepSize: VitrailTokens.ranges.pomodoroWork.step
                        value: page.prefs.pomodoroWork
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.pomodoroWork = value
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.widgets.pomodoroRest")
                        suffix: " min"
                        from: VitrailTokens.ranges.pomodoroRest.min
                        to: VitrailTokens.ranges.pomodoroRest.max
                        stepSize: VitrailTokens.ranges.pomodoroRest.step
                        value: page.prefs.pomodoroRest
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.pomodoroRest = value
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.widgets.pomodoroCycles")
                        from: VitrailTokens.ranges.pomodoroCycles.min
                        to: VitrailTokens.ranges.pomodoroCycles.max
                        stepSize: VitrailTokens.ranges.pomodoroCycles.step
                        value: page.prefs.pomodoroCycles
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.pomodoroCycles = value
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.widgets.timerMinutes")
                        suffix: " min"
                        from: VitrailTokens.ranges.timerMinutes.min
                        to: VitrailTokens.ranges.timerMinutes.max
                        stepSize: VitrailTokens.ranges.timerMinutes.step
                        value: page.prefs.timerMinutes
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.timerMinutes = value
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "background"
                    icon: "graphic_eq"
                    title: page.t("bar.section.background")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "graphic_eq"
                        label: page.t("bar.visualiser.enabled")
                        description: page.t("bar.visualiser.enabled.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.visualiserEnabled
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.visualiserEnabled = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "bar_chart"
                        label: page.t("bar.visualiser.variant")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: page.options("bar.visualiser.variant.",
                                                  Object.keys(VitrailVariants.visualiser),
                                                  page.icons.visualiser)
                            current: page.prefs.visualiserVariant || VitrailStyle.defaults.visualiser
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.visualiserVariant = key
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.visualiser.height")
                        suffix: " px"
                        from: VitrailTokens.ranges.visualiserHeight.min
                        to: VitrailTokens.ranges.visualiserHeight.max
                        stepSize: VitrailTokens.ranges.visualiserHeight.step
                        value: page.prefs.visualiserHeight
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.visualiserHeight = value
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "osd"
                    icon: "speed"
                    title: page.t("bar.osd.steps")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.osd.step")
                        suffix: "%"
                        from: VitrailTokens.ranges.osdStep.min
                        to: VitrailTokens.ranges.osdStep.max
                        stepSize: VitrailTokens.ranges.osdStep.step
                        value: page.prefs.osdStep
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.osdStep = value
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("bar.osd.brightnessStep")
                        suffix: "%"
                        from: VitrailTokens.ranges.osdBrightnessStep.min
                        to: VitrailTokens.ranges.osdBrightnessStep.max
                        stepSize: VitrailTokens.ranges.osdBrightnessStep.step
                        value: page.prefs.osdBrightnessStep
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.osdBrightnessStep = value
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "lockscreen"
                    icon: "lock"
                    title: page.t("bar.section.lockscreen")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "sync"
                        label: page.t("bar.lockscreen.syncDesktop")
                        description: page.t("bar.lockscreen.syncDesktop.help")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.lockscreenSyncDesktop === true
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.lockscreenSyncDesktop = value }
                        }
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
                    visible: page.tab === "lockscreen"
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
            }
        }
    }
}
