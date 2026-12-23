pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../kit/composed"
import "../kit/clock.js" as Clock
import "../kit/presets.js" as Presets
import "../layouts.js" as Layouts
import "../lock"
import "../lock/lock.js" as Lock
import "../barview.js" as BarView
import "../elements/registry.js" as ElementsRegistry
import "../widgets.js" as Registry
import "../notifications/notifications.js" as Notifications
import "../osd/osd.js" as Osd
import "../dock"
import "../dock/dock.js" as Dock
import "../media"
import "../notes"
import "../toggles"
import "../screensaver"
import "../widgets"
import "../calendar/calendar.js" as Calendar
import "../greeting/greeting.js" as Greeting
import "desktopEditor.js" as Editor
import "studioGuides.js" as StudioGuides

// Full-screen animated Studio Editor: opaque backdrop hiding all open windows,
// floating StudioTopBar, live interactive Bar/Dock edge strips, animated
// miniature canvas (Desktop / Lock screen / Always-On Display) with magnetic
// guides, collision avoidance and undo/redo, and right-side Style /
// Notifications / OSD drawers that shift the canvas smoothly left.
Item {
    id: root

    property bool active: false
    property string monitor: ""
    property string layoutText: ""
    property var strings: ({})
    property var fonts: []
    property real screenWidth: 1920
    property real screenHeight: 1080
    // The dock's preferences (dock.ini), edited by the Dock tab.
    property var dock: ({ enabled: false, edge: "bottom", autohide: false,
                          attached: true, magnify: "planet",
                          magnifyRange: VitrailTokens.dock.magnify.range,
                          magnifyScale: VitrailTokens.dock.magnify.scale,
                          pinned: "[]", widgets: "[]", notify: true })
    property string language: "en"
    property var clock: ({ format: "24h", amPm: true, dateFormat: "long",
                           dateFormatCustom: "", style: "full",
                           analogBg: "circle", analogHands: "classic",
                           bgOpacity: 1, analogMargin: 0.5,
                           showDate: true, showSeconds: true,
                           font: "", weight: "", italic: false })
    property var mediaOptions: ({})
    property var mediaPlayer: null
    property var resourcesData: ({})
    property var resourcesHistory: null
    property string resourcesUnits: "auto"
    property string netusageUnits: "auto"
    property bool vpnOn: false
    property string networkKind: "wifi"
    property var privacySnapshot: ({})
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
    property date now: new Date()

    Timer {
        interval: 1000
        repeat: true
        running: root.active && root.tab === "desktop"
        onTriggered: root.now = new Date()
    }

    // The bar and panel documents (bar.ini `barLayout` / `panelLayout`), and
    // the outputs a per-monitor bar override may name.
    property string barLayout: ""
    property string panelLayout: ""
    property var monitors: []
    // The bar's per-monitor placements (bar.ini `barMonitors`) and the output
    // this editor instance is on: the "on this monitor" selectors write it.
    property string positions: ""
    property string screenMonitor: ""
    // Whether every monitor shares one desktop document (bar.ini `desktopSync`).
    property bool desktopSync: true
    // The bar preferences Settings no longer edits (edge, style, opacity…).
    property var bar: ({ edge: "left", trayStyle: "inline", batteryChip: true,
                         bluetoothChip: true, keyboard: true, dragReorder: true,
                         style: "", screens: "primary", opacityFollow: true,
                         opacity: VitrailTokens.ranges.opacity.value,
                         size: VitrailTokens.ranges.bar.value })
    // The shell's element components and visibility rule, for the previews.
    property var componentFor: function (id) { return null }
    property var entryVisible: function (entry) { return true }
    // The bar's preference model (bar/desktop/editorprefs.js).
    property var prefs
    // ~/.cache/vitrail: the Disks block and wallpaper previews read here.
    property string cacheDir: ""
    // The element whose block the Bar tab's Elements sub-tab has open.
    property string element: ""

    // Studio properties: wallpaper, multi-surface documents, tools, guides, undo.
    property string wallpaperPath: ""
    property var imageFolderCache: ({})
    property string lockscreenLayout: ""
    property string aodLayout: ""
    property string surface: "desktop"
    property real barOpacity: VitrailTokens.opacity
    property var iconProvider: null
    property string studioTool: ""
    property bool busy: false
    property bool snapEnabled: true
    property string confirmMode: ""
    property var activeGuides: []
    property var undoHistory: []
    property int undoCursor: -1
    property var lastPresetBackup: null
    property string lastPresetName: ""
    property bool draggingWidget: false

    // Live documents while the editor is open so two quick edits never lose a change.
    property string desktopText: ""
    property string lockscreenText: ""
    property string aodText: ""
    property string barText: ""
    property string panelText: ""
    property string positionsText: ""
    property bool sync: root.desktopSync
    property string barDialogElement: ""
    property string studioDialogElement: ""
    property var pendingPrefs: ({})

    onLayoutTextChanged: root.desktopText = root.layoutText
    onLockscreenLayoutChanged: root.lockscreenText = root.lockscreenLayout
    onAodLayoutChanged: root.aodText = root.aodLayout
    onBarLayoutChanged: root.barText = root.barLayout
    onPanelLayoutChanged: root.panelText = root.panelLayout
    onPositionsChanged: root.positionsText = root.positions
    onDesktopSyncChanged: root.sync = root.desktopSync
    onElementChanged: {
        root.barDialogElement = root.element
        if (root.tab === "desktop" && root.element !== "") {
            root.studioTool = "bar"
            barDrawer.subTab = "elements"
            root.studioDialogElement = root.element
        }
    }
    onBarChanged: {
        var fieldMap = {
            barEdge: "edge",
            barStyle: "style",
            barSize: "size",
            barOpacityFollow: "opacityFollow",
            barOpacity: "opacity",
            barScreens: "screens",
            trayStyle: "trayStyle",
            trayExpandSide: "trayExpandSide",
            barBatteryChip: "batteryChip",
            barBluetoothChip: "bluetoothChip",
            barKeyboard: "keyboard",
            barDragReorder: "dragReorder"
        }
        var next = Object.assign({}, root.pendingPrefs)
        var changed = false
        for (var key in next) {
            var field = fieldMap[key]
            if (field && root.bar && String(next[key]) === String(root.bar[field])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pendingPrefs = next
    }
    onDockChanged: {
        var fieldMap = {
            dockEnabled: "enabled",
            dockEdge: "edge",
            dockAttached: "attached",
            dockAutohide: "autohide",
            dockNotify: "notify",
            dockMagnify: "magnify",
            dockMagnifyRange: "magnifyRange",
            dockMagnifyScale: "magnifyScale",
            dockWidgets: "widgets",
            dockPinned: "pinned"
        }
        var next = Object.assign({}, root.pendingPrefs)
        var changed = false
        for (var key in next) {
            var field = fieldMap[key]
            if (field && root.dock && String(next[key]) === String(root.dock[field])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pendingPrefs = next
    }
    onPrefsChanged: {
        var next = Object.assign({}, root.pendingPrefs)
        var changed = false
        for (var key in next) {
            if (root.prefs && String(next[key]) === String(root.prefs[key])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pendingPrefs = next
    }
    onMediaOptionsChanged: {
        var fieldMap = {
            mediaStyle: "style",
            mediaSliderStyle: "sliderStyle",
            mediaAdaptiveColors: "adaptiveColors",
            mediaIdleMode: "idleMode",
            mediaShowShuffleLoop: "showShuffleLoop",
            mediaShowTime: "showTime",
            mediaShowAppChip: "showAppChip",
            mediaShowArtist: "showArtist",
            mediaAnimateArt: "animateArt",
            mediaMarquee: "marquee",
            mediaBgOpacity: "bgOpacity"
        }
        var next = Object.assign({}, root.pendingPrefs)
        var changed = false
        for (var key in next) {
            var field = fieldMap[key]
            if (field && root.mediaOptions && String(next[key]) === String(root.mediaOptions[field])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pendingPrefs = next
    }

    // Which tab is up: "bar", "desktop", "dock", "panel".
    property string tab: "desktop"
    // Whether the floating "+ Add widget" picker is open.
    property bool addPickerOpen: false
    // The placed widget being edited ("" = none).
    property string selection: ""
    property double lastWidgetSelectMs: 0

    onActiveChanged: {
        if (!root.active) {
            root.addPickerOpen = false
            root.confirmMode = ""
            root.activeGuides = []
            root.draggingWidget = false
            root.studioTool = ""
            root.studioDialogElement = ""
            root.undoHistory = []
            root.undoCursor = -1
        } else {
            root.forceActiveFocus()
            Qt.callLater(function () { if (root.active) root.forceActiveFocus() })
            if (root.tab === "desktop" && root.element !== "") {
                root.studioTool = "bar"
                barDrawer.subTab = "elements"
                root.studioDialogElement = root.element
            }
        }
    }

    onConfirmModeChanged: {
        if (root.active && root.confirmMode === "" && root.studioDialogElement === "")
            root.forceActiveFocus()
    }

    onStudioDialogElementChanged: {
        if (root.active && root.studioDialogElement === "" && root.confirmMode === "")
            root.forceActiveFocus()
    }

    onSurfaceChanged: {
        var nextSurface = root.surface === "lockscreen" || root.surface === "aod" || root.surface === "screensaver"
                          ? root.surface : "desktop"
        root.selection = ""
        root.addPickerOpen = false
        root.activeGuides = []
        root.draggingWidget = false
        root.undoHistory = []
        root.undoCursor = -1
        if (nextSurface === "screensaver") {
            root.studioTool = "screensaver"
        } else if (root.studioTool === "screensaver") {
            root.studioTool = ""
        } else if (nextSurface !== "desktop"
                && (root.studioTool === "bar" || root.studioTool === "dock"
                    || root.studioTool === "notifications" || root.studioTool === "osd")) {
            root.studioTool = ""
        }
    }

    onTabChanged: {
        if (root.tab !== "desktop")
            root.addPickerOpen = false
        if (root.tab === "bar")
            root.studioTool = "bar"
        else if (root.tab === "dock")
            root.studioTool = "dock"
        else if (root.studioTool === "bar" || root.studioTool === "dock")
            root.studioTool = ""
    }

    signal layoutChanged(string surface, string text)
    signal prefChanged(string key, var value)
    signal finished()
    signal cancelled()
    signal tabSelected(string key)
    signal surfaceSelected(string key)
    signal wallpaperPicked(string path)
    signal lockscreenWallpaperPicked(string path)
    signal presetApplied(var values)
    signal pickImageFolderRequested(string widgetId, string currentPath)
    signal pickUnlockAvatarRequested(string currentPath)
    signal shortcutAdded(string kind, string label, string target, string icon)
    signal shortcutRemoved(string id)
    signal shortcutMoved(int fromIndex, int toIndex)
    signal shortcutPickFolderRequested(string currentPath)

    readonly property string activeSurface: root.surface === "lockscreen" || root.surface === "aod" || root.surface === "screensaver"
                                          ? root.surface : "desktop"
    readonly property string activeScreenMonitor: root.screenMonitor !== "" ? root.screenMonitor : root.monitor
    readonly property bool lockscreenSyncMonitors: root.boolPref("lockscreenSyncMonitors", true)
    readonly property bool lockscreenSyncWallpaper: root.boolPref("lockscreenSyncWallpaper", true)
    readonly property bool lockscreenPrivacy: root.boolPref("lockscreenPrivacy", false)
    readonly property real lockscreenBlur: root.numPref("lockscreenBlur", VitrailTokens.ranges.lockscreenBlur.value)
    readonly property real lockscreenDim: root.numPref("lockscreenDim", VitrailTokens.ranges.lockscreenDim.value)
    readonly property string lockscreenFieldStyle: String(root.prefValue("lockscreenFieldStyle", "outline"))
    readonly property string lockscreenFieldMask: String(root.prefValue("lockscreenFieldMask", "shapes"))
    readonly property string lockscreenCardStyle: String(root.prefValue("lockscreenCardStyle", "glass"))
    readonly property real lockscreenCardOpacity: root.numPref("lockscreenCardOpacity", 1.0)
    readonly property string lockscreenFieldPlaceholder: String(root.prefValue("lockscreenFieldPlaceholder", ""))
    readonly property bool lockscreenShowUser: root.boolPref("lockscreenShowUser", true)
    readonly property string lockscreenAvatarPath: String(root.prefValue("lockscreenAvatarPath", ""))
    readonly property string lockscreenAvatarShape: Lock.normalizeAvatarShape(root.prefValue("lockscreenAvatarShape", "circle"))
    readonly property string lockscreenAvatarSize: Lock.normalizeAvatarSize(root.prefValue("lockscreenAvatarSize", "md"))
    readonly property string lockscreenAvatarLayout: Lock.normalizeAvatarLayout(root.prefValue("lockscreenAvatarLayout", "top"))
    readonly property bool aodSyncMonitors: root.boolPref("aodSyncMonitors", true)
    readonly property bool aodPrivacy: root.boolPref("aodPrivacy", true)
    readonly property real aodBrightness: root.numPref("aodBrightness", VitrailTokens.ranges.aodBrightness.value)
    readonly property bool screensaverEnabled: root.boolPref("screensaverEnabled", false)
    readonly property string screensaverStyle: String(root.prefValue("screensaverStyle", "asciiMorph"))
    readonly property string screensaverScope: String(root.prefValue("screensaverScope", "static"))
    readonly property string screensaverPalette: String(root.prefValue("screensaverPalette", "theme"))
    readonly property real screensaverSpeed: root.numPref("screensaverSpeed", VitrailTokens.ranges.screensaverSpeed.value)
    readonly property bool screensaverShowClock: root.boolPref("screensaverShowClock", true)
    readonly property bool screensaverLockOnWake: root.boolPref("screensaverLockOnWake", false)

    readonly property bool activeSurfaceSync: root.activeSurface === "lockscreen"
                                            ? root.lockscreenSyncMonitors
                                            : (root.activeSurface === "aod"
                                               ? root.aodSyncMonitors
                                               : (root.activeSurface === "screensaver"
                                                  ? root.screensaverScope === "all"
                                                  : root.sync))
    readonly property string activeSurfaceText: root.activeSurface === "lockscreen"
                                              ? root.lockscreenText
                                              : (root.activeSurface === "aod" ? root.aodText : root.desktopText)

    readonly property var desktopDocument: Layouts.effective(root.layoutText, root.monitor, null, "desktop", root.sync)
    readonly property var document: root.activeSurface === "screensaver"
                                      ? ({ widgets: [] })
                                      : (root.activeSurface === "desktop"
                                         ? (root.desktopText !== root.layoutText
                                            ? Layouts.effective(root.desktopText, root.monitor, null, "desktop", root.sync)
                                            : root.desktopDocument)
                                         : Layouts.effective(root.activeSurfaceText, root.monitor, null,
                                                             root.activeSurface, root.activeSurfaceSync))
    readonly property var placed: root.activeSurface === "screensaver"
                                  ? []
                                  : (root.activeSurface === "lockscreen"
                                     ? Lock.ensureUnlockWidget(root.document.widgets)
                                     : root.document.widgets)
    readonly property var selectedEntry: root.entry(root.selection)
    readonly property var availableDesktopWidgets: Registry.on(root.activeSurface)

    readonly property var posDoc: BarView.document(root.positionsText)
    readonly property var posEntry: root.activeScreenMonitor !== ""
                                    ? BarView.override(root.posDoc, root.activeScreenMonitor) : null
    readonly property string effectiveBarEdge: (root.posEntry && typeof root.posEntry.edge === "string"
                                                && root.posEntry.edge !== "")
                                               ? root.posEntry.edge
                                               : String(root.pendingPrefs["barEdge"] !== undefined
                                                        ? root.pendingPrefs["barEdge"]
                                                        : ((root.bar && root.bar.edge) || "left"))
    readonly property string effectiveBarStyle: (root.posEntry && typeof root.posEntry.style === "string"
                                                 && root.posEntry.style !== "")
                                                ? root.posEntry.style
                                                : String(root.pendingPrefs["barStyle"] !== undefined
                                                         ? root.pendingPrefs["barStyle"]
                                                         : ((root.bar && root.bar.style) || ""))
    readonly property real effectiveBarThickness: {
        var raw = root.pendingPrefs["barSize"] !== undefined
                ? Number(root.pendingPrefs["barSize"])
                : Number((root.bar && root.bar.size) || VitrailTokens.bar)
        return isFinite(raw) && raw > 0 ? raw : VitrailTokens.bar
    }
    readonly property real effectiveBarOpacity: {
        var follow = root.pendingPrefs["barOpacityFollow"] !== undefined
                   ? (root.pendingPrefs["barOpacityFollow"] === true
                      || String(root.pendingPrefs["barOpacityFollow"]).toLowerCase() === "true")
                   : (!root.bar || root.bar.opacityFollow !== false)
        if (!follow) {
            var own = root.pendingPrefs["barOpacity"] !== undefined
                    ? Number(root.pendingPrefs["barOpacity"])
                    : (root.bar && root.bar.opacity !== undefined ? Number(root.bar.opacity) : root.barOpacity)
            if (isFinite(own))
                return own
        }
        return root.barOpacity
    }
    readonly property var effectiveBarObj: ({
        edge: root.pendingPrefs["barEdge"] !== undefined ? root.pendingPrefs["barEdge"] : (root.bar && root.bar.edge) || "left",
        style: root.pendingPrefs["barStyle"] !== undefined ? root.pendingPrefs["barStyle"] : (root.bar && root.bar.style) || "",
        size: root.effectiveBarThickness,
        opacityFollow: root.pendingPrefs["barOpacityFollow"] !== undefined ? root.pendingPrefs["barOpacityFollow"] : (!root.bar || root.bar.opacityFollow !== false),
        opacity: root.pendingPrefs["barOpacity"] !== undefined ? root.pendingPrefs["barOpacity"] : (root.bar && root.bar.opacity !== undefined ? root.bar.opacity : root.barOpacity),
        screens: root.pendingPrefs["barScreens"] !== undefined ? root.pendingPrefs["barScreens"] : (root.bar && root.bar.screens) || "primary",
        trayStyle: root.pendingPrefs["trayStyle"] !== undefined ? root.pendingPrefs["trayStyle"] : (root.bar && root.bar.trayStyle) || "inline",
        trayExpandSide: root.pendingPrefs["trayExpandSide"] !== undefined ? root.pendingPrefs["trayExpandSide"] : (root.bar && root.bar.trayExpandSide) || "start",
        batteryChip: root.pendingPrefs["barBatteryChip"] !== undefined ? root.pendingPrefs["barBatteryChip"] : (!root.bar || root.bar.batteryChip !== false),
        bluetoothChip: root.pendingPrefs["barBluetoothChip"] !== undefined ? root.pendingPrefs["barBluetoothChip"] : (!root.bar || root.bar.bluetoothChip !== false),
        keyboard: root.pendingPrefs["barKeyboard"] !== undefined ? root.pendingPrefs["barKeyboard"] : (!root.bar || root.bar.keyboard !== false),
        dragReorder: root.pendingPrefs["barDragReorder"] !== undefined ? root.pendingPrefs["barDragReorder"] : (!root.bar || root.bar.dragReorder !== false)
    })
    readonly property bool effectiveDockEnabled: root.pendingPrefs["dockEnabled"] !== undefined
                                                 ? (root.pendingPrefs["dockEnabled"] === true
                                                    || String(root.pendingPrefs["dockEnabled"]).toLowerCase() === "true")
                                                 : !!(root.dock && root.dock.enabled === true)
    readonly property string effectiveDockEdge: String(root.pendingPrefs["dockEdge"] !== undefined
                                                       ? root.pendingPrefs["dockEdge"]
                                                       : ((root.dock && root.dock.edge) || "bottom"))
    readonly property bool effectiveDockAttached: root.pendingPrefs["dockAttached"] !== undefined
                                                  ? (root.pendingPrefs["dockAttached"] !== false
                                                     && String(root.pendingPrefs["dockAttached"]).toLowerCase() !== "false")
                                                  : (!root.dock || root.dock.attached !== false)
    readonly property var effectiveDockObj: ({
        enabled: root.effectiveDockEnabled,
        edge: root.effectiveDockEdge,
        attached: root.effectiveDockAttached,
        autohide: root.pendingPrefs["dockAutohide"] !== undefined ? root.pendingPrefs["dockAutohide"] : !!(root.dock && root.dock.autohide === true),
        notify: root.pendingPrefs["dockNotify"] !== undefined ? root.pendingPrefs["dockNotify"] : (!root.dock || root.dock.notify !== false),
        magnify: root.pendingPrefs["dockMagnify"] !== undefined ? root.pendingPrefs["dockMagnify"] : ((root.dock && root.dock.magnify) || "planet"),
        magnifyRange: root.pendingPrefs["dockMagnifyRange"] !== undefined ? root.pendingPrefs["dockMagnifyRange"] : (root.dock && root.dock.magnifyRange !== undefined ? root.dock.magnifyRange : VitrailTokens.dock.magnify.range),
        magnifyScale: root.pendingPrefs["dockMagnifyScale"] !== undefined ? root.pendingPrefs["dockMagnifyScale"] : (root.dock && root.dock.magnifyScale !== undefined ? root.dock.magnifyScale : VitrailTokens.dock.magnify.scale),
        widgets: root.pendingPrefs["dockWidgets"] !== undefined ? root.pendingPrefs["dockWidgets"] : ((root.dock && root.dock.widgets) || "[]"),
        pinned: root.pendingPrefs["dockPinned"] !== undefined ? root.pendingPrefs["dockPinned"] : ((root.dock && root.dock.pinned) || "[]")
    })
    readonly property var effectiveMediaOptions: ({
        style: root.pendingPrefs["mediaStyle"] !== undefined
               ? String(root.pendingPrefs["mediaStyle"])
               : ((root.mediaOptions && root.mediaOptions.style) ? String(root.mediaOptions.style) : "disc"),
        sliderStyle: root.pendingPrefs["mediaSliderStyle"] !== undefined
                     ? String(root.pendingPrefs["mediaSliderStyle"])
                     : ((root.mediaOptions && root.mediaOptions.sliderStyle) ? String(root.mediaOptions.sliderStyle) : "wave"),
        adaptiveColors: root.pendingPrefs["mediaAdaptiveColors"] !== undefined
                        ? (root.pendingPrefs["mediaAdaptiveColors"] === true
                           || String(root.pendingPrefs["mediaAdaptiveColors"]).toLowerCase() === "true")
                        : !!(root.mediaOptions && root.mediaOptions.adaptiveColors === true),
        idleMode: root.pendingPrefs["mediaIdleMode"] !== undefined
                  ? String(root.pendingPrefs["mediaIdleMode"])
                  : ((root.mediaOptions && root.mediaOptions.idleMode) ? String(root.mediaOptions.idleMode) : "show"),
        showShuffleLoop: root.pendingPrefs["mediaShowShuffleLoop"] !== undefined
                         ? (root.pendingPrefs["mediaShowShuffleLoop"] !== false
                            && String(root.pendingPrefs["mediaShowShuffleLoop"]).toLowerCase() !== "false")
                         : (!root.mediaOptions || root.mediaOptions.showShuffleLoop !== false),
        showTime: root.pendingPrefs["mediaShowTime"] !== undefined
                  ? (root.pendingPrefs["mediaShowTime"] !== false
                     && String(root.pendingPrefs["mediaShowTime"]).toLowerCase() !== "false")
                  : (!root.mediaOptions || root.mediaOptions.showTime !== false),
        showAppChip: root.pendingPrefs["mediaShowAppChip"] !== undefined
                     ? (root.pendingPrefs["mediaShowAppChip"] !== false
                        && String(root.pendingPrefs["mediaShowAppChip"]).toLowerCase() !== "false")
                     : (!root.mediaOptions || root.mediaOptions.showAppChip !== false),
        showArtist: root.pendingPrefs["mediaShowArtist"] !== undefined
                    ? (root.pendingPrefs["mediaShowArtist"] !== false
                       && String(root.pendingPrefs["mediaShowArtist"]).toLowerCase() !== "false")
                    : (!root.mediaOptions || root.mediaOptions.showArtist !== false),
        animateArt: root.pendingPrefs["mediaAnimateArt"] !== undefined
                    ? (root.pendingPrefs["mediaAnimateArt"] !== false
                       && String(root.pendingPrefs["mediaAnimateArt"]).toLowerCase() !== "false")
                    : (!root.mediaOptions || root.mediaOptions.animateArt !== false),
        marquee: root.pendingPrefs["mediaMarquee"] !== undefined
                 ? (root.pendingPrefs["mediaMarquee"] !== false
                    && String(root.pendingPrefs["mediaMarquee"]).toLowerCase() !== "false")
                 : (!root.mediaOptions || root.mediaOptions.marquee !== false),
        bgOpacity: root.pendingPrefs["mediaBgOpacity"] !== undefined
                   && isFinite(Number(root.pendingPrefs["mediaBgOpacity"]))
                   && Number(root.pendingPrefs["mediaBgOpacity"]) >= 0
                   ? Number(root.pendingPrefs["mediaBgOpacity"])
                   : (root.mediaOptions && root.mediaOptions.bgOpacity !== undefined
                      && isFinite(Number(root.mediaOptions.bgOpacity))
                      && Number(root.mediaOptions.bgOpacity) >= 0
                      ? Number(root.mediaOptions.bgOpacity) : 1)
    })
    readonly property var barPreviewDoc: Layouts.effective(root.barText, "", null, "bar")
    readonly property string activeNotifPos: String(root.prefValue("notificationPosition", "top-right"))
    readonly property string effectiveNotifSide: (root.posEntry && typeof root.posEntry.notificationSide === "string"
                                                  && root.posEntry.notificationSide !== "")
                                                 ? root.posEntry.notificationSide
                                                 : Notifications.sideFor(root.activeNotifPos, root.effectiveBarEdge)
    readonly property string effectiveOsdEdge: (root.posEntry && typeof root.posEntry.osdEdge === "string"
                                                && root.posEntry.osdEdge !== "")
                                               ? root.posEntry.osdEdge
                                               : Osd.edgeFor(root.activeNotifPos, root.effectiveBarEdge)
    readonly property string effectiveOsdSize: String(root.prefValue("osdSize", VitrailTokens.osd.size))

    readonly property bool usingLightQueue: String(root.prefValue("wallpaperSplit", "")).toLowerCase() === "true"
                                            && !VitrailTokens.dark
                                            && (String(root.prefValue("wallpaperLightSelection", "")) !== ""
                                                || String(root.prefValue("wallpaperLight", "")) !== "")
    readonly property string activeDesktopWallpaper: {
        if (root.wallpaperPath !== "")
            return root.wallpaperPath
        if (root.usingLightQueue)
            return String(root.prefValue("wallpaperLight", ""))
        return String(root.prefValue("wallpaper", ""))
    }
    readonly property string activeLockWallpaper: String(root.prefValue("lockscreenWallpaper", ""))
    readonly property string canvasWallpaperPath: root.activeSurface === "aod"
                                                ? ""
                                                : (root.activeSurface === "lockscreen" && !root.lockscreenSyncWallpaper
                                                   && root.activeLockWallpaper !== ""
                                                   ? root.activeLockWallpaper
                                                   : root.activeDesktopWallpaper)

    readonly property var drawerPrefs: {
        var out = ({})
        if (root.prefs) {
            var keys = Object.keys(root.prefs)
            for (var i = 0; i < keys.length; i++)
                out[keys[i]] = root.prefs[keys[i]]
        }
        var pkeys = Object.keys(root.pendingPrefs)
        for (var j = 0; j < pkeys.length; j++)
            out[pkeys[j]] = root.pendingPrefs[pkeys[j]]
        return out
    }

    readonly property bool showEdgeStrips: root.tab === "desktop" && root.activeSurface === "desktop" && root.progress > 0.05
    readonly property bool showBarStrip: root.showEdgeStrips
    readonly property bool showDockStrip: root.showEdgeStrips && root.effectiveDockEnabled
    readonly property bool widgetsDrawerOpen: root.tab === "desktop"
                                              && (root.studioTool === "widgets" || root.addPickerOpen)
    readonly property bool barDrawerOpen: root.tab === "desktop" && root.studioTool === "bar"
    readonly property bool dockDrawerOpen: root.tab === "desktop" && root.studioTool === "dock"
    readonly property bool styleDrawerOpen: root.tab === "desktop" && root.studioTool === "style"
    readonly property bool notifOsdDrawerOpen: root.tab === "desktop"
                                               && (root.studioTool === "notifications" || root.studioTool === "osd")
    readonly property bool screensaverDrawerOpen: root.tab === "desktop" && root.studioTool === "screensaver"
    readonly property bool anyRightDrawerOpen: root.widgetsDrawerOpen || root.barDrawerOpen || root.dockDrawerOpen
                                               || root.notifOsdDrawerOpen || root.styleDrawerOpen
                                               || root.screensaverDrawerOpen
    readonly property bool rightDrawerOpen: root.anyRightDrawerOpen
    readonly property real drawerWidth: Math.min(344, Math.max(240, root.width * 0.4))
    readonly property real topBarAreaBottom: root.topReservedHeight + VitrailTokens.gap("md")
                                             + Math.max(topBar.height, topBar.implicitHeight * topBar.fitScale)
    readonly property real drawerMinTop: root.topBarAreaBottom + VitrailTokens.gap("sm")
    readonly property real drawerMaxBottom: root.height - root.bottomReservedHeight - VitrailTokens.gap("md")
    readonly property real drawerAvailH: Math.max(320, root.drawerMaxBottom - root.drawerMinTop)
    readonly property real desktopTopInRoot: workspaceArea.y + desktopFrame.y
    readonly property real desktopLeftInRoot: workspaceArea.x + desktopFrame.x
    readonly property real desktopRightInRoot: root.desktopLeftInRoot + desktopFrame.width
    readonly property real desktopCenterY: root.desktopTopInRoot + desktopFrame.height / 2
    readonly property real drawerGap: VitrailTokens.gap("md")
    readonly property real drawerMaxOpenX: Math.max(
        0, root.width - root.rightReservedWidth - VitrailTokens.gap("md") - root.drawerWidth)
    readonly property real drawerOpenX: Math.min(
        root.drawerMaxOpenX, Math.round(root.desktopRightInRoot + root.drawerGap))
    readonly property real drawerClosedX: Math.max(
        Math.round(root.desktopLeftInRoot),
        Math.round(root.desktopRightInRoot - root.drawerWidth - VitrailTokens.gap("sm")))
    readonly property real drawerTargetH: Math.min(root.drawerAvailH,
                                                   Math.max(desktopFrame.height, Math.min(root.drawerAvailH, 460)))
    readonly property real drawerTargetY: Math.max(root.drawerMinTop,
                                                   Math.min(root.drawerMaxBottom - root.drawerTargetH,
                                                            Math.round(root.desktopCenterY - root.drawerTargetH / 2)))

    readonly property real leftReservedWidth: Math.max(
        root.showBarStrip && root.effectiveBarEdge === "left" ? liveBarStrip.x + liveBarStrip.width : 0,
        root.showDockStrip && root.effectiveDockEdge === "left" ? liveDockStrip.x + liveDockStrip.width : 0)
    readonly property real rightReservedWidth: Math.max(
        root.showBarStrip && root.effectiveBarEdge === "right" ? root.width - liveBarStrip.x : 0,
        root.showDockStrip && root.effectiveDockEdge === "right" ? root.width - liveDockStrip.x : 0)
    readonly property real topReservedHeight: Math.max(
        root.showBarStrip && root.effectiveBarEdge === "top" ? liveBarStrip.y + liveBarStrip.height : 0,
        root.showDockStrip && root.effectiveDockEdge === "top" ? liveDockStrip.y + liveDockStrip.height : 0)
    readonly property real bottomReservedHeight: Math.max(
        root.showBarStrip && root.effectiveBarEdge === "bottom" ? root.height - liveBarStrip.y : 0,
        root.showDockStrip && root.effectiveDockEdge === "bottom" ? root.height - liveDockStrip.y : 0)

    readonly property real selectedScale: root.selectedEntry && root.selectedEntry.scale !== undefined
                                          ? root.selectedEntry.scale : 1
    readonly property string selectedClockStyle: root.selection === "clock" && root.selectedEntry !== null
                                                 ? (root.selectedEntry.style !== ""
                                                    ? root.selectedEntry.style
                                                    : ((root.clock && root.clock.style) || "full"))
                                                 : "full"
    readonly property string selectedClockMode: Clock.modeOf(root.selectedClockStyle)
    readonly property bool clockSelectedAnalog: root.selection === "clock"
                                                && root.selectedEntry !== null
                                                && Clock.isAnalog(root.selectedClockStyle)
    readonly property string selectedClockBg: root.selectedEntry && root.selectedEntry.analogBg
                                              ? root.selectedEntry.analogBg
                                              : ((root.clock && root.clock.analogBg) || "circle")
    readonly property string selectedClockHands: root.selectedEntry && root.selectedEntry.analogHands
                                                 ? root.selectedEntry.analogHands
                                                 : ((root.clock && root.clock.analogHands) || "classic")
    readonly property real selectedClockBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && root.selectedEntry.bgOpacity >= 0
                                                   ? root.selectedEntry.bgOpacity
                                                   : (root.clock && root.clock.bgOpacity !== undefined
                                                      ? root.clock.bgOpacity : 1)
    readonly property real selectedClockMargin: root.selectedEntry
                                                && root.selectedEntry.edgeMargin !== undefined
                                                && root.selectedEntry.edgeMargin >= 0
                                                ? root.selectedEntry.edgeMargin
                                                : (root.clock && root.clock.analogMargin !== undefined
                                                   ? root.clock.analogMargin : 0.5)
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
    readonly property bool clockSelectedHasSurface: root.selection === "clock"
                                                     && root.selectedEntry !== null
                                                     && Clock.hasSurface(root.selectedClockStyle, root.selectedClockBg)
    readonly property bool clockSelectedSupportsSeconds: root.selection === "clock"
                                                         && root.selectedEntry !== null
                                                         && Clock.supportsSeconds(root.selectedClockStyle)

    readonly property bool canUndo: root.undoCursor > 0
    readonly property bool canRedo: root.undoCursor >= 0 && root.undoCursor < root.undoHistory.length - 1

    // 0 closed, 1 open: the container's opacity and the canvas's smooth scale.
    property real progress: root.active ? 1 : 0

    Behavior on progress {
        NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutCubic }
    }

    visible: root.active || root.progress > 0.001
    opacity: root.progress
    focus: root.active
    activeFocusOnTab: true

    Keys.onPressed: function (event) {
        if (root.busy) {
            event.accepted = true
            return
        }
        if (event.key === Qt.Key_Escape) {
            if (root.confirmMode !== "") {
                root.confirmMode = ""
                root.forceActiveFocus()
            } else if (root.studioDialogElement !== "") {
                root.studioDialogElement = ""
                root.forceActiveFocus()
            } else {
                root.requestCancel()
            }
            event.accepted = true
            return
        }
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Z) {
            if (event.modifiers & Qt.ShiftModifier)
                root.redo()
            else
                root.undo()
            event.accepted = true
            return
        }
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Y) {
            root.redo()
            event.accepted = true
        }
    }

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function prefValue(key, fallback) {
        if (root.pendingPrefs[key] !== undefined)
            return root.pendingPrefs[key]
        var value = root.prefs ? root.prefs[key] : undefined
        return value === undefined || value === "" ? fallback : value
    }

    function boolPref(key, fallback) {
        var value = root.prefValue(key, undefined)
        if (value === undefined)
            return fallback
        if (typeof value === "boolean")
            return value
        return String(value).toLowerCase() === "true"
    }

    function numPref(key, fallback) {
        var value = Number(root.prefValue(key, fallback))
        return isFinite(value) ? value : fallback
    }

    function choosePref(key, value) {
        var next = Object.assign({}, root.pendingPrefs)
        next[key] = value
        root.pendingPrefs = next
        root.prefChanged(key, value)
    }

    function previewForWallpaper(path) {
        var raw = String(path || "")
        if (raw === "")
            return ""
        if (/^(file:|qrc:)/.test(raw))
            return raw
        if (/\.(mp4|webm|mkv|mov|m4v|avi|gif)$/i.test(raw)) {
            var stem = raw.split("/").pop().replace(/\.[^.]+$/, "")
            return root.cacheDir !== "" && stem !== ""
                   ? "file://" + root.cacheDir + "/previews/videos/" + stem + ".jpg"
                   : ""
        }
        return "file://" + raw
    }

    function meta(id) {
        return Layouts.find(id, root.activeSurface)
    }

    function labelOf(id) {
        var widget = root.meta(id)
        var base = root.t(widget ? widget.labelKey : id)
        if (Registry.isImage(id)) {
            var m = /-(\d+)$/.exec(id)
            if (m)
                return base + " " + m[1]
        }
        return base
    }

    function entry(id) {
        for (var i = 0; i < root.placed.length; i++) {
            if (root.placed[i].id === id)
                return root.placed[i]
        }
        return null
    }

    function pushSnapshot(beforeWidgets, afterWidgets) {
        var res = root.undoHistory.length === 0
                  ? StudioGuides.pushHistory(root.undoHistory, root.undoCursor, beforeWidgets)
                  : { history: root.undoHistory, cursor: root.undoCursor }
        res = StudioGuides.pushHistory(res.history, res.cursor, afterWidgets)
        root.undoHistory = res.history
        root.undoCursor = res.cursor
    }

    function commit(widgets, skipHistory) {
        if (root.busy)
            return
        var target = root.activeSurface
        var sourceText = root.activeSurfaceText
        var syncMode = root.activeSurfaceSync
        var before = root.placed
        var text = Layouts.write(sourceText, root.monitor, { widgets: widgets }, target, syncMode)
        if (text === null)
            return
        if (!skipHistory)
            root.pushSnapshot(before, widgets)
        if (target === "lockscreen")
            root.lockscreenText = text
        else if (target === "aod")
            root.aodText = text
        else
            root.desktopText = text
        root.layoutChanged(target, text)
    }

    function undo() {
        if (root.busy || !root.canUndo)
            return
        var res = StudioGuides.undo(root.undoHistory, root.undoCursor)
        if (res.snapshot === null)
            return
        root.undoCursor = res.cursor
        root.commit(res.snapshot, true)
        if (root.selection !== "" && root.entry(root.selection) === null)
            root.selection = ""
    }

    function redo() {
        if (root.busy || !root.canRedo)
            return
        var res = StudioGuides.redo(root.undoHistory, root.undoCursor)
        if (res.snapshot === null)
            return
        root.undoCursor = res.cursor
        root.commit(res.snapshot, true)
        if (root.selection !== "" && root.entry(root.selection) === null)
            root.selection = ""
    }

    // --- the shared desktop --------------------------------------------------

    function setSync(value) {
        if (value === root.sync)
            return
        root.sync = value
        root.prefChanged("desktopSync", value)
    }

    function setPositions(text) {
        root.positionsText = text
        root.prefChanged("barMonitors", text)
    }

    function selectSurface(key) {
        if (root.busy)
            return
        root.surfaceSelected(key)
        if (root.tab !== "desktop")
            root.tabSelected("desktop")
    }

    function selectStudioTool(toolKey) {
        if (root.busy)
            return
        root.addPickerOpen = false
        if (root.tab !== "desktop")
            root.tabSelected("desktop")
        root.studioTool = root.studioTool === toolKey ? "" : toolKey
    }

    function toggleTool(toolKey) {
        root.selectStudioTool(toolKey)
    }

    function copyDesktopToLockscreen() {
        if (root.busy || root.activeSurface !== "lockscreen")
            return
        var copied = Layouts.copyDesktopToLockscreen(root.desktopText, root.monitor, root.sync)
        var before = root.placed
        var text = Layouts.write(root.lockscreenText, root.monitor, { widgets: copied },
                                 "lockscreen", root.lockscreenSyncMonitors)
        if (text !== null) {
            root.pushSnapshot(before, copied)
            root.lockscreenText = text
            root.layoutChanged("lockscreen", text)
        }
    }

    function clearAllWidgets() {
        if (root.busy || root.placed.length === 0)
            return
        if (root.activeSurface === "lockscreen") {
            var kept = Lock.ensureUnlockWidget([])
            root.selection = "unlock"
            root.commit(kept)
            return
        }
        root.selection = ""
        root.commit([])
    }

    function hideBarStripItem(id) {
        if (root.busy)
            return
        var doc = root.barPreviewDoc
        var hidden = (doc.hidden || []).slice()
        if (id.charAt(0) === "@") {
            var chip = id.slice(1)
            var members = (doc.chips && doc.chips[chip] && doc.chips[chip].members) || []
            for (var i = 0; i < members.length; i++) {
                if (hidden.indexOf(members[i]) < 0)
                    hidden = Layouts.toggle(hidden, members[i])
            }
        } else {
            hidden = Layouts.toggle(hidden, id)
        }
        var text = Layouts.write(root.barText, "", { hidden: hidden }, "bar")
        if (text !== null) {
            root.barText = text
            root.layoutChanged("bar", text)
        }
    }

    function configureBarStripItem(id) {
        if (root.busy)
            return
        var targetId = id
        if (id.charAt(0) === "@") {
            var chip = id.slice(1)
            var members = (root.barPreviewDoc.chips && root.barPreviewDoc.chips[chip]
                           && root.barPreviewDoc.chips[chip].members) || []
            targetId = members.length > 0 ? members[0] : ""
        } else if (Layouts.isDivider(id)) {
            targetId = ""
        }
        root.addPickerOpen = false
        root.studioTool = "bar"
        barDrawer.subTab = "elements"
        if (targetId !== "" && ElementsRegistry.has(targetId))
            root.studioDialogElement = targetId
    }

    function removeDockStripItem(id) {
        for (var i = 0; i < root.dockPinnedList.length; i++) {
            if (root.dockPinnedList[i].id === id) {
                root.choosePref("dockPinned",
                                Dock.serializePinned(Dock.togglePin(root.dockPinnedList, root.dockPinnedList[i])))
                return
            }
        }
    }

    Component.onCompleted: {
        root.desktopText = root.layoutText
        root.lockscreenText = root.lockscreenLayout
        root.aodText = root.aodLayout
        root.barText = root.barLayout
        root.panelText = root.panelLayout
        root.positionsText = root.positions
        root.sync = root.desktopSync
        root.barDialogElement = root.element
        if (root.activeSurface === "screensaver")
            root.studioTool = "screensaver"
    }

    // --- adding & configuring widgets ----------------------------------------

    function variantLabel(style) {
        return root.t("panel.editor.style." + style)
    }

    function addWidget(id) {
        if (root.busy)
            return
        if (!Registry.isImage(id) && root.entry(id) !== null) {
            root.selection = id
            root.addPickerOpen = false
            return
        }
        var prevLen = root.placed.length
        var widgets = Layouts.desktopAdd(root.placed, id, 0.5,
                                         0.35 + Math.min(0.4, root.placed.length * 0.07),
                                         root.activeSurface)
        var addedId = widgets.length > prevLen ? widgets[widgets.length - 1].id : id
        if (widgets.length === prevLen && Registry.isImage(id)) {
            root.addPickerOpen = false
            return
        }
        root.selection = addedId
        root.addPickerOpen = false
        root.commit(widgets)
    }

    function chooseVariant(id, style) {
        if (root.busy)
            return
        var count = root.placed.length
        var widgets = Layouts.desktopAdd(root.placed, id, 0.5, 0.35 + Math.min(0.4, count * 0.07),
                                         root.activeSurface)
        var targetId = widgets.length > count ? widgets[widgets.length - 1].id : id
        widgets = Layouts.desktopConfigure(widgets, targetId, { style: style }, root.activeSurface)
        root.selection = targetId
        root.commit(widgets)
        if (id === "media" && style && style !== "")
            root.choosePref("mediaStyle", style)
        if (id === "unlock" && style && style !== "")
            root.choosePref("lockscreenCardStyle", style)
    }

    function applyPickedImageFolder(widgetId, folderPath) {
        if (!widgetId || folderPath === undefined || folderPath === null)
            return
        var path = String(folderPath).trim()
        if (path === "")
            return
        root.setClockOption(widgetId, { photoPath: path })
    }

    function applyPickedUnlockAvatar(avatarPath) {
        if (avatarPath === undefined || avatarPath === null)
            return
        var path = String(avatarPath).trim()
        if (path === "")
            return
        root.choosePref("lockscreenAvatarPath", path)
    }

    function applyPickedShortcutFolder(folderPath) {
        if (folderPath === undefined || folderPath === null)
            return
        var path = String(folderPath).trim()
        if (path === "")
            return
        widgetsDrawer.shortcutDraftKind = "folder"
        widgetsDrawer.shortcutDraftTarget = path
        if (String(widgetsDrawer.shortcutDraftLabel || "").trim() === "") {
            var leaf = path.replace(/\/+$/, "").split("/").pop() || path
            widgetsDrawer.shortcutDraftLabel = leaf
        }
    }

    // --- the canvas ----------------------------------------------------------

    function moveWidget(id, x, y, width, height, areaWidth, areaHeight) {
        var point = Editor.moveTo(x, y, width, height, areaWidth, areaHeight)
        root.commit(Layouts.desktopMove(root.placed, id, point.x, point.y))
    }

    function setScale(id, scale) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { scale: scale }, root.activeSurface))
    }

    function setDimensions(id, w, h) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { w: w, h: h }, root.activeSurface))
    }

    function setFreeGeometry(id, x, y, w, h, areaWidth, areaHeight) {
        var scale = Math.max(0.1, desktopFrame.desktopScale)
        var boxW = w > 0 ? w : 0
        var boxH = h > 0 ? h : 0
        var point = Editor.moveTo(x, y, boxW, boxH, areaWidth, areaHeight)
        var widgets = Layouts.desktopMove(root.placed, id, point.x, point.y)
        var patch = {}
        var minW = id === "visualizer" ? Layouts.VISUALIZER_MIN_W : Layouts.WIDGET_MIN_W
        var maxW = id === "visualizer" ? Layouts.VISUALIZER_MAX_W : Layouts.WIDGET_MAX_W
        var minH = id === "visualizer" ? Layouts.VISUALIZER_MIN_H : Layouts.WIDGET_MIN_H
        var maxH = id === "visualizer" ? Layouts.VISUALIZER_MAX_H : Layouts.WIDGET_MAX_H
        if (w > 0)
            patch.w = Editor.clamp(Math.round(w / scale), minW, maxW)
        if (h > 0)
            patch.h = Editor.clamp(Math.round(h / scale), minH, maxH)
        if (patch.w !== undefined || patch.h !== undefined)
            widgets = Layouts.desktopConfigure(widgets, id, patch, root.activeSurface)
        root.commit(widgets)
    }

    function resizeWidget(id, width) {
        root.setScale(id, Editor.scaleForWidth(id, width))
    }

    function removeWidget(id) {
        if (id === "unlock" && root.activeSurface === "lockscreen")
            return
        root.commit(Layouts.desktopRemove(root.placed, id, root.activeSurface))
        if (root.selection === id)
            root.selection = ""
    }

    function selectWidget(id) {
        root.selection = id
        if (id !== "") {
            root.lastWidgetSelectMs = Date.now()
            root.addPickerOpen = false
            if (root.tab !== "desktop")
                root.tab = "desktop"
            root.studioTool = "widgets"
        }
    }

    function canvasSiblings(excludeId) {
        var list = []
        for (var i = 0; i < cardRepeater.count; i++) {
            var item = cardRepeater.itemAt(i)
            if (!item || item.modelData.id === excludeId || item.visualizerEdgeMode)
                continue
            list.push({
                id: item.modelData.id,
                x: item.x,
                y: item.y,
                w: item.width,
                h: item.height
            })
        }
        return list
    }

    // --- the inspector -------------------------------------------------------

    function styleOptions(id) {
        var widget = root.meta(id)
        if (!widget)
            return []
        return [{ key: "", label: root.t("panel.editor.style.default") }].concat(
            widget.styles.map(function (style) {
                return { key: style, label: root.variantLabel(style) }
            }))
    }

    function clockStyleOptions(mode) {
        return Clock.stylesForMode(mode).map(function (style) {
            return { key: style, label: root.variantLabel(style) }
        })
    }

    function fontOptions() {
        return [{ key: "", label: root.t("desktop.editor.font.inherit") }].concat(
            (root.fonts || []).map(function (family) {
                return { key: family, label: family }
            }))
    }

    function weightOptions() {
        return ["", "regular", "medium", "bold"].map(function (weight) {
            return { key: weight,
                     label: root.t("desktop.editor.weight." + (weight === "" ? "inherit" : weight)) }
        })
    }

    function setStyle(id, style) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { style: style }, root.activeSurface))
        if (id === "media" && style && style !== "")
            root.choosePref("mediaStyle", style)
        if (id === "unlock" && style && style !== "")
            root.choosePref("lockscreenCardStyle", style)
    }

    function setFont(id, font) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { font: font }, root.activeSurface))
    }

    function setWeight(id, weight) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { weight: weight }, root.activeSurface))
    }

    function setItalic(id, italic) {
        root.commit(Layouts.desktopConfigure(root.placed, id, { italic: italic }, root.activeSurface))
    }

    function setClockOption(id, patch) {
        root.commit(Layouts.desktopConfigure(root.placed, id, patch, root.activeSurface))
        if (id === "media" && patch) {
            var mediaPrefMap = {
                sliderStyle: "mediaSliderStyle",
                adaptiveColors: "mediaAdaptiveColors",
                idleMode: "mediaIdleMode",
                showShuffleLoop: "mediaShowShuffleLoop",
                showTime: "mediaShowTime",
                showAppChip: "mediaShowAppChip",
                showArtist: "mediaShowArtist",
                animateArt: "mediaAnimateArt",
                marquee: "mediaMarquee",
                bgOpacity: "mediaBgOpacity"
            }
            for (var key in mediaPrefMap) {
                if (Object.prototype.hasOwnProperty.call(patch, key))
                    root.choosePref(mediaPrefMap[key], patch[key])
            }
        }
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

    // --- the dock -------------------------------------------------------------

    readonly property var dockPinnedList: Dock.parsePinned(
        root.pendingPrefs["dockPinned"] !== undefined ? root.pendingPrefs["dockPinned"] : (root.dock.pinned || ""))
    readonly property var dockWidgetsList: Dock.parseWidgets(
        root.pendingPrefs["dockWidgets"] !== undefined ? root.pendingPrefs["dockWidgets"] : (root.dock.widgets || ""))
    readonly property bool dockClockEnabled: Dock.hasWidget(root.dockWidgetsList, "clock")
    readonly property string dockClockPosition: Dock.widgetPosition(root.dockWidgetsList, "clock")
    readonly property var dockEdges: ["bottom", "top", "left", "right"]
    readonly property var dockMagnifyModes: ["none", "planet", "individual"]
    readonly property string dockMagnifyStyle: Dock.magnifyStyle(root.dock.magnify)
    readonly property int dockMagnifyRange: root.dock.magnifyRange !== undefined
                                            ? Math.max(1, Math.min(5, Number(root.dock.magnifyRange)))
                                            : VitrailTokens.dock.magnify.range
    readonly property real dockMagnifyScale: root.dock.magnifyScale !== undefined
                                             ? Math.max(1.1, Math.min(2, Number(root.dock.magnifyScale)))
                                             : VitrailTokens.dock.magnify.scale

    function setDock(key, value) {
        root.prefChanged(key, value)
    }

    function dockEdgeOptions() {
        return root.dockEdges.map(function (key) {
            return { key: key, label: root.t("dock.edge." + key) }
        })
    }

    function dockMagnifyOptions() {
        return root.dockMagnifyModes.map(function (key) {
            return { key: key, label: root.t("dock.magnify." + key) }
        })
    }

    function removeDockPin(entry) {
        root.setDock("dockPinned", Dock.serializePinned(Dock.togglePin(root.dockPinnedList, entry)))
    }

    function moveDockPin(index, delta) {
        root.setDock("dockPinned", Dock.serializePinned(Dock.move(root.dockPinnedList, index, index + delta)))
    }

    function setDockClock(enabled) {
        root.setDock("dockWidgets",
                     Dock.serializeWidgets(Dock.setWidget(root.dockWidgetsList, "clock",
                                                          enabled, root.dockClockPosition)))
    }

    function setDockClockPosition(position) {
        root.setDock("dockWidgets",
                     Dock.serializeWidgets(Dock.setWidget(root.dockWidgetsList, "clock",
                                                          true, position)))
    }

    function requestApply() {
        if (!root.busy)
            root.confirmMode = "apply"
    }

    function requestCancel() {
        if (!root.busy)
            root.confirmMode = "cancel"
    }

    function finish() {
        root.finished()
    }

    // Legacy tab list preserved for compatibility tests.
    readonly property var tabs: [
        { key: "bar", icon: "toolbar", label: root.t("desktop.edit.tab.bar") },
        { key: "desktop", icon: "desktop_windows", label: root.t("desktop.edit.tab.desktop") },
        { key: "dock", icon: "dock", label: root.t("desktop.edit.tab.dock") },
        { key: "panel", icon: "view_sidebar", label: root.t("desktop.edit.tab.panel") }
    ]

    // --- Layer 0: Full-screen opaque backdrop (hides open windows!) ----------
    Rectangle {
        id: studioBackdropBase

        anchors.fill: parent
        color: root.activeSurface === "aod" ? "#000000" : VitrailTokens.color("surface", "#16181c")
    }

    Image {
        id: backdropWallSource

        anchors.fill: parent
        visible: false
        source: root.activeSurface !== "aod" ? root.previewForWallpaper(root.activeDesktopWallpaper) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        layer.enabled: root.activeSurface !== "aod" && source !== "" && status === Image.Ready
    }

    MultiEffect {
        anchors.fill: parent
        visible: root.activeSurface !== "aod" && backdropWallSource.status === Image.Ready
        source: backdropWallSource
        blurEnabled: true
        blur: 0.72
        blurMax: 36
        saturation: -0.22
        opacity: 0.24
    }

    VitrailSurface {
        anchors.fill: parent
        visible: root.activeSurface !== "aod"
        radius: 0
        tint: VitrailTokens.color("surface", "#16181c")
        opacityLevel: VitrailTokens.opacity * 0.78
    }

    // Hidden compatibility hooks for legacy tests (zero visual duplication).
    VitrailTabs {
        objectName: "desktopEditTabs"
        visible: false
        tabs: root.tabs
        current: root.tab
        foreground: VitrailTokens.color("foreground", "#e2e2e9")
        accent: VitrailTokens.color("primary", "#a8c7fa")
        onSelected: function (key) { root.tabSelected(key) }
    }

    VitrailSwitch {
        objectName: "desktopEditSync"
        visible: false
        checked: root.sync
        foreground: VitrailTokens.color("foreground", "#e2e2e9")
        accent: VitrailTokens.color("primary", "#a8c7fa")
        onToggled: function (value) { root.setSync(value) }
    }

    // --- Layer 1: Floating StudioTopBar at top center ------------------------
    StudioTopBar {
        id: topBar

        readonly property real maxFitWidth: Math.max(200,
            root.width - root.leftReservedWidth - root.rightReservedWidth - 2 * VitrailTokens.gap("md"))
        readonly property real fitScale: implicitWidth > maxFitWidth ? maxFitWidth / implicitWidth : 1

        objectName: "studioTopBar"
        z: 40
        anchors {
            top: parent.top
            topMargin: root.topReservedHeight + VitrailTokens.gap("md")
            horizontalCenter: parent.horizontalCenter
        }
        transformOrigin: Item.Top
        scale: topBar.fitScale

        strings: root.strings
        surface: root.activeSurface
        tool: root.tab === "bar" ? "bar"
            : (root.tab === "dock" ? "dock"
            : (root.addPickerOpen ? "widgets" : root.studioTool))
        monitorName: root.activeScreenMonitor
        synced: root.activeSurfaceSync
        multiMonitor: root.monitors.length > 1
        snapEnabled: root.snapEnabled
        canUndo: root.canUndo
        canRedo: root.canRedo
        busy: root.busy

        onSurfaceSelected: function (key) { root.selectSurface(key) }
        onToolToggled: function (toolKey) { root.toggleTool(toolKey) }
        onSyncToggled: function (synced) {
            if (root.activeSurface === "lockscreen")
                root.choosePref("lockscreenSyncMonitors", synced)
            else if (root.activeSurface === "aod")
                root.choosePref("aodSyncMonitors", synced)
            else if (root.activeSurface === "screensaver")
                root.choosePref("screensaverScope", synced ? "all" : "static")
            else
                root.setSync(synced)
        }
        onSnapToggled: root.snapEnabled = !root.snapEnabled
        onUndoRequested: root.undo()
        onRedoRequested: root.redo()
        onCancelRequested: root.requestCancel()
        onDoneRequested: root.requestApply()
    }

    // Event-transparent legacy Done target anchored directly to topBar's studioDoneBtn.
    Item {
        id: doneTargetProxy

        objectName: "desktopEditDone"
        visible: topBar.visible

        Component.onCompleted: {
            var stack = [topBar]
            while (stack.length > 0) {
                var cur = stack.pop()
                if (cur && cur.objectName === "studioDoneBtn") {
                    doneTargetProxy.parent = cur
                    doneTargetProxy.anchors.fill = cur
                    break
                }
                var kids = cur ? cur.children : []
                for (var i = 0; i < kids.length; i++)
                    stack.push(kids[i])
            }
        }
    }

    // --- Layer 2: Live Interactive Edge Strips -------------------------------
    StudioEdgeStrip {
        id: liveBarStrip

        readonly property bool isHorizontal: edge === "top" || edge === "bottom"
        readonly property var resolvedBarStyle: VitrailStyle.resolve("bar", barVariant)
        readonly property real edgeGap: resolvedBarStyle.docked ? 0 : VitrailTokens.gap("sm")
        readonly property bool singleCenteredIsland: !!resolvedBarStyle.islands && !!resolvedBarStyle.centered

        objectName: "studioLiveBar"
        z: 25
        visible: root.showBarStrip
        kind: "bar"
        edge: root.effectiveBarEdge
        barVariant: root.effectiveBarStyle
        barThickness: root.effectiveBarThickness
        opacityLevel: root.effectiveBarOpacity
        barDoc: root.barPreviewDoc
        strings: root.strings
        componentFor: root.componentFor
        entryVisible: root.entryVisible
        busy: root.busy

        x: edge === "left" ? edgeGap
         : (edge === "right" ? root.width - width - edgeGap
                             : (singleCenteredIsland ? Math.round((root.width - width) / 2) : edgeGap))
        y: edge === "top" ? edgeGap
         : (edge === "bottom" ? root.height - height - edgeGap
                              : (singleCenteredIsland ? Math.round((root.height - height) / 2) : edgeGap))
        width: isHorizontal
               ? (singleCenteredIsland
                  ? Math.min(implicitWidth, Math.max(120, root.width - 2 * edgeGap))
                  : Math.max(120, root.width - 2 * edgeGap))
               : implicitWidth
        height: isHorizontal
                ? implicitHeight
                : (singleCenteredIsland
                   ? Math.min(implicitHeight, Math.max(120, root.height - 2 * edgeGap))
                   : Math.max(120, root.height - 2 * edgeGap))

        onRemoveItem: function (id) { root.hideBarStripItem(id) }
        onConfigureItem: function (id) { root.configureBarStripItem(id) }
        onAddRequested: root.selectStudioTool("bar")
    }

    StudioEdgeStrip {
        id: liveDockStrip

        readonly property bool isHorizontal: edge === "top" || edge === "bottom"
        readonly property bool sharesBarEdge: root.showBarStrip && edge === root.effectiveBarEdge
        readonly property real baseInset: dockAttached ? 0 : VitrailTokens.gap("md")
        readonly property real barSpanOnEdge: {
            if (!sharesBarEdge)
                return 0
            if (edge === "left")
                return liveBarStrip.x + liveBarStrip.width
            if (edge === "right")
                return root.width - liveBarStrip.x
            if (edge === "top")
                return liveBarStrip.y + liveBarStrip.height
            return root.height - liveBarStrip.y
        }
        readonly property real edgeOffset: sharesBarEdge
                                           ? (barSpanOnEdge + VitrailTokens.gap("sm"))
                                           : baseInset

        objectName: "studioLiveDock"
        z: 25
        visible: root.showDockStrip
        kind: "dock"
        edge: root.effectiveDockEdge
        dockAttached: root.effectiveDockAttached
        opacityLevel: root.effectiveBarOpacity
        iconProvider: root.iconProvider
        dockPinned: root.dockPinnedList
        strings: root.strings
        busy: root.busy

        x: edge === "left" ? edgeOffset
         : (edge === "right" ? root.width - width - edgeOffset
                             : Math.round((root.width - width) / 2))
        y: edge === "top" ? edgeOffset
         : (edge === "bottom" ? root.height - height - edgeOffset
                              : Math.round((root.height - height) / 2))
        width: isHorizontal
               ? Math.min(implicitWidth, Math.max(120, root.width - 2 * VitrailTokens.gap("md")))
               : implicitWidth
        height: isHorizontal
                ? implicitHeight
                : Math.min(implicitHeight, Math.max(120, root.height - 2 * VitrailTokens.gap("md")))

        onRemoveItem: function (id) { root.removeDockStripItem(id) }
        onConfigureItem: function () { root.selectStudioTool("dock") }
        onAddRequested: root.selectStudioTool("dock")
    }

    // --- Layer 3: Main Workspace Area (Canvas + Sub-tabs) --------------------
    Item {
        id: workspaceArea

        objectName: "studioWorkspaceArea"
        z: 10

        readonly property real topPad: root.topReservedHeight + (topBar.implicitHeight * topBar.fitScale)
                                        + 2 * VitrailTokens.gap("md")
        readonly property real bottomPad: root.bottomReservedHeight + VitrailTokens.gap("md")
        readonly property real leftPad: root.leftReservedWidth + VitrailTokens.gap("md")
        readonly property real rightBasePad: root.rightReservedWidth + VitrailTokens.gap("md")
        readonly property real rightPad: root.rightDrawerOpen
                                         ? (rightBasePad + root.drawerWidth + VitrailTokens.gap("md"))
                                         : rightBasePad
        property real animatedRightPad: workspaceArea.rightPad
        readonly property real effectiveRightPad: root.addPickerOpen ? workspaceArea.rightPad : animatedRightPad

        anchors {
            top: parent.top
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            topMargin: workspaceArea.topPad
            bottomMargin: workspaceArea.bottomPad
            leftMargin: workspaceArea.leftPad
            rightMargin: workspaceArea.effectiveRightPad
        }

        Behavior on animatedRightPad {
            enabled: !root.addPickerOpen
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        // --- Desktop / Lockscreen / AOD Canvas View --------------------------
        Item {
            id: desktopTab

            anchors.fill: parent
            visible: root.tab === "desktop"

            Item {
                id: stage

                anchors {
                    top: parent.top
                    bottom: bottomChrome.visible ? bottomChrome.top : parent.bottom
                    left: parent.left
                    right: parent.right
                    bottomMargin: bottomChrome.visible ? VitrailTokens.gap("sm") : 0
                }

                // Shrunken miniature live canvas, preserving monitor aspect ratio
                // and fitting strictly inside `stage` without overlapping drawers.
                Item {
                    id: desktopFrame

                    objectName: "studioDesktopFrame"

                    readonly property real targetScale: 0.88
                    readonly property real openFactor: targetScale + (1 - targetScale) * (1 - root.progress)
                    readonly property real availW: Math.max(120, stage.width * openFactor)
                    readonly property real availH: Math.max(80, stage.height * openFactor)
                    readonly property real aspect: root.screenHeight > 0
                                                   ? (root.screenWidth / root.screenHeight) : (16 / 9)
                    readonly property real desktopScale: root.screenWidth > 0
                                                         ? desktopFrame.width / root.screenWidth : 0.4
                    readonly property var safeInsets: StudioGuides.safeInsetsFor(
                        root.effectiveBarEdge,
                        Math.round(root.effectiveBarThickness * desktopFrame.desktopScale),
                        root.activeSurface === "desktop",
                        root.effectiveDockEdge,
                        Math.round(VitrailTokens.dock.icon * desktopFrame.desktopScale),
                        root.activeSurface === "desktop" && root.effectiveDockEnabled,
                        Math.round(16 * desktopFrame.desktopScale))

                    anchors.centerIn: parent
                    width: (availW / Math.max(0.1, availH)) > aspect ? Math.round(availH * aspect) : Math.round(availW)
                    height: (availW / Math.max(0.1, availH)) > aspect ? Math.round(availH) : Math.round(availW / aspect)
                    clip: true

                    // Canvas opaque base fill (pure #000000 for AOD)
                    Rectangle {
                        id: desktopCanvasBg

                        objectName: "studioCanvasBg"
                        anchors.fill: parent
                        radius: VitrailTokens.radius
                        color: root.activeSurface === "aod"
                               ? "#000000"
                               : VitrailTokens.solid("surfaceHigh", 0.96)
                        border.width: 1
                        border.color: root.activeSurface === "aod"
                                      ? VitrailTokens.solid("foreground", 0.22)
                                      : VitrailTokens.solid("foreground", 0.16)

                        TapHandler {
                            onTapped: function (point) {
                                if (Date.now() - root.lastWidgetSelectMs < 150)
                                    return
                                var hit = desktopFrame.childAt(point.position.x, point.position.y)
                                if (!hit || hit === desktopCanvasBg || hit === canvasWallLayer || hit.objectName === "studioSafeMarginGuide") {
                                    root.selection = ""
                                    root.addPickerOpen = false
                                }
                            }
                        }
                    }

                    // Clipped wallpaper layer for Desktop and Lock screen
                    Item {
                        id: canvasWallLayer

                        anchors.fill: parent
                        anchors.margins: 1
                        visible: root.activeSurface !== "aod" && root.activeSurface !== "screensaver" && root.canvasWallpaperPath !== ""

                        Item {
                            id: wallArt

                            anchors.fill: parent
                            visible: false
                            layer.enabled: true

                            Image {
                                id: canvasWallImage

                                anchors.fill: parent
                                source: root.previewForWallpaper(root.canvasWallpaperPath)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: root.activeSurface === "lockscreen"
                                color: VitrailTokens.color("surface", "#111318")
                                opacity: root.lockscreenDim
                            }
                        }

                        Item {
                            id: wallMask

                            anchors.fill: parent
                            visible: false
                            layer.enabled: true

                            Rectangle {
                                anchors.fill: parent
                                radius: Math.max(0, VitrailTokens.radius - 1)
                                color: VitrailTokens.color("foreground", "#ffffff")
                            }
                        }

                        MultiEffect {
                            anchors.fill: parent
                            visible: canvasWallImage.status === Image.Ready
                            source: wallArt
                            maskEnabled: true
                            maskSource: wallMask
                            blurEnabled: root.activeSurface === "lockscreen" && root.lockscreenBlur > 0
                            blur: root.activeSurface === "lockscreen" ? Math.min(1.0, root.lockscreenBlur / 24) : 0
                            blurMax: 32
                        }
                    }

                    // Live rounded Screensaver preview inside miniature canvas
                    Item {
                        id: screensaverMask

                        anchors.fill: studioScreensaverPreview
                        visible: false
                        layer.enabled: true

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.max(0, VitrailTokens.radius - 1)
                            color: VitrailTokens.color("foreground", "#ffffff")
                        }
                    }

                    ScreensaverView {
                        id: studioScreensaverPreview

                        objectName: "studioScreensaverPreview"
                        anchors.fill: parent
                        anchors.margins: 1
                        z: 2
                        visible: root.activeSurface === "screensaver"
                        active: root.active && root.activeSurface === "screensaver"
                        interactive: false
                        style: root.screensaverStyle
                        paletteMode: root.screensaverPalette
                        speed: root.screensaverSpeed
                        showClock: root.screensaverShowClock
                        wallpaperPath: root.activeDesktopWallpaper
                        strings: root.strings
                        layer.enabled: root.activeSurface === "screensaver"
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: screensaverMask
                        }
                    }

                    // Safe-margin inset indicator when dragging or snap is active
                    Rectangle {
                        objectName: "studioSafeMarginGuide"
                        visible: root.activeSurface !== "screensaver" && (root.snapEnabled || root.draggingWidget)
                        z: 1
                        x: desktopFrame.safeInsets.left
                        y: desktopFrame.safeInsets.top
                        width: Math.max(0, desktopFrame.width - desktopFrame.safeInsets.left - desktopFrame.safeInsets.right)
                        height: Math.max(0, desktopFrame.height - desktopFrame.safeInsets.top - desktopFrame.safeInsets.bottom)
                        radius: Math.max(4, VitrailTokens.radius * 0.5)
                        color: "transparent"
                        border.width: 1
                        border.color: root.activeSurface === "aod"
                                      ? VitrailTokens.solid("foreground", root.draggingWidget ? 0.35 : 0.14)
                                      : VitrailTokens.solid("primary", root.draggingWidget ? 0.42 : 0.14)

                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    }

                    // Live magnetic alignment guides
                    Repeater {
                        model: root.activeGuides

                        delegate: Rectangle {
                            required property var modelData

                            objectName: "studioAlignmentGuide"
                            z: 15
                            color: VitrailTokens.color("primary", "#a8c7fa")
                            x: modelData.axis === "x" ? Math.round(modelData.pos) : Math.round(modelData.from)
                            y: modelData.axis === "y" ? Math.round(modelData.pos) : Math.round(modelData.from)
                            width: modelData.axis === "x" ? 1 : Math.max(1, Math.round(modelData.to - modelData.from))
                            height: modelData.axis === "y" ? 1 : Math.max(1, Math.round(modelData.to - modelData.from))
                        }
                    }

                    // Empty canvas state
                    Column {
                        anchors.centerIn: parent
                        z: 2
                        visible: root.activeSurface !== "screensaver" && root.placed.length === 0
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            icon: root.activeSurface === "lockscreen" ? "lock"
                                : (root.activeSurface === "aod" ? "bedtime" : "widgets")
                            size: "xl"
                            color: root.activeSurface === "aod"
                                   ? VitrailTokens.color("foreground", "#ffffff")
                                   : VitrailTokens.color("muted", "#9aa0a6")
                        }

                        VitrailText {
                            variant: "content"
                            color: root.activeSurface === "aod"
                                   ? VitrailTokens.color("foreground", "#ffffff")
                                   : VitrailTokens.color("foreground", "#e2e2e9")
                            text: root.t("desktop.editor.empty")
                        }
                    }

                    // Lock screen top badge + privacy/mirror indicators + bottom unlock pill
                    Row {
                        z: 12
                        visible: root.activeSurface === "lockscreen"
                        anchors {
                            top: parent.top
                            topMargin: VitrailTokens.gap("sm")
                            horizontalCenter: parent.horizontalCenter
                        }
                        spacing: VitrailTokens.gap("xs")

                        Rectangle {
                            height: 24
                            width: lockIconRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                            radius: height / 2
                            color: VitrailTokens.solid("surface", 0.85)
                            border.width: 1
                            border.color: VitrailTokens.solid("foreground", 0.16)

                            Row {
                                id: lockIconRow
                                anchors.centerIn: parent
                                spacing: 4

                                VitrailIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: "lock"
                                    pixelSize: 13
                                    tone: "primary"
                                }

                                VitrailText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    variant: "label"
                                    text: root.t("desktop.edit.surface.lockscreen")
                                }
                            }
                        }

                        Rectangle {
                            visible: root.lockscreenPrivacy
                            height: 24
                            width: lockPrivRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                            radius: height / 2
                            color: VitrailTokens.solid("surface", 0.85)
                            border.width: 1
                            border.color: VitrailTokens.solid("primary", 0.35)

                            Row {
                                id: lockPrivRow
                                anchors.centerIn: parent
                                spacing: 4

                                VitrailIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: "visibility_off"
                                    pixelSize: 13
                                    tone: "primary"
                                }

                                VitrailText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    variant: "label"
                                    text: root.t("bar.lockscreen.privacy")
                                }
                            }
                        }

                    }

                    Rectangle {
                        z: 12
                        visible: root.activeSurface === "lockscreen"
                        anchors {
                            bottom: parent.bottom
                            bottomMargin: VitrailTokens.gap("sm")
                            horizontalCenter: parent.horizontalCenter
                        }
                        width: 96
                        height: 5
                        radius: 3
                        color: VitrailTokens.solid("foreground", 0.55)
                    }

                    // AOD privacy indicator
                    Rectangle {
                        z: 12
                        visible: root.activeSurface === "aod" && root.aodPrivacy
                        anchors {
                            bottom: parent.bottom
                            bottomMargin: VitrailTokens.gap("sm")
                            horizontalCenter: parent.horizontalCenter
                        }
                        height: 22
                        width: aodPrivRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                        radius: height / 2
                        color: "#000000"
                        border.width: 1
                        border.color: VitrailTokens.solid("foreground", 0.28)
                        opacity: root.aodBrightness

                        Row {
                            id: aodPrivRow
                            anchors.centerIn: parent
                            spacing: 4

                            VitrailIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "visibility_off"
                                pixelSize: 12
                                color: VitrailTokens.color("foreground", "#ffffff")
                            }

                            VitrailText {
                                anchors.verticalCenter: parent.verticalCenter
                                variant: "label"
                                color: VitrailTokens.color("foreground", "#ffffff")
                                text: root.t("bar.aod.privacy")
                            }
                        }
                    }

                    // Live Notification Toast corner + Panel side preview (when Notifications tool active)
                    Rectangle {
                        id: toastPreviewCard

                        readonly property bool atLeft: root.activeNotifPos.indexOf("left") >= 0
                        readonly property bool atTop: root.activeNotifPos.indexOf("top") >= 0
                        readonly property string panelSide: root.effectiveNotifSide === "left" ? "left" : "right"
                        readonly property bool sameSideAsPanel: (atLeft && panelSide === "left")
                                                                || (!atLeft && panelSide === "right")
                        readonly property real panelOffset: sameSideAsPanel
                                                            ? (notifPanelPreview.width + VitrailTokens.gap("sm"))
                                                            : 0

                        objectName: "studioNotifToastPreview"
                        z: 16
                        visible: root.activeSurface === "desktop" && root.studioTool === "notifications"
                        width: Math.min(200, Math.round(desktopFrame.width * 0.28))
                        height: toastPreviewRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                        x: atLeft ? (desktopFrame.safeInsets.left + panelOffset)
                                  : Math.max(desktopFrame.safeInsets.left,
                                             desktopFrame.width - desktopFrame.safeInsets.right - width - panelOffset)
                        y: atTop ? desktopFrame.safeInsets.top
                                 : Math.max(desktopFrame.safeInsets.top,
                                            desktopFrame.height - desktopFrame.safeInsets.bottom - height)
                        radius: Math.round(VitrailTokens.radius * 0.75)
                        color: VitrailTokens.solid("surface", 0.94)
                        border.width: 1
                        border.color: VitrailTokens.solid("primary", 0.5)

                        Behavior on x { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }

                        RowLayout {
                            id: toastPreviewRow
                            anchors.fill: parent
                            anchors.margins: VitrailTokens.gap("xs")
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "notifications"
                                size: "sm"
                                tone: "primary"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                elide: Text.ElideRight
                                text: root.t("studio.notif.toasts")
                            }
                        }
                    }

                    Rectangle {
                        id: notifPanelPreview

                        objectName: "studioNotifPanelPreview"
                        z: 15
                        visible: root.activeSurface === "desktop" && root.studioTool === "notifications"
                        width: Math.max(24, Math.round(desktopFrame.width * 0.14))
                        height: Math.max(48, desktopFrame.height - desktopFrame.safeInsets.top - desktopFrame.safeInsets.bottom)
                        x: root.effectiveNotifSide === "left"
                           ? desktopFrame.safeInsets.left
                           : Math.max(desktopFrame.safeInsets.left,
                                      desktopFrame.width - desktopFrame.safeInsets.right - width)
                        y: desktopFrame.safeInsets.top
                        radius: Math.round(VitrailTokens.radius * 0.65)
                        color: VitrailTokens.solid("primary", 0.16)
                        border.width: 1
                        border.color: VitrailTokens.solid("primary", 0.4)

                        Behavior on x { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }

                        VitrailText {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            elide: Text.ElideRight
                            text: root.t("studio.notif.panel")
                        }
                    }

                    // Live OSD edge bar preview (when OSD tool active)
                    Rectangle {
                        readonly property bool verticalOsd: root.effectiveOsdEdge === "left"
                                                            || root.effectiveOsdEdge === "right"
                        readonly property real sizeScale: root.effectiveOsdSize === "sm" ? 0.8
                                                        : (root.effectiveOsdSize === "lg" ? 1.25 : 1.0)

                        objectName: "studioOsdPreview"
                        z: 16
                        visible: root.activeSurface === "desktop" && root.studioTool === "osd"
                        width: verticalOsd ? Math.round(34 * sizeScale) : Math.min(200, Math.round(140 * sizeScale))
                        height: verticalOsd ? Math.min(180, Math.round(130 * sizeScale)) : Math.round(34 * sizeScale)
                        x: root.effectiveOsdEdge === "left" ? desktopFrame.safeInsets.left
                         : (root.effectiveOsdEdge === "right"
                            ? Math.max(desktopFrame.safeInsets.left, desktopFrame.width - desktopFrame.safeInsets.right - width)
                            : Math.round((desktopFrame.width - width) / 2))
                        y: root.effectiveOsdEdge === "top" ? desktopFrame.safeInsets.top
                         : (root.effectiveOsdEdge === "bottom"
                            ? Math.max(desktopFrame.safeInsets.top, desktopFrame.height - desktopFrame.safeInsets.bottom - height)
                            : Math.round((desktopFrame.height - height) / 2))
                        radius: Math.min(width, height) / 2
                        color: VitrailTokens.solid("surface", 0.94)
                        border.width: 1
                        border.color: VitrailTokens.solid("primary", 0.55)

                        Behavior on x { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "volume_up"
                            size: "sm"
                            tone: "primary"
                        }
                    }

                    // Placed widgets on the active surface
                    Repeater {
                        id: cardRepeater

                        model: root.activeSurface === "screensaver" ? 0 : root.placed.length

                        delegate: Item {
                            id: placedCard

                            required property int index

                            visible: root.activeSurface !== "screensaver"

                            readonly property var modelData: root.placed[placedCard.index]
                                                             || ({ id: "", x: 0, y: 0, size: "md",
                                                                   scale: 1, w: 0, h: 0, style: "", font: "",
                                                                   weight: "", italic: false })
                            readonly property var widget: root.meta(placedCard.modelData.id)
                            readonly property bool liveClock: placedCard.modelData.id === "clock"
                            readonly property bool liveMedia: placedCard.modelData.id === "media"
                            readonly property bool liveNotes: placedCard.modelData.id === "notes"
                            readonly property bool liveFocus: placedCard.modelData.id === "pomodoro"
                                                              || placedCard.modelData.id === "timer"
                            readonly property bool liveToggles: placedCard.modelData.id === "toggles"
                            readonly property bool liveCalendar: placedCard.modelData.id === "calendar"
                            readonly property bool liveModes: placedCard.modelData.id === "modes"
                            readonly property bool liveGreeting: placedCard.modelData.id === "greeting"
                            readonly property bool greetingPrivacyMasked: placedCard.liveGreeting
                                                                           && ((root.activeSurface === "lockscreen" && root.lockscreenPrivacy)
                                                                               || (root.activeSurface === "aod" && root.aodPrivacy))
                            readonly property bool liveCountdown: placedCard.modelData.id === "countdown"
                            readonly property bool countdownPrivacyMasked: placedCard.liveCountdown
                                                                            && ((root.activeSurface === "lockscreen" && root.lockscreenPrivacy)
                                                                                || (root.activeSurface === "aod" && root.aodPrivacy))
                            readonly property bool liveWorldClock: placedCard.modelData.id === "worldclock"
                            readonly property bool liveWeather: placedCard.modelData.id === "weather"
                            readonly property bool liveResources: placedCard.modelData.id === "resources"
                            readonly property bool liveDevices: placedCard.modelData.id === "devices"
                            readonly property bool liveHealth: placedCard.modelData.id === "health"
                            readonly property bool liveNetUsage: placedCard.modelData.id === "netusage"
                            readonly property bool liveDisks: placedCard.modelData.id === "disks"
                            readonly property bool liveMarket: placedCard.modelData.id === "market"
                            readonly property bool liveContainers: placedCard.modelData.id === "containers"
                            readonly property bool liveShortcuts: placedCard.modelData.id === "shortcuts"
                            readonly property bool liveOwnerInfo: placedCard.modelData.id === "ownerInfo"
                            readonly property bool liveCharging: placedCard.modelData.id === "charging"
                            readonly property bool liveLockStatus: placedCard.modelData.id === "lockStatus"
                            readonly property bool liveGlance: placedCard.modelData.id === "glance"
                            readonly property bool liveLiveActivity: placedCard.modelData.id === "liveActivity"
                            readonly property bool liveLockNotifications: placedCard.modelData.id === "lockNotifications"
                            readonly property bool liveUnlock: placedCard.modelData.id === "unlock"
                            readonly property bool isLockedWidget: placedCard.modelData.id === "unlock"
                            readonly property bool liveImage: Registry.isImage(placedCard.modelData.id)
                            readonly property bool liveVisualizer: placedCard.modelData.id === "visualizer"
                            readonly property bool visualizerEdgeMode: placedCard.liveVisualizer
                                                                       && placedCard.modelData.placement !== undefined
                                                                       && placedCard.modelData.placement !== ""
                                                                       && placedCard.modelData.placement !== "free"
                            readonly property bool privacyMasked: (root.activeSurface === "lockscreen" && root.lockscreenPrivacy
                                                                   || root.activeSurface === "aod" && root.aodPrivacy)
                                                                  && (placedCard.modelData.id === "notes"
                                                                      || placedCard.modelData.id === "calendar"
                                                                      || Registry.isImage(placedCard.modelData.id))
                            readonly property bool hasLivePreview: placedCard.liveClock
                                                                   || placedCard.liveMedia
                                                                   || (placedCard.liveNotes && !placedCard.privacyMasked)
                                                                   || placedCard.liveFocus
                                                                   || placedCard.liveToggles
                                                                   || (placedCard.liveCalendar && !placedCard.privacyMasked)
                                                                   || placedCard.liveModes
                                                                   || placedCard.liveGreeting
                                                                   || placedCard.liveCountdown
                                                                   || placedCard.liveWorldClock
                                                                   || placedCard.liveWeather
                                                                   || placedCard.liveResources
                                                                   || placedCard.liveDevices
                                                                   || placedCard.liveHealth
                                                                   || placedCard.liveNetUsage
                                                                   || placedCard.liveDisks
                                                                   || placedCard.liveMarket
                                                                   || placedCard.liveContainers
                                                                   || placedCard.liveShortcuts
                                                                   || placedCard.liveOwnerInfo
                                                                   || placedCard.liveUnlock
                                                                   || (placedCard.liveImage && !placedCard.privacyMasked)
                                                                   || placedCard.liveVisualizer
                            readonly property bool selected: root.selection === placedCard.modelData.id
                            property real liveScale: -1
                            property real liveW: -1
                            property real liveH: -1
                            property real liveX: -1
                            property real liveY: -1
                            property bool resizingFree: false
                            readonly property real effectiveScale: placedCard.liveScale > 0
                                                                   ? placedCard.liveScale
                                                                   : (placedCard.modelData.scale !== undefined
                                                                      ? placedCard.modelData.scale : 1)
                            readonly property real baseWidth: Registry.widthOf(placedCard.modelData.id, "md")
                            readonly property bool hasCustomW: placedCard.liveW > 0 || (placedCard.modelData.w || 0) > 0
                            readonly property bool hasCustomH: placedCard.liveH > 0 || (placedCard.modelData.h || 0) > 0
                            readonly property real targetCustomW: placedCard.liveW > 0
                                                                    ? placedCard.liveW
                                                                    : ((placedCard.modelData.w || 0) > 0
                                                                       ? Math.min(desktopFrame.width,
                                                                                  Math.max(48, Math.round(placedCard.modelData.w * desktopFrame.desktopScale)))
                                                                       : 0)
                            readonly property real targetCustomH: placedCard.liveH > 0
                                                                    ? placedCard.liveH
                                                                    : ((placedCard.modelData.h || 0) > 0
                                                                       ? Math.min(desktopFrame.height,
                                                                                  Math.max(40, Math.round(placedCard.modelData.h * desktopFrame.desktopScale)))
                                                                       : 0)
                            readonly property real previewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW - 2 * VitrailTokens.gap("md"))
                                                 / Math.max(1, clockPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH - 2 * VitrailTokens.gap("sm"))
                                                 / Math.max(1, clockPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return clockPreview.analog
                                       ? desktopFrame.desktopScale
                                       : (desktopFrame.desktopScale * placedCard.effectiveScale)
                            }
                            readonly property real mediaPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, mediaPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, mediaPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real notesPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, notesPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, notesPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real focusPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, focusPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, focusPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real togglesPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, togglesPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, togglesPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real calendarPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, calendarPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, calendarPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real modesPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, modesPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, modesPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real greetingPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, greetingPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, greetingPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real countdownPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, countdownPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, countdownPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real worldClockPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, worldClockPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, worldClockPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real weatherPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, weatherPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, weatherPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real resourcesPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, resourcesPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, resourcesPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real devicesPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, devicesPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, devicesPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real healthPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, healthPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, healthPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real netusagePreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, netusagePreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, netusagePreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real disksPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, disksPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, disksPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real marketPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, marketPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, marketPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real containersPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, containersPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, containersPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real shortcutsPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, shortcutsPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, shortcutsPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real ownerInfoPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, ownerInfoPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, ownerInfoPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real chargingPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, chargingPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, chargingPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real lockStatusPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, lockStatusPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, lockStatusPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real glancePreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, glancePreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, glancePreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real liveActivityPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, liveActivityPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, liveActivityPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real lockNotificationsPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, lockNotificationsPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, lockNotificationsPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real unlockPreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, unlockPreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, unlockPreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property real imagePreviewScale: {
                                if (placedCard.hasCustomW || placedCard.hasCustomH) {
                                    var fitW = placedCard.hasCustomW
                                               ? Math.max(24, placedCard.targetCustomW)
                                                 / Math.max(1, imagePreview.implicitWidth)
                                               : Infinity
                                    var fitH = placedCard.hasCustomH
                                               ? Math.max(24, placedCard.targetCustomH)
                                                 / Math.max(1, imagePreview.implicitHeight)
                                               : Infinity
                                    return Math.max(0.15, Math.min(fitW, fitH))
                                }
                                return desktopFrame.desktopScale * placedCard.effectiveScale
                            }
                            readonly property int liveRealW: Math.round(placedCard.width / Math.max(0.1, desktopFrame.desktopScale))
                            readonly property int liveRealH: Math.round(placedCard.height / Math.max(0.1, desktopFrame.desktopScale))
                            readonly property int minCardW: placedCard.liveVisualizer ? Layouts.VISUALIZER_MIN_W : Layouts.WIDGET_MIN_W
                            readonly property int maxCardW: placedCard.liveVisualizer ? Layouts.VISUALIZER_MAX_W : Layouts.WIDGET_MAX_W
                            readonly property int minCardH: placedCard.liveVisualizer ? Layouts.VISUALIZER_MIN_H : Layouts.WIDGET_MIN_H
                            readonly property int maxCardH: placedCard.liveVisualizer ? Layouts.VISUALIZER_MAX_H : Layouts.WIDGET_MAX_H

                            function snapDim(raw, minVal, maxVal) {
                                var v = root.snapEnabled ? Math.round(raw / 8) * 8 : raw
                                return Math.max(minVal, Math.min(maxVal, Math.round(v)))
                            }

                            function maxFreeWFrom(xPos) {
                                var scale = Math.max(0.1, desktopFrame.desktopScale)
                                return Math.max(48, Math.min(Math.round(placedCard.maxCardW * scale),
                                                             desktopFrame.width - desktopFrame.safeInsets.right - xPos))
                            }

                            function maxFreeHFrom(yPos) {
                                var scale = Math.max(0.1, desktopFrame.desktopScale)
                                return Math.max(40, Math.min(Math.round(placedCard.maxCardH * scale),
                                                             desktopFrame.height - desktopFrame.safeInsets.bottom - yPos))
                            }

                            objectName: "desktopEditWidget." + placedCard.modelData.id
                            z: placedCard.liveVisualizer ? 1 : (placedCard.selected ? 20 : 4)
                            opacity: root.activeSurface === "aod" ? root.aodBrightness : 1.0
                            width: placedCard.visualizerEdgeMode
                                   ? Math.max(1, desktopFrame.width - 2)
                                   : (placedCard.hasCustomW
                                      ? placedCard.targetCustomW
                                      : (placedCard.liveClock
                                      ? Math.min(desktopFrame.width,
                                                 Math.max(48, Math.ceil(clockPreview.implicitWidth * placedCard.previewScale)
                                                              + 2 * VitrailTokens.gap("md")))
                                      : (placedCard.liveMedia
                                         ? Math.min(desktopFrame.width,
                                                    Math.max(48, Math.ceil(mediaPreview.implicitWidth * placedCard.mediaPreviewScale)))
                                         : (placedCard.liveNotes && !placedCard.privacyMasked
                                            ? Math.min(desktopFrame.width,
                                                       Math.max(48, Math.ceil(notesPreview.implicitWidth * placedCard.notesPreviewScale)))
                                            : (placedCard.liveFocus
                                               ? Math.min(desktopFrame.width,
                                                          Math.max(48, Math.ceil(focusPreview.implicitWidth * placedCard.focusPreviewScale)))
                                               : (placedCard.liveToggles
                                                  ? Math.min(desktopFrame.width,
                                                             Math.max(48, Math.ceil(togglesPreview.implicitWidth * placedCard.togglesPreviewScale)))
                                                  : (placedCard.liveCalendar && !placedCard.privacyMasked
                                                     ? Math.min(desktopFrame.width,
                                                                Math.max(48, Math.ceil(calendarPreview.implicitWidth * placedCard.calendarPreviewScale)))
                                                     : (placedCard.liveModes
                                                        ? Math.min(desktopFrame.width,
                                                                   Math.max(48, Math.ceil(modesPreview.implicitWidth * placedCard.modesPreviewScale)))
                                                        : (placedCard.liveGreeting
                                                           ? Math.min(desktopFrame.width,
                                                                      Math.max(48, Math.ceil(greetingPreview.implicitWidth * placedCard.greetingPreviewScale)))
                                                           : (placedCard.liveCountdown
                                                              ? Math.min(desktopFrame.width,
                                                                         Math.max(48, Math.ceil(countdownPreview.implicitWidth * placedCard.countdownPreviewScale)))
                                                              : (placedCard.liveWorldClock
                                                                 ? Math.min(desktopFrame.width,
                                                                            Math.max(48, Math.ceil(worldClockPreview.implicitWidth * placedCard.worldClockPreviewScale)))
                                                                 : (placedCard.liveWeather
                                                                    ? Math.min(desktopFrame.width,
                                                                               Math.max(48, Math.ceil(weatherPreview.implicitWidth * placedCard.weatherPreviewScale)))
                                                                    : (placedCard.liveResources
                                                                       ? Math.min(desktopFrame.width,
                                                                                  Math.max(48, Math.ceil(resourcesPreview.implicitWidth * placedCard.resourcesPreviewScale)))
                                                                       : (placedCard.liveDevices
                                                                          ? Math.min(desktopFrame.width,
                                                                                     Math.max(48, Math.ceil(devicesPreview.implicitWidth * placedCard.devicesPreviewScale)))
                                                                          : (placedCard.liveHealth
                                                                             ? Math.min(desktopFrame.width,
                                                                                        Math.max(48, Math.ceil(healthPreview.implicitWidth * placedCard.healthPreviewScale)))
                                                                             : (placedCard.liveNetUsage
                                                                                ? Math.min(desktopFrame.width,
                                                                                           Math.max(48, Math.ceil(netusagePreview.implicitWidth * placedCard.netusagePreviewScale)))
                                                                                : (placedCard.liveDisks
                                                                                   ? Math.min(desktopFrame.width,
                                                                                              Math.max(48, Math.ceil(disksPreview.implicitWidth * placedCard.disksPreviewScale)))
                                                                                   : (placedCard.liveMarket
                                                                                      ? Math.min(desktopFrame.width,
                                                                                                 Math.max(48, Math.ceil(marketPreview.implicitWidth * placedCard.marketPreviewScale)))
                                                                                      : (placedCard.liveContainers
                                                                                         ? Math.min(desktopFrame.width,
                                                                                                    Math.max(48, Math.ceil(containersPreview.implicitWidth * placedCard.containersPreviewScale)))
                                                                                         : (placedCard.liveShortcuts
                                                                                            ? Math.min(desktopFrame.width,
                                                                                                       Math.max(48, Math.ceil(shortcutsPreview.implicitWidth * placedCard.shortcutsPreviewScale)))
                                                                                            : (placedCard.liveOwnerInfo
                                                                                               ? Math.min(desktopFrame.width,
                                                                                                          Math.max(48, Math.ceil(ownerInfoPreview.implicitWidth * placedCard.ownerInfoPreviewScale)))
                                                                                               : (placedCard.liveCharging
                                                                                                  ? Math.min(desktopFrame.width,
                                                                                                             Math.max(48, Math.ceil(chargingPreview.implicitWidth * placedCard.chargingPreviewScale)))
                                                                                                  : (placedCard.liveLockStatus
                                                                                                     ? Math.min(desktopFrame.width,
                                                                                                                Math.max(48, Math.ceil(lockStatusPreview.implicitWidth * placedCard.lockStatusPreviewScale)))
                                                                                                     : (placedCard.liveGlance
                                                                                                        ? Math.min(desktopFrame.width,
                                                                                                                   Math.max(64, Math.ceil(glancePreview.implicitWidth * placedCard.glancePreviewScale)))
                                                                                                        : (placedCard.liveLiveActivity
                                                                                                           ? Math.min(desktopFrame.width,
                                                                                                                      Math.max(64, Math.ceil(liveActivityPreview.implicitWidth * placedCard.liveActivityPreviewScale)))
                                                                                                           : (placedCard.liveLockNotifications
                                                                                                              ? Math.min(desktopFrame.width,
                                                                                                                         Math.max(64, Math.ceil(lockNotificationsPreview.implicitWidth * placedCard.lockNotificationsPreviewScale)))
                                                                                                              : (placedCard.liveUnlock
                                                                                                                 ? Math.min(desktopFrame.width,
                                                                                                                            Math.max(64, Math.ceil(unlockPreview.implicitWidth * placedCard.unlockPreviewScale)))
                                                                                                                 : (placedCard.liveImage && !placedCard.privacyMasked
                                                                                                                    ? Math.min(desktopFrame.width,
                                                                                                                               Math.max(48, Math.ceil(imagePreview.implicitWidth * placedCard.imagePreviewScale)))
                                                                                                                    : (placedCard.liveVisualizer
                                                                                                                       ? Math.min(desktopFrame.width,
                                                                                                                                  Math.max(48, Math.ceil(visualizerPreview.implicitWidth * desktopFrame.desktopScale * placedCard.effectiveScale)))
                                                                                                                       : Math.min(desktopFrame.width,
                                                                                                                                  Math.max(48, Math.round(placedCard.baseWidth
                                                                                                                                                          * placedCard.effectiveScale
                                                                                                                                                          * desktopFrame.desktopScale))))))))))))))))))))))))))))))))
                            height: placedCard.visualizerEdgeMode
                                    ? Math.max(1, desktopFrame.height - 2)
                                    : (placedCard.hasCustomH
                                       ? placedCard.targetCustomH
                                       : (placedCard.liveClock
                                       ? Math.max(48, Math.ceil(clockPreview.implicitHeight * placedCard.previewScale)
                                                      + 2 * VitrailTokens.gap("sm"))
                                       : (placedCard.liveMedia
                                          ? Math.max(40, Math.ceil(mediaPreview.implicitHeight * placedCard.mediaPreviewScale))
                                          : (placedCard.liveNotes && !placedCard.privacyMasked
                                             ? Math.max(40, Math.ceil(notesPreview.implicitHeight * placedCard.notesPreviewScale))
                                             : (placedCard.liveFocus
                                                ? Math.max(40, Math.ceil(focusPreview.implicitHeight * placedCard.focusPreviewScale))
                                                : (placedCard.liveToggles
                                                   ? Math.max(40, Math.ceil(togglesPreview.implicitHeight * placedCard.togglesPreviewScale))
                                                   : (placedCard.liveCalendar && !placedCard.privacyMasked
                                                      ? Math.max(40, Math.ceil(calendarPreview.implicitHeight * placedCard.calendarPreviewScale))
                                                      : (placedCard.liveModes
                                                         ? Math.max(40, Math.ceil(modesPreview.implicitHeight * placedCard.modesPreviewScale))
                                                         : (placedCard.liveGreeting
                                                            ? Math.max(40, Math.ceil(greetingPreview.implicitHeight * placedCard.greetingPreviewScale))
                                                            : (placedCard.liveCountdown
                                                               ? Math.max(40, Math.ceil(countdownPreview.implicitHeight * placedCard.countdownPreviewScale))
                                                               : (placedCard.liveWorldClock
                                                                  ? Math.max(40, Math.ceil(worldClockPreview.implicitHeight * placedCard.worldClockPreviewScale))
                                                                  : (placedCard.liveWeather
                                                                     ? Math.max(40, Math.ceil(weatherPreview.implicitHeight * placedCard.weatherPreviewScale))
                                                                     : (placedCard.liveResources
                                                                        ? Math.max(40, Math.ceil(resourcesPreview.implicitHeight * placedCard.resourcesPreviewScale))
                                                                        : (placedCard.liveDevices
                                                                           ? Math.max(40, Math.ceil(devicesPreview.implicitHeight * placedCard.devicesPreviewScale))
                                                                           : (placedCard.liveHealth
                                                                              ? Math.max(40, Math.ceil(healthPreview.implicitHeight * placedCard.healthPreviewScale))
                                                                              : (placedCard.liveNetUsage
                                                                                 ? Math.max(40, Math.ceil(netusagePreview.implicitHeight * placedCard.netusagePreviewScale))
                                                                                 : (placedCard.liveDisks
                                                                                    ? Math.max(40, Math.ceil(disksPreview.implicitHeight * placedCard.disksPreviewScale))
                                                                                    : (placedCard.liveMarket
                                                                                       ? Math.max(40, Math.ceil(marketPreview.implicitHeight * placedCard.marketPreviewScale))
                                                                                       : (placedCard.liveContainers
                                                                                          ? Math.max(40, Math.ceil(containersPreview.implicitHeight * placedCard.containersPreviewScale))
                                                                                          : (placedCard.liveShortcuts
                                                                                             ? Math.max(40, Math.ceil(shortcutsPreview.implicitHeight * placedCard.shortcutsPreviewScale))
                                                                                             : (placedCard.liveOwnerInfo
                                                                                                ? Math.max(28, Math.ceil(ownerInfoPreview.implicitHeight * placedCard.ownerInfoPreviewScale))
                                                                                                : (placedCard.liveCharging
                                                                                                   ? Math.max(28, Math.ceil(chargingPreview.implicitHeight * placedCard.chargingPreviewScale))
                                                                                                   : (placedCard.liveLockStatus
                                                                                                      ? Math.max(28, Math.ceil(lockStatusPreview.implicitHeight * placedCard.lockStatusPreviewScale))
                                                                                                      : (placedCard.liveGlance
                                                                                                         ? Math.max(28, Math.ceil(glancePreview.implicitHeight * placedCard.glancePreviewScale))
                                                                                                         : (placedCard.liveLiveActivity
                                                                                                            ? Math.max(28, Math.ceil(liveActivityPreview.implicitHeight * placedCard.liveActivityPreviewScale))
                                                                                                            : (placedCard.liveLockNotifications
                                                                                                               ? Math.max(28, Math.ceil(lockNotificationsPreview.implicitHeight * placedCard.lockNotificationsPreviewScale))
                                                                                                               : (placedCard.liveUnlock
                                                                                                                  ? Math.max(40, Math.ceil(unlockPreview.implicitHeight * placedCard.unlockPreviewScale))
                                                                                                                  : (placedCard.liveImage && !placedCard.privacyMasked
                                                                                                                     ? Math.max(40, Math.ceil(imagePreview.implicitHeight * placedCard.imagePreviewScale))
                                                                                                                     : (placedCard.liveVisualizer
                                                                                                                        ? Math.max(40, Math.ceil(visualizerPreview.implicitHeight * desktopFrame.desktopScale * placedCard.effectiveScale))
                                                                                                                        : Math.max(40, Math.round(VitrailTokens.desktopEdit.cardMd
                                                                                                                                                  * placedCard.effectiveScale
                                                                                                                                                  * desktopFrame.desktopScale)))))))))))))))))))))))))))))))

                            Binding on x {
                                when: !grab.active && !placedCard.resizingFree
                                value: placedCard.visualizerEdgeMode
                                       ? 1
                                       : Math.max(0, Math.min(desktopFrame.width - placedCard.width,
                                                              placedCard.modelData.x * desktopFrame.width))
                            }
                            Binding on y {
                                when: !grab.active && !placedCard.resizingFree
                                value: placedCard.visualizerEdgeMode
                                       ? 1
                                       : Math.max(0, Math.min(desktopFrame.height - placedCard.height,
                                                              placedCard.modelData.y * desktopFrame.height))
                            }

                            Behavior on x {
                                enabled: !grab.active && !placedCard.resizingFree
                                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                            }
                            Behavior on y {
                                enabled: !grab.active && !placedCard.resizingFree
                                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                            }

                            VitrailSurface {
                                anchors.fill: parent
                                visible: root.activeSurface !== "aod"
                                         && !placedCard.visualizerEdgeMode
                                         && (!placedCard.hasLivePreview || placedCard.selected || cardHover.hovered)
                                radius: VitrailTokens.radius * 0.75
                                tint: placedCard.selected ? VitrailTokens.color("primary", "#a8c7fa")
                                                          : VitrailTokens.color("surface", "#1d2024")
                                opacityLevel: VitrailTokens.opacity * (placedCard.selected ? 0.31 : 0.83)
                            }

                            Rectangle {
                                objectName: placedCard.liveVisualizer ? "desktopEditVisualizerEdgeFrame" : ""
                                anchors.fill: parent
                                visible: placedCard.visualizerEdgeMode && placedCard.selected
                                color: "transparent"
                                border.width: 2
                                border.color: VitrailTokens.solid("primary", 0.65)
                                radius: VitrailTokens.radius
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: root.activeSurface === "aod"
                                radius: VitrailTokens.radius * 0.75
                                color: "#000000"
                                border.width: placedCard.selected ? 1 : (placedCard.hasLivePreview ? 0 : 1)
                                border.color: placedCard.selected
                                              ? VitrailTokens.color("foreground", "#ffffff")
                                              : VitrailTokens.solid("foreground", 0.25)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: VitrailTokens.gap("sm")
                                visible: !placedCard.hasLivePreview
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: placedCard.privacyMasked ? "visibility_off"
                                        : (placedCard.widget ? placedCard.widget.icon : "widgets")
                                    size: placedCard.effectiveScale >= 1.2 ? "md" : "sm"
                                    color: root.activeSurface === "aod"
                                           ? VitrailTokens.color("foreground", "#ffffff")
                                           : (placedCard.selected
                                              ? VitrailTokens.color("primary", "#a8c7fa")
                                              : VitrailTokens.color("foreground", "#e2e2e9"))
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: placedCard.effectiveScale >= 1.2 ? "body" : "label"
                                        color: root.activeSurface === "aod"
                                               ? VitrailTokens.color("foreground", "#ffffff")
                                               : VitrailTokens.color("foreground", "#e2e2e9")
                                        elide: Text.ElideRight
                                        text: root.labelOf(placedCard.modelData.id)
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        visible: placedCard.height > 52
                                        variant: "label"
                                        color: root.activeSurface === "aod"
                                               ? VitrailTokens.color("foreground", "#cccccc")
                                               : VitrailTokens.color("muted", "#9aa0a6")
                                        elide: Text.ElideRight
                                        text: placedCard.privacyMasked
                                              ? root.t("bar.lockscreen.privacy")
                                              : (Math.round(placedCard.effectiveScale * 100) + "%"
                                                 + " · " + (placedCard.modelData.style === ""
                                                            ? root.t("panel.editor.style.default")
                                                            : root.variantLabel(placedCard.modelData.style)))
                                    }
                                }
                            }

                            VitrailClock {
                                id: clockPreview

                                objectName: placedCard.liveClock ? "desktopEditClockPreview" : ""
                                visible: placedCard.liveClock
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.previewScale
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                                now: root.now
                                language: root.language
                                size: "md"
                                dialDiameter: clockPreview.analog
                                              ? Math.round(VitrailTokens.clock.dial.md * placedCard.effectiveScale)
                                              : 0
                                variant: placedCard.modelData.style
                                defaultStyle: (root.clock && root.clock.style) || "full"
                                timeFormat: (root.clock && root.clock.format) || "24h"
                                showAmPm: !root.clock || root.clock.amPm !== false
                                dateFormat: (root.clock && root.clock.dateFormat) || "long"
                                dateFormatCustom: (root.clock && root.clock.dateFormatCustom) || ""
                                analogBackground: placedCard.modelData.analogBg && placedCard.modelData.analogBg !== ""
                                                  ? placedCard.modelData.analogBg
                                                  : ((root.clock && root.clock.analogBg) || "circle")
                                analogHands: placedCard.modelData.analogHands && placedCard.modelData.analogHands !== ""
                                             ? placedCard.modelData.analogHands
                                             : ((root.clock && root.clock.analogHands) || "classic")
                                backgroundOpacity: placedCard.modelData.bgOpacity !== undefined
                                                   && placedCard.modelData.bgOpacity >= 0
                                                   ? placedCard.modelData.bgOpacity
                                                   : (root.clock && root.clock.bgOpacity !== undefined
                                                      ? root.clock.bgOpacity : 1)
                                edgeMargin: placedCard.modelData.edgeMargin !== undefined
                                            && placedCard.modelData.edgeMargin >= 0
                                            ? placedCard.modelData.edgeMargin
                                            : (root.clock && root.clock.analogMargin !== undefined
                                               ? root.clock.analogMargin : 0.5)
                                showDate: placedCard.modelData.showDate === true
                                          || placedCard.modelData.showDate === false
                                          ? placedCard.modelData.showDate
                                          : (!root.clock || root.clock.showDate !== false)
                                showSeconds: placedCard.modelData.showSeconds === true
                                             || placedCard.modelData.showSeconds === false
                                             ? placedCard.modelData.showSeconds
                                             : (!root.clock || root.clock.showSeconds !== false)
                                fontFamily: placedCard.modelData.font !== ""
                                            ? placedCard.modelData.font
                                            : ((root.clock && root.clock.font) || "")
                                fontWeight: placedCard.modelData.weight !== ""
                                            ? placedCard.modelData.weight
                                            : ((root.clock && root.clock.weight) || "")
                                italic: placedCard.modelData.italic
                                        || (root.clock && root.clock.italic === true)
                            }

                            MediaPreviewCard {
                                id: mediaPreview

                                objectName: placedCard.liveMedia ? "desktopEditMediaPreview" : ""
                                visible: placedCard.liveMedia
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.mediaPreviewScale
                                player: root.mediaPlayer
                                previewSample: true
                                style: placedCard.modelData.style !== ""
                                       ? placedCard.modelData.style : root.effectiveMediaOptions.style
                                sliderStyle: placedCard.modelData.sliderStyle && placedCard.modelData.sliderStyle !== ""
                                             ? placedCard.modelData.sliderStyle : root.effectiveMediaOptions.sliderStyle
                                adaptiveColors: placedCard.modelData.adaptiveColors === true || placedCard.modelData.adaptiveColors === false
                                                ? placedCard.modelData.adaptiveColors : root.effectiveMediaOptions.adaptiveColors
                                idleMode: placedCard.modelData.idleMode && placedCard.modelData.idleMode !== ""
                                          ? placedCard.modelData.idleMode : root.effectiveMediaOptions.idleMode
                                showShuffleLoop: placedCard.modelData.showShuffleLoop === true || placedCard.modelData.showShuffleLoop === false
                                                 ? placedCard.modelData.showShuffleLoop : root.effectiveMediaOptions.showShuffleLoop
                                showTime: placedCard.modelData.showTime === true || placedCard.modelData.showTime === false
                                          ? placedCard.modelData.showTime : root.effectiveMediaOptions.showTime
                                showAppChip: placedCard.modelData.showAppChip === true || placedCard.modelData.showAppChip === false
                                             ? placedCard.modelData.showAppChip : root.effectiveMediaOptions.showAppChip
                                showArtist: placedCard.modelData.showArtist === true || placedCard.modelData.showArtist === false
                                            ? placedCard.modelData.showArtist : root.effectiveMediaOptions.showArtist
                                animateArt: placedCard.modelData.animateArt === true || placedCard.modelData.animateArt === false
                                            ? placedCard.modelData.animateArt : root.effectiveMediaOptions.animateArt
                                marquee: placedCard.modelData.marquee === true || placedCard.modelData.marquee === false
                                         ? placedCard.modelData.marquee : root.effectiveMediaOptions.marquee
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : root.effectiveMediaOptions.bgOpacity
                                size: placedCard.modelData.size
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                strings: root.strings
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            QuickNotes {
                                id: notesPreview

                                objectName: placedCard.liveNotes ? "desktopEditNotesPreview" : ""
                                visible: placedCard.liveNotes && !placedCard.privacyMasked
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.notesPreviewScale
                                framed: true
                                interactive: false
                                previewSample: true
                                text: root.notesText
                                strings: root.strings
                                size: placedCard.modelData.size
                                style: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                visibleCount: placedCard.modelData.visibleCount !== undefined && placedCard.modelData.visibleCount > 0
                                              ? placedCard.modelData.visibleCount : 3
                                showInput: placedCard.modelData.showInput !== false
                                showCounter: placedCard.modelData.showCounter !== false
                                stickyTone: placedCard.modelData.stickyTone || "warning"
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DashboardFocus {
                                id: focusPreview

                                objectName: placedCard.liveFocus ? ("desktopEditFocusPreview." + placedCard.modelData.id) : ""
                                visible: placedCard.liveFocus
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.focusPreviewScale
                                interactive: false
                                previewSample: true
                                engine: root.timerEngine
                                kind: placedCard.modelData.id === "timer" ? "timer" : "pomodoro"
                                now: root.now.getTime()
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showPresets: placedCard.modelData.showPresets !== false
                                showPhase: placedCard.modelData.showPhase !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            QuickToggles {
                                id: togglesPreview

                                objectName: placedCard.liveToggles ? "desktopEditTogglesPreview" : ""
                                visible: placedCard.liveToggles
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.togglesPreviewScale
                                framed: true
                                interactive: false
                                previewSample: true
                                strings: root.strings
                                size: placedCard.modelData.size
                                style: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                items: placedCard.modelData.toggleItems !== undefined ? placedCard.modelData.toggleItems : null
                                columns: placedCard.modelData.columns !== undefined ? placedCard.modelData.columns : -1
                                showLabels: placedCard.modelData.showLabels !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DashboardCalendar {
                                id: calendarPreview

                                objectName: placedCard.liveCalendar ? "desktopEditCalendarPreview" : ""
                                visible: placedCard.liveCalendar && !placedCard.privacyMasked
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.calendarPreviewScale
                                framed: true
                                interactive: false
                                previewSample: true
                                now: root.now
                                shown: root.now
                                language: root.language
                                todayText: root.t("clock.today")
                                events: root.calendarEvents
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                firstDay: placedCard.modelData.firstDay && placedCard.modelData.firstDay !== ""
                                          ? placedCard.modelData.firstDay
                                          : ((root.calendarOptions && root.calendarOptions.firstDay) || "monday")
                                showWeekNumbers: placedCard.modelData.showWeekNumbers === true || placedCard.modelData.showWeekNumbers === false
                                                 ? placedCard.modelData.showWeekNumbers
                                                 : !!(root.calendarOptions && root.calendarOptions.weekNumbers)
                                showEvents: placedCard.modelData.showEvents !== false
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DesktopModes {
                                id: modesPreview

                                objectName: placedCard.liveModes ? "desktopEditModesPreview" : ""
                                visible: placedCard.liveModes
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.modesPreviewScale
                                interactive: false
                                previewSample: true
                                modes: root.systemModes
                                activeMode: root.activeMode
                                activeId: root.activeModeId
                                reason: root.activeModeReason
                                manualId: root.manualModeId
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                columns: placedCard.modelData.columns !== undefined ? placedCard.modelData.columns : -1
                                showReason: placedCard.modelData.showReason !== false
                                showCaptions: placedCard.modelData.showCaptions !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DesktopGreeting {
                                id: greetingPreview

                                objectName: placedCard.liveGreeting ? "desktopEditGreetingPreview" : ""
                                visible: placedCard.liveGreeting
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.greetingPreviewScale
                                interactive: false
                                previewSample: true
                                now: root.now
                                language: root.language
                                userName: root.userName
                                displayName: placedCard.modelData.displayName || ""
                                habitsData: root.dailyHabits
                                eventsCount: Calendar.eventsForDate(root.calendarEvents, Greeting.isoDate(root.now)).length
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showSummary: placedCard.modelData.showSummary !== false
                                showStreak: placedCard.modelData.showStreak !== false
                                showWeekDots: placedCard.modelData.showWeekDots !== false
                                privacyMasked: placedCard.greetingPrivacyMasked
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DesktopCountdown {
                                id: countdownPreview

                                objectName: placedCard.liveCountdown ? "desktopEditCountdownPreview" : ""
                                visible: placedCard.liveCountdown
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.countdownPreviewScale
                                interactive: false
                                previewSample: true
                                now: root.now
                                language: root.language
                                eventsData: root.countdownEvents
                                firstDay: (root.calendarOptions && root.calendarOptions.firstDay) || "monday"
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showHours: placedCard.modelData.showHours !== false
                                showProgress: placedCard.modelData.showProgress !== false
                                showDate: placedCard.modelData.showDate !== false
                                privacyMasked: placedCard.countdownPrivacyMasked
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DesktopWorldClock {
                                id: worldClockPreview

                                objectName: placedCard.liveWorldClock ? "desktopEditWorldClockPreview" : ""
                                visible: placedCard.liveWorldClock
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.worldClockPreviewScale
                                interactive: false
                                previewSample: true
                                now: root.now
                                citiesData: root.worldClockCities
                                zoneOffsets: root.worldClockOffsets
                                clockFormat: (root.clock && root.clock.format) || "24h"
                                clockAmPm: !root.clock || root.clock.amPm !== false
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showDifference: placedCard.modelData.showDifference !== false
                                showDayNight: placedCard.modelData.showDayNight !== false
                                showSeconds: placedCard.modelData.showSeconds === true
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DashboardWeather {
                                id: weatherPreview

                                objectName: placedCard.liveWeather ? "desktopEditWeatherPreview" : ""
                                visible: placedCard.liveWeather
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.weatherPreviewScale
                                now: root.now
                                previewSample: true
                                strings: root.strings
                                language: root.language
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                adaptiveBackdrop: placedCard.modelData.adaptiveBackdrop !== false
                                showDetails: placedCard.modelData.showDetails !== false
                                monochrome: root.activeSurface === "aod"
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DashboardResources {
                                id: resourcesPreview

                                objectName: placedCard.liveResources ? "desktopEditResourcesPreview" : ""
                                visible: placedCard.liveResources
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.resourcesPreviewScale
                                previewSample: true
                                framed: true
                                readings: root.resourcesData
                                history: root.resourcesHistory
                                units: root.resourcesUnits
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                metricsFilter: placedCard.modelData.resourceMetrics !== undefined
                                               ? placedCard.modelData.resourceMetrics : null
                                showHardware: placedCard.modelData.showHardware !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DesktopDevices {
                                id: devicesPreview

                                objectName: placedCard.liveDevices ? "desktopEditDevicesPreview" : ""
                                visible: placedCard.liveDevices
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.devicesPreviewScale
                                previewSample: true
                                mainBattery: root.mainBattery
                                peripheralsSnapshot: root.peripheralsSnapshot
                                peripheralsHide: root.peripheralsHide
                                lowThreshold: root.peripheralsLow
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showMain: placedCard.modelData.showMain !== false
                                showDetails: placedCard.modelData.showDetails !== false
                                monochrome: root.activeSurface === "aod"
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                layer.enabled: root.activeSurface === "aod"
                                layer.effect: MultiEffect {
                                    saturation: -1.0
                                }
                            }

                            DesktopHealth {
                                id: healthPreview

                                objectName: placedCard.liveHealth ? "desktopEditHealthPreview" : ""
                                visible: placedCard.liveHealth
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.healthPreviewScale
                                previewSample: true
                                interactive: false
                                healthSnapshot: root.healthSnapshot
                                healthFailed: root.healthFailed
                                updatesSnapshot: root.updatesSnapshot
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showUpdates: placedCard.modelData.showUpdates !== false
                                showUptime: placedCard.modelData.showUptime !== false
                                showProblems: placedCard.modelData.showProblems !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopNetUsage {
                                id: netusagePreview

                                objectName: placedCard.liveNetUsage ? "desktopEditNetUsagePreview" : ""
                                visible: placedCard.liveNetUsage
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.netusagePreviewScale
                                previewSample: true
                                snapshot: root.resourcesData
                                history: root.resourcesHistory
                                units: root.netusageUnits
                                vpnOn: root.vpnOn
                                now: root.now
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showInterface: placedCard.modelData.showInterface !== false
                                showToday: placedCard.modelData.showToday !== false
                                showVpn: placedCard.modelData.showVpn !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopDisks {
                                id: disksPreview

                                objectName: placedCard.liveDisks ? "desktopEditDisksPreview" : ""
                                visible: placedCard.liveDisks
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.disksPreviewScale
                                previewSample: true
                                interactive: false
                                rootDisk: root.resourcesData ? (root.resourcesData.disk || ({})) : ({})
                                disksSnapshot: root.disksSnapshot
                                ignoreText: root.disksIgnore
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showRoot: placedCard.modelData.showRoot !== false
                                showUnmounted: placedCard.modelData.showUnmounted !== false
                                showActions: placedCard.modelData.showActions !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopMarket {
                                id: marketPreview

                                objectName: placedCard.liveMarket ? "desktopEditMarketPreview" : ""
                                visible: placedCard.liveMarket
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.marketPreviewScale
                                previewSample: true
                                interactive: false
                                snapshot: root.marketSnapshot
                                symbols: root.marketSymbols
                                currency: root.marketCurrency
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showSparkline: placedCard.modelData.showSparkline !== false
                                showChange: placedCard.modelData.showChange !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopContainers {
                                id: containersPreview

                                objectName: placedCard.liveContainers ? "desktopEditContainersPreview" : ""
                                visible: placedCard.liveContainers
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.containersPreviewScale
                                previewSample: true
                                interactive: false
                                snapshot: root.containersSnapshot
                                pinnedText: root.containersPinned
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                runningOnly: placedCard.modelData.runningOnly === true
                                showActions: placedCard.modelData.showActions !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopShortcuts {
                                id: shortcutsPreview

                                objectName: placedCard.liveShortcuts ? "desktopEditShortcutsPreview" : ""
                                visible: placedCard.liveShortcuts
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.shortcutsPreviewScale
                                previewSample: true
                                interactive: false
                                shortcutsText: root.shortcutsText
                                shortcutIcons: root.shortcutIcons
                                availableApps: root.availableApps
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                columns: placedCard.modelData.columns !== undefined ? placedCard.modelData.columns : 3
                                showLabels: placedCard.modelData.showLabels !== false
                                showTitle: placedCard.modelData.showTitle !== false
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopOwnerInfo {
                                id: ownerInfoPreview

                                objectName: placedCard.liveOwnerInfo ? "desktopEditOwnerInfoPreview" : ""
                                visible: placedCard.liveOwnerInfo
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.ownerInfoPreviewScale
                                previewSample: true
                                monochrome: root.activeSurface === "aod"
                                ownerText: placedCard.modelData.ownerText || ""
                                ownerIcon: placedCard.modelData.ownerIcon || "info"
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopCharging {
                                id: chargingPreview

                                objectName: placedCard.liveCharging ? "desktopEditChargingPreview" : ""
                                visible: placedCard.liveCharging
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.chargingPreviewScale
                                mainBattery: root.mainBattery
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                onlyWhenCharging: placedCard.modelData.onlyWhenCharging === true
                                showEta: placedCard.modelData.showEta !== false
                                monochrome: root.activeSurface === "aod"
                                previewSample: true
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopLockStatus {
                                id: lockStatusPreview

                                objectName: placedCard.liveLockStatus ? "desktopEditLockStatusPreview" : ""
                                visible: placedCard.liveLockStatus
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.lockStatusPreviewScale
                                capsLock: false
                                keyboardLayout: root.prefValue("language", "en")
                                networkKind: root.networkKind
                                vpnOn: root.vpnOn
                                activeModeName: root.activeMode ? String(root.activeMode.label || root.activeMode.name || "") : ""
                                privacySnapshot: root.privacySnapshot
                                statusItems: (placedCard.modelData.statusItems && placedCard.modelData.statusItems.length > 0) ? placedCard.modelData.statusItems : []
                                showInactive: placedCard.modelData.showInactive === true
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                monochrome: root.activeSurface === "aod"
                                previewSample: true
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopGlance {
                                id: glancePreview

                                objectName: placedCard.liveGlance ? "desktopEditGlancePreview" : ""
                                visible: placedCard.liveGlance
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.glancePreviewScale
                                now: root.now
                                language: root.prefValue("language", "en")
                                weather: root.weather
                                calendarEvents: root.calendarEvents
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showDate: placedCard.modelData.showDate !== false
                                showWeather: placedCard.modelData.showWeather !== false
                                showEvent: placedCard.modelData.showEvent !== false
                                privacyMasked: (root.activeSurface === "lockscreen" && root.lockscreenPrivacy)
                                               || (root.activeSurface === "aod" && root.aodPrivacy)
                                monochrome: root.activeSurface === "aod"
                                previewSample: true
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopLiveActivity {
                                id: liveActivityPreview

                                objectName: placedCard.liveLiveActivity ? "desktopEditLiveActivityPreview" : ""
                                visible: placedCard.liveLiveActivity
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.liveActivityPreviewScale
                                now: root.now
                                recording: root.recording
                                recordStarted: root.recordStarted
                                timerEngine: root.timerEngine
                                downloadsSnapshot: root.downloadsSnapshot
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                showRecording: placedCard.modelData.showRecording !== false
                                showTimers: placedCard.modelData.showTimers !== false
                                showDownloads: placedCard.modelData.showDownloads !== false
                                monochrome: root.activeSurface === "aod"
                                previewSample: true
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            DesktopLockNotifications {
                                id: lockNotificationsPreview

                                objectName: placedCard.liveLockNotifications ? "desktopEditLockNotificationsPreview" : ""
                                visible: placedCard.liveLockNotifications
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.lockNotificationsPreviewScale
                                now: root.now
                                rows: root.notificationRows
                                strings: root.strings
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                contentMode: placedCard.modelData.contentMode || "minimal"
                                importantMode: placedCard.modelData.importantMode || "full"
                                onlyImportant: placedCard.modelData.onlyImportant === true
                                groupByApp: placedCard.modelData.groupByApp !== false
                                maxItems: placedCard.modelData.maxItems !== undefined ? placedCard.modelData.maxItems : 3
                                showBody: placedCard.modelData.showBody !== false
                                showDismiss: placedCard.modelData.showDismiss !== false
                                privacyMasked: (root.activeSurface === "lockscreen" && root.lockscreenPrivacy)
                                               || (root.activeSurface === "aod" && root.aodPrivacy)
                                monochrome: root.activeSurface === "aod"
                                previewSample: true
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                            }

                            Rectangle {
                                id: unlockPreview

                                readonly property string effStyle: Lock.normalizeCardStyle(
                                                                       (placedCard.modelData.style && placedCard.modelData.style !== "")
                                                                       ? placedCard.modelData.style
                                                                       : root.lockscreenCardStyle)
                                readonly property var cardMeta: Lock.cardMetrics(unlockPreview.effStyle)
                                readonly property real effOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                                                   ? placedCard.modelData.bgOpacity
                                                                   : root.lockscreenCardOpacity
                                readonly property bool sideBySide: root.lockscreenShowUser && root.lockscreenAvatarLayout !== "top"
                                readonly property real sideAvatarW: unlockPreview.sideBySide
                                                                    ? Lock.avatarPixelSize(root.lockscreenAvatarSize)
                                                                      + (unlockPreview.cardMeta.bento ? 2 * VitrailTokens.gap("sm") : 0)
                                                                      + VitrailTokens.gap("md")
                                                                    : 0

                                objectName: placedCard.liveUnlock ? "desktopEditUnlockPreview" : ""
                                visible: placedCard.liveUnlock
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.unlockPreviewScale
                                width: Math.round(unlockPreview.cardMeta.width * 0.90) + unlockPreview.sideAvatarW
                                height: unlockPreviewGrid.implicitHeight + 2 * unlockPreview.cardMeta.pad
                                implicitWidth: width
                                implicitHeight: height
                                radius: unlockPreview.cardMeta.pill
                                        ? Math.min(height / 2, VitrailTokens.radius * 2)
                                        : Math.round(VitrailTokens.radius * unlockPreview.cardMeta.radiusScale)
                                color: unlockPreview.cardMeta.fillScale <= 0
                                       ? "transparent"
                                       : Qt.alpha(VitrailTokens.color("surface", "#1d2024"), 0.92 * unlockPreview.effOpacity)
                                border.width: unlockPreview.effOpacity <= 0.05 ? 0 : unlockPreview.cardMeta.borderWidth
                                border.color: {
                                    var c = VitrailTokens.color(unlockPreview.cardMeta.borderRole, "#a8c7fa")
                                    return Qt.rgba(c.r, c.g, c.b, unlockPreview.cardMeta.borderAlpha)
                                }

                                Rectangle {
                                    visible: unlockPreview.cardMeta.glow && unlockPreview.effOpacity > 0.05
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: Math.round(parent.radius * 0.7)
                                    anchors.rightMargin: Math.round(parent.radius * 0.7)
                                    height: 2
                                    radius: 1
                                    color: {
                                        var c = VitrailTokens.color("primary", "#a8c7fa")
                                        return Qt.rgba(c.r, c.g, c.b, 0.75)
                                    }
                                }

                                GridLayout {
                                    id: unlockPreviewGrid

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.margins: unlockPreview.cardMeta.pad
                                    columns: unlockPreview.sideBySide ? 2 : 1
                                    rowSpacing: VitrailTokens.gap("sm")
                                    columnSpacing: VitrailTokens.gap("md")

                                    Rectangle {
                                        visible: root.lockscreenShowUser
                                        Layout.row: 0
                                        Layout.column: root.lockscreenAvatarLayout === "right" ? 1 : 0
                                        Layout.fillWidth: !unlockPreview.sideBySide && unlockPreview.cardMeta.bento
                                        Layout.fillHeight: unlockPreview.sideBySide && unlockPreview.cardMeta.bento
                                        Layout.alignment: unlockPreview.sideBySide ? Qt.AlignVCenter : Qt.AlignHCenter
                                        implicitWidth: unlockPreviewAvatarCol.implicitWidth + (unlockPreview.cardMeta.bento ? 2 * VitrailTokens.gap("sm") : 0)
                                        implicitHeight: unlockPreviewAvatarCol.implicitHeight + (unlockPreview.cardMeta.bento ? 2 * VitrailTokens.gap("sm") : 0)
                                        radius: Math.round(VitrailTokens.radius * 0.9)
                                        color: unlockPreview.cardMeta.bento
                                               ? VitrailTokens.solid("foreground", 0.06, VitrailTokens.color("surfaceHigh", "#282a2f"))
                                               : "transparent"
                                        border.width: unlockPreview.cardMeta.bento ? 1 : 0
                                        border.color: VitrailTokens.solid("foreground", 0.10)

                                        ColumnLayout {
                                            id: unlockPreviewAvatarCol

                                            anchors.centerIn: parent
                                            spacing: 4

                                            UnlockAvatar {
                                                Layout.alignment: Qt.AlignHCenter
                                                avatarPath: root.lockscreenAvatarPath
                                                systemAvatarPath: root.systemAvatarPath
                                                shape: root.lockscreenAvatarShape
                                                sizeKey: root.lockscreenAvatarSize
                                                primary: VitrailTokens.color("primary", "#a8c7fa")
                                                accentForeground: VitrailTokens.color("accentForeground", "#111318")
                                            }

                                            VitrailText {
                                                Layout.alignment: Qt.AlignHCenter
                                                visible: root.lockscreenShowUser
                                                         && (!unlockPreview.sideBySide || unlockPreview.cardMeta.bento)
                                                         && unlockPreview.effStyle !== "compact"
                                                variant: "label"
                                                fontWeight: "bold"
                                                horizontalAlignment: Text.AlignHCenter
                                                text: root.userName !== "" ? root.userName : root.t("lock.field.previewUser")
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.row: unlockPreview.sideBySide ? 0 : 1
                                        Layout.column: root.lockscreenAvatarLayout === "right" ? 0 : (unlockPreview.sideBySide ? 1 : 0)
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailText {
                                            Layout.fillWidth: true
                                            visible: root.lockscreenShowUser && unlockPreview.sideBySide
                                                     && !unlockPreview.cardMeta.bento && unlockPreview.effStyle !== "compact"
                                            horizontalAlignment: root.lockscreenAvatarLayout === "right" ? Text.AlignRight : Text.AlignLeft
                                            variant: "label"
                                            fontWeight: "bold"
                                            text: root.userName !== "" ? root.userName : root.t("lock.field.previewUser")
                                        }

                                        VitrailField {
                                            Layout.fillWidth: true
                                            size: "sm"
                                            type: "password"
                                            variant: root.lockscreenFieldStyle
                                            maskMode: root.lockscreenFieldMask
                                            placeholder: root.lockscreenFieldPlaceholder !== ""
                                                         ? root.lockscreenFieldPlaceholder
                                                         : root.t("auth.password")
                                            text: "vitrail"
                                        }
                                    }
                                }
                            }

                            DesktopImage {
                                id: imagePreview

                                objectName: placedCard.liveImage ? "desktopEditImagePreview" : ""
                                visible: placedCard.liveImage && !placedCard.privacyMasked
                                anchors.centerIn: parent
                                transformOrigin: Item.Center
                                scale: placedCard.imagePreviewScale
                                source: root.canvasWallpaperPath
                                photoPath: placedCard.modelData.photoPath || ""
                                photoFiles: (placedCard.modelData.photoPath && root.imageFolderCache
                                             && root.imageFolderCache[placedCard.modelData.photoPath])
                                            ? root.imageFolderCache[placedCard.modelData.photoPath] : []
                                fitMode: placedCard.modelData.fitMode || "cover"
                                rotationSeconds: placedCard.modelData.rotationSeconds !== undefined
                                                 ? placedCard.modelData.rotationSeconds : 0
                                caption: placedCard.modelData.caption || ""
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                fontFamily: placedCard.modelData.font || ""
                                fontWeight: placedCard.modelData.weight || ""
                                italic: placedCard.modelData.italic === true
                                strings: root.strings
                                previewSample: true
                                interactive: false
                            }

                            DesktopVisualizer {
                                id: visualizerPreview

                                objectName: placedCard.liveVisualizer ? "desktopEditVisualizerPreview" : ""
                                visible: placedCard.liveVisualizer
                                anchors.centerIn: parent
                                width: Math.max(48, Math.round(placedCard.width / Math.max(0.1, desktopFrame.desktopScale)))
                                height: Math.max(40, Math.round(placedCard.height / Math.max(0.1, desktopFrame.desktopScale)))
                                transformOrigin: Item.Center
                                scale: desktopFrame.desktopScale
                                values: root.visualiserValues
                                audioPlaying: root.audioPlaying
                                size: placedCard.modelData.size
                                variant: placedCard.modelData.style
                                placement: placedCard.modelData.placement || "free"
                                colorMode: placedCard.modelData.colorMode || ""
                                edgeThickness: Math.max(36, Math.min(400, Math.round(placedCard.modelData.h || 110)))
                                bgOpacity: placedCard.modelData.bgOpacity !== undefined && placedCard.modelData.bgOpacity >= 0
                                           ? placedCard.modelData.bgOpacity : 1.0
                                angle: placedCard.modelData.rotation !== undefined ? placedCard.modelData.rotation : 0
                                adaptiveTint: placedCard.modelData.adaptiveTint !== false
                                accentTint: root.visualizerAccentTint
                                hideOnSilence: placedCard.modelData.hideOnSilence !== false
                                strings: root.strings
                                previewSample: true
                            }

                            HoverHandler {
                                id: cardHover

                                enabled: !root.busy
                                cursorShape: placedCard.visualizerEdgeMode
                                             ? Qt.ArrowCursor
                                             : (grab.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
                            }

                            TapHandler {
                                enabled: !root.busy
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: root.selectWidget(placedCard.modelData.id)
                            }

                            DragHandler {
                                id: grab

                                property real startX: 0
                                property real startY: 0

                                target: null
                                enabled: !root.busy && !placedCard.visualizerEdgeMode

                                onActiveChanged: {
                                    if (grab.active) {
                                        grab.startX = placedCard.x
                                        grab.startY = placedCard.y
                                        root.selectWidget(placedCard.modelData.id)
                                        root.draggingWidget = true
                                    } else {
                                        root.draggingWidget = false
                                        root.activeGuides = []
                                        var siblings = root.canvasSiblings(placedCard.modelData.id)
                                        var collisionSiblings = placedCard.liveVisualizer
                                                                ? []
                                                                : siblings.filter(function (s) { return s.id !== "visualizer" })
                                        var resolved = StudioGuides.resolveCollision(
                                            { id: placedCard.modelData.id,
                                              x: placedCard.x, y: placedCard.y,
                                              w: placedCard.width, h: placedCard.height },
                                            collisionSiblings, desktopFrame.width, desktopFrame.height,
                                            desktopFrame.safeInsets, 8)
                                        root.moveWidget(placedCard.modelData.id, resolved.x, resolved.y,
                                                        placedCard.width, placedCard.height,
                                                        desktopFrame.width, desktopFrame.height)
                                    }
                                }

                                onTranslationChanged: {
                                    if (!grab.active)
                                        return
                                    var rawX = grab.startX + grab.activeTranslation.x
                                    var rawY = grab.startY + grab.activeTranslation.y
                                    var siblings = root.canvasSiblings(placedCard.modelData.id)
                                    var snap = StudioGuides.snapWidget(
                                        { id: placedCard.modelData.id,
                                          x: rawX, y: rawY,
                                          w: placedCard.width, h: placedCard.height },
                                        siblings, desktopFrame.width, desktopFrame.height,
                                        desktopFrame.safeInsets, root.snapEnabled, 10)
                                    placedCard.x = snap.x
                                    placedCard.y = snap.y
                                    root.activeGuides = snap.guides
                                }
                            }

                            VitrailButton {
                                objectName: "desktopWidgetDelete"

                                visible: placedCard.selected && !placedCard.isLockedWidget
                                z: 14
                                anchors {
                                    top: placedCard.top
                                    right: placedCard.right
                                    margins: placedCard.visualizerEdgeMode ? VitrailTokens.gap("xs") : -VitrailTokens.gap("xs")
                                }
                                variant: "filled"
                                tone: "error"
                                size: "sm"
                                icon: "delete"
                                enabled: !root.busy && !placedCard.isLockedWidget
                                onClicked: root.removeWidget(placedCard.modelData.id)
                            }

                            Item {
                                id: resizeHandle
                                objectName: "desktopResizeHandle"

                                property real startW: 0
                                property real startH: 0

                                visible: placedCard.selected && !placedCard.visualizerEdgeMode
                                z: 14

                                anchors {
                                    right: placedCard.right
                                    bottom: placedCard.bottom
                                    margins: -VitrailTokens.gap("xs")
                                }
                                width: VitrailTokens.desktopEdit.handle
                                height: VitrailTokens.desktopEdit.handle

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    icon: "open_in_full"
                                    size: "sm"
                                    color: VitrailTokens.color("primary", "#a8c7fa")
                                }

                                HoverHandler {
                                    cursorShape: Qt.SizeFDiagCursor
                                }

                                DragHandler {
                                    id: resize

                                    target: null
                                    enabled: !root.busy

                                    onActiveChanged: {
                                        if (resize.active) {
                                            resizeHandle.startW = placedCard.width
                                            resizeHandle.startH = placedCard.height
                                            placedCard.liveW = resizeHandle.startW
                                            placedCard.liveH = resizeHandle.startH
                                            placedCard.resizingFree = true
                                        } else {
                                            var scale = Math.max(0.1, desktopFrame.desktopScale)
                                            var realW = Editor.clamp(Math.round(placedCard.width / scale),
                                                                     placedCard.minCardW, placedCard.maxCardW)
                                            var realH = Editor.clamp(Math.round(placedCard.height / scale),
                                                                     placedCard.minCardH, placedCard.maxCardH)
                                            root.setDimensions(placedCard.modelData.id, realW, realH)
                                            placedCard.liveW = -1
                                            placedCard.liveH = -1
                                            placedCard.resizingFree = false
                                        }
                                    }

                                    onTranslationChanged: {
                                        if (!resize.active)
                                            return
                                        placedCard.liveW = placedCard.snapDim(
                                            resizeHandle.startW + resize.activeTranslation.x,
                                            48, placedCard.maxFreeWFrom(placedCard.x))
                                        placedCard.liveH = placedCard.snapDim(
                                            resizeHandle.startH + resize.activeTranslation.y,
                                            40, placedCard.maxFreeHFrom(placedCard.y))
                                    }
                                }
                            }

                            Item {
                                id: resizeRightHandle
                                objectName: "desktopResizeRight"

                                property real startW: 0

                                visible: placedCard.selected && !placedCard.visualizerEdgeMode
                                z: 14
                                anchors {
                                    right: placedCard.right
                                    rightMargin: -4
                                    verticalCenter: placedCard.verticalCenter
                                }
                                width: 10
                                height: Math.max(16, Math.min(28, placedCard.height - 2 * VitrailTokens.desktopEdit.handle))

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 4
                                    height: Math.min(20, parent.height)
                                    radius: 2
                                    color: VitrailTokens.solid("primary", resizeRightHover.hovered || resizeRightDrag.active ? 0.95 : 0.72)
                                }

                                HoverHandler {
                                    id: resizeRightHover
                                    cursorShape: Qt.SizeHorCursor
                                }

                                DragHandler {
                                    id: resizeRightDrag

                                    target: null
                                    enabled: !root.busy

                                    onActiveChanged: {
                                        if (resizeRightDrag.active) {
                                            resizeRightHandle.startW = placedCard.width
                                            placedCard.liveW = resizeRightHandle.startW
                                            placedCard.resizingFree = true
                                        } else {
                                            var scale = Math.max(0.1, desktopFrame.desktopScale)
                                            var realW = Editor.clamp(Math.round(placedCard.width / scale),
                                                                     placedCard.minCardW, placedCard.maxCardW)
                                            root.setDimensions(placedCard.modelData.id, realW, placedCard.modelData.h || 0)
                                            placedCard.liveW = -1
                                            placedCard.resizingFree = false
                                        }
                                    }

                                    onTranslationChanged: {
                                        if (!resizeRightDrag.active)
                                            return
                                        placedCard.liveW = placedCard.snapDim(
                                            resizeRightHandle.startW + resizeRightDrag.activeTranslation.x,
                                            48, placedCard.maxFreeWFrom(placedCard.x))
                                    }
                                }
                            }

                            Item {
                                id: resizeBottomHandle
                                objectName: "desktopResizeBottom"

                                property real startH: 0

                                visible: placedCard.selected && !placedCard.visualizerEdgeMode
                                z: 14
                                anchors {
                                    bottom: placedCard.bottom
                                    bottomMargin: -4
                                    horizontalCenter: placedCard.horizontalCenter
                                }
                                width: Math.max(16, Math.min(28, placedCard.width - 2 * VitrailTokens.desktopEdit.handle))
                                height: 10

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.min(20, parent.width)
                                    height: 4
                                    radius: 2
                                    color: VitrailTokens.solid("primary", resizeBottomHover.hovered || resizeBottomDrag.active ? 0.95 : 0.72)
                                }

                                HoverHandler {
                                    id: resizeBottomHover
                                    cursorShape: Qt.SizeVerCursor
                                }

                                DragHandler {
                                    id: resizeBottomDrag

                                    target: null
                                    enabled: !root.busy

                                    onActiveChanged: {
                                        if (resizeBottomDrag.active) {
                                            resizeBottomHandle.startH = placedCard.height
                                            placedCard.liveH = resizeBottomHandle.startH
                                            placedCard.resizingFree = true
                                        } else {
                                            var scale = Math.max(0.1, desktopFrame.desktopScale)
                                            var realH = Editor.clamp(Math.round(placedCard.height / scale),
                                                                     placedCard.minCardH, placedCard.maxCardH)
                                            root.setDimensions(placedCard.modelData.id, placedCard.modelData.w || 0, realH)
                                            placedCard.liveH = -1
                                            placedCard.resizingFree = false
                                        }
                                    }

                                    onTranslationChanged: {
                                        if (!resizeBottomDrag.active)
                                            return
                                        placedCard.liveH = placedCard.snapDim(
                                            resizeBottomHandle.startH + resizeBottomDrag.activeTranslation.y,
                                            40, placedCard.maxFreeHFrom(placedCard.y))
                                    }
                                }
                            }

                            Item {
                                id: resizeLeftHandle
                                objectName: "desktopResizeLeft"

                                property real startX: 0
                                property real startW: 0

                                visible: placedCard.selected && !placedCard.visualizerEdgeMode
                                z: 14
                                anchors {
                                    left: placedCard.left
                                    leftMargin: -4
                                    verticalCenter: placedCard.verticalCenter
                                }
                                width: 10
                                height: Math.max(16, Math.min(28, placedCard.height - 2 * VitrailTokens.desktopEdit.handle))

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 4
                                    height: Math.min(20, parent.height)
                                    radius: 2
                                    color: VitrailTokens.solid("primary", resizeLeftHover.hovered || resizeLeftDrag.active ? 0.95 : 0.72)
                                }

                                HoverHandler {
                                    id: resizeLeftHover
                                    cursorShape: Qt.SizeHorCursor
                                }

                                DragHandler {
                                    id: resizeLeftDrag

                                    target: null
                                    enabled: !root.busy

                                    onActiveChanged: {
                                        if (resizeLeftDrag.active) {
                                            resizeLeftHandle.startX = placedCard.x
                                            resizeLeftHandle.startW = placedCard.width
                                            placedCard.liveX = resizeLeftHandle.startX
                                            placedCard.liveW = resizeLeftHandle.startW
                                            placedCard.resizingFree = true
                                        } else {
                                            root.setFreeGeometry(
                                                placedCard.modelData.id,
                                                placedCard.x,
                                                placedCard.y,
                                                placedCard.width,
                                                (placedCard.modelData.h || 0) > 0 ? placedCard.height : 0,
                                                desktopFrame.width,
                                                desktopFrame.height)
                                            placedCard.liveX = -1
                                            placedCard.liveW = -1
                                            placedCard.resizingFree = false
                                        }
                                    }

                                    onTranslationChanged: {
                                        if (!resizeLeftDrag.active)
                                            return
                                        var rightEdge = resizeLeftHandle.startX + resizeLeftHandle.startW
                                        var scale = Math.max(0.1, desktopFrame.desktopScale)
                                        var minLeft = Math.max(desktopFrame.safeInsets.left,
                                                               rightEdge - Math.round(placedCard.maxCardW * scale))
                                        var maxLeft = Math.max(minLeft, rightEdge - 48)
                                        var newX = placedCard.snapDim(
                                            resizeLeftHandle.startX + resizeLeftDrag.activeTranslation.x,
                                            minLeft, maxLeft)
                                        placedCard.liveX = newX
                                        placedCard.x = newX
                                        placedCard.liveW = Math.max(48, rightEdge - newX)
                                    }
                                }
                            }

                            Item {
                                id: resizeTopHandle
                                objectName: "desktopResizeTop"

                                property real startY: 0
                                property real startH: 0

                                visible: placedCard.selected && !placedCard.visualizerEdgeMode
                                z: 14
                                anchors {
                                    top: placedCard.top
                                    topMargin: -4
                                    horizontalCenter: placedCard.horizontalCenter
                                }
                                width: Math.max(16, Math.min(28, placedCard.width - 2 * VitrailTokens.desktopEdit.handle))
                                height: 10

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.min(20, parent.width)
                                    height: 4
                                    radius: 2
                                    color: VitrailTokens.solid("primary", resizeTopHover.hovered || resizeTopDrag.active ? 0.95 : 0.72)
                                }

                                HoverHandler {
                                    id: resizeTopHover
                                    cursorShape: Qt.SizeVerCursor
                                }

                                DragHandler {
                                    id: resizeTopDrag

                                    target: null
                                    enabled: !root.busy

                                    onActiveChanged: {
                                        if (resizeTopDrag.active) {
                                            resizeTopHandle.startY = placedCard.y
                                            resizeTopHandle.startH = placedCard.height
                                            placedCard.liveY = resizeTopHandle.startY
                                            placedCard.liveH = resizeTopHandle.startH
                                            placedCard.resizingFree = true
                                        } else {
                                            root.setFreeGeometry(
                                                placedCard.modelData.id,
                                                placedCard.x,
                                                placedCard.y,
                                                (placedCard.modelData.w || 0) > 0 ? placedCard.width : 0,
                                                placedCard.height,
                                                desktopFrame.width,
                                                desktopFrame.height)
                                            placedCard.liveY = -1
                                            placedCard.liveH = -1
                                            placedCard.resizingFree = false
                                        }
                                    }

                                    onTranslationChanged: {
                                        if (!resizeTopDrag.active)
                                            return
                                        var bottomEdge = resizeTopHandle.startY + resizeTopHandle.startH
                                        var scale = Math.max(0.1, desktopFrame.desktopScale)
                                        var minTop = Math.max(desktopFrame.safeInsets.top,
                                                              bottomEdge - Math.round(placedCard.maxCardH * scale))
                                        var maxTop = Math.max(minTop, bottomEdge - 40)
                                        var newY = placedCard.snapDim(
                                            resizeTopHandle.startY + resizeTopDrag.activeTranslation.y,
                                            minTop, maxTop)
                                        placedCard.liveY = newY
                                        placedCard.y = newY
                                        placedCard.liveH = Math.max(40, bottomEdge - newY)
                                    }
                                }
                            }

                            Rectangle {
                                objectName: "desktopResizeBadge"

                                visible: placedCard.resizingFree
                                z: 16
                                anchors {
                                    horizontalCenter: placedCard.horizontalCenter
                                    bottom: placedCard.bottom
                                    bottomMargin: VitrailTokens.gap("sm")
                                }
                                implicitWidth: resizeBadgeText.implicitWidth + 2 * VitrailTokens.gap("sm")
                                implicitHeight: resizeBadgeText.implicitHeight + VitrailTokens.gap("xs")
                                radius: height / 2
                                color: VitrailTokens.solid("surfaceHigh", 0.96)
                                border.width: 1
                                border.color: VitrailTokens.solid("primary", 0.45)

                                VitrailText {
                                    id: resizeBadgeText

                                    anchors.centerIn: parent
                                    variant: "label"
                                    fontWeight: "demibold"
                                    color: VitrailTokens.color("foreground", "#e2e2e9")
                                    text: placedCard.liveRealW + " × " + placedCard.liveRealH
                                }
                            }
                        }
                    }
                }
            }

            // Bottom canvas action bar + selected widget inspector
            ColumnLayout {
                id: bottomChrome

                readonly property bool quickBarActive: root.tab === "desktop"
                                                       && root.activeSurface !== "screensaver"
                                                       && (root.activeSurface !== "lockscreen"
                                                           || !root.widgetsDrawerOpen)
                readonly property bool inspectorActive: root.tab === "desktop"
                                                        && root.activeSurface !== "screensaver"
                                                        && root.selectedEntry !== null
                                                        && !root.widgetsDrawerOpen

                visible: quickBarActive || inspectorActive
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }
                spacing: VitrailTokens.gap("sm")

                RowLayout {
                    id: bottomQuickBar

                    visible: bottomChrome.quickBarActive
                    Layout.alignment: Qt.AlignHCenter
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: "desktopAddWidgetButton"

                        visible: root.tab === "desktop"
                        variant: "tonal"
                        size: "sm"
                        icon: "add"
                        text: root.t("desktop.edit.addWidget")
                        enabled: !root.busy
                        onClicked: {
                            var opening = !root.addPickerOpen
                            root.addPickerOpen = opening
                            if (!opening && root.studioTool === "widgets")
                                root.studioTool = ""
                        }
                    }

                    VitrailButton {
                        objectName: "studioLockCopyDesktop"

                        visible: root.activeSurface === "lockscreen"
                                 && !root.widgetsDrawerOpen
                        variant: "outlined"
                        size: "sm"
                        icon: "content_copy"
                        text: root.t("desktop.edit.lockscreen.copyDesktop")
                        enabled: !root.busy
                        onClicked: root.copyDesktopToLockscreen()
                    }

                    VitrailButton {
                        objectName: "studioClearAllBtn"

                        visible: root.placed.length > 0
                                 && !root.widgetsDrawerOpen
                        variant: "text"
                        tone: "error"
                        size: "sm"
                        icon: "delete_sweep"
                        text: root.t("desktop.edit.clear")
                        enabled: !root.busy
                        onClicked: root.clearAllWidgets()
                    }
                }

                // Selected widget's scale, variant, clock options and typography.
                VitrailSurface {
                    objectName: "desktopEditInspector"

                    Layout.fillWidth: true
                    visible: bottomChrome.inspectorActive
                    implicitHeight: inspector.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: VitrailTokens.radius * 0.85
                    tint: VitrailTokens.color("surfaceHigh", "#282a2f")
                    opacityLevel: VitrailTokens.opacity * 0.88

                    ColumnLayout {
                        id: inspector

                        anchors.fill: parent
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("sm")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                variant: "body"
                                elide: Text.ElideRight
                                text: root.t("desktop.edit.selected") + ": "
                                      + root.labelOf(root.selection)
                            }

                            VitrailSlider {
                                objectName: "desktopEditScale"

                                Layout.fillWidth: false
                                Layout.preferredWidth: 180
                                label: root.t("desktop.edit.scale")
                                suffix: "%"
                                from: 50
                                to: 250
                                stepSize: 5
                                wheelStep: 5
                                value: Math.round(root.selectedScale * 100)
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                onMoved: function (v) { root.setScale(root.selection, Math.round(v) / 100) }
                            }

                            VitrailSegmented {
                                objectName: "desktopEditClockMode"

                                visible: root.selection === "clock"
                                options: [{ key: "digital", label: root.t("datetime.clock.type.digital") },
                                          { key: "analog", label: root.t("datetime.clock.type.analog") }]
                                current: root.selectedClockMode
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                onSelected: function (key) {
                                    if (key !== root.selectedClockMode)
                                        root.setStyle("clock", Clock.defaultStyleForMode(key))
                                }
                            }

                            VitrailSegmented {
                                objectName: "desktopEditStyles"

                                visible: root.selection !== "clock"
                                         && root.styleOptions(root.selection).length > 1
                                         && root.styleOptions(root.selection).length <= 5
                                options: root.styleOptions(root.selection)
                                current: root.selectedEntry ? root.selectedEntry.style : ""
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                onSelected: function (key) { root.setStyle(root.selection, key) }
                            }

                            VitrailSelect {
                                objectName: "desktopEditStylesSelect"

                                visible: root.selection === "clock"
                                         || root.styleOptions(root.selection).length > 5
                                Layout.preferredWidth: root.selection === "clock" ? 180 : 200
                                options: root.selection === "clock"
                                         ? root.clockStyleOptions(root.selectedClockMode)
                                         : root.styleOptions(root.selection)
                                current: root.selection === "clock"
                                         ? root.selectedClockStyle
                                         : (root.selectedEntry ? root.selectedEntry.style : "")
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                panel: VitrailTokens.color("surfaceHigh", "#282a2f")
                                onSelected: function (key) { root.setStyle(root.selection, key) }
                            }

                            Item { Layout.fillWidth: true }

                            VitrailButton {
                                objectName: "desktopEditRemove"

                                variant: "text"
                                tone: "error"
                                icon: "delete"
                                onClicked: root.removeWidget(root.selection)
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            visible: root.selection === "clock"
                            spacing: VitrailTokens.gap("sm")

                            VitrailSelect {
                                objectName: "desktopEditClockBg"

                                visible: root.clockSelectedAnalog
                                width: 168
                                label: root.t("datetime.clock.analogBg")
                                options: root.clockBgOptions()
                                current: root.selectedClockBg
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                panel: VitrailTokens.color("surfaceHigh", "#282a2f")
                                onSelected: function (key) { root.setClockOption("clock", { analogBg: key }) }
                            }

                            VitrailSelect {
                                objectName: "desktopEditClockHands"

                                visible: root.clockSelectedAnalog
                                width: 156
                                label: root.t("datetime.clock.analogHands")
                                options: root.clockHandsOptions()
                                current: root.selectedClockHands
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                panel: VitrailTokens.color("surfaceHigh", "#282a2f")
                                onSelected: function (key) { root.setClockOption("clock", { analogHands: key }) }
                            }

                            Item {
                                visible: root.clockSelectedHasSurface
                                width: 176
                                height: VitrailTokens.field.height.md

                                VitrailSlider {
                                    objectName: "desktopEditClockBgOpacity"

                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                    }
                                    label: root.t("datetime.clock.bgOpacity")
                                    suffix: "%"
                                    from: 0
                                    to: 100
                                    stepSize: 5
                                    wheelStep: 5
                                    value: Math.round(root.selectedClockBgOpacity * 100)
                                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                    accent: VitrailTokens.color("primary", "#a8c7fa")
                                    onMoved: function (v) { root.setClockOption("clock", { bgOpacity: Math.round(v) / 100 }) }
                                }
                            }

                            Item {
                                visible: root.clockSelectedAnalog
                                width: 176
                                height: VitrailTokens.field.height.md

                                VitrailSlider {
                                    objectName: "desktopEditClockMargin"

                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                    }
                                    label: root.t("datetime.clock.analogMargin")
                                    suffix: "%"
                                    from: 0
                                    to: 100
                                    stepSize: 5
                                    wheelStep: 5
                                    value: Math.round(root.selectedClockMargin * 100)
                                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                    accent: VitrailTokens.color("primary", "#a8c7fa")
                                    onMoved: function (v) { root.setClockOption("clock", { edgeMargin: Math.round(v) / 100 }) }
                                }
                            }

                            RowLayout {
                                height: VitrailTokens.field.height.md
                                spacing: VitrailTokens.gap("xs")

                                VitrailSwitch {
                                    objectName: "desktopEditClockShowDate"

                                    Layout.alignment: Qt.AlignVCenter
                                    checked: root.selectedClockShowDate
                                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                    accent: VitrailTokens.color("primary", "#a8c7fa")
                                    onToggled: function (v) { root.setClockOption("clock", { showDate: v }) }
                                }

                                VitrailText {
                                    Layout.alignment: Qt.AlignVCenter
                                    variant: "label"
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    text: root.t("datetime.clock.showDate")
                                }
                            }

                            RowLayout {
                                visible: root.clockSelectedSupportsSeconds
                                height: VitrailTokens.field.height.md
                                spacing: VitrailTokens.gap("xs")

                                VitrailSwitch {
                                    objectName: "desktopEditClockShowSeconds"

                                    Layout.alignment: Qt.AlignVCenter
                                    checked: root.selectedClockShowSeconds
                                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                    accent: VitrailTokens.color("primary", "#a8c7fa")
                                    onToggled: function (v) { root.setClockOption("clock", { showSeconds: v }) }
                                }

                                VitrailText {
                                    Layout.alignment: Qt.AlignVCenter
                                    variant: "label"
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    text: root.t("datetime.clock.showSeconds")
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailPicker {
                                objectName: "desktopEditFont"

                                Layout.preferredWidth: 240
                                label: root.t("desktop.editor.font")
                                searchHint: root.t("desktop.editor.font.search")
                                current: root.selectedEntry ? root.selectedEntry.font : ""
                                options: root.fontOptions()
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                panel: VitrailTokens.color("surfaceHigh", "#282a2f")
                                onSelected: function (key) { root.setFont(root.selection, key) }
                            }

                            VitrailSegmented {
                                objectName: "desktopEditWeights"

                                options: root.weightOptions()
                                current: root.selectedEntry ? root.selectedEntry.weight : ""
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                onSelected: function (key) { root.setWeight(root.selection, key) }
                            }

                            VitrailSwitch {
                                objectName: "desktopEditItalic"

                                checked: root.selectedEntry ? root.selectedEntry.italic : false
                                foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                accent: VitrailTokens.color("primary", "#a8c7fa")
                                onToggled: function (value) { root.setItalic(root.selection, value) }
                            }

                            VitrailText {
                                variant: "label"
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                text: root.t("desktop.editor.italic")
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }
                }
            }
        }

        // --- Dock Tab --------------------------------------------------------
        VitrailSurface {
            objectName: "desktopEditDock"

            anchors.fill: parent
            visible: root.tab === "dock"
            radius: VitrailTokens.radius
            tint: VitrailTokens.color("surfaceHigh", "#282a2f")
            opacityLevel: VitrailTokens.opacity * 0.39

            Flickable {
                anchors.fill: parent
                anchors.margins: VitrailTokens.gap("md")
                contentHeight: dockColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: dockColumn

                    width: parent.width
                    spacing: VitrailTokens.gap("sm")

                    VitrailSettingRow {
                        icon: "dock"
                        label: root.t("dock.enabled")

                        VitrailSwitch {
                            objectName: "dockEnabled"

                            checked: root.dock.enabled === true
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onToggled: function (value) { root.setDock("dockEnabled", value) }
                        }
                    }

                    VitrailSettingRow {
                        icon: "vertical_align_bottom"
                        label: root.t("dock.edge")

                        VitrailSegmented {
                            objectName: "dockEdge"

                            options: root.dockEdgeOptions()
                            current: root.dock.edge
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onSelected: function (key) { root.setDock("dockEdge", key) }
                        }
                    }

                    VitrailSettingRow {
                        icon: "visibility_off"
                        label: root.t("dock.autohide")

                        VitrailSwitch {
                            objectName: "dockAutohide"

                            checked: root.dock.autohide === true
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onToggled: function (value) { root.setDock("dockAutohide", value) }
                        }
                    }

                    VitrailSettingRow {
                        icon: "space_dashboard"
                        label: root.t("dock.attach")

                        VitrailSegmented {
                            objectName: "dockAttached"

                            options: [{ key: "attached", label: root.t("dock.attached") },
                                      { key: "floating", label: root.t("dock.floating") }]
                            current: root.dock.attached !== false ? "attached" : "floating"
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onSelected: function (key) { root.setDock("dockAttached", key === "attached") }
                        }
                    }

                    VitrailSettingRow {
                        icon: "notifications"
                        label: root.t("dock.notify")
                        description: root.t("dock.notify.help")

                        VitrailSwitch {
                            objectName: "dockNotify"

                            checked: root.dock.notify !== false
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onToggled: function (value) { root.setDock("dockNotify", value) }
                        }
                    }

                    VitrailSettingRow {
                        icon: "open_in_full"
                        label: root.t("dock.magnify")

                        VitrailSegmented {
                            objectName: "dockMagnify"

                            options: root.dockMagnifyOptions()
                            current: root.dockMagnifyStyle
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onSelected: function (key) { root.setDock("dockMagnify", key) }
                        }
                    }

                    VitrailSettingRow {
                        objectName: "dockMagnifyRangeRow"

                        icon: "straighten"
                        label: root.t("dock.magnifyRange")
                        visible: root.dockMagnifyStyle === "planet"

                        VitrailSlider {
                            objectName: "dockMagnifyRange"

                            Layout.preferredWidth: 240
                            from: VitrailTokens.ranges.dockMagnifyRange.min
                            to: VitrailTokens.ranges.dockMagnifyRange.max
                            stepSize: VitrailTokens.ranges.dockMagnifyRange.step
                            value: root.dockMagnifyRange
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onMoved: function (value) { root.setDock("dockMagnifyRange", value) }
                        }
                    }

                    VitrailSettingRow {
                        objectName: "dockMagnifyScaleRow"

                        icon: "photo_size_select_large"
                        label: root.t("dock.magnifyScale")
                        visible: root.dockMagnifyStyle !== "none"

                        VitrailSlider {
                            objectName: "dockMagnifyScale"

                            Layout.preferredWidth: 240
                            from: VitrailTokens.ranges.dockMagnifyScale.min * 100
                            to: VitrailTokens.ranges.dockMagnifyScale.max * 100
                            stepSize: VitrailTokens.ranges.dockMagnifyScale.step * 100
                            value: root.dockMagnifyScale * 100
                            suffix: "%"
                            foreground: VitrailTokens.color("foreground", "#e2e2e9")
                            accent: VitrailTokens.color("primary", "#a8c7fa")
                            onMoved: function (value) { root.setDock("dockMagnifyScale", value / 100) }
                        }
                    }

                    DockMagnifyPreview {
                        objectName: "dockMagnifyPreview"

                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: VitrailTokens.gap("xs")
                        visible: root.dockMagnifyStyle !== "none"
                        style: root.dockMagnifyStyle
                        range: root.dockMagnifyRange
                        factor: root.dockMagnifyScale
                    }

                    VitrailText {
                        Layout.topMargin: VitrailTokens.gap("sm")
                        variant: "label"
                        fontWeight: "demibold"
                        text: root.t("dock.pinned")
                    }

                    VitrailText {
                        visible: root.dockPinnedList.length === 0
                        variant: "label"
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("dock.pinned.empty")
                    }

                    Repeater {
                        model: root.dockPinnedList

                        delegate: RowLayout {
                            id: pinnedRow

                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "apps"
                                size: "sm"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                elide: Text.ElideRight
                                text: pinnedRow.modelData.name
                            }

                            VitrailButton {
                                objectName: "dockPinUp." + pinnedRow.index

                                variant: "plain"
                                size: "sm"
                                icon: "arrow_upward"
                                enabled: pinnedRow.index > 0
                                onClicked: root.moveDockPin(pinnedRow.index, -1)
                            }

                            VitrailButton {
                                objectName: "dockPinDown." + pinnedRow.index

                                variant: "plain"
                                size: "sm"
                                icon: "arrow_downward"
                                enabled: pinnedRow.index < root.dockPinnedList.length - 1
                                onClicked: root.moveDockPin(pinnedRow.index, 1)
                            }

                            VitrailButton {
                                objectName: "dockPinRemove." + pinnedRow.index

                                variant: "text"
                                tone: "error"
                                size: "sm"
                                icon: "delete"
                                onClicked: root.removeDockPin(pinnedRow.modelData)
                            }
                        }
                    }

                    VitrailSurface {
                        objectName: "dockWidgetArea"

                        Layout.fillWidth: true
                        Layout.topMargin: VitrailTokens.gap("sm")
                        implicitHeight: dockWidgetColumn.implicitHeight + 2 * VitrailTokens.gap("md")
                        radius: VitrailTokens.radius * 0.85
                        tint: VitrailTokens.color("surface", "#1d2024")
                        opacityLevel: VitrailTokens.opacity * 0.83

                        ColumnLayout {
                            id: dockWidgetColumn

                            anchors.fill: parent
                            anchors.margins: VitrailTokens.gap("md")
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                variant: "label"
                                fontWeight: "demibold"
                                text: root.t("dock.widgets")
                            }

                            VitrailSettingRow {
                                icon: "schedule"
                                label: root.t("panel.widget.clock")
                                description: root.t("dock.widget.clock.help")

                                VitrailSwitch {
                                    objectName: "dockWidgetClock"

                                    checked: root.dockClockEnabled
                                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                    accent: VitrailTokens.color("primary", "#a8c7fa")
                                    onToggled: function (value) { root.setDockClock(value) }
                                }
                            }

                            VitrailSettingRow {
                                objectName: "dockWidgetClockPositionRow"

                                visible: root.dockClockEnabled
                                icon: "swap_horiz"
                                label: root.t("dock.widget.position")

                                VitrailSegmented {
                                    objectName: "dockWidgetClockPosition"

                                    options: [{ key: "start", label: root.t("dock.widget.position.start") },
                                              { key: "end", label: root.t("dock.widget.position.end") }]
                                    current: root.dockClockPosition
                                    foreground: VitrailTokens.color("foreground", "#e2e2e9")
                                    accent: VitrailTokens.color("primary", "#a8c7fa")
                                    onSelected: function (key) { root.setDockClockPosition(key) }
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- Bar Tab ---------------------------------------------------------
        BarLayoutTab {
            objectName: "editorBarTab"

            anchors.fill: parent
            visible: root.tab === "bar"
            strings: root.strings
            prefs: root.prefs
            cacheDir: root.cacheDir
            element: root.barDialogElement
            bar: root.bar
            monitors: root.monitors
            layoutText: root.barText
            positions: root.positionsText
            screenMonitor: root.activeScreenMonitor
            componentFor: root.componentFor
            entryVisible: root.entryVisible
            onCommitted: function (text) {
                root.barText = text
                root.layoutChanged("bar", text)
            }
            onPositionsEdited: function (text) { root.setPositions(text) }
            onPrefChanged: function (key, value) { root.prefChanged(key, value) }
        }

        // --- Panel Tab -------------------------------------------------------
        PanelEditTab {
            objectName: "editorPanelTab"

            anchors.fill: parent
            visible: root.tab === "panel"
            strings: root.strings
            fonts: root.fonts
            layoutText: root.panelText
            positions: root.positionsText
            screenMonitor: root.activeScreenMonitor
            onCommitted: function (text) {
                root.panelText = text
                root.layoutChanged("panel", text)
            }
            onPositionsEdited: function (text) { root.setPositions(text) }
        }
    }

    // --- Layer 4: Right-Side Sliding Drawers ---------------------------------
    Item {
        id: rightDrawerSlot

        objectName: "studioRightDrawerSlot"
        z: 5
        x: root.drawerOpenX
        y: root.drawerTargetY
        width: root.drawerWidth
        height: root.drawerTargetH

        Behavior on y {
            enabled: root.anyRightDrawerOpen
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
        Behavior on height {
            enabled: root.anyRightDrawerOpen
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    StudioWidgetsDrawer {
        id: widgetsDrawer

        readonly property real openX: rightDrawerSlot.x
        readonly property real closedX: root.drawerClosedX
        property real animatedSlideProgress: root.widgetsDrawerOpen ? 1 : 0
        readonly property real slideProgress: root.addPickerOpen ? 1 : animatedSlideProgress

        Behavior on animatedSlideProgress {
            enabled: !root.addPickerOpen
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        objectName: "studioWidgetsDrawer"
        z: 5
        width: rightDrawerSlot.width
        height: rightDrawerSlot.height
        y: rightDrawerSlot.y
        x: Math.round(closedX + (openX - closedX) * slideProgress)
        opacity: slideProgress > 0.01 ? Math.min(1, slideProgress * 1.4) : 0
        visible: root.widgetsDrawerOpen || slideProgress > 0.001

        strings: root.strings
        surface: root.activeSurface
        placed: root.placed
        selection: root.selection
        selectedEntry: root.selectedEntry
        fonts: root.fonts
        clock: root.clock
        mediaOptions: root.effectiveMediaOptions
        calendarOptions: root.calendarOptions
        monitorWidth: root.screenWidth
        monitorHeight: root.screenHeight
        busy: root.busy
        lockscreenFieldStyle: root.lockscreenFieldStyle
        lockscreenFieldMask: root.lockscreenFieldMask
        lockscreenCardOpacity: root.lockscreenCardOpacity
        lockscreenFieldPlaceholder: root.lockscreenFieldPlaceholder
        lockscreenShowUser: root.lockscreenShowUser
        lockscreenAvatarPath: root.lockscreenAvatarPath
        systemAvatarPath: root.systemAvatarPath
        lockscreenAvatarShape: root.lockscreenAvatarShape
        lockscreenAvatarSize: root.lockscreenAvatarSize
        lockscreenAvatarLayout: root.lockscreenAvatarLayout
        legacyPickerOpen: root.addPickerOpen
        shortcutsText: root.shortcutsText
        shortcutIcons: root.shortcutIcons
        availableApps: root.availableApps

        onAddWidget: function (id, style) {
            if (style && style !== "")
                root.chooseVariant(id, style)
            else
                root.addWidget(id)
        }
        onSelectWidget: function (id) { root.selectWidget(id) }
        onRemoveWidget: function (id) { root.removeWidget(id) }
        onClearAllRequested: root.clearAllWidgets()
        onCopyDesktopToLockscreenRequested: root.copyDesktopToLockscreen()
        onSetScale: function (id, scale) { root.setScale(id, scale) }
        onSetDimensions: function (id, w, h) { root.setDimensions(id, w, h) }
        onSetStyle: function (id, style) { root.setStyle(id, style) }
        onSetFont: function (id, font) { root.setFont(id, font) }
        onSetWeight: function (id, weight) { root.setWeight(id, weight) }
        onSetItalic: function (id, italic) { root.setItalic(id, italic) }
        onSetClockOption: function (id, patch) { root.setClockOption(id, patch) }
        onSetWidgetOption: function (id, patch) { root.setClockOption(id, patch) }
        onLockPrefChanged: function (key, value) { root.choosePref(key, value) }
        onPickImageFolderRequested: function (widgetId, currentPath) { root.pickImageFolderRequested(widgetId, currentPath) }
        onPickUnlockAvatarRequested: function (currentPath) { root.pickUnlockAvatarRequested(currentPath) }
        onShortcutAdded: function (kind, label, target, icon) { root.shortcutAdded(kind, label, target, icon) }
        onShortcutRemoved: function (id) { root.shortcutRemoved(id) }
        onShortcutMoved: function (fromIndex, toIndex) { root.shortcutMoved(fromIndex, toIndex) }
        onShortcutPickFolderRequested: function (currentPath) { root.shortcutPickFolderRequested(currentPath) }
        onCloseRequested: {
            root.addPickerOpen = false
            if (root.studioTool === "widgets")
                root.studioTool = ""
        }
    }

    StudioBarDrawer {
        id: barDrawer

        readonly property real openX: rightDrawerSlot.x
        readonly property real closedX: root.drawerClosedX
        property real slideProgress: root.barDrawerOpen ? 1 : 0

        Behavior on slideProgress { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        objectName: "studioBarDrawer"
        z: 5
        width: rightDrawerSlot.width
        height: rightDrawerSlot.height
        y: rightDrawerSlot.y
        x: Math.round(closedX + (openX - closedX) * slideProgress)
        opacity: slideProgress > 0.01 ? Math.min(1, slideProgress * 1.4) : 0
        visible: root.barDrawerOpen || slideProgress > 0.001

        strings: root.strings
        barText: root.barText
        positionsText: root.positionsText
        monitorName: root.activeScreenMonitor
        bar: root.effectiveBarObj
        busy: root.busy

        onBarLayoutChanged: function (text) {
            root.barText = text
            root.layoutChanged("bar", text)
        }
        onPrefChanged: function (key, value) { root.choosePref(key, value) }
        onPositionChanged: function (field, value) {
            if (root.activeScreenMonitor === "")
                return
            var patch = {}
            patch[field] = value
            var text = BarView.update(root.positionsText || "{}", root.activeScreenMonitor, patch)
            if (text !== null)
                root.setPositions(text)
        }
        onConfigureElementRequested: function (id) {
            if (id && ElementsRegistry.has(id))
                root.studioDialogElement = id
        }
        onCloseRequested: {
            if (root.studioTool === "bar")
                root.studioTool = ""
        }
    }

    StudioDockDrawer {
        id: dockDrawer

        readonly property real openX: rightDrawerSlot.x
        readonly property real closedX: root.drawerClosedX
        property real slideProgress: root.dockDrawerOpen ? 1 : 0

        Behavior on slideProgress { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        objectName: "studioDockDrawer"
        z: 5
        width: rightDrawerSlot.width
        height: rightDrawerSlot.height
        y: rightDrawerSlot.y
        x: Math.round(closedX + (openX - closedX) * slideProgress)
        opacity: slideProgress > 0.01 ? Math.min(1, slideProgress * 1.4) : 0
        visible: root.dockDrawerOpen || slideProgress > 0.001

        strings: root.strings
        dock: root.effectiveDockObj
        busy: root.busy

        onPrefChanged: function (key, value) { root.choosePref(key, value) }
        onCloseRequested: {
            if (root.studioTool === "dock")
                root.studioTool = ""
        }
    }

    StudioStyleDrawer {
        id: styleDrawer

        readonly property real openX: rightDrawerSlot.x
        readonly property real closedX: root.drawerClosedX
        property real slideProgress: root.styleDrawerOpen ? 1 : 0

        Behavior on slideProgress { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        objectName: "studioStyleDrawer"
        z: 5
        width: rightDrawerSlot.width
        height: rightDrawerSlot.height
        y: rightDrawerSlot.y
        x: Math.round(closedX + (openX - closedX) * slideProgress)
        opacity: slideProgress > 0.01 ? Math.min(1, slideProgress * 1.4) : 0
        visible: root.styleDrawerOpen || slideProgress > 0.001

        strings: root.strings
        prefs: root.drawerPrefs
        cacheDir: root.cacheDir
        surface: root.activeSurface
        busy: root.busy
        lastPresetBackup: root.lastPresetBackup
        lastPresetName: root.lastPresetName

        onPrefChanged: function (key, value) { root.choosePref(key, value) }
        onWallpaperPicked: function (path) { root.wallpaperPicked(path) }
        onLockscreenWallpaperPicked: function (path) {
            root.choosePref("lockscreenWallpaper", path)
            root.lockscreenWallpaperPicked(path)
        }
        onPresetApplied: function (preset) {
            root.lastPresetBackup = Presets.capture(root.prefs || ({}))
            root.lastPresetName = preset && preset.name
                                  ? preset.name
                                  : (preset && preset.nameKey ? root.t(preset.nameKey) : "")
            root.presetApplied(preset && preset.values ? preset.values : preset)
        }
        onPresetUndoRequested: {
            if (root.lastPresetBackup === null)
                return
            var backup = root.lastPresetBackup
            root.lastPresetBackup = null
            root.lastPresetName = ""
            root.presetApplied(backup)
        }
        onCloseRequested: {
            if (root.studioTool === "style")
                root.studioTool = ""
        }
    }

    StudioNotifOsdDrawer {
        id: notifOsdDrawer

        readonly property real openX: rightDrawerSlot.x
        readonly property real closedX: root.drawerClosedX
        property real slideProgress: root.notifOsdDrawerOpen ? 1 : 0

        Behavior on slideProgress { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        objectName: "studioNotifOsdDrawer"
        z: 5
        width: rightDrawerSlot.width
        height: rightDrawerSlot.height
        y: rightDrawerSlot.y
        x: Math.round(closedX + (openX - closedX) * slideProgress)
        opacity: slideProgress > 0.01 ? Math.min(1, slideProgress * 1.4) : 0
        visible: root.notifOsdDrawerOpen || slideProgress > 0.001

        strings: root.strings
        prefs: root.drawerPrefs
        mode: root.studioTool === "osd" ? "osd" : "notifications"
        monitorName: root.activeScreenMonitor
        positionsText: root.positionsText
        panelText: root.panelText
        busy: root.busy

        onPrefChanged: function (key, value) { root.choosePref(key, value) }
        onPositionChanged: function (field, value) {
            if (root.activeScreenMonitor === "")
                return
            var patch = {}
            patch[field] = value
            var text = BarView.update(root.positionsText || "{}", root.activeScreenMonitor, patch)
            if (text !== null)
                root.setPositions(text)
        }
        onPanelLayoutChanged: function (text) {
            root.panelText = text
            root.layoutChanged("panel", text)
        }
        onCloseRequested: {
            if (root.studioTool === "notifications" || root.studioTool === "osd")
                root.studioTool = ""
        }
    }

    StudioScreensaverDrawer {
        id: screensaverDrawer

        readonly property real openX: rightDrawerSlot.x
        readonly property real closedX: root.drawerClosedX
        property real slideProgress: root.screensaverDrawerOpen ? 1 : 0

        Behavior on slideProgress { NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic } }

        objectName: "studioScreensaverDrawer"
        z: 5
        width: rightDrawerSlot.width
        height: rightDrawerSlot.height
        y: rightDrawerSlot.y
        x: Math.round(closedX + (openX - closedX) * slideProgress)
        opacity: slideProgress > 0.01 ? Math.min(1, slideProgress * 1.4) : 0
        visible: root.screensaverDrawerOpen || slideProgress > 0.001

        strings: root.strings
        prefs: root.drawerPrefs
        busy: root.busy

        onPrefChanged: function (key, value) { root.choosePref(key, value) }
        onCloseRequested: {
            if (root.studioTool === "screensaver")
                root.studioTool = ""
        }
    }

    // Element settings dialog directly over the Studio
    ElementDialog {
        id: studioElementDialog

        objectName: "studioElementDialog"
        z: 50
        anchors.fill: parent
        elementId: root.tab === "desktop" ? root.studioDialogElement : ""
        strings: root.strings
        colors: ({
            foreground: VitrailTokens.color("foreground", "#e2e2e9"),
            muted: VitrailTokens.color("muted", "#9aa0a6"),
            primary: VitrailTokens.color("primary", "#a8c7fa"),
            surfaceHigh: VitrailTokens.color("surfaceHigh", "#282a2f")
        })
        prefs: root.prefs
        cacheDir: root.cacheDir
        onClosed: {
            root.studioDialogElement = ""
            root.forceActiveFocus()
        }
    }

    StudioConfirmDialog {
        id: confirmDialog

        objectName: "studioConfirmDialog"
        anchors.fill: parent
        z: 95
        open: root.confirmMode !== ""
        mode: root.confirmMode === "cancel" ? "cancel" : "apply"
        strings: root.strings
        onDismissed: {
            root.confirmMode = ""
            root.forceActiveFocus()
        }
        onConfirmed: {
            var action = root.confirmMode
            root.confirmMode = ""
            if (action === "cancel")
                root.cancelled()
            else
                root.finished()
        }
    }

    // --- Layer 5: Global Busy Lock Overlay -----------------------------------
    Item {
        id: globalBusyOverlay

        objectName: "studioGlobalBusy"
        anchors.fill: parent
        z: 100
        visible: root.busy

        Rectangle {
            anchors.fill: parent
            color: VitrailTokens.color("surface", "#111318")
            opacity: 0.45
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
        }

        Rectangle {
            anchors.centerIn: parent
            width: busyPillRow.implicitWidth + 2 * VitrailTokens.gap("lg")
            height: busyPillRow.implicitHeight + 2 * VitrailTokens.gap("md")
            radius: height / 2
            color: VitrailTokens.solid("surfaceHigh", 0.96)
            border.width: 1
            border.color: VitrailTokens.solid("primary", 0.4)

            RowLayout {
                id: busyPillRow

                anchors.centerIn: parent
                spacing: VitrailTokens.gap("sm")

                VitrailBusy {
                    running: root.busy
                    contained: true
                }

                VitrailText {
                    variant: "body"
                    fontWeight: "medium"
                    text: root.strings["appearance.applying"] || "Applying changes..."
                }
            }
        }
    }
}
