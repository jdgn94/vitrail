import Quickshell
import Quickshell.Wayland
import QtQuick
import "../layouts.js" as Layouts
import "../widgets"

// The desktop's widget layer of one monitor. Every placed widget is its own
// small WlrLayer.Bottom window (always strictly above the WlrLayer.Background
// wallpaper, always strictly below all normal tiled/floating windows, bar, dock,
// and overlays). The desktop itself stays transparent and takes no clicks,
// while an interactive widget (the player, the clock widgets, the toggles, the
// notes, the calendar) accepts input only inside its own rect.
//
// The document (bar.ini `desktopLayout`, bar → Editor) stores a point per
// widget from 0 to 1 of the monitor. An empty document draws nothing.
Scope {
    id: root

    required property var screen
    property string monitor: ""
    property string layoutText: ""
    // Whether every monitor shares the document's `shared` list.
    property bool sync: true
    // The bar's fullscreen switch (`hideFullscreen`) may take the widgets away
    // with the bar and the frame.
    property bool hiddenFullscreen: false
    property var strings: ({})
    property string language: "en"
    property string clockFormat: "24h"
    property bool clockAmPm: true
    property string dateFormat: "long"
    property string dateFormatCustom: ""
    property string clockWidgetStyle: "full"
    property string clockAnalogBg: "circle"
    property string clockAnalogHands: "classic"
    property real clockBgOpacity: 1
    property real clockAnalogMargin: 0.5
    property bool clockShowDate: true
    property bool clockShowSeconds: true
    property string clockFont: ""
    property string clockWeight: ""
    property bool clockItalic: false

    property var weather: ({})
    property var resources: ({})
    property var resourcesHistory: null
    property string resourcesUnits: "auto"
    property string netusageUnits: "auto"
    property var timerEngine: null
    property var calendarEvents: []
    property var calendarOptions: ({})

    property var mediaPlayer: null
    property var mediaPlayers: []
    property int mediaIndex: 0
    property string mediaStyle: "disc"
    property var mediaOptions: ({})

    property bool wifiOn: false
    property bool bluetoothOn: false
    property bool bluetoothPresent: false
    property bool micMuted: false
    property bool airplaneOn: false
    property bool dnd: false
    property bool caffeineOn: false
    property bool darkOn: false
    property bool vpnOn: false
    property bool modeActive: false
    property string activeModeName: ""
    property var systemModes: []
    property var activeMode: null
    property string activeModeId: ""
    property string activeModeReason: "none"
    property string manualModeId: ""
    property string notes: ""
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
    property string userName: ""
    // The image widget's picture: the wallpaper the library chose, plus
    // cached image lists for configured folders.
    property string imageSource: ""
    property var imageFolderCache: ({})

    property date now: new Date()

    signal playerChosen(int index)
    signal focusPlayerRequested(string desktopEntry, string identity)
    signal quickToggled(string key)
    signal noteAdded(string note)
    signal noteRemoved(int index)
    signal noteToggled(int index)
    signal completedCleared()
    signal calendarOpenAppRequested()
    signal calendarSyncRequested()
    signal modeToggled(string id)
    signal modeClearManualRequested()
    signal habitToggled(string id)
    signal habitAdded(string label, string icon)
    signal habitRemoved(string id)
    signal countdownAdded(string title, string target, string icon, bool alarm)
    signal countdownRemoved(string id)
    signal worldClockCityAdded(string tz, string label)
    signal worldClockCityRemoved(string tz)
    signal healthRefreshRequested()
    signal updatesRunRequested(var commands)
    signal diskOpenRequested(string mountpoint)
    signal diskMountRequested(string device)
    signal diskUnmountRequested(string device)
    signal diskEjectRequested(string device)
    signal disksRefreshRequested()
    signal marketRefreshRequested()
    signal marketCurrencyRequested(string code)
    signal containerActionRequested(string action, string id)
    signal containersRefreshRequested()
    signal shortcutLaunched(string kind, string target, string label)
    signal shortcutAdded(string kind, string label, string target, string icon)
    signal shortcutRemoved(string id)
    signal shortcutMoved(int fromIndex, int toIndex)
    signal shortcutPickFolderRequested()

    readonly property var document: Layouts.effective(root.layoutText, root.monitor, null, "desktop",
                                                      root.sync)
    readonly property var placed: root.document.widgets
    // `visualizer` renders in shell.qml's WlrLayer.Background window so it stays
    // strictly below every WlrLayer.Bottom widget window.
    readonly property var foregroundPlaced: root.placed.filter(function (w) { return w.id !== "visualizer" })

    // The clock and the calendar tick; the services update on their own.
    Timer {
        interval: 1000
        repeat: true
        running: root.foregroundPlaced.length > 0 && !root.hiddenFullscreen
        onTriggered: root.now = new Date()
    }

    Variants {
        model: root.foregroundPlaced

        delegate: Component {
            PanelWindow {
                id: window

                required property var modelData

                readonly property var widget: Layouts.find(window.modelData.id, "desktop")
                readonly property bool interactive: window.widget ? window.widget.interactive === true : false
                readonly property bool needsKeyboard: window.modelData.id === "notes"
                                                      || window.modelData.id === "greeting"
                                                      || window.modelData.id === "countdown"
                                                      || window.modelData.id === "worldclock"
                                                      || window.modelData.id === "shortcuts"
                readonly property string effectiveMediaIdleMode: (window.modelData.idleMode && window.modelData.idleMode !== "")
                                                                 ? String(window.modelData.idleMode)
                                                                 : ((root.mediaOptions && root.mediaOptions.idleMode)
                                                                    ? String(root.mediaOptions.idleMode) : "show")
                readonly property bool hiddenIdleMedia: window.modelData.id === "media"
                                                        && root.mediaPlayer === null
                                                        && window.effectiveMediaIdleMode === "hide"
                readonly property int measuredWidth: Math.ceil(host.implicitWidth)
                readonly property int measuredHeight: Math.ceil(host.implicitHeight)
                readonly property bool ready: window.measuredWidth > 0 && window.measuredHeight > 0
                readonly property real screenW: root.screen ? root.screen.width : 0
                readonly property real screenH: root.screen ? root.screen.height : 0
                readonly property int marginX: Math.max(0, Math.min(window.screenW - window.measuredWidth,
                                                                    Math.round(window.modelData.x * window.screenW)))
                readonly property int marginY: Math.max(0, Math.min(window.screenH - window.measuredHeight,
                                                                    Math.round(window.modelData.y * window.screenH)))

                screen: root.screen
                visible: root.placed.length > 0 && !root.hiddenFullscreen && !window.hiddenIdleMedia && window.ready
                color: "transparent"
                implicitWidth: Math.max(1, window.measuredWidth)
                implicitHeight: Math.max(1, window.measuredHeight)
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "vitrail-desktop"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.keyboardFocus: window.needsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
                anchors {
                    top: true
                    left: true
                }
                margins.top: window.marginY
                margins.left: window.marginX
                // Only an interactive widget takes the pointer; every other
                // pixel of the background belongs to the desktop.
                mask: Region { item: window.interactive && !window.hiddenIdleMedia ? host : null }

                DesktopWidget {
                    id: host

                    width: window.width
                    height: window.height
                    widgetId: window.modelData.id
                    size: window.modelData.size
                    widgetScale: window.modelData.scale !== undefined ? window.modelData.scale : 1
                    customWidth: window.modelData.w || 0
                    customHeight: window.modelData.h || 0
                    style: window.modelData.style
                    analogBg: window.modelData.analogBg || ""
                    analogHands: window.modelData.analogHands || ""
                    bgOpacity: window.modelData.bgOpacity !== undefined ? window.modelData.bgOpacity : -1
                    edgeMargin: window.modelData.edgeMargin !== undefined ? window.modelData.edgeMargin : -1
                    showDate: window.modelData.showDate !== undefined ? window.modelData.showDate : null
                    showSeconds: window.modelData.showSeconds !== undefined ? window.modelData.showSeconds : null
                    fontFamily: window.modelData.font
                    fontWeight: window.modelData.weight
                    italic: window.modelData.italic
                    strings: root.strings
                    now: root.now
                    language: root.language
                    clockFormat: root.clockFormat
                    clockAmPm: root.clockAmPm
                    dateFormat: root.dateFormat
                    dateFormatCustom: root.dateFormatCustom
                    clockWidgetStyle: root.clockWidgetStyle
                    clockAnalogBg: root.clockAnalogBg
                    clockAnalogHands: root.clockAnalogHands
                    clockBgOpacity: root.clockBgOpacity
                    clockAnalogMargin: root.clockAnalogMargin
                    clockShowDate: root.clockShowDate
                    clockShowSeconds: root.clockShowSeconds
                    clockFont: root.clockFont
                    clockWeight: root.clockWeight
                    clockItalic: root.clockItalic
                    weather: root.weather
                    weatherAdaptiveBackdrop: window.modelData.adaptiveBackdrop !== undefined ? window.modelData.adaptiveBackdrop : null
                    weatherShowDetails: window.modelData.showDetails !== undefined ? window.modelData.showDetails : null
                    readings: root.resources
                    resourcesHistory: root.resourcesHistory
                    resourcesUnits: root.resourcesUnits
                    resourcesMetrics: window.modelData.resourceMetrics !== undefined ? window.modelData.resourceMetrics : null
                    resourcesShowHardware: window.modelData.showHardware !== undefined ? window.modelData.showHardware : null
                    timerEngine: root.timerEngine
                    calendarEvents: root.calendarEvents
                    calendarOptions: root.calendarOptions
                    calendarFirstDay: window.modelData.firstDay || ""
                    calendarShowWeekNumbers: window.modelData.showWeekNumbers !== undefined ? window.modelData.showWeekNumbers : null
                    calendarShowEvents: window.modelData.showEvents !== undefined ? window.modelData.showEvents : null
                    onCalendarOpenAppRequested: root.calendarOpenAppRequested()
                    onCalendarSyncRequested: root.calendarSyncRequested()
                    focusShowPresets: window.modelData.showPresets !== undefined ? window.modelData.showPresets : null
                    focusShowPhase: window.modelData.showPhase !== undefined ? window.modelData.showPhase : null
                    mediaPlayer: root.mediaPlayer
                    mediaPlayers: root.mediaPlayers
                    mediaIndex: root.mediaIndex
                    mediaStyle: root.mediaStyle
                    mediaOptions: root.mediaOptions
                    mediaSliderStyle: window.modelData.sliderStyle || ""
                    mediaAdaptiveColors: window.modelData.adaptiveColors !== undefined ? window.modelData.adaptiveColors : null
                    mediaIdleMode: window.modelData.idleMode || ""
                    mediaShowShuffleLoop: window.modelData.showShuffleLoop !== undefined ? window.modelData.showShuffleLoop : null
                    mediaShowTime: window.modelData.showTime !== undefined ? window.modelData.showTime : null
                    mediaShowAppChip: window.modelData.showAppChip !== undefined ? window.modelData.showAppChip : null
                    mediaShowArtist: window.modelData.showArtist !== undefined ? window.modelData.showArtist : null
                    mediaAnimateArt: window.modelData.animateArt !== undefined ? window.modelData.animateArt : null
                    mediaMarquee: window.modelData.marquee !== undefined ? window.modelData.marquee : null
                    wifiOn: root.wifiOn
                    bluetoothOn: root.bluetoothOn
                    bluetoothPresent: root.bluetoothPresent
                    micMuted: root.micMuted
                    airplaneOn: root.airplaneOn
                    dnd: root.dnd
                    caffeineOn: root.caffeineOn
                    darkOn: root.darkOn
                    vpnOn: root.vpnOn
                    modeActive: root.modeActive
                    activeModeName: root.activeModeName
                    toggleItems: window.modelData.toggleItems !== undefined ? window.modelData.toggleItems : null
                    togglesColumns: window.modelData.columns !== undefined ? window.modelData.columns : -1
                    togglesShowLabels: window.modelData.showLabels !== undefined ? window.modelData.showLabels : null
                    notes: root.notes
                    notesVisibleCount: window.modelData.visibleCount !== undefined ? window.modelData.visibleCount : -1
                    notesShowInput: window.modelData.showInput !== undefined ? window.modelData.showInput : null
                    notesShowCounter: window.modelData.showCounter !== undefined ? window.modelData.showCounter : null
                    notesStickyTone: window.modelData.stickyTone || ""
                    imageSource: root.imageSource
                    imagePhotoPath: window.modelData.photoPath || ""
                    imagePhotoFiles: (window.modelData.photoPath && root.imageFolderCache && root.imageFolderCache[window.modelData.photoPath])
                                     ? root.imageFolderCache[window.modelData.photoPath] : []
                    imageFitMode: window.modelData.fitMode || ""
                    imageRotationSeconds: window.modelData.rotationSeconds !== undefined ? window.modelData.rotationSeconds : 0
                    imageCaption: window.modelData.caption || ""
                    systemModes: root.systemModes
                    activeMode: root.activeMode
                    activeModeId: root.activeModeId
                    activeModeReason: root.activeModeReason
                    manualModeId: root.manualModeId
                    modesColumns: window.modelData.columns !== undefined ? window.modelData.columns : -1
                    modesShowReason: window.modelData.showReason !== undefined ? window.modelData.showReason : null
                    modesShowCaptions: window.modelData.showCaptions !== undefined ? window.modelData.showCaptions : null
                    dailyHabits: root.dailyHabits
                    userName: root.userName
                    greetingDisplayName: window.modelData.displayName || ""
                    greetingShowSummary: window.modelData.showSummary !== undefined ? window.modelData.showSummary : null
                    greetingShowStreak: window.modelData.showStreak !== undefined ? window.modelData.showStreak : null
                    greetingShowWeekDots: window.modelData.showWeekDots !== undefined ? window.modelData.showWeekDots : null
                    countdownEvents: root.countdownEvents
                    countdownShowHours: window.modelData.showHours !== undefined ? window.modelData.showHours : null
                    countdownShowProgress: window.modelData.showProgress !== undefined ? window.modelData.showProgress : null
                    countdownShowDate: window.modelData.showDate !== undefined ? window.modelData.showDate : null
                    worldClockCities: root.worldClockCities
                    worldClockOffsets: root.worldClockOffsets
                    worldClockShowDifference: window.modelData.showDifference !== undefined ? window.modelData.showDifference : null
                    worldClockShowDayNight: window.modelData.showDayNight !== undefined ? window.modelData.showDayNight : null
                    mainBattery: root.mainBattery
                    peripheralsSnapshot: root.peripheralsSnapshot
                    peripheralsHide: root.peripheralsHide
                    peripheralsLow: root.peripheralsLow
                    devicesShowMain: window.modelData.showMain !== undefined ? window.modelData.showMain : null
                    devicesShowDetails: window.modelData.showDetails !== undefined ? window.modelData.showDetails : null
                    healthSnapshot: root.healthSnapshot
                    healthFailed: root.healthFailed
                    updatesSnapshot: root.updatesSnapshot
                    healthShowUpdates: window.modelData.showUpdates !== undefined ? window.modelData.showUpdates : null
                    healthShowUptime: window.modelData.showUptime !== undefined ? window.modelData.showUptime : null
                    healthShowProblems: window.modelData.showProblems !== undefined ? window.modelData.showProblems : null
                    netusageUnits: root.netusageUnits
                    netusageShowInterface: window.modelData.showInterface !== undefined ? window.modelData.showInterface : null
                    netusageShowToday: window.modelData.showToday !== undefined ? window.modelData.showToday : null
                    netusageShowVpn: window.modelData.showVpn !== undefined ? window.modelData.showVpn : null
                    disksSnapshot: root.disksSnapshot
                    disksIgnore: root.disksIgnore
                    disksShowRoot: window.modelData.showRoot !== undefined ? window.modelData.showRoot : null
                    disksShowUnmounted: window.modelData.showUnmounted !== undefined ? window.modelData.showUnmounted : null
                    disksShowActions: window.modelData.showActions !== undefined ? window.modelData.showActions : null
                    marketSnapshot: root.marketSnapshot
                    marketSymbols: root.marketSymbols
                    marketCurrency: root.marketCurrency
                    marketShowSparkline: window.modelData.showSparkline !== undefined ? window.modelData.showSparkline : null
                    marketShowChange: window.modelData.showChange !== undefined ? window.modelData.showChange : null
                    containersSnapshot: root.containersSnapshot
                    containersPinned: root.containersPinned
                    containersRunningOnly: window.modelData.runningOnly !== undefined ? window.modelData.runningOnly : null
                    containersShowActions: window.modelData.showActions !== undefined ? window.modelData.showActions : null
                    shortcutsText: root.shortcutsText
                    shortcutIcons: root.shortcutIcons
                    availableApps: root.availableApps
                    shortcutsColumns: window.modelData.columns !== undefined ? window.modelData.columns : -1
                    shortcutsShowLabels: window.modelData.showLabels !== undefined ? window.modelData.showLabels : null
                    shortcutsShowTitle: window.modelData.showTitle !== undefined ? window.modelData.showTitle : null
                    onPlayerChosen: function (index) { root.playerChosen(index) }
                    onFocusPlayerRequested: function (entry, ident) { root.focusPlayerRequested(entry, ident) }
                    onQuickToggled: function (key) { root.quickToggled(key) }
                    onNoteAdded: function (note) { root.noteAdded(note) }
                    onNoteRemoved: function (index) { root.noteRemoved(index) }
                    onNoteToggled: function (index) { root.noteToggled(index) }
                    onCompletedCleared: root.completedCleared()
                    onModeToggled: function (id) { root.modeToggled(id) }
                    onModeClearManualRequested: root.modeClearManualRequested()
                    onHabitToggled: function (id) { root.habitToggled(id) }
                    onHabitAdded: function (label, icon) { root.habitAdded(label, icon) }
                    onHabitRemoved: function (id) { root.habitRemoved(id) }
                    onCountdownAdded: function (title, target, icon, alarm) { root.countdownAdded(title, target, icon, alarm) }
                    onCountdownRemoved: function (id) { root.countdownRemoved(id) }
                    onWorldClockCityAdded: function (tz, label) { root.worldClockCityAdded(tz, label) }
                    onWorldClockCityRemoved: function (tz) { root.worldClockCityRemoved(tz) }
                    onHealthRefreshRequested: root.healthRefreshRequested()
                    onUpdatesRunRequested: function (commands) { root.updatesRunRequested(commands) }
                    onDiskOpenRequested: function (mountpoint) { root.diskOpenRequested(mountpoint) }
                    onDiskMountRequested: function (device) { root.diskMountRequested(device) }
                    onDiskUnmountRequested: function (device) { root.diskUnmountRequested(device) }
                    onDiskEjectRequested: function (device) { root.diskEjectRequested(device) }
                    onDisksRefreshRequested: root.disksRefreshRequested()
                    onMarketRefreshRequested: root.marketRefreshRequested()
                    onMarketCurrencyRequested: function (code) { root.marketCurrencyRequested(code) }
                    onContainerActionRequested: function (action, id) { root.containerActionRequested(action, id) }
                    onContainersRefreshRequested: root.containersRefreshRequested()
                    onShortcutLaunched: function (kind, target, label) { root.shortcutLaunched(kind, target, label) }
                    onShortcutAdded: function (kind, label, target, icon) { root.shortcutAdded(kind, label, target, icon) }
                    onShortcutRemoved: function (id) { root.shortcutRemoved(id) }
                    onShortcutMoved: function (fromIndex, toIndex) { root.shortcutMoved(fromIndex, toIndex) }
                    onShortcutPickFolderRequested: root.shortcutPickFolderRequested()
                }
            }
        }
    }
}
