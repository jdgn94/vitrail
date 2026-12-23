import QtQuick
import "../kit"
import "../kit/clock.js" as Clock
import "../calendar/calendar.js" as Calendar
import "../greeting/greeting.js" as Greeting
import "../widgets.js" as Registry

// One widget of the desktop, chosen by id from the shared registry
// (bar/widgets.js). The desktop document says where it goes, its size and its
// style (bar/layouts.js); this host resolves those to the same components the
// dashboard and the panel use.
Item {
    id: root

    property string widgetId: ""
    property string size: "md"
    property real widgetScale: 1
    property real customWidth: 0
    property real customHeight: 0
    property string style: ""
    property string analogBg: ""
    property string analogHands: ""
    property real bgOpacity: -1
    property real edgeMargin: -1
    property var showDate: null
    property var showSeconds: null
    // The widget's own typography (bar/layouts.js): a family ("" inherits the
    // shell's), a weight ("" inherits the variant's) and italic.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property var strings: ({})

    // The clock and the calendar.
    property date now: new Date()
    property date month: new Date()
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

    // The calendar.
    property var calendarEvents: []
    property var calendarOptions: ({})
    property string calendarFirstDay: ""
    property var calendarShowWeekNumbers: null
    property var calendarShowEvents: null
    property bool calendarFramed: true
    property bool calendarInteractive: true

    // The services.
    property var weather: ({})
    property var weatherAdaptiveBackdrop: null
    property var weatherShowDetails: null
    property bool weatherMonochrome: false
    property var readings: ({})
    property var resourcesHistory: null
    property string resourcesUnits: "auto"
    property var resourcesMetrics: null
    property var resourcesShowHardware: null

    // The clock widgets' engine and options.
    property var timerEngine: null
    property var focusShowPresets: null
    property var focusShowPhase: null

    // The player.
    property var mediaPlayer: null
    property var mediaPlayers: []
    property int mediaIndex: 0
    property string mediaStyle: "disc"
    property var mediaOptions: ({})
    property bool mediaFramed: true
    property bool mediaAllowIdleHide: true
    property string mediaSliderStyle: ""
    property var mediaAdaptiveColors: null
    property string mediaIdleMode: ""
    property var mediaShowShuffleLoop: null
    property var mediaShowTime: null
    property var mediaShowAppChip: null
    property var mediaShowArtist: null
    property var mediaAnimateArt: null
    property var mediaMarquee: null

    // The quick toggles and the notes.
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
    property var toggleItems: null
    property int togglesColumns: -1
    property var togglesShowLabels: null
    property string notes: ""
    property int notesVisibleCount: -1
    property var notesShowInput: null
    property var notesShowCounter: null
    property string notesStickyTone: ""
    // The picture the image widget shows: the monitor's wallpaper from the
    // library or a custom photo/folder slideshow.
    property string imageSource: ""
    property string imagePhotoPath: ""
    property var imagePhotoFiles: []
    property string imageFitMode: ""
    property int imageRotationSeconds: 0
    property string imageCaption: ""
    property bool imageInteractive: true

    // System modes.
    property var systemModes: []
    property var activeMode: null
    property string activeModeId: ""
    property string activeModeReason: "none"
    property string manualModeId: ""
    property int modesColumns: -1
    property var modesShowReason: null
    property var modesShowCaptions: null

    // Greeting & habits.
    property string dailyHabits: ""
    property string userName: ""
    property string greetingDisplayName: ""
    property var greetingShowSummary: null
    property var greetingShowStreak: null
    property var greetingShowWeekDots: null
    property bool privacyMasked: false

    // Countdown.
    property string countdownEvents: ""
    property var countdownShowHours: null
    property var countdownShowProgress: null
    property var countdownShowDate: null
    property bool countdownInteractive: true

    // World clock.
    property string worldClockCities: ""
    property var worldClockOffsets: ({})
    property var worldClockShowDifference: null
    property var worldClockShowDayNight: null
    property bool worldClockInteractive: true

    // Battery & peripherals.
    property var mainBattery: ({})
    property var peripheralsSnapshot: ({})
    property string peripheralsHide: ""
    property int peripheralsLow: 20
    property var devicesShowMain: null
    property var devicesShowDetails: null
    property bool devicesMonochrome: false

    // Health & updates.
    property var healthSnapshot: ({})
    property var healthFailed: []
    property var updatesSnapshot: ({})
    property var healthShowUpdates: null
    property var healthShowUptime: null
    property var healthShowProblems: null
    property bool healthInteractive: true

    // Network usage.
    property string netusageUnits: "auto"
    property var netusageShowInterface: null
    property var netusageShowToday: null
    property var netusageShowVpn: null

    // Disks & storage.
    property var disksSnapshot: ({})
    property string disksIgnore: ""
    property var disksShowRoot: null
    property var disksShowUnmounted: null
    property var disksShowActions: null
    property bool disksInteractive: true

    // Market & crypto.
    property var marketSnapshot: ({})
    property string marketSymbols: ""
    property string marketCurrency: "eur"
    property var marketShowSparkline: null
    property var marketShowChange: null
    property bool marketInteractive: true

    // Containers.
    property var containersSnapshot: ({})
    property string containersPinned: ""
    property var containersRunningOnly: null
    property var containersShowActions: null
    property bool containersInteractive: true

    // Quick-launch shortcuts.
    property string shortcutsText: ""
    property var shortcutIcons: ({})
    property var availableApps: []
    property int shortcutsColumns: -1
    property var shortcutsShowLabels: null
    property var shortcutsShowTitle: null
    property bool shortcutsInteractive: true

    // Owner / contact message (Lockscreen & AOD exclusive L1).
    property string ownerText: ""
    property string ownerIcon: "info"
    property bool ownerMonochrome: false
    property bool ownerPreviewSample: false

    // Battery charging status (Lockscreen & AOD exclusive L2).
    property var chargingOnlyWhenCharging: null
    property var chargingShowEta: null
    property bool chargingMonochrome: false
    property bool chargingPreviewSample: false

    // Lock status chips (Lockscreen & AOD exclusive L3).
    property bool lockStatusCapsLock: false
    property string lockStatusKeyboardLayout: "en"
    property string lockStatusNetworkKind: "wifi"
    property bool lockStatusVpnOn: false
    property string lockStatusActiveModeName: ""
    property var lockStatusPrivacySnapshot: ({})
    property var lockStatusItems: []
    property var lockStatusShowInactive: null
    property bool lockStatusMonochrome: false
    property bool lockStatusPreviewSample: false

    // At a Glance summary (Lockscreen & AOD exclusive L4).
    property var glanceShowDate: null
    property var glanceShowWeather: null
    property var glanceShowEvent: null
    property bool glanceMonochrome: false
    property bool glancePreviewSample: false

    // Live activity capsule (Lockscreen & AOD exclusive L5).
    property bool liveRecording: false
    property real liveRecordStarted: 0
    property var liveDownloadsSnapshot: ({})
    property var liveShowRecording: null
    property var liveShowTimers: null
    property var liveShowDownloads: null
    property bool liveMonochrome: false
    property bool livePreviewSample: false

    // Lockscreen & AOD notifications (Lockscreen & AOD exclusive L6).
    property var lockNotifRows: []
    property string lockNotifContentMode: "minimal"
    property string lockNotifImportantMode: "full"
    property var lockNotifOnlyImportant: null
    property var lockNotifGroupByApp: null
    property int lockNotifMaxItems: 3
    property var lockNotifShowBody: null
    property var lockNotifShowDismiss: null
    property bool lockNotifMonochrome: false
    property bool lockNotifPreviewSample: false

    signal lockNotifDismissRequested(string nid)
    signal lockNotifClearGroupRequested(string groupKey)

    // Audio visualizer.
    property var visualiserValues: []
    property bool audioPlaying: false
    property real visualizerRotation: 0
    property var visualizerAdaptiveTint: null
    property color visualizerAccentTint: "transparent"
    property var visualizerHideOnSilence: null
    property string visualizerPlacement: ""
    property string visualizerColorMode: ""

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

    // The desktop document gives a point, a size, a scale and a style; the
    // widget's natural height comes from its content and its base width from
    // the registry (bar/widgets.js), the same number the editor canvas uses.
    readonly property real effectiveScale: Math.max(0.5, Math.min(2.5,
        Number(root.widgetScale) > 0 ? Number(root.widgetScale)
                                     : (root.size === "sm" ? 0.85 : (root.size === "lg" ? 1.25 : 1))))
    readonly property bool isAnalogClock: root.widgetId === "clock"
                                          && Clock.isAnalog(root.style !== "" ? root.style : root.clockWidgetStyle)
    readonly property bool isCustomVisualizer: root.widgetId === "visualizer"
                                               && (root.customWidth > 0 || root.customHeight > 0)
    readonly property real baseWidth: Registry.widthOf(root.widgetId, "md")
    readonly property real contentScale: (root.isAnalogClock || root.isCustomVisualizer) ? 1 : root.effectiveScale
    readonly property real analogDialSize: {
        if (!root.isAnalogClock)
            return 0
        if (root.customWidth > 0 && root.customHeight > 0)
            return Math.round(Math.min(root.customWidth, root.customHeight))
        if (root.customWidth > 0)
            return Math.round(root.customWidth)
        if (root.customHeight > 0)
            return Math.round(root.customHeight)
        return Math.round(VitrailTokens.clock.dial.md * root.effectiveScale)
    }
    readonly property real preferredWidth: root.customWidth > 0
                                           ? Math.round(root.customWidth)
                                           : (root.isAnalogClock
                                              ? root.analogDialSize
                                              : Math.ceil(root.baseWidth * root.contentScale))
    // The player, the toggles and the notes are the panel's own widgets; their
    // file pulls in the shell's services, so only those ids load it.
    readonly property bool panelBacked: root.widgetId === "media"
                                         || root.widgetId === "toggles"
                                         || root.widgetId === "notes"

    implicitWidth: root.customWidth > 0
                   ? Math.round(root.customWidth)
                   : Math.ceil(Math.max(root.isAnalogClock ? 0 : root.baseWidth,
                                        loader.implicitWidth,
                                        panelLoader.implicitWidth) * root.contentScale)
    implicitHeight: root.customHeight > 0
                    ? Math.round(root.customHeight)
                    : Math.ceil(Math.max(loader.implicitHeight,
                                         panelLoader.implicitHeight) * root.contentScale)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Loader {
        id: loader

        width: (root.width > 1 ? root.width : root.preferredWidth) / root.contentScale
        height: root.height / root.contentScale
        scale: root.contentScale
        transformOrigin: Item.TopLeft
        sourceComponent: root.panelBacked ? null
                       : root.widgetId === "clock" ? clockWidget
                       : root.widgetId === "calendar" ? calendarWidget
                       : root.widgetId === "weather" ? weatherWidget
                       : root.widgetId === "resources" ? resourcesWidget
                       : root.widgetId === "pomodoro" ? pomodoroWidget
                       : root.widgetId === "timer" ? timerWidget
                       : Registry.isImage(root.widgetId) ? imageWidget
                       : root.widgetId === "modes" ? modesWidget
                       : root.widgetId === "greeting" ? greetingWidget
                       : root.widgetId === "countdown" ? countdownWidget
                       : root.widgetId === "worldclock" ? worldClockWidget
                       : root.widgetId === "devices" ? devicesWidget
                       : root.widgetId === "health" ? healthWidget
                       : root.widgetId === "netusage" ? netusageWidget
                       : root.widgetId === "disks" ? disksWidget
                       : root.widgetId === "market" ? marketWidget
                       : root.widgetId === "containers" ? containersWidget
                       : root.widgetId === "shortcuts" ? shortcutsWidget
                       : root.widgetId === "ownerInfo" ? ownerInfoWidget
                       : root.widgetId === "charging" ? chargingWidget
                       : root.widgetId === "lockStatus" ? lockStatusWidget
                       : root.widgetId === "glance" ? glanceWidget
                       : root.widgetId === "liveActivity" ? liveActivityWidget
                       : root.widgetId === "lockNotifications" ? lockNotificationsWidget
                       : root.widgetId === "visualizer" ? visualizerWidget
                       : null
    }

    Loader {
        id: panelLoader

        width: (root.width > 1 ? root.width : root.preferredWidth) / root.contentScale
        height: root.height / root.contentScale
        scale: root.contentScale
        transformOrigin: Item.TopLeft
        active: root.panelBacked
        source: root.panelBacked ? "DesktopPanelWidget.qml" : ""
        onLoaded: item.host = root
    }

    Component {
        id: clockWidget

        DashboardClock {
            width: loader.width
            height: loader.height
            now: root.now
            language: root.language
            size: "md"
            dialDiameter: root.analogDialSize
            variant: root.style
            defaultStyle: root.clockWidgetStyle
            timeFormat: root.clockFormat
            showAmPm: root.clockAmPm
            dateFormat: root.dateFormat
            dateFormatCustom: root.dateFormatCustom
            analogBackground: root.analogBg !== "" ? root.analogBg : root.clockAnalogBg
            analogHands: root.analogHands !== "" ? root.analogHands : root.clockAnalogHands
            backgroundOpacity: root.bgOpacity >= 0 ? root.bgOpacity : root.clockBgOpacity
            edgeMargin: root.edgeMargin >= 0 ? root.edgeMargin : root.clockAnalogMargin
            showDate: root.showDate === true || root.showDate === false ? root.showDate : root.clockShowDate
            showSeconds: root.showSeconds === true || root.showSeconds === false ? root.showSeconds : root.clockShowSeconds
            fontFamily: root.fontFamily !== "" ? root.fontFamily : root.clockFont
            fontWeight: root.fontWeight !== "" ? root.fontWeight : root.clockWeight
            italic: root.italic || root.clockItalic
        }
    }

    Component {
        id: calendarWidget

        DashboardCalendar {
            width: loader.width
            height: loader.height
            now: root.now
            shown: root.month
            language: root.language
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
            todayText: root.t("clock.today")
            strings: root.strings
            events: root.calendarEvents
            firstDay: root.calendarFirstDay !== ""
                      ? root.calendarFirstDay
                      : ((root.calendarOptions && root.calendarOptions.firstDay) || "monday")
            showWeekNumbers: root.calendarShowWeekNumbers === true || root.calendarShowWeekNumbers === false
                             ? root.calendarShowWeekNumbers
                             : !!(root.calendarOptions && root.calendarOptions.weekNumbers)
            showEvents: root.calendarShowEvents !== false
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            framed: root.calendarFramed
            interactive: root.calendarInteractive
            onPageRequested: function (step) {
                root.month = new Date(root.month.getFullYear(), root.month.getMonth() + step, 1)
            }
            onTodayRequested: root.month = new Date()
            onOpenAppRequested: root.calendarOpenAppRequested()
            onSyncRequested: root.calendarSyncRequested()
        }
    }

    Component {
        id: weatherWidget

        DashboardWeather {
            width: loader.width
            height: loader.height
            now: root.now
            weather: root.weather
            strings: root.strings
            language: root.language
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            adaptiveBackdrop: root.weatherAdaptiveBackdrop !== false
            showDetails: root.weatherShowDetails !== false
            monochrome: root.weatherMonochrome
        }
    }

    Component {
        id: resourcesWidget

        DashboardResources {
            width: loader.width
            height: loader.height
            readings: root.readings
            history: root.resourcesHistory
            units: root.resourcesUnits
            strings: root.strings
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            metricsFilter: root.resourcesMetrics
            showHardware: root.resourcesShowHardware !== false
            framed: true
        }
    }

    Component {
        id: pomodoroWidget

        DashboardFocus {
            width: loader.width
            height: loader.height
            engine: root.timerEngine
            kind: "pomodoro"
            strings: root.strings
            now: root.now.getTime()
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showPresets: root.focusShowPresets !== false
            showPhase: root.focusShowPhase !== false
        }
    }

    Component {
        id: timerWidget

        DashboardFocus {
            width: loader.width
            height: loader.height
            engine: root.timerEngine
            kind: "timer"
            strings: root.strings
            now: root.now.getTime()
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showPresets: root.focusShowPresets !== false
            showPhase: root.focusShowPhase !== false
        }
    }

    Component {
        id: imageWidget

        DesktopImage {
            width: loader.width
            height: loader.height
            source: root.imageSource
            photoPath: root.imagePhotoPath
            photoFiles: root.imagePhotoFiles
            fitMode: root.imageFitMode
            rotationSeconds: root.imageRotationSeconds
            caption: root.imageCaption
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            interactive: root.imageInteractive
            size: root.size
            variant: root.style
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            strings: root.strings
        }
    }

    Component {
        id: modesWidget

        DesktopModes {
            width: loader.width
            height: loader.height
            modes: root.systemModes
            activeMode: root.activeMode
            activeId: root.activeModeId
            reason: root.activeModeReason
            manualId: root.manualModeId
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            columns: root.modesColumns
            showReason: root.modesShowReason !== false
            showCaptions: root.modesShowCaptions !== false
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onModeToggled: function (id) { root.modeToggled(id) }
            onClearManualRequested: root.modeClearManualRequested()
        }
    }

    Component {
        id: greetingWidget

        DesktopGreeting {
            width: loader.width
            height: loader.height
            now: root.now
            language: root.language
            userName: root.userName
            displayName: root.greetingDisplayName
            habitsData: root.dailyHabits
            weather: root.weather
            eventsCount: Calendar.eventsForDate(root.calendarEvents, Greeting.isoDate(root.now)).length
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showSummary: root.greetingShowSummary !== false
            showStreak: root.greetingShowStreak !== false
            showWeekDots: root.greetingShowWeekDots !== false
            privacyMasked: root.privacyMasked
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onHabitToggled: function (id) { root.habitToggled(id) }
            onHabitAdded: function (label, icon) { root.habitAdded(label, icon) }
            onHabitRemoved: function (id) { root.habitRemoved(id) }
        }
    }

    Component {
        id: countdownWidget

        DesktopCountdown {
            width: loader.width
            height: loader.height
            now: root.now
            language: root.language
            eventsData: root.countdownEvents
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showHours: root.countdownShowHours !== false
            showProgress: root.countdownShowProgress !== false
            showDate: root.countdownShowDate !== false
            firstDay: root.calendarFirstDay !== ""
                      ? root.calendarFirstDay
                      : ((root.calendarOptions && root.calendarOptions.firstDay) || "monday")
            privacyMasked: root.privacyMasked
            interactive: root.countdownInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onEventAdded: function (title, target, icon, alarm) { root.countdownAdded(title, target, icon, alarm) }
            onEventRemoved: function (id) { root.countdownRemoved(id) }
        }
    }

    Component {
        id: worldClockWidget

        DesktopWorldClock {
            width: loader.width
            height: loader.height
            now: root.now
            citiesData: root.worldClockCities
            zoneOffsets: root.worldClockOffsets
            clockFormat: root.clockFormat
            clockAmPm: root.clockAmPm
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showDifference: root.worldClockShowDifference !== false
            showDayNight: root.worldClockShowDayNight !== false
            showSeconds: root.showSeconds === true
            interactive: root.worldClockInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onCityAdded: function (tz, label) { root.worldClockCityAdded(tz, label) }
            onCityRemoved: function (tz) { root.worldClockCityRemoved(tz) }
        }
    }

    Component {
        id: devicesWidget

        DesktopDevices {
            width: loader.width
            height: loader.height
            mainBattery: root.mainBattery
            peripheralsSnapshot: root.peripheralsSnapshot
            peripheralsHide: root.peripheralsHide
            lowThreshold: root.peripheralsLow
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showMain: root.devicesShowMain !== false
            showDetails: root.devicesShowDetails !== false
            monochrome: root.devicesMonochrome
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: healthWidget

        DesktopHealth {
            width: loader.width
            height: loader.height
            healthSnapshot: root.healthSnapshot
            healthFailed: root.healthFailed
            updatesSnapshot: root.updatesSnapshot
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showUpdates: root.healthShowUpdates !== false
            showUptime: root.healthShowUptime !== false
            showProblems: root.healthShowProblems !== false
            interactive: root.healthInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onRefreshRequested: root.healthRefreshRequested()
            onUpdateAllRequested: function (commands) { root.updatesRunRequested(commands) }
        }
    }

    Component {
        id: netusageWidget

        DesktopNetUsage {
            width: loader.width
            height: loader.height
            snapshot: root.readings
            history: root.resourcesHistory
            units: root.netusageUnits
            vpnOn: root.vpnOn
            now: root.now
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showInterface: root.netusageShowInterface !== false
            showToday: root.netusageShowToday !== false
            showVpn: root.netusageShowVpn !== false
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: disksWidget

        DesktopDisks {
            width: loader.width
            height: loader.height
            rootDisk: root.readings ? (root.readings.disk || ({})) : ({})
            disksSnapshot: root.disksSnapshot
            ignoreText: root.disksIgnore
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showRoot: root.disksShowRoot !== false
            showUnmounted: root.disksShowUnmounted !== false
            showActions: root.disksShowActions !== false
            interactive: root.disksInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onOpenRequested: function (mountpoint) { root.diskOpenRequested(mountpoint) }
            onMountRequested: function (device) { root.diskMountRequested(device) }
            onUnmountRequested: function (device) { root.diskUnmountRequested(device) }
            onEjectRequested: function (device) { root.diskEjectRequested(device) }
            onRefreshRequested: root.disksRefreshRequested()
        }
    }

    Component {
        id: marketWidget

        DesktopMarket {
            width: loader.width
            height: loader.height
            snapshot: root.marketSnapshot
            symbols: root.marketSymbols
            currency: root.marketCurrency
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showSparkline: root.marketShowSparkline !== false
            showChange: root.marketShowChange !== false
            interactive: root.marketInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onRefreshRequested: root.marketRefreshRequested()
            onCurrencyRequested: function (code) { root.marketCurrencyRequested(code) }
        }
    }

    Component {
        id: containersWidget

        DesktopContainers {
            width: loader.width
            height: loader.height
            snapshot: root.containersSnapshot
            pinnedText: root.containersPinned
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            runningOnly: root.containersRunningOnly === true
            showActions: root.containersShowActions !== false
            interactive: root.containersInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onActionRequested: function (action, id) { root.containerActionRequested(action, id) }
            onRefreshRequested: root.containersRefreshRequested()
        }
    }

    Component {
        id: shortcutsWidget

        DesktopShortcuts {
            width: loader.width
            height: loader.height
            shortcutsText: root.shortcutsText
            shortcutIcons: root.shortcutIcons
            availableApps: root.availableApps
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            columns: root.shortcutsColumns > 0 ? root.shortcutsColumns : 3
            showLabels: root.shortcutsShowLabels !== false
            showTitle: root.shortcutsShowTitle !== false
            interactive: root.shortcutsInteractive
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onLaunchRequested: function (kind, target, label) { root.shortcutLaunched(kind, target, label) }
            onItemAdded: function (kind, label, target, icon) { root.shortcutAdded(kind, label, target, icon) }
            onItemRemoved: function (id) { root.shortcutRemoved(id) }
            onItemMoved: function (fromIndex, toIndex) { root.shortcutMoved(fromIndex, toIndex) }
            onPickFolderRequested: root.shortcutPickFolderRequested()
        }
    }

    Component {
        id: ownerInfoWidget

        DesktopOwnerInfo {
            width: loader.width
            height: loader.height
            ownerText: root.ownerText
            ownerIcon: root.ownerIcon
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            monochrome: root.ownerMonochrome
            previewSample: root.ownerPreviewSample
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: chargingWidget

        DesktopCharging {
            width: loader.width
            height: loader.height
            mainBattery: root.mainBattery
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            onlyWhenCharging: root.chargingOnlyWhenCharging === true
            showEta: root.chargingShowEta !== false
            monochrome: root.chargingMonochrome
            previewSample: root.chargingPreviewSample
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: lockStatusWidget

        DesktopLockStatus {
            width: loader.width
            height: loader.height
            capsLock: root.lockStatusCapsLock
            keyboardLayout: root.lockStatusKeyboardLayout
            networkKind: root.lockStatusNetworkKind
            vpnOn: root.lockStatusVpnOn
            activeModeName: root.lockStatusActiveModeName
            privacySnapshot: root.lockStatusPrivacySnapshot
            statusItems: root.lockStatusItems
            showInactive: root.lockStatusShowInactive === true
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            monochrome: root.lockStatusMonochrome
            previewSample: root.lockStatusPreviewSample
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: glanceWidget

        DesktopGlance {
            width: loader.width
            height: loader.height
            now: root.now
            language: root.language
            weather: root.weather
            calendarEvents: root.calendarEvents
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showDate: root.glanceShowDate !== false
            showWeather: root.glanceShowWeather !== false
            showEvent: root.glanceShowEvent !== false
            privacyMasked: root.privacyMasked
            monochrome: root.glanceMonochrome
            previewSample: root.glancePreviewSample
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: liveActivityWidget

        DesktopLiveActivity {
            width: loader.width
            height: loader.height
            now: root.now
            recording: root.liveRecording
            recordStarted: root.liveRecordStarted
            timerEngine: root.timerEngine
            downloadsSnapshot: root.liveDownloadsSnapshot
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            showRecording: root.liveShowRecording !== false
            showTimers: root.liveShowTimers !== false
            showDownloads: root.liveShowDownloads !== false
            monochrome: root.liveMonochrome
            previewSample: root.livePreviewSample
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
        }
    }

    Component {
        id: lockNotificationsWidget

        DesktopLockNotifications {
            width: loader.width
            height: loader.height
            now: root.now
            rows: root.lockNotifRows
            strings: root.strings
            size: root.size
            variant: root.style
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            contentMode: root.lockNotifContentMode
            importantMode: root.lockNotifImportantMode
            onlyImportant: root.lockNotifOnlyImportant === true
            groupByApp: root.lockNotifGroupByApp !== false
            maxItems: root.lockNotifMaxItems
            showBody: root.lockNotifShowBody !== false
            showDismiss: root.lockNotifShowDismiss !== false
            privacyMasked: root.privacyMasked
            monochrome: root.lockNotifMonochrome
            previewSample: root.lockNotifPreviewSample
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            onDismissRequested: function (nid) { root.lockNotifDismissRequested(nid) }
            onClearGroupRequested: function (groupKey) { root.lockNotifClearGroupRequested(groupKey) }
        }
    }

    Component {
        id: visualizerWidget

        DesktopVisualizer {
            width: loader.width
            height: loader.height
            values: root.visualiserValues
            audioPlaying: root.audioPlaying
            size: root.size
            variant: root.style
            placement: root.visualizerPlacement !== "" ? root.visualizerPlacement : "free"
            colorMode: root.visualizerColorMode
            edgeThickness: root.customHeight > 0 ? root.customHeight : 110
            bgOpacity: root.bgOpacity >= 0 ? root.bgOpacity : 1.0
            angle: root.visualizerRotation
            adaptiveTint: root.visualizerAdaptiveTint !== false
            accentTint: root.visualizerAccentTint
            hideOnSilence: root.visualizerHideOnSilence !== false
            strings: root.strings
        }
    }
}
