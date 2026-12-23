pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import "../kit"
import "lock.js" as Lock

Scope {
    id: root

    property bool locked: false
    property bool aodActive: false
    property var strings: ({})
    property string username: Quickshell.env("USER") || ""
    property string language: "en"
    property var wallpaperFor: function (name) { return "" }
    property string lockscreenWallpaper: ""
    property bool syncWallpaper: true
    property bool videoPaused: true
    property real blurLevel: 6
    property real dimLevel: 0.3
    property bool privacy: false
    property string lockscreenLayout: ""
    property string desktopLayout: ""
    property bool syncMonitors: true
    property string fieldStyle: "outline"
    property string fieldMask: "shapes"
    property string cardStyle: "glass"
    property real cardOpacity: 1.0
    property string fieldPlaceholder: ""
    property bool showUser: true
    property string avatarPath: ""
    property string systemAvatarPath: ""
    property string avatarShape: "circle"
    property string avatarSize: "md"
    property string avatarLayout: "top"
    property bool aodEnabled: false
    property string aodLayout: ""
    property bool aodSyncMonitors: true
    property real aodBrightness: 0.7
    property bool aodPrivacy: true
    property int aodTimeout: 15
    property string keyboardLayout: "en"
    property var clock: ({})
    property var weather: ({})
    property var resourcesData: ({})
    property var resourcesHistory: null
    property string resourcesUnits: "auto"
    property var timerEngine: null
    property bool recording: false
    property real recordStarted: 0
    property var downloadsSnapshot: ({})
    property var notificationRows: []
    property var calendarEvents: []
    property var calendarOptions: ({})
    property var mediaPlayer: null
    property var mediaPlayers: []
    property int mediaIndex: 0
    property string mediaStyle: "disc"
    property var mediaOptions: ({})
    property string notes: ""
    property string dailyHabits: ""
    property string countdownEvents: ""
    property string worldClockCities: ""
    property var worldClockOffsets: ({})
    property var mainBattery: ({})
    property string networkKind: "wifi"
    property bool vpnOn: false
    property string activeModeName: ""
    property var privacySnapshot: ({})
    property var peripheralsSnapshot: ({})
    property string peripheralsHide: ""
    property int peripheralsLow: 20
    property string imageSource: ""
    property var imageFolderCache: ({})

    property bool authenticating: false
    property bool unlocking: false
    property string errorText: ""
    property string pendingPassword: ""
    property int failedRevision: 0
    property int aodTick: 0
    property date now: new Date()
    property string initialMonitor: ""
    property string activeMonitor: ""
    property int slideDirX: 0
    property int slideDirY: 0
    property string sharedPassword: ""
    property bool sharedKeyboardOpen: false
    property string sharedKeyboardLayout: root.keyboardLayout

    signal unlocked()
    signal powerActionRequested(string key)
    signal notificationDismissRequested(string nid)
    signal notificationClearGroupRequested(string groupKey)
    signal calendarOpenAppRequested()
    signal calendarSyncRequested()

    function t(key) {
        var value = root.strings ? root.strings[key] : undefined
        return value === undefined ? key : value
    }

    function screenByName(name) {
        if (!name)
            return null
        var list = Quickshell.screens
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].name === name)
                return list[i]
        }
        return null
    }

    function activateMonitor(screenObj) {
        if (!screenObj || !screenObj.name || screenObj.name === root.activeMonitor)
            return
        var prev = root.screenByName(root.activeMonitor)
        var dir = Lock.transferDirection(prev, screenObj)
        root.slideDirX = dir.x
        root.slideDirY = dir.y
        root.activeMonitor = screenObj.name
    }

    function submitPassword(password) {
        if (!root.locked || root.authenticating || root.unlocking)
            return
        if (pam.active)
            pam.abort()
        root.errorText = ""
        root.authenticating = true
        root.pendingPassword = String(password || "")
        if (!pam.start()) {
            root.pendingPassword = ""
            root.authenticating = false
            root.errorText = Lock.formatError("error", "", root.t)
            root.failedRevision++
        }
    }

    onLockedChanged: {
        if (root.locked) {
            root.authenticating = false
            root.unlocking = false
            root.errorText = ""
            root.pendingPassword = ""
            root.aodTick = 0
            root.now = new Date()
            root.activeMonitor = root.initialMonitor !== ""
                ? root.initialMonitor
                : (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "")
            root.slideDirX = 0
            root.slideDirY = 0
            root.sharedPassword = ""
            root.sharedKeyboardOpen = false
            root.sharedKeyboardLayout = root.keyboardLayout
        } else {
            if (pam.active)
                pam.abort()
            root.pendingPassword = ""
            root.sharedPassword = ""
            root.sharedKeyboardOpen = false
            root.authenticating = false
            root.unlocking = false
            root.errorText = ""
            root.aodActive = false
        }
    }

    Timer {
        id: clockTimer

        interval: 1000
        repeat: true
        running: root.locked
        onTriggered: root.now = new Date()
    }

    Timer {
        id: aodDriftTimer

        interval: 60000
        repeat: true
        running: root.locked && root.aodActive
        onTriggered: root.aodTick++
    }

    Timer {
        id: unlockFinish

        interval: VitrailTokens.duration("fast")
        onTriggered: {
            root.unlocking = false
            root.aodActive = false
            root.unlocked()
        }
    }

    IdleMonitor {
        id: aodIdle

        enabled: root.locked && root.aodEnabled && !root.aodActive && !root.authenticating && !root.unlocking
        timeout: Math.max(5, Number(root.aodTimeout) || 15)
        respectInhibitors: false
        onIsIdleChanged: {
            if (isIdle && root.locked && root.aodEnabled && !root.aodActive && !root.authenticating && !root.unlocking)
                root.aodActive = true
        }
    }

    PamContext {
        id: pam

        config: "login"
        user: root.username

        onPamMessage: {
            if (pam.responseRequired) {
                const secret = root.pendingPassword
                root.pendingPassword = ""
                pam.respond(secret)
            } else if (pam.messageIsError && pam.message !== "") {
                root.errorText = pam.message
            }
        }

        onCompleted: function (result) {
            root.pendingPassword = ""
            root.sharedPassword = ""
            root.authenticating = false
            if (result === PamResult.Success) {
                root.errorText = ""
                root.unlocking = true
                unlockFinish.restart()
            } else {
                const kind = result === PamResult.MaxTries ? "maxTries"
                         : result === PamResult.Error ? "error"
                         : "failed"
                root.errorText = Lock.formatError(kind, pam.messageIsError ? pam.message : "", root.t)
                root.failedRevision++
            }
        }

        onError: function (err) {
            root.pendingPassword = ""
            root.sharedPassword = ""
            root.authenticating = false
            root.errorText = Lock.formatError("error", PamError.toString(err), root.t)
            root.failedRevision++
        }
    }

    WlSessionLock {
        id: sessionLock

        locked: root.locked

        WlSessionLockSurface {
            id: lockSurface

            readonly property bool isPointerMonitor: root.activeMonitor === "" || (lockSurface.screen !== null && lockSurface.screen.name === root.activeMonitor)

            color: "#000000"

            LockSurfaceView {
                id: surfaceView

                anchors.fill: parent
                pointerActive: lockSurface.isPointerMonitor
                slideDirX: root.slideDirX
                slideDirY: root.slideDirY
                sharedPassword: root.sharedPassword
                strings: root.strings
                username: root.username
                monitorName: lockSurface.screen ? lockSurface.screen.name : ""
                now: root.now
                language: root.language
                wallpaperPath: root.wallpaperFor ? root.wallpaperFor(lockSurface.screen ? lockSurface.screen.name : "") : ""
                lockscreenWallpaper: root.lockscreenWallpaper
                syncWallpaper: root.syncWallpaper
                videoPaused: root.videoPaused
                blurLevel: root.blurLevel
                dimLevel: root.dimLevel
                privacy: root.privacy
                lockscreenLayout: root.lockscreenLayout
                desktopLayout: root.desktopLayout
                syncMonitors: root.syncMonitors
                fieldStyle: root.fieldStyle
                fieldMask: root.fieldMask
                cardStyle: root.cardStyle
                cardOpacity: root.cardOpacity
                fieldPlaceholder: root.fieldPlaceholder
                showUser: root.showUser
                avatarPath: root.avatarPath
                systemAvatarPath: root.systemAvatarPath
                avatarShape: root.avatarShape
                avatarSize: root.avatarSize
                avatarLayout: root.avatarLayout
                aodEnabled: root.aodEnabled
                aodActive: root.aodActive
                aodLayout: root.aodLayout
                aodSyncMonitors: root.aodSyncMonitors
                aodBrightness: root.aodBrightness
                aodPrivacy: root.aodPrivacy
                aodTick: root.aodTick
                authenticating: root.authenticating
                errorText: root.errorText
                keyboardLayout: root.sharedKeyboardLayout
                keyboardOpen: root.sharedKeyboardOpen
                unlocking: root.unlocking
                clock: root.clock
                weather: root.weather
                resources: root.resourcesData
                resourcesHistory: root.resourcesHistory
                resourcesUnits: root.resourcesUnits
                timerEngine: root.timerEngine
                recording: root.recording
                recordStarted: root.recordStarted
                downloadsSnapshot: root.downloadsSnapshot
                notificationRows: root.notificationRows
                calendarEvents: root.calendarEvents
                calendarOptions: root.calendarOptions
                mediaPlayer: root.mediaPlayer
                mediaPlayers: root.mediaPlayers
                mediaIndex: root.mediaIndex
                mediaStyle: root.mediaStyle
                mediaOptions: root.mediaOptions
                notes: root.notes
                dailyHabits: root.dailyHabits
                countdownEvents: root.countdownEvents
                worldClockCities: root.worldClockCities
                worldClockOffsets: root.worldClockOffsets
                mainBattery: root.mainBattery
                networkKind: root.networkKind
                vpnOn: root.vpnOn
                activeModeName: root.activeModeName
                privacySnapshot: root.privacySnapshot
                peripheralsSnapshot: root.peripheralsSnapshot
                peripheralsHide: root.peripheralsHide
                peripheralsLow: root.peripheralsLow
                imageSource: root.imageSource
                imageFolderCache: root.imageFolderCache

                onPointerEntered: root.activateMonitor(lockSurface.screen)
                onPasswordEdited: function (text) { if (lockSurface.isPointerMonitor) root.sharedPassword = text }
                onKeyboardOpenToggled: function (open) { root.sharedKeyboardOpen = open }
                onKeyboardLayoutChangedRequested: function (layout) { root.sharedKeyboardLayout = layout }
                onUnlockRequested: function (password) { root.submitPassword(password) }
                onAodRequested: { if (root.aodEnabled) root.aodActive = true }
                onWakeRequested: {
                    root.activateMonitor(lockSurface.screen)
                    root.aodActive = false
                    surfaceView.focusPassword()
                }
                onPowerActionRequested: function (key) { root.powerActionRequested(key) }
                onNotificationDismissRequested: function (nid) { root.notificationDismissRequested(nid) }
                onNotificationClearGroupRequested: function (groupKey) { root.notificationClearGroupRequested(groupKey) }
            }

            Connections {
                target: root

                function onFailedRevisionChanged() {
                    surfaceView.clearPassword()
                    if (lockSurface.isPointerMonitor)
                        surfaceView.triggerShake()
                }

                function onSharedKeyboardOpenChanged() {
                    surfaceView.keyboardOpen = root.sharedKeyboardOpen
                }

                function onSharedKeyboardLayoutChanged() {
                    surfaceView.keyboardLayout = root.sharedKeyboardLayout
                }
            }

            Component.onCompleted: Qt.callLater(function () {
                if (lockSurface.isPointerMonitor && !root.aodActive)
                    surfaceView.focusPassword()
            })
        }
    }
}
