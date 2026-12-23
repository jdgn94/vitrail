import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "../kit"

// The in-place editor's full-screen layer. It keeps the editor (a plain Item,
// tested offscreen) in a Wayland overlay on the monitor it was opened on, and
// loads the type families only while it is up.
PanelWindow {
    id: root

    // PanelWindow already owns `screen`; redeclaring it would shadow it and
    // trap every monitor's overlay on the default output.
    // Whether the shell asked for the editor at all, on which monitor it
    // started, and whether the desktop is one set of widgets everywhere.
    property bool requested: false
    property bool initiating: false
    property bool desktopShared: true
    // Every detected monitor opens the animated Studio overlay so open
    // application windows are hidden on all outputs while editing.
    property bool active: root.requested
    // Only the monitor that started the edit takes the keyboard; the others
    // show the same editor while the pointer and their buttons keep working.
    property bool focused: false
    // Not called `monitor`: that is the per-screen scope's id in bar/shell.qml,
    // and a property with that name shadows it, so `screen: monitor.modelData`
    // resolved to this string and every editor landed on the default output.
    property string monitorName: ""
    property string layoutText: ""
    // The output this layer sits on: the "on this monitor" placement selectors
    // write its override.
    property string screenMonitor: ""
    property var strings: ({})
    property real screenWidth: 1920
    property real screenHeight: 1080
    property var fontFamilies: []
    // The dock's preferences, edited in the Dock tab of the editor.
    property var dock: ({ enabled: false, edge: "bottom", autohide: false,
                          attached: true, magnify: "planet",
                          magnifyRange: VitrailTokens.dock.magnify.range,
                          magnifyScale: VitrailTokens.dock.magnify.scale,
                          pinned: "[]", widgets: "[]", notify: true })
    property string language: "en"
    property var clock: ({})
    property var resourcesData: ({})
    property var resourcesHistory: null
    property string resourcesUnits: "auto"
    property string netusageUnits: "auto"
    property bool vpnOn: false
    property string networkKind: "wifi"
    property var privacySnapshot: ({})
    property var mediaPlayer: null
    property var mediaOptions: ({})
    property var timerEngine: null
    property bool recording: false
    property real recordStarted: 0
    property var downloadsSnapshot: ({})
    property var notificationRows: []
    property var calendarEvents: []
    property var calendarOptions: ({})
    property string notesText: ""
    property string dailyHabits: ""
    property string countdownEvents: ""
    property string worldClockCities: ""
    property var worldClockOffsets: ({})
    property var mainBattery: ({})
    property var peripheralsSnapshot: ({})
    property string peripheralsHide: ""
    property int peripheralsLow: 20
    property var healthSnapshot: ({})
    property var healthFailed: []
    property var updatesSnapshot: ({})
    property var disksSnapshot: ({})
    property string disksIgnore: ""
    property var marketSnapshot: ({})
    property string marketSymbols: ""
    property string marketCurrency: "eur"
    property var containersSnapshot: ({})
    property string containersPinned: ""
    property string shortcutsText: ""
    property var shortcutIcons: ({})
    property var availableApps: []
    property var visualiserValues: []
    property bool audioPlaying: false
    property color visualizerAccentTint: "transparent"
    property string userName: ""
    property string systemAvatarPath: ""
    property var systemModes: []
    property var activeMode: null
    property string activeModeId: ""
    property string activeModeReason: "none"
    property string manualModeId: ""
    // The bar and panel documents and the bar's own options, all edited by
    // their tabs.
    property string barLayout: ""
    property string panelLayout: ""
    // The bar's per-monitor placements and whether the desktop is shared.
    property string positions: ""
    property bool desktopSync: true
    property var monitors: []
    property var bar: ({ edge: "left", trayStyle: "inline", batteryChip: true,
                         bluetoothChip: true, keyboard: true, dragReorder: true,
                         style: "", screens: "primary", opacityFollow: true,
                         opacity: VitrailTokens.ranges.opacity.value,
                         size: VitrailTokens.ranges.bar.value })
    // The shell's own element components and visibility rule: the preview
    // wears the bar's live faces and leaves out what the bar leaves out.
    property var componentFor: function (id) { return null }
    property var entryVisible: function (entry) { return true }
    // The bar's preference model and the cache folder the Elements tab reads.
    property var prefs
    property string cacheDir: ""
    // The element whose block the Bar tab's Elements sub-tab has open.
    property string element: ""
    property string wallpaperPath: ""
    property var imageFolderCache: ({})
    property string lockscreenLayout: ""
    property string aodLayout: ""
    property string surface: "desktop"
    property bool busy: false
    property real barOpacity: VitrailTokens.opacity
    property var iconProvider: null

    signal layoutChanged(string surface, string text)
    signal prefChanged(string key, var value)
    signal finished()
    signal cancelled()
    signal surfacePicked(string key)
    signal wallpaperPicked(string path)
    signal lockscreenWallpaperPicked(string path)
    signal presetApplied(var values)
    signal calendarOpenAppRequested()
    signal calendarSyncRequested()
    signal photoPathScanRequested(string path)
    signal shortcutAdded(string kind, string label, string target, string icon)
    signal shortcutRemoved(string id)
    signal shortcutMoved(int fromIndex, int toIndex)

    // The tab the editor shows ("bar", "desktop", "dock", "panel"); the shell
    // and the smoke fixture drive the real editor through it.
    property alias tab: editor.tab

    // A pick in the tab bar goes up to the shell, which owns the value.
    signal tabPicked(string key)

    visible: root.active || editor.progress > 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vitrail-session"
    WlrLayershell.layer: photoFolderProc.running ? WlrLayer.Bottom : WlrLayer.Overlay
    // The editor is modal: Escape and its controls need the keyboard. While
    // the system folder portal dialog is open, drop layer and keyboardFocus so
    // the native dialog appears in front and focused.
    WlrLayershell.keyboardFocus: root.focused && !photoFolderProc.running
                                 ? WlrKeyboardFocus.Exclusive
                                 : (root.active && !photoFolderProc.running ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)
    mask: Region { item: root.active ? editor : null }

    function t(key) {
        var value = root.strings ? root.strings[key] : undefined
        return value === undefined ? key : value
    }

    onActiveChanged: {
        if (root.active)
            Qt.callLater(function () { if (root.active) editor.forceActiveFocus() })
    }
    onFocusedChanged: {
        if (root.focused)
            Qt.callLater(function () { if (root.active) editor.forceActiveFocus() })
    }

    DesktopEditMode {
        id: editor

        anchors.fill: parent
        active: root.active
        monitor: root.monitorName
        onTabSelected: function (key) { root.tabPicked(key) }
        layoutText: root.layoutText
        strings: root.strings
        screenWidth: root.screenWidth
        screenHeight: root.screenHeight
        fonts: root.fontFamilies
        dock: root.dock
        language: root.language
        clock: root.clock
        resourcesData: root.resourcesData
        resourcesHistory: root.resourcesHistory
        resourcesUnits: root.resourcesUnits
        netusageUnits: root.netusageUnits
        vpnOn: root.vpnOn
        networkKind: root.networkKind
        privacySnapshot: root.privacySnapshot
        mediaPlayer: root.mediaPlayer
        mediaOptions: root.mediaOptions
        timerEngine: root.timerEngine
        recording: root.recording
        recordStarted: root.recordStarted
        downloadsSnapshot: root.downloadsSnapshot
        notificationRows: root.notificationRows
        calendarEvents: root.calendarEvents
        calendarOptions: root.calendarOptions
        notesText: root.notesText
        dailyHabits: root.dailyHabits
        countdownEvents: root.countdownEvents
        worldClockCities: root.worldClockCities
        worldClockOffsets: root.worldClockOffsets
        mainBattery: root.mainBattery
        peripheralsSnapshot: root.peripheralsSnapshot
        peripheralsHide: root.peripheralsHide
        peripheralsLow: root.peripheralsLow
        healthSnapshot: root.healthSnapshot
        healthFailed: root.healthFailed
        updatesSnapshot: root.updatesSnapshot
        disksSnapshot: root.disksSnapshot
        disksIgnore: root.disksIgnore
        marketSnapshot: root.marketSnapshot
        marketSymbols: root.marketSymbols
        marketCurrency: root.marketCurrency
        containersSnapshot: root.containersSnapshot
        containersPinned: root.containersPinned
        shortcutsText: root.shortcutsText
        shortcutIcons: root.shortcutIcons
        availableApps: root.availableApps
        visualiserValues: root.visualiserValues
        audioPlaying: root.audioPlaying
        visualizerAccentTint: root.visualizerAccentTint
        userName: root.userName
        systemAvatarPath: root.systemAvatarPath
        systemModes: root.systemModes
        activeMode: root.activeMode
        activeModeId: root.activeModeId
        activeModeReason: root.activeModeReason
        manualModeId: root.manualModeId
        barLayout: root.barLayout
        panelLayout: root.panelLayout
        positions: root.positions
        desktopSync: root.desktopSync
        screenMonitor: root.screenMonitor
        monitors: root.monitors
        bar: root.bar
        componentFor: root.componentFor
        entryVisible: root.entryVisible
        prefs: root.prefs
        cacheDir: root.cacheDir
        element: root.element
        wallpaperPath: root.wallpaperPath
        imageFolderCache: root.imageFolderCache
        lockscreenLayout: root.lockscreenLayout
        aodLayout: root.aodLayout
        surface: root.surface
        busy: root.busy
        barOpacity: root.barOpacity
        iconProvider: root.iconProvider
        onSurfaceSelected: function (key) { root.surfacePicked(key) }
        onWallpaperPicked: function (path) { root.wallpaperPicked(path) }
        onLockscreenWallpaperPicked: function (path) { root.lockscreenWallpaperPicked(path) }
        onPresetApplied: function (values) { root.presetApplied(values) }
        onLayoutChanged: function (surface, text) { root.layoutChanged(surface, text) }
        onPrefChanged: function (key, value) { root.prefChanged(key, value) }
        onPickImageFolderRequested: function (widgetId, currentPath) {
            if (photoFolderProc.running)
                return
            photoFolderProc.targetKind = "image"
            photoFolderProc.targetWidgetId = widgetId
            photoFolderProc.command = [
                "python3",
                "-m",
                "vitrail.files",
                "pick-folder",
                root.t("image.inspector.pickFolderTitle"),
                String(currentPath || "")
            ]
            photoFolderProc.running = true
        }
        onShortcutAdded: function (kind, label, target, icon) { root.shortcutAdded(kind, label, target, icon) }
        onShortcutRemoved: function (id) { root.shortcutRemoved(id) }
        onShortcutMoved: function (fromIndex, toIndex) { root.shortcutMoved(fromIndex, toIndex) }
        onShortcutPickFolderRequested: function (currentPath) {
            if (photoFolderProc.running)
                return
            photoFolderProc.targetKind = "shortcut"
            photoFolderProc.targetWidgetId = "shortcuts"
            photoFolderProc.command = [
                "python3",
                "-m",
                "vitrail.files",
                "pick-folder",
                root.t("shortcuts.widget.pickFolderTitle"),
                String(currentPath || "")
            ]
            photoFolderProc.running = true
        }
        onPickUnlockAvatarRequested: function (currentPath) {
            if (photoFolderProc.running)
                return
            photoFolderProc.targetKind = "avatar"
            photoFolderProc.targetWidgetId = "unlock"
            photoFolderProc.command = [
                "python3",
                "-m",
                "vitrail.files",
                "pick-image",
                root.t("lock.field.pickAvatarTitle"),
                String(currentPath || "")
            ]
            photoFolderProc.running = true
        }
        onFinished: root.finished()
        onCancelled: root.cancelled()
    }

    Process {
        id: photoFolderProc

        property string targetWidgetId: ""
        property string targetKind: "image"

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: {
                var picked = ""
                try {
                    var parsed = JSON.parse(this.text)
                    if (parsed && typeof parsed.path === "string")
                        picked = parsed.path
                } catch (e) {}
                if (picked !== "" && photoFolderProc.targetKind === "shortcut") {
                    editor.applyPickedShortcutFolder(picked)
                } else if (picked !== "" && photoFolderProc.targetKind === "avatar") {
                    editor.applyPickedUnlockAvatar(picked)
                } else if (picked !== "" && photoFolderProc.targetWidgetId !== "") {
                    editor.applyPickedImageFolder(photoFolderProc.targetWidgetId, picked)
                    root.photoPathScanRequested(picked)
                }
            }
        }
        onExited: {
            photoFolderProc.targetWidgetId = ""
            photoFolderProc.targetKind = "image"
        }
    }

    // The installed families, read once per opening; a missing fontconfig
    // leaves the picker with "inherit" only.
    Process {
        id: fontRead

        running: root.active && root.fontFamilies.length === 0
        command: ["fc-list", "--format", "%{family}\n"]
        stdout: StdioCollector {
            onStreamFinished: root.fontFamilies = root.parseFamilies(this.text)
        }
    }

    function parseFamilies(text) {
        var seen = Object.create(null)
        var list = []
        var lines = String(text || "").split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line === "")
                continue
            // Strip raw fc-list `<path>: <families>:style=...` if ever fed unformatted output.
            line = line.replace(/:style=.*$/, "")
            line = line.replace(/^\/[^:]*:\s*/, "")
            line = line.replace(/^[^:]*\.(?:ttf|otf|ttc|woff2?):\s*/i, "")
            var names = line.match(/(\\.|[^,])+/g)
            if (!names)
                continue
            for (var j = 0; j < names.length; j++) {
                var family = names[j].replace(/\\([,-])/g, "$1").trim()
                if (family === "" || family.startsWith("/") || /\.(ttf|otf|ttc|woff2?)$/i.test(family))
                    continue
                if (seen[family] !== true) {
                    seen[family] = true
                    list.push(family)
                }
            }
        }
        list.sort(function (a, b) { return a.localeCompare(b) })
        return list
    }
}
