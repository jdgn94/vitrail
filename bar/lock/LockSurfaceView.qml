pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../kit/composed"
import "../kit/clock.js" as Clock
import "../greeting/greeting.js" as GreetingJS
import "../widgets"
import "lock.js" as Lock

Item {
    id: root

    property var strings: ({})
    property string username: ""
    property string monitorName: ""
    property bool primary: true
    property date now: new Date()
    property string language: "en"
    property string wallpaperPath: ""
    property string lockscreenWallpaper: ""
    property bool syncWallpaper: true
    property bool videoPaused: true
    property real blurLevel: 6
    property real dimLevel: 0.3
    property bool privacy: false
    property string lockscreenLayout: ""
    property string desktopLayout: ""
    property bool syncDesktop: false
    property bool syncMonitors: true
    property bool aodEnabled: false
    property bool aodActive: false
    property string aodLayout: ""
    property bool aodSyncMonitors: true
    property real aodBrightness: 0.7
    property bool aodPrivacy: true
    property int aodTick: 0
    property bool authenticating: false
    property string errorText: ""
    property bool capsLock: false
    property string keyboardLayout: "en"
    property bool keyboardOpen: false
    property bool unlocking: false
    property bool pointerActive: true
    property int slideDirX: 0
    property int slideDirY: 0
    property string sharedPassword: ""
    property bool syncingPassword: false
    property var clock: ({})
    property var weather: ({})
    property var resources: ({})
    property var resourcesHistory: null
    property string resourcesUnits: "auto"
    property var timerEngine: null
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
    property var peripheralsSnapshot: ({})
    property string peripheralsHide: ""
    property int peripheralsLow: 20
    property string imageSource: ""
    property var imageFolderCache: ({})

    signal unlockRequested(string password)
    signal aodRequested()
    signal wakeRequested()
    signal powerActionRequested(string key)
    signal userInteracted()
    signal pointerEntered()
    signal passwordEdited(string text)
    signal keyboardOpenToggled(bool open)
    signal keyboardLayoutChangedRequested(string layout)

    readonly property string resolvedWallpaper: Lock.resolveWallpaper(root.syncWallpaper, root.lockscreenWallpaper, root.wallpaperPath)
    readonly property var lockWidgets: Lock.resolveWidgets("lockscreen", root.lockscreenLayout, root.desktopLayout, root.monitorName, root.syncMonitors, root.syncDesktop)
    readonly property var visibleLockWidgets: Lock.filterPrivacyWidgets(root.lockWidgets, root.privacy)
    readonly property bool hasPlacedLockClock: Lock.hasPlacedClock(root.lockWidgets)
    readonly property var aodWidgets: Lock.resolveWidgets("aod", root.aodLayout, "", root.monitorName, root.aodSyncMonitors, false)
    readonly property var visibleAodWidgets: Lock.filterPrivacyWidgets(root.aodWidgets, root.aodPrivacy)
    readonly property var aodOffset: Lock.aodShiftOffset(root.aodTick)

    readonly property string clockFormat: (root.clock && root.clock.format) || "24h"
    readonly property bool clockAmPm: !root.clock || root.clock.amPm !== false
    readonly property string clockDateFormat: (root.clock && root.clock.dateFormat) || "long"
    readonly property string clockDateFormatCustom: (root.clock && root.clock.dateFormatCustom) || ""
    readonly property string clockWidgetStyle: (root.clock && root.clock.style) || "full"
    readonly property string clockAnalogBg: (root.clock && root.clock.analogBg) || "circle"
    readonly property string clockAnalogHands: (root.clock && root.clock.analogHands) || "classic"
    readonly property real clockBgOpacity: root.clock && root.clock.bgOpacity !== undefined ? root.clock.bgOpacity : 1
    readonly property real clockAnalogMargin: root.clock && root.clock.analogMargin !== undefined ? root.clock.analogMargin : 0.5
    readonly property bool clockShowDate: !root.clock || root.clock.showDate !== false
    readonly property bool clockShowSeconds: !root.clock || root.clock.showSeconds !== false
    readonly property string clockFont: (root.clock && root.clock.font) || ""
    readonly property string clockWeight: (root.clock && root.clock.weight) || ""
    readonly property bool clockItalic: !!(root.clock && root.clock.italic)

    opacity: root.unlocking ? 0 : 1

    Behavior on opacity {
        NumberAnimation {
            duration: VitrailTokens.duration("base")
            easing.type: Easing.OutCubic
        }
    }

    function t(key) {
        var value = root.strings ? root.strings[key] : undefined
        return value === undefined ? key : value
    }

    function clearPassword() {
        root.syncingPassword = true
        passwordField.text = ""
        root.syncingPassword = false
        root.passwordEdited("")
        if (root.pointerActive)
            passwordField.forceActiveFocus()
    }

    function focusPassword() {
        passwordField.forceActiveFocus()
    }

    function triggerShake() {
        cardShake.restart()
    }

    function submit() {
        if (root.authenticating || root.aodActive || root.unlocking)
            return
        root.userInteracted()
        root.unlockRequested(passwordField.text)
    }

    function insertPassword(text) {
        if (root.authenticating || root.aodActive || root.unlocking)
            return
        var value = String(text || "")
        if (value === "")
            return
        var current = passwordField.text
        var at = Math.max(0, Math.min(passwordField.cursorPosition, current.length))
        passwordField.text = current.slice(0, at) + value + current.slice(at)
        passwordField.cursorPosition = at + value.length
        passwordField.forceActiveFocus()
        root.userInteracted()
    }

    function pressPasswordKey(name) {
        if (root.authenticating || root.aodActive || root.unlocking)
            return
        root.userInteracted()
        if (name === "BackSpace") {
            let at = Math.max(0, Math.min(passwordField.cursorPosition, passwordField.text.length))
            if (at === 0)
                return
            passwordField.text = passwordField.text.slice(0, at - 1) + passwordField.text.slice(at)
            passwordField.cursorPosition = at - 1
            passwordField.forceActiveFocus()
        } else if (name === "Return") {
            root.submit()
        } else if (name === "Tab") {
            passwordField.forceActiveFocus()
        }
    }

    onAodActiveChanged: {
        aodWakeArea.lastX = -1
        aodWakeArea.lastY = -1
        if (root.aodActive)
            aodOverlay.forceActiveFocus()
        else
            root.focusPassword()
    }

    onKeyboardOpenChanged: {
        if (root.keyboardOpen && !root.aodActive && root.pointerActive)
            passwordField.forceActiveFocus()
    }

    onSharedPasswordChanged: {
        if (passwordField.text !== root.sharedPassword) {
            root.syncingPassword = true
            passwordField.text = root.sharedPassword
            passwordField.cursorPosition = root.sharedPassword.length
            root.syncingPassword = false
        }
    }

    onPointerActiveChanged: {
        if (root.pointerActive) {
            if (passwordField.text !== root.sharedPassword) {
                root.syncingPassword = true
                passwordField.text = root.sharedPassword
                passwordField.cursorPosition = root.sharedPassword.length
                root.syncingPassword = false
            }
            Qt.callLater(function () {
                if (!root.pointerActive)
                    return
                if (root.aodActive)
                    aodOverlay.forceActiveFocus()
                else
                    root.focusPassword()
            })
        }
    }

    Component.onCompleted: {
        if (passwordField.text !== root.sharedPassword) {
            root.syncingPassword = true
            passwordField.text = root.sharedPassword
            passwordField.cursorPosition = root.sharedPassword.length
            root.syncingPassword = false
        }
        if (root.pointerActive && !root.aodActive)
            root.focusPassword()
    }

    HoverHandler {
        id: monitorHover

        onHoveredChanged: if (hovered) root.pointerEntered()
        onPointChanged: {
            if (hovered)
                root.pointerEntered()
            if (!root.aodActive)
                root.userInteracted()
        }
    }

    TapHandler {
        onTapped: {
            root.pointerEntered()
            if (!root.aodActive)
                root.userInteracted()
        }
    }

    // Layer 0 — Background
    Item {
        id: lockBackground

        objectName: "lockBackground"
        anchors.fill: parent
        z: 0

        Rectangle {
            anchors.fill: parent
            color: VitrailTokens.color("surface", "#111318")
        }

        VitrailWallpaper {
            id: wallpaper

            objectName: "lockWallpaper"
            anchors.fill: parent
            source: root.resolvedWallpaper
            paused: root.videoPaused || root.aodActive
            transition: "none"
            visible: root.resolvedWallpaper !== ""
        }

        MultiEffect {
            objectName: "lockWallpaperBlur"
            anchors.fill: wallpaper
            source: wallpaper
            visible: root.blurLevel > 0 && root.resolvedWallpaper !== ""
            blurEnabled: true
            blur: Lock.blurStrength(root.blurLevel)
            blurMax: 48
            autoPaddingEnabled: false
        }

        Rectangle {
            objectName: "lockDimScrim"
            anchors.fill: parent
            color: "#000000"
            opacity: Lock.clampDim(root.dimLevel)
        }
    }

    // Layer 1 & 2 — Active-Monitor Foreground Content (Widgets, Unlock Card, OSK)
    Item {
        id: activeContentLayer

        objectName: "lockActiveContent"
        anchors.fill: parent
        z: 10

        property real presence: root.pointerActive ? 1 : 0
        readonly property real glideReach: 44
        readonly property real glideSign: root.pointerActive ? -1 : 1

        opacity: presence
        visible: presence > 0.001
        enabled: root.pointerActive

        Behavior on presence {
            NumberAnimation {
                duration: VitrailTokens.duration("base")
                easing.type: Easing.OutCubic
            }
        }

        transform: [
            Translate {
                x: (1 - activeContentLayer.presence) * activeContentLayer.glideSign * root.slideDirX * activeContentLayer.glideReach
                y: (1 - activeContentLayer.presence) * activeContentLayer.glideSign * root.slideDirY * activeContentLayer.glideReach
            },
            Scale {
                origin.x: activeContentLayer.width / 2
                origin.y: activeContentLayer.height / 2
                xScale: 0.96 + 0.04 * activeContentLayer.presence
                yScale: 0.96 + 0.04 * activeContentLayer.presence
            }
        ]

        // Layer 1 — Lockscreen Placed Widgets
        Item {
            id: lockWidgetsLayer

        objectName: "lockWidgetsLayer"
        anchors.fill: parent
        visible: !root.aodActive
        z: 10

        Repeater {
            model: root.visibleLockWidgets

            delegate: Item {
                id: widgetSlot

                required property var modelData

                readonly property bool masked: widgetSlot.modelData.masked === true
                readonly property real contentW: widgetSlot.masked ? maskedPill.implicitWidth : placedWidget.implicitWidth
                readonly property real contentH: widgetSlot.masked ? maskedPill.implicitHeight : placedWidget.implicitHeight

                width: contentW
                height: contentH
                x: Math.max(16, Math.min(root.width - widgetSlot.width - 16, Math.round(widgetSlot.modelData.x * root.width)))
                y: Math.max(16, Math.min(root.height - widgetSlot.height - 16, Math.round(widgetSlot.modelData.y * root.height)))

                DesktopWidget {
                    id: placedWidget

                    visible: !widgetSlot.masked
                    width: implicitWidth
                    height: implicitHeight
                    widgetId: widgetSlot.masked ? "" : widgetSlot.modelData.id
                    size: widgetSlot.modelData.size || "md"
                    widgetScale: widgetSlot.modelData.scale !== undefined ? widgetSlot.modelData.scale : 1
                    customWidth: widgetSlot.modelData.w || 0
                    customHeight: widgetSlot.modelData.h || 0
                    style: widgetSlot.modelData.style || ""
                    analogBg: widgetSlot.modelData.analogBg || ""
                    analogHands: widgetSlot.modelData.analogHands || ""
                    bgOpacity: widgetSlot.modelData.bgOpacity !== undefined ? widgetSlot.modelData.bgOpacity : -1
                    edgeMargin: widgetSlot.modelData.edgeMargin !== undefined ? widgetSlot.modelData.edgeMargin : -1
                    showDate: widgetSlot.modelData.showDate !== undefined ? widgetSlot.modelData.showDate : null
                    showSeconds: widgetSlot.modelData.showSeconds !== undefined ? widgetSlot.modelData.showSeconds : null
                    fontFamily: widgetSlot.modelData.font || ""
                    fontWeight: widgetSlot.modelData.weight || ""
                    italic: widgetSlot.modelData.italic === true
                    strings: root.strings
                    now: root.now
                    language: root.language
                    clockFormat: root.clockFormat
                    clockAmPm: root.clockAmPm
                    dateFormat: root.clockDateFormat
                    dateFormatCustom: root.clockDateFormatCustom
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
                    weatherAdaptiveBackdrop: widgetSlot.modelData.adaptiveBackdrop !== undefined ? widgetSlot.modelData.adaptiveBackdrop : null
                    weatherShowDetails: widgetSlot.modelData.showDetails !== undefined ? widgetSlot.modelData.showDetails : null
                    weatherMonochrome: false
                    readings: root.resources
                    resourcesHistory: root.resourcesHistory
                    resourcesUnits: root.resourcesUnits
                    resourcesMetrics: widgetSlot.modelData.resourceMetrics !== undefined ? widgetSlot.modelData.resourceMetrics : null
                    resourcesShowHardware: widgetSlot.modelData.showHardware !== undefined ? widgetSlot.modelData.showHardware : null
                    timerEngine: root.timerEngine
                    calendarEvents: root.calendarEvents
                    calendarOptions: root.calendarOptions
                    calendarFirstDay: widgetSlot.modelData.firstDay || ""
                    calendarShowWeekNumbers: widgetSlot.modelData.showWeekNumbers !== undefined ? widgetSlot.modelData.showWeekNumbers : null
                    calendarShowEvents: widgetSlot.modelData.showEvents !== undefined ? widgetSlot.modelData.showEvents : null
                    calendarInteractive: false
                    focusShowPresets: widgetSlot.modelData.showPresets !== undefined ? widgetSlot.modelData.showPresets : null
                    focusShowPhase: widgetSlot.modelData.showPhase !== undefined ? widgetSlot.modelData.showPhase : null
                    mediaPlayer: root.mediaPlayer
                    mediaPlayers: root.mediaPlayers
                    mediaIndex: root.mediaIndex
                    mediaStyle: root.mediaStyle
                    mediaOptions: root.mediaOptions
                    mediaFramed: true
                    mediaAllowIdleHide: true
                    mediaSliderStyle: widgetSlot.modelData.sliderStyle || ""
                    mediaAdaptiveColors: widgetSlot.modelData.adaptiveColors !== undefined ? widgetSlot.modelData.adaptiveColors : null
                    mediaIdleMode: widgetSlot.modelData.idleMode || ""
                    mediaShowShuffleLoop: widgetSlot.modelData.showShuffleLoop !== undefined ? widgetSlot.modelData.showShuffleLoop : null
                    mediaShowTime: widgetSlot.modelData.showTime !== undefined ? widgetSlot.modelData.showTime : null
                    mediaShowAppChip: widgetSlot.modelData.showAppChip !== undefined ? widgetSlot.modelData.showAppChip : null
                    mediaShowArtist: widgetSlot.modelData.showArtist !== undefined ? widgetSlot.modelData.showArtist : null
                    mediaAnimateArt: widgetSlot.modelData.animateArt !== undefined ? widgetSlot.modelData.animateArt : null
                    mediaMarquee: widgetSlot.modelData.marquee !== undefined ? widgetSlot.modelData.marquee : null
                    notes: root.notes
                    notesVisibleCount: widgetSlot.modelData.visibleCount !== undefined ? widgetSlot.modelData.visibleCount : -1
                    notesShowInput: widgetSlot.modelData.showInput !== undefined ? widgetSlot.modelData.showInput : null
                    notesShowCounter: widgetSlot.modelData.showCounter !== undefined ? widgetSlot.modelData.showCounter : null
                    notesStickyTone: widgetSlot.modelData.stickyTone || ""
                    dailyHabits: root.dailyHabits
                    userName: GreetingJS.formatUserName(root.username)
                    greetingDisplayName: widgetSlot.modelData.displayName || ""
                    greetingShowSummary: widgetSlot.modelData.showSummary !== undefined ? widgetSlot.modelData.showSummary : null
                    greetingShowStreak: widgetSlot.modelData.showStreak !== undefined ? widgetSlot.modelData.showStreak : null
                    greetingShowWeekDots: widgetSlot.modelData.showWeekDots !== undefined ? widgetSlot.modelData.showWeekDots : null
                    privacyMasked: root.privacy
                    countdownEvents: root.countdownEvents
                    countdownShowHours: widgetSlot.modelData.showHours !== undefined ? widgetSlot.modelData.showHours : null
                    countdownShowProgress: widgetSlot.modelData.showProgress !== undefined ? widgetSlot.modelData.showProgress : null
                    countdownShowDate: widgetSlot.modelData.showDate !== undefined ? widgetSlot.modelData.showDate : null
                    countdownInteractive: false
                    worldClockCities: root.worldClockCities
                    worldClockOffsets: root.worldClockOffsets
                    worldClockShowDifference: widgetSlot.modelData.showDifference !== undefined ? widgetSlot.modelData.showDifference : null
                    worldClockShowDayNight: widgetSlot.modelData.showDayNight !== undefined ? widgetSlot.modelData.showDayNight : null
                    worldClockInteractive: false
                    mainBattery: root.mainBattery
                    peripheralsSnapshot: root.peripheralsSnapshot
                    peripheralsHide: root.peripheralsHide
                    peripheralsLow: root.peripheralsLow
                    devicesShowMain: widgetSlot.modelData.showMain !== undefined ? widgetSlot.modelData.showMain : null
                    devicesShowDetails: widgetSlot.modelData.showDetails !== undefined ? widgetSlot.modelData.showDetails : null
                    devicesMonochrome: false
                    imageSource: root.imageSource
                    imagePhotoPath: widgetSlot.modelData.photoPath || ""
                    imagePhotoFiles: (widgetSlot.modelData.photoPath && root.imageFolderCache
                                      && root.imageFolderCache[widgetSlot.modelData.photoPath])
                                     ? root.imageFolderCache[widgetSlot.modelData.photoPath] : []
                    imageFitMode: widgetSlot.modelData.fitMode || ""
                    imageRotationSeconds: widgetSlot.modelData.rotationSeconds !== undefined ? widgetSlot.modelData.rotationSeconds : 0
                    imageCaption: widgetSlot.modelData.caption || ""
                    imageInteractive: false
                }

                VitrailSurface {
                    id: maskedPill

                    objectName: widgetSlot.masked ? ("lockMaskedWidget." + widgetSlot.modelData.id) : ""
                    visible: widgetSlot.masked
                    width: maskedRow.implicitWidth + 2 * VitrailTokens.gap("md")
                    height: maskedRow.implicitHeight + 2 * VitrailTokens.gap("sm")
                    implicitWidth: width
                    implicitHeight: height
                    radius: Math.round(height / 2)

                    RowLayout {
                        id: maskedRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "visibility_off"
                            size: "sm"
                            tone: "muted"
                        }

                        VitrailText {
                            variant: "label"
                            text: root.t("lock.privacy.hidden")
                        }
                    }
                }
            }
        }
    }

    // Layer 2 — Unlock Card & On-Screen Keyboard
    VitrailSurface {
        id: unlockCard

        objectName: "lockUnlockCard"
        readonly property real cardPad: VitrailTokens.gap("lg")
        readonly property real maxUpShift: Math.max(0, (root.height - height) / 2 - VitrailTokens.gap("lg"))
        property real shakeOffset: 0

        z: 20
        visible: !root.aodActive
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.keyboardOpen ? -Math.min(maxUpShift, Math.round(keyboardCard.height * 0.45)) : 0
        width: Math.min(368, Math.max(240, root.width - 48))
        height: unlockContent.implicitHeight + 2 * cardPad
        radius: Math.round(VitrailTokens.radius * 1.4)
        transform: Translate { x: unlockCard.shakeOffset }

        Behavior on anchors.verticalCenterOffset {
            NumberAnimation {
                duration: VitrailTokens.duration("base")
                easing.type: Easing.OutCubic
            }
        }

        SequentialAnimation {
            id: cardShake

            readonly property real reach: VitrailTokens.gap("sm")
            readonly property int step: Math.max(20, Math.round(VitrailTokens.duration("fast") / 2))

            NumberAnimation { target: unlockCard; property: "shakeOffset"; to: -cardShake.reach; duration: cardShake.step }
            NumberAnimation { target: unlockCard; property: "shakeOffset"; to: cardShake.reach; duration: cardShake.step }
            NumberAnimation { target: unlockCard; property: "shakeOffset"; to: -cardShake.reach * 0.6; duration: cardShake.step }
            NumberAnimation { target: unlockCard; property: "shakeOffset"; to: cardShake.reach * 0.6; duration: cardShake.step }
            NumberAnimation { target: unlockCard; property: "shakeOffset"; to: 0; duration: cardShake.step }
        }

        ColumnLayout {
            id: unlockContent

            x: unlockCard.cardPad
            y: unlockCard.cardPad
            width: unlockCard.width - 2 * unlockCard.cardPad
            spacing: VitrailTokens.gap("md")

            ColumnLayout {
                objectName: "lockDefaultClock"
                Layout.fillWidth: true
                visible: !root.hasPlacedLockClock
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Clock.formatTime(root.now, root.clockFormat, root.clockAmPm)
                    font.pixelSize: 44
                    font.weight: Font.Light
                }

                VitrailText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    variant: "label"
                    opacity: 0.75
                    text: Clock.formatDate(root.now, root.clockDateFormat, root.language, root.clockDateFormatCustom)
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 56
                implicitHeight: 56
                radius: 28
                color: {
                    var c = VitrailTokens.color("primary", "#a8c7fa")
                    return Qt.rgba(c.r, c.g, c.b, 0.22)
                }
                border.width: 1
                border.color: {
                    var c = VitrailTokens.color("primary", "#a8c7fa")
                    return Qt.rgba(c.r, c.g, c.b, 0.45)
                }

                VitrailText {
                    anchors.centerIn: parent
                    variant: "title"
                    color: VitrailTokens.color("primary", "#a8c7fa")
                    text: root.username.length > 0 ? root.username.charAt(0).toUpperCase() : "V"
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "subtitle"
                horizontalAlignment: Text.AlignHCenter
                text: root.username
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                VitrailField {
                    id: passwordField

                    objectName: "lockPasswordField"
                    Layout.fillWidth: true
                    type: "password"
                    placeholder: root.t("auth.password")
                    error: root.errorText !== ""
                    enabled: !root.authenticating
                    onAccepted: root.submit()
                    onEscaped: {
                        root.keyboardOpen = false
                        root.keyboardOpenToggled(false)
                    }
                    onTextChanged: {
                        if (!root.syncingPassword) {
                            root.passwordEdited(passwordField.text)
                            root.userInteracted()
                        }
                    }
                }

                VitrailButton {
                    objectName: "lockOskToggle"
                    Layout.alignment: Qt.AlignVCenter
                    variant: root.keyboardOpen ? "tonal" : "plain"
                    tone: root.keyboardOpen ? "primary" : "secondary"
                    icon: "keyboard"
                    onClicked: {
                        root.userInteracted()
                        var nextOpen = !root.keyboardOpen
                        root.keyboardOpen = nextOpen
                        root.keyboardOpenToggled(nextOpen)
                    }
                }
            }

            RowLayout {
                objectName: "lockCapsWarning"
                Layout.alignment: Qt.AlignHCenter
                visible: root.capsLock
                spacing: VitrailTokens.gap("xs")

                VitrailIcon {
                    icon: "warning"
                    size: "sm"
                    tone: "error"
                }

                VitrailText {
                    variant: "label"
                    color: VitrailTokens.color("error", "#ffb4ab")
                    text: root.t("lock.capsLock")
                }
            }

            VitrailText {
                objectName: "lockErrorText"
                Layout.fillWidth: true
                visible: root.errorText !== ""
                variant: "label"
                color: VitrailTokens.color("error", "#ffb4ab")
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.errorText
            }

            VitrailButton {
                objectName: "lockUnlockButton"
                Layout.fillWidth: true
                variant: "flat"
                tone: "primary"
                icon: "lock"
                text: root.authenticating ? root.t("lock.authenticating") : root.t("auth.unlock")
                enabled: !root.authenticating
                onClicked: root.submit()
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: VitrailTokens.gap("xs")

                VitrailButton {
                    objectName: "lockAodButton"
                    visible: root.aodEnabled
                    variant: "plain"
                    size: "sm"
                    tone: "secondary"
                    icon: "bedtime"
                    text: root.t("lock.aod.enter")
                    onClicked: {
                        root.userInteracted()
                        root.aodRequested()
                    }
                }

                VitrailButton {
                    objectName: "lockPower-reboot"
                    variant: "plain"
                    size: "sm"
                    tone: "secondary"
                    icon: "restart_alt"
                    onClicked: {
                        root.userInteracted()
                        root.powerActionRequested("reboot")
                    }
                }

                VitrailButton {
                    objectName: "lockPower-poweroff"
                    variant: "plain"
                    size: "sm"
                    tone: "error"
                    icon: "power_settings_new"
                    onClicked: {
                        root.userInteracted()
                        root.powerActionRequested("poweroff")
                    }
                }
            }
        }
    }

    VitrailSurface {
        id: keyboardCard

        objectName: "lockKeyboardCard"
        readonly property real pad: VitrailTokens.gap("md")

        z: 30
        visible: root.keyboardOpen && !root.aodActive
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: VitrailTokens.gap("lg")
        width: Math.min(root.width - 2 * VitrailTokens.gap("lg"), lockKeyboard.implicitWidth + 2 * pad)
        height: lockKeyboard.implicitHeight + 2 * pad
        radius: VitrailTokens.radius

        MouseArea {
            anchors.fill: parent
        }

        VitrailKeyboard {
            id: lockKeyboard

            objectName: "lockKeyboard"
            anchors.fill: parent
            anchors.margins: keyboardCard.pad
            layout: root.keyboardLayout
            onTyped: function (text) { root.insertPassword(text) }
            onKey: function (name) { root.pressPasswordKey(name) }
            onLayoutRequested: function (layout) {
                root.keyboardLayout = layout
                root.keyboardLayoutChangedRequested(layout)
            }
        }
    }
    }

    // Layer 3 — Monochrome Always-On Display Overlay
    Rectangle {
        id: aodOverlay

        objectName: "lockAodOverlay"
        anchors.fill: parent
        z: 40
        color: "#000000"
        opacity: root.aodActive ? 1 : 0
        visible: opacity > 0.001
        focus: root.aodActive

        Behavior on opacity {
            NumberAnimation {
                duration: VitrailTokens.duration("slow")
                easing.type: Easing.OutCubic
            }
        }

        Keys.onPressed: function (event) {
            if (!root.aodActive)
                return
            event.accepted = true
            root.pointerEntered()
            root.wakeRequested()
        }

        Item {
            id: aodContent

            objectName: "lockAodContent"
            anchors.fill: parent
            opacity: Lock.clampBrightness(root.aodBrightness) * activeContentLayer.presence
            visible: activeContentLayer.presence > 0.001
            transform: [
                Translate {
                    x: root.aodOffset.x + (1 - activeContentLayer.presence) * activeContentLayer.glideSign * root.slideDirX * activeContentLayer.glideReach
                    y: root.aodOffset.y + (1 - activeContentLayer.presence) * activeContentLayer.glideSign * root.slideDirY * activeContentLayer.glideReach
                },
                Scale {
                    origin.x: aodContent.width / 2
                    origin.y: aodContent.height / 2
                    xScale: 0.96 + 0.04 * activeContentLayer.presence
                    yScale: 0.96 + 0.04 * activeContentLayer.presence
                }
            ]

            Repeater {
                model: root.visibleAodWidgets

                delegate: Item {
                    id: aodSlot

                    required property var modelData

                    readonly property bool masked: aodSlot.modelData.masked === true
                    readonly property real contentW: aodSlot.masked ? aodMaskedPill.implicitWidth : aodWidget.implicitWidth
                    readonly property real contentH: aodSlot.masked ? aodMaskedPill.implicitHeight : aodWidget.implicitHeight

                    width: contentW
                    height: contentH
                    x: Math.max(16, Math.min(root.width - aodSlot.width - 16, Math.round(aodSlot.modelData.x * root.width)))
                    y: Math.max(16, Math.min(root.height - aodSlot.height - 16, Math.round(aodSlot.modelData.y * root.height)))

                    DesktopWidget {
                        id: aodWidget

                        visible: !aodSlot.masked
                        width: implicitWidth
                        height: implicitHeight
                        layer.enabled: !aodSlot.masked
                        layer.effect: MultiEffect {
                            saturation: -1.0
                            brightness: 0.25
                        }
                        widgetId: aodSlot.masked ? "" : aodSlot.modelData.id
                        size: aodSlot.modelData.size || "md"
                        widgetScale: aodSlot.modelData.scale !== undefined ? aodSlot.modelData.scale : 1
                        customWidth: aodSlot.modelData.w || 0
                        customHeight: aodSlot.modelData.h || 0
                        style: aodSlot.modelData.style || ""
                        analogBg: aodSlot.modelData.analogBg || ""
                        analogHands: aodSlot.modelData.analogHands || ""
                        bgOpacity: aodSlot.modelData.bgOpacity !== undefined ? aodSlot.modelData.bgOpacity : -1
                        edgeMargin: aodSlot.modelData.edgeMargin !== undefined ? aodSlot.modelData.edgeMargin : -1
                        showDate: aodSlot.modelData.showDate !== undefined ? aodSlot.modelData.showDate : null
                        showSeconds: aodSlot.modelData.showSeconds !== undefined ? aodSlot.modelData.showSeconds : null
                        fontFamily: aodSlot.modelData.font || ""
                        fontWeight: aodSlot.modelData.weight || ""
                        italic: aodSlot.modelData.italic === true
                        strings: root.strings
                        now: root.now
                        language: root.language
                        clockFormat: root.clockFormat
                        clockAmPm: root.clockAmPm
                        dateFormat: root.clockDateFormat
                        dateFormatCustom: root.clockDateFormatCustom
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
                        weatherAdaptiveBackdrop: aodSlot.modelData.adaptiveBackdrop !== undefined ? aodSlot.modelData.adaptiveBackdrop : null
                        weatherShowDetails: aodSlot.modelData.showDetails !== undefined ? aodSlot.modelData.showDetails : null
                        weatherMonochrome: true
                        readings: root.resources
                        resourcesHistory: root.resourcesHistory
                        resourcesUnits: root.resourcesUnits
                        resourcesMetrics: aodSlot.modelData.resourceMetrics !== undefined ? aodSlot.modelData.resourceMetrics : null
                        resourcesShowHardware: aodSlot.modelData.showHardware !== undefined ? aodSlot.modelData.showHardware : null
                        timerEngine: root.timerEngine
                        calendarEvents: root.calendarEvents
                        calendarOptions: root.calendarOptions
                        calendarFirstDay: aodSlot.modelData.firstDay || ""
                        calendarShowWeekNumbers: aodSlot.modelData.showWeekNumbers !== undefined ? aodSlot.modelData.showWeekNumbers : null
                        calendarShowEvents: aodSlot.modelData.showEvents !== undefined ? aodSlot.modelData.showEvents : null
                        calendarInteractive: false
                        focusShowPresets: aodSlot.modelData.showPresets !== undefined ? aodSlot.modelData.showPresets : null
                        focusShowPhase: aodSlot.modelData.showPhase !== undefined ? aodSlot.modelData.showPhase : null
                        mediaPlayer: root.mediaPlayer
                        mediaPlayers: root.mediaPlayers
                        mediaIndex: root.mediaIndex
                        mediaStyle: root.mediaStyle
                        mediaOptions: root.mediaOptions
                        mediaFramed: true
                        mediaAllowIdleHide: true
                        mediaSliderStyle: aodSlot.modelData.sliderStyle || ""
                        mediaAdaptiveColors: aodSlot.modelData.adaptiveColors !== undefined ? aodSlot.modelData.adaptiveColors : null
                        mediaIdleMode: aodSlot.modelData.idleMode || ""
                        mediaShowShuffleLoop: aodSlot.modelData.showShuffleLoop !== undefined ? aodSlot.modelData.showShuffleLoop : null
                        mediaShowTime: aodSlot.modelData.showTime !== undefined ? aodSlot.modelData.showTime : null
                        mediaShowAppChip: aodSlot.modelData.showAppChip !== undefined ? aodSlot.modelData.showAppChip : null
                        mediaShowArtist: aodSlot.modelData.showArtist !== undefined ? aodSlot.modelData.showArtist : null
                        mediaAnimateArt: aodSlot.modelData.animateArt !== undefined ? aodSlot.modelData.animateArt : null
                        mediaMarquee: aodSlot.modelData.marquee !== undefined ? aodSlot.modelData.marquee : null
                        notes: root.notes
                        countdownEvents: root.countdownEvents
                        countdownShowHours: aodSlot.modelData.showHours !== undefined ? aodSlot.modelData.showHours : null
                        countdownShowProgress: aodSlot.modelData.showProgress !== undefined ? aodSlot.modelData.showProgress : null
                        countdownShowDate: aodSlot.modelData.showDate !== undefined ? aodSlot.modelData.showDate : null
                        countdownInteractive: false
                        worldClockCities: root.worldClockCities
                        worldClockOffsets: root.worldClockOffsets
                        worldClockShowDifference: aodSlot.modelData.showDifference !== undefined ? aodSlot.modelData.showDifference : null
                        worldClockShowDayNight: aodSlot.modelData.showDayNight !== undefined ? aodSlot.modelData.showDayNight : null
                        worldClockInteractive: false
                        mainBattery: root.mainBattery
                        peripheralsSnapshot: root.peripheralsSnapshot
                        peripheralsHide: root.peripheralsHide
                        peripheralsLow: root.peripheralsLow
                        devicesShowMain: aodSlot.modelData.showMain !== undefined ? aodSlot.modelData.showMain : null
                        devicesShowDetails: aodSlot.modelData.showDetails !== undefined ? aodSlot.modelData.showDetails : null
                        devicesMonochrome: true
                        privacyMasked: root.aodPrivacy
                        imageSource: root.imageSource
                    }

                    Rectangle {
                        id: aodMaskedPill

                        objectName: aodSlot.masked ? ("lockAodMaskedWidget." + aodSlot.modelData.id) : ""
                        visible: aodSlot.masked
                        width: aodMaskedRow.implicitWidth + 2 * VitrailTokens.gap("md")
                        height: aodMaskedRow.implicitHeight + 2 * VitrailTokens.gap("sm")
                        implicitWidth: width
                        implicitHeight: height
                        radius: Math.round(height / 2)
                        color: "#000000"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.35)

                        RowLayout {
                            id: aodMaskedRow

                            anchors.centerIn: parent
                            spacing: VitrailTokens.gap("xs")

                            VitrailIcon {
                                icon: "visibility_off"
                                size: "sm"
                                color: "#ffffff"
                            }

                            VitrailText {
                                variant: "label"
                                color: "#ffffff"
                                text: root.t("lock.privacy.hidden")
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                objectName: "lockAodDefaultClock"
                anchors.centerIn: parent
                visible: root.aodWidgets.length === 0
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    Layout.alignment: Qt.AlignHCenter
                    color: "#ffffff"
                    text: Clock.formatTime(root.now, root.clockFormat, root.clockAmPm)
                    font.pixelSize: 56
                    font.weight: Font.Light
                }

                VitrailText {
                    Layout.alignment: Qt.AlignHCenter
                    variant: "label"
                    color: "#ffffff"
                    opacity: 0.75
                    text: Clock.formatDate(root.now, root.clockDateFormat, root.language, root.clockDateFormatCustom)
                }

                VitrailIcon {
                    Layout.alignment: Qt.AlignHCenter
                    icon: "lock"
                    size: "sm"
                    color: "#ffffff"
                    opacity: 0.65
                }
            }
        }

        MouseArea {
            id: aodWakeArea

            objectName: "lockAodWakeArea"
            anchors.fill: parent
            enabled: root.aodActive
            hoverEnabled: true

            property real lastX: -1
            property real lastY: -1

            onEntered: root.pointerEntered()
            onClicked: {
                root.pointerEntered()
                root.wakeRequested()
            }
            onPressed: function (mouse) {
                lastX = mouse.x
                lastY = mouse.y
            }
            onPositionChanged: function (mouse) {
                if (lastX < 0) {
                    lastX = mouse.x
                    lastY = mouse.y
                    return
                }
                if (Math.hypot(mouse.x - lastX, mouse.y - lastY) > 12) {
                    lastX = mouse.x
                    lastY = mouse.y
                    root.pointerEntered()
                    root.wakeRequested()
                }
            }
        }
    }
}
