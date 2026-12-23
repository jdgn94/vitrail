import QtQuick
import QtTest
import "../../kit"
import "../../bar/shortcuts/shortcuts.js" as Shortcuts
import "../../bar/widgets.js" as Registry
import "../../bar/layouts.js" as Layouts
import "../../bar/widgets"

// Unit tests for Widget #19 (shortcuts): pure model helpers, registry &
// layout overrides, all 3 M3E styles (grid, dock, list), inline manage/add
// view transition, reorder/remove/launch signals, and sample preview mode.
TestCase {
    id: testCase

    name: "DesktopShortcuts"
    when: windowShown
    visible: true
    width: 600
    height: 500

    VitrailPalette {
        id: palette
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            secondary: palette.secondary,
            error: palette.error,
            outline: palette.outline,
            accentForeground: palette.accentForeground
        }, true, "glass", ({}))
    }

    readonly property var testStrings: ({
        "panel.widget.shortcuts": "Shortcuts",
        "shortcuts.kind.app": "App",
        "shortcuts.kind.folder": "Folder",
        "shortcuts.kind.command": "Command",
        "shortcuts.widget.empty": "No shortcuts yet",
        "shortcuts.widget.manage": "Manage",
        "shortcuts.widget.add": "Add",
        "shortcuts.widget.done": "Done",
        "shortcuts.widget.labelPlaceholder": "Label",
        "shortcuts.widget.targetAppPlaceholder": "firefox.desktop",
        "shortcuts.widget.targetFolderPlaceholder": "~/Downloads",
        "shortcuts.widget.targetCommandPlaceholder": "kitty -e btop",
        "shortcuts.widget.pickFolder": "Choose folder"
    })

    Component {
        id: shortcutsComponent

        DesktopShortcuts {
            strings: testCase.testStrings
        }
    }

    function test_model_parse_add_move_remove_and_limits() {
        compare(Shortcuts.parseItems(""), [])
        compare(Shortcuts.parseItems("not-json"), [])

        var list = []
        list = Shortcuts.addItem(list, "app", "Firefox", "firefox.desktop", "public")
        list = Shortcuts.addItem(list, "folder", "", "/home/user/Downloads", "")
        list = Shortcuts.addItem(list, "command", "Top", "kitty -e btop", "")
        compare(list.length, 3)
        compare(list[0].kind, "app")
        compare(list[0].label, "Firefox")
        compare(list[0].icon, "public")
        compare(list[1].kind, "folder")
        compare(list[1].label, "Downloads")
        compare(list[1].icon, "folder")
        compare(list[2].kind, "command")
        compare(list[2].icon, "terminal")

        // Round-trip serialization
        var json = Shortcuts.serializeItems(list)
        var parsed = Shortcuts.parseItems(json)
        compare(parsed.length, 3)
        compare(parsed[0].target, "firefox.desktop")
        compare(parsed[1].target, "/home/user/Downloads")

        // Reorder: move index 2 ("Top") to index 0
        var moved = Shortcuts.moveItem(parsed, 2, 0)
        compare(moved[0].label, "Top")
        compare(moved[1].label, "Firefox")
        compare(moved[2].label, "Downloads")

        // Remove by id
        var removed = Shortcuts.removeItem(moved, moved[1].id)
        compare(removed.length, 2)
        compare(removed[0].label, "Top")
        compare(removed[1].label, "Downloads")

        // Update item
        var updated = Shortcuts.updateItem(removed, removed[0].id, { label: "Monitor", target: "btop" })
        compare(updated[0].label, "Monitor")
        compare(updated[0].target, "btop")

        // Empty target ignored, invalid kind coerced to app
        compare(Shortcuts.addItem(updated, "app", "Bad", "   ", "").length, 2)
        var coerced = Shortcuts.addItem(updated, "invalid", "X", "x.desktop", "")
        compare(coerced[2].kind, "app")
        compare(coerced[2].icon, "apps")

        // Cap at MAX_ITEMS
        var full = []
        for (var i = 0; i < Shortcuts.MAX_ITEMS + 5; i++)
            full = Shortcuts.addItem(full, "command", "Cmd " + i, "echo " + i, "")
        compare(full.length, Shortcuts.MAX_ITEMS)

        // Display target helper
        compare(Shortcuts.displayTarget({ kind: "app", target: "firefox.desktop" }), "firefox")
        compare(Shortcuts.displayTarget({ kind: "folder", target: "/home/alice/Projects" }), "~/Projects")
        compare(Shortcuts.displayTarget({ kind: "command", target: "kitty -e btop" }), "kitty -e btop")

        // Sample items exist and are valid
        var samples = Shortcuts.sampleItems()
        verify(samples.length >= 4)
        compare(Shortcuts.parseItems(samples).length, samples.length)
    }

    function test_registry_and_layout_overrides() {
        var entry = Registry.find("shortcuts", "desktop")
        verify(entry !== null)
        compare(entry.interactive, true)
        compare(entry.styles, ["grid", "dock", "list"])
        compare(Registry.find("shortcuts", "lockscreen"), null)
        compare(Registry.find("shortcuts", "aod"), null)
        compare(Registry.widthOf("shortcuts", "md"), 340)

        var widgets = Layouts.desktopAdd([], "shortcuts", 0.2, 0.3, "desktop")
        widgets = Layouts.desktopConfigure(widgets, "shortcuts", {
            style: "dock",
            bgOpacity: 0.65,
            columns: 4,
            showLabels: false,
            showTitle: false
        }, "desktop")
        var rawDoc = JSON.stringify({ monitors: { "DP-1": { widgets: widgets } } })
        var sanitized = Layouts.sanitize(rawDoc, "desktop")
        var placed = sanitized.monitors["DP-1"].widgets[0]
        verify(placed !== null)
        compare(placed.id, "shortcuts")
        compare(placed.style, "dock")
        fuzzyCompare(placed.bgOpacity, 0.65, 0.001)
        compare(placed.columns, 4)
        compare(placed.showLabels, false)
        compare(placed.showTitle, false)

        // Columns clamped 2..4 (out-of-range drops optional override)
        var clamped = Layouts.desktopConfigure(widgets, "shortcuts", { columns: 9 }, "desktop")
        var round = Layouts.sanitize(JSON.stringify({ monitors: { "DP-1": { widgets: clamped } } }), "desktop")
        var placed2 = round.monitors["DP-1"].widgets[0]
        verify(placed2.columns === 4 || placed2.columns === undefined || placed2.columns === -1)
        // Zero leaked override keys from other widgets
        compare(placed.analogBg, undefined)
        compare(placed.sliderStyle, undefined)
        compare(placed.toggleItems, undefined)
    }

    function test_clickable_folder_and_searchable_app_picker() {
        var apps = [
            { id: "firefox.desktop", name: "Firefox", icon: "firefox", iconPath: "image://icon/firefox", subtitle: "Web Browser" },
            { id: "kitty.desktop", name: "Kitty", icon: "kitty", iconPath: "image://icon/kitty", subtitle: "Terminal" },
            { id: "org.gnome.Files.desktop", name: "Files", icon: "system-file-manager", iconPath: "image://icon/files", subtitle: "File Manager" }
        ]
        compare(Shortcuts.filterApps(apps, "fi", 10).map(function (a) { return a.id }), ["firefox.desktop", "org.gnome.Files.desktop"])
        compare(Shortcuts.filterApps(apps, "fire", 10).map(function (a) { return a.id }), ["firefox.desktop"])
        compare(Shortcuts.filterApps(apps, "term", 10).map(function (a) { return a.id }), ["kitty.desktop"])
        compare(Shortcuts.filterApps(apps, "", 2).length, 2)

        var w = createTemporaryObject(shortcutsComponent, testCase, {
            shortcutsText: "",
            availableApps: apps,
            managing: true,
            interactive: true
        })
        verify(w !== null)
        wait(20)

        // App kind: clicking target input opens searchable picker and fills label, target, and real icon
        w.draftKind = "app"
        wait(20)
        var appClick = findChild(w, "desktopShortcutsAppClickArea")
        verify(appClick !== null && appClick.visible)
        mouseClick(appClick)
        wait(20)
        var picker = findChild(w, "desktopShortcutsAppPicker")
        verify(picker !== null && picker.visible)
        w.appSearchQuery = "kitty"
        wait(20)
        var kittyOption = findChild(w, "desktopShortcutAppOption-kitty.desktop")
        verify(kittyOption !== null)
        mouseClick(kittyOption)
        wait(20)
        compare(w.appPickerOpen, false)
        compare(w.draftLabel, "Kitty")
        compare(w.draftTarget, "kitty.desktop")
        compare(w.draftIcon, "kitty")

        var added = []
        w.itemAdded.connect(function (kind, label, target, icon) {
            added.push({ kind: kind, label: label, target: target, icon: icon })
        })
        var addBtn = findChild(w, "desktopShortcutsAddBtn")
        mouseClick(addBtn)
        compare(added.length, 1)
        compare(added[0].icon, "kitty")

        // Folder kind: clicking target input directly emits pickFolderRequested
        var picked = 0
        w.pickFolderRequested.connect(function () { picked++ })
        w.draftKind = "folder"
        wait(20)
        var folderClick = findChild(w, "desktopShortcutsFolderClickArea")
        verify(folderClick !== null && folderClick.visible)
        mouseClick(folderClick)
        compare(picked, 1)
    }

    function test_widget_styles_and_signals() {
        var items = Shortcuts.sampleItems()
        var w = createTemporaryObject(shortcutsComponent, testCase, {
            shortcutsText: Shortcuts.serializeItems(items),
            variant: "grid",
            columns: 3,
            showLabels: true,
            showTitle: true,
            bgOpacity: 0.85,
            interactive: true
        })
        verify(w !== null)
        wait(20)

        var gridView = findChild(w, "desktopShortcutsGrid")
        var dockView = findChild(w, "desktopShortcutsDock")
        var listView = findChild(w, "desktopShortcutsList")
        verify(gridView !== null && gridView.visible)
        verify(dockView !== null && !dockView.visible)
        verify(listView !== null && !listView.visible)
        verify(w.implicitWidth > 180)
        verify(w.implicitHeight > 80)

        // Switch to dock style
        w.variant = "dock"
        wait(20)
        verify(!gridView.visible)
        verify(dockView.visible)
        verify(!listView.visible)

        // Switch to list style
        w.variant = "list"
        wait(20)
        verify(!gridView.visible)
        verify(!dockView.visible)
        verify(listView.visible)

        // Verify launch signal
        var launched = []
        w.launchRequested.connect(function (kind, target, label) {
            launched.push({ kind: kind, target: target, label: label })
        })
        w.variant = "grid"
        wait(20)
        var firstTile = findChild(w, "desktopShortcutTile-" + items[0].id)
        verify(firstTile !== null)
        mouseClick(firstTile)
        compare(launched.length, 1)
        compare(launched[0].kind, items[0].kind)
        compare(launched[0].target, items[0].target)

        // Open inline manage view and verify add/move/remove signals
        var added = []
        var removed = []
        var moved = []
        w.itemAdded.connect(function (kind, label, target, icon) {
            added.push({ kind: kind, label: label, target: target, icon: icon })
        })
        w.itemRemoved.connect(function (id) { removed.push(id) })
        w.itemMoved.connect(function (from, to) { moved.push([from, to]) })

        var manageBtn = findChild(w, "desktopShortcutsManageBtn")
        verify(manageBtn !== null)
        mouseClick(manageBtn)
        wait(20)
        verify(w.managing === true)
        var managePane = findChild(w, "desktopShortcutsManagePane")
        verify(managePane !== null && managePane.visible)

        // Move second item up
        var moveUpBtn = findChild(w, "desktopShortcutMoveUp-1")
        verify(moveUpBtn !== null)
        mouseClick(moveUpBtn)
        compare(moved.length, 1)
        compare(moved[0], [1, 0])

        // Remove first item
        var removeBtn = findChild(w, "desktopShortcutRemove-" + items[0].id)
        verify(removeBtn !== null)
        mouseClick(removeBtn)
        compare(removed.length, 1)
        compare(removed[0], items[0].id)

        // Add a new shortcut via inline form
        w.draftKind = "command"
        w.draftLabel = "Editor"
        w.draftTarget = "kitty -e nvim"
        var addBtn = findChild(w, "desktopShortcutsAddBtn")
        verify(addBtn !== null)
        mouseClick(addBtn)
        compare(added.length, 1)
        compare(added[0].kind, "command")
        compare(added[0].label, "Editor")
        compare(added[0].target, "kitty -e nvim")
    }

    function test_empty_state_and_preview_sample() {
        var w = createTemporaryObject(shortcutsComponent, testCase, {
            shortcutsText: "",
            previewSample: false,
            interactive: true
        })
        verify(w !== null)
        wait(20)
        var emptyBox = findChild(w, "desktopShortcutsEmpty")
        verify(emptyBox !== null && emptyBox.visible)

        w.previewSample = true
        wait(20)
        verify(!emptyBox.visible)
        verify(w.usingSample === true)
        verify(w.items.length >= 4)
    }
}
