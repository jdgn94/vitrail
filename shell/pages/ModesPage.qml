import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../../kit/modes.js" as Modes
import "../../kit/presets.js" as Presets

// System modes category: automatic and manual desktop profiles that coordinate
// look presets, Do Not Disturb, night light, visualiser, wallpaper pause,
// and app launch/close automation.
Item {
    id: page

    property var palette
    property var prefs
    property var strings

    readonly property var modes: Modes.decode(page.prefs ? page.prefs.systemModes : "")
    readonly property string activeManual: page.prefs ? String(page.prefs.activeModeManual || "") : ""
    readonly property var allPresets: Presets.factory().concat(Presets.decode(page.prefs ? page.prefs.lookPresets : "[]"))

    property string confirmDeleteId: ""

    // Editor draft state
    property string editingId: ""
    property string draftName: ""
    property string draftIcon: Modes.ICONS[0]
    property int draftPriority: 50
    property bool draftDetectGames: false
    property string draftApps: ""
    property string draftAppMatch: "open"
    property bool draftScheduleEnabled: false
    property string draftScheduleStart: "09:00"
    property string draftScheduleEnd: "18:00"
    property var draftScheduleDays: [1, 2, 3, 4, 5, 6, 7]
    property string draftBlockApps: ""
    property string draftRequireApps: ""
    property string draftPresetId: ""
    property bool draftPauseWallpaper: false
    property bool draftDnd: false
    property string draftNightLight: ""
    property string draftVisualiser: ""
    property string draftLaunchApps: ""
    property string draftCloseApps: ""

    function t(key) {
        var table = page.strings || ({})
        var value = table[key]
        return value === undefined ? key : value
    }

    function modeName(mode) {
        return Modes.displayName(mode, page.t)
    }

    function activeManualLabel() {
        for (var i = 0; i < page.modes.length; i++) {
            if (page.modes[i] && page.modes[i].id === page.activeManual)
                return page.modeName(page.modes[i])
        }
        return page.activeManual
    }

    function presetLabel(presetId) {
        var target = String(presetId || "")
        if (target === "")
            return ""
        for (var i = 0; i < page.allPresets.length; i++) {
            var preset = page.allPresets[i]
            if (preset && preset.id === target)
                return preset.nameKey ? page.t(preset.nameKey) : String(preset.name || target)
        }
        return target
    }

    function presetOptions() {
        var out = [{ key: "", label: page.t("modes.actions.presetNone") }]
        for (var i = 0; i < page.allPresets.length; i++) {
            var preset = page.allPresets[i]
            if (!preset || !preset.id)
                continue
            out.push({
                key: preset.id,
                label: preset.nameKey ? page.t(preset.nameKey) : String(preset.name || preset.id)
            })
        }
        return out
    }

    function chipsFor(mode) {
        if (!mode)
            return []
        var out = []
        var triggers = mode.triggers || ({})
        var rules = mode.rules || ({})
        var actions = mode.actions || ({})

        if (triggers.detectGames || triggers.fullscreenGame)
            out.push({ text: page.t("modes.chip.games"), accent: false })
        if (Array.isArray(triggers.apps) && triggers.apps.length > 0)
            out.push({ text: page.t("modes.chip.apps").replace("%1", String(triggers.apps.length)), accent: false })
        if (triggers.schedule && triggers.schedule.enabled)
            out.push({ text: triggers.schedule.start + "–" + triggers.schedule.end, accent: false })
        if (actions.presetId)
            out.push({ text: page.presetLabel(actions.presetId), accent: true })
        if (actions.pauseWallpaper)
            out.push({ text: page.t("modes.chip.pause"), accent: false })
        if (actions.dnd)
            out.push({ text: page.t("modes.chip.dnd"), accent: false })
        if (actions.nightLight === "on" || actions.nightLight === "off")
            out.push({ text: page.t("modes.chip.nightLight") + ": " + page.t("modes.tri." + actions.nightLight), accent: false })
        if (actions.visualiser === "on" || actions.visualiser === "off")
            out.push({ text: page.t("modes.chip.visualiser") + ": " + page.t("modes.tri." + actions.visualiser), accent: false })
        if ((Array.isArray(rules.blockIfApps) && rules.blockIfApps.length > 0)
                || (Array.isArray(rules.requireApps) && rules.requireApps.length > 0))
            out.push({ text: page.t("modes.chip.exceptions"), accent: false })
        return out
    }

    function toggleManual(id) {
        if (!page.prefs)
            return
        var target = String(id || "")
        page.prefs.activeModeManual = (page.activeManual === target ? "" : target)
    }

    function setModeEnabled(id, enabled) {
        if (!page.prefs)
            return
        page.prefs.systemModes = Modes.encode(Modes.update(page.modes, id, { enabled: Boolean(enabled) }))
    }

    function deleteMode(id) {
        if (!page.prefs)
            return
        var target = String(id || "")
        page.prefs.systemModes = Modes.encode(Modes.remove(page.modes, target))
        if (page.activeManual === target)
            page.prefs.activeModeManual = ""
        if (page.confirmDeleteId === target)
            page.confirmDeleteId = ""
    }

    function restoreDefaults() {
        if (!page.prefs)
            return
        page.prefs.systemModes = ""
        page.confirmDeleteId = ""
        if (page.activeManual !== "") {
            var defs = Modes.defaults()
            var exists = defs.some(function (m) { return m.id === page.activeManual })
            if (!exists)
                page.prefs.activeModeManual = ""
        }
    }

    function toggleDraftDay(day) {
        var list = Array.isArray(page.draftScheduleDays) ? page.draftScheduleDays.slice() : []
        var idx = list.indexOf(day)
        if (idx >= 0)
            list.splice(idx, 1)
        else
            list.push(day)
        list.sort(function (a, b) { return a - b })
        page.draftScheduleDays = list
    }

    function openNewEditor() {
        page.editingId = ""
        page.draftName = ""
        page.draftIcon = Modes.ICONS[0]
        page.draftPriority = 50
        page.draftDetectGames = false
        page.draftApps = ""
        page.draftAppMatch = "open"
        page.draftScheduleEnabled = false
        page.draftScheduleStart = "09:00"
        page.draftScheduleEnd = "18:00"
        page.draftScheduleDays = [1, 2, 3, 4, 5, 6, 7]
        page.draftBlockApps = ""
        page.draftRequireApps = ""
        page.draftPresetId = ""
        page.draftPauseWallpaper = false
        page.draftDnd = false
        page.draftNightLight = ""
        page.draftVisualiser = ""
        page.draftLaunchApps = ""
        page.draftCloseApps = ""
        modeEditorPopup.open()
    }

    function openEditEditor(id) {
        var target = String(id || "")
        var found = null
        for (var i = 0; i < page.modes.length; i++) {
            if (page.modes[i] && page.modes[i].id === target) {
                found = page.modes[i]
                break
            }
        }
        if (!found)
            return
        var triggers = found.triggers || ({})
        var sched = triggers.schedule || ({})
        var rules = found.rules || ({})
        var actions = found.actions || ({})
        var auto = found.automation || ({})

        page.editingId = found.id
        page.draftName = page.modeName(found)
        page.draftIcon = found.icon || Modes.ICONS[0]
        page.draftPriority = isFinite(Number(found.priority)) ? Number(found.priority) : 50
        page.draftDetectGames = Boolean(triggers.detectGames || triggers.fullscreenGame)
        page.draftApps = Array.isArray(triggers.apps) ? triggers.apps.join(", ") : ""
        page.draftAppMatch = triggers.appMatch === "focused" ? "focused" : "open"
        page.draftScheduleEnabled = Boolean(sched.enabled)
        page.draftScheduleStart = sched.start || "09:00"
        page.draftScheduleEnd = sched.end || "18:00"
        page.draftScheduleDays = Array.isArray(sched.days) ? sched.days.slice() : [1, 2, 3, 4, 5, 6, 7]
        page.draftBlockApps = Array.isArray(rules.blockIfApps) ? rules.blockIfApps.join(", ") : ""
        page.draftRequireApps = Array.isArray(rules.requireApps) ? rules.requireApps.join(", ") : ""
        page.draftPresetId = String(actions.presetId || "")
        page.draftPauseWallpaper = Boolean(actions.pauseWallpaper)
        page.draftDnd = Boolean(actions.dnd)
        page.draftNightLight = String(actions.nightLight || "")
        page.draftVisualiser = String(actions.visualiser || "")
        page.draftLaunchApps = Array.isArray(auto.launchApps) ? auto.launchApps.join(", ") : ""
        page.draftCloseApps = Array.isArray(auto.closeAppsOnExit) ? auto.closeAppsOnExit.join(", ") : ""
        modeEditorPopup.open()
    }

    function saveEditor() {
        if (!page.prefs)
            return
        var trimmed = String(page.draftName || "").trim()
        var finalName = trimmed
        var existing = null
        if (page.editingId !== "") {
            for (var i = 0; i < page.modes.length; i++) {
                if (page.modes[i] && page.modes[i].id === page.editingId) {
                    existing = page.modes[i]
                    break
                }
            }
            if (existing && existing.nameKey && String(existing.name || "").trim() === "" && trimmed === page.t(existing.nameKey))
                finalName = ""
        }

        var payload = {
            name: finalName,
            icon: page.draftIcon,
            priority: Math.round(page.draftPriority),
            triggers: {
                detectGames: page.draftDetectGames,
                fullscreenGame: page.draftDetectGames,
                apps: Modes.parseList(page.draftApps),
                appMatch: page.draftAppMatch === "focused" ? "focused" : "open",
                schedule: {
                    enabled: page.draftScheduleEnabled,
                    start: Modes.cleanTime(page.draftScheduleStart, "09:00"),
                    end: Modes.cleanTime(page.draftScheduleEnd, "18:00"),
                    days: Modes.cleanDays(page.draftScheduleDays)
                }
            },
            rules: {
                blockIfApps: Modes.parseList(page.draftBlockApps),
                requireApps: Modes.parseList(page.draftRequireApps)
            },
            actions: {
                presetId: String(page.draftPresetId || ""),
                pauseWallpaper: page.draftPauseWallpaper,
                dnd: page.draftDnd,
                nightLight: Modes.cleanTriState(page.draftNightLight),
                visualiser: Modes.cleanTriState(page.draftVisualiser)
            },
            automation: {
                launchApps: Modes.parseList(page.draftLaunchApps),
                closeAppsOnExit: Modes.parseList(page.draftCloseApps)
            }
        }

        var next = page.editingId === ""
            ? Modes.add(page.modes, payload)
            : Modes.update(page.modes, page.editingId, payload)
        page.prefs.systemModes = Modes.encode(next)
        modeEditorPopup.close()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")

        Flickable {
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
                    icon: "bolt"
                    title: page.t("modes.status.title")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "content"
                            color: page.activeManual !== "" ? page.palette.primary : page.palette.muted
                            font.weight: page.activeManual !== "" ? Font.DemiBold : Font.Normal
                            wrapMode: Text.WordWrap
                            text: page.activeManual !== ""
                                  ? page.t("modes.status.manual").replace("%1", page.activeManualLabel())
                                  : page.t("modes.status.auto")
                        }

                        VitrailButton {
                            objectName: "modesClearManual"
                            visible: page.activeManual !== ""
                            variant: "outlined"
                            tone: "primary"
                            size: "sm"
                            icon: "close"
                            text: page.t("modes.status.clear")
                            onClicked: if (page.prefs) page.prefs.activeModeManual = ""
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailButton {
                            objectName: "modesAddButton"
                            variant: "tonal"
                            tone: "primary"
                            icon: "add"
                            text: page.t("modes.add")
                            onClicked: page.openNewEditor()
                        }

                        VitrailButton {
                            objectName: "modesRestoreButton"
                            variant: "outlined"
                            tone: "secondary"
                            icon: "restart_alt"
                            text: page.t("modes.restore")
                            onClicked: page.restoreDefaults()
                        }

                        Item { Layout.fillWidth: true }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    icon: "layers"
                    title: page.t("modes.list.title")
                    badge: String(page.modes.length)
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailText {
                        Layout.fillWidth: true
                        visible: page.modes.length === 0
                        variant: "content"
                        color: page.palette.muted
                        wrapMode: Text.WordWrap
                        text: page.t("modes.list.empty")
                    }

                    Repeater {
                        model: page.modes

                        delegate: Rectangle {
                            id: modeCard

                            required property var modelData

                            readonly property bool isManualActive: page.activeManual === modelData.id
                            readonly property bool isConfirmingDelete: page.confirmDeleteId === modelData.id
                            readonly property var chips: page.chipsFor(modelData)

                            Layout.fillWidth: true
                            implicitHeight: cardLayout.implicitHeight + 2 * VitrailTokens.gap("md")
                            radius: VitrailTokens.radius
                            color: VitrailTokens.solid(
                                isManualActive ? "primary" : "foreground",
                                isManualActive ? 0.10 : 0.04,
                                page.palette.surfaceHigh
                            )
                            border.width: isManualActive ? 2 : 1
                            border.color: isManualActive ? page.palette.primary : page.palette.outline
                            opacity: modelData.enabled ? 1 : 0.68

                            RowLayout {
                                id: cardLayout

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: VitrailTokens.gap("md")
                                spacing: VitrailTokens.gap("md")

                                Item {
                                    Layout.preferredWidth: VitrailTokens.card.sectionBadge
                                    Layout.preferredHeight: VitrailTokens.card.sectionBadge
                                    Layout.alignment: Qt.AlignTop

                                    VitrailShape {
                                        anchors.fill: parent
                                        kind: "cookie9"
                                        fill: VitrailTokens.solid(
                                            "primary",
                                            VitrailTokens.card.badgeAlpha,
                                            page.palette.surfaceHigh
                                        )
                                    }

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        icon: modelData.icon || "bolt"
                                        color: page.palette.primary
                                        pixelSize: 18
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.gap("xs")

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailText {
                                            variant: "subtitle"
                                            font.weight: Font.DemiBold
                                            color: page.palette.foreground
                                            text: page.modeName(modelData)
                                            elide: Text.ElideRight
                                        }

                                        Rectangle {
                                            implicitWidth: prioText.implicitWidth + 12
                                            implicitHeight: 18
                                            radius: 9
                                            color: VitrailTokens.solid("primary", VitrailTokens.card.pillFillAlpha, page.palette.surfaceHigh)
                                            border.width: 1
                                            border.color: Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.28)

                                            VitrailText {
                                                id: prioText
                                                anchors.centerIn: parent
                                                variant: "label"
                                                color: page.palette.primary
                                                text: "P" + String(modelData.priority)
                                            }
                                        }

                                        Item { Layout.fillWidth: true }
                                    }

                                    Flow {
                                        Layout.fillWidth: true
                                        visible: modeCard.chips.length > 0
                                        spacing: VitrailTokens.gap("xs")

                                        Repeater {
                                            model: modeCard.chips

                                            delegate: Rectangle {
                                                required property var modelData

                                                implicitWidth: chipText.implicitWidth + 14
                                                implicitHeight: 22
                                                radius: 11
                                                color: VitrailTokens.solid(
                                                    modelData.accent ? "primary" : "foreground",
                                                    modelData.accent ? 0.16 : 0.06,
                                                    page.palette.surfaceHigh
                                                )
                                                border.width: 1
                                                border.color: modelData.accent
                                                    ? Qt.rgba(page.palette.primary.r, page.palette.primary.g, page.palette.primary.b, 0.30)
                                                    : page.palette.outline

                                                VitrailText {
                                                    id: chipText
                                                    anchors.centerIn: parent
                                                    variant: "label"
                                                    color: modelData.accent ? page.palette.primary : page.palette.muted
                                                    text: modelData.text
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailButton {
                                        objectName: "modeToggleManual-" + modelData.id
                                        variant: modeCard.isManualActive ? "flat" : "tonal"
                                        tone: "primary"
                                        size: "sm"
                                        icon: modeCard.isManualActive ? "stop" : "play_arrow"
                                        text: modeCard.isManualActive ? page.t("modes.active") : page.t("modes.activate")
                                        onClicked: page.toggleManual(modelData.id)
                                    }

                                    VitrailSwitch {
                                        objectName: "modeEnableSwitch-" + modelData.id
                                        checked: Boolean(modelData.enabled)
                                        foreground: page.palette.foreground
                                        accent: page.palette.primary
                                        onToggled: function (value) { page.setModeEnabled(modelData.id, value) }
                                    }

                                    VitrailButton {
                                        objectName: "modeEdit-" + modelData.id
                                        variant: "plain"
                                        tone: "secondary"
                                        size: "sm"
                                        icon: "edit"
                                        onClicked: page.openEditEditor(modelData.id)
                                    }

                                    VitrailButton {
                                        objectName: "modeDelete-" + modelData.id
                                        variant: modeCard.isConfirmingDelete ? "flat" : "plain"
                                        tone: "error"
                                        size: "sm"
                                        icon: modeCard.isConfirmingDelete ? "check" : "delete"
                                        text: modeCard.isConfirmingDelete ? page.t("modes.deleteConfirm") : ""
                                        onClicked: {
                                            if (modeCard.isConfirmingDelete)
                                                page.deleteMode(modelData.id)
                                            else
                                                page.confirmDeleteId = modelData.id
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Popup {
        id: modeEditorPopup

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        dim: false
        padding: VitrailTokens.gap("lg")
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: Math.min(580, page.width - 2 * VitrailTokens.gap("lg"))
        height: Math.min(620, page.height - 2 * VitrailTokens.gap("lg"))

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: VitrailTokens.motion.smooth.scale; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
        }

        background: Rectangle {
            radius: VitrailTokens.radius * VitrailTokens.card.radiusFactor
            color: page.palette.surfaceHigh
            border.width: 1
            border.color: page.palette.outline
        }

        contentItem: ColumnLayout {
            spacing: VitrailTokens.gap("md")

            // Popup Header
            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("md")

                Item {
                    width: VitrailTokens.card.sectionBadge
                    height: VitrailTokens.card.sectionBadge

                    VitrailShape {
                        anchors.fill: parent
                        kind: "cookie9"
                        fill: VitrailTokens.solid("primary", VitrailTokens.card.badgeAlpha, page.palette.surfaceHigh)
                    }

                    VitrailIcon {
                        anchors.centerIn: parent
                        icon: page.draftIcon || "bolt"
                        pixelSize: VitrailTokens.size("subtitle")
                        color: page.palette.primary
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "subtitle"
                    font.weight: Font.DemiBold
                    color: page.palette.foreground
                    text: page.editingId === "" ? page.t("modes.editor.new") : page.t("modes.editor.edit")
                }

                VitrailButton {
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "close"
                    onClicked: modeEditorPopup.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: page.palette.outline
            }

            // Scrollable Editor Body
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: editorColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: editorColumn

                    width: parent.width
                    spacing: VitrailTokens.gap("lg")

                    // Name
                    VitrailField {
                        objectName: "modeEditorName"
                        Layout.fillWidth: true
                        label: page.t("modes.editor.name")
                        placeholder: page.t("modes.editor.namePlaceholder")
                        text: page.draftName
                        onTextChanged: page.draftName = text
                    }

                    // Icon grid
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            variant: "label"
                            color: page.palette.muted
                            text: page.t("modes.editor.icon")
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            Repeater {
                                model: Modes.ICONS

                                delegate: VitrailButton {
                                    required property string modelData

                                    variant: page.draftIcon === modelData ? "tonal" : "outlined"
                                    tone: page.draftIcon === modelData ? "primary" : "secondary"
                                    size: "sm"
                                    icon: modelData
                                    onClicked: page.draftIcon = modelData
                                }
                            }
                        }
                    }

                    // Priority
                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("modes.editor.priority")
                        from: 0
                        to: 100
                        stepSize: 5
                        snap: true
                        value: page.draftPriority
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        accentInk: page.palette.accentForeground
                        onMoved: function (value) { page.draftPriority = Math.round(value) }
                    }

                    // Triggers
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            variant: "subtitle"
                            font.weight: Font.DemiBold
                            color: page.palette.foreground
                            text: page.t("modes.editor.triggers")
                        }

                        VitrailSettingRow {
                            icon: "sports_esports"
                            label: page.t("modes.triggers.games")
                            description: page.t("modes.triggers.gamesHelp")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSwitch {
                                checked: page.draftDetectGames
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onToggled: function (value) { page.draftDetectGames = value }
                            }
                        }

                        VitrailField {
                            Layout.fillWidth: true
                            label: page.t("modes.triggers.apps")
                            placeholder: page.t("modes.triggers.appsPlaceholder")
                            text: page.draftApps
                            onTextChanged: page.draftApps = text
                        }

                        VitrailSettingRow {
                            icon: "apps"
                            label: page.t("modes.triggers.match")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSegmented {
                                options: [
                                    { key: "open", label: page.t("modes.triggers.match.open") },
                                    { key: "focused", label: page.t("modes.triggers.match.focused") }
                                ]
                                current: page.draftAppMatch
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                accentInk: page.palette.accentForeground
                                onSelected: function (key) { page.draftAppMatch = key }
                            }
                        }

                        VitrailSettingRow {
                            icon: "schedule"
                            label: page.t("modes.triggers.schedule")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSwitch {
                                checked: page.draftScheduleEnabled
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onToggled: function (value) { page.draftScheduleEnabled = value }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: page.draftScheduleEnabled
                            spacing: VitrailTokens.gap("sm")

                            VitrailField {
                                Layout.fillWidth: true
                                label: page.t("modes.triggers.start")
                                placeholder: "09:00"
                                text: page.draftScheduleStart
                                onTextChanged: page.draftScheduleStart = text
                            }

                            VitrailField {
                                Layout.fillWidth: true
                                label: page.t("modes.triggers.end")
                                placeholder: "18:00"
                                text: page.draftScheduleEnd
                                onTextChanged: page.draftScheduleEnd = text
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            visible: page.draftScheduleEnabled
                            spacing: VitrailTokens.gap("xs")

                            Repeater {
                                model: [1, 2, 3, 4, 5, 6, 7]

                                delegate: VitrailButton {
                                    required property int modelData

                                    readonly property bool chosen: Array.isArray(page.draftScheduleDays)
                                        && page.draftScheduleDays.indexOf(modelData) >= 0

                                    variant: chosen ? "tonal" : "outlined"
                                    tone: chosen ? "primary" : "secondary"
                                    size: "sm"
                                    text: page.t("modes.day." + modelData)
                                    onClicked: page.toggleDraftDay(modelData)
                                }
                            }
                        }
                    }

                    // Exceptions & conditions
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            variant: "subtitle"
                            font.weight: Font.DemiBold
                            color: page.palette.foreground
                            text: page.t("modes.editor.rules")
                        }

                        VitrailField {
                            Layout.fillWidth: true
                            label: page.t("modes.rules.blockApps")
                            placeholder: "steam_app_*, zoom"
                            text: page.draftBlockApps
                            onTextChanged: page.draftBlockApps = text
                        }

                        VitrailField {
                            Layout.fillWidth: true
                            label: page.t("modes.rules.requireApps")
                            placeholder: "discord, obs"
                            text: page.draftRequireApps
                            onTextChanged: page.draftRequireApps = text
                        }
                    }

                    // Actions on enter
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            variant: "subtitle"
                            font.weight: Font.DemiBold
                            color: page.palette.foreground
                            text: page.t("modes.editor.actions")
                        }

                        VitrailSelect {
                            Layout.fillWidth: true
                            label: page.t("modes.actions.preset")
                            options: page.presetOptions()
                            current: page.draftPresetId
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            panel: page.palette.surfaceHigh
                            onSelected: function (key) { page.draftPresetId = key }
                        }

                        VitrailSettingRow {
                            icon: "pause"
                            label: page.t("modes.actions.pauseWallpaper")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSwitch {
                                checked: page.draftPauseWallpaper
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onToggled: function (value) { page.draftPauseWallpaper = value }
                            }
                        }

                        VitrailSettingRow {
                            icon: "notifications_off"
                            label: page.t("modes.actions.dnd")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSwitch {
                                checked: page.draftDnd
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                onToggled: function (value) { page.draftDnd = value }
                            }
                        }

                        VitrailSettingRow {
                            icon: "dark_mode"
                            label: page.t("modes.actions.nightLight")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSegmented {
                                options: [
                                    { key: "", label: page.t("modes.tri.keep") },
                                    { key: "on", label: page.t("modes.tri.on") },
                                    { key: "off", label: page.t("modes.tri.off") }
                                ]
                                current: page.draftNightLight
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                accentInk: page.palette.accentForeground
                                onSelected: function (key) { page.draftNightLight = key }
                            }
                        }

                        VitrailSettingRow {
                            icon: "graphic_eq"
                            label: page.t("modes.actions.visualiser")
                            foreground: page.palette.foreground
                            muted: page.palette.muted

                            VitrailSegmented {
                                options: [
                                    { key: "", label: page.t("modes.tri.keep") },
                                    { key: "on", label: page.t("modes.tri.on") },
                                    { key: "off", label: page.t("modes.tri.off") }
                                ]
                                current: page.draftVisualiser
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                accentInk: page.palette.accentForeground
                                onSelected: function (key) { page.draftVisualiser = key }
                            }
                        }
                    }

                    // App automation
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailText {
                            variant: "subtitle"
                            font.weight: Font.DemiBold
                            color: page.palette.foreground
                            text: page.t("modes.editor.automation")
                        }

                        VitrailField {
                            Layout.fillWidth: true
                            label: page.t("modes.automation.launch")
                            placeholder: "obs, discord"
                            text: page.draftLaunchApps
                            onTextChanged: page.draftLaunchApps = text
                        }

                        VitrailField {
                            Layout.fillWidth: true
                            label: page.t("modes.automation.close")
                            placeholder: "discord"
                            text: page.draftCloseApps
                            onTextChanged: page.draftCloseApps = text
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: page.palette.outline
            }

            // Sticky Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Item { Layout.fillWidth: true }

                VitrailButton {
                    variant: "text"
                    tone: "secondary"
                    text: page.t("dialog.cancel")
                    onClicked: modeEditorPopup.close()
                }

                VitrailButton {
                    objectName: "modeEditorSave"
                    variant: "tonal"
                    tone: "primary"
                    icon: "check"
                    text: page.t("modes.save")
                    enabled: page.draftName.trim() !== ""
                    onClicked: page.saveEditor()
                }
            }
        }
    }
}
