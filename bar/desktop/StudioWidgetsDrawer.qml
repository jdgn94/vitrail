pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../kit/clock.js" as Clock
import "../calendar/calendar.js" as Calendar
import "../layouts.js" as Layouts
import "../lock"
import "../resources/resources.js" as Resources
import "../toggles/toggles.js" as Toggles
import "../shortcuts/shortcuts.js" as Shortcuts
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
    property var mediaOptions: ({})
    property var calendarOptions: ({})
    property real monitorWidth: 1920
    property real monitorHeight: 1080
    property bool busy: false
    property var prefs: ({})
    property string lockscreenFieldStyle: "outline"
    property string lockscreenFieldMask: "shapes"
    property real lockscreenCardOpacity: 1.0
    property string lockscreenFieldPlaceholder: ""
    property bool lockscreenShowUser: true
    property string lockscreenAvatarPath: ""
    property string systemAvatarPath: ""
    property string lockscreenAvatarShape: "circle"
    property string lockscreenAvatarSize: "md"
    property string lockscreenAvatarLayout: "top"
    property bool legacyPickerOpen: false
    property string shortcutsText: ""
    property var shortcutIcons: ({})
    property var availableApps: []
    property string shortcutDraftKind: "app"
    property string shortcutDraftLabel: ""
    property string shortcutDraftTarget: ""
    property string shortcutDraftIcon: ""
    property bool shortcutAppPickerOpen: false
    property string shortcutAppSearch: ""
    property string lastSelectedId: ""

    onSelectionChanged: {
        if (root.selection !== "" && root.selection !== root.lastSelectedId) {
            root.lastSelectedId = root.selection
            scroller.contentY = 0
        } else if (root.selection === "") {
            root.lastSelectedId = ""
        }
    }
    onSelectedEntryChanged: {
        if (root.selectedEntry !== null && root.selectedId !== root.lastSelectedId) {
            root.lastSelectedId = root.selectedId
            scroller.contentY = 0
        } else if (root.selectedEntry === null) {
            root.lastSelectedId = ""
        }
    }
    onShortcutDraftKindChanged: {
        root.shortcutAppPickerOpen = false
        root.shortcutAppSearch = ""
        if (root.shortcutDraftKind !== "app")
            root.shortcutDraftIcon = ""
    }

    signal addWidget(string id, string style)
    signal selectWidget(string id)
    signal removeWidget(string id)
    signal clearAllRequested()
    signal copyDesktopToLockscreenRequested()
    signal setScale(string id, real scale)
    signal setDimensions(string id, real w, real h)
    signal setStyle(string id, string style)
    signal setFont(string id, string font)
    signal setWeight(string id, string weight)
    signal setItalic(string id, bool italic)
    signal setClockOption(string id, var patch)
    signal setWidgetOption(string id, var patch)
    signal lockPrefChanged(string key, var value)
    signal pickImageFolderRequested(string widgetId, string currentPath)
    signal pickUnlockAvatarRequested(string currentPath)
    signal shortcutAdded(string kind, string label, string target, string icon)
    signal shortcutRemoved(string id)
    signal shortcutMoved(int fromIndex, int toIndex)
    signal shortcutPickFolderRequested(string currentPath)
    signal closeRequested()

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

    readonly property string selectedMediaSliderStyle: root.selectedEntry && root.selectedEntry.sliderStyle
                                                       ? String(root.selectedEntry.sliderStyle)
                                                       : ((root.mediaOptions && root.mediaOptions.sliderStyle)
                                                          ? String(root.mediaOptions.sliderStyle) : "wave")
    readonly property bool selectedMediaAdaptiveColors: root.mediaOptBool("adaptiveColors", false)
    readonly property string selectedMediaIdleMode: root.selectedEntry && root.selectedEntry.idleMode
                                                    ? String(root.selectedEntry.idleMode)
                                                    : ((root.mediaOptions && root.mediaOptions.idleMode)
                                                       ? String(root.mediaOptions.idleMode) : "show")
    readonly property real selectedMediaBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && Number(root.selectedEntry.bgOpacity) >= 0
                                                   ? Number(root.selectedEntry.bgOpacity)
                                                   : (root.mediaOptions && root.mediaOptions.bgOpacity !== undefined
                                                      && Number(root.mediaOptions.bgOpacity) >= 0
                                                      ? Number(root.mediaOptions.bgOpacity) : 1)
    readonly property bool selectedMediaShowArtist: root.mediaOptBool("showArtist", true)
    readonly property bool selectedMediaShowTime: root.mediaOptBool("showTime", true)
    readonly property bool selectedMediaShowShuffleLoop: root.mediaOptBool("showShuffleLoop", true)
    readonly property bool selectedMediaShowAppChip: root.mediaOptBool("showAppChip", true)
    readonly property bool selectedMediaAnimateArt: root.mediaOptBool("animateArt", true)
    readonly property bool selectedMediaMarquee: root.mediaOptBool("marquee", true)

    readonly property string selectedNotesEffectiveStyle: root.selectedId === "notes" && root.selectedEntry !== null
                                                          ? (root.selectedStyle !== "" ? root.selectedStyle : "card")
                                                          : "card"
    readonly property real selectedNotesBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && Number(root.selectedEntry.bgOpacity) >= 0
                                                   ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property int selectedNotesVisibleCount: root.selectedEntry
                                                     && root.selectedEntry.visibleCount !== undefined
                                                     && Number(root.selectedEntry.visibleCount) > 0
                                                     ? Number(root.selectedEntry.visibleCount) : 4
    readonly property bool selectedNotesShowInput: !root.selectedEntry || root.selectedEntry.showInput !== false
    readonly property bool selectedNotesShowCounter: !root.selectedEntry || root.selectedEntry.showCounter !== false
    readonly property string selectedNotesStickyTone: root.selectedEntry && root.selectedEntry.stickyTone
                                                     ? String(root.selectedEntry.stickyTone) : "warning"

    readonly property string selectedFocusEffectiveStyle: (root.selectedId === "pomodoro" || root.selectedId === "timer")
                                                          && root.selectedEntry !== null
                                                          ? (root.selectedStyle !== "" ? root.selectedStyle : "card")
                                                          : "card"
    readonly property real selectedFocusBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && Number(root.selectedEntry.bgOpacity) >= 0
                                                   ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedFocusShowPhase: !root.selectedEntry || root.selectedEntry.showPhase !== false
    readonly property bool selectedFocusShowPresets: !root.selectedEntry || root.selectedEntry.showPresets !== false

    readonly property string selectedTogglesEffectiveStyle: root.selectedId === "toggles" && root.selectedEntry !== null
                                                            ? (root.selectedStyle !== "" ? root.selectedStyle : "grid")
                                                            : "grid"
    readonly property real selectedTogglesBgOpacity: root.selectedEntry
                                                     && root.selectedEntry.bgOpacity !== undefined
                                                     && Number(root.selectedEntry.bgOpacity) >= 0
                                                     ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property var selectedTogglesItems: Toggles.cleanItems(
                                                    root.selectedEntry && root.selectedEntry.toggleItems !== undefined
                                                    ? root.selectedEntry.toggleItems : null,
                                                    Toggles.DEFAULT_DESKTOP_ITEMS)
    readonly property int selectedTogglesColumns: root.selectedEntry
                                                 && root.selectedEntry.columns !== undefined
                                                 && Number(root.selectedEntry.columns) >= 2
                                                 && Number(root.selectedEntry.columns) <= 4
                                                 ? Number(root.selectedEntry.columns)
                                                 : (root.selectedTogglesItems.length <= 4 ? 2 : 3)
    readonly property bool selectedTogglesShowLabels: !root.selectedEntry || root.selectedEntry.showLabels !== false

    readonly property string selectedCalendarEffectiveStyle: root.selectedId === "calendar" && root.selectedEntry !== null
                                                             ? Calendar.normalizeStyle(root.selectedStyle)
                                                             : "month"
    readonly property real selectedCalendarBgOpacity: root.selectedEntry
                                                      && root.selectedEntry.bgOpacity !== undefined
                                                      && Number(root.selectedEntry.bgOpacity) >= 0
                                                      ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property string selectedCalendarFirstDay: root.selectedEntry && root.selectedEntry.firstDay
                                                       ? String(root.selectedEntry.firstDay)
                                                       : ((root.calendarOptions && root.calendarOptions.firstDay) || "monday")
    readonly property bool selectedCalendarWeekNumbers: root.selectedEntry
                                                        && (root.selectedEntry.showWeekNumbers === true
                                                            || root.selectedEntry.showWeekNumbers === false)
                                                        ? root.selectedEntry.showWeekNumbers
                                                        : !!(root.calendarOptions && root.calendarOptions.weekNumbers)
    readonly property bool selectedCalendarShowEvents: !root.selectedEntry || root.selectedEntry.showEvents !== false

    readonly property string selectedModesEffectiveStyle: root.selectedId === "modes" && root.selectedEntry !== null
                                                          ? (root.selectedStyle !== "" ? root.selectedStyle : "grid")
                                                          : "grid"
    readonly property real selectedModesBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && Number(root.selectedEntry.bgOpacity) >= 0
                                                   ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property int selectedModesColumns: root.selectedEntry
                                                && root.selectedEntry.columns !== undefined
                                                && (Number(root.selectedEntry.columns) === 2
                                                    || Number(root.selectedEntry.columns) === 3)
                                                ? Number(root.selectedEntry.columns) : 2
    readonly property bool selectedModesShowReason: !root.selectedEntry || root.selectedEntry.showReason !== false
    readonly property bool selectedModesShowCaptions: !root.selectedEntry || root.selectedEntry.showCaptions !== false

    readonly property string selectedGreetingEffectiveStyle: root.selectedId === "greeting" && root.selectedEntry !== null
                                                             ? (root.selectedStyle !== "" ? root.selectedStyle : "combined")
                                                             : "combined"
    readonly property real selectedGreetingBgOpacity: root.selectedEntry
                                                      && root.selectedEntry.bgOpacity !== undefined
                                                      && Number(root.selectedEntry.bgOpacity) >= 0
                                                      ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property string selectedGreetingDisplayName: root.selectedEntry && root.selectedEntry.displayName
                                                          ? String(root.selectedEntry.displayName) : ""
    readonly property bool selectedGreetingShowSummary: !root.selectedEntry || root.selectedEntry.showSummary !== false
    readonly property bool selectedGreetingShowStreak: !root.selectedEntry || root.selectedEntry.showStreak !== false
    readonly property bool selectedGreetingShowWeekDots: !root.selectedEntry || root.selectedEntry.showWeekDots !== false

    readonly property real selectedCountdownBgOpacity: root.selectedEntry
                                                        && root.selectedEntry.bgOpacity !== undefined
                                                        && Number(root.selectedEntry.bgOpacity) >= 0
                                                        ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedCountdownShowHours: !root.selectedEntry || root.selectedEntry.showHours !== false
    readonly property bool selectedCountdownShowProgress: !root.selectedEntry || root.selectedEntry.showProgress !== false
    readonly property bool selectedCountdownShowDate: !root.selectedEntry || root.selectedEntry.showDate !== false

    readonly property real selectedWorldClockBgOpacity: root.selectedEntry
                                                         && root.selectedEntry.bgOpacity !== undefined
                                                         && Number(root.selectedEntry.bgOpacity) >= 0
                                                         ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedWorldClockShowDifference: !root.selectedEntry || root.selectedEntry.showDifference !== false
    readonly property bool selectedWorldClockShowDayNight: !root.selectedEntry || root.selectedEntry.showDayNight !== false
    readonly property bool selectedWorldClockShowSeconds: root.selectedEntry && root.selectedEntry.showSeconds === true

    readonly property string selectedWeatherEffectiveStyle: root.selectedId === "weather" && root.selectedEntry !== null
                                                           ? (root.selectedStyle === "full" || root.selectedStyle === ""
                                                              ? "forecast"
                                                              : (root.selectedStyle === "compact" ? "card" : root.selectedStyle))
                                                           : "forecast"
    readonly property real selectedWeatherBgOpacity: root.selectedEntry
                                                     && root.selectedEntry.bgOpacity !== undefined
                                                     && Number(root.selectedEntry.bgOpacity) >= 0
                                                     ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedWeatherAdaptiveBackdrop: !root.selectedEntry || root.selectedEntry.adaptiveBackdrop !== false
    readonly property bool selectedWeatherShowDetails: !root.selectedEntry || root.selectedEntry.showDetails !== false

    readonly property string selectedResourcesEffectiveStyle: root.selectedId === "resources" && root.selectedEntry !== null
                                                            ? (root.selectedStyle === "full" ? "bars"
                                                               : (root.selectedStyle === "compact" ? "pills"
                                                                  : (root.selectedStyle !== "" ? root.selectedStyle : "mosaic")))
                                                            : "mosaic"
    readonly property real selectedResourcesBgOpacity: root.selectedEntry
                                                       && root.selectedEntry.bgOpacity !== undefined
                                                       && Number(root.selectedEntry.bgOpacity) >= 0
                                                       ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property var selectedResourcesMetrics: Resources.cleanWidgetMetrics(
                                                        root.selectedEntry && root.selectedEntry.resourceMetrics !== undefined
                                                        ? root.selectedEntry.resourceMetrics : null)
    readonly property bool selectedResourcesShowHardware: !root.selectedEntry || root.selectedEntry.showHardware !== false

    readonly property string selectedDevicesEffectiveStyle: root.selectedId === "devices" && root.selectedEntry !== null
                                                          ? (root.selectedStyle !== "" ? root.selectedStyle : "rings")
                                                          : "rings"
    readonly property real selectedDevicesBgOpacity: root.selectedEntry
                                                     && root.selectedEntry.bgOpacity !== undefined
                                                     && Number(root.selectedEntry.bgOpacity) >= 0
                                                     ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedDevicesShowMain: !root.selectedEntry || root.selectedEntry.showMain !== false
    readonly property bool selectedDevicesShowDetails: !root.selectedEntry || root.selectedEntry.showDetails !== false

    readonly property string selectedHealthEffectiveStyle: root.selectedId === "health" && root.selectedEntry !== null
                                                         ? (root.selectedStyle !== "" ? root.selectedStyle : "card")
                                                         : "card"
    readonly property real selectedHealthBgOpacity: root.selectedEntry
                                                    && root.selectedEntry.bgOpacity !== undefined
                                                    && Number(root.selectedEntry.bgOpacity) >= 0
                                                    ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedHealthShowUpdates: !root.selectedEntry || root.selectedEntry.showUpdates !== false
    readonly property bool selectedHealthShowUptime: !root.selectedEntry || root.selectedEntry.showUptime !== false
    readonly property bool selectedHealthShowProblems: !root.selectedEntry || root.selectedEntry.showProblems !== false

    readonly property string selectedNetUsageEffectiveStyle: root.selectedId === "netusage" && root.selectedEntry !== null
                                                           ? (root.selectedStyle !== "" ? root.selectedStyle : "graph")
                                                           : "graph"
    readonly property real selectedNetUsageBgOpacity: root.selectedEntry
                                                      && root.selectedEntry.bgOpacity !== undefined
                                                      && Number(root.selectedEntry.bgOpacity) >= 0
                                                      ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedNetUsageShowInterface: !root.selectedEntry || root.selectedEntry.showInterface !== false
    readonly property bool selectedNetUsageShowToday: !root.selectedEntry || root.selectedEntry.showToday !== false
    readonly property bool selectedNetUsageShowVpn: !root.selectedEntry || root.selectedEntry.showVpn !== false

    readonly property string selectedDisksEffectiveStyle: root.selectedId === "disks" && root.selectedEntry !== null
                                                        ? (root.selectedStyle !== "" ? root.selectedStyle : "bars")
                                                        : "bars"
    readonly property real selectedDisksBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && Number(root.selectedEntry.bgOpacity) >= 0
                                                   ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedDisksShowRoot: !root.selectedEntry || root.selectedEntry.showRoot !== false
    readonly property bool selectedDisksShowUnmounted: !root.selectedEntry || root.selectedEntry.showUnmounted !== false
    readonly property bool selectedDisksShowActions: !root.selectedEntry || root.selectedEntry.showActions !== false

    readonly property string selectedMarketEffectiveStyle: root.selectedId === "market" && root.selectedEntry !== null
                                                         ? (root.selectedStyle !== "" ? root.selectedStyle : "list")
                                                         : "list"
    readonly property real selectedMarketBgOpacity: root.selectedEntry
                                                    && root.selectedEntry.bgOpacity !== undefined
                                                    && Number(root.selectedEntry.bgOpacity) >= 0
                                                    ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedMarketShowSparkline: !root.selectedEntry || root.selectedEntry.showSparkline !== false
    readonly property bool selectedMarketShowChange: !root.selectedEntry || root.selectedEntry.showChange !== false

    readonly property string selectedContainersEffectiveStyle: root.selectedId === "containers" && root.selectedEntry !== null
                                                             ? (root.selectedStyle !== "" ? root.selectedStyle : "list")
                                                             : "list"
    readonly property real selectedContainersBgOpacity: root.selectedEntry
                                                        && root.selectedEntry.bgOpacity !== undefined
                                                        && Number(root.selectedEntry.bgOpacity) >= 0
                                                        ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property bool selectedContainersRunningOnly: !!root.selectedEntry && root.selectedEntry.runningOnly === true
    readonly property bool selectedContainersShowActions: !root.selectedEntry || root.selectedEntry.showActions !== false

    readonly property string selectedShortcutsEffectiveStyle: root.selectedId === "shortcuts" && root.selectedEntry !== null
                                                            ? (root.selectedStyle !== "" ? root.selectedStyle : "grid")
                                                            : "grid"
    readonly property real selectedShortcutsBgOpacity: root.selectedEntry
                                                       && root.selectedEntry.bgOpacity !== undefined
                                                       && Number(root.selectedEntry.bgOpacity) >= 0
                                                       ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property int selectedShortcutsColumns: root.selectedEntry
                                                    && root.selectedEntry.columns !== undefined
                                                    && Number(root.selectedEntry.columns) >= 2
                                                    ? Math.min(4, Math.max(2, Number(root.selectedEntry.columns))) : 3
    readonly property bool selectedShortcutsShowLabels: !root.selectedEntry || root.selectedEntry.showLabels !== false
    readonly property bool selectedShortcutsShowTitle: !root.selectedEntry || root.selectedEntry.showTitle !== false
    readonly property var shortcutItems: Shortcuts.parseItems(root.shortcutsText)

    readonly property string selectedOwnerInfoEffectiveStyle: root.selectedId === "ownerInfo" && root.selectedEntry !== null
                                                            ? (root.selectedStyle !== "" ? root.selectedStyle : "pill")
                                                            : "pill"
    readonly property real selectedOwnerInfoBgOpacity: root.selectedEntry
                                                       && root.selectedEntry.bgOpacity !== undefined
                                                       && Number(root.selectedEntry.bgOpacity) >= 0
                                                       ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property string selectedOwnerInfoText: root.selectedEntry && root.selectedEntry.ownerText
                                                    ? String(root.selectedEntry.ownerText) : ""
    readonly property string selectedOwnerInfoIcon: root.selectedEntry && root.selectedEntry.ownerIcon
                                                    ? String(root.selectedEntry.ownerIcon) : "info"
    readonly property var filteredShortcutApps: Shortcuts.filterApps(root.availableApps, root.shortcutAppSearch, 24)

    function resolveShortcutIconPath(item) {
        if (!item || item.kind !== "app")
            return ""
        if (root.shortcutIcons) {
            var p = root.shortcutIcons[item.target]
            if (typeof p === "string" && p !== "")
                return p
        }
        var raw = String(item.icon || "")
        if (/^(\/|file:|qrc:)/.test(raw))
            return raw
        var apps = Shortcuts.toArray(root.availableApps)
        for (var i = 0; i < apps.length; i++) {
            var app = apps[i]
            if (app && (app.id === item.target || app.name === item.label) && app.iconPath)
                return String(app.iconPath)
        }
        return ""
    }

    function pickShortcutApp(app) {
        if (!app)
            return
        root.shortcutDraftKind = "app"
        root.shortcutDraftLabel = String(app.name || app.id || "")
        root.shortcutDraftTarget = String(app.id || "")
        root.shortcutDraftIcon = String(app.icon || "")
        root.shortcutAppPickerOpen = false
        root.shortcutAppSearch = ""
    }

    readonly property string selectedImageEffectiveStyle: Registry.isImage(root.selectedId) && root.selectedEntry !== null
                                                          ? (root.selectedStyle === "frame" ? "polaroid"
                                                             : (root.selectedStyle === "cover" || root.selectedStyle === "contain" || root.selectedStyle === ""
                                                                ? "rounded" : root.selectedStyle))
                                                          : "rounded"
    readonly property string selectedImagePhotoPath: root.selectedEntry && root.selectedEntry.photoPath
                                                     ? String(root.selectedEntry.photoPath) : ""
    readonly property string selectedImageFitMode: root.selectedEntry && root.selectedEntry.fitMode === "contain"
                                                   ? "contain" : "cover"
    readonly property int selectedImageRotationSeconds: root.selectedEntry
                                                      && root.selectedEntry.rotationSeconds !== undefined
                                                      && Number(root.selectedEntry.rotationSeconds) > 0
                                                      ? Number(root.selectedEntry.rotationSeconds) : 0
    readonly property string selectedImageCaption: root.selectedEntry && root.selectedEntry.caption
                                                   ? String(root.selectedEntry.caption) : ""
    readonly property real selectedImageBgOpacity: root.selectedEntry
                                                   && root.selectedEntry.bgOpacity !== undefined
                                                   && Number(root.selectedEntry.bgOpacity) >= 0
                                                   ? Number(root.selectedEntry.bgOpacity) : 1.0

    readonly property real selectedVisualizerBgOpacity: root.selectedEntry
                                                        && root.selectedEntry.bgOpacity !== undefined
                                                        && Number(root.selectedEntry.bgOpacity) >= 0
                                                        ? Number(root.selectedEntry.bgOpacity) : 1.0
    readonly property string selectedVisualizerPlacement: root.selectedEntry && root.selectedEntry.placement
                                                          && Layouts.VISUALIZER_PLACEMENTS.indexOf(root.selectedEntry.placement) >= 0
                                                          ? String(root.selectedEntry.placement) : "free"
    readonly property bool selectedVisualizerEdgeMode: root.selectedVisualizerPlacement !== "free"
    readonly property string selectedVisualizerColorMode: {
        var raw = root.selectedEntry && root.selectedEntry.colorMode
                  ? String(root.selectedEntry.colorMode) : ""
        if (raw === "frame" || raw === "theme" || raw === "gradient")
            return raw
        return root.selectedVisualizerEdgeMode ? "frame" : "theme"
    }
    readonly property int selectedVisualizerThickness: root.selectedEntry && root.selectedEntry.h > 0
                                                       ? Math.max(36, Math.min(400, Number(root.selectedEntry.h))) : 110
    readonly property int selectedVisualizerRotation: root.selectedEntry
                                                      && root.selectedEntry.rotation !== undefined
                                                      ? Layouts.cleanOptionalAngle(root.selectedEntry.rotation) : 0
    readonly property int selectedVisualizerWidth: root.selectedEntry && root.selectedEntry.w > 0
                                                   ? Number(root.selectedEntry.w) : 520
    readonly property int selectedVisualizerHeight: root.selectedEntry && root.selectedEntry.h > 0
                                                    ? Number(root.selectedEntry.h) : 140
    readonly property bool selectedVisualizerAdaptiveTint: !root.selectedEntry || root.selectedEntry.adaptiveTint !== false
    readonly property bool selectedVisualizerHideOnSilence: !root.selectedEntry || root.selectedEntry.hideOnSilence !== false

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

    function mediaOptBool(field, fallback) {
        if (root.selectedEntry && (root.selectedEntry[field] === true || root.selectedEntry[field] === false))
            return root.selectedEntry[field]
        if (root.mediaOptions && (root.mediaOptions[field] === true || root.mediaOptions[field] === false))
            return root.mediaOptions[field]
        return fallback
    }

    function mediaSliderOptions() {
        return Layouts.MEDIA_SLIDER_STYLES.map(function (k) {
            return { key: k, label: root.t("media.sliderStyle." + k) }
        })
    }

    function mediaIdleOptions() {
        return Layouts.MEDIA_IDLE_MODES.map(function (k) {
            return { key: k, label: root.t("media.idleMode." + k) }
        })
    }

    function notesToneOptions() {
        return Layouts.NOTES_TONES.map(function (k) {
            return { key: k, label: root.t("notes.tone." + k) }
        })
    }

    function visualizerPlacementOptions() {
        return Layouts.VISUALIZER_PLACEMENTS.map(function (k) {
            return { key: k, label: root.t("visualizer.placement." + k) }
        })
    }

    function resourceMetricMeta(key) {
        switch (key) {
        case "cpu": return { icon: "speed", label: root.t("bar.resources.cpu") }
        case "memory": return { icon: "memory", label: root.t("bar.resources.memory") }
        case "gpu": return { icon: "monitoring", label: root.t("bar.resources.gpu") }
        case "network": return { icon: "swap_vert", label: root.t("bar.resources.network") }
        case "disk": return { icon: "storage", label: root.t("bar.resources.disk") }
        default: return { icon: "monitoring", label: key }
        }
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

    function imageCount() {
        var count = 0
        var list = root.placed || []
        for (var i = 0; i < list.length; i++) {
            if (list[i] && Registry.isImage(list[i].id))
                count++
        }
        return count
    }

    function firstPlacedImageId() {
        var list = root.placed || []
        for (var i = 0; i < list.length; i++) {
            if (list[i] && Registry.isImage(list[i].id))
                return list[i].id
        }
        return ""
    }

    function labelOf(id) {
        var widget = Registry.find(id, root.surface)
        var base = widget ? root.t(widget.labelKey) : id
        if (Registry.isImage(id)) {
            var m = /-(\d+)$/.exec(id)
            if (m)
                return base + " " + m[1]
        }
        return base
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
                return { key: family, label: family, fontFamily: family }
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

                // --- Lockscreen Copy from Desktop (one-time) -----------------
                VitrailButton {
                    objectName: "studioWidgetsCopyDesktop"
                    Layout.fillWidth: true
                    visible: root.surface === "lockscreen"
                    variant: "tonal"
                    size: "sm"
                    icon: "content_copy"
                    text: root.t("desktop.edit.lockscreen.copyDesktop")
                    enabled: !root.busy
                    onClicked: root.copyDesktopToLockscreenRequested()
                }

                // --- Selected Widget Inspector -------------------------------
                PopupCard {
                    objectName: "studioWidgetInspector"
                    visible: root.selectedEntry !== null
                    active: true
                    icon: root.selectedMeta ? root.selectedMeta.icon : "widgets"
                    title: root.selectedId !== "" ? root.labelOf(root.selectedId) : ""
                    caption: root.t("desktop.edit.selected")

                    trailing: VitrailButton {
                        objectName: "studioWidgetDeleteBtn"
                        visible: !(root.selectedMeta && root.selectedMeta.locked === true)
                        variant: "text"
                        tone: "error"
                        size: "sm"
                        icon: "delete"
                        enabled: !root.busy && !(root.selectedMeta && root.selectedMeta.locked === true)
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
                        visible: root.selectedId !== "visualizer"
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
                        visible: root.hasCustomDimensions && root.selectedId !== "visualizer"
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

                    // Media-specific controls
                    ColumnLayout {
                        objectName: "studioMediaInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "media"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSelect {
                            objectName: "studioMediaSliderSelect"
                            Layout.fillWidth: true
                            enabled: !root.busy
                            label: root.t("media.sliderStyle")
                            options: root.mediaSliderOptions()
                            current: root.selectedMediaSliderStyle
                            onSelected: (key) => root.setWidgetOption("media", { sliderStyle: key })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("media.idleMode")
                            }

                            VitrailSegmented {
                                objectName: "studioMediaIdleSeg"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 1
                                enabled: !root.busy
                                options: root.mediaIdleOptions()
                                current: root.selectedMediaIdleMode
                                onSelected: (key) => root.setWidgetOption("media", { idleMode: key })
                            }
                        }

                        VitrailSlider {
                            objectName: "studioMediaBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedMediaBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("media", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.adaptiveColors")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaAdaptiveSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaAdaptiveColors
                                onToggled: (value) => root.setWidgetOption("media", { adaptiveColors: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.showArtist")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaShowArtistSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaShowArtist
                                onToggled: (value) => root.setWidgetOption("media", { showArtist: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.showTime")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaShowTimeSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaShowTime
                                onToggled: (value) => root.setWidgetOption("media", { showTime: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.showShuffleLoop")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaShowShuffleSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaShowShuffleLoop
                                onToggled: (value) => root.setWidgetOption("media", { showShuffleLoop: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.showAppChip")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaShowAppChipSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaShowAppChip
                                onToggled: (value) => root.setWidgetOption("media", { showAppChip: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.animateArt")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaAnimateArtSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaAnimateArt
                                onToggled: (value) => root.setWidgetOption("media", { animateArt: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("media.marquee")
                            }

                            VitrailSwitch {
                                objectName: "studioMediaMarqueeSwitch"
                                enabled: !root.busy
                                checked: root.selectedMediaMarquee
                                onToggled: (value) => root.setWidgetOption("media", { marquee: value })
                            }
                        }
                    }

                    // Notes-specific controls
                    ColumnLayout {
                        objectName: "studioNotesInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "notes"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioNotesBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedNotesEffectiveStyle !== "plain"
                                     && root.selectedNotesEffectiveStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedNotesBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("notes", { bgOpacity: Math.round(value) / 100 })
                        }

                        VitrailSlider {
                            objectName: "studioNotesCountSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedNotesEffectiveStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("notes.inspector.visibleCount")
                            from: 1
                            to: 10
                            stepSize: 1
                            value: root.selectedNotesVisibleCount
                            onMoved: (value) => root.setWidgetOption("notes", { visibleCount: Math.round(value) })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.selectedNotesEffectiveStyle === "sticky"
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("notes.inspector.stickyTone")
                            }

                            VitrailSegmented {
                                objectName: "studioNotesToneSeg"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 1
                                enabled: !root.busy
                                options: root.notesToneOptions()
                                current: root.selectedNotesStickyTone
                                onSelected: (key) => root.setWidgetOption("notes", { stickyTone: key })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedNotesEffectiveStyle !== "minimal"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("notes.inspector.showInput")
                            }

                            VitrailSwitch {
                                objectName: "studioNotesShowInputSwitch"
                                enabled: !root.busy
                                checked: root.selectedNotesShowInput
                                onToggled: (value) => root.setWidgetOption("notes", { showInput: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedNotesEffectiveStyle !== "plain"
                                     && root.selectedNotesEffectiveStyle !== "minimal"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("notes.inspector.showCounter")
                            }

                            VitrailSwitch {
                                objectName: "studioNotesShowCounterSwitch"
                                enabled: !root.busy
                                checked: root.selectedNotesShowCounter
                                onToggled: (value) => root.setWidgetOption("notes", { showCounter: value })
                            }
                        }
                    }

                    // Focus-specific controls (pomodoro / timer)
                    ColumnLayout {
                        objectName: "studioFocusInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "pomodoro" || root.selectedId === "timer"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioFocusBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedFocusEffectiveStyle !== "plain"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedFocusBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption(root.selectedId, { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("focus.inspector.showPhase")
                            }

                            VitrailSwitch {
                                objectName: "studioFocusShowPhaseSwitch"
                                enabled: !root.busy
                                checked: root.selectedFocusShowPhase
                                onToggled: (value) => root.setWidgetOption(root.selectedId, { showPhase: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedId === "timer"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("focus.inspector.showPresets")
                            }

                            VitrailSwitch {
                                objectName: "studioFocusShowPresetsSwitch"
                                enabled: !root.busy
                                checked: root.selectedFocusShowPresets
                                onToggled: (value) => root.setWidgetOption(root.selectedId, { showPresets: value })
                            }
                        }
                    }

                    // Toggles-specific controls
                    ColumnLayout {
                        objectName: "studioTogglesInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "toggles"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioTogglesBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedTogglesBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("toggles", { bgOpacity: Math.round(value) / 100 })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.selectedTogglesEffectiveStyle === "grid"
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("toggles.inspector.columns")
                            }

                            VitrailSegmented {
                                objectName: "studioTogglesColumnsSeg"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 1
                                enabled: !root.busy
                                options: [
                                    { key: "2", label: "2" },
                                    { key: "3", label: "3" },
                                    { key: "4", label: "4" }
                                ]
                                current: String(root.selectedTogglesColumns)
                                onSelected: (key) => root.setWidgetOption("toggles", { columns: Number(key) })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedTogglesEffectiveStyle === "grid"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("toggles.inspector.showLabels")
                            }

                            VitrailSwitch {
                                objectName: "studioTogglesShowLabelsSwitch"
                                enabled: !root.busy
                                checked: root.selectedTogglesShowLabels
                                onToggled: (value) => root.setWidgetOption("toggles", { showLabels: value })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("toggles.inspector.items")
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: VitrailTokens.gap("xs")
                                rowSpacing: VitrailTokens.gap("xs")

                                Repeater {
                                    model: Toggles.ALL_ITEMS

                                    delegate: Rectangle {
                                        id: toggleChip

                                        required property string modelData

                                        readonly property var metaInfo: Toggles.meta(toggleChip.modelData)
                                        readonly property bool active: root.selectedTogglesItems.indexOf(toggleChip.modelData) >= 0

                                        objectName: "studioToggleChip-" + toggleChip.modelData
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredWidth: 1
                                        implicitHeight: chipRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                                        radius: Math.round(VitrailTokens.radius * 0.7)
                                        color: toggleChip.active
                                               ? VitrailTokens.solid("primary", chipHover.hovered ? 0.26 : 0.20)
                                               : VitrailTokens.solid("foreground", chipHover.hovered ? 0.10 : 0.05)
                                        border.width: 1
                                        border.color: toggleChip.active
                                                      ? VitrailTokens.solid("primary", 0.45)
                                                      : VitrailTokens.solid("foreground", 0.10)

                                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                        RowLayout {
                                            id: chipRow

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: VitrailTokens.gap("sm")
                                            anchors.rightMargin: VitrailTokens.gap("sm")
                                            spacing: VitrailTokens.gap("xs")

                                            VitrailIcon {
                                                pixelSize: 15
                                                container: false
                                                icon: toggleChip.metaInfo.iconOn
                                                color: toggleChip.active
                                                       ? VitrailTokens.color("primary")
                                                       : VitrailTokens.color("muted")
                                            }

                                            VitrailText {
                                                Layout.fillWidth: true
                                                variant: "label"
                                                elide: Text.ElideRight
                                                color: toggleChip.active
                                                       ? VitrailTokens.color("foreground")
                                                       : VitrailTokens.color("muted")
                                                text: root.t(toggleChip.metaInfo.labelKey)
                                            }
                                        }

                                        HoverHandler {
                                            id: chipHover
                                            enabled: !root.busy
                                            cursorShape: Qt.PointingHandCursor
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: !root.busy
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.setWidgetOption("toggles", {
                                                toggleItems: Toggles.toggleItem(root.selectedTogglesItems, toggleChip.modelData)
                                            })
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Calendar-specific controls
                    ColumnLayout {
                        objectName: "studioCalendarInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "calendar"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioCalendarBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedCalendarEffectiveStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedCalendarBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("calendar", { bgOpacity: Math.round(value) / 100 })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("calendar.firstDay")
                            }

                            VitrailSegmented {
                                objectName: "studioCalendarFirstDaySeg"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 1
                                enabled: !root.busy
                                options: [
                                    { key: "monday", label: root.t("calendar.firstDay.monday") },
                                    { key: "sunday", label: root.t("calendar.firstDay.sunday") }
                                ]
                                current: root.selectedCalendarFirstDay
                                onSelected: (key) => root.setWidgetOption("calendar", { firstDay: key })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedCalendarEffectiveStyle === "month"
                                     || root.selectedCalendarEffectiveStyle === "minimal"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("calendar.weekNumbers")
                            }

                            VitrailSwitch {
                                objectName: "studioCalendarWeekNumbersSwitch"
                                enabled: !root.busy
                                checked: root.selectedCalendarWeekNumbers
                                onToggled: (value) => root.setWidgetOption("calendar", { showWeekNumbers: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedCalendarEffectiveStyle !== "minimal"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("calendar.showEvents")
                            }

                            VitrailSwitch {
                                objectName: "studioCalendarShowEventsSwitch"
                                enabled: !root.busy
                                checked: root.selectedCalendarShowEvents
                                onToggled: (value) => root.setWidgetOption("calendar", { showEvents: value })
                            }
                        }
                    }

                    // Modes-specific controls
                    ColumnLayout {
                        objectName: "studioModesInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "modes"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioModesBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedModesBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("modes", { bgOpacity: Math.round(value) / 100 })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.selectedModesEffectiveStyle === "grid"
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("modes.inspector.columns")
                            }

                            VitrailSegmented {
                                objectName: "studioModesColumnsSeg"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 1
                                enabled: !root.busy
                                options: [
                                    { key: "2", label: "2" },
                                    { key: "3", label: "3" }
                                ]
                                current: String(root.selectedModesColumns)
                                onSelected: (key) => root.setWidgetOption("modes", { columns: Number(key) })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedModesEffectiveStyle !== "compact"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("modes.inspector.showReason")
                            }

                            VitrailSwitch {
                                objectName: "studioModesShowReasonSwitch"
                                enabled: !root.busy
                                checked: root.selectedModesShowReason
                                onToggled: (value) => root.setWidgetOption("modes", { showReason: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedModesEffectiveStyle === "grid"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("modes.inspector.showCaptions")
                            }

                            VitrailSwitch {
                                objectName: "studioModesShowCaptionsSwitch"
                                enabled: !root.busy
                                checked: root.selectedModesShowCaptions
                                onToggled: (value) => root.setWidgetOption("modes", { showCaptions: value })
                            }
                        }
                    }

                    // Greeting-specific controls
                    ColumnLayout {
                        objectName: "studioGreetingInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "greeting"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioGreetingBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedGreetingBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("greeting", { bgOpacity: Math.round(value) / 100 })
                        }

                        VitrailField {
                            objectName: "studioGreetingNameField"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("greeting.inspector.name")
                            placeholder: root.t("greeting.inspector.namePlaceholder")
                            text: root.selectedGreetingDisplayName
                            onAccepted: root.setWidgetOption("greeting", { displayName: text })
                            onTextChanged: {
                                if (text !== root.selectedGreetingDisplayName)
                                    root.setWidgetOption("greeting", { displayName: text })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedGreetingEffectiveStyle !== "habits"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("greeting.inspector.showSummary")
                            }

                            VitrailSwitch {
                                objectName: "studioGreetingShowSummarySwitch"
                                enabled: !root.busy
                                checked: root.selectedGreetingShowSummary
                                onToggled: (value) => root.setWidgetOption("greeting", { showSummary: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("greeting.inspector.showStreak")
                            }

                            VitrailSwitch {
                                objectName: "studioGreetingShowStreakSwitch"
                                enabled: !root.busy
                                checked: root.selectedGreetingShowStreak
                                onToggled: (value) => root.setWidgetOption("greeting", { showStreak: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedGreetingEffectiveStyle !== "greeting"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("greeting.inspector.showWeekDots")
                            }

                            VitrailSwitch {
                                objectName: "studioGreetingShowWeekDotsSwitch"
                                enabled: !root.busy
                                checked: root.selectedGreetingShowWeekDots
                                onToggled: (value) => root.setWidgetOption("greeting", { showWeekDots: value })
                            }
                        }
                    }

                    // Countdown-specific controls
                    ColumnLayout {
                        objectName: "studioCountdownInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "countdown"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioCountdownBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedCountdownBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("countdown", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("countdown.inspector.showHours")
                            }

                            VitrailSwitch {
                                objectName: "studioCountdownShowHoursSwitch"
                                enabled: !root.busy
                                checked: root.selectedCountdownShowHours
                                onToggled: (value) => root.setWidgetOption("countdown", { showHours: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("countdown.inspector.showProgress")
                            }

                            VitrailSwitch {
                                objectName: "studioCountdownShowProgressSwitch"
                                enabled: !root.busy
                                checked: root.selectedCountdownShowProgress
                                onToggled: (value) => root.setWidgetOption("countdown", { showProgress: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("countdown.inspector.showDate")
                            }

                            VitrailSwitch {
                                objectName: "studioCountdownShowDateSwitch"
                                enabled: !root.busy
                                checked: root.selectedCountdownShowDate
                                onToggled: (value) => root.setWidgetOption("countdown", { showDate: value })
                            }
                        }
                    }

                    // WorldClock-specific controls
                    ColumnLayout {
                        objectName: "studioWorldClockInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "worldclock"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioWorldClockBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedWorldClockBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("worldclock", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("worldclock.inspector.showDifference")
                            }

                            VitrailSwitch {
                                objectName: "studioWorldClockShowDiffSwitch"
                                enabled: !root.busy
                                checked: root.selectedWorldClockShowDifference
                                onToggled: (value) => root.setWidgetOption("worldclock", { showDifference: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("worldclock.inspector.showDayNight")
                            }

                            VitrailSwitch {
                                objectName: "studioWorldClockShowDayNightSwitch"
                                enabled: !root.busy
                                checked: root.selectedWorldClockShowDayNight
                                onToggled: (value) => root.setWidgetOption("worldclock", { showDayNight: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("worldclock.inspector.showSeconds")
                            }

                            VitrailSwitch {
                                objectName: "studioWorldClockShowSecondsSwitch"
                                enabled: !root.busy
                                checked: root.selectedWorldClockShowSeconds
                                onToggled: (value) => root.setWidgetOption("worldclock", { showSeconds: value })
                            }
                        }
                    }

                    // Weather-specific controls
                    ColumnLayout {
                        objectName: "studioWeatherInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "weather"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioWeatherBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedWeatherEffectiveStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedWeatherBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("weather", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedWeatherEffectiveStyle !== "minimal"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("weather.inspector.adaptiveBackdrop")
                            }

                            VitrailSwitch {
                                objectName: "studioWeatherAdaptiveSwitch"
                                enabled: !root.busy
                                checked: root.selectedWeatherAdaptiveBackdrop
                                onToggled: (value) => root.setWidgetOption("weather", { adaptiveBackdrop: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedWeatherEffectiveStyle === "card"
                                     || root.selectedWeatherEffectiveStyle === "forecast"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("weather.inspector.showDetails")
                            }

                            VitrailSwitch {
                                objectName: "studioWeatherShowDetailsSwitch"
                                enabled: !root.busy
                                checked: root.selectedWeatherShowDetails
                                onToggled: (value) => root.setWidgetOption("weather", { showDetails: value })
                            }
                        }
                    }

                    // Resources-specific controls
                    ColumnLayout {
                        objectName: "studioResourcesInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "resources"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioResourcesBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedResourcesBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("resources", { bgOpacity: Math.round(value) / 100 })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("resources.inspector.metrics")
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("xs")

                                Repeater {
                                    model: Resources.WIDGET_METRICS

                                    delegate: Rectangle {
                                        id: metricChip

                                        required property string modelData

                                        readonly property var metaInfo: root.resourceMetricMeta(metricChip.modelData)
                                        readonly property bool active: root.selectedResourcesMetrics.indexOf(metricChip.modelData) >= 0

                                        objectName: "studioResourcesMetric-" + metricChip.modelData
                                        implicitHeight: metricChipRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                                        implicitWidth: metricChipRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                                        radius: Math.round(implicitHeight / 2)
                                        color: metricChip.active
                                               ? VitrailTokens.solid("primary", metricHover.hovered ? 0.26 : 0.20)
                                               : VitrailTokens.solid("foreground", metricHover.hovered ? 0.10 : 0.05)
                                        border.width: 1
                                        border.color: metricChip.active
                                                      ? VitrailTokens.solid("primary", 0.45)
                                                      : VitrailTokens.solid("foreground", 0.10)

                                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                                        Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                        RowLayout {
                                            id: metricChipRow

                                            anchors.centerIn: parent
                                            spacing: VitrailTokens.gap("xs")

                                            VitrailIcon {
                                                pixelSize: 14
                                                container: false
                                                icon: metricChip.metaInfo.icon
                                                color: metricChip.active
                                                       ? VitrailTokens.color("primary")
                                                       : VitrailTokens.color("muted")
                                            }

                                            VitrailText {
                                                variant: "label"
                                                color: metricChip.active
                                                       ? VitrailTokens.color("foreground")
                                                       : VitrailTokens.color("muted")
                                                text: metricChip.metaInfo.label
                                            }
                                        }

                                        HoverHandler {
                                            id: metricHover
                                            enabled: !root.busy
                                            cursorShape: Qt.PointingHandCursor
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: !root.busy
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.setWidgetOption("resources", {
                                                resourceMetrics: Resources.toggleWidgetMetric(root.selectedResourcesMetrics, metricChip.modelData)
                                            })
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedResourcesEffectiveStyle !== "pills"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("resources.inspector.showHardware")
                            }

                            VitrailSwitch {
                                objectName: "studioResourcesShowHardwareSwitch"
                                enabled: !root.busy
                                checked: root.selectedResourcesShowHardware
                                onToggled: (value) => root.setWidgetOption("resources", { showHardware: value })
                            }
                        }
                    }

                    // Devices-specific controls
                    ColumnLayout {
                        objectName: "studioDevicesInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "devices"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioDevicesBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedDevicesBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("devices", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("devices.inspector.showMain")
                            }

                            VitrailSwitch {
                                objectName: "studioDevicesShowMainSwitch"
                                enabled: !root.busy
                                checked: root.selectedDevicesShowMain
                                onToggled: (value) => root.setWidgetOption("devices", { showMain: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedDevicesEffectiveStyle !== "compact"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("devices.inspector.showDetails")
                            }

                            VitrailSwitch {
                                objectName: "studioDevicesShowDetailsSwitch"
                                enabled: !root.busy
                                checked: root.selectedDevicesShowDetails
                                onToggled: (value) => root.setWidgetOption("devices", { showDetails: value })
                            }
                        }
                    }

                    // Health-specific controls
                    ColumnLayout {
                        objectName: "studioHealthInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "health"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioHealthBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedHealthBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("health", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("health.inspector.showUpdates")
                            }

                            VitrailSwitch {
                                objectName: "studioHealthShowUpdatesSwitch"
                                enabled: !root.busy
                                checked: root.selectedHealthShowUpdates
                                onToggled: (value) => root.setWidgetOption("health", { showUpdates: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("health.inspector.showUptime")
                            }

                            VitrailSwitch {
                                objectName: "studioHealthShowUptimeSwitch"
                                enabled: !root.busy
                                checked: root.selectedHealthShowUptime
                                onToggled: (value) => root.setWidgetOption("health", { showUptime: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedHealthEffectiveStyle === "card"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("health.inspector.showProblems")
                            }

                            VitrailSwitch {
                                objectName: "studioHealthShowProblemsSwitch"
                                enabled: !root.busy
                                checked: root.selectedHealthShowProblems
                                onToggled: (value) => root.setWidgetOption("health", { showProblems: value })
                            }
                        }
                    }

                    // NetUsage-specific controls
                    ColumnLayout {
                        objectName: "studioNetUsageInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "netusage"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioNetUsageBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedNetUsageBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("netusage", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("netusage.inspector.showInterface")
                            }

                            VitrailSwitch {
                                objectName: "studioNetUsageShowIfaceSwitch"
                                enabled: !root.busy
                                checked: root.selectedNetUsageShowInterface
                                onToggled: (value) => root.setWidgetOption("netusage", { showInterface: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedNetUsageEffectiveStyle !== "pill"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("netusage.inspector.showToday")
                            }

                            VitrailSwitch {
                                objectName: "studioNetUsageShowTodaySwitch"
                                enabled: !root.busy
                                checked: root.selectedNetUsageShowToday
                                onToggled: (value) => root.setWidgetOption("netusage", { showToday: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("netusage.inspector.showVpn")
                            }

                            VitrailSwitch {
                                objectName: "studioNetUsageShowVpnSwitch"
                                enabled: !root.busy
                                checked: root.selectedNetUsageShowVpn
                                onToggled: (value) => root.setWidgetOption("netusage", { showVpn: value })
                            }
                        }
                    }

                    // Disks-specific controls
                    ColumnLayout {
                        objectName: "studioDisksInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "disks"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioDisksBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedDisksBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("disks", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("disks.inspector.showRoot")
                            }

                            VitrailSwitch {
                                objectName: "studioDisksShowRootSwitch"
                                enabled: !root.busy
                                checked: root.selectedDisksShowRoot
                                onToggled: (value) => root.setWidgetOption("disks", { showRoot: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("disks.inspector.showUnmounted")
                            }

                            VitrailSwitch {
                                objectName: "studioDisksShowUnmountedSwitch"
                                enabled: !root.busy
                                checked: root.selectedDisksShowUnmounted
                                onToggled: (value) => root.setWidgetOption("disks", { showUnmounted: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedDisksEffectiveStyle !== "compact"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("disks.inspector.showActions")
                            }

                            VitrailSwitch {
                                objectName: "studioDisksShowActionsSwitch"
                                enabled: !root.busy
                                checked: root.selectedDisksShowActions
                                onToggled: (value) => root.setWidgetOption("disks", { showActions: value })
                            }
                        }
                    }

                    // Market-specific controls
                    ColumnLayout {
                        objectName: "studioMarketInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "market"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioMarketBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedMarketBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("market", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedMarketEffectiveStyle !== "ticker"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("market.inspector.showSparkline")
                            }

                            VitrailSwitch {
                                objectName: "studioMarketShowSparklineSwitch"
                                enabled: !root.busy
                                checked: root.selectedMarketShowSparkline
                                onToggled: (value) => root.setWidgetOption("market", { showSparkline: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("market.inspector.showChange")
                            }

                            VitrailSwitch {
                                objectName: "studioMarketShowChangeSwitch"
                                enabled: !root.busy
                                checked: root.selectedMarketShowChange
                                onToggled: (value) => root.setWidgetOption("market", { showChange: value })
                            }
                        }
                    }

                    // Containers-specific controls
                    ColumnLayout {
                        objectName: "studioContainersInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "containers"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioContainersBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedContainersBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("containers", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("containers.inspector.runningOnly")
                            }

                            VitrailSwitch {
                                objectName: "studioContainersRunningOnlySwitch"
                                enabled: !root.busy
                                checked: root.selectedContainersRunningOnly
                                onToggled: (value) => root.setWidgetOption("containers", { runningOnly: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedContainersEffectiveStyle !== "compact"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("containers.inspector.showActions")
                            }

                            VitrailSwitch {
                                objectName: "studioContainersShowActionsSwitch"
                                enabled: !root.busy
                                checked: root.selectedContainersShowActions
                                onToggled: (value) => root.setWidgetOption("containers", { showActions: value })
                            }
                        }
                    }

                    // Shortcuts-specific controls
                    ColumnLayout {
                        objectName: "studioShortcutsInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "shortcuts"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioShortcutsBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedShortcutsBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("shortcuts", { bgOpacity: Math.round(value) / 100 })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.selectedShortcutsEffectiveStyle === "grid"
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("shortcuts.inspector.columns")
                            }

                            VitrailSegmented {
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "2", label: "2" },
                                    { key: "3", label: "3" },
                                    { key: "4", label: "4" }
                                ]
                                current: String(root.selectedShortcutsColumns)
                                onSelected: (key) => root.setWidgetOption("shortcuts", { columns: Number(key) })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedShortcutsEffectiveStyle !== "dock"
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("shortcuts.inspector.showTitle")
                            }

                            VitrailSwitch {
                                objectName: "studioShortcutsShowTitleSwitch"
                                enabled: !root.busy
                                checked: root.selectedShortcutsShowTitle
                                onToggled: (value) => root.setWidgetOption("shortcuts", { showTitle: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("shortcuts.inspector.showLabels")
                            }

                            VitrailSwitch {
                                objectName: "studioShortcutsShowLabelsSwitch"
                                enabled: !root.busy
                                checked: root.selectedShortcutsShowLabels
                                onToggled: (value) => root.setWidgetOption("shortcuts", { showLabels: value })
                            }
                        }

                        VitrailText {
                            variant: "label"
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            text: root.t("shortcuts.inspector.addItem")
                        }

                        VitrailSegmented {
                            Layout.fillWidth: true
                            enabled: !root.busy
                            options: [
                                { key: "app", label: root.t("shortcuts.kind.app") },
                                { key: "folder", label: root.t("shortcuts.kind.folder") },
                                { key: "command", label: root.t("shortcuts.kind.command") }
                            ]
                            current: root.shortcutDraftKind
                            onSelected: (key) => root.shortcutDraftKind = String(key)
                        }

                        VitrailField {
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("shortcuts.widget.labelPlaceholder")
                            text: root.shortcutDraftLabel
                            onTextChanged: if (root.shortcutDraftLabel !== text) root.shortcutDraftLabel = text
                        }

                        VitrailField {
                            objectName: "studioShortcutTargetField"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            readOnly: root.shortcutDraftKind === "folder" || root.shortcutDraftKind === "app"
                            leadingIcon: root.shortcutDraftKind === "folder"
                                         ? "folder_open"
                                         : (root.shortcutDraftKind === "command" ? "terminal" : "apps")
                            label: root.shortcutDraftKind === "folder"
                                   ? root.t("shortcuts.widget.targetFolderPlaceholder")
                                   : (root.shortcutDraftKind === "command"
                                      ? root.t("shortcuts.widget.targetCommandPlaceholder")
                                      : root.t("shortcuts.widget.targetAppPlaceholder"))
                            text: root.shortcutDraftTarget
                            onTextChanged: if (root.shortcutDraftKind === "command" && root.shortcutDraftTarget !== text) root.shortcutDraftTarget = text

                            MouseArea {
                                objectName: "studioShortcutFolderClickArea"
                                anchors.fill: parent
                                visible: root.shortcutDraftKind === "folder"
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.shortcutPickFolderRequested(root.shortcutDraftTarget)
                            }

                            MouseArea {
                                objectName: "studioShortcutAppClickArea"
                                anchors.fill: parent
                                visible: root.shortcutDraftKind === "app"
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.shortcutAppPickerOpen = !root.shortcutAppPickerOpen
                            }
                        }

                        // Inline launcher-style searchable app picker
                        Rectangle {
                            id: studioAppPickerCard

                            objectName: "studioShortcutAppPicker"
                            Layout.fillWidth: true
                            visible: root.shortcutDraftKind === "app" && root.shortcutAppPickerOpen
                            implicitHeight: studioAppPickerCol.implicitHeight + 2 * VitrailTokens.gap("xs")
                            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                            color: VitrailTokens.solid("surfaceHigh", 0.96)
                            border.width: 1
                            border.color: VitrailTokens.solid("foreground", 0.14)

                            ColumnLayout {
                                id: studioAppPickerCol

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: VitrailTokens.gap("xs")
                                spacing: VitrailTokens.gap("xs")

                                VitrailField {
                                    objectName: "studioShortcutAppSearch"
                                    Layout.fillWidth: true
                                    size: "sm"
                                    enabled: !root.busy
                                    leadingIcon: "search"
                                    label: root.t("shortcuts.widget.searchApps")
                                    text: root.shortcutAppSearch
                                    onTextChanged: if (root.shortcutAppSearch !== text) root.shortcutAppSearch = text
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: root.filteredShortcutApps.length === 0
                                    variant: "label"
                                    horizontalAlignment: Text.AlignHCenter
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    text: root.t("shortcuts.widget.noAppsFound")
                                }

                                ListView {
                                    objectName: "studioShortcutAppList"
                                    Layout.fillWidth: true
                                    implicitHeight: Math.min(200, Math.max(0, contentHeight))
                                    visible: root.filteredShortcutApps.length > 0
                                    clip: true
                                    spacing: 2
                                    model: root.filteredShortcutApps

                                    delegate: Rectangle {
                                        id: studioAppPickRow

                                        required property var modelData

                                        objectName: "studioShortcutAppOption-" + studioAppPickRow.modelData.id
                                        width: ListView.view.width
                                        height: studioAppPickContent.implicitHeight + 2 * VitrailTokens.gap("xs")
                                        radius: Math.round(VitrailTokens.radius * 0.5)
                                        color: studioAppPickHover.hovered
                                               ? VitrailTokens.solid("primary", 0.16)
                                               : "transparent"

                                        RowLayout {
                                            id: studioAppPickContent

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: VitrailTokens.gap("xs")
                                            anchors.rightMargin: VitrailTokens.gap("xs")
                                            spacing: VitrailTokens.gap("xs")

                                            Item {
                                                Layout.alignment: Qt.AlignVCenter
                                                implicitWidth: 24
                                                implicitHeight: 24

                                                Image {
                                                    anchors.fill: parent
                                                    visible: !!(studioAppPickRow.modelData.iconPath && studioAppPickRow.modelData.iconPath !== "")
                                                    source: studioAppPickRow.modelData.iconPath || ""
                                                    fillMode: Image.PreserveAspectFit
                                                    asynchronous: true
                                                    cache: true
                                                }

                                                VitrailIcon {
                                                    anchors.centerIn: parent
                                                    visible: !(studioAppPickRow.modelData.iconPath && studioAppPickRow.modelData.iconPath !== "")
                                                    pixelSize: 16
                                                    container: false
                                                    icon: "apps"
                                                    tone: "primary"
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 0

                                                VitrailText {
                                                    Layout.fillWidth: true
                                                    variant: "label"
                                                    fontWeight: "bold"
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 1
                                                    text: studioAppPickRow.modelData.name || studioAppPickRow.modelData.id || ""
                                                }

                                                VitrailText {
                                                    Layout.fillWidth: true
                                                    visible: !!(studioAppPickRow.modelData.subtitle && studioAppPickRow.modelData.subtitle !== "")
                                                    variant: "label"
                                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 1
                                                    text: studioAppPickRow.modelData.subtitle || ""
                                                }
                                            }
                                        }

                                        HoverHandler {
                                            id: studioAppPickHover
                                            enabled: !root.busy
                                            cursorShape: Qt.PointingHandCursor
                                        }

                                        TapHandler {
                                            enabled: !root.busy
                                            onTapped: root.pickShortcutApp(studioAppPickRow.modelData)
                                        }
                                    }
                                }
                            }
                        }

                        VitrailButton {
                            Layout.fillWidth: true
                            size: "sm"
                            variant: "filled"
                            tone: "primary"
                            icon: "add"
                            enabled: !root.busy && root.shortcutItems.length < Shortcuts.MAX_ITEMS && String(root.shortcutDraftTarget || "").trim() !== ""
                            text: root.t("shortcuts.widget.add")
                            onClicked: {
                                var target = String(root.shortcutDraftTarget || "").trim()
                                if (target === "")
                                    return
                                var kind = Shortcuts.cleanKind(root.shortcutDraftKind)
                                var label = String(root.shortcutDraftLabel || "").trim()
                                if (label === "")
                                    label = Shortcuts.deriveLabel(kind, target)
                                var icon = (kind === "app" && String(root.shortcutDraftIcon || "").trim() !== "")
                                           ? String(root.shortcutDraftIcon).trim()
                                           : Shortcuts.defaultIcon(kind)
                                root.shortcutAdded(kind, label, target, icon)
                                root.shortcutDraftLabel = ""
                                root.shortcutDraftTarget = ""
                                root.shortcutDraftIcon = ""
                                root.shortcutAppPickerOpen = false
                                root.shortcutAppSearch = ""
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.shortcutItems.length > 0
                            spacing: VitrailTokens.popup.cardGap

                            VitrailText {
                                variant: "label"
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                text: root.t("shortcuts.inspector.items")
                            }

                            Repeater {
                                model: root.selectedId === "shortcuts" ? root.shortcutItems : []

                                delegate: Rectangle {
                                    id: inspectorScRow

                                    required property var modelData
                                    required property int index

                                    Layout.fillWidth: true
                                    implicitHeight: inspectorScContent.implicitHeight + 2 * VitrailTokens.gap("xs")
                                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                                    border.width: 1
                                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                                    RowLayout {
                                        id: inspectorScContent

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: VitrailTokens.gap("xs")
                                        spacing: VitrailTokens.gap("xs")

                                        Item {
                                            readonly property string rowAppIcon: root.resolveShortcutIconPath(inspectorScRow.modelData)

                                            Layout.alignment: Qt.AlignVCenter
                                            implicitWidth: 20
                                            implicitHeight: 20

                                            Image {
                                                anchors.fill: parent
                                                visible: parent.rowAppIcon !== ""
                                                source: parent.rowAppIcon
                                                fillMode: Image.PreserveAspectFit
                                                asynchronous: true
                                                cache: true
                                            }

                                            VitrailIcon {
                                                anchors.centerIn: parent
                                                visible: parent.rowAppIcon === ""
                                                icon: inspectorScRow.modelData.icon || Shortcuts.defaultIcon(inspectorScRow.modelData.kind)
                                                pixelSize: 15
                                                container: false
                                                tone: "primary"
                                            }
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "label"
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                            text: inspectorScRow.modelData.label || ""
                                        }

                                        VitrailButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            variant: "plain"
                                            tone: "secondary"
                                            size: "sm"
                                            icon: "arrow_upward"
                                            enabled: !root.busy && inspectorScRow.index > 0
                                            onClicked: root.shortcutMoved(inspectorScRow.index, inspectorScRow.index - 1)
                                        }

                                        VitrailButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            variant: "plain"
                                            tone: "secondary"
                                            size: "sm"
                                            icon: "arrow_downward"
                                            enabled: !root.busy && inspectorScRow.index < root.shortcutItems.length - 1
                                            onClicked: root.shortcutMoved(inspectorScRow.index, inspectorScRow.index + 1)
                                        }

                                        VitrailButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            variant: "plain"
                                            tone: "error"
                                            size: "sm"
                                            icon: "delete"
                                            enabled: !root.busy
                                            onClicked: root.shortcutRemoved(inspectorScRow.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Unlock card & password field controls (Lockscreen-only, undeletable)
                    ColumnLayout {
                        objectName: "studioUnlockInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "unlock"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioUnlockOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedStyle !== "transparent"
                            enabled: !root.busy
                            label: root.t("lock.field.cardOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round((root.selectedEntry && root.selectedEntry.bgOpacity !== undefined && Number(root.selectedEntry.bgOpacity) >= 0
                                               ? Number(root.selectedEntry.bgOpacity) : root.lockscreenCardOpacity) * 100)
                            onMoved: (value) => {
                                var v = Math.round(value) / 100
                                root.setWidgetOption("unlock", { bgOpacity: v })
                                root.lockPrefChanged("lockscreenCardOpacity", v)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("lock.field.showUser")
                            }

                            VitrailSwitch {
                                objectName: "studioUnlockShowUserSwitch"
                                enabled: !root.busy
                                checked: root.lockscreenShowUser
                                onToggled: (value) => root.lockPrefChanged("lockscreenShowUser", value)
                            }
                        }

                        // Profile avatar picker & preview
                        RowLayout {
                            objectName: "studioUnlockAvatarRow"
                            Layout.fillWidth: true
                            visible: root.lockscreenShowUser
                            spacing: VitrailTokens.gap("sm")

                            UnlockAvatar {
                                objectName: "studioUnlockAvatarPreview"
                                sizeOverride: 44
                                avatarPath: root.lockscreenAvatarPath
                                systemAvatarPath: root.systemAvatarPath
                                shape: root.lockscreenAvatarShape
                                primary: VitrailTokens.color("primary", "#a8c7fa")
                                accentForeground: VitrailTokens.color("accentForeground", "#111318")
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    text: root.t("lock.field.avatar")
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    opacity: 0.65
                                    elide: Text.ElideMiddle
                                    text: root.lockscreenAvatarPath !== ""
                                          ? root.lockscreenAvatarPath.split("/").pop()
                                          : (root.systemAvatarPath !== ""
                                             ? root.systemAvatarPath.split("/").pop()
                                             : root.t("lock.field.avatarDefault"))
                                }
                            }

                            VitrailButton {
                                objectName: "studioUnlockAvatarPickBtn"
                                variant: "tonal"
                                tone: "primary"
                                size: "sm"
                                icon: "folder_open"
                                enabled: !root.busy
                                onClicked: root.pickUnlockAvatarRequested(root.lockscreenAvatarPath)
                            }

                            VitrailButton {
                                objectName: "studioUnlockAvatarClearBtn"
                                visible: root.lockscreenAvatarPath !== ""
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "restart_alt"
                                enabled: !root.busy
                                onClicked: root.lockPrefChanged("lockscreenAvatarPath", "")
                            }
                        }

                        VitrailSelect {
                            objectName: "studioUnlockAvatarShapeSelect"
                            Layout.fillWidth: true
                            visible: root.lockscreenShowUser
                            enabled: !root.busy
                            label: root.t("lock.field.avatarShape")
                            options: [
                                { key: "circle", label: root.t("lock.field.shape.circle") },
                                { key: "rounded", label: root.t("lock.field.shape.rounded") },
                                { key: "cookie", label: root.t("lock.field.shape.cookie") },
                                { key: "clover", label: root.t("lock.field.shape.clover") },
                                { key: "hexagon", label: root.t("lock.field.shape.hexagon") }
                            ]
                            current: root.lockscreenAvatarShape
                            onSelected: (key) => root.lockPrefChanged("lockscreenAvatarShape", String(key))
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.lockscreenShowUser
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lock.field.avatarSize")
                            }

                            VitrailSegmented {
                                objectName: "studioUnlockAvatarSizeSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "sm", label: root.t("lock.field.avatarSize.sm") },
                                    { key: "md", label: root.t("lock.field.avatarSize.md") },
                                    { key: "lg", label: root.t("lock.field.avatarSize.lg") }
                                ]
                                current: root.lockscreenAvatarSize
                                onSelected: (key) => root.lockPrefChanged("lockscreenAvatarSize", String(key))
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.lockscreenShowUser
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lock.field.avatarLayout")
                            }

                            VitrailSegmented {
                                objectName: "studioUnlockAvatarLayoutSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "top", label: root.t("lock.field.layout.top") },
                                    { key: "left", label: root.t("lock.field.layout.left") },
                                    { key: "right", label: root.t("lock.field.layout.right") }
                                ]
                                current: root.lockscreenAvatarLayout
                                onSelected: (key) => root.lockPrefChanged("lockscreenAvatarLayout", String(key))
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lock.field.style")
                            }

                            VitrailSegmented {
                                objectName: "studioUnlockFieldStyleSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "outline", label: root.t("lock.field.style.outline") },
                                    { key: "filled", label: root.t("lock.field.style.filled") },
                                    { key: "pill", label: root.t("lock.field.style.pill") },
                                    { key: "minimal", label: root.t("lock.field.style.minimal") }
                                ]
                                current: root.lockscreenFieldStyle
                                onSelected: (key) => root.lockPrefChanged("lockscreenFieldStyle", String(key))
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lock.field.mask")
                            }

                            VitrailSegmented {
                                objectName: "studioUnlockFieldMaskSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "shapes", label: root.t("lock.field.mask.shapes") },
                                    { key: "dots", label: root.t("lock.field.mask.dots") },
                                    { key: "hidden", label: root.t("lock.field.mask.hidden") }
                                ]
                                current: root.lockscreenFieldMask
                                onSelected: (key) => root.lockPrefChanged("lockscreenFieldMask", String(key))
                            }
                        }

                        VitrailField {
                            objectName: "studioUnlockPlaceholderField"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("lock.field.placeholder")
                            placeholder: root.t("auth.password")
                            text: root.lockscreenFieldPlaceholder
                            onTextChanged: {
                                var cleaned = String(text || "").slice(0, 48)
                                if (cleaned !== root.lockscreenFieldPlaceholder)
                                    root.lockPrefChanged("lockscreenFieldPlaceholder", cleaned)
                            }
                        }
                    }

                    // Lockscreen & AOD notifications controls (L6)
                    ColumnLayout {
                        objectName: "studioLockNotificationsInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "lockNotifications"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioLockNotifBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(((root.selectedEntry && root.selectedEntry.bgOpacity !== undefined && Number(root.selectedEntry.bgOpacity) >= 0)
                                               ? Number(root.selectedEntry.bgOpacity) : 1.0) * 100)
                            onMoved: (value) => root.setWidgetOption("lockNotifications", { bgOpacity: Math.round(value) / 100 })
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lockNotifications.inspector.importantMode")
                            }

                            VitrailSegmented {
                                objectName: "studioLockNotifImportantModeSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "full", label: root.t("lockNotifications.mode.full") },
                                    { key: "minimal", label: root.t("lockNotifications.mode.minimal") },
                                    { key: "hidden", label: root.t("lockNotifications.mode.hidden") }
                                ]
                                current: (root.selectedEntry && root.selectedEntry.importantMode) ? root.selectedEntry.importantMode : "full"
                                onSelected: (key) => root.setWidgetOption("lockNotifications", { importantMode: String(key) })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lockNotifications.inspector.contentMode")
                            }

                            VitrailSegmented {
                                objectName: "studioLockNotifContentModeSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: [
                                    { key: "full", label: root.t("lockNotifications.mode.full") },
                                    { key: "minimal", label: root.t("lockNotifications.mode.minimal") },
                                    { key: "hidden", label: root.t("lockNotifications.mode.hidden") }
                                ]
                                current: (root.selectedEntry && root.selectedEntry.contentMode) ? root.selectedEntry.contentMode : "minimal"
                                onSelected: (key) => root.setWidgetOption("lockNotifications", { contentMode: String(key) })
                            }
                        }

                        VitrailSlider {
                            objectName: "studioLockNotifMaxItemsSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("lockNotifications.inspector.maxItems")
                            from: 1
                            to: 8
                            stepSize: 1
                            value: (root.selectedEntry && root.selectedEntry.maxItems !== undefined) ? Number(root.selectedEntry.maxItems) : 3
                            onMoved: (value) => root.setWidgetOption("lockNotifications", { maxItems: Math.round(value) })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("lockNotifications.inspector.onlyImportant")
                            }

                            VitrailSwitch {
                                objectName: "studioLockNotifOnlyImportantSwitch"
                                enabled: !root.busy
                                checked: !!(root.selectedEntry && root.selectedEntry.onlyImportant === true)
                                onToggled: (value) => root.setWidgetOption("lockNotifications", { onlyImportant: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("lockNotifications.inspector.groupByApp")
                            }

                            VitrailSwitch {
                                objectName: "studioLockNotifGroupByAppSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.groupByApp !== false
                                onToggled: (value) => root.setWidgetOption("lockNotifications", { groupByApp: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("lockNotifications.inspector.showBody")
                            }

                            VitrailSwitch {
                                objectName: "studioLockNotifShowBodySwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showBody !== false
                                onToggled: (value) => root.setWidgetOption("lockNotifications", { showBody: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("lockNotifications.inspector.showDismiss")
                            }

                            VitrailSwitch {
                                objectName: "studioLockNotifShowDismissSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showDismiss !== false
                                onToggled: (value) => root.setWidgetOption("lockNotifications", { showDismiss: value })
                            }
                        }
                    }

                    // Live activity capsule controls (Lockscreen & AOD exclusive L5)
                    ColumnLayout {
                        objectName: "studioLiveActivityInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "liveActivity"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioLiveActivityBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(((root.selectedEntry && root.selectedEntry.bgOpacity !== undefined && Number(root.selectedEntry.bgOpacity) >= 0)
                                               ? Number(root.selectedEntry.bgOpacity) : 1.0) * 100)
                            onMoved: (value) => root.setWidgetOption("liveActivity", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("liveActivity.inspector.showRecording")
                            }

                            VitrailSwitch {
                                objectName: "studioLiveActivityShowRecordingSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showRecording !== false
                                onToggled: (value) => root.setWidgetOption("liveActivity", { showRecording: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("liveActivity.inspector.showTimers")
                            }

                            VitrailSwitch {
                                objectName: "studioLiveActivityShowTimersSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showTimers !== false
                                onToggled: (value) => root.setWidgetOption("liveActivity", { showTimers: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("liveActivity.inspector.showDownloads")
                            }

                            VitrailSwitch {
                                objectName: "studioLiveActivityShowDownloadsSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showDownloads !== false
                                onToggled: (value) => root.setWidgetOption("liveActivity", { showDownloads: value })
                            }
                        }
                    }

                    // At a Glance summary controls (Lockscreen & AOD exclusive L4)
                    ColumnLayout {
                        objectName: "studioGlanceInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "glance"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioGlanceBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(((root.selectedEntry && root.selectedEntry.bgOpacity !== undefined && Number(root.selectedEntry.bgOpacity) >= 0)
                                               ? Number(root.selectedEntry.bgOpacity) : 1.0) * 100)
                            onMoved: (value) => root.setWidgetOption("glance", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("glance.inspector.showDate")
                            }

                            VitrailSwitch {
                                objectName: "studioGlanceShowDateSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showDate !== false
                                onToggled: (value) => root.setWidgetOption("glance", { showDate: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("glance.inspector.showWeather")
                            }

                            VitrailSwitch {
                                objectName: "studioGlanceShowWeatherSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showWeather !== false
                                onToggled: (value) => root.setWidgetOption("glance", { showWeather: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("glance.inspector.showEvent")
                            }

                            VitrailSwitch {
                                objectName: "studioGlanceShowEventSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showEvent !== false
                                onToggled: (value) => root.setWidgetOption("glance", { showEvent: value })
                            }
                        }
                    }

                    // Lock status chips controls (Lockscreen & AOD exclusive L3)
                    ColumnLayout {
                        objectName: "studioLockStatusInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "lockStatus"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioLockStatusBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedStyle !== "minimal"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(((root.selectedEntry && root.selectedEntry.bgOpacity !== undefined && Number(root.selectedEntry.bgOpacity) >= 0)
                                               ? Number(root.selectedEntry.bgOpacity) : 1.0) * 100)
                            onMoved: (value) => root.setWidgetOption("lockStatus", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("lockStatus.inspector.showInactive")
                            }

                            VitrailSwitch {
                                objectName: "studioLockStatusShowInactiveSwitch"
                                enabled: !root.busy
                                checked: !!(root.selectedEntry && root.selectedEntry.showInactive === true)
                                onToggled: (value) => root.setWidgetOption("lockStatus", { showInactive: value })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("lockStatus.inspector.items")
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("xs")

                                Repeater {
                                    model: Layouts.LOCK_STATUS_ITEMS

                                    delegate: VitrailButton {
                                        id: statusChip

                                        required property string modelData
                                        readonly property var currentItems: (root.selectedEntry && root.selectedEntry.statusItems && root.selectedEntry.statusItems.length > 0)
                                                                            ? root.selectedEntry.statusItems
                                                                            : Layouts.LOCK_STATUS_ITEMS
                                        readonly property bool active: statusChip.currentItems.indexOf(statusChip.modelData) >= 0

                                        objectName: "studioLockStatusChip-" + statusChip.modelData
                                        size: "sm"
                                        variant: statusChip.active ? "tonal" : "outline"
                                        tone: statusChip.active ? "primary" : "secondary"
                                        enabled: !root.busy
                                        text: root.t("lockStatus.item." + statusChip.modelData)
                                        onClicked: {
                                            var cur = statusChip.currentItems.slice()
                                            var idx = cur.indexOf(statusChip.modelData)
                                            if (idx >= 0) {
                                                if (cur.length > 1)
                                                    cur.splice(idx, 1)
                                            } else {
                                                cur.push(statusChip.modelData)
                                            }
                                            root.setWidgetOption("lockStatus", { statusItems: cur })
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Charging status-specific controls (Lockscreen & AOD exclusive L2)
                    ColumnLayout {
                        objectName: "studioChargingInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "charging"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioChargingBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(((root.selectedEntry && root.selectedEntry.bgOpacity !== undefined && Number(root.selectedEntry.bgOpacity) >= 0)
                                               ? Number(root.selectedEntry.bgOpacity) : 1.0) * 100)
                            onMoved: (value) => root.setWidgetOption("charging", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    text: root.t("charging.inspector.onlyCharging")
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    opacity: 0.65
                                    wrapMode: Text.WordWrap
                                    text: root.t("charging.inspector.onlyCharging.help")
                                }
                            }

                            VitrailSwitch {
                                objectName: "studioChargingOnlyWhenChargingSwitch"
                                enabled: !root.busy
                                checked: !!(root.selectedEntry && root.selectedEntry.onlyWhenCharging === true)
                                onToggled: (value) => root.setWidgetOption("charging", { onlyWhenCharging: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("charging.inspector.showEta")
                            }

                            VitrailSwitch {
                                objectName: "studioChargingShowEtaSwitch"
                                enabled: !root.busy
                                checked: !root.selectedEntry || root.selectedEntry.showEta !== false
                                onToggled: (value) => root.setWidgetOption("charging", { showEta: value })
                            }
                        }
                    }

                    // Owner info-specific controls (Lockscreen & AOD exclusive L1)
                    ColumnLayout {
                        objectName: "studioOwnerInfoInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "ownerInfo"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSlider {
                            objectName: "studioOwnerInfoBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedOwnerInfoEffectiveStyle !== "plain"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedOwnerInfoBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("ownerInfo", { bgOpacity: Math.round(value) / 100 })
                        }

                        VitrailField {
                            objectName: "studioOwnerInfoTextField"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("ownerInfo.inspector.message")
                            placeholder: root.t("ownerInfo.inspector.messagePlaceholder")
                            text: root.selectedOwnerInfoText
                            onTextChanged: {
                                var cleaned = String(text || "").slice(0, 140)
                                if (cleaned !== root.selectedOwnerInfoText)
                                    root.setWidgetOption("ownerInfo", { ownerText: cleaned })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                variant: "label"
                                text: root.t("ownerInfo.inspector.icon")
                            }

                            VitrailSegmented {
                                objectName: "studioOwnerInfoIconSeg"
                                Layout.fillWidth: true
                                enabled: !root.busy
                                options: Layouts.OWNER_INFO_ICONS.map(function (ic) {
                                    return { key: ic, label: "", icon: ic }
                                })
                                current: root.selectedOwnerInfoIcon
                                onSelected: (key) => root.setWidgetOption("ownerInfo", { ownerIcon: String(key) })
                            }
                        }
                    }

                    // Image-specific controls
                    ColumnLayout {
                        objectName: "studioImageInspector"
                        Layout.fillWidth: true
                        visible: Registry.isImage(root.selectedId)
                        spacing: VitrailTokens.gap("sm")

                        VitrailField {
                            objectName: "studioImagePathField"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            readOnly: true
                            leadingIcon: "folder_open"
                            label: root.t("image.inspector.source")
                            placeholder: root.t("image.inspector.sourcePlaceholder")
                            text: root.selectedImagePhotoPath

                            MouseArea {
                                objectName: "studioImagePathClickArea"
                                anchors.fill: parent
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.pickImageFolderRequested(root.selectedId, root.selectedImagePhotoPath)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailButton {
                                objectName: "studioImageUseWallpaper"
                                Layout.fillWidth: true
                                variant: root.selectedImagePhotoPath === "" ? "tonal" : "outlined"
                                size: "sm"
                                icon: "image"
                                text: root.t("image.inspector.useWallpaper")
                                enabled: !root.busy
                                onClicked: root.setWidgetOption(root.selectedId, { photoPath: "" })
                            }

                            VitrailButton {
                                objectName: "studioImageUsePictures"
                                Layout.fillWidth: true
                                variant: root.selectedImagePhotoPath === "~/Pictures" ? "tonal" : "outlined"
                                size: "sm"
                                icon: "photo_library"
                                text: root.t("image.inspector.usePictures")
                                enabled: !root.busy
                                onClicked: root.setWidgetOption(root.selectedId, { photoPath: "~/Pictures" })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                color: VitrailTokens.color("muted")
                                text: root.t("image.inspector.fit")
                            }

                            VitrailSegmented {
                                objectName: "studioImageFitSeg"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 1
                                enabled: !root.busy
                                options: [
                                    { key: "cover", label: root.t("image.inspector.fitCover") },
                                    { key: "contain", label: root.t("image.inspector.fitContain") }
                                ]
                                current: root.selectedImageFitMode
                                onSelected: (key) => root.setWidgetOption(root.selectedId, { fitMode: key })
                            }
                        }

                        VitrailSelect {
                            objectName: "studioImageRotationSelect"
                            Layout.fillWidth: true
                            enabled: !root.busy
                            label: root.t("image.inspector.rotation")
                            options: [
                                { key: "0", label: root.t("image.inspector.rotationOff") },
                                { key: "15", label: "15s" },
                                { key: "30", label: "30s" },
                                { key: "60", label: "1 min" },
                                { key: "300", label: "5 min" },
                                { key: "900", label: "15 min" },
                                { key: "1800", label: "30 min" },
                                { key: "3600", label: "1 h" }
                            ]
                            current: String(root.selectedImageRotationSeconds)
                            onSelected: (key) => root.setWidgetOption(root.selectedId, { rotationSeconds: Number(key) })
                        }

                        VitrailField {
                            objectName: "studioImageCaptionField"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedImageEffectiveStyle === "polaroid"
                                     || root.selectedImageEffectiveStyle === "rounded"
                            enabled: !root.busy
                            label: root.t("image.inspector.caption")
                            placeholder: root.t("image.inspector.captionPlaceholder")
                            text: root.selectedImageCaption
                            onAccepted: root.setWidgetOption(root.selectedId, { caption: text })
                            onTextChanged: {
                                if (text !== root.selectedImageCaption)
                                    root.setWidgetOption(root.selectedId, { caption: text })
                            }
                        }

                        VitrailSlider {
                            objectName: "studioImageBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedImageEffectiveStyle === "polaroid"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 0
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedImageBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption(root.selectedId, { bgOpacity: Math.round(value) / 100 })
                        }
                    }

                    // Audio visualizer controls (placement, color mode, rotation, W×H / edge height)
                    ColumnLayout {
                        objectName: "studioVisualizerInspector"
                        Layout.fillWidth: true
                        visible: root.selectedId === "visualizer"
                        spacing: VitrailTokens.gap("sm")

                        VitrailSelect {
                            objectName: "studioVisualizerPlacementSelect"
                            Layout.fillWidth: true
                            enabled: !root.busy
                            label: root.t("visualizer.inspector.placement")
                            options: root.visualizerPlacementOptions()
                            current: root.selectedVisualizerPlacement
                            onSelected: (key) => root.setWidgetOption("visualizer", { placement: key })
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            text: root.t("visualizer.inspector.colorMode")
                        }

                        VitrailSegmented {
                            objectName: "studioVisualizerColorModeSeg"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            enabled: !root.busy
                            options: [
                                { key: "frame", label: root.t("visualizer.colorMode.frame") },
                                { key: "theme", label: root.t("visualizer.colorMode.theme") },
                                { key: "gradient", label: root.t("visualizer.colorMode.gradient") }
                            ]
                            current: root.selectedVisualizerColorMode
                            onSelected: (key) => root.setWidgetOption("visualizer", { colorMode: key })
                        }

                        VitrailSlider {
                            objectName: "studioVisualizerThicknessSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: root.selectedVisualizerEdgeMode
                            enabled: !root.busy
                            label: root.t("visualizer.inspector.thickness")
                            suffix: " px"
                            from: 36
                            to: 400
                            stepSize: 4
                            value: root.selectedVisualizerThickness
                            onMoved: (value) => root.setWidgetOption("visualizer", { h: Math.round(value) })
                        }

                        VitrailSlider {
                            objectName: "studioVisualizerRotationSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: !root.selectedVisualizerEdgeMode
                            enabled: !root.busy
                            label: root.t("visualizer.inspector.rotation")
                            suffix: "°"
                            from: 0
                            to: 360
                            stepSize: 1
                            value: root.selectedVisualizerRotation
                            onMoved: (value) => root.setWidgetOption("visualizer", { rotation: Math.round(value) % 360 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: !root.selectedVisualizerEdgeMode
                            spacing: VitrailTokens.gap("xs")

                            Repeater {
                                model: [0, 90, 180, 270]

                                delegate: VitrailButton {
                                    required property int modelData

                                    objectName: "studioVisualizerAngle-" + modelData
                                    Layout.fillWidth: true
                                    variant: root.selectedVisualizerRotation === modelData ? "tonal" : "outlined"
                                    size: "sm"
                                    text: modelData + "°"
                                    enabled: !root.busy
                                    onClicked: root.setWidgetOption("visualizer", { rotation: modelData })
                                }
                            }
                        }

                        VitrailSlider {
                            objectName: "studioVisualizerWidthSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: !root.selectedVisualizerEdgeMode
                            enabled: !root.busy
                            label: root.t("visualizer.inspector.width")
                            suffix: " px"
                            from: 80
                            to: Math.max(1920, root.monitorWidth || 1920)
                            stepSize: 10
                            value: root.selectedVisualizerWidth
                            onMoved: (value) => root.setWidgetOption("visualizer", { w: Math.round(value) })
                        }

                        VitrailSlider {
                            objectName: "studioVisualizerHeightSlider"
                            Layout.fillWidth: true
                            size: "sm"
                            visible: !root.selectedVisualizerEdgeMode
                            enabled: !root.busy
                            label: root.t("visualizer.inspector.height")
                            suffix: " px"
                            from: 40
                            to: Math.max(1080, root.monitorHeight || 1080)
                            stepSize: 10
                            value: root.selectedVisualizerHeight
                            onMoved: (value) => root.setWidgetOption("visualizer", { h: Math.round(value) })
                        }

                        VitrailSlider {
                            objectName: "studioVisualizerBgOpacitySlider"
                            Layout.fillWidth: true
                            size: "sm"
                            enabled: !root.busy
                            label: root.t("media.bgOpacity")
                            suffix: "%"
                            from: 10
                            to: 100
                            stepSize: 5
                            value: Math.round(root.selectedVisualizerBgOpacity * 100)
                            onMoved: (value) => root.setWidgetOption("visualizer", { bgOpacity: Math.round(value) / 100 })
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.selectedVisualizerColorMode !== "gradient"
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "palette"
                                size: "sm"
                                tone: "muted"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("visualizer.inspector.adaptiveTint")
                            }

                            VitrailSwitch {
                                objectName: "studioVisualizerAdaptiveTintSwitch"
                                enabled: !root.busy
                                checked: root.selectedVisualizerAdaptiveTint
                                onToggled: (value) => root.setWidgetOption("visualizer", { adaptiveTint: value })
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailIcon {
                                icon: "visibility_off"
                                size: "sm"
                                tone: "muted"
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                text: root.t("visualizer.inspector.hideOnSilence")
                            }

                            VitrailSwitch {
                                objectName: "studioVisualizerHideOnSilenceSwitch"
                                enabled: !root.busy
                                checked: root.selectedVisualizerHideOnSilence
                                onToggled: (value) => root.setWidgetOption("visualizer", { hideOnSilence: value })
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

                // --- Placed Widgets List -------------------------------------
                ColumnLayout {
                    objectName: "studioPlacedWidgetsList"
                    Layout.fillWidth: true
                    visible: root.placed && root.placed.length > 0
                    spacing: VitrailTokens.popup.rowGap

                    Repeater {
                        model: root.placed

                        delegate: Rectangle {
                            id: placedRow

                            required property var modelData
                            required property int index

                            readonly property var widgetMeta: Registry.find(placedRow.modelData.id, root.surface)
                            readonly property bool selected: root.selectedId === placedRow.modelData.id
                            readonly property bool isFirst: placedRow.index === 0
                            readonly property bool isLast: placedRow.index === (root.placed ? root.placed.length - 1 : 0)

                            objectName: "studioPlacedWidget-" + placedRow.modelData.id
                            Layout.fillWidth: true
                            implicitHeight: placedRowLayout.implicitHeight + 2 * VitrailTokens.gap("xs")
                            topLeftRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            topRightRadius: isFirst ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            bottomLeftRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            bottomRightRadius: isLast ? VitrailTokens.popup.rowRadiusOuter : VitrailTokens.popup.rowRadiusInner
                            color: placedRow.selected
                                   ? VitrailTokens.solid("primary", placedHover.hovered
                                                                    ? VitrailTokens.popup.cardActiveHoverAlpha
                                                                    : VitrailTokens.popup.cardActiveAlpha)
                                   : VitrailTokens.solid("foreground", placedHover.hovered
                                                                       ? VitrailTokens.popup.cardHoverAlpha
                                                                       : VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: placedRow.selected
                                          ? VitrailTokens.color("primary")
                                          : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                            HoverHandler {
                                id: placedHover
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                            }

                            RowLayout {
                                id: placedRowLayout

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: VitrailTokens.gap("sm")
                                anchors.rightMargin: VitrailTokens.gap("xs")
                                spacing: VitrailTokens.gap("sm")

                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: placedLeftRow.implicitHeight

                                    RowLayout {
                                        id: placedLeftRow

                                        anchors.fill: parent
                                        spacing: VitrailTokens.gap("sm")

                                        VitrailIcon {
                                            pixelSize: 16
                                            icon: placedRow.widgetMeta ? placedRow.widgetMeta.icon : "widgets"
                                            tone: placedRow.selected ? "primary" : "muted"
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "label"
                                            fontWeight: placedRow.selected ? "demibold" : "medium"
                                            elide: Text.ElideRight
                                            text: root.labelOf(placedRow.modelData.id)
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectWidget(placedRow.modelData.id)
                                    }
                                }

                                VitrailButton {
                                    objectName: "studioPlacedWidgetDelete-" + placedRow.modelData.id
                                    visible: {
                                        var m = Registry.find(placedRow.modelData.id, root.surface)
                                        return !(m && m.locked === true)
                                    }
                                    variant: "text"
                                    tone: "error"
                                    size: "sm"
                                    icon: "close"
                                    enabled: !root.busy
                                    onClicked: root.removeWidget(placedRow.modelData.id)
                                }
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

                            readonly property bool isImage: catalogCard.modelData.id === "image"
                            readonly property int placedCount: catalogCard.isImage
                                                               ? root.imageCount()
                                                               : (root.isPlaced(catalogCard.modelData.id) ? 1 : 0)
                            readonly property bool added: catalogCard.placedCount > 0
                            readonly property bool canAddMore: catalogCard.isImage && catalogCard.placedCount < Layouts.MAX_IMAGE_INSTANCES
                            readonly property bool selected: catalogCard.isImage
                                                           ? Registry.isImage(root.selectedId)
                                                           : root.selectedId === catalogCard.modelData.id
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
                                enabled: !root.busy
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
                                                    text: catalogCard.isImage
                                                          ? String(catalogCard.placedCount)
                                                          : root.t("studio.widgets.added")
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (catalogCard.isImage) {
                                                if (catalogCard.canAddMore)
                                                    root.addWidget("image", "")
                                                else if (catalogCard.placedCount > 0)
                                                    root.selectWidget(root.firstPlacedImageId())
                                            } else if (catalogCard.added) {
                                                root.selectWidget(catalogCard.modelData.id)
                                            } else {
                                                root.addWidget(catalogCard.modelData.id, "")
                                            }
                                        }
                                    }
                                }

                                VitrailButton {
                                    objectName: "studioWidgetCatalogAction-" + catalogCard.modelData.id
                                    readonly property bool isLocked: catalogCard.modelData.locked === true
                                    variant: catalogCard.isImage ? "tonal" : (isLocked ? "plain" : (catalogCard.added ? "text" : "tonal"))
                                    tone: catalogCard.isImage ? "primary" : (isLocked ? "secondary" : (catalogCard.added ? "error" : "primary"))
                                    size: "sm"
                                    icon: catalogCard.isImage ? "add" : (isLocked ? "lock" : (catalogCard.added ? "close" : "add"))
                                    enabled: !root.busy && !isLocked
                                             && (!catalogCard.isImage || catalogCard.canAddMore)
                                    onClicked: {
                                        if (catalogCard.isImage)
                                            root.addWidget("image", "")
                                        else if (catalogCard.added)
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
                    visible: root.placed && root.placed.length > 0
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
