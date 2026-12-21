import QtQuick
import QtTest
import "../../bar/kit"
import "../../bar/modes"
import "../../bar/widgets"
import "../../bar/modes/modes_ui.js" as ModesUI

// The System Modes bar element: button idle/active/manual states, right-click
// clear, popup cards, manual-override banner, empty state, manage link and
// settings gear.
TestCase {
    id: testCase

    name: "ModesBar"
    when: windowShown
    visible: true
    width: 440
    height: 760

    readonly property var strings: ({
        "bar.widget.modes": "System modes",
        "bar.modes.auto": "Automatic",
        "bar.modes.manual": "Manual",
        "bar.modes.reason.manual": "Active manually",
        "bar.modes.reason.game": "Active by game",
        "bar.modes.reason.app": "Active by app",
        "bar.modes.reason.schedule": "Active by schedule",
        "bar.modes.hintManual": "Right click to return to auto",
        "bar.modes.hintAuto": "Automatic · Click to pick a mode",
        "bar.modes.clearManual": "Return to automatic",
        "bar.modes.manage": "Manage modes",
        "bar.modes.empty": "No modes configured yet.",
        "bar.modes.summary.game": "Games",
        "bar.modes.summary.apps": "%1 apps",
        "bar.modes.summary.schedule": "%1–%2",
        "bar.modes.summary.manualOnly": "Manual only",
        "bar.modes.summary.pauseWall": "Pause wallpaper",
        "bar.modes.summary.dnd": "DND",
        "bar.modes.summary.night": "Night light",
        "bar.modes.summary.vis": "Visualiser",
        "bar.modes.summary.preset": "Preset",
        "modes.default.gaming": "Gaming",
        "modes.default.work": "Work & Focus",
        "modes.default.music": "Music",
        "modes.default.night": "Night",
        "modes.default.cinema": "Cinema",
        "modes.active": "Active"
    })

    readonly property var sampleModes: ([
        {
            id: "gaming",
            name: "",
            nameKey: "modes.default.gaming",
            icon: "sports_esports",
            triggers: { detectGames: true, fullscreenGame: true, apps: [], schedule: { enabled: false, start: "09:00", end: "18:00" } },
            actions: { presetId: "", dnd: true, nightLight: "", visualiser: "", pauseWallpaper: true }
        },
        {
            id: "music",
            name: "",
            nameKey: "modes.default.music",
            icon: "music_note",
            triggers: { detectGames: false, fullscreenGame: false, apps: ["spotify", "amberol"], schedule: { enabled: false, start: "09:00", end: "18:00" } },
            actions: { presetId: "dark", dnd: false, nightLight: "", visualiser: "on", pauseWallpaper: false }
        },
        {
            id: "custom",
            name: "Late Study",
            nameKey: "",
            icon: "bedtime",
            triggers: { detectGames: false, fullscreenGame: false, apps: [], schedule: { enabled: true, start: "22:00", end: "06:00" } },
            actions: { presetId: "", dnd: true, nightLight: "on", visualiser: "", pauseWallpaper: false }
        },
        {
            id: "focus",
            name: "Deep Focus",
            nameKey: "",
            icon: "",
            triggers: { detectGames: false, fullscreenGame: false, apps: [], schedule: { enabled: false, start: "09:00", end: "18:00" } },
            actions: { presetId: "", dnd: false, nightLight: "", visualiser: "", pauseWallpaper: false }
        }
    ])

    function t(key) {
        return strings[key] === undefined ? key : strings[key]
    }

    Component {
        id: buttonComponent

        ModesButton {
            width: 40
            height: 40
            strings: testCase.strings
        }
    }

    Component {
        id: panelComponent

        ModesPanel {
            width: 360
            strings: testCase.strings
        }
    }

    Component {
        id: desktopModesComponent

        DesktopModes {
            strings: testCase.strings
        }
    }

    VitrailPalette {
        id: palette
    }

    SignalSpy { id: cleared; signalName: "clearRequested" }
    SignalSpy { id: clicked; signalName: "clicked" }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function build(component, props) {
        var item = createTemporaryObject(component, testCase)
        for (var key in props)
            item[key] = props[key]
        return item
    }

    function find(item, name) {
        var out = []
        function walk(node) {
            if (node.objectName === name)
                out.push(node)
            var kids = node.children || []
            for (var i = 0; i < kids.length; i++)
                walk(kids[i])
        }
        walk(item)
        return out
    }

    // --- helpers -------------------------------------------------------------

    function test_ui_helpers_format_labels_reasons_and_captions() {
        compare(ModesUI.labelOf({ id: "x", name: "Custom", nameKey: "modes.default.gaming" }, t), "Custom")
        compare(ModesUI.labelOf({ id: "gaming", name: "", nameKey: "modes.default.gaming" }, t), "Gaming")
        compare(ModesUI.labelOf({ id: "m", name: "", labelKey: "modes.default.music" }, t), "Music")
        compare(ModesUI.labelOf({ id: "fallback" }, t), "fallback")
        compare(ModesUI.iconOf(null), "bolt")
        compare(ModesUI.iconOf(sampleModes[0]), "sports_esports")
        compare(ModesUI.reasonLabel("manual", t), "Active manually")
        compare(ModesUI.reasonLabel("game", t), "Active by game")
        compare(ModesUI.reasonLabel("app", t), "Active by app")
        compare(ModesUI.reasonLabel("schedule", t), "Active by schedule")
        compare(ModesUI.reasonLabel("none", t), "Automatic")
        compare(ModesUI.modeCaption(sampleModes[0], t), "Games · Pause wallpaper · DND")
        compare(ModesUI.modeCaption(sampleModes[1], t), "2 apps · Preset · Visualiser")
        compare(ModesUI.modeCaption(sampleModes[2], t), "22:00–06:00 · DND · Night light")
        compare(ModesUI.modeCaption(sampleModes[3], t), "Manual only")
    }

    // --- button --------------------------------------------------------------

    function test_button_idle_and_active_states() {
        var button = build(buttonComponent, { activeMode: null, reason: "none", manualId: "" })
        verify(!button.active)
        verify(button.shown)
        compare(button.highlighted, false)
        compare(button.icon, "bolt")
        compare(button.tone, "secondary")
        compare(button.tooltip, "System modes")
        compare(button.tooltipDetail, "Automatic · Click to pick a mode")

        button.activeMode = sampleModes[0]
        button.reason = "game"
        verify(button.active)
        compare(button.highlighted, true)
        compare(button.icon, "sports_esports")
        compare(button.tone, "primary")
        compare(button.tooltip, "System modes · Gaming")
        compare(button.tooltipDetail, "Active by game")

        button.activeMode = sampleModes[2]
        button.reason = "manual"
        button.manualId = "custom"
        compare(button.icon, "bedtime")
        compare(button.tooltip, "System modes · Late Study")
        compare(button.tooltipDetail, "Active manually · Right click to return to auto")
    }

    function test_button_right_click_clears_only_when_manual() {
        var button = build(buttonComponent, { activeMode: sampleModes[0], reason: "game", manualId: "" })
        cleared.target = button
        clicked.target = button
        cleared.clear()
        clicked.clear()

        mouseClick(button, 20, 20, Qt.LeftButton)
        compare(clicked.count, 1)

        mouseClick(button, 20, 20, Qt.RightButton)
        compare(cleared.count, 0)

        button.manualId = "gaming"
        button.reason = "manual"
        mouseClick(button, 20, 20, Qt.RightButton)
        compare(cleared.count, 1)
    }

    // --- panel ---------------------------------------------------------------

    function test_panel_renders_modes_and_toggles_on_click() {
        var panel = build(panelComponent, {
            modes: sampleModes,
            activeMode: sampleModes[1],
            activeId: "music",
            reason: "app",
            manualId: ""
        })
        waitForRendering(panel)

        var toggled = []
        panel.modeToggled.connect(function (id) { toggled.push(id) })

        var gamingCard = find(panel, "modeCard-gaming")[0]
        var musicCard = find(panel, "modeCard-music")[0]
        var customCard = find(panel, "modeCard-custom")[0]
        var focusCard = find(panel, "modeCard-focus")[0]
        verify(gamingCard !== undefined)
        verify(musicCard !== undefined)
        verify(customCard !== undefined)
        verify(focusCard !== undefined)

        compare(gamingCard.title, "Gaming")
        compare(gamingCard.active, false)
        compare(gamingCard.badge, "")

        compare(musicCard.title, "Music")
        compare(musicCard.active, true)
        compare(musicCard.badge, "Active")

        compare(focusCard.icon, "bolt")

        verify(!find(panel, "modesEmpty")[0].visible)
        verify(!find(panel, "modesClearManual")[0].visible)

        mouseClick(gamingCard, gamingCard.width / 2, gamingCard.height / 2)
        compare(toggled, ["gaming"])
    }

    function test_panel_manual_override_banner_and_actions() {
        var panel = build(panelComponent, {
            modes: sampleModes,
            activeMode: sampleModes[2],
            activeId: "custom",
            reason: "manual",
            manualId: "custom"
        })
        waitForRendering(panel)

        var clearCount = 0
        var manageCount = 0
        var settingsCount = 0
        panel.clearManualRequested.connect(function () { clearCount++ })
        panel.manageRequested.connect(function () { manageCount++ })
        panel.settingsRequested.connect(function () { settingsCount++ })

        var customCard = find(panel, "modeCard-custom")[0]
        compare(customCard.active, true)
        compare(customCard.badge, "Manual")

        var clearBtn = find(panel, "modesClearManual")[0]
        verify(clearBtn.visible)
        clearBtn.clicked()
        compare(clearCount, 1)

        find(panel, "modesManage")[0].clicked()
        compare(manageCount, 1)

        find(panel, "popupSettings")[0].clicked()
        compare(settingsCount, 1)
    }

    function test_panel_empty_state() {
        var panel = build(panelComponent, {
            modes: [],
            activeMode: null,
            activeId: "",
            reason: "none",
            manualId: ""
        })
        waitForRendering(panel)

        var emptyLabel = find(panel, "modesEmpty")[0]
        verify(emptyLabel.visible)
        compare(emptyLabel.text, "No modes configured yet.")
    }

    // --- desktop widget ------------------------------------------------------

    function test_desktop_modes_grid_pills_compact_and_interactions() {
        var widget = build(desktopModesComponent, {
            modes: sampleModes,
            activeMode: sampleModes[1],
            activeId: "music",
            reason: "app",
            manualId: "",
            variant: "grid",
            columns: 2,
            showReason: true,
            showCaptions: true
        })
        waitForRendering(widget)

        compare(widget.effectiveStyle, "grid")
        compare(widget.effectiveColumns, 2)
        compare(widget.implicitWidth, 320)
        verify(widget.implicitHeight > 0)

        var toggled = []
        var clearCount = 0
        widget.modeToggled.connect(function (id) { toggled.push(id) })
        widget.clearManualRequested.connect(function () { clearCount++ })

        var gamingTile = find(widget, "desktopModeItem-gaming")[0]
        var musicTile = find(widget, "desktopModeItem-music")[0]
        var clearBtn = find(widget, "desktopModesClearManual")[0]
        verify(gamingTile !== undefined)
        verify(musicTile !== undefined)
        verify(clearBtn !== undefined && !clearBtn.visible)

        mouseClick(gamingTile, gamingTile.width / 2, gamingTile.height / 2)
        compare(toggled, ["gaming"])

        widget.activeMode = sampleModes[2]
        widget.activeId = "custom"
        widget.reason = "manual"
        widget.manualId = "custom"
        waitForRendering(widget)

        verify(clearBtn.visible)
        mouseClick(clearBtn, clearBtn.width / 2, clearBtn.height / 2)
        compare(clearCount, 1)

        // Switch to pills style
        widget.variant = "pills"
        waitForRendering(widget)
        compare(widget.effectiveStyle, "pills")
        compare(widget.implicitWidth, 320)
        verify(widget.implicitHeight > 0)

        var musicPill = find(widget, "desktopModeItem-music")[0]
        verify(musicPill !== undefined)
        mouseClick(musicPill, musicPill.width / 2, musicPill.height / 2)
        compare(toggled, ["gaming", "music"])

        var pillsClearBtn = find(widget, "desktopModesClearManual")[0]
        verify(pillsClearBtn !== undefined && pillsClearBtn.visible)
        mouseClick(pillsClearBtn, pillsClearBtn.width / 2, pillsClearBtn.height / 2)
        compare(clearCount, 2)

        // Switch to compact capsule style
        widget.variant = "compact"
        waitForRendering(widget)
        compare(widget.effectiveStyle, "compact")
        verify(widget.implicitWidth > 0)
        verify(widget.implicitHeight > 0)

        var customChip = find(widget, "desktopModeItem-custom")[0]
        verify(customChip !== undefined)
        mouseClick(customChip, customChip.width / 2, customChip.height / 2)
        compare(toggled, ["gaming", "music", "custom"])
    }

    function test_desktop_modes_preview_sample_uses_defaults() {
        var widget = build(desktopModesComponent, {
            modes: [],
            activeMode: null,
            activeId: "",
            reason: "none",
            manualId: "",
            previewSample: true,
            interactive: false
        })
        waitForRendering(widget)

        compare(widget.usingSample, true)
        compare(widget.effectiveActiveId, "work")
        compare(widget.effectiveReason, "manual")
        compare(widget.effectiveManualId, "work")

        var workTile = find(widget, "desktopModeItem-work")[0]
        var gamingTile = find(widget, "desktopModeItem-gaming")[0]
        var clearBtn = find(widget, "desktopModesClearManual")[0]
        verify(workTile !== undefined)
        verify(gamingTile !== undefined)
        verify(clearBtn !== undefined && clearBtn.visible)

        var toggled = []
        widget.modeToggled.connect(function (id) { toggled.push(id) })
        mouseClick(gamingTile, gamingTile.width / 2, gamingTile.height / 2)
        compare(toggled, [])
    }
}
