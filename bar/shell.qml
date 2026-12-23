import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Notifications
import Quickshell.Services.Polkit
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "kit"
import "kit/base"
import "kit/composed"
import "kit/frame.js" as Frame
import "kit/visualiser.js" as VisualiserJS
import "kit/modes.js" as ModesJS
import "kit/presets.js" as PresetsJS
import "effects.js" as Effects
import "hyprland.js" as Hyprl
import "prefs.js" as Prefs
import "desktop/editorprefs.js" as EditorPrefs
import "desktop/studioSession.js" as StudioSession
import "barview.js" as BarView
import "layouts.js" as Layouts
import "elements.js" as Elements
import "updates/updates.js" as Updates
import "disks/disks.js" as Disks
import "containers/containers.js" as Containers
import "shortcuts/shortcuts.js" as ShortcutsJS
import "brightness/brightness.js" as Brightness
import "health/health.js" as Health
import "privacy/privacy.js" as Privacy
import "weather/weather.js" as Weather
import "market/market.js" as Market
import "popup.js" as Popup
import "wallpapermonitors.js" as WallpaperMonitors
import "kit/wallpaper.js" as WallpaperTransition
import "clock"
import "capture"
import "keyboard"
import "keyboard/keyboard.js" as Keyboard
import "keyboard/wtype.js" as Wtype
import "devices"
import "devices/devices.js" as DevicesJS
import "dialogs"
import "launcher"
import "network"
import "tray"
import "notifications"
import "notifications/notifications.js" as Notifications
import "notes/notes.js" as Notes
import "greeting/greeting.js" as GreetingJS
import "countdown/countdown.js" as CountdownJS
import "worldclock/worldclock.js" as WorldClockJS
import "clipboard"
import "dashboard"
import "desktop"
import "lock/lock.js" as LockJS
import "desktop/policy.js" as DesktopPolicy
import "dock"
import "dock/dock.js" as DockJS
import "workspaces"
import "workspaces/workspaces.js" as Workspaces
import "overview"
import "overview/overview.js" as OverviewJS
import "window"
import "droplet"
import "droplet/droplet.js" as DropletJS
import "binds"
import "media"
import "media/media.js" as MediaJS
import "widgets"
import "launcher/commands.js" as Commands
import "launcher/desktop.js" as LauncherDesktop
import "clipboard/clipboard.js" as Clipboard
import Quickshell.Services.Mpris
import "clipboard/colors.js" as Colors
import "toggles/toggles.js" as Toggles
import "network/connection.js" as Connection
import "network/vpn.js" as Vpn
import "modes/modes_ui.js" as ModesUI
import "osd"
import "osd/osd.js" as Osd
import "session"
import "session/actions.js" as Session
import "volume"
import "updates"
import "disks"
import "containers"
import "battery"
import "brightness"
import "resources"
import "resources/resources.js" as Resources
import "netusage"
import "health"
import "privacy"
import "weather"
import "market"
import "downloads"
import "clipboardbar"
import "colorpicker"
import "colorpicker/colorpicker.js" as ColorPicker
import "pomodoro"
import "notes"
import "dnd"
import "caffeine"
import "modes"
import "dnd/dnd.js" as Dnd
import "caffeine/caffeine.js" as Caffeine
import "lock"
import "screensaver"
import "screensaver/screensaver.js" as ScreensaverJS

// Vitrail desktop layer, per monitor: wallpaper, screen frame, system bar and
// side panel. The preference files are watched, so the settings window applies live.
//
//   vitrail-bar ipc call clipboard toggle       (emoji, colors, pick, close)
//   vitrail-bar ipc call notifications toggle   (close)
ShellRoot {
    id: shell

    // A start-up trace, off unless asked for: VITRAIL_STARTUP_TRACE=1
    // vitrail-bar, then read the "[startup]" lines.
    readonly property bool startupTrace: Quickshell.env("VITRAIL_STARTUP_TRACE") === "1"
    readonly property real startupAt: Date.now()
    function startupMark(label) {
        if (shell.startupTrace)
            console.log("[startup]", Date.now() - shell.startupAt, label)
    }

    // One INI file per area (vitrail/prefs.map), merged into `prefs`.
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME")
                                         || Quickshell.env("HOME") + "/.config") + "/vitrail"
    property var prefFiles: []
    property var prefParts: ({})
    onPrefPartsChanged: {
        if (shell.prefFiles.length > 0
                && Object.keys(shell.prefParts).length === shell.prefFiles.length)
            shell.startupMark("preferences ready")
    }
    readonly property var prefs: Prefs.merge(shell.prefParts, shell.prefFiles)
    // Every key bar.ini may hold, from vitrail/prefs.map: the editor's
    // preference model covers one before it has ever been written.
    property string prefsMapText: ""
    readonly property var barPrefKeys: Prefs.keysOf(shell.prefsMapText, "bar")
    // The bar editor's preferences (bar/desktop/editorprefs.js): reads follow
    // the files, writes go through the CLI like every other one. The revision
    // lets a control follow its own write before the file reloads.
    property int editorPrefRevision: 0
    readonly property var editorPrefs: EditorPrefs.model(
        shell.prefs, shell.barPrefKeys,
        function (key, value) {
            shell.markEditKey(key)
            shell.prefs[key] = value
            shell.setPref(key, String(value))
            shell.editorPrefRevision++
        },
        function () { return shell.editorPrefRevision })
    property bool popupOpen: false
    property string popupKind: ""
    // The tray app whose menu is open beside the tray popup (a card of its own).
    // Another popup kind or screen, or closing the popup, closes it.
    property var trayMenuItem: null
    onPopupKindChanged: shell.trayMenuItem = null
    onPopupScreenChanged: shell.trayMenuItem = null
    // The screen whose bar opened the popup: only its layer shows it.
    property var popupScreen: null
    // The rect (screen coordinates) of the button the popup grows from.
    property rect popupAnchor: Qt.rect(0, 0, 0, 0)
    readonly property real popupAnchorX: shell.popupAnchor.x + shell.popupAnchor.width / 2
    readonly property real popupAnchorY: shell.popupAnchor.y + shell.popupAnchor.height / 2
    // Where the pointer last was, in screen coordinates, on the popup layer
    // and on the bar, and which screen saw it. The popup closes only when the
    // pointer is on neither (or on the bar, away from its own button): over an
    // app it is on no tracked surface, which is exactly "outside".
    property var popupPointerScreen: null
    property point popupPointerAt: Qt.point(-1, -1)
    property var barPointerScreen: null
    property point barPointerAt: Qt.point(-1, -1)
    // Per screen name, the monitor scope that owns its bar (anchorFor).
    property var monitors: ({})
    property var strings: ({})
    property bool notificationsOpen: false
    // Do Not Disturb: arrivals are listed, never toasted. Writable, because
    // the panel's button flips it; the preference keeps it across reloads.
    property bool dnd: Notifications.enabled(shell.prefs.notificationDnd)
    // The quick-notes widget's text: one JSON array on a single line.
    property string notes: shell.prefs.quickNotes || ""
    // The greeting widget's daily habits JSON array and formatted username.
    property string dailyHabits: shell.prefs.dailyHabits || ""
    property string countdownEvents: shell.prefs.countdownEvents || ""
    property string worldClockCities: shell.prefs.worldClockCities || ""
    property string desktopShortcuts: shell.prefs.desktopShortcuts || ""
    readonly property var installedApps: {
        var entries = DesktopEntries.applications.values
        var out = []
        for (var i = 0; i < entries.length; i++) {
            var e = entries[i]
            if (!e || e.noDisplay)
                continue
            var id = String(e.id || "")
            var name = String(e.name || id)
            var iconName = String(e.icon || "")
            var iconPath = iconName === "" ? "" : (/^(\/|file:|qrc:)/.test(iconName) ? iconName : Quickshell.iconPath(iconName, true))
            var generic = String(e.genericName || e.comment || "")
            out.push({ id: id, name: name, icon: iconName, iconPath: iconPath, subtitle: generic })
        }
        out.sort(function (a, b) { return a.name.localeCompare(b.name) })
        return out
    }
    readonly property var desktopShortcutIcons: {
        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
        var out = ({})
        var entries = DesktopEntries.applications.values
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            if (!item || item.kind !== "app")
                continue
            var iconName = String(item.icon || "")
            if (iconName === "" || iconName === "apps") {
                var entry = shell.desktopEntryForDockApp({ id: item.target, desktop: item.target, icon: item.icon })
                iconName = entry && entry.icon ? String(entry.icon) : ""
                if (iconName === "")
                    iconName = Workspaces.iconFor(entries, item.target)
            }
            if (iconName !== "")
                out[item.target] = /^(\/|file:|qrc:)/.test(iconName) ? iconName : Quickshell.iconPath(iconName, true)
        }
        return out
    }
    property var worldClockOffsets: ({})
    onWorldClockCitiesChanged: shell.refreshWorldClockOffsets()
    property string userName: GreetingJS.formatUserName(Quickshell.env("USER") || "")
    // The monitor the panel was opened on. It stays there whatever the focus
    // does, until it is opened on another one.
    property var notificationsScreen: null
    // Caffeine: Quickshell's idle inhibitor, only while the element asked for
    // it. It is session state; `caffeineMinutes` is the only preference.
    property bool caffeineOn: false
    property double caffeineUntil: 0
    property bool caffeineInhibiting: false
    readonly property int dndDefaultMinutes: Dnd.minutesOf(
        shell.prefNumber("dndDefaultMinutes", Dnd.DEFAULT_MINUTES))
    readonly property int caffeineDuration: Caffeine.minutesOf(
        shell.prefNumber("caffeineMinutes", Caffeine.DEFAULT_MINUTES))

    // The in-place desktop editor (right-click → Edit): every monitor shows it,
    // while one global flag drives the bar, the notification panel and the
    // toasts (bar/desktop/policy.js). The initiating monitor keeps the desktop
    // document; the bar and panel documents are global. The local document is
    // the edited one until the preference file catches up, so two quick drags
    // never lose a change.
    property bool editMode: false
    property var editScreen: null
    // The tab the editor shows. One value for every monitor's editor, so the
    // bar, dock and panel tabs (global documents) can stay on the screen that
    // opened the editor while the desktop tab follows sync.
    property string editTab: "desktop"
    // The element whose block the Bar tab's Elements sub-tab opens (a popup's
    // gear lands on it); "" is none.
    property string editElement: ""
    property string desktopEditLayout: ""
    property string lockscreenEditLayout: ""
    property string aodEditLayout: ""
    property var imageFolderCache: ({})
    property var imageScanQueue: []
    onPrefsChanged: shell.refreshImageFolderCache()
    onDesktopEditLayoutChanged: shell.refreshImageFolderCache()
    onLockscreenEditLayoutChanged: shell.refreshImageFolderCache()
    onEditModeChanged: shell.refreshImageFolderCache()
    property string editSurface: "desktop"
    property bool editBusy: false
    property string barEditLayout: ""
    property string panelEditLayout: ""
    // The bar's per-monitor placements while the editor is open (bar.ini
    // `barMonitors`), so a selector moves the bar before the file reloads.
    property string barMonitorsEditLayout: "{}"
    property var editSnapshot: null
    property var editTouchedKeys: ({})
    // The right-click menu and the point it came from.
    property bool desktopMenuOpen: false
    property var desktopMenuScreen: null
    property real desktopMenuX: 0
    property real desktopMenuY: 0
    readonly property bool desktopMenuEnabled: shell.prefBool("desktopMenu", true)
    property bool dockMenuOpen: false
    property var dockMenuApp: null
    property var dockMenuScreen: null
    property rect dockMenuRect: Qt.rect(0, 0, 0, 0)

    // What the notification centre remembers, in its own file
    // (vitrail/notify.py): the rows, the per-app counts and the snoozes. A
    // snoozed notification leaves the list and comes back when its time is up;
    // the file is written on the process's stdin, out of the argument limit.
    readonly property string notifyStore: (Quickshell.env("XDG_STATE_HOME")
                                           || Quickshell.env("HOME") + "/.local/state") + "/vitrail/notifications.json"
    readonly property bool snoozeEnabled: shell.prefs.notificationSnooze === undefined
                                           || Notifications.enabled(shell.prefs.notificationSnooze)
    property string storedNotifications: ""
    property bool restoringNotifications: false
    // The two lists the panel opens (so the IPC drives them).
    property bool notificationsMutedShown: false
    property bool notificationsStatsShown: false

    // The clipboard history: the card opens at the pointer on the focused
    // monitor, with the keyboard while it is up.
    property bool clipboardOpen: false
    property var clipboardScreen: null
    property int clipboardX: 0
    property int clipboardY: 0
    property var clipboardEntries: []
    property var clipboardThumbs: ({})
    property var clipboardPending: ({})
    // What the hover card shows for text entries, by id (cleared at every opening).
    property var clipboardPreviews: ({})
    // The other two tabs: the emoji set, and the colour tab's state.
    property var clipboardEmojis: []
    // Loaded the first time the emoji tab opens: assets/emoji.json is 520 KB
    // and parsing it is no part of drawing the bar.
    property string emojiPath: ""
    property var clipboardRecent: Colors.recentFrom(shell.prefs.clipboardColors)
    property string clipboardColor: ""
    property string clipboardFormat: "hex"
    // The tab the next opening shows: the IPC picks it.
    property string clipboardMode: "history"

    // The quick toggles: the system's own state, read back after every change.
    property bool wifiOn: false
    property bool bluetoothOn: false
    property bool bluetoothPresent: false
    property bool micMuted: false
    property bool airplaneOn: false

    // The power profile the connection chip shows.
    property string powerProfile: "balanced"

    // The live keyboards (`hyprctl devices -j`), for the layout chip, its
    // switcher and the on-screen keyboard, and the keys waiting to be typed.
    property var keyboards: []
    property var keyQueue: []
    readonly property bool keyboardShown: shell.prefBool("barKeyboard", true)
    // The floating on-screen keyboard and the screen it was opened on.
    property bool keyboardOskOpen: false
    property var keyboardOskScreen: null

    // The link's latency and traffic, read once for the whole bar (the two
    // chips and the two popups show the same measure). The preference turns
    // the reading off, not just the line.
    property var linkStats: ({})
    readonly property bool linkStatsShown: shell.prefBool("networkMetrics", true)
    onLinkStatsShownChanged: if (!shell.linkStatsShown) shell.linkStats = ({})

    // Bluetooth: `vitrail.network bluetooth` prints the adapter, its power and
    // its devices; the chip and the connection popup's Bluetooth tab share it.
    property var bluetoothDevices: ({})
    // VPN tunnels from `vitrail-vpn list --json`, shared with quick toggles.
    property var vpnConnections: []
    readonly property bool vpnActive: Vpn.active(shell.vpnConnections) !== null

    function refreshPowerProfile() {
        powerRead.run(Commands.powerProfile(), "")
    }

    function refreshKeyboards() {
        if (!keyboardRead.running)
            keyboardRead.running = true
    }

    function readKeyboards(text) {
        shell.keyboards = Keyboard.parse(text)
    }

    // The chosen layout goes first, so it becomes the active one while the
    // other layouts stay a switch away.
    function applyKeyboardLayout(layout) {
        var order = Keyboard.orderFor(shell.keyboards, layout)
        keyboardWrite.run(Keyboard.switchCommand(order.layout, order.variant), layout)
    }

    // Keys arrive faster than one `wtype` exits: they wait their turn, so
    // "hola" never reaches the focused window out of order.
    function typeKey(argv) {
        if (!argv || argv.length === 0)
            return
        shell.keyQueue.push(argv)
        if (!oskType.running)
            shell.runNextKey()
    }

    function typeText(text) {
        if (String(text || "") !== "")
            shell.typeKey(Wtype.typed(text))
    }

    function typeKeyName(name) {
        if (String(name || "") !== "")
            shell.typeKey(Wtype.key(name))
    }

    function runNextKey() {
        var next = shell.keyQueue.shift()
        if (!next)
            return
        oskType.command = next
        oskType.running = true
    }

    // The floating keyboard: bottom centre of the focused screen, independent
    // of the bar and its button. It never takes the keyboard focus.
    function openKeyboardOsk() {
        var target = shell.focusedScreen || shell.primaryScreen
        if (!target)
            return
        shell.closePopup()
        shell.keyboardOskScreen = target
        shell.keyboardOskOpen = true
        shell.refreshKeyboards()
        shell.grabKeyboardEscape(true)
    }

    function closeKeyboardOsk() {
        if (!shell.keyboardOskOpen)
            return
        shell.keyboardOskOpen = false
        shell.keyboardOskScreen = null
        shell.grabKeyboardEscape(false)
    }

    function toggleKeyboardOsk() {
        if (shell.keyboardOskOpen)
            shell.closeKeyboardOsk()
        else
            shell.openKeyboardOsk()
    }

    // Without keyboard focus the window cannot see Escape, so a Hyprland bind
    // closes it while it is up. The bind is reused and only enabled meanwhile.
    function grabKeyboardEscape(active) {
        oskEscape.run(["hyprctl", "eval", active
            ? 'if _vitrail_osk_esc then _vitrail_osk_esc:set_enabled(true) else _vitrail_osk_esc = hl.bind("ESCAPE", hl.dsp.exec_cmd("vitrail-bar ipc -i ' + Quickshell.instanceId + ' call keyboard close"), { description = "vitrail/keyboard-close" }) end'
            : 'if _vitrail_osk_esc then _vitrail_osk_esc:set_enabled(false) end'], "")
    }

    function refreshToggles() {
        wifiRead.run(Commands.wifiState(), "")
        btRead.run(Commands.bluetoothState(), "")
        micRead.run(Commands.micState(), "")
        airplaneRead.run(Commands.airplaneState(), "")
    }

    function toggleQuick(key) {
        if (key === "wifi")
            wifiWrite.run(Commands.wifiSet(!shell.wifiOn), "")
        else if (key === "bluetooth")
            btWrite.run(Commands.bluetoothSet(!shell.bluetoothOn), "")
        else if (key === "mic")
            micWrite.run(Commands.micToggle(), "")
        else if (key === "airplane")
            airplaneWrite.run(Commands.airplaneSet(!shell.airplaneOn), "")
        else if (key === "dnd") {
            shell.dnd = !shell.dnd
            shell.setPref("notificationDnd", shell.dnd ? "true" : "false")
        } else if (key === "caffeine") {
            shell.toggleCaffeine()
        } else if (key === "dark") {
            shell.setPref("appearance", VitrailTokens.dark ? "light" : "dark")
        } else if (key === "vpn") {
            shell.togglePopup("vpn", null, shell.focusedScreen)
        } else if (key === "modes") {
            shell.togglePopup("modes", null, shell.focusedScreen)
        }
    }

    // Now playing: the players the bar follows, one per application. An app
    // can expose several MPRIS services (Firefox: its own, the browser
    // integration, and the playerctld proxy); they share a desktop entry, so
    // that keys the app (then the identity, then the bus name), lowercased. The
    // playerctld proxy only mirrors whichever player is active, so it is
    // skipped. Of the instances of one app, the one playing wins.
    readonly property var mprisPlayers: {
        var all = Mpris.players.values
        var at = ({})
        var out = []
        for (var i = 0; i < all.length; i++) {
            var item = all[i]
            if ((item.dbusName || "").indexOf("playerctld") >= 0)
                continue
            var key = (item.desktopEntry || item.identity || item.dbusName || "").trim().toLowerCase()
            if (at[key] === undefined) {
                at[key] = out.length
                out.push(item)
            } else if (item.isPlaying && !out[at[key]].isPlaying) {
                out[at[key]] = item
            }
        }
        return out
    }
    property int mprisIndex: 0
    readonly property var mprisPlayer: shell.mprisPlayers.length > 0
                                        ? shell.mprisPlayers[Math.min(shell.mprisIndex, shell.mprisPlayers.length - 1)]
                                        : null
    onMprisPlayersChanged: if (shell.mprisIndex >= shell.mprisPlayers.length)
        shell.mprisIndex = 0

    // The mode the next launcher opens in (see the launcher IPC).
    property string launcherMode: ""
    // The full-screen launcher: open, and on which screen.
    property bool launcherOpen: false
    // What the last scan found when the launcher opened: its list, plus any
    // app installed while the shell was running.
    property var launcherScanned: []
    property var launcherScreen: null
    // The launch droplet: the request one monitor is drawing, the addresses
    // Hyprland already knew when it began, and the monitor that owns it.
    property var launchRequest: null
    property var launchKnown: []
    property var launchScreen: null
    // Closing drops wait in FIFO order; one active launch does not discard them.
    property var closeRequest: null
    property var closeQueue: []
    // Every live toplevel by address, kept fresh so a close can animate from
    // the rect the window had while it lived. `liveWarm` ignores the first
    // second, which would look like every open window had just appeared.
    property var liveRects: ({})
    property bool liveWarm: false
    // An active close finishes before a newer launch takes the overlay.
    readonly property var dropletRequest: shell.closeRequest || shell.launchRequest

    // Full-screen workspace overview (Expose), across monitors or on the focused one.
    property bool overviewOpen: false
    property var overviewScreen: null

    function closeOverview() {
        shell.overviewOpen = false
    }

    function toggleOverview(screen) {
        if (shell.editMode)
            return
        var target = screen || shell.focusedScreen
        if (shell.overviewOpen && (!screen || shell.overviewScreen === target)) {
            shell.closeOverview()
            return
        }
        shell.closeDockMenu()
        shell.closeDesktopMenu()
        shell.closePopup()
        shell.launcherOpen = false
        shell.sessionOpen = false
        shell.clipboardOpen = false
        shell.overviewScreen = target
        shell.overviewOpen = true
    }

    // Left click and Super: the full-screen launcher on that monitor (the
    // focused one without a screen); the popout is the right click.
    function toggleLauncher(screen, mode) {
        if (shell.editMode)
            return
        var target = screen || shell.focusedScreen
        if (shell.launcherOpen && shell.launcherScreen === target && !mode) {
            shell.launcherOpen = false
            return
        }
        // Every opening re-reads the application folders, so an app installed
        // while the shell was running shows up.
        launcherScan.run(Commands.scanDesktop(), "")
        shell.closeDockMenu()
        shell.closePopup()
        shell.closeOverview()
        shell.sessionOpen = false
        shell.launcherMode = ""
        shell.launcherMode = mode || ""
        shell.launcherScreen = target
        shell.launcherOpen = true
    }

    // True for the first frames after a closed popout opens: it appears in
    // place instead of gliding in from wherever the last one was.
    property bool popupOpening: false
    // The open popup was moved there by hovering its button: the next click on
    // that button confirms it instead of closing it.
    property bool popupByHover: false

    // Opens the panel on `screen` (the monitor whose hot zone asked, or the
    // focused one), and moves it there if it was open somewhere else. A
    // fullscreen window and the in-place editor do not allow it: their policy
    // owns the panel (bar/desktop/policy.js).
    function openNotifications(screen) {
        var target = screen || shell.focusedScreen || shell.primaryScreen
        var monitor = target ? shell.monitors[target.name] : null
        if (shell.editMode || (monitor && monitor.fullscreen))
            return
        if (target)
            shell.notificationsScreen = target
        shell.notificationsOpen = true
    }

    // The bell beside the launcher: open on this monitor, close the same one.
    function toggleNotifications(screen) {
        if (shell.notificationsOpen && shell.notificationsScreen === screen)
            shell.notificationsOpen = false
        else
            shell.openNotifications(screen)
    }

    // A right click on the bell: silence for an hour (or turn it off when it
    // was already on). The preference keeps it across a reload; the timer
    // below ends it.
    function toggleNotificationMute() {
        if (shell.dnd) {
            shell.dnd = false
            shell.setPref("notificationDnd", "false")
            shell.setPref("notificationMuteUntil", "0")
            return
        }
        shell.dnd = true
        shell.setPref("notificationDnd", "true")
        shell.setPref("notificationMuteUntil", String(Date.now() + 60 * 60 * 1000))
    }

    function expireNotificationMute() {
        var until = Number(shell.prefs.notificationMuteUntil || 0)
        if (!(until > 0) || Date.now() < until)
            return
        shell.setPref("notificationMuteUntil", "0")
        if (shell.dnd) {
            shell.dnd = false
            shell.setPref("notificationDnd", "false")
        }
    }

    // --- Do Not Disturb: the element writes the notifications layer's keys ---
    // `minutes` 0 means until tomorrow at 08:00, the moment a snoozed
    // notification comes back. The expiry timer above ends a timed silence.
    function setDnd(on, minutes) {
        shell.dnd = on
        shell.setPref("notificationDnd", on ? "true" : "false")
        shell.setPref("notificationMuteUntil",
                      on ? String(Dnd.untilFor(minutes, Date.now())) : "0")
    }

    // A left or middle click on the moon and the popup's switch.
    function toggleDnd() {
        if (Dnd.state(shell.dnd, shell.prefs.notificationMuteUntil, Date.now()).on)
            shell.setDnd(false)
        else
            shell.setDnd(true, shell.dndDefaultMinutes)
    }

    function setDndDuration(minutes) {
        var value = Dnd.minutesOf(minutes)
        shell.setPref("dndDefaultMinutes", String(value))
        shell.setDnd(true, value)
    }

    function setDndApps(text) {
        shell.prefs.notificationUrgentApps = String(text || "")
        shell.setPref("notificationUrgentApps", String(text || ""))
    }

    function setDndBypass(on) {
        shell.prefs.notificationUrgentBypass = on === true
        shell.setPref("notificationUrgentBypass", on ? "true" : "false")
    }

    // --- caffeine: the IdleInhibitor on the primary bar surface --------------
    function startCaffeine(minutes) {
        shell.caffeineUntil = Caffeine.untilFor(minutes, Date.now())
        shell.caffeineOn = true
    }

    function stopCaffeine() {
        shell.caffeineOn = false
        shell.caffeineUntil = 0
    }

    // A left or middle click on the cup and the popup's switch.
    function toggleCaffeine() {
        if (Caffeine.state(shell.caffeineOn, shell.caffeineUntil, Date.now()).on)
            shell.stopCaffeine()
        else
            shell.startCaffeine(shell.caffeineDuration)
    }

    function setCaffeineDuration(minutes) {
        var value = Caffeine.minutesOf(minutes)
        shell.setPref("caffeineMinutes", String(value))
        shell.startCaffeine(value)
    }

    function expireCaffeine() {
        if (!shell.caffeineOn)
            return
        if (Caffeine.state(shell.caffeineOn, shell.caffeineUntil, Date.now()).on)
            return
        shell.stopCaffeine()
    }

    // The muted list and the stats share the panel's second slot.
    function toggleNotificationList(which) {
        if (which === "muted") {
            shell.notificationsMutedShown = !shell.notificationsMutedShown
            if (shell.notificationsMutedShown)
                shell.notificationsStatsShown = false
        } else {
            shell.notificationsStatsShown = !shell.notificationsStatsShown
            if (shell.notificationsStatsShown)
                shell.notificationsMutedShown = false
        }
    }

    // --- notifications: what their buttons ask for ---------------------------
    // copy, snooze, mute, mark as read, open an attachment. The id is the row
    // the card belongs to.
    function notificationAction(kind, value, id) {
        var row = toasts.row(id)
        if (kind === "copy") {
            var text = row ? row.summary + (row.body ? "\n" + row.body : "") : ""
            if (text !== "") {
                shell.copyText(text)
                toasts.markActed(id)
            }
        } else if (kind === "snooze") {
            if (shell.snoozeEnabled)
                toasts.snooze(id, value)
        } else if (kind === "mute") {
            shell.toggleMute(row ? row.appName : "")
            toasts.markActed(id)
        } else if (kind === "unmute") {
            shell.toggleMute(value)
        } else if (kind === "read") {
            toasts.dismiss(id)
        } else if (kind === "open") {
            shell.openAttachment(value)
        } else if (kind === "updates") {
            // The updates notice's own button: the element's popup, on the
            // focused monitor, instead of a round trip over D-Bus to a sender
            // that has already exited.
            shell.notificationsOpen = false
            shell.openPopup("updates", null, null)
            toasts.markActed(id)
        }
    }

    // The app goes in or out of the muted list (comma-separated preference).
    function toggleMute(app) {
        if (!app)
            return
        var apps = Notifications.list(shell.prefs.notificationMuted)
        var at = apps.indexOf(app)
        if (at >= 0)
            apps.splice(at, 1)
        else
            apps.push(app)
        shell.setPref("notificationMuted", Notifications.joined(apps))
    }

    // What the store keeps of the centre, as one JSON text.
    function queueDocument() {
        return JSON.stringify(toasts.snapshot())
    }

    // Writing is debounced: a burst of arrivals is one file.
    function storeNotifications() {
        if (shell.restoringNotifications)
            return
        var text = shell.queueDocument()
        if (text === shell.storedNotifications)
            return
        shell.storedNotifications = text
        notifyWriter.pending = text
        if (!notifyWriter.running)
            notifyWriter.running = true
    }

    // The rows of an earlier session come back into the panel.
    function loadNotifications(text) {
        var document
        try {
            document = JSON.parse(text)
        } catch (error) {
            return
        }
        shell.restoringNotifications = true
        toasts.restore(document)
        shell.restoringNotifications = false
    }

    // The snoozes whose time is up come back as new notifications, one at a
    // time so none is lost.
    function wakeSnoozes() {
        var result = Notifications.dueSnoozes(shell.prefs.notificationSnoozes, Date.now())
        if (result.due.length === 0)
            return
        shell.setPref("notificationSnoozes", result.rest)
        for (var i = 0; i < result.due.length; i++)
            snoozeSend.pending.push(JSON.stringify(result.due[i]))
        shell.sendNextSnooze()
    }

    function sendNextSnooze() {
        if (snoozeSend.running)
            return
        var next = snoozeSend.pending.shift()
        if (next === undefined)
            return
        snoozeSend.exec(["python3", "-m", "vitrail.notify", "send", next])
    }

    // A notification of the bar's own, through the same server (and the same
    // queue) as a snooze that is due: it never takes the focus. `actions` is
    // the D-Bus pair list ("id", "label", …).
    function postNotification(summary, body, icon, actions) {
        snoozeSend.pending.push(JSON.stringify({
            app: "Vitrail",
            icon: icon || "notifications",
            summary: summary,
            body: body || "",
            actions: actions || []
        }))
        shell.sendNextSnooze()
    }

    // --- updates: one notice when new ones arrive ---------------------------
    // The first snapshot after start is the baseline and stays silent: a
    // machine that was off for a week must not fire a toast the moment the bar
    // loads, and an element the user never placed does not poll at all. After
    // that, one notice per growing set (never one per package, never while the
    // total stays the same), and its button opens this element's popup.
    function considerUpdates(snapshot) {
        var found = Updates.notice(shell.updatesSeen, snapshot)
        if (Updates.ready(snapshot))
            shell.updatesSeen = snapshot
        if (found.count === 0)
            return
        var summary = found.count === 1 ? shell.t("bar.updates.notify.one")
                                        : shell.t("bar.updates.notify").replace("%1", found.count)
        shell.postNotification(summary, shell.t("bar.updates.notify.body"), "update",
                               [Notifications.UPDATES_ACTION, shell.t("bar.updates.notify.action")])
    }

    // The popup's Update: the snapshot's argv (vitrail.updates.command) in the
    // user's terminal, never silently from the bar.
    // One argv, or a shell line the popup already quoted and joined.
    function runUpdates(command) {
        var line = Array.isArray(command)
                   ? command.map(Commands.quote).join(" ")
                   : String(command || "").trim()
        if (line === "")
            return
        Quickshell.execDetached(["kitty", "--hold", "sh", "-c", line])
        shell.closePopup()
    }

    // A pomodoro phase or a timer ran out.
    function timerFinished(kind, phase) {
        if (kind === "timer") {
            shell.postNotification(shell.t("dashboard.timer.done"),
                                   shell.t("dashboard.timer.done.body"), "timer")
            return
        }
        if (phase === "work")
            shell.postNotification(shell.t("dashboard.pomodoro.workDone"),
                                   shell.t("dashboard.pomodoro.workDone.body"), "coffee")
        else
            shell.postNotification(shell.t("dashboard.pomodoro.restDone"),
                                   shell.t("dashboard.pomodoro.restDone.body"), "work")
    }

    // Due countdown events notify once and optionally ring the arrival alarm.
    function checkCountdownAlerts() {
        var list = CountdownJS.parseEvents(shell.countdownEvents)
        if (list.length === 0)
            return
        var due = CountdownJS.dueEvents(list, new Date())
        if (due.length === 0)
            return
        var ids = []
        var playSound = false
        for (var i = 0; i < due.length; i++) {
            var ev = due[i]
            ids.push(ev.id)
            shell.postNotification(shell.t("countdown.alert.title"),
                                   CountdownJS.eventTitle(ev, shell.t),
                                   ev.icon || "hourglass_top")
            if (ev.alarm !== false)
                playSound = true
        }
        var updated = CountdownJS.markNotified(list, ids)
        shell.countdownEvents = CountdownJS.serializeEvents(updated)
        shell.setPref("countdownEvents", shell.countdownEvents)
        if (playSound && !shell.dnd && !countdownAlarmSound.running)
            countdownAlarmSound.running = true
    }

    // A picture or file attachment opens with the desktop's file manager; a
    // web link with the browser.
    function openAttachment(path) {
        var local = String(path || "")
        if (local === "")
            return
        if (local.indexOf("file://") === 0)
            local = decodeURIComponent(local.slice(7))
        if (!/^(\/|~)/.test(local)) {
            Qt.openUrlExternally(local)
            return
        }
        openPath.exec(["python3", "-m", "vitrail.files", "open", local])
    }

    function openClipboard(mode) {
        var screen = shell.focusedScreen
        if (!screen)
            return
        shell.closeOverview()
        shell.clipboardMode = mode || "history"
        if (shell.clipboardMode === "emoji")
            shell.ensureEmojis()
        shell.clipboardScreen = screen
        shell.clipboardPreviews = ({})
        shell.clipboardOpen = true
        cursorRun.run(["hyprctl", "cursorpos"], "")
        clipList.run(Commands.clipList(), "")
    }

    // The emoji tab asks for the set when it is shown, however it was opened.
    function ensureEmojis() {
        if (shell.emojiPath === "")
            shell.emojiPath = Quickshell.shellDir + "/../assets/emoji.json"
    }

    // The first time an image entry is on screen, its bytes go to a PNG the
    // Image can load; the path is kept so it is decoded once.
    function requestThumb(id) {
        if (shell.clipboardThumbs[id] || shell.clipboardPending[id])
            return
        shell.clipboardPending[id] = true
        var path = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/vitrail-clip-" + id + ".png"
        thumbRun.run(["sh", "-c", "cliphist decode \"$1\" > \"$2\"", "sh", id, path], id + "\t" + path)
    }

    // Enter copies (and pastes if the preference says so), Shift+Enter only
    // copies, Ctrl+Enter copies without the trailing newline for a terminal.
    // Any text to the clipboard: an emoji, a colour.
    function copyText(text) {
        if (String(text || "") === "")
            return
        copyRun.run(Commands.copyText(text), "")
    }

    // The colour tab: remember it, keep the last ten, copy it in the format.
    function useColor(hex) {
        if (!Colors.isColor(hex))
            return
        shell.rememberColors([hex])
        shell.copyText(Colors.format(Colors.parse(hex), shell.clipboardFormat))
    }

    // The colours go into the history in one write; the first of the list
    // ends up on top (and is the current one).
    function rememberColors(colors) {
        if (colors.length === 0)
            return
        var list = shell.clipboardRecent
        for (var index = colors.length - 1; index >= 0; index--)
            list = Colors.addRecent(list, colors[index], Colors.RECENT)
        shell.clipboardColor = list[0]
        shell.clipboardRecent = list
        shell.setPref("clipboardColors", JSON.stringify(list))
    }

    // The colour picker's own list: the palette's ten are too few for its
    // preference (4–24), so it keeps up to 24 beside them in bar.ini.
    function rememberPickerColors(colors) {
        var list = ColorPicker.stored(shell.prefs.colorpickerColors)
        for (var index = colors.length - 1; index >= 0; index--)
            list = ColorPicker.add(list, colors[index], ColorPicker.MAX)
        shell.setPref("colorpickerColors", JSON.stringify(list))
    }

    // An emoji goes into the clipboard and into the field that had the focus:
    // the panel closes first, then the text is typed where it was.
    function pickEmoji(emoji) {
        if (String(emoji || "") === "")
            return
        shell.copyText(emoji)
        shell.clipboardOpen = false
        emojiDelay.emoji = emoji
        emojiDelay.restart()
    }

    // The colour picker needs the screen to itself: close the panel, wait a
    // frame, then run it.
    function pickColor() {
        shell.clipboardOpen = false
        pickDelay.restart()
    }

    function pickClip(id, mode) {
        var command = mode === "terminal" ? Commands.clipCopyTrimmed(id)
                                          : Commands.clipCopyRich(id, Quickshell.shellDir + "/..")
        clipPick.run(command, id + "\t" + mode)
        shell.clipboardOpen = false
    }

    // The hover card of a text entry: its text and, when the source offered
    // HTML, its sanitized style.
    function requestPreview(id) {
        if (shell.clipboardPreviews[id])
            return
        previewRun.run(Commands.clipPreview(id, Quickshell.shellDir + "/.."), id)
    }

    function removeClip(id) {
        clipRemove.run(Commands.clipDelete(id, Quickshell.shellDir + "/.."), id)
    }

    function clearClips() {
        shell.clipboardEntries = []
        clipClear.run(Commands.clipWipe(Quickshell.shellDir + "/.."), "")
    }

    // The button of a popup on a screen's bar, for popups opened without one.
    function anchorOf(kind, screen) {
        var monitor = screen ? shell.monitors[screen.name] : null
        return monitor ? monitor.anchorFor(kind) : null
    }

    // The clock popup's widgets (bar.ini `dashboardWidgets`) are the dashboard's
    // own five plus any bar element with a popup body. A reader stays on while
    // the clock shows that widget's tab (or the element is in a bar), so the
    // popup is complete even for an element the bar leaves out.
    function dashboardShows(id) {
        return shell.popupOpen && shell.popupKind === "dashboard"
               && shell.dashboardTab === id
    }
    // The tab the clock popup is showing ("" while it is closed).
    property string dashboardTab: ""

    // The one refresh each popup kind asks for when it opens (or when the
    // clock shows its tab); the engines that poll always are not here.
    function refreshPopupData(kind) {
        if (kind === "updates")
            updatesData.refresh()
        if (kind === "resources")
            resourcesSampler.refresh()
        if (kind === "health")
            healthData.refresh()
        if (kind === "privacy")
            privacyData.refresh()
        if (kind === "weather")
            weatherData.refresh()
        if (kind === "market" && Market.symbolsOf(shell.prefs.marketSymbols).length > 0)
            marketData.refresh()
        if (kind === "downloads")
            downloadsData.refresh()
        if (kind === "disks") {
            // A failure belongs to the action that caused it, not to a later
            // visit: start the popup with a clean line.
            shell.disksError = ""
            disksData.refresh()
        }
        if (kind === "containers") {
            // The engine listing is cheap; refresh it and forget the last
            // action's failure, which belonged to that action.
            shell.containersError = ""
            containersData.refresh()
        }
        if (kind === "peripherals")
            peripheralsData.refresh()
        if (kind === "brightness") {
            // The OSD's own reader caches ddcutil's slow detection; opening
            // the popup is a good moment to ask for today's levels, and the
            // night light snapshot follows the preferences in its arguments.
            osdController.light.refresh(true)
            nightlightData.refresh()
        }
        if (kind === "clipboardbar" && !clipList.busy)
            clipList.run(Commands.clipList(), "")
        if (kind === "network" || kind === "vpn")
            if (!linkRead.running)
                linkRead.running = true
        if (kind === "bluetooth" && !bluetoothRead.running)
            bluetoothRead.running = true
    }

    // A clock tab came up: remember it (the readers follow it) and ask for the
    // data a bar popup would ask for. The dashboard's own five keep the data
    // their pages already own (weather and performance have their timers).
    function dashboardRefresh(key) {
        shell.dashboardTab = key
        if (["calendar", "weather", "performance", "focus", "media"].indexOf(key) < 0)
            shell.refreshPopupData(key)
    }

    // The bar popup body the clock shows for a widget key. The dashboard's own
    // five pass through its own pages (null here); every other key is the same
    // panel its own popup draws.
    function dashboardPanelFor(key) {
        switch (key) {
        case "volume": return volumeComponent
        case "updates": return updatesComponent
        case "disks": return disksComponent
        case "containers": return containersComponent
        case "peripherals": return peripheralsComponent
        case "brightness": return brightnessComponent
        case "resources": return resourcesComponent
        case "netusage": return netusageComponent
        case "health": return healthComponent
        case "privacy": return privacyComponent
        case "market": return marketComponent
        case "downloads": return downloadsComponent
        case "dnd": return dndComponent
        case "caffeine": return caffeineComponent
        case "pomodoro": return pomodoroComponent
        case "notes": return notesComponent
        case "clipboardbar": return clipboardBarComponent
        case "colorpicker": return colorPickerComponent
        case "modes": return modesComponent
        }
        return null
    }

    // The popup opens on the screen of the bar element that invoked it, or
    // the focused monitor when there is none (IPC), anchored on its own
    // button there.
    function openPopup(kind, item, screen) {
        // The editor is modal; its own layer owns the screen.
        if (shell.editMode)
            return
        shell.popupByHover = false
        shell.launcherOpen = false
        shell.closeOverview()
        if (shell.keyboardOskOpen)
            shell.closeKeyboardOsk()
        // A fresh popup gets its full leave grace, not the one left over from
        // the pointer leaving the previous one.
        popupLeave.stop()
        var target = screen || shell.focusedScreen
        var anchor = item || shell.anchorOf(kind, target)
        if (!shell.popupOpen) {
            shell.popupOpening = true
            popupSettle.restart()
        }
        if (anchor) {
            var point = anchor.mapToItem(null, 0, 0)
            shell.popupAnchor = Qt.rect(point.x, point.y, anchor.width, anchor.height)
        }
        shell.popupScreen = target
        if (kind === "powerprofile")
            shell.refreshPowerProfile()
        if (kind === "keyboard")
            shell.refreshKeyboards()
        // The list may be an hour old: the popup asks for today's answer.
        shell.refreshPopupData(kind)
        shell.popupKind = kind
        shell.popupOpen = true
    }

    function togglePopup(kind, item, screen) {
        if (shell.popupOpen && shell.popupKind === kind) {
            // A popup the pointer already brought here: the click confirms it.
            if (shell.popupByHover)
                shell.popupByHover = false
            else
                shell.closePopup()
        } else {
            shell.openPopup(kind, item, screen)
        }
    }

    // A popup's gear: the settings window, on the page and tab that own what
    // the popup shows (one destination per popup; see references/popups.md).
    function openSettingsAt(category, tab) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/vitrail-settings",
                                 "--category", category, "--tab", tab])
        shell.closePopup()
    }

    // Hovering an element that has a popup moves an open popup to it (never
    // opens one from closed).
    function hoverPopup(kind, item, screen) {
        if (shell.popupOpen && (shell.popupKind !== kind || shell.popupScreen !== screen)) {
            shell.openPopup(kind, item, screen)
            shell.popupByHover = true
        }
    }

    function closePopup() {
        shell.closeDockMenu()
        shell.popupByHover = false
        shell.trayMenuItem = null
        shell.popupOpen = false
        popupLeave.stop()
    }

    // --- the desktop's right-click menu and in-place editor ------------------

    function openDesktopMenu(screen, x, y) {
        if (!shell.desktopMenuEnabled || !screen)
            return
        shell.closeDockMenu()
        shell.desktopMenuScreen = screen
        shell.desktopMenuX = x
        shell.desktopMenuY = y
        shell.desktopMenuOpen = true
    }

    function closeDesktopMenu() {
        shell.desktopMenuOpen = false
        shell.desktopMenuScreen = null
    }

    function openDockMenu(app, rect, screen) {
        if (!app || !screen || shell.editMode)
            return
        shell.closeDesktopMenu()
        shell.closePopup()
        shell.notificationsOpen = false
        shell.launcherOpen = false
        shell.sessionOpen = false
        shell.clipboardOpen = false
        shell.closeOverview()
        shell.dockMenuApp = app
        shell.dockMenuScreen = screen
        shell.dockMenuRect = rect || Qt.rect(0, 0, 0, 0)
        shell.dockMenuOpen = true
    }

    function closeDockMenu() {
        shell.dockMenuOpen = false
        shell.dockMenuApp = null
        shell.dockMenuScreen = null
        shell.dockMenuRect = Qt.rect(0, 0, 0, 0)
    }

    // A picture from the menu's strip: the wallpaper changes with its usual
    // animation and the palette follows through apply-settings.
    function pickWallpaper(path) {
        if (String(path || "") === "")
            return
        vitrailCli.exec(["python3", "-m", "vitrail.cli", "wallpaper", "pick", String(path)])
    }

    // A saved look: each field goes through the preference writer, so the
    // files reload and the interface recolours as it does from Settings.
    function applyLook(values) {
        if (!values)
            return
        var keys = Object.keys(values)
        for (var i = 0; i < keys.length; i++)
            shell.setPref(keys[i], String(values[keys[i]]))
    }

    Timer {
        id: editBusyGuard

        interval: 2200
        onTriggered: shell.editBusy = false
    }

    function beginHeavyEdit() {
        shell.editBusy = true
        editBusyGuard.restart()
    }

    function markEditKey(key) {
        if (shell.editMode && key)
            shell.editTouchedKeys[String(key)] = true
    }

    // The editor is modal: every other floating surface leaves first, and the
    // notification panel stays out of the way while it is open.
    function startDesktopEdit(screen, tab, element) {
        if (!screen)
            return
        shell.closeDockMenu()
        shell.closeDesktopMenu()
        shell.closePopup()
        shell.notificationsOpen = false
        shell.launcherOpen = false
        shell.sessionOpen = false
        shell.clipboardOpen = false
        shell.closeOverview()
        shell.editSnapshot = StudioSession.cloneSnapshot(shell.prefs)
        shell.editTouchedKeys = ({})
        shell.desktopEditLayout = shell.prefs.desktopLayout || "{}"
        shell.lockscreenEditLayout = shell.prefs.lockscreenLayout || "{}"
        shell.aodEditLayout = shell.prefs.aodLayout || "{}"
        shell.editSurface = "desktop"
        shell.editBusy = false
        editBusyGuard.stop()
        shell.barEditLayout = shell.prefs.barLayout || ""
        // An empty or wiped document would open the editor with every element
        // hidden; start from the built-in one instead of writing that back.
        if (shell.barEditLayout === "" || shell.barEditLayout === "{}")
            shell.barEditLayout = Layouts.write("", "", {}, "bar")
        shell.panelEditLayout = shell.prefs.panelLayout || ""
        shell.barMonitorsEditLayout = shell.prefs.barMonitors || "{}"
        shell.editScreen = screen
        shell.editTab = tab || "desktop"
        shell.editElement = element || ""
        shell.editMode = true
    }

    function confirmDesktopEdit() {
        shell.editSnapshot = null
        shell.editTouchedKeys = ({})
        shell.stopDesktopEdit()
    }

    function cancelDesktopEdit() {
        if (shell.editSnapshot) {
            var restore = StudioSession.diffToRestore(shell.editSnapshot, shell.prefs, shell.editTouchedKeys)
            for (var i = 0; i < restore.length; i++)
                shell.setPref(restore[i].key, restore[i].value)
            shell.desktopEditLayout = shell.editSnapshot.desktopLayout || "{}"
            shell.lockscreenEditLayout = shell.editSnapshot.lockscreenLayout || "{}"
            shell.aodEditLayout = shell.editSnapshot.aodLayout || "{}"
            shell.barEditLayout = shell.editSnapshot.barLayout || ""
            shell.panelEditLayout = shell.editSnapshot.panelLayout || ""
            shell.barMonitorsEditLayout = shell.editSnapshot.barMonitors || "{}"
        }
        shell.editSnapshot = null
        shell.editTouchedKeys = ({})
        shell.stopDesktopEdit()
    }

    function stopDesktopEdit() {
        shell.editMode = false
        shell.editScreen = null
        shell.editElement = ""
        shell.editBusy = false
        editBusyGuard.stop()
    }

    // A bar element's gear: the editor's Bar tab, on the Elements sub-tab, with
    // that element's block open, on the screen the popup was opened from.
    function openElementSettings(id) {
        shell.startDesktopEdit(shell.popupScreen || shell.focusedScreen, "bar", id)
    }

    // The one close rule: the popup may close only once the pointer has left
    // the card, the tray app's menu beside it and the button it grew from.
    // The tracked pointer is trusted only on a surface that says where it is
    // (the popup layer or the bar); over an app it is on neither, so "out".
    function pointerInsidePopup() {
        var monitor = shell.popupScreen ? shell.monitors[shell.popupScreen.name] : null
        if (!monitor)
            return false
        // The card and menu handlers are ground truth; the tracked point is
        // the refinement that also covers the gap and the invoking button.
        if (monitor.popupHovered)
            return true
        if (shell.popupPointerScreen === shell.popupScreen)
            return monitor.popupContains(shell.popupPointerAt)
        if (shell.barPointerScreen === shell.popupScreen)
            return monitor.anchorContains(shell.barPointerAt)
        return false
    }

    // The session menu (lock, log out, power) covers the screen whose button
    // opened it, or the focused monitor.
    property bool sessionOpen: false
    property var sessionScreen: null
    property bool canHibernate: false
    // The question an action started: { key, phase: "check"|"problem"|
    // "countdown", jobs, deadline }, and the time its countdown reads.
    property var sessionPending: null
    property real sessionNow: Date.now()
    // Where the alert goes: the monitor the menu or the popout was on. The
    // alert layer is independent of both, and `sessionAlertShown` is the only
    // thing that maps it.
    property var sessionAlertScreen: null
    // Cancel returns to the full-screen menu only when the action came from it.
    property bool sessionFromMenu: false
    readonly property bool sessionAlertShown: Session.alertVisible(shell.sessionPending)
    property bool locked: false
    property bool lockAodActive: false
    property bool displaysOff: false

    // Per-monitor static-aware screensaver state.
    property var screensaverState: ({})
    property bool screensaverManual: false
    property var monitorActivity: ({})
    property var screensaverRebaselinePending: ({})
    property int screensaverSeedCounter: 1
    property int screensaverSampleIndex: 0
    readonly property bool screensaverAnyActive: {
        var keys = Object.keys(shell.screensaverState || {})
        for (var i = 0; i < keys.length; i++) {
            var entry = shell.screensaverState[keys[i]]
            if (entry && entry.active)
                return true
        }
        return false
    }

    function touchMonitor(name) {
        if (!name)
            return
        var next = Object.assign({}, shell.monitorActivity)
        next[name] = Date.now()
        shell.monitorActivity = next
        if (shell.screensaverState[name] && shell.screensaverState[name].active)
            shell.wakeScreensaver(name)
    }

    function markScreensaverRebaseline(outputName) {
        var next = Object.assign({}, shell.screensaverRebaselinePending)
        if (outputName) {
            next[outputName] = true
        } else {
            var screens = Quickshell.screens
            for (var i = 0; i < screens.length; i++)
                next[screens[i].name] = true
        }
        shell.screensaverRebaselinePending = next
    }

    function activateScreensaverEntry(outputName, style, seed, snapshotPath) {
        var next = Object.assign({}, shell.screensaverState)
        next[outputName] = {
            active: true,
            style: style,
            seed: seed,
            snapshot: snapshotPath || ""
        }
        shell.screensaverState = next
    }

    function queueScreensaverReset(outputName) {
        if (!outputName)
            return
        if (screensaverResetProc.queue.indexOf(outputName) < 0)
            screensaverResetProc.queue.push(outputName)
        if (!screensaverResetProc.running)
            shell.runNextScreensaverReset()
    }

    function runNextScreensaverReset() {
        if (screensaverResetProc.running)
            return
        var next = screensaverResetProc.queue.shift()
        if (!next)
            return
        screensaverResetProc.command = ["python3", "-m", "vitrail.screensaver", "reset", next]
        screensaverResetProc.running = true
    }

    function runNextScreensaverSnapshot() {
        if (screensaverSnapshotProc.running)
            return
        var job = screensaverSnapshotProc.queue.shift()
        if (!job)
            return
        screensaverSnapshotProc.currentJob = job
        screensaverSnapshotProc.outputText = ""
        screensaverSnapshotProc.command = ["python3", "-m", "vitrail.screensaver", "snapshot", job.output]
        screensaverSnapshotProc.running = true
    }

    function startScreensaverMonitor(outputName, styleOverride, manual) {
        if (!outputName)
            return
        if (manual === true)
            shell.screensaverManual = true
        var seed = ++shell.screensaverSeedCounter
        var resolved = ScreensaverJS.resolveStyle(styleOverride || shell.prefs.screensaverStyle || "asciiMorph", seed)
        if (resolved === "rainPuddle") {
            screensaverSnapshotProc.queue.push({ output: outputName, style: resolved, seed: seed })
            shell.runNextScreensaverSnapshot()
            return
        }
        shell.activateScreensaverEntry(outputName, resolved, seed, "")
    }

    function startScreensaverAll(styleOverride, manual) {
        if (manual === true)
            shell.screensaverManual = true
        var screens = Quickshell.screens
        for (var i = 0; i < screens.length; i++)
            shell.startScreensaverMonitor(screens[i].name, styleOverride, manual)
    }

    function wakeScreensaver(outputName) {
        var scope = shell.prefs.screensaverScope || "static"
        var wasManual = shell.screensaverManual
        var hadActive = shell.screensaverAnyActive
        if (!hadActive) {
            if (!outputName)
                shell.screensaverManual = false
            return
        }
        var nowMs = Date.now()
        if (!outputName || scope === "all" || wasManual) {
            var activeOutputs = Object.keys(shell.screensaverState || {})
            var act = Object.assign({}, shell.monitorActivity)
            for (var i = 0; i < activeOutputs.length; i++) {
                act[activeOutputs[i]] = nowMs
                shell.queueScreensaverReset(activeOutputs[i])
            }
            shell.monitorActivity = act
            shell.screensaverState = ({})
            shell.screensaverManual = false
        } else {
            var next = Object.assign({}, shell.screensaverState)
            delete next[outputName]
            shell.screensaverState = next
            var nextAct = Object.assign({}, shell.monitorActivity)
            nextAct[outputName] = nowMs
            shell.monitorActivity = nextAct
            shell.queueScreensaverReset(outputName)
        }
        if (!wasManual && shell.prefBool("screensaverLockOnWake", false) && !shell.screensaverAnyActive && !shell.locked)
            shell.lockScreen(false)
    }

    onLockAodActiveChanged: {
        if (sessionLockLayer.aodActive !== shell.lockAodActive)
            sessionLockLayer.aodActive = shell.lockAodActive
    }

    function setDisplayPower(on) {
        shell.displaysOff = !on
        Hyprland.dispatch(Hyprl.setDpms(on))
    }

    function lockScreen(startInAod) {
        shell.screensaverState = ({})
        shell.screensaverManual = false
        if (shell.editMode)
            shell.cancelDesktopEdit()
        shell.closePopup()
        shell.closeDesktopMenu()
        shell.closeDockMenu()
        shell.closeOverview()
        if (shell.keyboardOskOpen)
            shell.closeKeyboardOsk()
        shell.launcherOpen = false
        shell.sessionOpen = false
        shell.sessionPending = null
        shell.sessionFromMenu = false
        shell.notificationsOpen = false
        shell.clipboardOpen = false
        shell.lockAodActive = startInAod === true && shell.prefBool("aodEnabled", false)
        shell.locked = true
    }

    function toggleSession(screen) {
        if (shell.editMode)
            return
        shell.closePopup()
        shell.launcherOpen = false
        shell.closeOverview()
        shell.sessionScreen = screen || shell.focusedScreen
        shell.sessionOpen = !shell.sessionOpen
    }

    // What the menu asks. A lock runs at once; every action that cuts work is
    // checked first, and then asks (the countdown) or runs (log out). The
    // alert goes to the monitor that asked, whichever way it was opened.
    function runSession(key, screen, fromMenu) {
        var action = Session.find(key)
        if (!action)
            return
        shell.sessionAlertScreen = screen || shell.sessionScreen || shell.popupScreen || shell.focusedScreen
        shell.sessionFromMenu = fromMenu === true
        shell.sessionOpen = false
        shell.closePopup()
        if (!Session.interrupting(key)) {
            shell.executeSession(key)
            return
        }
        shell.sessionPending = { key: key, phase: "check", jobs: [] }
        sessionCheck.running = true
    }

    // The guard's answer: what is running turns into the alert; nothing does,
    // and the action goes on.
    function sessionChecked(text) {
        var pending = shell.sessionPending
        if (!pending || pending.phase !== "check")
            return
        var found = []
        try {
            found = JSON.parse(text).jobs || []
        } catch (error) {
            found = []
        }
        if (found.length > 0) {
            shell.sessionPending = { key: pending.key, phase: "problem", jobs: found }
            return
        }
        shell.beginSession(pending.key)
    }

    // After the guard: a countdown when the action asks, otherwise it runs.
    function beginSession(key) {
        if (!Session.confirmable(key)) {
            shell.executeSession(key)
            return
        }
        shell.sessionNow = Date.now()
        shell.sessionPending = {
            key: key, phase: "countdown", jobs: [],
            deadline: shell.sessionNow + Session.SECONDS * 1000
        }
    }

    // "Do it now", "Go ahead", and the end of the countdown.
    function confirmSession() {
        var pending = shell.sessionPending
        if (!pending)
            return
        if (pending.phase === "problem")
            shell.beginSession(pending.key)
        else
            shell.executeSession(pending.key)
    }

    // Cancel stops the action and, when it was opened from the menu, returns
    // to it.
    function cancelSession() {
        var pending = shell.sessionPending
        shell.sessionPending = null
        if (pending && pending.phase !== "check" && shell.sessionFromMenu && shell.sessionScreen)
            shell.sessionOpen = true
        shell.sessionFromMenu = false
    }

    function executeSession(key) {
        if (key === "lock") {
            shell.lockScreen(false)
            return
        }
        var action = Session.find(key)
        shell.sessionPending = null
        shell.sessionOpen = false
        shell.closePopup()
        shell.sessionFromMenu = false
        if (action) {
            sessionRun.command = action.command
            sessionRun.startDetached()
        }
    }

    function t(key) {
        var value = shell.strings[key]
        return value === undefined ? key : value
    }
    // A preference that reads as a switch (missing or empty: `fallback`).
    function prefBool(key, fallback) {
        var raw = shell.prefs[key]
        if (raw === undefined || raw === "")
            return fallback
        return String(raw) !== "false" && String(raw) !== "0"
    }
    // Screenshots and recording. The overlay freezes the screen, the user
    // edits the area, and the action it reports runs afterwards (the folders
    // and the audio flag come from capture.ini).
    property string captureMode: "region"
    property var capture: ({})
    property var capturePending: null
    property bool captureSessionAudio: false

    function openCapture(mode) {
        shell.closePopup()
        shell.captureMode = mode || "region"
        shell.capturePending = null
        shell.captureSessionAudio = shell.prefBool("captureRecordAudio", false)
        // The panel was over the screen: let it finish closing first.
        captureSettle.restart()
    }

    function captureFrozen(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (!document.monitors || document.monitors.length === 0) {
            shell.captureFailed()
            return
        }
        shell.capture = document
        overlayLoader.active = true
    }

    function captureNotice(key, body) {
        captureNotifier.exec(["python3", "-m", "vitrail.notify", "send", JSON.stringify({
            app: "Vitrail",
            icon: "screenshot_monitor",
            summary: shell.t(key),
            body: body || ""
        })])
    }

    function captureFailed() {
        shell.captureNotice("capture.failed")
    }

    // A body is StyledText: a path or a size may hold & or <.
    function captureEscape(text) {
        return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    // "1280 × 720", the way the overlay's size label writes it.
    function captureSize(rect) {
        return rect ? Math.round(rect.w) + " × " + Math.round(rect.h) : ""
    }

    function confirmCapture(selection, action, timer, text) {
        overlayLoader.active = false
        shell.capturePending = ({
            action: action,
            text: text || "",
            audio: shell.captureSessionAudio,
            geometry: Math.round(selection.w) + "x" + Math.round(selection.h)
                + "+" + Math.round(selection.x) + "+" + Math.round(selection.y),
            rect: ({ x: Math.round(selection.x), y: Math.round(selection.y),
                     w: Math.round(selection.w), h: Math.round(selection.h) }),
            // A countdown means "wait, then take that": the screen is frozen
            // again when the time is up, so the picture is of that moment.
            refreeze: timer > 0
        })
        if (timer > 0) {
            shell.captureNotice("capture.timer.started",
                                shell.t("capture.timer.in") + " " + shell.t("capture.timer." + timer))
            captureDelay.interval = timer * 1000
            captureDelay.restart()
        } else {
            shell.runCapture()
        }
    }

    function runCapture() {
        var pending = shell.capturePending
        if (!pending)
            return
        if (pending.refreeze) {
            pending.refreeze = false
            captureRefresh.exec(["python3", "-m", "vitrail.capture", "freeze"])
            return
        }
        if (pending.action === "record") {
            captureRecord.exec(["python3", "-m", "vitrail.capture", "record", "start",
                                "--geometry", pending.geometry,
                                pending.audio ? "--audio" : "--no-audio"])
            return
        }
        if (pending.action === "pin") {
            capturePin.exec(["python3", "-m", "vitrail.capture", "pin", "--geometry", pending.geometry])
            return
        }
        if (pending.action === "edit") {
            captureEdit.exec(["python3", "-m", "vitrail.capture", "edit", "--geometry", pending.geometry])
            return
        }
        if (pending.action === "ocr") {
            captureOcr.exec(["python3", "-m", "vitrail.capture", "ocr", "--geometry", pending.geometry])
            return
        }
        if (pending.action === "ask") {
            shell.captureNotice("capture.ask.opening")
            captureAsk.exec(["python3", "-m", "vitrail.capture", "ask", "--geometry", pending.geometry,
                             "--text", pending.text])
            return
        }
        captureGrab.exec(["python3", "-m", "vitrail.capture", "grab", "--geometry", pending.geometry,
                          pending.action === "copy" ? "--copy" : "--save"])
    }

    function captureGrabbed(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (document.error) {
            shell.captureFailed()
            return
        }
        if (document.copied === false) {
            shell.captureNotice("capture.copyFailed")
            return
        }
        var pending = shell.capturePending
        if (document.path) {
            shell.captureNotice("capture.save.saved", shell.captureEscape(document.path))
        } else if (document.copied) {
            shell.captureNotice("capture.shot.copied", shell.captureSize(pending && pending.rect))
        }
    }

    // Recording: started with the file it writes, and saved when it stops.
    function captureRecorded(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (document.error || !document.path)
            shell.captureNotice("capture.record.failed")
        else
            shell.captureNotice("capture.record.started", shell.captureEscape(document.path))
    }

    function captureStopped(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (document.recording === false && document.path)
            shell.captureNotice("capture.record.saved", shell.captureEscape(document.path))
    }

    // The card's copy button (and Ctrl+C): the translation or the QR content.
    function captureCopied(text) {
        shell.copyText(text)
        shell.captureNotice(shell.inspectKind === "qr" ? "capture.qr.copyDone" : "capture.translate.copied")
    }

    // A pinned area: the picture is a file of its own now, and the pin layer
    // (which outlives the overlay) opens a window for it where the area was.
    function capturePinned(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        var pending = shell.capturePending
        if (document.error || !document.image || !pending) {
            shell.captureNotice("capture.pin.failed")
            return
        }
        pinLayer.add(document.image, pending.rect, shell.capture.monitors || [])
        shell.captureNotice("capture.pin.done", shell.captureSize(pending.rect))
    }

    // An area to edit: the picture is a file of its own, and the editor layer
    // (which outlives the overlay) opens a window for it on that monitor.
    function captureEdited(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        var pending = shell.capturePending
        if (document.error || !document.image || !pending) {
            shell.captureNotice("capture.edit.failed")
            return
        }
        editorLayer.add(document.image, document.w, document.h, pending.rect, shell.capture.monitors || [])
    }

    // The editor remembers the options last used, unless the setting says not to.
    readonly property bool editorRemember: shell.prefBool("editorRemember", true)

    // Background detection for the overlay's buttons: one process at a time,
    // always for the newest selection (an older run is stopped).
    property var detectNext: null

    function runDetect(selection, token) {
        shell.detectNext = ({ token: token, geometry: Math.round(selection.x) + "," + Math.round(selection.y)
                              + "," + Math.round(selection.w) + "," + Math.round(selection.h) })
        if (captureDetect.running)
            captureDetect.signal(15)
        else
            shell.startDetect()
    }

    function startDetect() {
        var next = shell.detectNext
        shell.detectNext = null
        if (!next)
            return
        captureDetect.token = next.token
        captureDetect.exec(["python3", "-m", "vitrail.capture", "detect", "--geometry", next.geometry])
    }

    function captureDetected(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (overlayLoader.item)
            overlayLoader.item.detected(captureDetect.token, document)
    }

    // Translate and QR answer on the overlay's card.
    property string inspectKind: ""

    function runInspect(kind, selection) {
        var geometry = Math.round(selection.x) + "," + Math.round(selection.y) + ","
            + Math.round(selection.w) + "," + Math.round(selection.h)
        shell.inspectKind = kind
        captureInspect.exec(["python3", "-m", "vitrail.capture", kind === "qr" || kind === "palette" ? kind : "translate",
                             "--geometry", geometry])
    }

    function captureInspected(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({ error: "failed" })
        }
        var kind = shell.inspectKind
        var card
        if (kind === "palette") {
            var colors = document.colors || []
            if (document.error || colors.length === 0)
                card = { kind: kind, phase: "error", text: "", url: "", colors: [], note: shell.t("capture.palette"),
                         message: shell.t("capture.palette.failed") }
            else
                card = { kind: kind, phase: "done", text: "", url: "", message: "", colors: colors,
                         note: shell.t("capture.palette") }
        } else if (kind === "qr") {
            var codes = document.codes || []
            if (document.error || codes.length === 0)
                card = { kind: kind, phase: "error", text: "", url: "", note: shell.t("capture.qr"),
                         message: shell.t("capture.qr.none") }
            else
                card = { kind: kind, phase: "done", url: document.url || "", message: "",
                         text: codes.map(function (one) { return one.data }).join("\n"),
                         note: shell.t(document.copied ? "capture.qr.copied" : "capture.qr") }
        } else if (document.error || !document.text) {
            var missing = String(document.error || "").indexOf("missing") >= 0
            var none = document.error === "no text"
            card = { kind: kind, phase: "error", text: "", url: "", note: shell.t("capture.translate"),
                     message: shell.t(missing ? "capture.translate.missing"
                                      : none ? "capture.ocr.empty" : "capture.translate.failed") }
        } else {
            card = { kind: kind, phase: "done", text: document.text, url: "", message: "",
                     note: shell.t("capture.translate") }
        }
        if (overlayLoader.item)
            overlayLoader.item.setCard(kind, card)
    }

    // A colour of the area's palette goes where Super+P sends one: the
    // clipboard colour history and the clipboard.
    function captureColor(hex) {
        overlayLoader.active = false
        shell.useColor(hex)
        shell.captureNotice("capture.color.copied", hex)
    }

    // All of them: into the history, and on the clipboard one per line.
    function captureColors(colors) {
        var valid = colors.filter(function (hex) { return Colors.isColor(hex) })
        overlayLoader.active = false
        shell.rememberColors(valid)
        shell.copyText(valid.join("\n"))
        shell.captureNotice("capture.palette.copied", valid.join(" "))
    }

    function captureOpen(url) {
        overlayLoader.active = false
        captureLink.exec(["python3", "-m", "vitrail.capture", "open", url])
    }

    // Text recognition: the text is already on the clipboard; say so, with a
    // preview, or say that there was none.
    function captureRead(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (document.error || document.text === undefined)
            shell.captureNotice("capture.ocr.failed")
        else if (document.text === "")
            shell.captureNotice("capture.ocr.empty")
        else if (document.copied === false)
            shell.captureNotice("capture.ocr.copyFailed", document.preview)
        else
            shell.captureNotice("capture.ocr.copied", document.preview)
    }

    // Ask AI: the browser is already opening; only a failure is reported.
    function captureAsked(text) {
        var document = ({})
        try {
            document = JSON.parse(text)
        } catch (error) {
            document = ({})
        }
        if (document.error || !document.opened)
            shell.captureNotice("capture.ask.failed")
    }

    // The window mode picks from the clients, newest focus first.
    function loadCaptureWindows() {
        captureClients.exec(["hyprctl", "clients", "-j"])
    }

    function readCaptureWindows(text) {
        var found = []
        try {
            var clients = JSON.parse(text)
            for (var index = 0; index < clients.length; index++) {
                var one = clients[index]
                if (!one || one.hidden || one.mapped === false)
                    continue
                if (!one.at || !one.size || one.size[0] <= 0 || one.size[1] <= 0)
                    continue
                found.push({
                    x: one.at[0],
                    y: one.at[1],
                    w: one.size[0],
                    h: one.size[1],
                    focus: typeof one.focusHistoryID === "number" ? one.focusHistoryID : 999999
                })
            }
        } catch (error) {
            found = []
        }
        found.sort(function (left, right) { return left.focus - right.focus })
        if (overlayLoader.item)
            overlayLoader.item.windows = found
    }

    function toggleRecording() {
        captureStop.exec(["python3", "-m", "vitrail.capture", "record", "toggle"])
    }

    function readRecordStatus(text) {
        try {
            var document = JSON.parse(text)
            shell.recording = document.pid !== undefined
            shell.recordPath = document.path || ""
            shell.recordStarted = shell.recording ? (Number(document.started) || 0) : 0
            shell.recordAudio = shell.recording ? !!document.audio : false
        } catch (error) {
            shell.recording = false
            shell.recordPath = ""
            shell.recordStarted = 0
            shell.recordAudio = false
        }
    }

    // The settings window's monitor-edit state: a QSettings INI file with one
    // JSON value, so the page can write it without running a command.
    function readMonitorEdit(text) {
        var value = Prefs.parse(text).monitorEdit || ""
        if (value === "") {
            shell.monitorEdit = ({})
            return
        }
        try {
            shell.monitorEdit = JSON.parse(value)
        } catch (error) {
            shell.monitorEdit = ({})
        }
    }

    // A numeric preference; zero is a value, not a missing one.
    function prefNumber(key, fallback) {
        var raw = shell.prefs[key]
        if (raw === undefined || raw === "")
            return fallback
        var value = Number(raw)
        return isNaN(value) ? fallback : value
    }
    property var palettes: ({})
    property date now: new Date()

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME")
                                        || Quickshell.env("HOME") + "/.cache") + "/vitrail"
    readonly property string generatedDir: shell.cacheDir + "/generated"
    // The audio visualiser's spectrum: the runtime file vitrail.visualiser
    // writes, and whether there is anything to draw.
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    property var visualiserValues: []
    readonly property bool visualiserEnabled: shell.prefBool("visualiserEnabled", false)
    readonly property bool audioPlaying: osdController.outputApps.length > 0
    readonly property string visualiserVariant: shell.prefs.visualiserVariant || VitrailStyle.defaults.visualiser
    readonly property bool visualiserWanted: shell.visualiserEnabled || shell.desktopShows("visualizer")
    readonly property bool visualiserActive: shell.visualiserEnabled && shell.audioPlaying
                                             && shell.visualiserValues.length > 0
    readonly property color visualizerAccentTint: visualizerCoverPalette.adapted
                                                  ? visualizerCoverPalette.accent : "transparent"
    // Whether any monitor places a desktop widget; the data services run only
    // then, and an empty document costs nothing.
    readonly property bool desktopWidgetsActive: Layouts.desktopCount(shell.prefs.desktopLayout || "",
                                                                        shell.prefBool("desktopSync", true)) > 0
    onVisualiserWantedChanged: if (!shell.visualiserWanted) shell.visualiserValues = []
    onAudioPlayingChanged: if (!shell.audioPlaying) shell.visualiserValues = []
    // The palette both modes use, written with the theme files by
    // `vitrail colors` (`vitrail/colors.py`). Reading it is one small file
    // instead of a Python spawn.
    readonly property string paletteStore: shell.generatedDir + "/palette.json"
    readonly property string wallpaperEffect: Effects.of(shell.prefs.wallpaperEffect)
    onWallpaperEffectChanged: shell.armEffectHold()
    // Bumped when apply-settings finishes a wallpaper pass: it stamps the change
    // after the effect copies are on disk. The picture URL carries it because
    // QML never retries a load that failed — without a new URL the layer keeps
    // the blank it showed while the copy was still being written.
    // The wallpaper's URL carries this, so a new effect copy is a new image
    // even when the file keeps its stable name. It starts at the clock, not at
    // zero: a shell reload must not reuse a URL the pixmap cache still holds.
    property string wallpaperRevision: String(Date.now())
    // The effect in the last applied stamp, and whether its stable copy is on
    // disk. The bar only points at the effect copy once the pass that wrote it
    // has finished; until then the previous picture stays on screen.
    property string appliedEffect: ""
    property bool effectPresent: false
    // The first picture resolves before the first second: no animation then.
    property bool wallpaperReady: false
    // The picture one output draws: its own override (and effect) when it has
    // one, otherwise the global wallpaper (for the active dark/light mode).
    function activeWallpaperPath() {
        if (shell.prefBool("wallpaperSplit", false) && !shell.dark) {
            var light = shell.prefs.wallpaperLight || ""
            if (light !== "")
                return light
            var lightSel = (shell.prefs.wallpaperLightSelection || "").split("|").filter(function (p) {
                return p !== ""
            })
            if (lightSel.length > 0)
                return lightSel[0]
        }
        return shell.prefs.wallpaper || ""
    }
    function wallpaperFor(name) {
        var path = shell.activeWallpaperPath()
        var own = WallpaperMonitors.of(shell.prefs.wallpaperMonitors || "", name).wallpaper
        var picture = own !== "" ? own : path
        // The effect is baked into a stable copy apply-settings writes: the
        // global one, or this output's own when it shows a picture of its own.
        // While a new effect is being derived, keep the previous effect copy
        // (not the plain picture) on screen; the stamp then moves the URL and
        // the change animates. "None" shows the plain picture at once.
        if (shell.wallpaperEffect === "none")
            return picture
        if (shell.appliedEffect !== "" && shell.appliedEffect !== "none" && shell.effectPresent)
            return shell.cacheDir + "/" + Effects.shown(own !== "" ? name : "") + "?v=" + shell.wallpaperRevision
        return picture
    }
    readonly property string wallpaperSource: shell.wallpaperFor("")
    // A new picture starts its change animation: hold the palette until it
    // ends, so the interface does not recolour halfway through.
    onWallpaperSourceChanged: {
        shell.armPaletteHold()
        shell.markScreensaverRebaseline("")
    }
    readonly property string wallpaperMonitorsKey: shell.prefs.wallpaperMonitors || ""
    onWallpaperMonitorsKeyChanged: shell.markScreensaverRebaseline("")
    readonly property int rotationCount: {
        var raw = shell.prefs.wallpaperSelection || ""
        if (shell.prefBool("wallpaperSplit", false) && !shell.dark) {
            var lightRaw = shell.prefs.wallpaperLightSelection || ""
            if (lightRaw.split("|").some(function (path) { return path !== "" }))
                raw = lightRaw
        }
        return raw.split("|").filter(function (path) { return path !== "" }).length
    }
    // Whether a fullscreen window owns a screen. The wallpaper stands still
    // while it does: no rotation, no video, no visualiser, no change animation
    // (Settings → Wallpaper, on by default).
    function screenFullscreen(screen) {
        var monitor = Hyprland.monitorFor(screen)
        return !!(monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen)
    }
    readonly property bool wallpaperExternallyHeld: Boolean(shell.activeMode && shell.activeMode.actions && shell.activeMode.actions.pauseWallpaper)
        || (shell.locked && shell.prefBool("lockscreenVideoPause", true))
    readonly property bool holdFullscreen: shell.prefBool("wallpaperPauseFullscreen", true)
    readonly property bool fullscreenAnywhere: {
        var screens = Quickshell.screens
        for (var i = 0; i < screens.length; i++) {
            if (shell.screenFullscreen(screens[i]))
                return true
        }
        return false
    }
    readonly property bool wallpaperHeld: WallpaperTransition.hold(shell.holdFullscreen, shell.fullscreenAnywhere, shell.wallpaperExternallyHeld)

    // The bar follows the opacity of focused windows unless it has its own.
    readonly property real barOpacity: {
        var raw = shell.prefs.barOpacityFollow === "false" ? shell.prefs.barOpacity
                                                           : shell.prefs.opacityFocused
        return raw === undefined || raw === "" ? VitrailTokens.opacity : Number(raw)
    }

    // Wayland has no primary output: the top-left monitor plays that role.
    readonly property var primaryScreen: {
        var best = null
        var screens = Quickshell.screens
        for (var i = 0; i < screens.length; i++) {
            var screen = screens[i]
            if (!best || screen.y < best.y || (screen.y === best.y && screen.x < best.x))
                best = screen
        }
        return best
    }

    // The primary monitor's bar, whose reserve every monitor's OSD follows so
    // the panels are centred at the same spot; each monitor still picks its own
    // edge (bar/barview.js).
    property var primaryBar: null
    readonly property var osdReference: !shell.primaryBar ? ({ left: 0, top: 0, right: 0, bottom: 0 })
        : (shell.primaryBar.style.docked ? shell.primaryBar.layout.dock : shell.primaryBar.layout.reserve)

    // The screen of Hyprland's focused monitor.
    readonly property var focusedScreen: {
        var focused = Hyprland.focusedMonitor
        var screens = Quickshell.screens
        for (var i = 0; i < screens.length; i++) {
            if (focused && Hyprland.monitorFor(screens[i]) === focused)
                return screens[i]
        }
        return shell.primaryScreen
    }

    // Toasts follow the focused monitor, but stay off a screen showing a
    // fullscreen window: then the primary one, any other free one, and only
    // when every screen is fullscreen the focused one anyway.
    // The screen the toasts appeared on: they stay there until the last one
    // is gone, even if the focus moves, and a new one joins them there.
    property var toastScreen: null

    Connections {
        target: toasts.shown

        function onCountChanged() {
            if (toasts.shown.count === 0)
                shell.toastScreen = null
            else if (!shell.toastScreen)
                shell.toastScreen = shell.notificationScreen
        }
    }

    readonly property var notificationScreen: {
        var focused = shell.focusedScreen
        if (!focused || !shell.screenFullscreen(focused))
            return focused
        if (shell.primaryScreen && !shell.screenFullscreen(shell.primaryScreen))
            return shell.primaryScreen
        var screens = Quickshell.screens
        for (var i = 0; i < screens.length; i++) {
            if (!shell.screenFullscreen(screens[i]))
                return screens[i]
        }
        return focused
    }

    readonly property bool dark: {
        var mode = shell.prefs.appearance || "auto"
        var hour = shell.now.getHours()
        return mode === "dark" || (mode === "auto" && (hour < 7 || hour >= 19))
    }

    // Preference key for each token the bar uses.
    readonly property var tokenKeys: ({
        spacing: "spacing",
        radius: "radius",
        blur: "blurStrength",
        opacity: "surfaceOpacity",
        fontBase: "fontBase",
        frame: "frameSize",
        bar: "barSize",
        panel: "panelSize"
    })

    readonly property var tokenValues: {
        var values = {}
        for (var token in shell.tokenKeys) {
            var raw = shell.prefs[shell.tokenKeys[token]]
            if (raw !== undefined && raw !== "")
                values[token] = Number(raw)
        }
        if (shell.prefs.fontSystem)
            values.fontFamily = shell.prefs.fontSystem
        values.iconContainer = shell.prefs.uiIconFill === "container"
        return values
    }

    // The icon family follows `uiIcons` through a binding of its own, so the
    // bar redraws its ligatures the moment the settings window writes
    // fonts.ini: no handler and no token snapshot stands in the way.
    Binding {
        target: VitrailTokens
        property: "iconVariant"
        value: VitrailTokens.font.iconVariantOf(shell.prefs.uiIcons)
    }

    onTokenValuesChanged: shell.syncTokens()
    onDarkChanged: {
        shell.syncTokens()
        // The automatic switch at 07:00 / 19:00 reaches the other apps too.
        vitrailCli.exec(["python3", "-m", "vitrail.cli", "theme", "apply", "--mode", shell.dark ? "dark" : "light"])
    }
    Component.onCompleted: {
        shell.startupMark("configuration complete")
        shell.syncTokens()
        shell.refreshKeyboards()
        // A previous bar may have left the Escape bind of its keyboard enabled.
        shell.grabKeyboardEscape(false)
        calendarLoadDebounce.restart()
    }
    Component.onDestruction: if (shell.keyboardOskOpen) shell.grabKeyboardEscape(false)

    // The dashboard's pomodoro and timer: kept here, not in the popup, so a
    // running session goes on while the popup is closed and survives a reload
    // (the state and end time live in misc.ini).
    TimerEngine {
        id: focusTimers

        workMinutes: shell.prefNumber("pomodoroWork", VitrailTokens.ranges.pomodoroWork.value)
        restMinutes: shell.prefNumber("pomodoroRest", VitrailTokens.ranges.pomodoroRest.value)
        cycles: shell.prefNumber("pomodoroCycles", VitrailTokens.ranges.pomodoroCycles.value)
        timerMinutes: shell.prefNumber("timerMinutes", VitrailTokens.ranges.timerMinutes.value)
        savedPomodoro: shell.prefs.pomodoroState || ""
        savedTimer: shell.prefs.timerState || ""
        onPersist: function (key, value) { shell.setPref(key, value) }
        onFinished: function (kind, phase) { shell.timerFinished(kind, phase) }
    }

    // The desktop widgets' services, shared by every monitor (unlike the
    // dashboard popup, which runs them only while its tab is open).
    DesktopData {
        id: desktopData

        active: shell.desktopWidgetsActive || shell.locked
    }

    // Live calendar events (vitrail/calendar.py): cached on disk, synced on an
    // interval and whenever calendarSources / calendarLocalAuto change.
    property var calendarEvents: []
    property bool calendarSyncing: false
    readonly property var calendarOptions: ({
        firstDay: shell.prefs.calendarFirstDay || "monday",
        weekNumbers: shell.prefBool("calendarWeekNumbers", false)
    })
    readonly property string calendarSourcesKey: String(shell.prefs.calendarSources || "")
                                               + "|" + String(shell.prefs.calendarLocalAuto)
    onCalendarSourcesKeyChanged: calendarLoadDebounce.restart()

    function refreshCalendar(force) {
        if (calendarProc.running)
            return
        shell.calendarSyncing = true
        calendarProc.mode = force === true ? "sync" : "state"
        calendarProc.running = true
    }

    function openCalendarApp() {
        Quickshell.execDetached(["gnome-calendar"])
    }

    function launchDesktopShortcut(kind, target, label, screen) {
        var value = String(target || "").trim()
        if (value === "")
            return
        if (kind === "folder") {
            var folderPath = value.replace(/^~(?=\/|$)/, Quickshell.env("HOME") || "")
            Quickshell.execDetached(["sh", "-c",
                "root=\"$1\"; shift; PYTHONPATH=\"$root\" exec python3 -m vitrail.files folder \"$1\"",
                "sh", Quickshell.shellDir + "/..", folderPath])
            return
        }
        if (kind === "command") {
            Quickshell.execDetached(["sh", "-c", value])
            return
        }
        var focusMonitor = Hyprl.focusMonitor(screen ? screen.name : "")
        if (focusMonitor !== "")
            Hyprland.dispatch(focusMonitor)
        var entry = shell.desktopEntryForDockApp({ id: value, desktop: value, name: label, icon: value })
        if (entry) {
            entry.execute()
            return
        }
        Quickshell.execDetached(["gtk-launch", value.replace(/\.desktop$/i, "")])
    }

    property string systemAvatarPath: ""

    Process {
        id: systemAvatarProc

        running: true
        command: ["python3", "-m", "vitrail.files", "avatar-path"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(this.text)
                    if (parsed && typeof parsed.path === "string")
                        shell.systemAvatarPath = parsed.path
                } catch (e) {}
            }
        }
    }

    Process {
        id: liveShortcutFolderProc

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: {
                var picked = ""
                try {
                    var parsed = JSON.parse(this.text)
                    if (parsed && typeof parsed.path === "string")
                        picked = parsed.path
                } catch (e) {}
                if (picked !== "") {
                    var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                    var next = ShortcutsJS.addItem(list, "folder", "", picked, "folder")
                    shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                    shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                }
            }
        }
    }

    Timer {
        id: calendarLoadDebounce

        interval: 250
        onTriggered: shell.refreshCalendar(false)
    }

    Timer {
        id: calendarSyncTimer

        interval: Math.max(5, shell.prefNumber("calendarInterval", 30)) * 60000
        repeat: true
        running: shell.prefNumber("calendarInterval", 30) > 0
        onTriggered: shell.refreshCalendar(true)
    }

    Process {
        id: calendarProc

        property string mode: "state"

        command: ["python3", "-m", "vitrail.calendar", calendarProc.mode]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var doc = JSON.parse(this.text)
                    shell.calendarEvents = (doc && Array.isArray(doc.events)) ? doc.events : []
                } catch (e) {}
                shell.calendarSyncing = false
            }
        }
        onExited: shell.calendarSyncing = false
    }

    // The elements that show only while active (bar.ini `barActiveOnly`).
    readonly property var activeOnlyIds: Elements.activeOnly(shell.prefs.barActiveOnly)

    // Whether any monitor's bar draws the element: its data runs only then.
    function barShows(id) {
        var text = shell.prefs.barLayout || ""
        return Quickshell.screens.some(function (screen) {
            return Layouts.effective(text, screen.name).hidden.indexOf(id) < 0
        })
    }

    function desktopShows(id) {
        var text = shell.prefs.desktopLayout || ""
        var sync = shell.prefBool("desktopSync", true)
        return Quickshell.screens.some(function (screen) {
            var list = Layouts.effective(text, screen.name, null, "desktop", sync).widgets
            for (var i = 0; i < list.length; i++) {
                if (list[i].id === id)
                    return true
            }
            return false
        })
    }

    // The volume bar element's data (vitrail/audio.py): polled faster while
    // its popup is open, and re-read once an action has settled.
    BarSnapshot {
        id: audioData

        module: "audio"
        interval: shell.popupOpen && (shell.popupKind === "volume"
                                      || (shell.popupKind === "dashboard" && shell.dashboardTab === "volume"))
                  ? 1000 : 4000
        active: shell.barShows("volume") || shell.dashboardShows("volume")
    }

    Timer {
        id: audioSettle

        interval: 250
        onTriggered: audioData.refresh()
    }

    // One `python3 -m vitrail.audio <args>` process per action (volume, mute,
    // move, default device); the snapshot follows a moment later.
    function audioAction(args) {
        Quickshell.execDetached(["sh", "-c",
            "root=\"$1\"; shift; PYTHONPATH=\"$root\" exec python3 -m vitrail.audio \"$@\"",
            "sh", Quickshell.shellDir + "/.."].concat(args))
        audioSettle.restart()
    }

    // The updates bar element's data (vitrail/updates.py): the interval is the
    // element's own preference (minutes), so the three check programs do not
    // run more often than the user asked.
    BarSnapshot {
        id: updatesData

        module: "updates"
        interval: Updates.intervalMs(shell.prefs.updatesInterval)
        active: shell.barShows("updates") || shell.dashboardShows("updates") || shell.desktopShows("health")
    }

    // The last usable snapshot: the baseline the "new updates" notice diffs
    // against. The first one after start is silent (see considerUpdates).
    property var updatesSeen: null

    Connections {
        target: updatesData

        function onSnapshotChanged() { shell.considerUpdates(updatesData.snapshot) }
    }

    // The shell's one resources sampler (vitrail/resources.py `state --tick`),
    // read once per tick for every consumer: the Resources element's button
    // and popup, and the Network usage element's. It runs only while one of
    // them is in a bar, and asks for the top processes only while the Resources
    // popup is open. One process per tick, one timer, one history ring.
    ResourcesSampler {
        id: resourcesSampler

        interval: shell.prefNumber("resourcesInterval", VitrailTokens.ranges.resourcesInterval.value)
        active: shell.barShows("resources") || shell.barShows("netusage")
                || shell.dashboardShows("resources") || shell.dashboardShows("netusage")
                || shell.desktopWidgetsActive || shell.locked
        withTop: (shell.popupOpen && shell.popupKind === "resources")
                 || (shell.popupOpen && shell.popupKind === "dashboard"
                     && shell.dashboardTab === "resources")
    }

    // The system health bar element's data (vitrail/health.py), read once a
    // minute and only while the element is in a bar; the popup asks for a fresh
    // one when it opens. Its two preferences are read by the module itself, so
    // a change of either asks for a new snapshot at once.
    BarSnapshot {
        id: healthData

        module: "health"
        interval: 60000
        active: shell.barShows("health") || shell.dashboardShows("health") || shell.desktopShows("health")
    }

    readonly property string healthKey: String(shell.prefs.healthChecks) + "|" + String(shell.prefs.healthDiskThreshold)

    onHealthKeyChanged: healthData.refresh()

    // The privacy bar element's data (vitrail/privacy.py), read every two
    // seconds while the element is in a bar (a capture should show at once) and
    // again when the popup opens. Only the watched kinds are asked for; a
    // preference that watches nothing asks for all and the element ignores
    // them (bar/privacy/privacy.js).
    BarSnapshot {
        id: privacyData

        module: "privacy"
        interval: 2000
        arguments: Privacy.watchArguments(shell.prefs.privacyWatch)
        active: shell.barShows("privacy") || shell.dashboardShows("privacy")
    }

    // Cut off: the module re-reads the graph and destroys that one stream only
    // while it is still that use. One at a time.
    function privacyCut(kind, node) {
        if (privacyCutter.running || kind === "" || !isFinite(node) || node < 0)
            return
        privacyCutter.command = ["python3", "-m", "vitrail.privacy", "stop", String(kind), String(Math.floor(node))]
        privacyCutter.running = true
    }

    Process {
        id: privacyCutter

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: privacyData.refresh()
    }

    // The bar's own load failures, for the health list (bar/health/health.js,
    // the documented `bar` problem): how many entries of each element id sit in
    // `Loader.Error` right now. BarEntry.failed is the signal.
    property var barFailures: ({})
    readonly property var barFailedIds: Object.keys(shell.barFailures)

    function noteBarFailure(entry, failed) {
        var id = String(entry.id !== undefined ? entry.id : "chip")
        var next = {}
        for (var key in shell.barFailures)
            next[key] = shell.barFailures[key]
        next[id] = (next[id] || 0) + (failed ? 1 : -1)
        if (next[id] <= 0)
            delete next[id]
        shell.barFailures = next
    }

    // The popup's Fix and Logs: the problem's argv in the user's terminal,
    // where the user sees it run; the bar never fixes anything on its own.
    function runHealth(argv) {
        if (!Health.hasArgv(argv))
            return
        Quickshell.execDetached(Commands.runInTerminal(argv))
        shell.closePopup()
    }

    // The disks bar element's data (vitrail/disks.py): polled faster while its
    // popup is open. It also runs with automount on, so a drive plugged in
    // while the element is not in a bar is still mounted.
    BarSnapshot {
        id: disksData

        module: "disks"
        interval: shell.popupOpen && (shell.popupKind === "disks"
                                      || (shell.popupKind === "dashboard" && shell.dashboardTab === "disks"))
                  ? 1000 : 4000
        active: shell.barShows("disks") || shell.prefBool("disksAutomount", false)
                || shell.dashboardShows("disks") || shell.desktopShows("disks")
    }

    // The names automount has already tried: a drive stays here while it is
    // connected, so a slow or failed mount is not retried in a loop; it leaves
    // with the drive, so plugging it back in mounts it again.
    property var disksTried: []
    // The actions waiting for the one running process, in order.
    property var disksQueue: []
    // The last udisksctl failure: the popup shows it as a calm line.
    property string disksError: ""

    Connections {
        target: disksData

        function onSnapshotChanged() { shell.considerDisks(disksData.snapshot) }
    }

    // Automount, on the element's own snapshot: no polling loop and no second
    // timer. A newly seen drive is recorded before its mount starts.
    // The internal drives the owner asked to mount when the bar starts. One
    // try per session each: a drive that is already mounted is left alone.
    property bool disksBootDone: false

    function mountBootDisks(snapshot) {
        if (shell.disksBootDone || !Disks.ready(snapshot))
            return
        shell.disksBootDone = true
        var wanted = Disks.parseBoot(shell.prefs.disksBootMount || "")
        if (wanted.length === 0)
            return
        var list = snapshot.devices || []
        for (var i = 0; i < list.length; i++) {
            if (!list[i].mounted && list[i].internal && Disks.bootWanted(shell.prefs.disksBootMount || "", list[i]))
                shell.disksAct(["mount", list[i].name])
        }
    }

    function considerDisks(snapshot) {
        shell.mountBootDisks(snapshot)
        var fresh = Disks.automountCandidates(shell.disksTried, snapshot, shell.prefs.disksIgnore || "",
                                              shell.prefBool("disksAutomount", false))
        shell.disksTried = Disks.retainAttempted(shell.disksTried, snapshot)
        for (var i = 0; i < fresh.length; i++) {
            shell.disksTried = shell.disksTried.concat([fresh[i]])
            shell.disksAct(["mount", fresh[i]])
        }
    }

    // One `python3 -m vitrail.disks <action>` process at a time; the popup's
    // actions and automount share the same queue.
    function disksAct(args) {
        if (!Array.isArray(args) || args.length === 0)
            return
        shell.disksQueue = shell.disksQueue.concat([args])
        shell.runNextDiskAction()
    }

    function runNextDiskAction() {
        if (disksAction.running || shell.disksQueue.length === 0)
            return
        var args = shell.disksQueue[0]
        shell.disksQueue = shell.disksQueue.slice(1)
        disksAction.verb = String(args[0])
        disksAction.command = ["python3", "-m", "vitrail.disks"].concat(args)
        disksAction.running = true
    }

    function disksFinished(text) {
        if (String(text || "").trim() === "") {
            shell.disksError = ""
            return
        }
        var answer = Elements.snapshot(text)
        if (answer.ok === true)
            shell.disksError = ""
        else
            shell.disksError = String(answer.error !== undefined ? answer.error : text)
    }

    Process {
        id: disksAction

        property string verb: ""

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.disksFinished(this.text)
        }
        onExited: {
            disksData.refresh()
            if (disksAction.verb === "open")
                shell.closePopup()
            Qt.callLater(shell.runNextDiskAction)
        }
    }

    // The containers bar element's data (vitrail/containers.py): docker or
    // podman, whichever the preference asks for or is installed. Polled faster
    // while its popup is open, since a start or stop should show at once.
    BarSnapshot {
        id: containersData

        module: "containers"
        arguments: Containers.engineArguments(shell.prefs.containersEngine || "auto")
        interval: shell.popupOpen && (shell.popupKind === "containers"
                                      || (shell.popupKind === "dashboard" && shell.dashboardTab === "containers"))
                  ? 4000 : 15000
        active: shell.barShows("containers") || shell.dashboardShows("containers") || shell.desktopShows("containers")
    }

    // The last start/stop failure: the popup shows it as a calm line.
    property string containersError: ""

    // One click's action: logs open the shell's terminal; start and stop run
    // one engine process at a time, then refresh the snapshot.
    function containersAct(action, id) {
        var argv = Containers.command(Containers.engineOf(containersData.snapshot), action, id)
        if (argv.length === 0)
            return
        if (action === "logs") {
            Quickshell.execDetached(Commands.runInTerminal(argv))
            shell.closePopup()
            return
        }
        if (containersAction.running)
            return
        shell.containersError = ""
        containersAction.verb = action
        containersAction.failure = ""
        containersAction.command = argv
        containersAction.running = true
    }

    Process {
        id: containersAction

        property string verb: ""
        property string failure: ""

        stderr: StdioCollector {
            onStreamFinished: containersAction.failure = this.text
        }
        onExited: function (exitCode) {
            if (exitCode !== 0) {
                var text = containersAction.failure.trim()
                shell.containersError = text !== ""
                    ? text
                    : shell.t("bar.containers.actionFailed").replace("%1", containersAction.verb)
                                                               .replace("%2", exitCode)
            }
            containersAction.failure = ""
            containersData.refresh()
        }
    }

    // The peripherals battery bar element's data (vitrail/battery.py): UPower
    // answers at once, so the bar's own poll is slow; the open popup asks more
    // often to follow a device that is charging.
    BarSnapshot {
        id: peripheralsData

        module: "battery"
        interval: shell.popupOpen && (shell.popupKind === "peripherals"
                                      || (shell.popupKind === "dashboard" && shell.dashboardTab === "peripherals"))
                  ? 3000 : 30000
        active: shell.barShows("peripherals") || shell.dashboardShows("peripherals")
                || shell.desktopWidgetsActive || shell.locked
    }

    readonly property string lockNetworkKind: {
        var devices = Networking.devices.values
        for (var i = 0; i < devices.length; i++) {
            if (devices[i] && devices[i].type === DeviceType.Wired && devices[i].connected)
                return "ethernet"
        }
        for (var j = 0; j < devices.length; j++) {
            if (devices[j] && devices[j].type === DeviceType.Wifi && devices[j].connected)
                return "wifi"
        }
        return "offline"
    }

    readonly property var lockNotificationRows: {
        var _rev = toasts.revision
        var out = []
        for (var i = 0; i < toasts.history.count; i++) {
            var r = toasts.history.get(i)
            var iconName = String(r.icon || r.desktopEntry || "")
            var resolved = ""
            if (iconName !== "") {
                resolved = /^(\/|file:|qrc:)/.test(iconName) ? iconName : Quickshell.iconPath(iconName, true)
            }
            if (resolved === "" && r.desktopEntry) {
                resolved = Quickshell.iconPath(String(r.desktopEntry), true)
            }
            if (resolved === "" && r.appName) {
                resolved = Quickshell.iconPath(String(r.appName).toLowerCase(), true)
            }
            out.push({
                nid: r.nid !== undefined && r.nid !== null ? String(r.nid) : String(i),
                appName: r.appName || "",
                desktopEntry: r.desktopEntry || "",
                summary: r.summary || "",
                body: r.body || "",
                icon: iconName,
                iconPath: resolved,
                image: r.image || "",
                conversation: r.conversation || "",
                arrived: Number(r.arrived) || 0,
                urgent: r.urgent === true
            })
        }
        return out
    }

    readonly property var mainBatteryInfo: {
        var dev = UPower.displayDevice
        if (!DevicesJS.batteryShown(dev))
            return ({ present: false, percentage: null, state: "unknown", timeToEmpty: 0, powerRate: 0 })
        var rate = Number(dev.changeRate)
        return ({
            present: true,
            percentage: Math.round(dev.percentage * (dev.percentage <= 1 ? 100 : 1)),
            state: DevicesJS.batteryState(dev.state),
            timeToEmpty: Math.round(DevicesJS.batterySeconds(dev) / 60),
            powerRate: (isFinite(rate) && rate > 0) ? Math.round(rate * 10) / 10 : 0
        })
    }

    // --- brightness: the OSD's monitors and the night light -----------------
    // One reader for both the OSD and this popup: `vitrail brightness list`
    // (brightnessctl for a laptop panel, ddcutil for external monitors) is
    // cached by the OSD's BrightnessState, so the element never runs a second
    // detection.
    readonly property var brightnessSnapshot: ({
        status: osdController.light.status,
        devices: osdController.light.devices
    })
    readonly property real brightnessStepValue: Brightness.step(
        shell.prefNumber("brightnessStep", VitrailTokens.ranges.brightnessStep.value))

    readonly property var nightLightSchedule: Brightness.scheduleOf(shell.prefs.nightLightSchedule)
    readonly property real nightLightTemperature: Brightness.temperature(
        shell.prefNumber("nightLightTemperature", Brightness.TEMPERATURE_DEFAULT))
    readonly property bool nightLightOn: shell.prefBool("nightLightEnabled", false)

    // The weather module's sun times when its answer has them; sun mode falls
    // back to the fixed hours when it does not (vitrail/nightlight.py).
    readonly property var sunTimes: {
        var sun = (weatherData.snapshot || ({}))["sun"] || ({})
        return { sunrise: sun.sunrise || "", sunset: sun.sunset || "" }
    }

    // The weather is only needed while the element is in a bar or the night
    // light switch is on (the schedule may use the sun while the popup is
    // closed). The bar element owns the interval; its own cache keeps a poll
    // inside the module's window cheap.
    BarSnapshot {
        id: weatherData

        module: "weather"
        interval: Weather.intervalMs(shell.prefs.weatherInterval)
        active: shell.barShows("weather") || shell.barShows("brightness") || shell.nightLightOn
    }

    // A unit change must not wait for the next poll: the snapshot's units and
    // its cache key both change with the preference. `prefs` is a plain JS
    // object (Prefs.merge), so it cannot be a Connections target; this copies
    // the one key and reacts to it.
    readonly property string weatherUnits: String(shell.prefs.weatherUnits || "")
    onWeatherUnitsChanged: weatherData.refresh()

    // The market bar element's data (vitrail/market.py): one keyless CoinGecko
    // request per poll for every chosen symbol, cached for five minutes by the
    // module. The preference's floor is that cache, so a poll never makes the
    // service pay for an answer it already gave.
    BarSnapshot {
        id: marketData

        module: "market"
        arguments: Market.commandArguments(shell.prefs.marketSymbols, shell.prefs.marketCurrency)
        interval: Market.intervalMs(shell.prefs.marketInterval)
        active: (shell.barShows("market") || shell.dashboardShows("market") || shell.desktopShows("market"))
                && Market.symbolsOf(shell.prefs.marketSymbols).length > 0
    }


    // The downloads bar element's data (vitrail/downloads.py): the files a
    // downloader is still writing. One scan a second while the element is in a
    // bar, and again when its popup opens; the module's cache carries speed,
    // elapsed time and the finished ones between the one-shot polls.
    BarSnapshot {
        id: downloadsData

        module: "downloads"
        interval: 1000
        active: shell.barShows("downloads") || shell.dashboardShows("downloads")
    }

    // The popup's night light state. BarSnapshot asks the module's `state`
    // with this element's schedule, so the maths and the next change stay in
    // vitrail/nightlight.py.
    BarSnapshot {
        id: nightlightData

        module: "nightlight"
        arguments: shell.nightLightArguments()
        interval: shell.popupOpen && (shell.popupKind === "brightness"
                                      || (shell.popupKind === "dashboard" && shell.dashboardTab === "brightness"))
                  ? 4000 : 60000
        active: shell.barShows("brightness") || shell.dashboardShows("brightness")
    }

    function nightLightArguments() {
        var sun = shell.sunTimes
        var args = []
        args.push("--mode")
        args.push(shell.nightLightSchedule.mode)
        args.push("--start")
        args.push(shell.nightLightSchedule.start)
        args.push("--end")
        args.push(shell.nightLightSchedule.end)
        args.push("--temperature")
        args.push(String(shell.nightLightTemperature))
        args.push("--sunrise")
        args.push(sun.sunrise)
        args.push("--sunset")
        args.push(sun.sunset)
        return args
    }

    // The schedule's one timer: one `apply` per minute at most, and only while
    // the switch is on. `apply` reads the schedule and the sun times itself
    // (vitrail/nightlight.py), so this stays true with the popup closed.
    Timer {
        id: nightLightTick

        interval: 60000
        repeat: true
        running: shell.nightLightOn
        triggeredOnStart: true
        onTriggered: shell.applyNightLight()
    }

    function applyNightLight() {
        if (!nightLightApply.running)
            nightLightApply.running = true
    }

    Process {
        id: nightLightApply

        command: ["python3", "-m", "vitrail.nightlight", "apply"].concat(shell.nightLightArguments())
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: nightlightData.refresh()
    }

    Timer {
        id: nightLightSettle

        interval: 500
        onTriggered: nightlightData.refresh()
    }

    function nightLightAction(args) {
        Quickshell.execDetached(["sh", "-c",
            "root=\"$1\"; shift; PYTHONPATH=\"$root\" exec python3 -m vitrail.nightlight \"$@\"",
            "sh", Quickshell.shellDir + "/.."].concat(args))
        nightLightSettle.restart()
    }

    // The popup's switch writes the preference; turning it on lets the timer's
    // first tick apply at once, turning it off returns the screen to identity.
    function setNightLight(on) {
        shell.setPref("nightLightEnabled", on ? "true" : "false")
        if (!on)
            shell.nightLightAction(["disable"])
        nightlightData.refresh()
    }

    function syncTokens() {
        VitrailTokens.configure(wallpaper, shell.dark, shell.prefs.surfaceStyle, shell.tokenValues)
    }

    // --- the window and its workspaces ---------------------------------------
    // The active toplevel names the title in the centre of the bar; its IPC
    // object carries the class Hyprland does not expose as a property.
    readonly property string activeWindowAddress: Hyprland.activeToplevel
                                                    ? String(Hyprland.activeToplevel.address || "") : ""
    readonly property string activeWindowTitle: Hyprland.activeToplevel
                                                  ? String(Hyprland.activeToplevel.title || "") : ""
    readonly property string activeWindowClass: {
        var top = Hyprland.activeToplevel
        if (!top)
            return ""
        var ipc = top.lastIpcObject || ({})
        return String(ipc["class"] || "")
    }
    function workspaceIcon(klass) {
        var icon = Workspaces.iconFor(DesktopEntries.applications.values, klass)
        return icon === "" ? "" : Quickshell.iconPath(icon, true)
    }
    readonly property var notificationAlerts: {
        var rev = toasts.alertRevision
        return rev >= 0 ? Notifications.unseenEntries(toasts.unseenRows(), DesktopEntries.applications.values) : []
    }
    // One entry per workspace, with the app the pill should draw (see
    // bar/workspaces/workspaces.js).
    readonly property var rawWorkspaceEntries: Workspaces.collect(
        Hyprland.workspaces.values,
        Hyprland.activeToplevel ? Hyprland.activeToplevel.address : "")
    readonly property var workspaceEntries: Workspaces.annotate(
        shell.rawWorkspaceEntries,
        shell.notificationAlerts,
        shell.prefBool("workspacesNotify", true))
    readonly property int activeWorkspaceId: {
        var list = shell.rawWorkspaceEntries || []
        for (var i = 0; i < list.length; i++) {
            if (list[i].active === true)
                return list[i].id
        }
        return 0
    }
    onActiveWindowClassChanged: {
        if (shell.activeWindowClass !== "")
            toasts.markSeenForKeys([shell.activeWindowClass], DesktopEntries.applications.values)
    }
    onActiveWorkspaceIdChanged: {
        if (shell.activeWorkspaceId <= 0)
            return
        var list = shell.rawWorkspaceEntries || []
        for (var i = 0; i < list.length; i++) {
            if (list[i].id === shell.activeWorkspaceId && list[i].classes && list[i].classes.length > 0) {
                toasts.markSeenForKeys(list[i].classes, DesktopEntries.applications.values)
                break
            }
        }
    }

    // --- system modes ---------------------------------------------------------
    readonly property var systemModesList: ModesJS.decode(shell.prefs.systemModes || "")
    readonly property var openWindowClasses: {
        var vals = Hyprland.toplevels ? Hyprland.toplevels.values : []
        var out = []
        for (var i = 0; i < vals.length; i++) {
            var top = vals[i]
            var ipc = top && top.lastIpcObject ? top.lastIpcObject : null
            var cls = ipc ? String(ipc["class"] || "") : ""
            if (cls !== "" && out.indexOf(cls) < 0)
                out.push(cls)
        }
        return out
    }
    readonly property var activeModeEval: ModesJS.evaluate(shell.systemModesList, {
        manualId: shell.prefs.activeModeManual || "",
        openClasses: shell.openWindowClasses,
        focusedClass: shell.activeWindowClass,
        fullscreen: shell.fullscreenAnywhere,
        now: shell.now
    })
    readonly property var activeMode: shell.activeModeEval ? shell.activeModeEval.mode : null
    readonly property string activeModeId: shell.activeMode ? shell.activeMode.id : ""
    readonly property string activeModeReason: shell.activeModeEval ? shell.activeModeEval.reason : "none"

    property bool modeReady: false
    property string appliedModeId: ""
    property var appliedModeObj: null

    Timer {
        id: modeSettleTimer

        interval: 300
        running: true
        onTriggered: {
            if (shell.prefFiles.length === 0 || Object.keys(shell.prefParts).length < shell.prefFiles.length) {
                modeSettleTimer.restart()
                return
            }
            shell.modeReady = true
            shell.reconcileActiveMode()
        }
    }

    Process {
        id: modeRunner

        property var queue: []
        onExited: shell.runNextModeCommand()
    }

    function runModeCommand(command) {
        modeRunner.queue.push(command)
        if (!modeRunner.running)
            shell.runNextModeCommand()
    }

    function runNextModeCommand() {
        var next = modeRunner.queue.shift()
        if (!next)
            return
        modeRunner.command = next
        modeRunner.running = true
    }

    function escapeLuaString(text) {
        return String(text || "")
            .replace(/\\/g, "\\\\")
            .replace(/"/g, "\\\"")
            .replace(/\n/g, "\\n")
            .replace(/\r/g, "\\r")
    }

    onActiveModeIdChanged: {
        if (shell.modeReady)
            shell.reconcileActiveMode()
    }

    function reconcileActiveMode() {
        if (!shell.modeReady)
            return
        if (shell.activeModeId === shell.appliedModeId) {
            if (shell.activeModeId === "" && String(shell.prefs.modeSnapshot || "").trim() !== "") {
                var stale = ModesJS.exitPlan(shell.prefs.modeSnapshot)
                if (Object.keys(stale).length > 0)
                    shell.applyLook(stale)
                shell.setPref("modeSnapshot", "")
            }
            return
        }

        var prev = shell.appliedModeObj
        var next = shell.activeMode
        var openClasses = shell.openWindowClasses || []
        var basePrefs = {}
        var prefKeys = Object.keys(shell.prefs || ({}))
        for (var pk = 0; pk < prefKeys.length; pk++)
            basePrefs[prefKeys[pk]] = shell.prefs[prefKeys[pk]]

        var exitValues = {}
        if (prev || String(shell.prefs.modeSnapshot || "").trim() !== "") {
            var snapText = String(shell.prefs.modeSnapshot || "")
            if (snapText.trim() !== "") {
                exitValues = ModesJS.exitPlan(snapText)
                var exitKeys = Object.keys(exitValues)
                for (var ek = 0; ek < exitKeys.length; ek++)
                    basePrefs[exitKeys[ek]] = exitValues[exitKeys[ek]]
            }
            if (prev) {
                var closeList = (prev.automation && prev.automation.closeAppsOnExit) || []
                var closed = {}
                for (var c = 0; c < closeList.length; c++) {
                    var pat = String(closeList[c] || "").trim()
                    if (pat === "")
                        continue
                    for (var o = 0; o < openClasses.length; o++) {
                        var openCls = openClasses[o]
                        if (!closed[openCls] && ModesJS.matchApp(pat, openCls)) {
                            closed[openCls] = true
                            shell.runModeCommand([
                                "hyprctl", "eval",
                                'hl.dispatch("closewindow", "class:' + shell.escapeLuaString(openCls) + '")'
                            ])
                        }
                    }
                }
            }
        }

        var plan = next
            ? ModesJS.enterPlan(next, basePrefs, PresetsJS.decode(shell.prefs.lookPresets || "[]"))
            : ({ changes: {}, snapshot: {} })

        var restoreOnly = {}
        var exKeys = Object.keys(exitValues)
        for (var rk = 0; rk < exKeys.length; rk++) {
            var rKey = exKeys[rk]
            if (!Object.prototype.hasOwnProperty.call(plan.changes, rKey))
                restoreOnly[rKey] = exitValues[rKey]
        }
        if (Object.keys(restoreOnly).length > 0)
            shell.applyLook(restoreOnly)

        var changeKeys = Object.keys(plan.changes)
        if (changeKeys.length > 0) {
            shell.setPref("modeSnapshot", JSON.stringify(plan.snapshot))
            shell.applyLook(plan.changes)
        } else if (String(shell.prefs.modeSnapshot || "").trim() !== "") {
            shell.setPref("modeSnapshot", "")
        }

        if (next) {
            var launchList = (next.automation && next.automation.launchApps) || []
            for (var l = 0; l < launchList.length; l++) {
                var cmd = String(launchList[l] || "").trim()
                if (cmd === "")
                    continue
                var bin = cmd.split(/\s+/)[0]
                if (ModesJS.anyAppMatches([bin], openClasses))
                    continue
                shell.runModeCommand([
                    "hyprctl", "eval",
                    'hl.exec_cmd("' + shell.escapeLuaString(cmd) + '")'
                ])
            }
        }

        shell.appliedModeId = shell.activeModeId
        shell.appliedModeObj = shell.activeMode
    }

    // --- the dock -------------------------------------------------------------
    // The pinned apps, in their stored order, and the windows Hyprland has
    // open. The dock shows both; the editor and the launcher only write the
    // first. The dock's own layer reads these as the preference files change.
    readonly property var dockPinnedList: DockJS.parsePinned(shell.prefs.dockPinned || "")
    property var dockOpenOrder: []
    readonly property var dockWindows: DockJS.windowsOf(
        Hyprland.toplevels.values,
        Hyprland.activeToplevel ? Hyprland.activeToplevel.address : "")
    readonly property var clockConfig: ({
        format: shell.prefs.clockFormat || "24h",
        amPm: shell.prefBool("clockAmPm", true),
        dateFormat: shell.prefs.dateFormat || "long",
        dateFormatCustom: shell.prefs.dateFormatCustom || "",
        style: shell.prefs.clockWidgetStyle || "full",
        analogBg: shell.prefs.clockAnalogBg || "circle",
        analogHands: shell.prefs.clockAnalogHands || "classic",
        bgOpacity: shell.prefNumber("clockBgOpacity", 1),
        analogMargin: shell.prefNumber("clockAnalogMargin", 0.5),
        showDate: shell.prefBool("clockShowDate", true),
        showSeconds: shell.prefBool("clockShowSeconds", true),
        font: shell.prefs.clockFont || "",
        weight: shell.prefs.clockWeight || "",
        italic: shell.prefBool("clockItalic", false)
    })

    readonly property var mediaOptions: ({
        style: shell.prefs.mediaStyle || "disc",
        sliderStyle: shell.prefs.mediaSliderStyle || "wave",
        adaptiveColors: shell.prefBool("mediaAdaptiveColors", false),
        idleMode: shell.prefs.mediaIdleMode || "show",
        showShuffleLoop: shell.prefBool("mediaShowShuffleLoop", true),
        showTime: shell.prefBool("mediaShowTime", true),
        showAppChip: shell.prefBool("mediaShowAppChip", true),
        showArtist: shell.prefBool("mediaShowArtist", true),
        animateArt: shell.prefBool("mediaAnimateArt", true),
        marquee: shell.prefBool("mediaMarquee", true),
        bgOpacity: shell.prefNumber("mediaBgOpacity", 1)
    })

    function focusMediaPlayer(desktopEntry, identity) {
        var toplevels = Hyprland.toplevels ? Hyprland.toplevels.values : []
        var addr = MediaJS.findPlayerWindowAddress(toplevels, desktopEntry, identity)
        if (addr !== "") {
            var cmd = Hyprl.focusWindow(addr)
            if (cmd !== "")
                Hyprland.dispatch(cmd)
        }
    }

    function setDockPinned(text) {
        if (String(text) !== String(shell.prefs.dockPinned || ""))
            shell.setPref("dockPinned", String(text))
    }

    // The launcher's menu pins or unpins one app, keeping the rest in order.
    function toggleDockPin(item) {
        shell.setDockPinned(DockJS.serializePinned(DockJS.togglePin(shell.dockPinnedList, item)))
    }

    function setDockWidgetPosition(id, position) {
        var widgets = DockJS.parseWidgets(shell.prefs.dockWidgets || "[]")
        var text = DockJS.serializeWidgets(DockJS.setWidget(widgets, id, true, position))
        if (text !== String(shell.prefs.dockWidgets || ""))
            shell.setPref("dockWidgets", text)
    }

    function removeDockWidget(id) {
        var widgets = DockJS.parseWidgets(shell.prefs.dockWidgets || "[]")
        var text = DockJS.serializeWidgets(DockJS.setWidget(widgets, id, false))
        if (text !== String(shell.prefs.dockWidgets || ""))
            shell.setPref("dockWidgets", text)
    }

    function desktopEntryForDockApp(app) {
        if (!app)
            return null
        var entries = DesktopEntries.applications.values
        var candidates = [
            DockJS.keyOf(app.desktop || app.id),
            DockJS.keyOf(app.id),
            DockJS.keyOf(app.icon)
        ].filter(function (k) { return k !== "" })
        for (var c = 0; c < candidates.length; c++) {
            var wanted = candidates[c]
            for (var i = 0; i < entries.length; i++) {
                var entry = entries[i]
                if (entry && DockJS.keyOf(entry.id) === wanted)
                    return entry
            }
        }
        var fallback = Workspaces.iconFor(entries, String(app.desktop || app.id || app.icon || ""))
        var fallbackKey = DockJS.keyOf(fallback)
        if (fallbackKey !== "") {
            for (var j = 0; j < entries.length; j++) {
                var item = entries[j]
                if (item && (DockJS.keyOf(item.icon) === fallbackKey
                             || DockJS.keyOf(item.id) === fallbackKey))
                    return item
            }
        }
        return null
    }

    // A pinned app that is not open: reserve its space and grow the drop from
    // the icon. The shell runs its desktop entry after the opening animation.
    function launchDockApp(app, rect, screen) {
        if (!app)
            return
        toasts.markSeenForKeys([app.id, app.desktop, app.name, app.icon], DesktopEntries.applications.values)
        // The pointer is over the dock, so its output is the one under the
        // mouse: focusing it opens the app on that output's workspace.
        var focusMonitor = Hyprl.focusMonitor(screen ? screen.name : "")
        if (focusMonitor !== "")
            Hyprland.dispatch(focusMonitor)
        var wanted = DockJS.keyOf(app.desktop || app.id)
        var entries = DesktopEntries.applications.values
        for (var i = 0; i < entries.length; i++) {
            if (DockJS.keyOf(entries[i].id) === wanted) {
                shell.beginLaunch(app, rect, screen, entries[i])
                return
            }
        }
        var entry = shell.desktopEntryForDockApp(app)
        if (entry)
            shell.beginLaunch(app, rect, screen, entry)
    }

    function openDockAppOnWorkspace(app, workspaceId, rect, screen) {
        if (!app)
            return
        toasts.markSeenForKeys([app.id, app.desktop, app.name, app.icon], DesktopEntries.applications.values)
        var focusMonitor = Hyprl.focusMonitor(screen ? screen.name : "")
        if (focusMonitor !== "")
            Hyprland.dispatch(focusMonitor)
        var focusWorkspace = Hyprl.focusWorkspace(workspaceId)
        if (focusWorkspace !== "")
            Hyprland.dispatch(focusWorkspace)
        var entry = shell.desktopEntryForDockApp(app)
        if (entry) {
            shell.beginLaunch(app, rect, screen, entry)
        } else if (app.open && String(app.address || "") !== "") {
            var moveCmd = Hyprl.moveWindowToWorkspace(app.address, workspaceId)
            if (moveCmd !== "")
                Hyprland.dispatch(moveCmd)
            var focusWindow = Hyprl.focusWindow(app.address)
            if (focusWindow !== "")
                Hyprland.dispatch(focusWindow)
        }
    }

    function closeDockApp(app) {
        if (!app)
            return
        var seen = ({})
        var targets = []
        function addAddress(value) {
            var addr = String(value || "").trim()
            if (addr === "" || seen[addr] === true)
                return
            seen[addr] = true
            targets.push(addr)
        }
        var wins = app.windows || []
        for (var i = 0; i < wins.length; i++) {
            var win = wins[i]
            if (!win)
                continue
            var list = win.addresses || []
            for (var j = 0; j < list.length; j++)
                addAddress(list[j])
            addAddress(win.address)
        }
        addAddress(app.address)
        for (var k = 0; k < targets.length; k++) {
            var closeCmd = Hyprl.closeWindow(targets[k])
            if (closeCmd !== "")
                Hyprland.dispatch(closeCmd)
        }
    }

    function toggleDockAppPin(app) {
        if (!app)
            return
        var entry = shell.desktopEntryForDockApp(app)
        var alreadyPinned = app.kind === "pinned" || DockJS.isPinned(shell.dockPinnedList, app.id || app.desktop)
        var item = alreadyPinned ? {
            id: String(app.id || app.desktop || ""),
            desktop: String(app.desktop || app.id || ""),
            name: String(app.name || (entry ? entry.name : "") || app.id || ""),
            icon: String(app.icon || (entry ? entry.icon : "") || "")
        } : (entry ? {
            id: String(entry.id || app.desktop || app.id || ""),
            desktop: String(entry.id || app.desktop || app.id || ""),
            name: String(entry.name || app.name || entry.id || app.id || ""),
            icon: String(entry.icon || app.icon || "")
        } : {
            id: String(app.id || app.desktop || ""),
            desktop: String(app.desktop || app.id || ""),
            name: String(app.name || app.id || ""),
            icon: String(app.icon || "")
        })
        shell.toggleDockPin(item)
    }

    // An app chosen in the launcher: the row's rect is already window-local.
    function launchFromLauncher(item, rect, screen) {
        shell.beginLaunch(item, rect, screen, item.entry)
    }

    function launchFromLauncherToWorkspace(item, workspaceId, rect, screen) {
        if (!item)
            return
        var focusMonitor = Hyprl.focusMonitor(screen ? screen.name : "")
        if (focusMonitor !== "")
            Hyprland.dispatch(focusMonitor)
        var focusWorkspace = Hyprl.focusWorkspace(workspaceId)
        if (focusWorkspace !== "")
            Hyprland.dispatch(focusWorkspace)
        shell.beginLaunch(item, rect, screen, item.entry)
    }

    Timer {
        id: launchPoll

        interval: VitrailTokens.droplet.poll
        repeat: true
        onTriggered: shell.trackLaunch()
    }

    // The drop's own fade plus a frame, so the request is cleared only after
    // the overlay finished fading.
    Timer {
        id: launchFade

        interval: VitrailTokens.droplet.fade + VitrailTokens.droplet.settle
        onTriggered: shell.endLaunch()
    }

    // A close owns the overlay for its whole burst, then the next queued close
    // (or a waiting launch) takes it.
    Timer {
        id: closeFade

        interval: VitrailTokens.droplet.map + VitrailTokens.droplet.burst.duration + VitrailTokens.droplet.settle
        onTriggered: shell.endClose()
    }

    // Hyprland's model is the source of truth; the slow timer also refreshes
    // the rects of windows that move without adding or removing a toplevel.
    Timer {
        interval: VitrailTokens.droplet.refresh
        running: true
        repeat: true
        onTriggered: shell.syncToplevels()
    }

    // Hyprland's first lists can arrive in pieces: take a baseline for one
    // second before treating a window as new.
    Timer {
        interval: VitrailTokens.droplet.refresh
        running: !shell.liveWarm
        onTriggered: {
            shell.liveRects = DropletJS.sync(({}), Hyprland.toplevels.values).rects
            shell.liveWarm = true
        }
    }

    Connections {
        target: Hyprland.toplevels

        function onValuesChanged() { shell.syncToplevels() }
    }

    // A window vanished since the last read: its ring of droplets leaves its last
    // rect while the window shrinks natively. Windows are never given a drop on
    // opening unless the dock/launcher asked for one: Hyprland animates them.
    function syncToplevels() {
        var values = Hyprland.toplevels.values
        var result = DropletJS.sync(shell.liveRects, values)
        // A newcomer can be in the model before its IPC object carries at/size:
        // ask Hyprland for the fresh list instead of waiting for the next tick.
        if (values.length > Object.keys(result.rects).length)
            Hyprland.refreshToplevels()
        shell.liveRects = result.rects
        if (!shell.liveWarm)
            return
        var animate = shell.prefBool("launchAnimation", true)
        if (shell.editMode)
            return
        if (animate) {
            for (var c = 0; c < result.closed.length; c++)
                shell.beginClose(result.closed[c])
        }
    }

    function pumpClose() {
        if (shell.launchRequest || shell.closeRequest || shell.closeQueue.length === 0)
            return
        var next = DropletJS.nextClose(shell.closeQueue)
        shell.closeQueue = next.queue
        shell.closeRequest = next.request
        closeFade.restart()
    }

    function endClose() {
        closeFade.stop()
        shell.closeRequest = null
        shell.pumpClose()
    }

    // Puff the closing window's last rect; never overwrite a burst in flight.
    function beginClose(window) {
        if (!window || DropletJS.own(window))
            return
        var centre = { x: window.rect.x + window.rect.width / 2,
                       y: window.rect.y + window.rect.height / 2 }
        var screen = DropletJS.screenFor(centre, Quickshell.screens)
        if (!screen)
            return
        var request = DropletJS.closing(DropletJS.local(window.rect, screen),
                                        Date.now(), screen.name)
        shell.closeQueue = DropletJS.enqueueClose(shell.closeQueue, request)
        shell.pumpClose()
    }

    // Reserve the real space and grow the drop before running the desktop entry.
    // With the animation disabled there is no opening to wait for.
    function beginLaunch(app, rect, screen, entry) {
        if (!shell.prefBool("launchAnimation", true) || shell.editMode) {
            if (entry)
                entry.execute()
            return
        }
        var target = screen || shell.focusedScreen
        if (!target) {
            if (entry)
                entry.execute()
            return
        }
        var origin = rect && rect.width > 0 && rect.height > 0
                     ? rect
                     : { x: Math.round(target.width / 2),
                         y: Math.round(target.height / 2), width: 2, height: 2 }
        var started = Date.now()
        var request = DropletJS.request(app, origin, origin, started,
                                        VitrailTokens.droplet.timeout, target.name)
        if (!request) {
            if (entry)
                entry.execute()
            return
        }
        shell.launchKnown = DropletJS.addresses(Hyprland.toplevels.values)
        shell.launchScreen = target
        var launchAt = started + VitrailTokens.duration("slow")
        shell.launchRequest = DropletJS.schedule(request, entry || null, launchAt)
        Hyprland.refreshToplevels()
        launchFade.stop()
        launchPoll.restart()
        // The drop starts on the icon; once the pointer is known it moves to
        // the slot the new window will take (predictLaunch).
        launchCursorRun.run(["hyprctl", "-j", "cursorpos"], String(started))
    }

    // The pointer answered: reserve the slot dwindle will give the new window,
    // unless the request moved on or the layout cannot be foretold.
    function predictLaunch(tag, output) {
        var request = shell.launchRequest
        if (!request || request.phase !== "hold" || String(request.started) !== tag
                || !shell.launchScreen)
            return
        var predicted = DropletJS.forecast(shell.layoutOptions, Hyprland.toplevels.values,
                                           Hyprland.monitorFor(shell.launchScreen),
                                           DropletJS.parseCursor(output))
        if (predicted)
            shell.launchRequest = DropletJS.copy(
                request, { target: DropletJS.local(predicted, shell.launchScreen) })
    }

    // Launch only after the opening animation, then wait for the window to map.
    // The window animates itself (Hyprland's windowsIn), so the drop hands over
    // as soon as the new window's rect is known: at once when it landed on the
    // predicted slot, after it stopped moving otherwise.
    function trackLaunch() {
        var request = shell.launchRequest
        if (!request) {
            launchPoll.stop()
            return
        }
        var now = Date.now()
        request = DropletJS.launch(request, now)
        shell.launchRequest = request
        if (request.phase === "fading" || request.phase === "closing")
            return
        if (request.phase === "settling") {
            request = DropletJS.settle(request, Hyprland.toplevels.values, now)
            if (request.phase === "settled")
                shell.handOver(request)
            else
                shell.launchRequest = request
            return
        }
        var found = DropletJS.arrival(request, Hyprland.toplevels.values, shell.launchKnown,
                                      shell.launchScreen)
        if (found) {
            if (DropletJS.near(DropletJS.local(found.rect, shell.launchScreen), request.target,
                               VitrailTokens.droplet.match))
                shell.handOver(request)
            else
                shell.launchRequest = DropletJS.watch(request, found, now,
                                                      VitrailTokens.droplet.stabilize)
            return
        }
        if (DropletJS.expired(request, now)) {
            shell.launchRequest = DropletJS.timeout(request, now)
            shell.finishLaunch()
        }
    }

    // The window took over: the drop fades from the space it held.
    function handOver(request) {
        shell.launchRequest = DropletJS.fade(request, Date.now())
        shell.finishLaunch()
    }

    function finishLaunch() {
        launchPoll.stop()
        launchFade.restart()
    }

    function endLaunch() {
        launchPoll.stop()
        launchFade.stop()
        shell.launchRequest = null
        shell.launchScreen = null
        shell.launchKnown = []
        shell.pumpClose()
    }

    // An open app: its workspace first (a window on another workspace is only
    // reachable there), then the window the dock grouped under it.
    function focusDockApp(app) {
        if (!app || String(app.address || "") === "")
            return
        toasts.markSeenForKeys([app.id, app.desktop, app.name, app.icon], DesktopEntries.applications.values)
        var focusWorkspace = Hyprl.focusWorkspace(app.workspace)
        if (focusWorkspace !== "")
            Hyprland.dispatch(focusWorkspace)
        var focusWindow = Hyprl.focusWindow(app.address)
        if (focusWindow !== "")
            Hyprland.dispatch(focusWindow)
    }

    function setPrefPart(name, values) {
        var parts = Object.assign({}, shell.prefParts)
        parts[name] = values
        shell.prefParts = parts
    }

    VitrailPalette {
        id: wallpaper

        dark: shell.dark
        data: (shell.dark ? shell.palettes.dark : shell.palettes.light) || ({})
    }

    // A settings.ini from before the split becomes one file per area; the
    // watchers below pick the new files up.
    Process {
        running: true
        command: ["python3", "-m", "vitrail.cli", "migrate"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    // The clipboard store reads its limit from its own file: keep it in step
    // with the preference at every start.
    Process {
        running: true
        command: ["python3", "-m", "vitrail.cli", "clipboard", "apply"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    // Styled copies the history no longer has are dropped at every start.
    Process {
        running: true
        command: ["python3", "-m", "vitrail.cli", "clipboard", "prune"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    // The VPN's login rule is a systemd user unit (`vitrail-vpn-autostart.service`,
    // installed with the dotfiles), not a process of the bar: the tunnel must
    // come up after a login even when Quickshell was never started, and a bar
    // restart must not repeat what the login did.

    // Downloads: the watcher turns the files a downloader is still writing
    // (.part, .crdownload…) into notifications on this same server, replaced
    // in place as they grow, with Cancel and the finished file's buttons
    // (vitrail/downloads.py). It scans once a second and exits with the bar, so a
    // bar restart never leaves an orphan behind.
    Process {
        running: true
        command: ["python3", "-m", "vitrail.downloads", "watch"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }


    // Downloads: the watcher turns the files a downloader is still writing
    // (.part, .crdownload…) into notifications on this same server, replaced
    // in place as they grow, with Cancel and the finished file's buttons
    // (vitrail/downloads.py). It scans once a second and exits with the bar, so a
    // bar restart never leaves an orphan behind.
    Process {
        running: true
        command: ["python3", "-m", "vitrail.downloads", "watch"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    // Cancel in the downloads popup: the module removes that one partial file
    // (never anything outside a download folder), then the snapshot is re-read.
    function cancelDownload(path) {
        if (downloadsCancel.running || String(path || "") === "")
            return
        downloadsCancel.command = ["python3", "-m", "vitrail.downloads", "cancel", String(path)]
        downloadsCancel.running = true
    }

    Process {
        id: downloadsCancel

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: downloadsData.refresh()
    }

    // The visualiser's cava runs only while the preference is on (or the
    // desktop visualizer widget is placed) and an app is playing audio; when
    // either stops, the Process ends and the supervisor clears its runtime file.
    Process {
        running: shell.visualiserWanted && shell.audioPlaying && !shell.wallpaperHeld
        command: ["python3", "-m", "vitrail.visualiser", "start"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    MediaCoverPalette {
        id: visualizerCoverPalette

        coverUrl: shell.mprisPlayer ? (shell.mprisPlayer.trackArtUrl || "") : ""
        active: (shell.desktopShows("visualizer") || shell.editMode) && shell.audioPlaying
        dark: VitrailTokens.dark
    }

    // The last frame the supervisor wrote (vitrail/visualiser.py).
    FileView {
        path: shell.runtimeDir + "/vitrail/cava.json"
        watchChanges: true
        printErrors: false
        onFileChanged: this.reload()
        onLoaded: {
            try {
                var document = JSON.parse(this.text())
                shell.visualiserValues = document.values || []
            } catch (error) {
                shell.visualiserValues = []
            }
        }
        onLoadFailed: shell.visualiserValues = []
    }

    // The bar reads the preference files with its own parser, so the CLI is
    // what writes them. Writes go one at a time; a newer value for the same
    // key waits its turn.
    Process {
        id: prefWriter

        property var queue: []
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: shell.writeNextPref()
    }

    function setPref(key, value) {
        prefWriter.queue.push([key, value])
        if (!prefWriter.running)
            shell.writeNextPref()
    }

    // The VPN popup asks for a measurement the way the settings window does:
    // the request first, its counter second (scripts/apply-settings.sh runs it).
    function requestVpnProbe() {
        shell.setPref("connectionRequest", "vpn-probe")
        shell.setPref("connectionSeq", String((Number(shell.prefs.connectionSeq) || 0) + 1))
    }

    function writeNextPref() {
        var next = prefWriter.queue.shift()
        if (!next)
            return
        prefWriter.command = ["python3", "-m", "vitrail.cli", "config", "set", next[0], next[1]]
        prefWriter.running = true
    }

    // What `vitrail.network link` answered: the interface, one echo and the
    // rate since the previous read.
    function readLinkStats(text) {
        try {
            shell.linkStats = JSON.parse(text)
        } catch (error) {
            shell.linkStats = ({})
        }
    }

    function readBluetoothDevices(text) {
        try {
            var document = JSON.parse(text)
            shell.bluetoothDevices = document && typeof document === "object" ? document : ({})
        } catch (error) {
            shell.bluetoothDevices = ({})
        }
    }

    // While the connection popup is up: one echo (a second at most) and two
    // counter files. The chips keep the last reading between openings.
    Process {
        id: linkRead

        command: ["python3", "-m", "vitrail.network", "link"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.readLinkStats(this.text)
        }
    }

    Timer {
        interval: 10000
        running: shell.linkStatsShown && shell.popupOpen
                 && (shell.popupKind === "network" || shell.popupKind === "vpn")
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!linkRead.running) linkRead.running = true
    }

    // The Bluetooth chip and its popup: one read of the adapter and its
    // devices every twenty seconds (without an adapter the command only checks
    // /sys and returns).
    Process {
        id: bluetoothRead

        command: ["python3", "-m", "vitrail.network", "bluetooth"]
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.readBluetoothDevices(this.text)
        }
    }

    Timer {
        interval: 20000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!bluetoothRead.running) bluetoothRead.running = true
    }

    Process {
        id: vpnRead

        command: ["vitrail-vpn", "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(this.text)
                    shell.vpnConnections = Array.isArray(parsed) ? parsed : []
                } catch (error) {
                    shell.vpnConnections = []
                }
            }
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!vpnRead.running) vpnRead.running = true
    }

    // The clipboard's programs: the history, a thumbnail, a pick, the paste.
    AsyncRun {
        id: clipList

        onFinished: function (tag, output) {
            shell.clipboardEntries = Commands.parseClips(output, Number(shell.prefs.clipboardMax) || 100)
        }
    }

    // The clipboard bar element reads that same list. Re-read it while the
    // element is in a bar, so its button follows copies made anywhere without
    // the history ever opening; the popup asks again when it opens.
    Timer {
        interval: 8000
        repeat: true
        running: shell.barShows("clipboardbar") || shell.dashboardShows("clipboardbar")
        triggeredOnStart: true
        onTriggered: if (!clipList.busy) clipList.run(Commands.clipList(), "")
    }

    AsyncRun {
        id: cursorRun

        onFinished: function (tag, output) {
            var parts = String(output).trim().split(",")
            if (parts.length !== 2)
                return
            shell.clipboardX = Number(parts[0])
            shell.clipboardY = Number(parts[1])
        }
    }

    // The gaps, border and dwindle options the launch drop predicts with. Read
    // at startup and again a beat after the layout or border preference changes
    // (apply-settings rewrites them asynchronously).
    readonly property string layoutKey: String(shell.prefs.windowLayout)
                                        + "|" + String(shell.prefs.borderWidth)
    property var layoutOptions: null
    onLayoutKeyChanged: layoutDelay.restart()

    Timer {
        id: layoutDelay

        interval: VitrailTokens.droplet.refresh
        running: true
        onTriggered: layoutRun.run(["hyprctl", "-j", "--batch",
            "getoption general:gaps_in; getoption general:gaps_out; "
            + "getoption general:border_size; getoption general:layout; "
            + "getoption dwindle:force_split; getoption dwindle:split_width_multiplier"], "")
    }

    AsyncRun {
        id: layoutRun

        onFinished: function (tag, output) {
            var options = DropletJS.parseOptions(output)
            if (options)
                shell.layoutOptions = options
        }
    }

    AsyncRun {
        id: launchCursorRun

        onFinished: function (tag, output) { shell.predictLaunch(tag, output) }
    }

    AsyncRun {
        id: thumbRun

        onFinished: function (tag, output) {
            var parts = String(tag).split("\t")
            if (parts.length !== 2)
                return
            delete shell.clipboardPending[parts[0]]
            var next = {}
            for (var key in shell.clipboardThumbs)
                next[key] = shell.clipboardThumbs[key]
            next[parts[0]] = "file://" + parts[1]
            shell.clipboardThumbs = next
        }
    }

    AsyncRun {
        id: previewRun

        onFinished: function (tag, output) {
            var document = null
            try {
                document = JSON.parse(String(output))
            } catch (error) {
                document = null
            }
            if (!document)
                return
            var next = {}
            for (var key in shell.clipboardPreviews)
                next[key] = shell.clipboardPreviews[key]
            next[tag] = document
            shell.clipboardPreviews = next
        }
    }

    AsyncRun {
        id: clipPick

        onFinished: function (tag, output) {
            var mode = String(tag).split("\t")[1] || "default"
            if (mode === "copy")
                return
            if (Notifications.enabled(shell.prefs.clipboardPaste))
                pasteRun.run(Commands.clipPaste(), "")
        }
    }

    AsyncRun {
        id: copyRun
    }

    // The quick toggles: each reader stores what the tool printed, each writer
    // asks for a fresh read once it is done.
    AsyncRun {
        id: wifiRead

        onFinished: function (tag, output) { shell.wifiOn = Toggles.wifiOn(output) }
    }

    AsyncRun {
        id: wifiWrite

        onFinished: function (tag, output) { shell.refreshToggles() }
    }

    AsyncRun {
        id: btRead

        onFinished: function (tag, output) {
            shell.bluetoothOn = Toggles.bluetoothOn(output)
            shell.bluetoothPresent = Toggles.bluetoothPresent(output)
        }
    }

    AsyncRun {
        id: btWrite

        onFinished: function (tag, output) { shell.refreshToggles() }
    }

    AsyncRun {
        id: powerRead

        onFinished: function (tag, output) { shell.powerProfile = Connection.powerProfile(output) }
    }

    AsyncRun {
        id: powerWrite

        onFinished: function (tag, output) { shell.refreshPowerProfile() }
    }

    // The keyboards Hyprland has added, and the layout switch through its Lua
    // config. The switch reads the keyboards again once it is applied.
    Process {
        id: keyboardRead

        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: shell.readKeyboards(this.text)
        }
    }

    Timer {
        interval: 5000
        running: shell.keyboardShown
        repeat: true
        triggeredOnStart: true
        onTriggered: shell.refreshKeyboards()
    }

    AsyncRun {
        id: keyboardWrite

        onFinished: function (tag, output) {
            shell.closePopup()
            shell.refreshKeyboards()
        }
    }

    // One `wtype` at a time, in the order the keys were pressed.
    Process {
        id: oskType

        onExited: shell.runNextKey()
    }

    AsyncRun {
        id: oskEscape
    }

    AsyncRun {
        id: airplaneRead

        onFinished: function (tag, output) { shell.airplaneOn = Toggles.airplaneOn(output) }
    }

    AsyncRun {
        id: airplaneWrite

        onFinished: function (tag, output) { shell.refreshToggles() }
    }

    AsyncRun {
        id: micRead

        onFinished: function (tag, output) { shell.micMuted = Toggles.micMuted(output) }
    }

    AsyncRun {
        id: micWrite

        onFinished: function (tag, output) { shell.refreshToggles() }
    }

    // Opening the panel reads the state at once, and while it is open the
    // state is kept fresh in case something else changes it.
    onNotificationsOpenChanged: if (shell.notificationsOpen)
        shell.refreshToggles()

    // While the panel is open the state is kept fresh, in case something else
    // changes it.
    Timer {
        interval: 3000
        repeat: true
        running: shell.notificationsOpen
        onTriggered: shell.refreshToggles()
    }

    AsyncRun {
        id: launcherScan

        onFinished: function (tag, output) { shell.launcherScanned = LauncherDesktop.parseScan(output) }
    }

    // The application folders, watched so a shortcut installed while the shell
    // runs shows up at once. The listing's fingerprint is compared every two
    // seconds (no extra tool needed); a change triggers the same scan the
    // launcher uses when it opens.
    Process {
        id: desktopWatch

        running: true
        command: ["sh", "-c",
            "last=''; while :; do " +
            "sig=$(find \"$HOME/.local/share/applications\" /usr/local/share/applications /usr/share/applications " +
            "-maxdepth 1 -name '*.desktop' -printf '%p %T@ %s\\n' 2>/dev/null | md5sum); " +
            "if [ \"$sig\" != \"$last\" ]; then [ -n \"$last\" ] && echo changed; last=$sig; fi; sleep 2; done"]
        stdout: SplitParser {
            onRead: function (line) { if (line === "changed") appScanDebounce.restart() }
        }
    }

    Timer {
        id: appScanDebounce

        interval: 400
        onTriggered: launcherScan.run(Commands.scanDesktop(), "")
    }

    // The screen picker: `hyprpicker -f hex` prints the colour and exits.
    Timer {
        id: pickDelay

        interval: VitrailTokens.duration("base")
        onTriggered: colorPick.run(Commands.colorPicker(), "")
    }

    Timer {
        id: emojiDelay

        property string emoji: ""

        interval: VitrailTokens.duration("base")
        onTriggered: {
            if (emoji !== "")
                typeRun.run(Commands.typeText(emoji), "")
            emoji = ""
        }
    }

    AsyncRun {
        id: typeRun
    }

    AsyncRun {
        id: colorPick

        onFinished: function (tag, output) { shell.useColor(String(output).trim()) }
    }

    AsyncRun {
        id: clipRemove

        onFinished: clipList.run(Commands.clipList(), "")
    }

    AsyncRun {
        id: clipClear

        onFinished: clipList.run(Commands.clipList(), "")
    }

    AsyncRun {
        id: pasteRun
    }

    // The emoji set, built from Unicode by scripts/build-emoji.py. Its path is
    // empty until the emoji tab opens (see ensureEmojis), so the 520 KB file is
    // never parsed to draw the bar.
    FileView {
        path: shell.emojiPath
        printErrors: false
        onLoaded: {
            try {
                shell.clipboardEmojis = JSON.parse(this.text())
            } catch (error) {
                shell.clipboardEmojis = []
            }
            shell.startupMark("emojis loaded")
        }
        onLoadFailed: shell.clipboardEmojis = []
    }

    FileView {
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/vitrail/record.json"
        watchChanges: true
        printErrors: false
        onLoaded: shell.readRecordStatus(this.text())
        onFileChanged: this.reload()
        onLoadFailed: shell.readRecordStatus("{}")
    }

    // Which monitor the settings window is editing: written by the Monitors
    // page, read by every monitor's MonitorEditLayer.
    FileView {
        path: shell.cacheDir + "/system/monitor-edit.ini"
        watchChanges: true
        printErrors: false
        onLoaded: shell.readMonitorEdit(this.text())
        onFileChanged: this.reload()
        onLoadFailed: shell.monitorEdit = ({})
    }

    FileView {
        path: Quickshell.shellDir + "/../vitrail/prefs.map"
        printErrors: false
        onLoaded: {
            shell.prefFiles = Prefs.files(this.text())
            shell.prefsMapText = this.text()
        }
    }

    Instantiator {
        model: shell.prefFiles

        delegate: FileView {
            required property string modelData

            path: shell.configDir + "/" + modelData + ".ini"
            watchChanges: true
            printErrors: false
            onFileChanged: this.reload()
            onLoaded: shell.setPrefPart(modelData, Prefs.parse(this.text()))
            onLoadFailed: shell.setPrefPart(modelData, ({}))
        }
    }

    // The palette as a file, watched: a new wallpaper rewrites it and the bar
    // recolours. A new picture changes with a short animation, so the file is
    // held until the animation ends instead of recolouring halfway through.
    // Only a cache without it (an upgrade, a fresh profile) falls back to the
    // Python reader, which writes it for the next start.
    property double paletteHoldUntil: 0
    property string palettePending: ""
    property bool paletteSeen: false

    // The effect is derived and a palette written before the stamp: keep the
    // palette until the picture that follows has arrived and animated.
    function armEffectHold() {
        if (!shell.paletteSeen)
            return
        shell.paletteHoldUntil = Date.now() + 8000
    }

    function armPaletteHold() {
        if (!shell.paletteSeen)
            return
        var spec = WallpaperTransition.spec(
            shell.activeWallpaperPath(),
            shell.prefs.wallpaperTransition || "random",
            Number(shell.prefs.wallpaperTransitionTime) || VitrailTokens.ranges.transition.value)
        shell.paletteHoldUntil = spec.kind === "none" ? 0 : Date.now() + spec.duration + 300
    }

    function offerPalettes(text) {
        shell.palettePending = text
        var wait = shell.paletteHoldUntil - Date.now()
        if (wait > 0) {
            paletteDelay.interval = wait
            paletteDelay.restart()
        } else {
            shell.readPalettes(text)
        }
    }

    Timer {
        id: paletteDelay

        onTriggered: {
            var wait = shell.paletteHoldUntil - Date.now()
            if (wait > 0) {
                paletteDelay.interval = wait
                paletteDelay.restart()
                return
            }
            shell.readPalettes(shell.palettePending)
        }
    }

    FileView {
        path: shell.paletteStore
        watchChanges: true
        printErrors: false
        onFileChanged: this.reload()
        onLoaded: shell.offerPalettes(this.text())
        onLoadFailed: if (!paletteJson.running) paletteJson.running = true
    }

    // The wallpaper pass stamps itself at the end, once the effect copies the
    // layers point at exist: a failed picture load is retried with a new URL.
    FileView {
        path: shell.cacheDir + "/wallpaper.applied"
        watchChanges: true
        printErrors: false
        onFileChanged: this.reload()
        onLoaded: {
            var fields = this.text().trim().split("|")
            shell.appliedEffect = fields.length > 4 ? fields[4] : ""
            shell.wallpaperRevision = String(Date.now())
        }
    }

    // The stable effect copy the bar points at. Watching it also covers a
    // cleared cache: until the pass rebuilds it the previous picture stays.
    FileView {
        path: shell.cacheDir + "/" + Effects.shown()
        watchChanges: true
        printErrors: false
        onLoaded: shell.effectPresent = true
        onLoadFailed: shell.effectPresent = false
    }

    Timer {
        interval: 800
        running: true
        onTriggered: shell.wallpaperReady = true
    }

    function readPalettes(text) {
        if (!text || !text.trim())
            return
        try {
            var parsed = JSON.parse(text)
            if (parsed && typeof parsed === "object")
                shell.palettes = parsed
            else
                return
        } catch (error) {
            return
        }
        shell.paletteSeen = true
        shell.editBusy = false
        editBusyGuard.stop()
        shell.startupMark("palette ready")
    }

    FileView {
        path: Quickshell.shellDir + "/../kit/i18n/" + (shell.prefs.language || "en") + ".json"
        watchChanges: true
        printErrors: false
        onFileChanged: this.reload()
        onLoaded: {
            var text = this.text()
            if (!text || !text.trim())
                return
            try {
                var parsed = JSON.parse(text)
                if (parsed && typeof parsed === "object")
                    shell.strings = parsed
            } catch (error) {
                // Keep previous strings on mid-write truncated read.
            }
        }
    }

    NotificationServer {
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: function (notification) {
            notification.tracked = true
            toasts.push(notification)
        }
    }

    // Volume, microphone and brightness: state and the `osd` IPC, once; each
    // monitor draws its own OsdLayer.
    OsdController {
        id: osdController

        step: shell.prefNumber("osdStep", VitrailTokens.ranges.osdStep.value)
        brightnessStep: shell.prefNumber("osdBrightnessStep", VitrailTokens.ranges.osdBrightnessStep.value)
        appStep: shell.prefNumber("soundStep", VitrailTokens.ranges.soundStep.value)
        showOutputApps: shell.prefBool("soundOutputApps", true)
        showInputApps: shell.prefBool("soundInputApps", true)
        focusApps: shell.prefBool("soundFocusApps", true)
    }

    NotificationQueue {
        id: toasts

        maximum: Number(shell.prefs.notificationMax) || VitrailTokens.ranges.notifications.value
        // The panel lists what arrives while it is open; Do Not Disturb does
        // the same unless the notification is urgent and the bypass is on; a
        // muted app is never toasted.
        panelOpen: shell.notificationsOpen
        dnd: shell.dnd
        urgentBypass: shell.prefs.notificationUrgentBypass === undefined
                      || Notifications.enabled(shell.prefs.notificationUrgentBypass)
        muted: shell.prefs.notificationMuted || ""
        urgent: shell.prefs.notificationUrgentApps || ""
    }

    // The centre's memory: the rows of earlier sessions, the per-app counts and
    // the snoozes. Read once at start; written, debounced, when they change.
    FileView {
        id: notifyFile

        path: shell.notifyStore
        printErrors: false
        onLoaded: {
            shell.loadNotifications(this.text())
            shell.storedNotifications = shell.queueDocument()
        }
    }

    Timer {
        id: notifyWrite

        interval: 400
        onTriggered: shell.storeNotifications()
    }

    Connections {
        target: toasts

        function onRevisionChanged() { notifyWrite.restart() }
        function onSnoozed(row, until) {
            shell.setPref("notificationSnoozes",
                          Notifications.addSnooze(shell.prefs.notificationSnoozes, row, until))
        }
    }

    Process {
        id: notifyWriter

        property string pending: ""

        stdinEnabled: true
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        command: ["python3", "-m", "vitrail.notify", "store"]
        onStarted: if (notifyWriter.pending !== "") {
            notifyWriter.write(notifyWriter.pending + "\n")
            notifyWriter.pending = ""
        }
        onExited: if (notifyWriter.pending !== "") notifyWriter.running = true
    }

    // A snoozed notification comes back as a new one, one at a time.
    Process {
        id: snoozeSend

        property var pending: []

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: shell.sendNextSnooze()
    }

    // Attachments open with the desktop's file manager (vitrail.files).
    Process {
        id: openPath

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    function collectImagePaths(docText, surface) {
        var doc = Layouts.sanitize(docText, surface)
        var paths = []
        function scanList(list) {
            if (!Array.isArray(list))
                return
            for (var i = 0; i < list.length; i++) {
                var w = list[i]
                if (w && Layouts.isImageId(w.id) && typeof w.photoPath === "string") {
                    var p = w.photoPath.trim()
                    if (p !== "" && paths.indexOf(p) < 0)
                        paths.push(p)
                }
            }
        }
        if (Array.isArray(doc.shared))
            scanList(doc.shared)
        var mons = doc.monitors || {}
        for (var m in mons) {
            if (mons[m] && Array.isArray(mons[m].widgets))
                scanList(mons[m].widgets)
        }
        return paths
    }

    function refreshImageFolderCache() {
        var deskText = shell.editMode ? shell.desktopEditLayout : (shell.prefs.desktopLayout || "")
        var lockText = shell.editMode ? shell.lockscreenEditLayout : (shell.prefs.lockscreenLayout || "")
        var seen = {}
        var needed = []
        var all = shell.collectImagePaths(deskText, "desktop")
                  .concat(shell.collectImagePaths(lockText, "lockscreen"))
        for (var i = 0; i < all.length; i++) {
            var p = all[i]
            if (!seen[p]) {
                seen[p] = true
                needed.push(p)
            }
        }
        shell.imageScanQueue = needed.filter(function (p) {
            return shell.imageFolderCache[p] === undefined && p !== imageScanProc.activePath
        })
        if (!imageScanProc.running && shell.imageScanQueue.length > 0)
            shell.scanNextImageFolder()
    }

    function scanImageFolder(path) {
        var p = String(path || "").trim()
        if (p === "" || p === imageScanProc.activePath || shell.imageScanQueue.indexOf(p) >= 0)
            return
        shell.imageScanQueue = shell.imageScanQueue.concat([p])
        if (!imageScanProc.running)
            shell.scanNextImageFolder()
    }

    function scanNextImageFolder() {
        if (imageScanProc.running || shell.imageScanQueue.length === 0)
            return
        var next = shell.imageScanQueue.shift()
        if (!next || shell.imageFolderCache[next] !== undefined) {
            shell.scanNextImageFolder()
            return
        }
        imageScanProc.activePath = next
        imageScanProc.command = ["python3", "-m", "vitrail.files", "images", next]
        imageScanProc.running = true
    }

    Process {
        id: imageScanProc

        property string activePath: ""

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: {
                var p = imageScanProc.activePath
                var list = []
                try {
                    var parsed = JSON.parse(this.text)
                    if (Array.isArray(parsed))
                        list = parsed
                } catch (e) {}
                if (p !== "") {
                    var nextCache = Object.assign({}, shell.imageFolderCache)
                    nextCache[p] = list
                    shell.imageFolderCache = nextCache
                }
            }
        }
        onExited: {
            imageScanProc.activePath = ""
            shell.scanNextImageFolder()
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: shell.wakeSnoozes()
    }

    Process {
        id: countdownAlarmSound

        command: ["sh", "-c", "for f in /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga /usr/share/sounds/freedesktop/stereo/bell.oga /usr/share/sounds/freedesktop/stereo/complete.oga; do [ -f \"$f\" ] && exec pw-play \"$f\"; done", "vitrail-alarm"]
    }

    Timer {
        interval: 30000
        repeat: true
        triggeredOnStart: true
        running: shell.countdownEvents !== ""
        onTriggered: shell.checkCountdownAlerts()
    }

    function refreshWorldClockOffsets() {
        var list = WorldClockJS.parseCities(shell.worldClockCities)
        var zones = []
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].tz)
                zones.push(list[i].tz)
        }
        if (zones.length === 0) {
            shell.worldClockOffsets = ({})
            return
        }
        worldClockOffsetsProc.zones = zones
        if (worldClockOffsetsProc.running)
            worldClockOffsetsProc.running = false
        worldClockOffsetsProc.running = true
    }

    Process {
        id: worldClockOffsetsProc

        property var zones: []

        command: ["python3", "-m", "vitrail.timezones", "offsets"].concat(worldClockOffsetsProc.zones)
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(this.text)
                    if (parsed && typeof parsed === "object" && !Array.isArray(parsed))
                        shell.worldClockOffsets = parsed
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 3600000
        repeat: true
        triggeredOnStart: true
        running: true
        onTriggered: shell.refreshWorldClockOffsets()
    }

    // A one-hour silence from the bell ends by itself.
    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: shell.expireNotificationMute()
    }

    // A timed inhibitor ends by itself; 0 is until turned off.
    Timer {
        interval: 30000
        running: shell.caffeineOn && shell.caffeineUntil > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: shell.expireCaffeine()
    }

    // --- system requests ------------------------------------------------------
    // Vitrail answers the system itself: it is the polkit agent (admin
    // passwords), and scripts/hyprland-dialog.sh hands it Hyprland's dialogs
    // (an app not responding, a permission request). Polkit goes first.
    PolkitAgent {
        id: polkit
    }

    // Hyprland dialogs waiting for an answer: [{ id, title, text, buttons }].
    property var hyprDialogs: []
    readonly property var hyprDialog: shell.hyprDialogs.length > 0 ? shell.hyprDialogs[0] : null
    readonly property string dialogDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/vitrail-dialog"
    // A recording is running: its state file is written by vitrail-capture.
    property bool recording: false
    property string recordPath: ""
    property real recordStarted: 0
    property bool recordAudio: false
    // The monitor the settings window is editing, from the small file the
    // Monitors page writes (<cache>/system/monitor-edit.ini).
    property var monitorEdit: ({})

    IpcHandler {
        target: "dialog"

        function ask(id: string, title: string, text: string, buttons: string): void {
            shell.hyprDialogs = shell.hyprDialogs.concat([{
                id: id, title: title, text: text,
                buttons: buttons.split(";").filter(function (button) { return button !== "" })
            }])
        }

        // Answers the question on screen, as its button would.
        function answer(label: string): void {
            if (shell.hyprDialog)
                shell.answerHyprDialog(shell.hyprDialog.id, label)
        }

        // Hyprland gave up on the question (the app recovered).
        function dismiss(id: string): void {
            shell.hyprDialogs = shell.hyprDialogs.filter(function (dialog) { return dialog.id !== id })
        }
    }

    // The shim waits for this file and prints it back to Hyprland.
    function answerHyprDialog(id, label) {
        dialogAnswer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$2\")\" && printf '%s' \"$1\" > \"$2.part\" && mv \"$2.part\" \"$2\"",
                                "answer", label, shell.dialogDir + "/" + id]
        dialogAnswer.startDetached()
    }

    Process {
        id: dialogAnswer
    }

    // Session commands run detached, once the menu is gone.
    Process {
        id: sessionRun
    }

    // What a session action would interrupt (vitrail/session.py): the alert
    // stays until the user accepts, and no countdown starts before that.
    Process {
        id: sessionCheck

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        command: ["python3", "-m", "vitrail.session", "check"]
        stdout: StdioCollector {
            onStreamFinished: shell.sessionChecked(this.text)
        }
    }

    // The countdown: the question reads the time and the action runs at zero.
    Timer {
        interval: 200
        running: shell.sessionPending !== null && shell.sessionPending.phase === "countdown"
        repeat: true
        onTriggered: {
            shell.sessionNow = Date.now()
            if (shell.sessionPending && Session.finished(shell.sessionPending.deadline, shell.sessionNow))
                shell.executeSession(shell.sessionPending.key)
        }
    }

    // A check that never answers (python missing, a broken install) must not
    // leave the full-screen layer waiting with nothing on it.
    Timer {
        interval: 2000
        running: shell.sessionPending !== null && shell.sessionPending.phase === "check"
        onTriggered: shell.sessionChecked("")
    }

    // Hibernation is offered only where the system can do it.
    Process {
        command: ["systemctl", "--dry-run", "hibernate"]
        running: true
        onExited: function (exitCode) { shell.canHibernate = exitCode === 0 }
    }

    IpcHandler {
        target: "session"

        function toggle(): void {
            shell.toggleSession(null)
        }
    }

    // The keybind cheatsheet (bin/vitrail-binds, Ctrl+/ or Ctrl+KP_Divide).
    IpcHandler {
        target: "binds"

        function toggle(): void {
            shell.togglePopup("binds", null, null)
        }

        function close(): void {
            shell.closePopup()
        }
    }

    // Hyprland may kill the shim outright: a question whose shim is gone
    // (its id starts with the shim's pid) leaves the screen.
    Timer {
        interval: 1000
        running: shell.hyprDialogs.length > 0
        repeat: true
        onTriggered: {
            dialogWatch.command = ["sh", "-c", "for id; do kill -0 \"${id%%-*}\" 2>/dev/null || echo \"$id\"; done", "watch"]
                .concat(shell.hyprDialogs.map(function (dialog) { return dialog.id }))
            dialogWatch.running = true
        }
    }

    Process {
        id: dialogWatch

        stdout: StdioCollector {
            onStreamFinished: {
                var gone = this.text.split("\n")
                shell.hyprDialogs = shell.hyprDialogs.filter(function (dialog) { return gone.indexOf(dialog.id) < 0 })
            }
        }
    }

    IpcHandler {
        target: "overview"

        function toggle(): void {
            shell.toggleOverview(null)
        }

        function open(): void {
            if (!shell.overviewOpen)
                shell.toggleOverview(null)
        }

        function close(): void {
            shell.closeOverview()
        }
    }

    // The application launcher, shared by the bar button and Super alone:
    //   vitrail-bar ipc call launcher toggle     full screen, focused monitor
    //   vitrail-bar ipc call launcher open <web|calc|run|files|windows|actions|clipboard>
    //   vitrail-bar ipc call launcher popout     the compact card under the bar
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            shell.toggleLauncher(null, "")
        }

        function open(mode: string): void {
            shell.toggleLauncher(null, mode)
        }

        function popout(): void {
            shell.launcherOpen = false
            shell.launcherMode = ""
            shell.togglePopup("launcher", null, null)
        }
    }

    // What the launcher remembers; one for every monitor's launcher.
    LauncherStore {
        id: launcherStore

        clearRequest: shell.prefs.launcherClear || ""
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            if (shell.clipboardOpen)
                shell.clipboardOpen = false
            else
                shell.openClipboard("history")
        }

        function emoji(): void {
            shell.openClipboard("emoji")
        }

        function colors(): void {
            shell.openClipboard("color")
        }

        function pick(): void {
            shell.pickColor()
        }

        function close(): void {
            shell.clipboardOpen = false
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            if (shell.notificationsOpen)
                shell.notificationsOpen = false
            else
                shell.openNotifications(shell.focusedScreen)
        }

        function close(): void {
            shell.notificationsOpen = false
        }

        // The panel's "Clear all", for a script.
        function clear(): void {
            toasts.clear()
        }

        function muted(): void {
            shell.toggleNotificationList("muted")
            shell.openNotifications(shell.focusedScreen)
        }

        function stats(): void {
            shell.toggleNotificationList("stats")
            shell.openNotifications(shell.focusedScreen)
        }
    }

    IpcHandler {
        target: "network"

        function toggle(): void {
            shell.togglePopup("network", null, null)
        }

        function close(): void {
            shell.closePopup()
        }
    }

    IpcHandler {
        target: "vpn"

        function toggle(): void {
            shell.togglePopup("vpn", null, null)
        }

        function close(): void {
            shell.closePopup()
        }
    }

    IpcHandler {
        target: "keyboard"

        function open(): void {
            shell.openKeyboardOsk()
        }

        function close(): void {
            shell.closeKeyboardOsk()
        }

        function toggle(): void {
            shell.toggleKeyboardOsk()
        }
    }

    // Capture: freeze first, then the overlay edits, then the action runs.
    Process {
        id: captureFreeze

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureFrozen(this.text)
        }
    }

    Process {
        id: captureGrab

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureGrabbed(this.text)
        }
    }

    Process {
        id: capturePin

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.capturePinned(this.text)
        }
    }

    Process {
        id: captureDetect

        // The selection the running search is for (its answer is checked
        // against the overlay's own token).
        property int token: 0

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureDetected(this.text)
        }
        onExited: shell.startDetect()
    }

    Process {
        id: captureInspect

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureInspected(this.text)
        }
    }

    Process {
        id: captureLink

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    PinLayer {
        id: pinLayer

        t: shell.t
    }

    Process {
        id: captureEdit

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureEdited(this.text)
        }
    }

    EditorLayer {
        id: editorLayer

        t: shell.t
        tool: shell.prefs.editorTool || "pencil"
        options: shell.editorRemember ? (shell.prefs.editorOptions || "") : ""
        onSaved: function (path) { shell.captureNotice("capture.save.saved", shell.captureEscape(path)) }
        onCopied: function (size) { shell.captureNotice("capture.shot.copied", size) }
        onSaveFailed: shell.captureNotice("capture.editor.saveFailed")
        onCopyFailed: shell.captureNotice("capture.copyFailed")
        onRemember: function (options) {
            if (shell.editorRemember && String(options) !== String(shell.prefs.editorOptions || ""))
                shell.setPref("editorOptions", String(options))
        }
    }

    Process {
        id: captureOcr

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureRead(this.text)
        }
    }

    Process {
        id: captureAsk

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureAsked(this.text)
        }
    }

    Process {
        id: captureRecord

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureRecorded(this.text)
        }
    }

    Process {
        id: captureStop

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: shell.captureStopped(this.text)
        }
    }

    Process {
        id: captureClients

        stdout: StdioCollector {
            onStreamFinished: shell.readCaptureWindows(this.text)
        }
    }

    Process {
        id: captureNotifier

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    Process {
        id: captureRefresh

        // The countdown's freeze: it only refreshes the images on disk, so no
        // stdout and no overlay; runCapture() continues when it exits.
        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: shell.runCapture()
    }

    Timer {
        id: captureSettle

        // A capture opened from the panel waits for the popup to be gone, or
        // the panel ends up inside the frozen image.
        interval: VitrailTokens.duration("fast")
        onTriggered: captureFreeze.exec(["python3", "-m", "vitrail.capture", "freeze"])
    }

    Timer {
        id: captureDelay
        onTriggered: shell.runCapture()
    }

    Loader {
        id: overlayLoader

        active: false
        source: "capture/CaptureOverlay.qml"
        onLoaded: {
            item.capture = shell.capture
            item.mode = shell.captureMode
            item.t = shell.t
            item.animation = shell.prefBool("captureAnimation", true)
            item.ai = shell.prefBool("captureAi", true)
            item.languages = shell.prefs.ocrLanguages || ""
            item.detect = shell.prefBool("captureDetect", true)
            item.recordAudio = shell.captureSessionAudio
            item.recordAudioChanged.connect(function () {
                if (overlayLoader.item)
                    shell.captureSessionAudio = overlayLoader.item.recordAudio
            })
            item.detectRequested.connect(shell.runDetect)
            item.inspect.connect(shell.runInspect)
            item.copyRequested.connect(shell.captureCopied)
            item.openRequested.connect(shell.captureOpen)
            item.colorChosen.connect(shell.captureColor)
            item.colorsChosen.connect(shell.captureColors)
            item.confirmed.connect(shell.confirmCapture)
            item.cancelled.connect(function () { overlayLoader.active = false })
            item.windowModeRequested.connect(shell.loadCaptureWindows)
        }
    }

    IpcHandler {
        target: "capture"

        function open(mode: string): void {
            shell.openCapture(mode)
        }

        function cancel(): void {
            overlayLoader.active = false
        }

        function record(): void {
            shell.toggleRecording()
        }
    }

    IpcHandler {
        target: "modes"

        function toggle(id: string): void {
            var target = String(id || "").trim()
            if (target === "")
                return
            var current = String(shell.prefs.activeModeManual || "")
            shell.setPref("activeModeManual", current === target ? "" : target)
        }

        function clear(): void {
            shell.setPref("activeModeManual", "")
        }

        function status(): string {
            return JSON.stringify({
                id: shell.activeModeId,
                reason: shell.activeModeReason,
                manual: String(shell.prefs.activeModeManual || "")
            })
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            shell.lockScreen(false)
        }

        function aod(): void {
            shell.lockScreen(true)
        }

        function status(): string {
            return shell.locked ? (shell.lockAodActive ? "aod" : "locked") : "unlocked"
        }
    }

    IpcHandler {
        target: "screensaver"

        function start(style: string): void {
            shell.startScreensaverAll(style || "", true)
        }

        function startMonitor(output: string, style: string): void {
            shell.startScreensaverMonitor(output, style || "", true)
        }

        function stop(): void {
            shell.wakeScreensaver("")
        }

        function status(): string {
            return JSON.stringify(shell.screensaverState)
        }
    }

    IdleMonitor {
        id: screensaverGlobalIdle

        enabled: shell.prefBool("screensaverEnabled", false)
                 && (shell.prefs.screensaverScope || "static") === "all"
                 && !shell.locked && !shell.caffeineOn && !shell.fullscreenAnywhere
                 && !shell.screensaverAnyActive
        timeout: Math.max(30, shell.prefNumber("screensaverTimeout", 300))
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle)
                shell.startScreensaverAll("", false)
        }
    }

    IdleMonitor {
        id: screensaverInputIdle

        enabled: shell.prefBool("screensaverEnabled", false)
                 && (shell.prefs.screensaverScope || "static") === "static"
                 && !shell.locked && !shell.caffeineOn
        timeout: 5
        onIsIdleChanged: {
            if (!isIdle) {
                var focusedName = shell.focusedScreen ? shell.focusedScreen.name : ""
                if (focusedName !== "")
                    shell.touchMonitor(focusedName)
            }
        }
    }

    IdleMonitor {
        id: autoLockIdle

        enabled: shell.prefBool("lockscreenAutoLock", false)
                 && !shell.locked && !shell.caffeineOn && !shell.fullscreenAnywhere
        timeout: Math.max(60, shell.prefNumber("lockscreenTimeout", 600))
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle)
                shell.lockScreen(false)
        }
    }

    IdleMonitor {
        id: displayOffIdle

        enabled: shell.prefBool("displayOffEnabled", false)
                 && !shell.caffeineOn
                 && (shell.locked || !shell.fullscreenAnywhere)
        timeout: Math.max(60, shell.prefNumber("displayOffTimeout", 900))
        respectInhibitors: !shell.locked
        onIsIdleChanged: shell.setDisplayPower(!isIdle)
    }

    IdleMonitor {
        id: idlePowerIdle

        readonly property string action: String(shell.prefs.idlePowerAction || "none")
        readonly property bool canRun: action !== "" && action !== "none" && (action !== "hibernate" || shell.canHibernate)

        enabled: idlePowerIdle.canRun && !shell.caffeineOn && (shell.locked || !shell.fullscreenAnywhere)
        timeout: Math.max(60, shell.prefNumber("idlePowerTimeout", 1800))
        respectInhibitors: !shell.locked
        onIsIdleChanged: {
            if (!isIdle)
                return
            var cmd = LockJS.idlePowerCommand(idlePowerIdle.action)
            if (cmd.length > 0) {
                sessionRun.command = cmd
                sessionRun.startDetached()
            }
        }
    }

    Process {
        id: screensaverSnapshotProc

        property var queue: []
        property var currentJob: null
        property string outputText: ""

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: screensaverSnapshotProc.outputText = this.text
        }
        onExited: function (exitCode) {
            var job = screensaverSnapshotProc.currentJob
            screensaverSnapshotProc.currentJob = null
            if (job) {
                var snapPath = ""
                if (exitCode === 0) {
                    try {
                        var parsed = JSON.parse(screensaverSnapshotProc.outputText)
                        if (parsed && typeof parsed.path === "string")
                            snapPath = parsed.path
                    } catch (e) {}
                }
                shell.activateScreensaverEntry(job.output, job.style, job.seed, snapPath)
            }
            Qt.callLater(shell.runNextScreensaverSnapshot)
        }
    }

    Process {
        id: screensaverResetProc

        property var queue: []

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        onExited: Qt.callLater(shell.runNextScreensaverReset)
    }

    Process {
        id: screensaverSampleProc

        property string targetOutput: ""
        property string outputText: ""

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
        stdout: StdioCollector {
            onStreamFinished: screensaverSampleProc.outputText = this.text
        }
        onExited: function (exitCode) {
            var out = screensaverSampleProc.targetOutput
            screensaverSampleProc.targetOutput = ""
            if (!out || exitCode !== 0)
                return
            var doc = null
            try {
                doc = JSON.parse(screensaverSampleProc.outputText)
            } catch (e) {
                return
            }
            var nowMs = Date.now()
            if (doc && doc.changed === true) {
                var act = Object.assign({}, shell.monitorActivity)
                act[out] = nowMs
                shell.monitorActivity = act
                return
            }
            var screens = Quickshell.screens
            var targetScr = null
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === out) {
                    targetScr = screens[i]
                    break
                }
            }
            if (!targetScr)
                return
            var focusedName = shell.focusedScreen ? shell.focusedScreen.name : ""
            var isActive = Boolean(shell.screensaverState[out] && shell.screensaverState[out].active)
            var lastMs = shell.monitorActivity[out] !== undefined ? shell.monitorActivity[out] : nowMs
            var timeoutMs = Math.max(30, shell.prefNumber("screensaverTimeout", 300)) * 1000
            if (ScreensaverJS.shouldActivateStaticMonitor({
                    enabled: shell.prefBool("screensaverEnabled", false),
                    locked: shell.locked,
                    inhibited: false,
                    caffeine: shell.caffeineOn,
                    fullscreen: shell.screenFullscreen(targetScr),
                    focused: focusedName === out,
                    userInputIdle: screensaverInputIdle.isIdle,
                    pointerInside: false,
                    active: isActive,
                    lastActivityMs: lastMs
                }, nowMs, timeoutMs)) {
                shell.startScreensaverMonitor(out, "", false)
            }
        }
    }

    Timer {
        id: screensaverSampleTimer

        interval: 8000
        repeat: true
        running: shell.prefBool("screensaverEnabled", false)
                 && (shell.prefs.screensaverScope || "static") === "static"
                 && !shell.locked && !shell.caffeineOn
        onTriggered: {
            if (screensaverSampleProc.running)
                return
            var focusedName = shell.focusedScreen ? shell.focusedScreen.name : ""
            var inputIdle = screensaverInputIdle.isIdle
            var screens = Quickshell.screens
            var candidates = []
            var nowMs = Date.now()
            var actChanged = false
            var act = Object.assign({}, shell.monitorActivity)
            for (var i = 0; i < screens.length; i++) {
                var scr = screens[i]
                var out = scr.name
                if (out === focusedName && !inputIdle) {
                    if (act[out] !== nowMs) {
                        act[out] = nowMs
                        actChanged = true
                    }
                    continue
                }
                if (act[out] === undefined) {
                    act[out] = nowMs
                    actChanged = true
                }
                if (shell.screensaverState[out] && shell.screensaverState[out].active)
                    continue
                candidates.push(out)
            }
            if (actChanged)
                shell.monitorActivity = act
            if (candidates.length === 0)
                return
            var chosen = candidates[shell.screensaverSampleIndex % candidates.length]
            shell.screensaverSampleIndex = (shell.screensaverSampleIndex + 1) % candidates.length
            var cmd = ["python3", "-m", "vitrail.screensaver", "sample", chosen, "--auto-regions"]
            if (shell.screensaverRebaselinePending[chosen]) {
                var nextPending = Object.assign({}, shell.screensaverRebaselinePending)
                delete nextPending[chosen]
                shell.screensaverRebaselinePending = nextPending
                cmd.push("--rebaseline")
            }
            var rawWall = WallpaperMonitors.of(shell.prefs.wallpaperMonitors || "", chosen).wallpaper
                          || shell.activeWallpaperPath()
            if (WallpaperTransition.isVideo(shell.wallpaperFor(chosen))
                    || WallpaperTransition.isVideo(rawWall))
                cmd.push("--cell-threshold", "12")
            screensaverSampleProc.targetOutput = chosen
            screensaverSampleProc.outputText = ""
            screensaverSampleProc.command = cmd
            screensaverSampleProc.running = true
        }
    }

    Process {
        id: paletteJson

        // The fallback when palette.json is not there yet; --write leaves it
        // for the next start. Off the start-up path otherwise.
        command: ["python3", Quickshell.shellDir + "/../scripts/palette-json.py", "--write"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: shell.readPalettes(this.text)
        }
    }

    // The popup only takes input on its card, so a click elsewhere reaches
    // the bar or the app under it. An app that takes the focus closes the
    // popup only when the pointer is not on it (or on its button): a focus
    // change while the pointer reads the popup must not make it vanish.
    Connections {
        target: Hyprland

        function onFocusedMonitorChanged() {
            if (shell.focusedScreen)
                shell.touchMonitor(shell.focusedScreen.name)
        }

        function onActiveToplevelChanged() {
            if (shell.focusedScreen)
                shell.touchMonitor(shell.focusedScreen.name)
            if (shell.popupOpen && !shell.pointerInsidePopup())
                shell.closePopup()
            var top = Hyprland.activeToplevel
            var topMonitor = top ? (top.monitor || (top.workspace ? top.workspace.monitor : null)) : null
            if (!topMonitor)
                return
            if (shell.desktopMenuOpen && shell.desktopMenuScreen
                    && Hyprland.monitorFor(shell.desktopMenuScreen) !== topMonitor)
                shell.closeDesktopMenu()
            if (shell.dockMenuOpen && shell.dockMenuScreen
                    && Hyprland.monitorFor(shell.dockMenuScreen) !== topMonitor)
                shell.closeDockMenu()
            if (shell.launcherOpen && shell.launcherScreen
                    && Hyprland.monitorFor(shell.launcherScreen) !== topMonitor)
                shell.launcherOpen = false
            if (shell.sessionOpen && shell.sessionScreen
                    && Hyprland.monitorFor(shell.sessionScreen) !== topMonitor)
                shell.sessionOpen = false
            if (shell.clipboardOpen && shell.clipboardScreen
                    && Hyprland.monitorFor(shell.clipboardScreen) !== topMonitor)
                shell.clipboardOpen = false
        }
    }

    // After the pointer leaves, the popup waits a moment (crossing the gap to
    // the tray app's menu, or back to the card, must not close it) and then
    // closes unless the pointer is still inside the popup or on its button.
    Timer {
        id: popupLeave

        interval: 3000
        onTriggered: {
            if (shell.pointerInsidePopup())
                popupLeave.restart()
            else
                shell.closePopup()
        }
    }

    Timer {
        id: popupSettle

        // Long enough for the popout to load and report its size.
        interval: VitrailTokens.duration("fast")
        onTriggered: shell.popupOpening = false
    }

    // Runs the Python side (rotation, system theme) from the repository.
    Process {
        id: vitrailCli

        environment: ({ PYTHONPATH: Quickshell.shellDir + "/.." })
    }

    // Several wallpapers of one kind take turns; wallpaper.ini changes and the
    // palette follows through apply-settings.
    Timer {
        interval: Math.max(1, Number(shell.prefs.wallpaperInterval) || 30) * 60000
        // A fullscreen window keeps the picture: a rotation nobody sees would
        // only cost the palette pass.
        running: shell.rotationCount > 1 && !shell.wallpaperHeld
        repeat: true
        onTriggered: vitrailCli.exec(["python3", "-m", "vitrail.cli", "wallpaper", "next"])
    }

    // Re-evaluates the automatic light/dark switch.
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: shell.now = new Date()
    }

    SessionLockLayer {
        id: sessionLockLayer

        locked: shell.locked
        initialMonitor: shell.focusedScreen ? shell.focusedScreen.name : ""
        onAodActiveChanged: {
            if (shell.lockAodActive !== sessionLockLayer.aodActive)
                shell.lockAodActive = sessionLockLayer.aodActive
        }
        strings: shell.strings
        username: Quickshell.env("USER") || ""
        language: shell.prefs.language || "en"
        wallpaperFor: function (name) { return shell.wallpaperFor(name) }
        lockscreenWallpaper: shell.prefs.lockscreenWallpaper || ""
        syncWallpaper: shell.prefBool("lockscreenSyncWallpaper", true)
        videoPaused: shell.prefBool("lockscreenVideoPause", true)
        blurLevel: shell.prefNumber("lockscreenBlur", VitrailTokens.ranges.lockscreenBlur.value)
        dimLevel: shell.prefNumber("lockscreenDim", VitrailTokens.ranges.lockscreenDim.value)
        privacy: shell.prefBool("lockscreenPrivacy", false)
        lockscreenLayout: shell.prefs.lockscreenLayout || ""
        desktopLayout: shell.prefs.desktopLayout || ""
        syncMonitors: shell.prefBool("lockscreenSyncMonitors", true)
        fieldStyle: shell.prefs.lockscreenFieldStyle || "outline"
        fieldMask: shell.prefs.lockscreenFieldMask || "shapes"
        cardStyle: shell.prefs.lockscreenCardStyle || "glass"
        cardOpacity: shell.prefNumber("lockscreenCardOpacity", 1.0)
        fieldPlaceholder: shell.prefs.lockscreenFieldPlaceholder || ""
        showUser: shell.prefBool("lockscreenShowUser", true)
        avatarPath: shell.prefs.lockscreenAvatarPath || ""
        systemAvatarPath: shell.systemAvatarPath
        avatarShape: shell.prefs.lockscreenAvatarShape || "circle"
        avatarSize: shell.prefs.lockscreenAvatarSize || "md"
        avatarLayout: shell.prefs.lockscreenAvatarLayout || "top"
        aodEnabled: shell.prefBool("aodEnabled", false)
        aodLayout: shell.prefs.aodLayout || ""
        aodSyncMonitors: shell.prefBool("aodSyncMonitors", true)
        aodBrightness: shell.prefNumber("aodBrightness", VitrailTokens.ranges.aodBrightness.value)
        aodPrivacy: shell.prefBool("aodPrivacy", true)
        aodTimeout: Math.round(shell.prefNumber("aodTimeout", VitrailTokens.ranges.aodTimeout.value))
        keyboardLayout: Keyboard.language(Keyboard.activeCode(shell.keyboards))
        clock: shell.clockConfig
        weather: desktopData.weather
        resourcesData: Resources.ready(resourcesSampler.snapshot) ? resourcesSampler.snapshot : desktopData.resources
        resourcesHistory: resourcesSampler.history
        resourcesUnits: shell.prefs.resourcesUnits || "auto"
        timerEngine: focusTimers
        recording: shell.recording
        recordStarted: shell.recordStarted
        downloadsSnapshot: downloadsData.snapshot
        notificationRows: shell.lockNotificationRows
        calendarEvents: shell.calendarEvents
        calendarOptions: shell.calendarOptions
        mediaPlayer: shell.mprisPlayer
        mediaPlayers: shell.mprisPlayers
        mediaIndex: shell.mprisIndex
        mediaStyle: shell.prefs.mediaStyle || "disc"
        mediaOptions: shell.mediaOptions
        notes: shell.notes
        dailyHabits: shell.dailyHabits
        countdownEvents: shell.countdownEvents
        worldClockCities: shell.worldClockCities
        worldClockOffsets: shell.worldClockOffsets
        mainBattery: shell.mainBatteryInfo
        networkKind: shell.lockNetworkKind
        vpnOn: shell.vpnActive
        activeModeName: shell.activeMode ? ModesUI.labelOf(shell.activeMode, shell.t) : ""
        privacySnapshot: privacyData.snapshot
        peripheralsSnapshot: peripheralsData.snapshot
        peripheralsHide: shell.prefs.peripheralsHide || ""
        peripheralsLow: shell.prefNumber("peripheralsLow", VitrailTokens.ranges.peripheralLow.value)
        imageSource: shell.wallpaperSource
        imageFolderCache: shell.imageFolderCache
        onUnlocked: {
            shell.locked = false
            shell.lockAodActive = false
        }
        onPowerActionRequested: function (key) { shell.executeSession(key) }
        onNotificationDismissRequested: function (nid) {
            for (var i = 0; i < toasts.history.count; i++) {
                var rawId = toasts.history.get(i).nid
                if (String(rawId) === String(nid)) {
                    toasts.dismiss(rawId)
                    return
                }
            }
        }
        onNotificationClearGroupRequested: function (groupKey) { toasts.clearGroup(groupKey) }
        onCalendarOpenAppRequested: shell.openCalendarApp()
        onCalendarSyncRequested: shell.refreshCalendar(true)
    }

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Scope {
                id: monitor

                required property var modelData

                // The bar elements this monitor loaded, by the id the layout
                // document gives them: a popup opened without a button (IPC)
                // still grows out of the right one.
                property var loaded: ({})

                function register(id, item) {
                    if (id)
                        monitor.loaded[id] = item
                }

                function unregister(id) {
                    if (id)
                        delete monitor.loaded[id]
                }

                function loadedItem(id) {
                    return monitor.loaded[id] === undefined ? null : monitor.loaded[id]
                }

                // The bar's layout document (bar.ini `barLayout`), read only
                // when the preference text changes so a setting elsewhere does
                // not rebuild the elements.
                readonly property string layoutText: shell.prefs.barLayout || ""
                readonly property var barDocument: Layouts.effective(monitor.layoutText, monitor.modelData.name)
                // The placements that may differ per output (bar.ini
                // `barMonitors`): the bar's edge and style, plus the
                // notification side and the OSD edge. The editor's local text
                // wins while it is open so a selector moves at once.
                readonly property string positionText: shell.editMode
                                                        ? shell.barMonitorsEditLayout
                                                        : (shell.prefs.barMonitors || "{}")
                readonly property var positionOverride: BarView.override(
                    BarView.document(monitor.positionText), monitor.modelData.name)
                readonly property var barPosition: BarView.forMonitor(
                    monitor.positionText, monitor.modelData.name,
                    { edge: shell.prefs.barEdge || "left", style: shell.prefs.barStyle || "" })
                // The panel never opens on this monitor's bar edge; an explicit
                // override wins. Without one, the OSD sits opposite it.
                readonly property string notificationSide: {
                    if (monitor.positionOverride
                            && typeof monitor.positionOverride.notificationSide === "string"
                            && monitor.positionOverride.notificationSide !== "")
                        return monitor.positionOverride.notificationSide
                    return Notifications.sideFor(shell.prefs.notificationPosition,
                                                 monitor.barPosition.edge)
                }
                readonly property string osdEdge: {
                    if (monitor.positionOverride
                            && typeof monitor.positionOverride.osdEdge === "string"
                            && monitor.positionOverride.osdEdge !== "")
                        return monitor.positionOverride.osdEdge
                    return Osd.edgeFor(monitor.notificationSide, monitor.barPosition.edge)
                }
                readonly property var hyprMonitor: Hyprland.monitorFor(monitor.modelData)
                readonly property bool fullscreen: !!(hyprMonitor
                    && hyprMonitor.activeWorkspace && hyprMonitor.activeWorkspace.hasFullscreen)
                // This screen's wallpaper stands still under a fullscreen
                // window; the other screens keep theirs.
                readonly property bool wallpaperHeld: WallpaperTransition.hold(shell.holdFullscreen, monitor.fullscreen, shell.wallpaperExternallyHeld)
                // A fullscreen window with the bar's own switch on: the bar
                // and the frame leave the screen alone.
                readonly property bool hiddenFullscreen: monitor.barDocument.hideFullscreen && monitor.fullscreen
                readonly property var placedVisualizer: {
                    var list = Layouts.effective(shell.prefs.desktopLayout || "", monitor.modelData.name,
                                                 null, "desktop", shell.prefBool("desktopSync", true)).widgets
                    for (var i = 0; i < list.length; i++) {
                        if (list[i].id === "visualizer")
                            return list[i]
                    }
                    return null
                }
                readonly property string visualizerPlacement: monitor.placedVisualizer && monitor.placedVisualizer.placement
                                                              ? String(monitor.placedVisualizer.placement) : "free"
                readonly property string visualizerColorMode: {
                    var mode = monitor.placedVisualizer && monitor.placedVisualizer.colorMode
                               ? String(monitor.placedVisualizer.colorMode) : ""
                    if (mode === "frame" || mode === "theme" || mode === "gradient")
                        return mode
                    return VisualiserJS.isEdgePlacement(monitor.visualizerPlacement) ? "frame" : "theme"
                }
                readonly property bool visualizerFusedInFrame: monitor.placedVisualizer !== null
                                                               && VisualiserJS.isEdgePlacement(monitor.visualizerPlacement)
                                                               && monitor.visualizerColorMode === "frame"
                                                               && !monitor.hiddenFullscreen
                                                               && !shell.editMode
                readonly property bool visualizerHasAudio: shell.audioPlaying
                                                           && !VisualiserJS.isSilent(shell.visualiserValues)
                readonly property bool visualizerFrameActive: monitor.visualizerFusedInFrame
                                                              && (monitor.visualizerHasAudio
                                                                  || (monitor.placedVisualizer && monitor.placedVisualizer.hideOnSilence === false))
                readonly property var frameVisualiser: monitor.visualizerFrameActive ? ({
                    active: true,
                    edges: VisualiserJS.edgesForPlacement(monitor.visualizerPlacement),
                    style: (function () {
                        var s = monitor.placedVisualizer.style || "bars"
                        return (s === "bars" || s === "reflection") ? "bars" : "horizon"
                    })(),
                    values: shell.visualiserValues,
                    maxDepth: Math.max(24, Math.min(260, Number(monitor.placedVisualizer.h) > 0
                                                         ? Number(monitor.placedVisualizer.h) : 110)),
                    coverage: VitrailTokens.visualiser.coverage,
                    bars: VitrailTokens.visualiser.bars
                }) : null
                // A fullscreen window takes the notification panel with it: an
                // open panel closes, it does not just hide and reappear later.
                onFullscreenChanged: if (monitor.fullscreen && shell.notificationsOpen)
                                         shell.notificationsOpen = false

                // The component of one element id, and of one layout entry (a
                // run of connection buttons draws inside one pill).
                function widgetComponent(id) {
                    switch (id) {
                    case "launcher": return launcherWidget
                    case "workspaces": return workspacesWidget
                    case "notifications": return notificationsWidget
                    case "title": return titleWidget
                    case "media": return mediaWidget
                    case "clock": return clockWidget
                    case "capture": return captureWidget
                    case "recording": return recordingWidget
                    case "tray": return trayWidget
                    case "network": return networkWidget
                    case "bluetooth": return bluetoothWidget
                    case "vpn": return vpnWidget
                    case "profile": return profileWidget
                    case "battery": return batteryWidget
                    case "keyboard": return keyboardWidget
                    case "power": return powerWidget
                    case "volume": return volumeWidget
                    case "updates": return updatesWidget
                    case "disks": return disksWidget
                    case "containers": return containersWidget
                    case "peripherals": return peripheralsWidget
                    case "brightness": return brightnessWidget
                    case "resources": return resourcesWidget
                    case "netusage": return netusageWidget
                    case "health": return healthWidget
                    case "privacy": return privacyWidget
                    case "weather": return weatherWidget
                    case "market": return marketWidget
                    case "downloads": return downloadsWidget
                    case "pomodoro": return pomodoroWidget
                    case "notes": return notesWidget
                    case "dnd": return dndWidget
                    case "caffeine": return caffeineWidget
                    case "clipboardbar": return clipboardBarWidget
                    case "colorpicker": return colorPickerWidget
                    case "modes": return modesWidget
                    default: return null
                    }
                }

                function entryComponent(entry) {
                    if (!entry)
                        return null
                    if (entry.chip !== undefined)
                        return chipWidget
                    if (entry.divider)
                        return dividerWidget
                    return monitor.widgetComponent(entry.id)
                }

                // Whether an entry has anything to show. The element itself
                // says so when it can (battery, Bluetooth); the rest read the
                // shell's state here, in whatever group the editor put them.
                function entryVisible(entry) {
                    if (!entry || entry.chip !== undefined || entry.divider)
                        return true
                    switch (entry.id) {
                    case "workspaces": return shell.workspaceEntries.length > 0
                    case "title": return shell.activeWindowTitle !== "" && !monitor.fullscreen
                    case "media": return shell.mprisPlayer !== null
                    case "recording": return shell.recording
                    case "keyboard": return shell.keyboardShown
                    default: return true
                    }
                }

                // --- the bar's elements, one component per id ----------------
                // The layout document picks which of them a group draws and in
                // which order; each keeps the bindings it had when it lived in
                // the bar's markup.

                Component {
                    id: launcherWidget

                    LauncherButton {
                        id: launcherButton

                        strings: shell.strings
                        opened: (shell.popupOpen && shell.popupKind === "launcher" && shell.popupScreen === monitor.modelData)
                                || (shell.launcherOpen && shell.launcherScreen === monitor.modelData)
                        onClicked: {
                            // The popout is already here: the click is for it.
                            if (shell.popupOpen && shell.popupKind === "launcher" && shell.popupScreen === monitor.modelData)
                                shell.togglePopup("launcher", launcherButton, monitor.modelData)
                            else
                                shell.toggleLauncher(monitor.modelData, "")
                        }
                        onMenuRequested: {
                            shell.launcherOpen = false
                            shell.launcherMode = ""
                            shell.togglePopup("launcher", launcherButton, monitor.modelData)
                        }
                        onHoveredChanged: {
                            tooltips.hover(launcherButton, hovered)
                            if (hovered)
                                shell.hoverPopup("launcher", launcherButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: workspacesWidget

                    WorkspacePills {
                        id: workspacesPills

                        workspaces: shell.workspaceEntries
                        vertical: bar.vertical
                        strings: shell.strings
                        minVisible: shell.prefNumber("workspacesMin",
                                                     VitrailTokens.ranges.workspacesMin.value)
                        maxWorkspaces: shell.prefNumber("workspacesMax",
                                                        VitrailTokens.ranges.workspacesMax.value)
                        arrows: shell.prefBool("workspacesArrows", true)
                        notify: shell.prefBool("workspacesNotify", true)
                        emptyMode: shell.prefs.workspacesEmpty || "number"
                        occupiedMode: shell.prefs.workspacesOccupied || "icon"
                        numerals: shell.prefs.workspacesNumerals || "arabic"
                        iconProvider: shell.workspaceIcon
                        onClicked: function (id) { Hyprland.dispatch(Hyprl.focusWorkspace(id)) }
                        onOverviewRequested: shell.toggleOverview(monitor.modelData)
                        onHovered: function (item, on) { tooltips.hover(item, on) }
                    }
                }

                Component {
                    id: notificationsWidget

                    NotificationButton {
                        id: notificationButton

                        strings: shell.strings
                        opened: shell.notificationsOpen && shell.notificationsScreen === monitor.modelData
                        muted: shell.dnd
                        muteUntil: shell.prefs.notificationMuteUntil || "0"
                        count: toasts.history.count
                        onClicked: shell.toggleNotifications(monitor.modelData)
                        onMutedRequested: shell.toggleNotificationMute()
                        onHoveredChanged: tooltips.hover(notificationButton, hovered)
                    }
                }

                Component {
                    id: titleWidget

                    WindowTitle {
                        id: windowTitle

                        title: shell.activeWindowTitle
                        appClass: shell.activeWindowClass
                        fullscreen: monitor.fullscreen
                        vertical: bar.vertical
                        strings: shell.strings
                        onHoveredChanged: tooltips.hover(windowTitle, hovered)
                    }
                }

                Component {
                    id: mediaWidget

                    MediaButton {
                        id: mediaButton

                        visible: shell.mprisPlayer !== null
                        player: shell.mprisPlayer
                        strings: shell.strings
                        vertical: bar.vertical
                        barStyle: shell.prefs.mediaBarStyle || "icon"
                        showArt: shell.prefBool("mediaBarShowArt", true)
                        showArtist: shell.prefBool("mediaBarShowArtist", false)
                        maxWidth: Math.round(shell.prefNumber("mediaBarMaxWidth", VitrailTokens.ranges.mediaBarMaxWidth.value))
                        scrollAction: shell.prefs.mediaBarScrollAction || "volume"
                        adaptiveColors: shell.prefBool("mediaBarAdaptive", true)
                        onClicked: shell.togglePopup("media", mediaButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(mediaButton, hovered)
                            if (hovered)
                                shell.hoverPopup("media", mediaButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: clockWidget

                    ClockButton {
                        id: clockButton

                        vertical: bar.vertical
                        language: shell.prefs.language || "en"
                        strings: shell.strings
                        timeFormat: shell.prefs.clockFormat || "24h"
                        showAmPm: shell.prefBool("clockAmPm", true)
                        dateFormat: shell.prefs.dateFormat || "long"
                        dateFormatCustom: shell.prefs.dateFormatCustom || ""
                        opened: shell.popupOpen && shell.popupKind === "dashboard" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("dashboard", clockButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(clockButton, hovered)
                            if (hovered)
                                shell.hoverPopup("dashboard", clockButton, monitor.modelData)
                        }
                    }
                }

                // A screenshot button the layout keeps out of the bar until it
                // is asked for (the editor's capture element).
                Component {
                    id: captureWidget

                    VitrailButton {
                        id: captureButton

                        variant: "plain"
                        icon: "screenshot_monitor"
                        property string tooltip: shell.t("bar.widget.capture")
                        property string tooltipDetail: shell.t("bar.widget.capture.help")
                        onClicked: shell.openCapture("region")
                        onHoveredChanged: tooltips.hover(captureButton, hovered)
                    }
                }

                // A recording in progress: its chip stops it.
                Component {
                    id: recordingWidget

                    RecordingButton {
                        id: recordingButton

                        recording: shell.recording
                        started: shell.recordStarted
                        audio: shell.recordAudio
                        recordPath: shell.recordPath
                        vertical: bar.vertical
                        strings: shell.strings
                        onClicked: shell.toggleRecording()
                        onHoveredChanged: tooltips.hover(recordingButton, hovered)
                    }
                }

                Component {
                    id: trayWidget

                    TrayItems {
                        vertical: bar.vertical
                        barEdge: bar.layout.edge
                        style: shell.prefs.trayStyle || "inline"
                        expandSide: shell.prefs.trayExpandSide || "start"
                        openKind: shell.popupOpen && shell.popupScreen === monitor.modelData ? shell.popupKind : ""
                        strings: shell.strings
                        onMenuRequested: function (kind, item) { shell.togglePopup(kind, item, monitor.modelData) }
                        onHovered: function (kind, item) { shell.hoverPopup(kind, item, monitor.modelData) }
                        onTipHovered: function (item, on) { tooltips.hover(item, on) }
                    }
                }

                Component {
                    id: networkWidget

                    NetworkButton {
                        id: networkButton

                        strings: shell.strings
                        stats: shell.linkStats
                        opened: shell.popupOpen && shell.popupKind === "network" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("network", networkButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(networkButton, hovered)
                            if (hovered)
                                shell.hoverPopup("network", networkButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: bluetoothWidget

                    BluetoothButton {
                        id: bluetoothButton

                        strings: shell.strings
                        show: shell.prefBool("barBluetoothChip", true)
                        bluetooth: shell.bluetoothDevices
                        opened: shell.popupOpen && shell.popupKind === "bluetooth" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("bluetooth", bluetoothButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(bluetoothButton, hovered)
                            if (hovered)
                                shell.hoverPopup("bluetooth", bluetoothButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: vpnWidget

                    VpnButton {
                        id: vpnButton

                        strings: shell.strings
                        stats: shell.linkStats
                        opened: shell.popupOpen && shell.popupKind === "vpn" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("vpn", vpnButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(vpnButton, hovered)
                            if (hovered)
                                shell.hoverPopup("vpn", vpnButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: profileWidget

                    PowerProfileButton {
                        id: profileButton

                        strings: shell.strings
                        profile: shell.powerProfile
                        opened: shell.popupOpen && shell.popupKind === "powerprofile" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("powerprofile", profileButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(profileButton, hovered)
                            if (hovered)
                                shell.hoverPopup("powerprofile", profileButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: batteryWidget

                    BatteryButton {
                        id: batteryButton

                        strings: shell.strings
                        show: shell.prefBool("barBatteryChip", true)
                        opened: shell.popupOpen && shell.popupKind === "powerprofile" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("powerprofile", batteryButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(batteryButton, hovered)
                            if (hovered)
                                shell.hoverPopup("powerprofile", batteryButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: keyboardWidget

                    KeyboardButton {
                        id: keyboardButton

                        visible: shell.keyboardShown
                        strings: shell.strings
                        keyboards: shell.keyboards
                        opened: shell.popupOpen && shell.popupKind === "keyboard" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("keyboard", keyboardButton, monitor.modelData)
                        onRightClicked: shell.toggleKeyboardOsk()
                        onHoveredChanged: {
                            tooltips.hover(keyboardButton, hovered)
                            if (hovered)
                                shell.hoverPopup("keyboard", keyboardButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: powerWidget

                    PowerButton {
                        id: powerButton

                        strings: shell.strings
                        opened: shell.popupOpen && shell.popupKind === "power" && shell.popupScreen === monitor.modelData
                        onClicked: shell.toggleSession(monitor.modelData)
                        onMenuRequested: shell.togglePopup("power", powerButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(powerButton, hovered)
                            if (hovered)
                                shell.hoverPopup("power", powerButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: volumeWidget

                    VolumeButton {
                        id: volumeButton

                        strings: shell.strings
                        snapshot: audioData.snapshot
                        step: shell.prefNumber("volumeStep", VitrailTokens.ranges.volumeStep.value)
                        showPercent: shell.prefBool("volumePercent", false)
                        showMode: Elements.showMode(shell.activeOnlyIds, "volume")
                        opened: shell.popupOpen && shell.popupKind === "volume" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("volume", volumeButton, monitor.modelData)
                        onAudioAction: function (args) { shell.audioAction(args) }
                        onHoveredChanged: {
                            tooltips.hover(volumeButton, hovered)
                            if (hovered)
                                shell.hoverPopup("volume", volumeButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: updatesWidget

                    UpdatesButton {
                        id: updatesButton

                        strings: shell.strings
                        snapshot: updatesData.snapshot
                        showMode: Elements.showMode(shell.activeOnlyIds, "updates")
                        opened: shell.popupOpen && shell.popupKind === "updates" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("updates", updatesButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(updatesButton, hovered)
                            if (hovered)
                                shell.hoverPopup("updates", updatesButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: disksWidget

                    DisksButton {
                        id: disksButton

                        strings: shell.strings
                        snapshot: disksData.snapshot
                        ignore: shell.prefs.disksIgnore || ""
                        showMode: Elements.showMode(shell.activeOnlyIds, "disks")
                        opened: shell.popupOpen && shell.popupKind === "disks" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("disks", disksButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(disksButton, hovered)
                            if (hovered)
                                shell.hoverPopup("disks", disksButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: containersWidget

                    ContainersButton {
                        id: containersButton

                        strings: shell.strings
                        snapshot: containersData.snapshot
                        pinned: shell.prefs.containersPinned || ""
                        showMode: Elements.showMode(shell.activeOnlyIds, "containers")
                        opened: shell.popupOpen && shell.popupKind === "containers" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("containers", containersButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(containersButton, hovered)
                            if (hovered)
                                shell.hoverPopup("containers", containersButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: peripheralsWidget

                    BatteryPeripheralsButton {
                        id: peripheralsButton

                        strings: shell.strings
                        snapshot: peripheralsData.snapshot
                        hide: shell.prefs.peripheralsHide || ""
                        low: shell.prefNumber("peripheralsLow", VitrailTokens.ranges.peripheralLow.value)
                        showMode: Elements.showMode(shell.activeOnlyIds, "peripherals")
                        opened: shell.popupOpen && shell.popupKind === "peripherals" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("peripherals", peripheralsButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(peripheralsButton, hovered)
                            if (hovered)
                                shell.hoverPopup("peripherals", peripheralsButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: brightnessWidget

                    BrightnessButton {
                        id: brightnessButton

                        strings: shell.strings
                        snapshot: shell.brightnessSnapshot
                        primary: shell.primaryScreen ? shell.primaryScreen.name : ""
                        step: shell.brightnessStepValue
                        showMode: Elements.showMode(shell.activeOnlyIds, "brightness")
                        opened: shell.popupOpen && shell.popupKind === "brightness" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("brightness", brightnessButton, monitor.modelData)
                        onBrightnessRequested: function (name, percent) {
                            osdController.light.set(name, percent)
                        }
                        onHoveredChanged: {
                            tooltips.hover(brightnessButton, hovered)
                            if (hovered)
                                shell.hoverPopup("brightness", brightnessButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: resourcesWidget

                    ResourcesButton {
                        id: resourcesButton

                        strings: shell.strings
                        snapshot: resourcesSampler.snapshot
                        barMode: shell.prefs.resourcesBar
                        barStyle: shell.prefs.resourcesBarStyle || "bars"
                        units: shell.prefs.resourcesUnits
                        vertical: bar.vertical
                        showMode: Elements.showMode(shell.activeOnlyIds, "resources")
                        opened: shell.popupOpen && shell.popupKind === "resources" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("resources", resourcesButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(resourcesButton, hovered)
                            if (hovered)
                                shell.hoverPopup("resources", resourcesButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: netusageWidget

                    NetUsageButton {
                        id: netusageButton

                        strings: shell.strings
                        snapshot: resourcesSampler.snapshot
                        barMode: shell.prefs.netusageBar
                        units: shell.prefs.netusageUnits
                        showMode: Elements.showMode(shell.activeOnlyIds, "netusage")
                        opened: shell.popupOpen && shell.popupKind === "netusage" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("netusage", netusageButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(netusageButton, hovered)
                            if (hovered)
                                shell.hoverPopup("netusage", netusageButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: healthWidget

                    HealthButton {
                        id: healthButton

                        strings: shell.strings
                        snapshot: healthData.snapshot
                        failed: shell.barFailedIds
                        showMode: Elements.showMode(shell.activeOnlyIds, "health")
                        opened: shell.popupOpen && shell.popupKind === "health" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("health", healthButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(healthButton, hovered)
                            if (hovered)
                                shell.hoverPopup("health", healthButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: privacyWidget

                    PrivacyButton {
                        id: privacyButton

                        strings: shell.strings
                        snapshot: privacyData.snapshot
                        watch: String(shell.prefs.privacyWatch)
                        dotColor: String(shell.prefs.privacyDotColor)
                        showMode: Elements.showMode(shell.activeOnlyIds, "privacy")
                        opened: shell.popupOpen && shell.popupKind === "privacy" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("privacy", privacyButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(privacyButton, hovered)
                            if (hovered)
                                shell.hoverPopup("privacy", privacyButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: weatherWidget

                    WeatherButton {
                        id: weatherButton

                        strings: shell.strings
                        snapshot: weatherData.snapshot
                        showMode: Elements.showMode(shell.activeOnlyIds, "weather")
                        opened: shell.popupOpen && shell.popupKind === "weather" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("weather", weatherButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(weatherButton, hovered)
                            if (hovered)
                                shell.hoverPopup("weather", weatherButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: marketWidget

                    MarketButton {
                        id: marketButton

                        strings: shell.strings
                        snapshot: marketData.snapshot
                        symbols: String(shell.prefs.marketSymbols)
                        currency: String(shell.prefs.marketCurrency)
                        showMode: Elements.showMode(shell.activeOnlyIds, "market")
                        opened: shell.popupOpen && shell.popupKind === "market" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("market", marketButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(marketButton, hovered)
                            if (hovered)
                                shell.hoverPopup("market", marketButton, monitor.modelData)
                        }
                    }
                }


                Component {
                    id: downloadsWidget

                    DownloadsButton {
                        id: downloadsButton

                        strings: shell.strings
                        snapshot: downloadsData.snapshot
                        showSeeding: shell.prefBool("downloadsShowSeeding", true)
                        showMode: Elements.showMode(shell.activeOnlyIds, "downloads")
                        opened: shell.popupOpen && shell.popupKind === "downloads" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("downloads", downloadsButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(downloadsButton, hovered)
                            if (hovered)
                                shell.hoverPopup("downloads", downloadsButton, monitor.modelData)
                        }
                    }
                }

                // Do Not Disturb: a left or middle click toggles it; a right
                // click opens the popup with the durations and allowed apps.
                Component {
                    id: dndWidget

                    DndButton {
                        id: dndButton

                        strings: shell.strings
                        dndOn: shell.dnd
                        muteUntil: Number(shell.prefs.notificationMuteUntil || 0)
                        apps: shell.prefs.notificationUrgentApps || ""
                        bypass: shell.prefs.notificationUrgentBypass === undefined
                                || Notifications.enabled(shell.prefs.notificationUrgentBypass)
                        now: shell.now.getTime()
                        showMode: Elements.showMode(shell.activeOnlyIds, "dnd")
                        opened: shell.popupOpen && shell.popupKind === "dnd" && shell.popupScreen === monitor.modelData
                        onToggleRequested: shell.toggleDnd()
                        onMenuRequested: shell.togglePopup("dnd", dndButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(dndButton, hovered)
                            if (hovered)
                                shell.hoverPopup("dnd", dndButton, monitor.modelData)
                        }
                    }
                }

                // Caffeine: a left or middle click toggles it; a right click
                // opens the popup with the durations and the inhibitor's state.
                Component {
                    id: caffeineWidget

                    CaffeineButton {
                        id: caffeineButton

                        strings: shell.strings
                        caffeineOn: shell.caffeineOn
                        until: shell.caffeineUntil
                        inhibiting: shell.caffeineInhibiting
                        now: shell.now.getTime()
                        showMode: Elements.showMode(shell.activeOnlyIds, "caffeine")
                        opened: shell.popupOpen && shell.popupKind === "caffeine" && shell.popupScreen === monitor.modelData
                        onToggleRequested: shell.toggleCaffeine()
                        onMenuRequested: shell.togglePopup("caffeine", caffeineButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(caffeineButton, hovered)
                            if (hovered)
                                shell.hoverPopup("caffeine", caffeineButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: pomodoroWidget

                    PomodoroButton {
                        id: pomodoroButton

                        strings: shell.strings
                        engine: focusTimers
                        showMode: Elements.showMode(shell.activeOnlyIds, "pomodoro")
                        opened: shell.popupOpen && shell.popupKind === "pomodoro" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("pomodoro", pomodoroButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(pomodoroButton, hovered)
                            if (hovered)
                                shell.hoverPopup("pomodoro", pomodoroButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: notesWidget

                    NotesButton {
                        id: notesButton

                        strings: shell.strings
                        notes: shell.notes
                        opened: shell.popupOpen && shell.popupKind === "notes" && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("notes", notesButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(notesButton, hovered)
                            if (hovered)
                                shell.hoverPopup("notes", notesButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: clipboardBarWidget

                    ClipboardBarButton {
                        id: clipboardBarButton

                        strings: shell.strings
                        entries: shell.clipboardEntries
                        limit: shell.prefNumber("clipboardbarRecent",
                                                VitrailTokens.ranges.clipboardbarRecent.value)
                        opened: shell.popupOpen && shell.popupKind === "clipboardbar"
                                && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("clipboardbar", clipboardBarButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(clipboardBarButton, hovered)
                            if (hovered)
                                shell.hoverPopup("clipboardbar", clipboardBarButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: colorPickerWidget

                    ColorPickerButton {
                        id: colorPickerButton

                        strings: shell.strings
                        colors: ColorPicker.recent(shell.prefs.colorpickerColors,
                                                   shell.prefNumber("colorpickerRecent",
                                                                    VitrailTokens.ranges.colorpickerRecent.value))
                        opened: shell.popupOpen && shell.popupKind === "colorpicker"
                                && shell.popupScreen === monitor.modelData
                        // The click picks from the screen; the popup is the
                        // right click, so the picker never has the bar over it.
                        onClicked: {
                            shell.closePopup()
                            shell.pickColor()
                        }
                        onRightClicked: shell.togglePopup("colorpicker", colorPickerButton, monitor.modelData)
                        onHoveredChanged: {
                            tooltips.hover(colorPickerButton, hovered)
                            if (hovered)
                                shell.hoverPopup("colorpicker", colorPickerButton, monitor.modelData)
                        }
                    }
                }

                Component {
                    id: modesWidget

                    ModesButton {
                        id: modesButton

                        strings: shell.strings
                        activeMode: shell.activeMode
                        reason: shell.activeModeReason
                        manualId: String(shell.prefs.activeModeManual || "")
                        showMode: Elements.showMode(shell.activeOnlyIds, "modes")
                        opened: shell.popupOpen && shell.popupKind === "modes"
                                && shell.popupScreen === monitor.modelData
                        onClicked: shell.togglePopup("modes", modesButton, monitor.modelData)
                        onClearRequested: shell.setPref("activeModeManual", "")
                        onHoveredChanged: {
                            tooltips.hover(modesButton, hovered)
                            if (hovered)
                                shell.hoverPopup("modes", modesButton, monitor.modelData)
                        }
                    }
                }

                // Neighbouring connection buttons share one pill, exactly as
                // they did when the bar had a fixed chip; any chip the editor
                // makes draws the same way (bar/BarChip.qml).
                Component {
                    id: chipWidget

                    BarChip {
                        ids: []
                        vertical: bar.vertical
                        componentFor: function (id) { return monitor.widgetComponent(id) }
                        onLoaded: function (id, item) { monitor.register(id, item) }
                        onUnloaded: function (id) { monitor.unregister(id) }
                    }
                }

                // A divider: a line with no content and no input (bar/layouts.js
                // keeps their ids, so a document may place several).
                Component {
                    id: dividerWidget

                    BarDivider {
                        vertical: bar.vertical
                    }
                }

                // The popup's "still inside" test in this screen's
                // coordinates: the card, the tray app's menu beside it, and
                // the button that opened it, with the card's own margin of
                // grace (rounded corners and the gap between the surfaces).
                function popupContains(point) {
                    var rects = [Qt.rect(popupCard.x, popupCard.y, popupCard.width, popupCard.height)]
                    if (menuCard.shown)
                        rects.push(Qt.rect(menuCard.x, menuCard.y, menuCard.width, menuCard.height))
                    return Popup.insideAny(point, rects, popupCard.margin)
                }

                function anchorContains(point) {
                    return Popup.inside(point, shell.popupAnchor, popupCard.margin)
                }

                // The existing handlers are the ground truth for "on the
                // popup"; the layer's pointer position is only for the rect.
                readonly property bool popupHovered: cardHover.hovered || menuHover.hovered

                // The popup button of each kind on this monitor's bar. An
                // element the layout hides has none: the popup opens where it
                // last did.
                function anchorFor(kind) {
                    switch (kind) {
                    case "network": return monitor.loadedItem("network")
                    case "bluetooth": return monitor.loadedItem("bluetooth")
                    case "vpn": return monitor.loadedItem("vpn")
                    case "powerprofile": return monitor.loadedItem("profile")
                    case "power": return monitor.loadedItem("power")
                    case "keyboard": return monitor.loadedItem("keyboard")
                    case "dashboard": return monitor.loadedItem("clock")
                    case "launcher": return monitor.loadedItem("launcher")
                    // The cheatsheet has no button: it grows from the bar's centre.
                    case "binds": return monitor.loadedItem("clock")
                    case "volume": return monitor.loadedItem("volume")
                    case "updates": return monitor.loadedItem("updates")
                    case "disks": return monitor.loadedItem("disks")
                    case "peripherals": return monitor.loadedItem("peripherals")
                    case "brightness": return monitor.loadedItem("brightness")
                    case "resources": return monitor.loadedItem("resources")
                    case "netusage": return monitor.loadedItem("netusage")
                    case "health": return monitor.loadedItem("health")
                    case "privacy": return monitor.loadedItem("privacy")
                    case "weather": return monitor.loadedItem("weather")
                    case "market": return monitor.loadedItem("market")
                    case "downloads": return monitor.loadedItem("downloads")
                    case "pomodoro": return monitor.loadedItem("pomodoro")
                    case "notes": return monitor.loadedItem("notes")
                    case "dnd": return monitor.loadedItem("dnd")
                    case "caffeine": return monitor.loadedItem("caffeine")
                    case "clipboardbar": return monitor.loadedItem("clipboardbar")
                    case "colorpicker": return monitor.loadedItem("colorpicker")
                    case "modes": return monitor.loadedItem("modes")
                    default: return null
                    }
                }

                Binding {
                    target: shell
                    property: "primaryBar"
                    value: bar
                    when: monitor.modelData === shell.primaryScreen
                    restoreMode: Binding.RestoreNone
                }

                Component.onCompleted: shell.monitors[monitor.modelData.name] = monitor
                Component.onDestruction: delete shell.monitors[monitor.modelData.name]

                // The popup and the notification stack open and close like a
                // drop of liquid (glass) or a smooth fade (solid).
                VitrailLiquid {
                    id: popupLiquid

                    open: shell.popupOpen && monitor.modelData === shell.popupScreen
                }

                VitrailLiquid {
                    id: stackLiquid

                    open: monitor.modelData === (shell.toastScreen || shell.notificationScreen) && stack.open
                          && !shell.notificationsOpen
                          && DesktopPolicy.toastsAllowed(monitor.fullscreen, shell.editMode)
                }

                // Until a wallpaper is chosen, whatever draws it today stays.
                // The audio visualiser shares this background layer.
                PanelWindow {
                    screen: monitor.modelData
                    visible: shell.activeWallpaperPath() !== "" || shell.visualiserActive
                             || (monitor.placedVisualizer !== null && !monitor.hiddenFullscreen && !shell.editMode)
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-wallpaper"
                    WlrLayershell.layer: WlrLayer.Background
                    // The desktop takes the secondary button for its menu; a
                    // fullscreen window and the editor leave the background
                    // alone.
                    mask: Region {
                        item: shell.desktopMenuEnabled && !monitor.fullscreen && !shell.editMode
                              ? desktopClick : null
                    }

                    DesktopClickCatcher {
                        id: desktopClick

                        anchors.fill: parent
                        onMenuRequested: function (x, y) {
                            shell.openDesktopMenu(monitor.modelData, x, y)
                        }
                    }

                    VitrailWallpaper {
                        anchors.fill: parent
                        source: shell.wallpaperFor(monitor.modelData.name)
                        cacheDir: shell.cacheDir
                        paused: monitor.wallpaperHeld
                        transition: shell.wallpaperReady && !monitor.wallpaperHeld
                                    ? (shell.prefs.wallpaperTransition || "random") : "none"
                        transitionTime: Number(shell.prefs.wallpaperTransitionTime)
                                        || VitrailTokens.ranges.transition.value
                    }

                    VitrailVisualiser {
                        id: visualiser

                        readonly property real stripWidth: shell.visualiserVariant === "panel"
                                                          ? VitrailTokens.visualiser.panel.width
                                                          : VitrailTokens.visualiser.width

                        visible: shell.visualiserActive && !desktopVisualizer.entry
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: bar.layout.hole.bottom + VitrailTokens.gap("xl")
                        width: Math.min(parent.width * visualiser.stripWidth, VitrailTokens.visualiser.maxWidth)
                        height: shell.prefNumber("visualiserHeight", VitrailTokens.ranges.visualiserHeight.value)
                        variant: shell.visualiserVariant
                        values: shell.visualiserValues
                        tint: VitrailTokens.color("primary")
                        opacityLevel: VitrailTokens.opacity
                    }

                    // Placed desktop audio visualizer: shares the WlrLayer.Background
                    // wallpaper window so it sits above the wallpaper and strictly
                    // below every WlrLayer.Bottom widget in DesktopLayer.qml.
                    DesktopVisualizer {
                        id: desktopVisualizer

                        readonly property var entry: monitor.placedVisualizer
                        readonly property var edgeInset: bar.layout.dock
                        readonly property string entryPlacement: desktopVisualizer.entry && desktopVisualizer.entry.placement
                                                                 ? String(desktopVisualizer.entry.placement) : "free"
                        readonly property bool edgeMode: desktopVisualizer.entryPlacement !== ""
                                                         && desktopVisualizer.entryPlacement !== "free"
                        readonly property int visW: desktopVisualizer.edgeMode
                                                    ? (desktopVisualizer.edgeInset
                                                       ? Math.max(1, parent.width - Math.round(desktopVisualizer.edgeInset.left) - Math.round(desktopVisualizer.edgeInset.right))
                                                       : parent.width)
                                                    : (desktopVisualizer.entry && desktopVisualizer.entry.w > 0
                                                       ? desktopVisualizer.entry.w
                                                       : Math.round(520 * (desktopVisualizer.entry && desktopVisualizer.entry.scale > 0 ? desktopVisualizer.entry.scale : 1)))
                        readonly property int visH: desktopVisualizer.edgeMode
                                                    ? (desktopVisualizer.edgeInset
                                                       ? Math.max(1, parent.height - Math.round(desktopVisualizer.edgeInset.top) - Math.round(desktopVisualizer.edgeInset.bottom))
                                                       : parent.height)
                                                    : (desktopVisualizer.entry && desktopVisualizer.entry.h > 0
                                                       ? desktopVisualizer.entry.h
                                                       : Math.round((desktopVisualizer.entry && desktopVisualizer.entry.style === "circle" ? 260 : 140)
                                                                    * (desktopVisualizer.entry && desktopVisualizer.entry.scale > 0 ? desktopVisualizer.entry.scale : 1)))
                        readonly property int marginX: desktopVisualizer.edgeMode
                                                       ? (desktopVisualizer.edgeInset ? Math.round(desktopVisualizer.edgeInset.left) : 0)
                                                       : (desktopVisualizer.entry
                                                          ? Math.max(0, Math.min(parent.width - desktopVisualizer.visW,
                                                                                 Math.round(desktopVisualizer.entry.x * parent.width)))
                                                          : 0)
                        readonly property int marginY: desktopVisualizer.edgeMode
                                                       ? (desktopVisualizer.edgeInset ? Math.round(desktopVisualizer.edgeInset.top) : 0)
                                                       : (desktopVisualizer.entry
                                                          ? Math.max(0, Math.min(parent.height - desktopVisualizer.visH,
                                                                                 Math.round(desktopVisualizer.entry.y * parent.height)))
                                                          : 0)

                        visible: desktopVisualizer.entry !== null && !monitor.hiddenFullscreen && !shell.editMode && !monitor.visualizerFusedInFrame
                        x: desktopVisualizer.marginX
                        y: desktopVisualizer.marginY
                        width: desktopVisualizer.visW
                        height: desktopVisualizer.visH
                        values: shell.visualiserValues
                        audioPlaying: shell.audioPlaying
                        size: desktopVisualizer.entry ? desktopVisualizer.entry.size : "md"
                        variant: desktopVisualizer.entry ? desktopVisualizer.entry.style : ""
                        placement: desktopVisualizer.entryPlacement
                        colorMode: desktopVisualizer.entry && desktopVisualizer.entry.colorMode
                                   ? String(desktopVisualizer.entry.colorMode) : ""
                        edgeThickness: desktopVisualizer.entry && desktopVisualizer.entry.h > 0
                                       ? Math.max(36, Math.min(400, desktopVisualizer.entry.h)) : 110
                        cornerRadius: bar.layout.radius
                        bgOpacity: desktopVisualizer.entry && desktopVisualizer.entry.bgOpacity !== undefined
                                   && desktopVisualizer.entry.bgOpacity >= 0
                                   ? desktopVisualizer.entry.bgOpacity : 1.0
                        angle: desktopVisualizer.entry && desktopVisualizer.entry.rotation !== undefined
                               ? desktopVisualizer.entry.rotation : 0
                        adaptiveTint: !desktopVisualizer.entry || desktopVisualizer.entry.adaptiveTint !== false
                        accentTint: shell.visualizerAccentTint
                        hideOnSilence: !desktopVisualizer.entry || desktopVisualizer.entry.hideOnSilence !== false
                        strings: shell.strings
                    }
                }

                // The desktop's widgets, each a small background window at its
                // point (bar.ini `desktopLayout`, bar → Editor → Desktop). They
                // leave with the bar and frame under a fullscreen window.
                DesktopLayer {
                    screen: monitor.modelData
                    monitor: monitor.modelData.name
                    layoutText: shell.prefs.desktopLayout || ""
                    // The editor shows the desktop of every monitor on every
                    // screen, so the real widgets step aside everywhere.
                    hiddenFullscreen: monitor.hiddenFullscreen || shell.editMode
                    sync: shell.prefBool("desktopSync", true)
                    strings: shell.strings
                    language: shell.prefs.language || "en"
                    clockFormat: shell.prefs.clockFormat || "24h"
                    clockAmPm: shell.prefBool("clockAmPm", true)
                    dateFormat: shell.prefs.dateFormat || "long"
                    dateFormatCustom: shell.prefs.dateFormatCustom || ""
                    clockWidgetStyle: shell.prefs.clockWidgetStyle || "full"
                    clockAnalogBg: shell.prefs.clockAnalogBg || "circle"
                    clockAnalogHands: shell.prefs.clockAnalogHands || "classic"
                    clockBgOpacity: shell.prefNumber("clockBgOpacity", 1)
                    clockAnalogMargin: shell.prefNumber("clockAnalogMargin", 0.5)
                    clockShowDate: shell.prefBool("clockShowDate", true)
                    clockShowSeconds: shell.prefBool("clockShowSeconds", true)
                    clockFont: shell.prefs.clockFont || ""
                    clockWeight: shell.prefs.clockWeight || ""
                    clockItalic: shell.prefBool("clockItalic", false)
                    weather: desktopData.weather
                    resources: Resources.ready(resourcesSampler.snapshot) ? resourcesSampler.snapshot : desktopData.resources
                    resourcesHistory: resourcesSampler.history
                    resourcesUnits: shell.prefs.resourcesUnits || "auto"
                    netusageUnits: shell.prefs.netusageUnits || "auto"
                    timerEngine: focusTimers
                    calendarEvents: shell.calendarEvents
                    calendarOptions: shell.calendarOptions
                    mediaPlayer: shell.mprisPlayer
                    mediaPlayers: shell.mprisPlayers
                    mediaIndex: shell.mprisIndex
                    mediaStyle: shell.prefs.mediaStyle || "disc"
                    mediaOptions: shell.mediaOptions
                    wifiOn: shell.wifiOn
                    bluetoothOn: shell.bluetoothOn
                    bluetoothPresent: shell.bluetoothPresent
                    micMuted: shell.micMuted
                    airplaneOn: shell.airplaneOn
                    dnd: shell.dnd
                    caffeineOn: shell.caffeineOn
                    darkOn: VitrailTokens.dark
                    vpnOn: shell.vpnActive
                    modeActive: shell.activeModeId !== ""
                    activeModeName: shell.activeMode ? ModesUI.labelOf(shell.activeMode, shell.t) : ""
                    systemModes: shell.systemModesList
                    activeMode: shell.activeMode
                    activeModeId: shell.activeModeId
                    activeModeReason: shell.activeModeReason
                    manualModeId: String(shell.prefs.activeModeManual || "")
                    notes: shell.notes
                    dailyHabits: shell.dailyHabits
                    countdownEvents: shell.countdownEvents
                    worldClockCities: shell.worldClockCities
                    worldClockOffsets: shell.worldClockOffsets
                    mainBattery: shell.mainBatteryInfo
                    peripheralsSnapshot: peripheralsData.snapshot
                    peripheralsHide: shell.prefs.peripheralsHide || ""
                    peripheralsLow: shell.prefNumber("peripheralsLow", VitrailTokens.ranges.peripheralLow.value)
                    healthSnapshot: healthData.snapshot
                    healthFailed: shell.barFailedIds
                    updatesSnapshot: updatesData.snapshot
                    disksSnapshot: disksData.snapshot
                    disksIgnore: shell.prefs.disksIgnore || ""
                    marketSnapshot: marketData.snapshot
                    marketSymbols: String(shell.prefs.marketSymbols || "")
                    marketCurrency: String(shell.prefs.marketCurrency || "eur")
                    containersSnapshot: containersData.snapshot
                    containersPinned: shell.prefs.containersPinned || ""
                    shortcutsText: shell.desktopShortcuts
                    shortcutIcons: shell.desktopShortcutIcons
                    availableApps: shell.installedApps
                    userName: shell.userName
                    imageSource: shell.wallpaperFor(monitor.modelData.name)
                    imageFolderCache: shell.imageFolderCache
                    onPlayerChosen: function (index) { shell.mprisIndex = index }
                    onFocusPlayerRequested: function (entry, ident) { shell.focusMediaPlayer(entry, ident) }
                    onQuickToggled: function (key) { shell.toggleQuick(key) }
                    onNoteAdded: function (note) {
                        shell.notes = Notes.add(shell.notes, note)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onNoteRemoved: function (index) {
                        shell.notes = Notes.remove(shell.notes, index)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onNoteToggled: function (index) {
                        shell.notes = Notes.toggleDone(shell.notes, index)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onCompletedCleared: {
                        shell.notes = Notes.clearCompleted(shell.notes)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onCalendarOpenAppRequested: shell.openCalendarApp()
                    onCalendarSyncRequested: shell.refreshCalendar(true)
                    onModeToggled: function (id) {
                        var cur = String(shell.prefs.activeModeManual || "")
                        shell.setPref("activeModeManual", cur === id ? "" : id)
                    }
                    onModeClearManualRequested: shell.setPref("activeModeManual", "")
                    onHabitToggled: function (id) {
                        var list = GreetingJS.parseHabits(shell.dailyHabits)
                        var next = GreetingJS.toggleToday(list, id, GreetingJS.isoDate(new Date()))
                        shell.dailyHabits = GreetingJS.serializeHabits(next)
                        shell.setPref("dailyHabits", shell.dailyHabits)
                    }
                    onHabitAdded: function (label, icon) {
                        var list = GreetingJS.parseHabits(shell.dailyHabits)
                        var next = GreetingJS.addHabit(list, label, icon)
                        shell.dailyHabits = GreetingJS.serializeHabits(next)
                        shell.setPref("dailyHabits", shell.dailyHabits)
                    }
                    onHabitRemoved: function (id) {
                        var list = GreetingJS.parseHabits(shell.dailyHabits)
                        var next = GreetingJS.removeHabit(list, id)
                        shell.dailyHabits = GreetingJS.serializeHabits(next)
                        shell.setPref("dailyHabits", shell.dailyHabits)
                    }
                    onCountdownAdded: function (title, target, icon, alarm) {
                        var list = CountdownJS.parseEvents(shell.countdownEvents)
                        var next = CountdownJS.addEvent(list, title, target, icon, new Date(), alarm, true)
                        shell.countdownEvents = CountdownJS.serializeEvents(next)
                        shell.setPref("countdownEvents", shell.countdownEvents)
                    }
                    onCountdownRemoved: function (id) {
                        var list = CountdownJS.parseEvents(shell.countdownEvents)
                        var next = CountdownJS.removeEvent(list, id)
                        shell.countdownEvents = CountdownJS.serializeEvents(next)
                        shell.setPref("countdownEvents", shell.countdownEvents)
                    }
                    onWorldClockCityAdded: function (tz, label) {
                        var list = WorldClockJS.parseCities(shell.worldClockCities)
                        var next = WorldClockJS.addCity(list, tz, label)
                        shell.worldClockCities = WorldClockJS.serializeCities(next)
                        shell.setPref("worldClockCities", shell.worldClockCities)
                    }
                    onWorldClockCityRemoved: function (tz) {
                        var list = WorldClockJS.parseCities(shell.worldClockCities)
                        var next = WorldClockJS.removeCity(list, tz)
                        shell.worldClockCities = WorldClockJS.serializeCities(next)
                        shell.setPref("worldClockCities", shell.worldClockCities)
                    }
                    onHealthRefreshRequested: {
                        healthData.refresh()
                        updatesData.refresh()
                    }
                    onDiskOpenRequested: function (mountpoint) { shell.disksAct(["open", mountpoint]) }
                    onDiskMountRequested: function (device) { shell.disksAct(["mount", device]) }
                    onDiskUnmountRequested: function (device) { shell.disksAct(["unmount", device]) }
                    onDiskEjectRequested: function (device) { shell.disksAct(["eject", device]) }
                    onDisksRefreshRequested: disksData.refresh()
                    onMarketRefreshRequested: marketData.refresh()
                    onMarketCurrencyRequested: function (code) { shell.setPref("marketCurrency", code) }
                    onContainerActionRequested: function (action, id) { shell.containersAct(action, id) }
                    onContainersRefreshRequested: containersData.refresh()
                    onShortcutLaunched: function (kind, target, label) { shell.launchDesktopShortcut(kind, target, label, monitor.modelData) }
                    onShortcutAdded: function (kind, label, target, icon) {
                        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                        var next = ShortcutsJS.addItem(list, kind, label, target, icon)
                        shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                        shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                    }
                    onShortcutRemoved: function (id) {
                        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                        var next = ShortcutsJS.removeItem(list, id)
                        shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                        shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                    }
                    onShortcutMoved: function (fromIndex, toIndex) {
                        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                        var next = ShortcutsJS.moveItem(list, fromIndex, toIndex)
                        shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                        shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                    }
                    onShortcutPickFolderRequested: {
                        if (liveShortcutFolderProc.running)
                            return
                        liveShortcutFolderProc.command = [
                            "python3", "-m", "vitrail.files", "pick-folder",
                            shell.t("shortcuts.widget.pickFolderTitle"), ""
                        ]
                        liveShortcutFolderProc.running = true
                    }
                    onUpdatesRunRequested: function (commands) {
                        if (!commands || !(commands.length > 0))
                            return
                        if (typeof commands[0] === "string") {
                            var single = []
                            for (var k = 0; k < commands.length; k++)
                                single.push(String(commands[k]))
                            shell.runUpdates(single)
                            return
                        }
                        var parts = []
                        for (var i = 0; i < commands.length; i++) {
                            var argv = commands[i]
                            if (argv && typeof argv === "object" && argv.length > 0) {
                                var words = []
                                for (var j = 0; j < argv.length; j++)
                                    words.push(Commands.quote(String(argv[j])))
                                parts.push(words.join(" "))
                            }
                        }
                        if (parts.length > 0)
                            shell.runUpdates(parts.join(" && "))
                    }
                }

                // The frame, the bar and the panel: a transparent full-screen
                // layer that only takes input on the bar and the open panel.
                PanelWindow {
                    id: barWindow

                    screen: monitor.modelData
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-bar"
                    WlrLayershell.layer: WlrLayer.Top
                    mask: Region {
                        // With a popup open the window takes the rest of the
                        // screen too, so a click outside the popup lands here
                        // (and closes it) instead of on the app below. The
                        // popup card is an Overlay above, and the bar's own
                        // buttons are above this click area.
                        item: shell.popupOpen || (bar.showBar && !bar.islands) ? bar : null

                        Region { item: bar.startMask }
                        Region { item: bar.centerMask }
                        Region { item: bar.endMask }
                        Region { item: bar.panelArea }
                    }

                    // A click anywhere but the popup card (or a bar button,
                    // which is above this area) closes the popup. This is the
                    // outside-close that does not wait for a focus change: the
                    // bar background, another monitor and the desktop all land
                    // here while a popup is open.
                    MouseArea {
                        anchors.fill: parent
                        enabled: shell.popupOpen
                        acceptedButtons: Qt.AllButtons
                        onClicked: shell.closePopup()
                    }

                    // Caffeine: one inhibitor on the primary bar surface, and
                    // it exists only while the element is on (Quickshell's
                    // LazyLoader creates and drops the IdleInhibitor).
                    LazyLoader {
                        id: caffeineInhibitor

                        active: shell.caffeineOn && monitor.modelData === shell.primaryScreen
                        Component {
                            IdleInhibitor {
                                window: barWindow
                                enabled: true
                            }
                        }
                    }

                    Binding {
                        target: shell
                        property: "caffeineInhibiting"
                        value: caffeineInhibitor.item !== null && caffeineInhibitor.item !== undefined
                               && caffeineInhibitor.item.enabled
                        when: monitor.modelData === shell.primaryScreen
                        restoreMode: Binding.RestoreNone
                    }

                    VitrailBar {
                        id: bar

                        // The global bar, with this output's edge and style
                        // (bar.ini `barMonitors`); the thickness stays global.
                        readonly property var barLayout: monitor.barPosition
                        // What this monitor draws, in which order (bar.ini
                        // `barLayout`, bar → Editor).
                        readonly property var startEntries: Layouts.entries(monitor.barDocument.order.start,
                                                                            monitor.barDocument.hidden, "bar",
                                                                            monitor.barDocument.chips)
                        readonly property var centerEntries: Layouts.entries(monitor.barDocument.order.center,
                                                                             monitor.barDocument.hidden, "bar",
                                                                             monitor.barDocument.chips)
                        readonly property var endEntries: Layouts.entries(monitor.barDocument.order.end,
                                                                          monitor.barDocument.hidden, "bar",
                                                                          monitor.barDocument.chips)

                        anchors.fill: parent
                        edge: bar.barLayout.edge
                        variant: bar.barLayout.style
                        frameVariant: shell.prefs.frameStyle || ""
                        density: monitor.barDocument.density
                        // A fullscreen window takes the bar with it (the
                        // editor's switch, on by default); the editor takes it
                        // too, while its window stays alive for the OSD.
                        showBar: DesktopPolicy.barDrawn(monitor.hiddenFullscreen, shell.editMode)
                                 && (shell.prefs.barScreens === "all"
                                     || monitor.modelData === shell.primaryScreen)
                        visible: DesktopPolicy.barWindowAlive()
                        opacityLevel: shell.barOpacity
                        popup: Qt.rect(popupCard.x, popupCard.y, popupCard.width, popupCard.height)
                        popupLook: popupLiquid.shown && popupCard.docked ? popupLiquid.look : null
                        popupOrigin: shell.popupAnchor
                        popupLag: popupCard.lag
                        visualiser: monitor.frameVisualiser
                        // Docked, the notification stack, the OSD and the notification panel are tabs of the frame too.
                        tabs: (dockLayer.frameTab ? [dockLayer.frameTab] : [])
                              .concat(stackHolder.docked && stackLiquid.shown && stackHolder.height > 0
                              ? [{ edge: stackHolder.edge, reveal: stackLiquid.look.reveal,
                                   swell: stackLiquid.look.swell,
                                   // Out of the edge it hangs from, from a drop;
                                   // out of the side, the whole side (like the panel).
                                   rect: stackHolder.edge === stackHolder.place.edge
                                         ? Frame.liquidRect(Qt.rect(stackHolder.x, stackHolder.y, stackHolder.width, stackHolder.height),
                                                            stackHolder.edge, stackHolder.origin,
                                                            stackLiquid.look.spread, 0, 0)
                                         : Qt.rect(stackHolder.x, stackHolder.y, stackHolder.width, stackHolder.height) }]
                              : []).concat(osd.tabs).concat(notificationLayer.tabs)

                        // Where the pointer is while it is on the bar: over an
                        // app there is no event, and that is what makes it
                        // "outside" the popup. Over the button that opened the
                        // popup it still counts as inside.
                        HoverHandler {
                            id: barHover

                            function notePoint() {
                                shell.barPointerScreen = monitor.modelData
                                shell.barPointerAt = barHover.parent.mapToItem(null, barHover.point.position.x,
                                                                               barHover.point.position.y)
                            }

                            onPointChanged: if (hovered) notePoint()
                            onHoveredChanged: {
                                if (hovered) {
                                    notePoint()
                                } else if (shell.barPointerScreen === monitor.modelData) {
                                    shell.barPointerScreen = null
                                    if (shell.popupOpen)
                                        popupLeave.restart()
                                }
                            }
                        }

                        // The launcher, the notification bell, and whatever the
                        // layout document puts here. Each group draws its
                        // elements in the document's order; a run of connection
                        // buttons shares one pill.
                        start: Item {
                            implicitWidth: startGrid.implicitWidth
                            implicitHeight: startGrid.implicitHeight

                            GridLayout {
                                id: startGrid

                                flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                                rowSpacing: bar.gap
                                columnSpacing: bar.gap

                                Repeater {
                                    model: bar.startEntries

                                    delegate: BarEntry {
                                        id: startEntry

                                        required property var modelData

                                        vertical: bar.vertical
                                        contentVisible: monitor.entryVisible(startEntry.modelData)
                                        sourceComponent: monitor.entryComponent(startEntry.modelData)
                                        onFailedChanged: shell.noteBarFailure(startEntry.modelData, startEntry.failed)
                                        Component.onDestruction: {
                                            if (startEntry.failed)
                                                shell.noteBarFailure(startEntry.modelData, false)
                                            monitor.unregister(startEntry.modelData.id)
                                        }
                                        onLoaded: {
                                            if (startEntry.modelData.chip !== undefined)
                                                item.ids = startEntry.modelData.ids
                                            else
                                                monitor.register(startEntry.modelData.id, item)
                                        }
                                    }
                                }
                            }
                        }

                        center: Item {
                            implicitWidth: centerGrid.implicitWidth
                            implicitHeight: centerGrid.implicitHeight

                            GridLayout {
                                id: centerGrid

                                flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                                rowSpacing: bar.gap
                                columnSpacing: bar.gap

                                Repeater {
                                    model: bar.centerEntries

                                    delegate: BarEntry {
                                        id: centerEntry

                                        required property var modelData

                                        vertical: bar.vertical
                                        contentVisible: monitor.entryVisible(centerEntry.modelData)
                                        sourceComponent: monitor.entryComponent(centerEntry.modelData)
                                        onFailedChanged: shell.noteBarFailure(centerEntry.modelData, centerEntry.failed)
                                        Component.onDestruction: {
                                            if (centerEntry.failed)
                                                shell.noteBarFailure(centerEntry.modelData, false)
                                            monitor.unregister(centerEntry.modelData.id)
                                        }
                                        onLoaded: {
                                            if (centerEntry.modelData.chip !== undefined)
                                                item.ids = centerEntry.modelData.ids
                                            else
                                                monitor.register(centerEntry.modelData.id, item)
                                        }
                                    }
                                }
                            }
                        }

                        end: Item {
                            implicitWidth: endGrid.implicitWidth
                            implicitHeight: endGrid.implicitHeight

                            GridLayout {
                                id: endGrid

                                flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                                rowSpacing: bar.gapOf("xs")
                                columnSpacing: bar.gapOf("xs")

                                Repeater {
                                    model: bar.endEntries

                                    delegate: BarEntry {
                                        id: endEntry

                                        required property var modelData

                                        Layout.alignment: Qt.AlignHCenter
                                        vertical: bar.vertical
                                        contentVisible: monitor.entryVisible(endEntry.modelData)
                                        sourceComponent: monitor.entryComponent(endEntry.modelData)
                                        onFailedChanged: shell.noteBarFailure(endEntry.modelData, endEntry.failed)
                                        Component.onDestruction: {
                                            if (endEntry.failed)
                                                shell.noteBarFailure(endEntry.modelData, false)
                                            monitor.unregister(endEntry.modelData.id)
                                        }
                                        onLoaded: {
                                            if (endEntry.modelData.chip !== undefined)
                                                item.ids = endEntry.modelData.ids
                                            else
                                                monitor.register(endEntry.modelData.id, item)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // The dock of this monitor. It follows the bar into a
                // fullscreen window and the editor, and takes no space unless
                // it is attached, visible and switched on.
                DockLayer {
                    id: dockLayer

                    screen: monitor.modelData
                    enabled: shell.prefBool("dockEnabled", false)
                    hidden: monitor.hiddenFullscreen || shell.editMode
                    edge: shell.prefs.dockEdge || "bottom"
                    autohide: shell.prefBool("dockAutohide", false)
                    attached: shell.prefBool("dockAttached", true)
                    // A docked bar owns a frame around the screen: the dock on
                    // any edge becomes one more tab of that frame.
                    framed: bar.style.docked
                    magnify: DockJS.magnifyStyle(shell.prefs.dockMagnify)
                    magnifyRange: shell.prefNumber("dockMagnifyRange",
                                                      VitrailTokens.ranges.dockMagnifyRange.value)
                    magnifyScale: shell.prefNumber("dockMagnifyScale",
                                                   VitrailTokens.ranges.dockMagnifyScale.value)
                    pinned: shell.dockPinnedList
                    windows: shell.dockWindows
                    widgets: DockJS.parseWidgets(shell.prefs.dockWidgets || "[]")
                    alerts: shell.notificationAlerts
                    openOrder: shell.dockOpenOrder
                    notify: shell.prefBool("dockNotify", true)
                    menuOpen: shell.dockMenuOpen && shell.dockMenuScreen === monitor.modelData
                    language: shell.prefs.language || "en"
                    clock: shell.clockConfig
                    strings: shell.strings
                    opacityLevel: shell.barOpacity
                    // The dock wears the launcher's icons: the window class is
                    // matched to its desktop entry and the entry's icon wins,
                    // the same resolution the workspace pills use.
                    iconProvider: function (name) {
                        if (String(name || "") === "")
                            return ""
                        var icon = Workspaces.iconFor(DesktopEntries.applications.values, name)
                        return icon === "" ? "" : Quickshell.iconPath(icon, true)
                    }
                    onLaunchRequested: function (app, rect) { shell.launchDockApp(app, rect, monitor.modelData) }
                    onFocusRequested: function (app) { shell.focusDockApp(app) }
                    onContextMenuRequested: function (app, rect) { shell.openDockMenu(app, rect, monitor.modelData) }
                    onReordered: function (text) { shell.setDockPinned(text) }
                    onOpenReordered: function (order) { shell.dockOpenOrder = order }
                    onHovered: function (item, on) { tooltips.hover(item, on) }
                }

                DockMenuLayer {
                    output: monitor.modelData
                    open: shell.dockMenuOpen && shell.dockMenuScreen === monitor.modelData
                    dismissOnly: shell.dockMenuOpen && shell.dockMenuScreen !== monitor.modelData
                    edge: shell.prefs.dockEdge || "bottom"
                    anchorRect: shell.dockMenuRect
                    app: shell.dockMenuApp
                    canLaunch: shell.desktopEntryForDockApp(shell.dockMenuApp) !== null
                    iconSource: {
                        if (!shell.dockMenuApp)
                            return ""
                        var name = shell.dockMenuApp.icon || shell.dockMenuApp.desktop || shell.dockMenuApp.id || ""
                        if (String(name) === "")
                            return ""
                        var icon = Workspaces.iconFor(DesktopEntries.applications.values, String(name))
                        return icon === "" ? "" : Quickshell.iconPath(icon, true)
                    }
                    activeWorkspace: monitor.hyprMonitor && monitor.hyprMonitor.activeWorkspace
                                     ? Number(monitor.hyprMonitor.activeWorkspace.id) || (shell.activeWorkspaceId || 1)
                                     : (shell.activeWorkspaceId || 1)
                    maxWorkspaces: shell.prefNumber("workspacesMax",
                                                    VitrailTokens.ranges.workspacesMax.value)
                    workspaces: shell.workspaceEntries
                    numerals: shell.prefs.workspacesNumerals || "arabic"
                    strings: shell.strings
                    onOpenRequested: function (app) {
                        var rect = shell.dockMenuRect
                        shell.closeDockMenu()
                        shell.launchDockApp(app, rect, monitor.modelData)
                    }
                    onFocusRequested: function (app) {
                        shell.closeDockMenu()
                        shell.focusDockApp(app)
                    }
                    onOpenToWorkspaceRequested: function (app, workspaceId) {
                        var rect = shell.dockMenuRect
                        shell.closeDockMenu()
                        shell.openDockAppOnWorkspace(app, workspaceId, rect, monitor.modelData)
                    }
                    onTogglePinRequested: function (app) {
                        shell.closeDockMenu()
                        shell.toggleDockAppPin(app)
                    }
                    onCloseRequested: function (app) {
                        shell.closeDockMenu()
                        shell.closeDockApp(app)
                    }
                    onEditDockRequested: shell.startDesktopEdit(monitor.modelData, "desktop")
                    onMoveWidgetRequested: function (id, pos) {
                        shell.closeDockMenu()
                        shell.setDockWidgetPosition(id, pos)
                    }
                    onRemoveWidgetRequested: function (id) {
                        shell.closeDockMenu()
                        shell.removeDockWidget(id)
                    }
                    onDismissed: shell.closeDockMenu()
                }

                // The in-place editor: an overlay above the bar, under the
                // OSD (created next), so the volume OSD keeps working while
                // the desktop is being edited.
                DesktopEditLayer {
                    id: desktopEditLayer

                    screen: monitor.modelData
                    // The monitor that started the edit shows it. The others
                    // carry it only while the desktop is the document being
                    // edited there (sync off): bar, dock and panel are global,
                    // so one screen is enough for them.
                    requested: shell.editMode
                    initiating: shell.editScreen === monitor.modelData
                    desktopShared: shell.prefBool("desktopSync", true)
                    tab: shell.editTab
                    onTabPicked: shell.editTab = key
                    focused: shell.editScreen === monitor.modelData
                    monitorName: shell.editScreen ? shell.editScreen.name : monitor.modelData.name
                    screenMonitor: monitor.modelData.name
                    layoutText: shell.desktopEditLayout
                    strings: shell.strings
                    screenWidth: monitor.modelData.width
                    screenHeight: monitor.modelData.height
                    barLayout: shell.barEditLayout
                    panelLayout: shell.panelEditLayout
                    positions: shell.barMonitorsEditLayout
                    desktopSync: shell.prefBool("desktopSync", true)
                    monitors: Quickshell.screens.map(function (screen) {
                        return { name: screen.name }
                    })
                    // The preview wears this monitor's own bar: its element
                    // components and its visibility rule, live.
                    componentFor: function (id) { return monitor.widgetComponent(id) }
                    entryVisible: function (entry) { return monitor.entryVisible(entry) }
                    prefs: shell.editorPrefs
                    cacheDir: shell.cacheDir
                    element: shell.editElement
                    wallpaperPath: WallpaperMonitors.of(shell.prefs.wallpaperMonitors || "", monitor.modelData.name).wallpaper
                                   || shell.activeWallpaperPath()
                    imageFolderCache: shell.imageFolderCache
                    onPhotoPathScanRequested: function (path) { shell.scanImageFolder(path) }
                    lockscreenLayout: shell.lockscreenEditLayout
                    aodLayout: shell.aodEditLayout
                    surface: shell.editSurface
                    onSurfacePicked: function (key) { shell.editSurface = key }
                    busy: shell.editBusy
                    barOpacity: shell.barOpacity
                    resourcesData: Resources.ready(resourcesSampler.snapshot) ? resourcesSampler.snapshot : desktopData.resources
                    resourcesHistory: resourcesSampler.history
                    resourcesUnits: shell.prefs.resourcesUnits || "auto"
                    netusageUnits: shell.prefs.netusageUnits || "auto"
                    vpnOn: shell.vpnActive
                    networkKind: shell.lockNetworkKind
                    privacySnapshot: privacyData.snapshot
                    timerEngine: focusTimers
                    recording: shell.recording
                    recordStarted: shell.recordStarted
                    downloadsSnapshot: downloadsData.snapshot
                    calendarEvents: shell.calendarEvents
                    calendarOptions: shell.calendarOptions
                    onCalendarOpenAppRequested: shell.openCalendarApp()
                    onCalendarSyncRequested: shell.refreshCalendar(true)
                    mediaPlayer: shell.mprisPlayer
                    mediaOptions: shell.mediaOptions
                    notesText: shell.notes
                    dailyHabits: shell.dailyHabits
                    countdownEvents: shell.countdownEvents
                    worldClockCities: shell.worldClockCities
                    worldClockOffsets: shell.worldClockOffsets
                    mainBattery: shell.mainBatteryInfo
                    peripheralsSnapshot: peripheralsData.snapshot
                    peripheralsHide: shell.prefs.peripheralsHide || ""
                    peripheralsLow: shell.prefNumber("peripheralsLow", VitrailTokens.ranges.peripheralLow.value)
                    healthSnapshot: healthData.snapshot
                    healthFailed: shell.barFailedIds
                    updatesSnapshot: updatesData.snapshot
                    disksSnapshot: disksData.snapshot
                    disksIgnore: shell.prefs.disksIgnore || ""
                    marketSnapshot: marketData.snapshot
                    marketSymbols: String(shell.prefs.marketSymbols || "")
                    marketCurrency: String(shell.prefs.marketCurrency || "eur")
                    containersSnapshot: containersData.snapshot
                    containersPinned: shell.prefs.containersPinned || ""
                    shortcutsText: shell.desktopShortcuts
                    shortcutIcons: shell.desktopShortcutIcons
                    availableApps: shell.installedApps
                    visualiserValues: shell.visualiserValues
                    audioPlaying: shell.audioPlaying
                    visualizerAccentTint: shell.visualizerAccentTint
                    userName: shell.userName
                    systemAvatarPath: shell.systemAvatarPath
                    systemModes: shell.systemModesList
                    activeMode: shell.activeMode
                    activeModeId: shell.activeModeId
                    activeModeReason: shell.activeModeReason
                    manualModeId: String(shell.prefs.activeModeManual || "")
                    iconProvider: function (app) {
                        var icon = app && app.icon ? app.icon : ""
                        return icon === "" ? "" : (/^(\/|file:|qrc:)/.test(icon) ? icon : Quickshell.iconPath(icon, true))
                    }
                    onWallpaperPicked: function (path) {
                        shell.beginHeavyEdit()
                        for (var i = 0; i < StudioSession.WALLPAPER_KEYS.length; i++)
                            shell.markEditKey(StudioSession.WALLPAPER_KEYS[i])
                        shell.pickWallpaper(path)
                    }
                    onLockscreenWallpaperPicked: function (path) {
                        shell.markEditKey("lockscreenWallpaper")
                        shell.setPref("lockscreenWallpaper", String(path))
                    }
                    onPresetApplied: function (values) {
                        shell.beginHeavyEdit()
                        if (values) {
                            var keys = Object.keys(values)
                            for (var i = 0; i < keys.length; i++)
                                shell.markEditKey(keys[i])
                        }
                        shell.applyLook(values)
                    }
                    bar: ({
                        edge: shell.prefs.barEdge || "left",
                        frameStyle: shell.prefs.frameStyle || "",
                        trayStyle: shell.prefs.trayStyle || "inline",
                        trayExpandSide: shell.prefs.trayExpandSide || "start",
                        batteryChip: shell.prefBool("barBatteryChip", true),
                        bluetoothChip: shell.prefBool("barBluetoothChip", true),
                        keyboard: shell.prefBool("barKeyboard", true),
                        dragReorder: shell.prefBool("barDragReorder", true),
                        style: shell.prefs.barStyle || "",
                        screens: shell.prefs.barScreens || "primary",
                        opacityFollow: shell.prefBool("barOpacityFollow", true),
                        opacity: shell.prefNumber("barOpacity",
                                                  VitrailTokens.ranges.opacity.value),
                        size: shell.prefNumber("barSize", VitrailTokens.ranges.bar.value)
                    })
                    dock: ({
                        enabled: shell.prefBool("dockEnabled", false),
                        edge: shell.prefs.dockEdge || "bottom",
                        autohide: shell.prefBool("dockAutohide", false),
                        attached: shell.prefBool("dockAttached", true),
                        magnify: DockJS.magnifyStyle(shell.prefs.dockMagnify),
                        magnifyRange: shell.prefNumber("dockMagnifyRange",
                                                        VitrailTokens.ranges.dockMagnifyRange.value),
                        magnifyScale: shell.prefNumber("dockMagnifyScale",
                                                       VitrailTokens.ranges.dockMagnifyScale.value),
                        pinned: shell.prefs.dockPinned || "[]",
                        widgets: shell.prefs.dockWidgets || "[]",
                        notify: shell.prefBool("dockNotify", true)
                    })
                    language: shell.prefs.language || "en"
                    clock: shell.clockConfig
                    onLayoutChanged: function (surface, text) {
                        if (surface === "bar") {
                            // Never persist a wiped document over a good one.
                            if (text === "" || text === "{}")
                                return
                            shell.barEditLayout = text
                            shell.markEditKey("barLayout")
                            shell.setPref("barLayout", text)
                        } else if (surface === "panel") {
                            shell.panelEditLayout = text
                            shell.markEditKey("panelLayout")
                            shell.setPref("panelLayout", text)
                        } else if (surface === "lockscreen") {
                            shell.lockscreenEditLayout = text
                            shell.markEditKey("lockscreenLayout")
                            shell.setPref("lockscreenLayout", text)
                        } else if (surface === "aod") {
                            shell.aodEditLayout = text
                            shell.markEditKey("aodLayout")
                            shell.setPref("aodLayout", text)
                        } else {
                            shell.desktopEditLayout = text
                            shell.markEditKey("desktopLayout")
                            shell.setPref("desktopLayout", text)
                        }
                    }
                    onPrefChanged: function (key, value) {
                        shell.markEditKey(key)
                        if (key === "barMonitors")
                            shell.barMonitorsEditLayout = String(value)
                        if (key === "appearance" || key === "colorScheme" || key === "colorContrast"
                                || key === "colorTheme" || key === "systemColor"
                                || key === "wallpaper" || key === "wallpaperLight"
                                || key === "surfaceStyle")
                            shell.beginHeavyEdit()
                        shell.setPref(key, String(value))
                    }
                    onFinished: shell.confirmDesktopEdit()
                    onCancelled: shell.cancelDesktopEdit()
                    onShortcutAdded: function (kind, label, target, icon) {
                        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                        var next = ShortcutsJS.addItem(list, kind, label, target, icon)
                        shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                        shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                    }
                    onShortcutRemoved: function (id) {
                        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                        var next = ShortcutsJS.removeItem(list, id)
                        shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                        shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                    }
                    onShortcutMoved: function (fromIndex, toIndex) {
                        var list = ShortcutsJS.parseItems(shell.desktopShortcuts)
                        var next = ShortcutsJS.moveItem(list, fromIndex, toIndex)
                        shell.desktopShortcuts = ShortcutsJS.serializeItems(next)
                        shell.setPref("desktopShortcuts", shell.desktopShortcuts)
                    }
                }

                // The desktop's right-click menu, above the editor it opens.
                DesktopMenuLayer {
                    output: monitor.modelData
                    open: shell.desktopMenuOpen && shell.desktopMenuScreen === monitor.modelData
                    dismissOnly: shell.desktopMenuOpen && shell.desktopMenuScreen !== monitor.modelData
                    anchorX: shell.desktopMenuX
                    anchorY: shell.desktopMenuY
                    strings: shell.strings
                    prefs: shell.prefs
                    cacheDir: shell.cacheDir
                    onEditRequested: shell.startDesktopEdit(monitor.modelData)
                    onDismissed: shell.closeDesktopMenu()
                    onPrefChanged: function (key, value) {
                        shell.setPref(key, String(value))
                    }
                    onWallpaperPicked: function (path) {
                        shell.closeDesktopMenu()
                        shell.pickWallpaper(path)
                    }
                    onPresetApplied: function (values) {
                        shell.closeDesktopMenu()
                        shell.applyLook(values)
                    }
                    onSettingsRequested: function (category, tab) {
                        shell.closeDesktopMenu()
                        shell.openSettingsAt(category, tab)
                    }
                }

                // Tooltips of the bar's elements: one host per monitor.
                TooltipLayer {
                    id: tooltips

                    screen: monitor.modelData
                    edge: bar.layout.edge
                    offset: bar.layout.face
                    opacityLevel: shell.barOpacity
                    popupOpen: shell.popupOpen || shell.launcherOpen || shell.sessionOpen
                               || shell.sessionAlertShown || shell.overviewOpen
                }

                // Volume, microphone and brightness, on the edge opposite the
                // notifications, at the same spot on every monitor.
                OsdLayer {
                    id: osd

                    screen: monitor.modelData
                    controller: osdController
                    layout: bar.layout
                    docked: bar.style.docked
                    edge: monitor.osdEdge
                    reference: shell.osdReference
                    focused: monitor.modelData === shell.focusedScreen
                    strings: shell.strings
                    opacityLevel: shell.barOpacity
                    keysEnabled: shell.prefBool("osdKeys", true)
                    keyTime: shell.prefNumber("osdKeyTime", VitrailTokens.ranges.osdKey.value)
                    hotZone: shell.prefNumber("osdHotZone", VitrailTokens.ranges.osdHot.value)
                    sliderSize: shell.prefs.osdSize || VitrailTokens.osd.size
                }

                // The settings window identifies every output on its own
                // screen (the selection itself is the canvas ring).
                MonitorEditLayer {
                    output: monitor.modelData
                    state: shell.monitorEdit
                    opacityLevel: shell.barOpacity
                }

                // Notifications: a full-height panel that opens from a hot
                // zone on its side, like the volume OSD. It never shows over a
                // fullscreen window; only the OSD may.
                NotificationLayer {
                    id: notificationLayer

                    screen: monitor.modelData
                    layout: bar.layout
                    docked: bar.style.docked
                    side: monitor.notificationSide
                    // Every monitor keeps its hot zone; only the pinned one draws the panel.
                    active: DesktopPolicy.notificationsAllowed(monitor.fullscreen, shell.editMode)
                    pinned: monitor.modelData === shell.notificationsScreen
                    open: shell.notificationsOpen
                    queue: toasts
                    strings: shell.strings
                    opacityLevel: shell.barOpacity
                    dnd: shell.dnd
                    notes: shell.notes
                    act: shell.notificationAction
                    snoozeEnabled: shell.snoozeEnabled
                    mutedApps: shell.prefs.notificationMuted || ""
                    stats: toasts.stats
                    mutedShown: shell.notificationsMutedShown
                    statsShown: shell.notificationsStatsShown
                    onMutedToggled: shell.toggleNotificationList("muted")
                    onStatsToggled: shell.toggleNotificationList("stats")
                    mediaPlayer: shell.mprisPlayer
                    wifiOn: shell.wifiOn
                    bluetoothOn: shell.bluetoothOn
                    bluetoothPresent: shell.bluetoothPresent
                    micMuted: shell.micMuted
                    airplaneOn: shell.airplaneOn
                    caffeineOn: shell.caffeineOn
                    darkOn: VitrailTokens.dark
                    vpnOn: shell.vpnActive
                    modeActive: shell.activeModeId !== ""
                    activeModeName: shell.activeMode ? ModesUI.labelOf(shell.activeMode, shell.t) : ""
                    onQuickToggled: function (key) { shell.toggleQuick(key) }
                    recording: shell.recording
                    onShotRequested: function (mode) { shell.openCapture(mode) }
                    onRecordRequested: shell.prefBool("captureRecordRegion", false)
                        ? shell.openCapture("record") : shell.toggleRecording()
                    mediaStyle: shell.prefs.mediaStyle || "disc"
                    mediaOptions: shell.mediaOptions
                    mediaPlayers: shell.mprisPlayers
                    mediaIndex: shell.mprisIndex
                    // The panel's widget order, visibility and per-widget
                    // size/style (bar.ini `panelLayout`, bar → Editor).
                    layoutText: shell.prefs.panelLayout || ""
                    onOpenRequested: shell.openNotifications(notificationLayer.screen)
                    onCloseRequested: shell.notificationsOpen = false
                    onFocusPlayerRequested: function (entry, ident) { shell.focusMediaPlayer(entry, ident) }
                    onDndToggled: {
                        shell.dnd = !shell.dnd
                        shell.setPref("notificationDnd", shell.dnd ? "true" : "false")
                        // A manual answer wins over the bell's hour.
                        shell.setPref("notificationMuteUntil", "0")
                    }
                    onSessionRequested: function (key) { shell.runSession(key, monitor.modelData) }
                    onNoteAdded: function (note) {
                        shell.notes = Notes.add(shell.notes, note)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onNoteRemoved: function (index) {
                        shell.notes = Notes.remove(shell.notes, index)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onNoteToggled: function (index) {
                        shell.notes = Notes.toggleDone(shell.notes, index)
                        shell.setPref("quickNotes", shell.notes)
                    }
                    onCompletedCleared: {
                        shell.notes = Notes.clearCompleted(shell.notes)
                        shell.setPref("quickNotes", shell.notes)
                    }
                }

                // Popup layer: one full-screen surface so the card can sit
                // exactly under the button that opened it and travel between
                // bar buttons without recreating a surface.
                PanelWindow {
                    id: popupLayer

                    screen: monitor.modelData
                    // Stays up while the popup closes.
                    visible: popupLiquid.shown
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-popup"
                    WlrLayershell.layer: WlrLayer.Overlay
                    // The launcher is typed into, so it takes the keyboard when it
                    // opens: exclusive for a beat (the only way to be focused
                    // without a click), then on demand. An exclusive layer keeps
                    // the pointer and the focus to itself, so no bar button could be
                    // hovered and no window clicked while it is open; on demand it
                    // keeps the keyboard until another window takes the focus.
                    // The on-screen keyboard is a separate floating window
                    // (KeyboardWindow) and never takes this layer's keyboard.
                    readonly property bool wantsKeyboard: popupLiquid.open
                    property bool grabbing: false
                    // The tray app under the pointer in the tray popup, and its icon.
                    property var trayTip: null
                    property Item trayCell: null
                    // The icon whose menu is open, which the menu card centres on.
                    property Item menuCell: null
                    onWantsKeyboardChanged: {
                        popupLayer.grabbing = popupLayer.wantsKeyboard
                        if (popupLayer.wantsKeyboard)
                            keyboardGrab.restart()
                    }
                    WlrLayershell.keyboardFocus: !popupLayer.wantsKeyboard ? WlrKeyboardFocus.None
                                                 : popupLayer.grabbing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

                    // Where the pointer is while it is on the popup: the card
                    // and the tray app's menu (the layer's mask), children
                    // included. A handler above them sees every move.
                    HoverHandler {
                        id: popupHover

                        function notePoint() {
                            shell.popupPointerScreen = monitor.modelData
                            shell.popupPointerAt = popupHover.parent.mapToItem(null, popupHover.point.position.x,
                                                                               popupHover.point.position.y)
                        }

                        onPointChanged: if (hovered) notePoint()
                        onHoveredChanged: {
                            if (hovered) {
                                notePoint()
                            } else if (shell.popupPointerScreen === monitor.modelData) {
                                shell.popupPointerScreen = null
                                if (shell.popupOpen)
                                    popupLeave.restart()
                            }
                        }
                    }

                    // A popup left alone closes itself, unless the pointer is
                    // still reading it.
                    Timer {
                        id: popupIdle

                        interval: 10000
                        running: shell.popupOpen
                        onTriggered: {
                            if (shell.pointerInsidePopup())
                                popupIdle.restart()
                            else
                                shell.closePopup()
                        }
                    }

                    Timer {
                        id: keyboardGrab

                        interval: 150
                        onTriggered: popupLayer.grabbing = false
                    }

                    // Input only on the cards (the tray app's menu is one more):
                    // the bar buttons and the apps around them stay clickable
                    // while a popup is open.
                    mask: Region {
                        item: popupLiquid.shown ? popupCard : null

                        Region { item: menuCard.shown ? menuCard : null }
                    }

                    // Floating, the card is an island that leaves the bar
                    // (joined by a liquid neck in glass); docked, the frame
                    // draws it (see VitrailBar.popupLook).
                    VitrailLiquidSkin {
                        anchors.fill: parent
                        visible: !popupCard.docked
                        edge: popupCard.barEdge
                        rect: Qt.rect(popupCard.x, popupCard.y, popupCard.width, popupCard.height)
                        origin: shell.popupAnchor
                        source: popupCard.source
                        look: popupLiquid.look
                        gap: popupCard.margin
                        lag: popupCard.lag
                        opacityLevel: shell.barOpacity
                    }

                    FocusScope {
                        id: popupCard

                        property bool entered: false
                        readonly property int margin: VitrailTokens.gap("md")
                        readonly property string barEdge: bar.layout.edge
                        // An app's menu always floats, like the OSD's device card.
                        readonly property bool floating: shell.popupKind.indexOf("tray:") === 0
                        readonly property bool docked: bar.style.docked && !popupCard.floating
                        readonly property var hole: bar.layout.hole
                        // Docked, the card is a tab of the frame, flush with
                        // its edge (past the islands of an islands bar);
                        // floating, an island a gap past the bar (past the
                        // frame, when the bar is docked).
                        readonly property real offset: popupCard.docked ? bar.layout.dock[popupCard.barEdge]
                            : (bar.style.docked ? bar.layout.dock[popupCard.barEdge] : bar.reserve[popupCard.barEdge]) + popupCard.margin

                        // Sized to the popout being shown; switching glides to the
                        // next size while the contents fade out, then in. It keeps
                        // its size while the popup closes.
                        readonly property real wantWidth: popouts.current ? popouts.current.implicitWidth + 2 * popupCard.margin : 0
                        readonly property real wantHeight: popouts.current ? popouts.current.implicitHeight + 2 * popupCard.margin : 0
                        property real keptWidth: 0
                        property real keptHeight: 0
                        onWantWidthChanged: if (popupCard.wantWidth > 0) popupCard.keptWidth = popupCard.wantWidth
                        onWantHeightChanged: if (popupCard.wantHeight > 0) popupCard.keptHeight = popupCard.wantHeight
                        // Where the size is heading. The targets below place the
                        // card from this, not from the animated width / height:
                        // placing it from those would make x / y chase a moving
                        // target and leave the card off the bar while it resizes.
                        readonly property real targetWidth: popupCard.wantWidth > 0 ? popupCard.wantWidth : popupCard.keptWidth
                        readonly property real targetHeight: popupCard.wantHeight > 0 ? popupCard.wantHeight : popupCard.keptHeight

                        // The island or bar a floating card leaves, for its neck.
                        readonly property var sourceTarget: {
                            // Docked, the frame has no neck to a floating card.
                            if (bar.style.docked)
                                return null
                            if (bar.islands)
                                return Frame.nearestRect(bar.islandRects, shell.popupAnchorX, shell.popupAnchorY)
                            return Qt.rect(bar.area.x, bar.area.y, bar.area.width, bar.area.height)
                        }
                        // The neck follows the card: switching to a button on
                        // another island glides the source like the card.
                        property real sourceX: popupCard.sourceTarget ? popupCard.sourceTarget.x : 0
                        property real sourceY: popupCard.sourceTarget ? popupCard.sourceTarget.y : 0
                        property real sourceWidth: popupCard.sourceTarget ? popupCard.sourceTarget.width : 0
                        property real sourceHeight: popupCard.sourceTarget ? popupCard.sourceTarget.height : 0
                        readonly property var source: popupCard.sourceTarget
                            ? Qt.rect(popupCard.sourceX, popupCard.sourceY, popupCard.sourceWidth, popupCard.sourceHeight) : null
                        // The anchor along the bar, followed with the card's own
                        // curve. `lag` (where the anchor is, minus where it was
                        // followed to) is how far the tab stretches ahead while the
                        // card glides to another button. It is measured on the
                        // anchor, not on the card's x / y: those also move when the
                        // card only grows (a bottom-flush card rises as it gets
                        // taller), which is no glide and must not stretch the tab.
                        readonly property real anchorAlong: bar.vertical ? shell.popupAnchorY : shell.popupAnchorX
                        property real glideAlong: popupCard.anchorAlong
                        readonly property real lag: popupCard.anchorAlong - popupCard.glideAlong

                        width: popupCard.targetWidth
                        height: popupCard.targetHeight
                        // Nothing draws outside the card while it resizes.
                        clip: true
                        // Opens from the button that invoked it: sideways for a
                        // vertical bar, above or below for a horizontal one.
                        x: popupCard.targetX
                        y: popupCard.targetY
                        readonly property real targetX: {
                            if (popupCard.barEdge === "left")
                                return popupCard.offset
                            if (popupCard.barEdge === "right")
                                return popupLayer.width - popupCard.offset - popupCard.targetWidth
                            return Frame.popupAlong(shell.popupAnchorX, popupCard.targetWidth, popupCard.hole.left,
                                                    popupLayer.width - popupCard.hole.right, popupCard.docked,
                                                    popupCard.margin, bar.layout.radius)
                        }
                        readonly property real targetY: {
                            if (popupCard.barEdge === "top")
                                return popupCard.offset
                            if (popupCard.barEdge === "bottom")
                                return popupLayer.height - popupCard.offset - popupCard.targetHeight
                            return Frame.popupAlong(shell.popupAnchorY, popupCard.targetHeight, popupCard.hole.top,
                                                    popupLayer.height - popupCard.hole.bottom, popupCard.docked,
                                                    popupCard.margin, bar.layout.radius)
                        }

                        // Glides only between buttons; opening snaps into place.
                        Behavior on x { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on y { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on width { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on height { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on glideAlong { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on sourceX { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on sourceY { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on sourceWidth { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }
                        Behavior on sourceHeight { enabled: !shell.popupOpening; NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutQuint } }

                        HoverHandler {
                            id: cardHover

                            onHoveredChanged: {
                                if (cardHover.hovered) {
                                    popupCard.entered = true
                                    popupLeave.stop()
                                } else if (popupCard.entered && !menuHover.hovered) {
                                    popupLeave.restart()
                                }
                            }
                        }

                        // Switching to another popout restarts the idle timer: the
                        // pointer left the old card, not the new one. The keyboard
                        // follows the card (see takeKeys).
                        Connections {
                            target: shell

                            function onPopupKindChanged() {
                                popupCard.entered = cardHover.hovered
                                popupLeave.stop()
                                popupCard.takeKeys()
                            }

                            function onPopupOpenChanged() {
                                popupCard.takeKeys()
                            }
                        }

                        // The card holds the keyboard while its popup is up, so
                        // Escape and Tab reach it without a click (the layer is
                        // OnDemand: it asks for the keyboard only when something
                        // inside has the focus). Releasing it on close lets the
                        // window underneath take it back.
                        function takeKeys() {
                            if (shell.popupOpen && popupLiquid.open)
                                popupCard.forceActiveFocus()
                            else
                                popupCard.focus = false
                        }

                        // Escape closes the popup; a tray app menu open beside it
                        // closes first and leaves the tray card up.
                        Keys.onEscapePressed: {
                            if (shell.trayMenuItem !== null)
                                shell.trayMenuItem = null
                            else
                                shell.closePopup()
                        }

                        // One popout per element; only the current one is loaded.
                        Item {
                            id: popouts

                            readonly property string name: shell.popupOpen ? shell.popupKind : ""
                            // The popout being shown, while the previous one fades out.
                            readonly property Item current: {
                                for (var i = 0; i < popouts.children.length; i++) {
                                    if (popouts.children[i].shouldBeActive)
                                        return popouts.children[i]
                                }
                                return null
                            }

                            anchors.fill: parent
                            anchors.margins: popupCard.margin
                            // The content waits for the shape and leaves first.
                            opacity: popupLiquid.look.content
                            // Switching: the next popout waits for the previous one
                            // to fade out; opening from closed has nothing to wait for.
                            readonly property int handover: shell.popupOpening ? 0 : VitrailTokens.duration("fast")

                            Popout {
                                name: "launcher"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: launcherComponent
                            }

                            Popout {
                                name: "network"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: networkComponent
                            }

                            Popout {
                                name: "bluetooth"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: bluetoothComponent
                            }

                            Popout {
                                name: "vpn"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: vpnComponent
                            }

                            Popout {
                                name: "media"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: mediaComponent
                            }

                            Popout {
                                name: "dashboard"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: dashboardComponent
                            }

                            Popout {
                                name: "binds"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: bindsComponent
                            }

                            Popout {
                                name: "tray"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: trayComponent
                            }

                            Popout {
                                name: "powerprofile"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: powerProfileComponent
                            }

                            Popout {
                                name: "keyboard"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: keyboardComponent
                            }

                            Popout {
                                name: "power"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: powerComponent
                            }

                            Popout {
                                name: "volume"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: volumeComponent
                            }

                            Popout {
                                name: "updates"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: updatesComponent
                            }

                            Popout {
                                name: "disks"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: disksComponent
                            }

                            Popout {
                                name: "containers"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: containersComponent
                            }

                            Popout {
                                name: "peripherals"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: peripheralsComponent
                            }

                            Popout {
                                name: "brightness"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: brightnessComponent
                            }

                            Popout {
                                name: "resources"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: resourcesComponent
                            }

                            Popout {
                                name: "netusage"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: netusageComponent
                            }

                            Popout {
                                name: "health"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: healthComponent
                            }

                            Popout {
                                name: "privacy"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: privacyComponent
                            }

                            Popout {
                                name: "weather"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: weatherComponent
                            }

                            Popout {
                                name: "market"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: marketComponent
                            }


                            Popout {
                                name: "downloads"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: downloadsComponent
                            }

                            Popout {
                                name: "clipboardbar"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: clipboardBarComponent
                            }

                            Popout {
                                name: "colorpicker"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: colorPickerComponent
                            }

                            Popout {
                                name: "modes"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: modesComponent
                            }


                            Popout {
                                name: "pomodoro"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: pomodoroComponent
                            }

                            Popout {
                                name: "notes"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: notesComponent
                            }

                            Popout {
                                name: "dnd"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: dndComponent
                            }

                            Popout {
                                name: "caffeine"
                                current: popouts.name
                                handover: popouts.handover
                                sourceComponent: caffeineComponent
                            }

                            Repeater {
                                model: SystemTray.items

                                delegate: Popout {
                                    id: trayPopout

                                    required property var modelData

                                    name: "tray:" + trayPopout.modelData.id
                                    current: popouts.name
                                    handover: popouts.handover
                                    sourceComponent: Component {
                                        TrayMenu {
                                            handle: trayPopout.modelData.menu
                                            strings: shell.strings
                                            onDone: shell.closePopup()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // What the pointer reads over a tray icon: the app's own
                    // words, past the card on the side away from the bar. Not
                    // inside the card, which clips.
                    VitrailTooltip {
                        id: trayTip

                        readonly property var app: popupLayer.trayTip
                        readonly property var corner: popupLayer.trayCell ? popupLayer.trayCell.mapToItem(null, 0, 0) : Qt.point(0, 0)
                        readonly property var at: Frame.tooltipAt(popupCard.barEdge,
                            Qt.rect(trayTip.corner.x, trayTip.corner.y, popupLayer.trayCell ? popupLayer.trayCell.width : 0,
                                    popupLayer.trayCell ? popupLayer.trayCell.height : 0),
                            trayTip.width, trayTip.height,
                            popupCard.barEdge === "left" ? popupCard.x + popupCard.width
                            : popupCard.barEdge === "right" ? popupLayer.width - popupCard.x
                            : popupCard.barEdge === "top" ? popupCard.y + popupCard.height
                            : popupLayer.height - popupCard.y,
                            VitrailTokens.gap("sm"), popupLayer.width, popupLayer.height)

                        x: trayTip.at.x
                        y: trayTip.at.y
                        active: popupLayer.trayCell !== null && shell.popupOpen && shell.popupKind === "tray"
                                && shell.trayMenuItem === null
                        edge: popupCard.barEdge
                        opacityLevel: shell.barOpacity

                        // The text stays while the pill fades out.
                        Binding on text {
                            when: trayTip.app !== null
                            value: trayTip.app ? trayTip.app.tooltipTitle || trayTip.app.title || trayTip.app.id : ""
                            restoreMode: Binding.RestoreNone
                        }
                        Binding on detail {
                            when: trayTip.app !== null
                            value: trayTip.app ? trayTip.app.tooltipDescription : ""
                            restoreMode: Binding.RestoreNone
                        }
                    }

                    // A tray app's menu: a second card past the tray card, away
                    // from the bar, centred on the icon that opened it. It
                    // leaves the tray card open; Escape or picking an entry
                    // closes only the menu.
                    FocusScope {
                        id: menuCard

                        readonly property bool shown: shell.trayMenuItem !== null && shell.popupScreen === monitor.modelData
                        readonly property string name: menuCard.shown ? "tray:" + shell.trayMenuItem.id : ""
                        // The menu being shown, while the previous one fades out.
                        readonly property Item current: {
                            for (var i = 0; i < menus.children.length; i++) {
                                if (menus.children[i].shouldBeActive)
                                    return menus.children[i]
                            }
                            return null
                        }
                        readonly property var corner: popupLayer.menuCell ? popupLayer.menuCell.mapToItem(null, 0, 0) : Qt.point(0, 0)
                        readonly property var at: Frame.besideAt(popupCard.barEdge,
                            Qt.rect(popupCard.targetX, popupCard.targetY, popupCard.targetWidth, popupCard.targetHeight),
                            menuCard.width, menuCard.height,
                            Qt.point(menuCard.corner.x + (popupLayer.menuCell ? popupLayer.menuCell.width : 0) / 2,
                                     menuCard.corner.y + (popupLayer.menuCell ? popupLayer.menuCell.height : 0) / 2),
                            popupCard.hole, popupCard.margin, popupLayer.width, popupLayer.height)

                        visible: menuCard.shown
                        x: menuCard.at.x
                        y: menuCard.at.y
                        width: menuCard.current ? menuCard.current.implicitWidth + 2 * popupCard.margin : 0
                        height: menuCard.current ? menuCard.current.implicitHeight + 2 * popupCard.margin : 0
                        Keys.onEscapePressed: shell.trayMenuItem = null

                        VitrailSurface {
                            anchors.fill: parent
                            opacityLevel: shell.barOpacity
                        }

                        HoverHandler {
                            id: menuHover

                            // The pointer on the menu is still on the popup.
                            onHoveredChanged: {
                                if (menuHover.hovered)
                                    popupLeave.stop()
                                else if (popupCard.entered && !cardHover.hovered)
                                    popupLeave.restart()
                            }
                        }

                        Item {
                            id: menus

                            anchors.fill: parent
                            anchors.margins: popupCard.margin

                            Repeater {
                                model: SystemTray.items

                                delegate: Popout {
                                    id: menuPopout

                                    required property var modelData

                                    name: "tray:" + menuPopout.modelData.id
                                    current: menuCard.name
                                    handover: VitrailTokens.duration("fast")
                                    sourceComponent: Component {
                                        TrayMenu {
                                            handle: menuPopout.modelData.menu
                                            strings: shell.strings
                                            onDone: shell.trayMenuItem = null
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Component {
                    id: launcherComponent

                    Launcher {
                        strings: shell.strings
                        prefs: shell.prefs
                        scanned: shell.launcherScanned
                        store: launcherStore
                        initialMode: shell.launcherMode
                        screenWidth: monitor.modelData.width
                        screenHeight: monitor.modelData.height
                        activeWorkspace: monitor.hyprMonitor && monitor.hyprMonitor.activeWorkspace
                                         ? Number(monitor.hyprMonitor.activeWorkspace.id) || (shell.activeWorkspaceId || 1)
                                         : (shell.activeWorkspaceId || 1)
                        maxWorkspaces: shell.prefNumber("workspacesMax",
                                                        VitrailTokens.ranges.workspacesMax.value)
                        workspaces: shell.workspaceEntries
                        numerals: shell.prefs.workspacesNumerals || "arabic"
                        onDone: shell.closePopup()
                        onLaunched: function (item, rect) { shell.launchFromLauncher(item, rect, monitor.modelData) }
                        onLaunchedToWorkspace: function (item, workspaceId, rect) { shell.launchFromLauncherToWorkspace(item, workspaceId, rect, monitor.modelData) }
                        onOpenPopup: function (kind) { shell.openPopup(kind, null, monitor.modelData) }
                        onOpenSession: shell.toggleSession(monitor.modelData)
                        onDockPinRequested: function (item) { shell.toggleDockPin(item) }
                    }
                }

                Component {
                    id: powerComponent

                    SessionPopout {
                        strings: shell.strings
                        canHibernate: shell.canHibernate
                        onChosen: function (key) { shell.runSession(key, monitor.modelData) }
                    }
                }

                Component {
                    id: networkComponent

                    NetworkPanel {
                        strings: shell.strings
                        stats: shell.linkStats
                        tab: "internet"
                        bluetooth: shell.bluetoothDevices
                        onRefreshRequested: if (!bluetoothRead.running) bluetoothRead.running = true
                        onSettingsRequested: shell.openSettingsAt("connection", "internet")
                    }
                }

                Component {
                    id: bluetoothComponent

                    NetworkPanel {
                        strings: shell.strings
                        stats: shell.linkStats
                        tab: "bluetooth"
                        bluetooth: shell.bluetoothDevices
                        onRefreshRequested: if (!bluetoothRead.running) bluetoothRead.running = true
                        onSettingsRequested: shell.openSettingsAt("connection", "bluetooth")
                    }
                }

                Component {
                    id: trayComponent

                    TrayPanel {
                        strings: shell.strings
                        onTipHovered: function (item, cell, on) {
                            if (on) {
                                popupLayer.trayTip = item
                                popupLayer.trayCell = cell
                            } else if (popupLayer.trayCell === cell) {
                                popupLayer.trayTip = null
                                popupLayer.trayCell = null
                            }
                        }
                        onActivated: function (item) { item.activate(); shell.closePopup() }
                        // The app's menu opens beside this card; the same icon again closes it.
                        onMenuRequested: function (item, entry) {
                            if (shell.trayMenuItem === item) {
                                shell.trayMenuItem = null
                                return
                            }
                            popupLayer.menuCell = entry
                            shell.trayMenuItem = item
                            popupIdle.restart()
                            menuCard.forceActiveFocus()
                        }
                    }
                }

                Component {
                    id: mediaComponent

                    MediaPanel {
                        player: shell.mprisPlayer
                        style: shell.mediaOptions.style
                        sliderStyle: shell.mediaOptions.sliderStyle
                        adaptiveColors: shell.mediaOptions.adaptiveColors
                        idleMode: shell.mediaOptions.idleMode
                        showShuffleLoop: shell.mediaOptions.showShuffleLoop
                        showTime: shell.mediaOptions.showTime
                        showAppChip: shell.mediaOptions.showAppChip
                        showArtist: shell.mediaOptions.showArtist
                        animateArt: shell.mediaOptions.animateArt
                        marquee: shell.mediaOptions.marquee
                        bgOpacity: shell.mediaOptions.bgOpacity
                        players: shell.mprisPlayers
                        index: shell.mprisIndex
                        strings: shell.strings
                        onPlayerChosen: function (index) { shell.mprisIndex = index }
                        onFocusPlayerRequested: function (entry, ident) { shell.focusMediaPlayer(entry, ident) }
                    }
                }

                Component {
                    id: dashboardComponent

                    DashboardPopout {
                        open: shell.popupOpen && shell.popupKind === "dashboard"
                        strings: shell.strings
                        language: shell.prefs.language || "en"
                        clockFormat: shell.prefs.clockFormat || "24h"
                        clockAmPm: shell.prefBool("clockAmPm", true)
                        dateFormat: shell.prefs.dateFormat || "long"
                        dateFormatCustom: shell.prefs.dateFormatCustom || ""
                        clockWidgetStyle: shell.prefs.clockWidgetStyle || "full"
                        clockAnalogBg: shell.prefs.clockAnalogBg || "circle"
                        clockAnalogHands: shell.prefs.clockAnalogHands || "classic"
                        clockBgOpacity: shell.prefNumber("clockBgOpacity", 1)
                        clockAnalogMargin: shell.prefNumber("clockAnalogMargin", 0.5)
                        clockShowDate: shell.prefBool("clockShowDate", true)
                        clockShowSeconds: shell.prefBool("clockShowSeconds", true)
                        clockFont: shell.prefs.clockFont || ""
                        clockWeight: shell.prefs.clockWeight || ""
                        clockItalic: shell.prefBool("clockItalic", false)
                        mediaPlayer: shell.mprisPlayer
                        mediaPlayers: shell.mprisPlayers
                        mediaIndex: shell.mprisIndex
                        mediaStyle: shell.prefs.mediaStyle || "disc"
                        mediaOptions: shell.mediaOptions
                        timerEngine: focusTimers
                        calendarEvents: shell.calendarEvents
                        calendarOptions: shell.calendarOptions
                        dashboardWidgets: shell.prefs.dashboardWidgets || ""
                        panelFor: shell.dashboardPanelFor
                        refreshFor: shell.dashboardRefresh
                        onPlayerChosen: function (index) { shell.mprisIndex = index }
                        onFocusPlayerRequested: function (entry, ident) { shell.focusMediaPlayer(entry, ident) }
                        onSettingsRequested: shell.openElementSettings("clock")
                        onCalendarOpenAppRequested: shell.openCalendarApp()
                        onCalendarSyncRequested: shell.refreshCalendar(true)
                    }
                }

                Component {
                    id: bindsComponent

                    BindsPopout {
                        strings: shell.strings
                        onDismissed: shell.closePopup()
                    }
                }

                Component {
                    id: vpnComponent

                    VpnPanel {
                        strings: shell.strings
                        configDir: shell.configDir
                        stats: shell.linkStats
                        onProbeRequested: shell.requestVpnProbe()
                        onSettingsRequested: shell.openSettingsAt("connection", "vpn")
                    }
                }

                Component {
                    id: powerProfileComponent

                    PowerProfilePanel {
                        strings: shell.strings
                        profile: shell.powerProfile
                        onProfileRequested: function (mode) {
                            shell.powerProfile = mode
                            powerWrite.run(Commands.powerSet(mode), "")
                        }
                        onSettingsRequested: shell.openSettingsAt("connection", "power")
                    }
                }

                Component {
                    id: keyboardComponent

                    KeyboardPanel {
                        strings: shell.strings
                        keyboards: shell.keyboards
                        onLayoutRequested: function (layout) { shell.applyKeyboardLayout(layout) }
                        onSettingsRequested: shell.openSettingsAt("input", "keyboard")
                    }
                }

                Component {
                    id: volumeComponent

                    VolumePanel {
                        strings: shell.strings
                        snapshot: audioData.snapshot
                        step: shell.prefNumber("volumeStep", VitrailTokens.ranges.volumeStep.value)
                        hideSilent: shell.prefBool("volumeHideSilent", false)
                        iconPath: function (name) { return Quickshell.iconPath(name, true) }
                        onAudioAction: function (args) { shell.audioAction(args) }
                        onSettingsRequested: shell.openElementSettings("volume")
                    }
                }

                Component {
                    id: updatesComponent

                    UpdatesPanel {
                        strings: shell.strings
                        snapshot: updatesData.snapshot
                        onUpdateAllRequested: function (line) { shell.runUpdates(line) }
                        onRefreshRequested: updatesData.refresh()
                        onSettingsRequested: shell.openElementSettings("updates")
                    }
                }

                Component {
                    id: disksComponent

                    DisksPanel {
                        strings: shell.strings
                        snapshot: disksData.snapshot
                        ignore: shell.prefs.disksIgnore || ""
                        busy: disksAction.running
                        error: shell.disksError
                        onActionRequested: function (action, target) { shell.disksAct([action, target]) }
                        onSettingsRequested: shell.openElementSettings("disks")
                    }
                }

                Component {
                    id: containersComponent

                    ContainersPanel {
                        strings: shell.strings
                        snapshot: containersData.snapshot
                        pinned: shell.prefs.containersPinned || ""
                        busy: containersAction.running
                        error: shell.containersError
                        onActionRequested: function (action, id) { shell.containersAct(action, id) }
                        onPinRequested: function (name, on) {
                            shell.prefs.containersPinned =
                                Containers.withPinned(shell.prefs.containersPinned, name, on)
                        }
                        onSettingsRequested: shell.openElementSettings("containers")
                    }
                }

                Component {
                    id: peripheralsComponent

                    PeripheralsPanel {
                        strings: shell.strings
                        snapshot: peripheralsData.snapshot
                        hide: shell.prefs.peripheralsHide || ""
                        onSettingsRequested: shell.openElementSettings("peripherals")
                    }
                }

                Component {
                    id: brightnessComponent

                    BrightnessPanel {
                        strings: shell.strings
                        snapshot: shell.brightnessSnapshot
                        nightlight: nightlightData.snapshot
                        screens: Quickshell.screens.map(function (screen) { return screen.name })
                        schedule: shell.nightLightSchedule
                        temperature: shell.nightLightTemperature
                        nightLightOn: shell.nightLightOn
                        step: shell.brightnessStepValue
                        onBrightnessRequested: function (name, percent) {
                            osdController.light.set(name, percent)
                        }
                        onNightLightToggled: function (on) { shell.setNightLight(on) }
                        onTemperatureRequested: function (kelvin) {
                            shell.setPref("nightLightTemperature", String(Math.round(kelvin)))
                            nightlightData.refresh()
                        }
                        onScheduleRequested: function (text) {
                            shell.setPref("nightLightSchedule", text)
                            nightlightData.refresh()
                        }
                        onSettingsRequested: shell.openElementSettings("brightness")
                    }
                }

                Component {
                    id: resourcesComponent

                    ResourcesPanel {
                        strings: shell.strings
                        snapshot: resourcesSampler.snapshot
                        history: resourcesSampler.history
                        popupStyle: shell.prefs.resourcesPopupStyle || "graphs"
                        units: shell.prefs.resourcesUnits
                        killResult: resourcesSampler.killResult
                        onKillRequested: function (pid, force) { resourcesSampler.kill(pid, force) }
                        onSettingsRequested: shell.openElementSettings("resources")
                    }
                }

                Component {
                    id: netusageComponent

                    NetUsagePanel {
                        strings: shell.strings
                        snapshot: resourcesSampler.snapshot
                        history: resourcesSampler.history
                        units: shell.prefs.netusageUnits
                        onSettingsRequested: shell.openElementSettings("netusage")
                    }
                }

                Component {
                    id: healthComponent

                    HealthPanel {
                        strings: shell.strings
                        snapshot: healthData.snapshot
                        failed: shell.barFailedIds
                        onFixRequested: function (argv) { shell.runHealth(argv) }
                        onLogsRequested: function (argv) { shell.runHealth(argv) }
                        onRefreshRequested: healthData.refresh()
                        onSettingsRequested: shell.openElementSettings("health")
                    }
                }

                Component {
                    id: privacyComponent

                    PrivacyPanel {
                        strings: shell.strings
                        snapshot: privacyData.snapshot
                        watch: String(shell.prefs.privacyWatch)
                        dotColor: String(shell.prefs.privacyDotColor || "")
                        busy: privacyCutter.running
                        onCutRequested: function (kind, node) { shell.privacyCut(kind, node) }
                        onSettingsRequested: shell.openElementSettings("privacy")
                    }
                }

                Component {
                    id: weatherComponent

                    WeatherPanel {
                        strings: shell.strings
                        snapshot: weatherData.snapshot
                        cities: shell.prefs.weatherCities || ""
                        currentCity: weatherData.snapshot && weatherData.snapshot.location
                                     ? weatherData.snapshot.location.name : ""
                        language: shell.prefs.language || "en"
                        onCitySelected: function (city) {
                            shell.prefs.weatherLocation = city
                            weatherData.refresh()
                        }
                        onSettingsRequested: shell.openElementSettings("weather")
                    }
                }
                Component {
                    id: marketComponent

                    MarketPanel {
                        strings: shell.strings
                        snapshot: marketData.snapshot
                        symbols: String(shell.prefs.marketSymbols)
                        currency: String(shell.prefs.marketCurrency)
                        onCurrencyRequested: function (code) { shell.setPref("marketCurrency", code) }
                        onRefreshRequested: marketData.refresh()
                        onSettingsRequested: shell.openElementSettings("market")
                    }
                }

                Component {
                    id: downloadsComponent

                    DownloadsPanel {
                        strings: shell.strings
                        snapshot: downloadsData.snapshot
                        showSeeding: shell.prefBool("downloadsShowSeeding", true)
                        recentLimit: shell.prefNumber("downloadsRecent",
                                                     VitrailTokens.ranges.downloadsRecent.value)
                        onOpenFolderRequested: function (path) { shell.openAttachment(path) }
                        onOpenFileRequested: function (path) { shell.openAttachment(path) }
                        onCancelRequested: function (path) { shell.cancelDownload(path) }
                        onSettingsRequested: shell.openElementSettings("downloads")
                    }
                }

                Component {
                    id: dndComponent

                    DndPanel {
                        strings: shell.strings
                        dndOn: shell.dnd
                        muteUntil: Number(shell.prefs.notificationMuteUntil || 0)
                        defaultMinutes: shell.dndDefaultMinutes
                        apps: shell.prefs.notificationUrgentApps || ""
                        bypass: shell.prefs.notificationUrgentBypass === undefined
                                || Notifications.enabled(shell.prefs.notificationUrgentBypass)
                        now: shell.now.getTime()
                        onToggleRequested: shell.toggleDnd()
                        onDurationRequested: function (minutes) { shell.setDndDuration(minutes) }
                        onAppsEdited: function (text) { shell.setDndApps(text) }
                        onBypassToggled: function (value) { shell.setDndBypass(value) }
                        onSettingsRequested: shell.openElementSettings("dnd")
                    }
                }

                Component {
                    id: caffeineComponent

                    CaffeinePanel {
                        strings: shell.strings
                        caffeineOn: shell.caffeineOn
                        until: shell.caffeineUntil
                        inhibiting: shell.caffeineInhibiting
                        defaultMinutes: shell.caffeineDuration
                        now: shell.now.getTime()
                        onToggleRequested: shell.toggleCaffeine()
                        onDurationRequested: function (minutes) { shell.setCaffeineDuration(minutes) }
                        onSettingsRequested: shell.openElementSettings("caffeine")
                    }
                }


                Component {
                    id: pomodoroComponent

                    PomodoroPanel {
                        strings: shell.strings
                        engine: focusTimers
                        onSettingsRequested: shell.openElementSettings("pomodoro")
                    }
                }

                Component {
                    id: notesComponent

                    NotesPanel {
                        strings: shell.strings
                        notes: shell.notes
                        maxNotes: shell.prefNumber("notesPopupMax", VitrailTokens.ranges.notesPopupMax.value)
                        onNoteAdded: function (note) {
                            shell.notes = Notes.add(shell.notes, note, Date.now())
                            shell.setPref("quickNotes", shell.notes)
                        }
                        onNoteOpenRequested: {
                            shell.closePopup()
                            shell.openNotifications(monitor.modelData)
                        }
                        onSettingsRequested: shell.openElementSettings("notes")
                    }
                }



                Component {
                    id: clipboardBarComponent

                    ClipboardBarPanel {
                        strings: shell.strings
                        entries: shell.clipboardEntries
                        previews: shell.clipboardPreviews
                        thumbs: shell.clipboardThumbs
                        limit: shell.prefNumber("clipboardbarRecent",
                                                VitrailTokens.ranges.clipboardbarRecent.value)
                        onCopyRequested: function (id) {
                            shell.pickClip(id, "default")
                            shell.closePopup()
                        }
                        onHistoryRequested: {
                            shell.closePopup()
                            shell.openClipboard("history")
                        }
                        onRefreshRequested: if (!clipList.busy) clipList.run(Commands.clipList(), "")
                        onPreviewRequested: function (id) { shell.requestPreview(id) }
                        onThumbRequested: function (id) { shell.requestThumb(id) }
                        onSettingsRequested: shell.openElementSettings("clipboardbar")
                    }
                }

                Component {
                    id: colorPickerComponent

                    ColorPickerPanel {
                        strings: shell.strings
                        colors: ColorPicker.recent(shell.prefs.colorpickerColors,
                                                   shell.prefNumber("colorpickerRecent",
                                                                    VitrailTokens.ranges.colorpickerRecent.value))
                        limit: shell.prefNumber("colorpickerRecent",
                                                VitrailTokens.ranges.colorpickerRecent.value)
                        onCopyRequested: function (hex) { shell.copyColor(hex) }
                        onPaletteRequested: {
                            shell.closePopup()
                            shell.openClipboard("color")
                        }
                        onSettingsRequested: shell.openElementSettings("colorpicker")
                    }
                }

                Component {
                    id: modesComponent

                    ModesPanel {
                        strings: shell.strings
                        modes: shell.systemModesList
                        activeMode: shell.activeMode
                        activeId: shell.activeModeId
                        reason: shell.activeModeReason
                        manualId: String(shell.prefs.activeModeManual || "")
                        onModeToggled: function (id) {
                            var cur = String(shell.prefs.activeModeManual || "")
                            shell.setPref("activeModeManual", cur === id ? "" : id)
                        }
                        onClearManualRequested: shell.setPref("activeModeManual", "")
                        onManageRequested: shell.openSettingsAt("modes", "")
                        onSettingsRequested: shell.openElementSettings("modes")
                    }
                }


                // The on-screen keyboard: a floating overlay at the bottom of
                // the focused screen. It is not focusable, so `wtype` types
                // into the application that already has the focus.
                KeyboardWindow {
                    id: keyboardWindow

                    screen: monitor.modelData
                    shown: shell.keyboardOskOpen && shell.keyboardOskScreen === monitor.modelData
                    strings: shell.strings
                    language: Keyboard.language(Keyboard.activeCode(shell.keyboards))
                    onTyped: function (text) { shell.typeText(text) }
                    onKey: function (name) { shell.typeKeyName(name) }
                    onDismissed: shell.closeKeyboardOsk()
                }

                // System requests: a dimmed screen and one dialog in the middle
                // that takes the keyboard until it is answered.
                PanelWindow {
                    id: dialogLayer

                    readonly property var flow: polkit.isActive ? polkit.flow : null
                    readonly property var request: dialogLayer.flow ? null : shell.hyprDialog
                    // Hyprland's own labels are the answers; only their text is ours.
                    readonly property var labels: ({ "Terminate": shell.t("dialog.terminate"), "Wait": shell.t("dialog.wait") })

                    screen: monitor.modelData
                    visible: monitor.modelData === shell.primaryScreen && (dialogLayer.flow !== null || dialogLayer.request !== null)
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-dialog"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

                    onVisibleChanged: if (visible) Qt.callLater(systemDialog.focusInput)

                    Rectangle {
                        anchors.fill: parent
                        color: "#000000"
                        opacity: dialogLayer.visible ? 0.4 : 0

                        Behavior on opacity { NumberAnimation { duration: VitrailTokens.duration("base") } }
                    }

                    SystemDialog {
                        id: systemDialog

                        anchors.centerIn: parent
                        width: implicitWidth
                        height: implicitHeight
                        focus: true
                        icon: dialogLayer.flow ? "admin_panel_settings"
                              : dialogLayer.request && /respond/i.test(dialogLayer.request.title) ? "hourglass_top"
                              : "shield"
                        title: dialogLayer.flow ? shell.t("dialog.auth.title")
                               : dialogLayer.request ? dialogLayer.request.title : ""
                        message: dialogLayer.flow ? dialogLayer.flow.message
                                 : dialogLayer.request ? dialogLayer.request.text : ""
                        secret: dialogLayer.flow !== null
                        reveal: dialogLayer.flow ? dialogLayer.flow.responseVisible : false
                        prompt: dialogLayer.flow ? dialogLayer.flow.inputPrompt : ""
                        detail: dialogLayer.flow ? dialogLayer.flow.supplementaryMessage : ""
                        error: dialogLayer.flow ? (dialogLayer.flow.supplementaryIsError || dialogLayer.flow.failed) : false
                        busy: dialogLayer.flow ? !dialogLayer.flow.isResponseRequired : false
                        cancelKey: dialogLayer.flow ? "cancel"
                                   : dialogLayer.request && dialogLayer.request.buttons.indexOf("Wait") >= 0 ? "Wait"
                                   : dialogLayer.request ? dialogLayer.request.buttons[dialogLayer.request.buttons.length - 1] : ""
                        buttons: {
                            if (dialogLayer.flow)
                                return [{ key: "cancel", label: shell.t("dialog.cancel"), variant: "outlined", tone: "secondary" },
                                        { key: "submit", label: shell.t("dialog.auth.submit"), variant: "flat" }]
                            if (!dialogLayer.request)
                                return []
                            var list = dialogLayer.request.buttons
                            return list.map(function (label, index) {
                                return {
                                    key: label,
                                    label: dialogLayer.labels[label] || label,
                                    variant: index === list.length - 1 ? "flat" : "outlined",
                                    tone: label === "Terminate" ? "error" : (index === list.length - 1 ? "primary" : "secondary")
                                }
                            })
                        }

                        onAnswered: function (key, response) {
                            if (dialogLayer.flow) {
                                if (key === "cancel")
                                    dialogLayer.flow.cancelAuthenticationRequest()
                                else
                                    dialogLayer.flow.submit(response)
                            } else if (dialogLayer.request) {
                                shell.answerHyprDialog(dialogLayer.request.id, key)
                            }
                        }
                    }
                }

                // Full-screen launcher: the same kind of layer as the session menu.
                PanelWindow {
                    id: launcherLayer

                    readonly property bool shown: shell.launcherOpen && shell.launcherScreen === monitor.modelData
                    readonly property bool dismissOnly: shell.launcherOpen && shell.launcherScreen !== monitor.modelData
                    property bool grabbing: false

                    onShownChanged: {
                        if (launcherLayer.shown) {
                            launcherLayer.grabbing = true
                            launcherGrabTimer.restart()
                        } else {
                            launcherGrabTimer.stop()
                            launcherLayer.grabbing = false
                        }
                    }

                    Timer {
                        id: launcherGrabTimer

                        interval: VitrailTokens.duration("fast")
                        onTriggered: launcherLayer.grabbing = false
                    }

                    screen: monitor.modelData
                    // Stays up while it fades out.
                    visible: launcherLayer.shown || launcherFull.opacity > 0 || launcherLayer.dismissOnly
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-launcher"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: !launcherLayer.shown ? WlrKeyboardFocus.None
                                                 : launcherLayer.grabbing ? WlrKeyboardFocus.Exclusive
                                                 : WlrKeyboardFocus.OnDemand

                    MouseArea {
                        visible: launcherLayer.dismissOnly
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onPressed: shell.launcherOpen = false
                    }

                    LauncherScreen {
                        id: launcherFull

                        visible: launcherLayer.shown || launcherFull.opacity > 0
                        anchors.fill: parent
                        open: launcherLayer.shown
                        strings: shell.strings
                        prefs: shell.prefs
                        store: launcherStore
                        initialMode: shell.launcherMode
                        activeWorkspace: monitor.hyprMonitor && monitor.hyprMonitor.activeWorkspace
                                         ? Number(monitor.hyprMonitor.activeWorkspace.id) || (shell.activeWorkspaceId || 1)
                                         : (shell.activeWorkspaceId || 1)
                        maxWorkspaces: shell.prefNumber("workspacesMax",
                                                        VitrailTokens.ranges.workspacesMax.value)
                        workspaces: shell.workspaceEntries
                        numerals: shell.prefs.workspacesNumerals || "arabic"
                        onDismissed: shell.launcherOpen = false
                        onLaunched: function (item, rect) { shell.launchFromLauncher(item, rect, monitor.modelData) }
                        onLaunchedToWorkspace: function (item, workspaceId, rect) { shell.launchFromLauncherToWorkspace(item, workspaceId, rect, monitor.modelData) }
                        onOpenPopup: function (kind) { shell.openPopup(kind, null, monitor.modelData) }
                        onOpenSession: shell.toggleSession(monitor.modelData)
                        onDockPinRequested: function (item) { shell.toggleDockPin(item) }
                    }
                }

                // The launch and closing drops: above the launcher while it
                // closes, with an empty mask and no keyboard, so nothing waits.
                LaunchDropletLayer {
                    screen: monitor.modelData
                    request: shell.dropletRequest
                }

                // Session menu: a dimmed full-screen layer that takes the
                // keyboard. Alerts and confirmations do not live here: they
                // are their own layer below, so a popout action gets one too.
                PanelWindow {
                    id: sessionLayer

                    readonly property bool shown: shell.sessionOpen
                                                  && shell.sessionScreen === monitor.modelData
                    readonly property bool dismissOnly: shell.sessionOpen
                                                        && shell.sessionScreen !== monitor.modelData
                    property bool grabbing: false

                    onShownChanged: {
                        if (sessionLayer.shown) {
                            sessionLayer.grabbing = true
                            sessionGrabTimer.restart()
                        } else {
                            sessionGrabTimer.stop()
                            sessionLayer.grabbing = false
                        }
                    }

                    Timer {
                        id: sessionGrabTimer

                        interval: VitrailTokens.duration("fast")
                        onTriggered: sessionLayer.grabbing = false
                    }

                    screen: monitor.modelData
                    // Only while the menu is up; idle, the window is unmapped
                    // so it can never swallow a click.
                    visible: sessionLayer.shown || sessionMenu.opacity > 0 || sessionLayer.dismissOnly
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-session"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: !sessionLayer.shown ? WlrKeyboardFocus.None
                                                 : sessionLayer.grabbing ? WlrKeyboardFocus.Exclusive
                                                 : WlrKeyboardFocus.OnDemand

                    MouseArea {
                        visible: sessionLayer.dismissOnly
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onPressed: shell.sessionOpen = false
                    }

                    SessionMenu {
                        id: sessionMenu

                        visible: sessionLayer.shown || sessionMenu.opacity > 0
                        anchors.fill: parent
                        open: sessionLayer.shown
                        strings: shell.strings
                        user: Quickshell.env("USER") || ""
                        now: shell.now
                        canHibernate: shell.canHibernate
                        onChosen: function (key) { shell.runSession(key, monitor.modelData, true) }
                        onDismissed: shell.sessionOpen = false
                    }
                }

                // Multi-monitor workspace overview (Expose).
                WorkspaceOverviewLayer {
                    id: overviewLayer

                    screen: monitor.modelData
                    open: shell.overviewOpen
                    focused: shell.overviewOpen && shell.overviewScreen === monitor.modelData
                    allMonitors: shell.prefBool("overviewAllMonitors", true)
                    showEmpty: shell.prefBool("overviewShowEmpty", true)
                    monitorName: monitor.modelData ? monitor.modelData.name : ""
                    strings: shell.strings
                    workspaces: shell.workspaceEntries
                    windows: shell.overviewOpen
                             ? OverviewJS.collectWindows(Hyprland.toplevels, shell.activeWindowAddress)
                             : []
                    activeWorkspaceId: monitor.hyprMonitor && monitor.hyprMonitor.activeWorkspace
                                       ? Number(monitor.hyprMonitor.activeWorkspace.id) || (shell.activeWorkspaceId || 1)
                                       : (shell.activeWorkspaceId || 1)
                    maxWorkspaces: shell.prefNumber("workspacesMax",
                                                    VitrailTokens.ranges.workspacesMax.value)
                    numerals: shell.prefs.workspacesNumerals || "arabic"
                    iconProvider: shell.workspaceIcon
                    onWorkspaceActivated: function (id) {
                        shell.closeOverview()
                        Hyprland.dispatch(Hyprl.focusWorkspace(id))
                    }
                    onWindowActivated: function (address, workspaceId) {
                        shell.closeOverview()
                        Hyprland.dispatch(Hyprl.focusWindow(address))
                    }
                    onWindowMoved: function (address, workspaceId) {
                        Hyprland.dispatch(Hyprl.moveWindowToWorkspace(address, workspaceId))
                    }
                    onWindowClosed: function (address) {
                        Hyprland.dispatch(Hyprl.closeWindow(address))
                    }
                    onDismissed: shell.closeOverview()
                }

                // Session alerts and confirmations: a layer of their own, so
                // they show with the menu closed (a popout action) and stay
                // above the full-screen menu and every application. Created
                // after the menu, in the same Overlay layer, so it stacks on
                // top of it; only the monitor that asked maps it.
                AlertLayer {
                    id: alertLayer

                    screen: monitor.modelData
                    shown: shell.sessionAlertShown
                           && shell.sessionAlertScreen === monitor.modelData
                    strings: shell.strings
                    action: shell.sessionPending ? shell.sessionPending.key : ""
                    phase: shell.sessionPending ? shell.sessionPending.phase : "countdown"
                    jobs: shell.sessionPending && shell.sessionPending.jobs ? shell.sessionPending.jobs : []
                    remaining: shell.sessionPending ? Session.remaining(shell.sessionPending.deadline || 0,
                                                                        shell.sessionNow) : 0
                    total: Session.SECONDS
                    onCancelled: shell.cancelSession()
                    onConfirmed: shell.confirmSession()
                }

                // Incoming notifications, on the focused monitor (see
                // notificationScreen), wherever the user put them. Only the
                // stack itself takes input.
                PanelWindow {
                    screen: monitor.modelData
                    // Stays up while the stack closes (or the screen changes).
                    visible: monitor.modelData === (shell.toastScreen || shell.notificationScreen) || stackLiquid.shown
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-notifications"
                    WlrLayershell.layer: WlrLayer.Overlay
                    // Typing a reply needs the keyboard; clicking a toast asks for it.
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
                    mask: Region { item: stackLiquid.shown ? stackHolder : null }

                    // Floating, the stack is an island that leaves the bar (a
                    // liquid neck in glass); docked, the frame draws it.
                    VitrailLiquidSkin {
                        anchors.fill: parent
                        visible: !stackHolder.docked
                        edge: stackHolder.edge
                        rect: Qt.rect(stackHolder.x, stackHolder.y, stackHolder.width, stackHolder.height)
                        origin: stackHolder.origin
                        source: stackHolder.source
                        look: stackLiquid.look
                        gap: VitrailTokens.gap("md")
                        opacityLevel: shell.barOpacity
                    }

                    Item {
                        id: stackHolder

                        // Height of the last stack shown: it keeps it while it closes.
                        property real keptHeight: 0

                        readonly property string position: Notifications.stackPosition(shell.prefs.notificationPosition,
                                                                                         monitor.notificationSide)
                        readonly property bool docked: bar.style.docked
                        // The edge the container and the cards come out of and
                        // go back into: their side (they slide in from the
                        // screen's edge), or, centred, the one they hang from.
                        readonly property string edge: Notifications.exitEdge(stackHolder.position)
                        readonly property var place: Frame.stackRect(stackHolder.position, parent.width, parent.height,
                                                                     stack.implicitWidth, stackHolder.height,
                                                                     bar.layout, stackHolder.docked,
                                                                     VitrailTokens.gap("md"),
                                                                     bar.showBar ? bar.islandRects : [])
                        // Centred, out of its own edge, it grows from a drop as
                        // wide as the bar, at its middle; out of a side, from
                        // the whole side: a docked tab as long as the holder, a
                        // floating island that only grows in width.
                        readonly property var origin: stackHolder.edge === stackHolder.place.edge
                                                      ? Qt.rect(stackHolder.x + (stackHolder.width - VitrailTokens.bar) / 2,
                                                                stackHolder.y, VitrailTokens.bar, stackHolder.height)
                                                      : stackHolder.docked ? null
                                                      : Qt.rect(stackHolder.x, stackHolder.y, stackHolder.width, stackHolder.height)
                        // The bar or island a centred floating stack leaves, when the bar is on its edge.
                        readonly property var source: {
                            if (stackHolder.docked || !bar.showBar || bar.layout.edge !== stackHolder.edge
                                    || stackHolder.edge !== stackHolder.place.edge)
                                return null
                            if (bar.islands)
                                return Frame.nearestRect(bar.islandRects, stackHolder.x + stackHolder.width / 2, 0)
                            return Qt.rect(bar.area.x, bar.area.y, bar.area.width, bar.area.height)
                        }

                        x: stackHolder.place.x
                        y: stackHolder.place.y
                        width: stack.implicitWidth
                        height: stack.implicitHeight > 0 ? stack.implicitHeight : stackHolder.keptHeight
                        clip: true

                        // The container is what animates: its height follows the
                        // stack's slots (they grow and shrink with a card inside)
                        // and `stackView` clips the cards to the depth the frame
                        // tab or island has drawn, so the content never vanishes
                        // ahead of the shape.
                        Item {
                            id: stackView

                            readonly property string depthEdge: stackHolder.edge
                            readonly property bool across: stackView.depthEdge === "left" || stackView.depthEdge === "right"
                            readonly property real drawn: Math.max(0, Math.min(1, stackHolder.docked
                                ? stackLiquid.look.reveal
                                : stackLiquid.look.grow * stackLiquid.look.scale))

                            x: stackView.depthEdge === "right" ? stackHolder.width - stackView.width : 0
                            y: stackView.depthEdge === "bottom" ? stackHolder.height - stackView.height : 0
                            width: stackView.across ? stackHolder.width * stackView.drawn : stackHolder.width
                            height: stackView.across ? stackHolder.height : stackHolder.height * stackView.drawn
                            clip: true

                            NotificationStack {
                                id: stack

                                // Sideways, the cards travel with the container's
                                // moving edge (they slide in with it); up or
                                // down, the container uncovers them.
                                x: stackView.across ? (stackView.depthEdge === "left" ? stackView.width - stackHolder.width : 0)
                                                    : -stackView.x
                                y: -stackView.y + (stack.atBottom ? stackHolder.height - stack.implicitHeight : 0)
                                width: stackHolder.width
                                height: stack.implicitHeight
                                // Solid, the island fades as a whole; glass, only its shape moves.
                                opacity: VitrailTokens.glass ? 1 : stackLiquid.look.fade
                                queue: toasts
                                strings: shell.strings
                                act: shell.notificationAction
                                snoozeEnabled: shell.snoozeEnabled
                                mutedApps: shell.prefs.notificationMuted || ""
                                atBottom: stackHolder.place.edge === "bottom"
                                exit: stackHolder.edge
                                carry: true
                                onScreen: stackLiquid.shown
                                onImplicitHeightChanged: if (stack.implicitHeight > 0) stackHolder.keptHeight = stack.implicitHeight
                            }
                        }
                    }
                }


                // The clipboard history: a card at the pointer, on the monitor
                // the shortcut was pressed on, with the keyboard while it is up.
                PanelWindow {
                    id: clipboardLayer

                    readonly property bool here: monitor.modelData === shell.clipboardScreen
                    readonly property bool shown: shell.clipboardOpen && clipboardLayer.here
                    readonly property bool dismissOnly: shell.clipboardOpen && !clipboardLayer.here
                    property bool grabbing: false
                    readonly property var place: Clipboard.clamp(
                        shell.clipboardX - monitor.modelData.x, shell.clipboardY - monitor.modelData.y,
                        clipboardCard.implicitWidth, clipboardCard.implicitHeight,
                        monitor.modelData.width, monitor.modelData.height, VitrailTokens.gap("md"))

                    onShownChanged: {
                        if (clipboardLayer.shown) {
                            clipboardLayer.grabbing = true
                            clipboardGrabTimer.restart()
                        } else {
                            clipboardGrabTimer.stop()
                            clipboardLayer.grabbing = false
                        }
                    }

                    Timer {
                        id: clipboardGrabTimer

                        interval: VitrailTokens.duration("fast")
                        onTriggered: clipboardLayer.grabbing = false
                    }

                    screen: monitor.modelData
                    visible: shell.clipboardOpen && (clipboardLayer.here || clipboardLayer.dismissOnly)
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "vitrail-clipboard"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: !clipboardLayer.shown ? WlrKeyboardFocus.None
                                                 : clipboardLayer.grabbing ? WlrKeyboardFocus.Exclusive
                                                 : WlrKeyboardFocus.OnDemand
                    // The whole screen takes the click that closes it.
                    mask: Region {}

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onPressed: if (clipboardLayer.dismissOnly) shell.clipboardOpen = false
                        onClicked: if (clipboardLayer.here) shell.clipboardOpen = false
                    }

                    ClipboardPanel {
                        id: clipboardCard

                        visible: clipboardLayer.here
                        x: clipboardLayer.place.x
                        y: clipboardLayer.place.y
                        active: shell.clipboardOpen
                        opacityLevel: shell.barOpacity
                        entries: shell.clipboardEntries
                        thumbs: shell.clipboardThumbs
                        previews: shell.clipboardPreviews
                        previewOn: shell.prefBool("clipboardPreview", true)
                        screenWidth: monitor.modelData.width
                        screenHeight: monitor.modelData.height
                        emojis: shell.clipboardEmojis
                        recent: shell.clipboardRecent
                        color: shell.clipboardColor
                        colorFormat: shell.clipboardFormat
                        startMode: shell.clipboardMode
                        strings: shell.strings
                        max: Number(shell.prefs.clipboardMax) || 100
                        onPicked: function (id, mode) { shell.pickClip(id, mode) }
                        onRemoveRequested: function (id) { shell.removeClip(id) }
                        onClearRequested: shell.clearClips()
                        onCloseRequested: shell.clipboardOpen = false
                        onThumbRequested: function (id) { shell.requestThumb(id) }
                        onPreviewRequested: function (id) { shell.requestPreview(id) }
                        onEmojiPicked: function (emoji) { shell.pickEmoji(emoji) }
                        onColorCopied: function (text) { shell.copyText(text) }
                        onColorPickRequested: shell.pickColor()
                        onColorFormatPicked: function (format) { shell.clipboardFormat = format }
                        onModeSelected: function (mode) {
                            if (mode === "emoji")
                                shell.ensureEmojis()
                        }
                    }
                }

                // One invisible panel per edge reserves the space the frame
                // covers, so windows never slide under it. On the dock's edge
                // the band the dock covers is added: the dock layer draws
                // outside the exclusive zones (so its coordinates stay screen
                // coordinates) and cannot reserve its own space.
                Variants {
                    model: ["left", "top", "right", "bottom"]

                    delegate: Component {
                        PanelWindow {
                            required property string modelData

                            screen: monitor.modelData
                            anchors {
                                left: modelData !== "right"
                                right: modelData !== "left"
                                top: modelData !== "bottom"
                                bottom: modelData !== "top"
                            }
                            implicitWidth: 1
                            implicitHeight: 1
                            color: "transparent"
                            exclusiveZone: bar.reserve[modelData]
                                           + (dockLayer.reserving && dockLayer.edge === modelData
                                              ? dockLayer.reserved : 0)
                            mask: Region {}
                            WlrLayershell.namespace: "vitrail-reserve"
                        }
                    }
                }

                ScreensaverLayer {
                    screen: monitor.modelData
                    active: Boolean(shell.screensaverState[monitor.modelData.name] && shell.screensaverState[monitor.modelData.name].active)
                    allMonitorsMode: (shell.prefs.screensaverScope || "static") === "all" || shell.screensaverManual
                    style: (shell.screensaverState[monitor.modelData.name] && shell.screensaverState[monitor.modelData.name].style)
                           || shell.prefs.screensaverStyle || "asciiMorph"
                    seed: (shell.screensaverState[monitor.modelData.name] && shell.screensaverState[monitor.modelData.name].seed) || 1
                    paletteMode: shell.prefs.screensaverPalette || "theme"
                    speed: shell.prefNumber("screensaverSpeed", VitrailTokens.ranges.screensaverSpeed.value)
                    showClock: shell.prefBool("screensaverShowClock", true)
                    snapshotPath: (shell.screensaverState[monitor.modelData.name] && shell.screensaverState[monitor.modelData.name].snapshot) || ""
                    wallpaperPath: shell.wallpaperFor(monitor.modelData.name)
                    monoFont: shell.prefs.fontConsole || "monospace"
                    strings: shell.strings
                    onWakeRequested: shell.wakeScreensaver(monitor.modelData.name)
                }
            }
        }
    }
}
