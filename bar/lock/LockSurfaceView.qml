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

    signal unlockRequested(string password)
    signal aodRequested()
    signal wakeRequested()
    signal powerActionRequested(string key)
    signal notificationDismissRequested(string nid)
    signal notificationClearGroupRequested(string groupKey)
    signal userInteracted()
    signal pointerEntered()
    signal passwordEdited(string text)
    signal keyboardOpenToggled(bool open)
    signal keyboardLayoutChangedRequested(string layout)

    readonly property string resolvedWallpaper: Lock.resolveWallpaper(root.syncWallpaper, root.lockscreenWallpaper, root.wallpaperPath)
    readonly property var lockWidgets: Lock.resolveWidgets("lockscreen", root.lockscreenLayout, root.monitorName, root.syncMonitors)
    readonly property var visibleLockWidgets: Lock.filterPrivacyWidgets(root.lockWidgets, root.privacy)
    readonly property bool hasPlacedLockClock: Lock.hasPlacedClock(root.lockWidgets)
    readonly property var aodWidgets: Lock.resolveWidgets("aod", root.aodLayout, root.monitorName, root.aodSyncMonitors)
    readonly property var visibleAodWidgets: Lock.filterPrivacyWidgets(root.aodWidgets, root.aodPrivacy)
    readonly property var morphWidgets: Lock.mergeTransitionWidgets(root.visibleLockWidgets, root.visibleAodWidgets)
    readonly property var unlockEntry: {
        for (var i = 0; i < root.lockWidgets.length; i++) {
            if (root.lockWidgets[i] && root.lockWidgets[i].id === "unlock")
                return root.lockWidgets[i]
        }
        return Lock.ensureUnlockWidget([])[0]
    }
    readonly property var aodOffset: Lock.aodShiftOffset(root.aodTick)
    readonly property string effectiveFieldStyle: (["outline", "filled", "pill", "minimal"].indexOf(root.fieldStyle) >= 0)
                                                  ? root.fieldStyle : "outline"
    readonly property string effectiveFieldMask: (["shapes", "dots", "hidden"].indexOf(root.fieldMask) >= 0)
                                                 ? root.fieldMask : "shapes"
    readonly property string effectiveCardStyle: {
        var placedStyle = root.unlockEntry && root.unlockEntry.style ? String(root.unlockEntry.style) : ""
        if (Lock.CARD_STYLES.indexOf(placedStyle) >= 0)
            return placedStyle
        return Lock.normalizeCardStyle(root.cardStyle)
    }
    readonly property var cardMeta: Lock.cardMetrics(root.effectiveCardStyle)
    readonly property string effectiveAvatarShape: Lock.normalizeAvatarShape(root.avatarShape)
    readonly property string effectiveAvatarSize: Lock.normalizeAvatarSize(root.avatarSize)
    readonly property string effectiveAvatarLayout: Lock.normalizeAvatarLayout(root.avatarLayout)
    readonly property bool avatarSideBySide: root.showUser && root.effectiveAvatarLayout !== "top"
    readonly property real effectiveCardOpacity: {
        var placedOp = root.unlockEntry && root.unlockEntry.bgOpacity !== undefined
                       ? Number(root.unlockEntry.bgOpacity) : -1
        var raw = (isFinite(placedOp) && placedOp >= 0) ? placedOp : Number(root.cardOpacity)
        return Math.max(0, Math.min(1, isFinite(raw) ? raw : 1))
    }
    readonly property string effectiveFieldPlaceholder: String(root.fieldPlaceholder || "").trim() !== ""
                                                        ? String(root.fieldPlaceholder).trim() : root.t("auth.password")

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

        // Layer 1 placeholder (unified morphing widgets live in lockMorphWidgetsLayer at z: 45
        // so shared widgets glide seamlessly across Lockscreen ↔ AOD above the black AOD scrim).
        Item {
            id: lockWidgetsLayer

            objectName: "lockWidgetsLayer"
            anchors.fill: parent
            visible: false
        }

    // Layer 2 — Unlock Card & On-Screen Keyboard
    VitrailSurface {
        id: unlockCard

        objectName: "lockUnlockCard"
        readonly property real cardPad: root.cardMeta.pad
        readonly property real maxUpShift: Math.max(0, (root.height - height) / 2 - VitrailTokens.gap("lg"))
        readonly property real sideAvatarW: root.avatarSideBySide
                                            ? Lock.avatarPixelSize(root.effectiveAvatarSize)
                                              + (root.cardMeta.bento ? 2 * VitrailTokens.gap("md") : 0)
                                              + VitrailTokens.gap("lg")
                                            : 0
        readonly property real desiredWidth: root.cardMeta.width + sideAvatarW
        property real shakeOffset: 0

        z: 20
        enabled: !root.aodActive
        visible: aodOverlay.opacity < 0.999
        readonly property real baseX: root.unlockEntry && root.unlockEntry.x !== undefined
                                      ? Math.max(16, Math.min(root.width - width - 16, Math.round(root.unlockEntry.x * root.width)))
                                      : Math.round((root.width - width) / 2)
        readonly property real baseY: root.unlockEntry && root.unlockEntry.y !== undefined
                                      ? Math.max(16, Math.min(root.height - height - 16, Math.round(root.unlockEntry.y * root.height)))
                                      : Math.round((root.height - height) / 2)
        x: unlockCard.baseX
        y: Math.max(16, unlockCard.baseY - (root.keyboardOpen ? Math.min(maxUpShift, Math.round(keyboardCard.height * 0.45)) : 0))
        width: Math.min(unlockCard.desiredWidth, Math.max(240, root.width - 48))
        height: unlockContent.implicitHeight + 2 * cardPad
        radius: root.cardMeta.pill ? Math.min(height / 2, VitrailTokens.radius * 2) : Math.round(VitrailTokens.radius * root.cardMeta.radiusScale)
        opacityLevel: VitrailTokens.opacity * root.effectiveCardOpacity * root.cardMeta.fillScale
        transform: Translate { x: unlockCard.shakeOffset }

        Behavior on y {
            NumberAnimation {
                duration: VitrailTokens.duration("base")
                easing.type: Easing.OutCubic
            }
        }

        // Card style border overlay (spotlight / bento / bordered / compact / glass).
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            visible: root.cardMeta.borderWidth > 0 && root.effectiveCardOpacity > 0.05
            border.width: root.cardMeta.borderWidth
            border.color: {
                var c = VitrailTokens.color(root.cardMeta.borderRole, "#a8c7fa")
                return Qt.rgba(c.r, c.g, c.b, root.cardMeta.borderAlpha)
            }
        }

        // Spotlight top accent sheen.
        Rectangle {
            visible: root.cardMeta.glow && root.effectiveCardOpacity > 0.05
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

            GridLayout {
                Layout.fillWidth: true
                columns: root.avatarSideBySide ? 2 : 1
                rowSpacing: VitrailTokens.gap("md")
                columnSpacing: VitrailTokens.gap("lg")

                // Bento-aware avatar + optional username compartment.
                Rectangle {
                    id: avatarTile

                    objectName: "lockAvatarContainer"
                    visible: root.showUser
                    Layout.row: root.avatarSideBySide ? 0 : 0
                    Layout.column: root.effectiveAvatarLayout === "right" ? 1 : 0
                    Layout.fillWidth: !root.avatarSideBySide && root.cardMeta.bento
                    Layout.fillHeight: root.avatarSideBySide && root.cardMeta.bento
                    Layout.alignment: root.avatarSideBySide ? Qt.AlignVCenter : Qt.AlignHCenter
                    implicitWidth: avatarTileCol.implicitWidth + (root.cardMeta.bento ? 2 * VitrailTokens.gap("md") : 0)
                    implicitHeight: avatarTileCol.implicitHeight + (root.cardMeta.bento ? 2 * VitrailTokens.gap("md") : 0)
                    radius: Math.round(VitrailTokens.radius * 1.1)
                    color: root.cardMeta.bento
                           ? VitrailTokens.solid("foreground", 0.06, VitrailTokens.color("surfaceHigh", "#282a2f"))
                           : "transparent"
                    border.width: root.cardMeta.bento ? 1 : 0
                    border.color: VitrailTokens.solid("foreground", 0.10)

                    ColumnLayout {
                        id: avatarTileCol

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        UnlockAvatar {
                            id: unlockAvatar

                            objectName: "lockUnlockAvatar"
                            Layout.alignment: Qt.AlignHCenter
                            avatarPath: root.avatarPath
                            systemAvatarPath: root.systemAvatarPath
                            shape: root.effectiveAvatarShape
                            sizeKey: root.effectiveAvatarSize
                            primary: VitrailTokens.color("primary", "#a8c7fa")
                            accentForeground: VitrailTokens.color("accentForeground", "#111318")
                        }

                        VitrailText {
                            Layout.alignment: Qt.AlignHCenter
                            visible: root.showUser && (!root.avatarSideBySide || root.cardMeta.bento)
                                     && root.effectiveCardStyle !== "compact"
                            variant: root.cardMeta.bento ? "label" : "subtitle"
                            fontWeight: root.cardMeta.bento ? "bold" : "medium"
                            horizontalAlignment: Text.AlignHCenter
                            text: root.username
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.row: root.avatarSideBySide ? 0 : 1
                    Layout.column: root.effectiveAvatarLayout === "right" ? 0 : (root.avatarSideBySide ? 1 : 0)
                    Layout.alignment: Qt.AlignVCenter
                    spacing: VitrailTokens.gap("md")

                    VitrailText {
                        Layout.fillWidth: true
                        visible: root.showUser && root.avatarSideBySide && !root.cardMeta.bento
                                 && root.effectiveCardStyle !== "compact"
                        variant: "subtitle"
                        horizontalAlignment: root.effectiveAvatarLayout === "right" ? Text.AlignRight : Text.AlignLeft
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
                            variant: root.effectiveFieldStyle
                            maskMode: root.effectiveFieldMask
                            placeholder: root.effectiveFieldPlaceholder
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
                }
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

                    readonly property bool masked: aodSlot.modelData.masked === true && aodSlot.modelData.id !== "glance" && aodSlot.modelData.id !== "lockNotifications"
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
                        ownerText: aodSlot.modelData.ownerText || ""
                        ownerIcon: aodSlot.modelData.ownerIcon || "info"
                        ownerMonochrome: true
                        chargingOnlyWhenCharging: aodSlot.modelData.onlyWhenCharging !== undefined ? aodSlot.modelData.onlyWhenCharging : null
                        chargingShowEta: aodSlot.modelData.showEta !== undefined ? aodSlot.modelData.showEta : null
                        chargingMonochrome: true
                        lockStatusCapsLock: root.capsLock
                        lockStatusKeyboardLayout: root.keyboardLayout
                        lockStatusNetworkKind: root.networkKind
                        lockStatusVpnOn: root.vpnOn
                        lockStatusActiveModeName: root.activeModeName
                        lockStatusPrivacySnapshot: root.privacySnapshot
                        lockStatusItems: (aodSlot.modelData.statusItems && aodSlot.modelData.statusItems.length > 0) ? aodSlot.modelData.statusItems : []
                        lockStatusShowInactive: aodSlot.modelData.showInactive !== undefined ? aodSlot.modelData.showInactive : null
                        lockStatusMonochrome: true
                        glanceShowDate: aodSlot.modelData.showDate !== undefined ? aodSlot.modelData.showDate : null
                        glanceShowWeather: aodSlot.modelData.showWeather !== undefined ? aodSlot.modelData.showWeather : null
                        glanceShowEvent: aodSlot.modelData.showEvent !== undefined ? aodSlot.modelData.showEvent : null
                        glanceMonochrome: true
                        liveRecording: root.recording
                        liveRecordStarted: root.recordStarted
                        liveDownloadsSnapshot: root.downloadsSnapshot
                        liveShowRecording: aodSlot.modelData.showRecording !== undefined ? aodSlot.modelData.showRecording : null
                        liveShowTimers: aodSlot.modelData.showTimers !== undefined ? aodSlot.modelData.showTimers : null
                        liveShowDownloads: aodSlot.modelData.showDownloads !== undefined ? aodSlot.modelData.showDownloads : null
                        liveMonochrome: true
                        lockNotifRows: root.notificationRows
                        lockNotifContentMode: aodSlot.modelData.contentMode || "minimal"
                        lockNotifImportantMode: aodSlot.modelData.importantMode || "full"
                        lockNotifOnlyImportant: aodSlot.modelData.onlyImportant !== undefined ? aodSlot.modelData.onlyImportant : null
                        lockNotifGroupByApp: aodSlot.modelData.groupByApp !== undefined ? aodSlot.modelData.groupByApp : null
                        lockNotifMaxItems: aodSlot.modelData.maxItems !== undefined ? aodSlot.modelData.maxItems : 3
                        lockNotifShowBody: aodSlot.modelData.showBody !== undefined ? aodSlot.modelData.showBody : null
                        lockNotifShowDismiss: false
                        lockNotifMonochrome: true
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

    // Layer 4 — Unified Animated Widgets Layer (Lockscreen ↔ AOD morphing):
    // Widgets present on both surfaces glide smoothly (x, y) to their target
    // coordinates and switch monochrome/color; single-surface widgets fade and
    // scale smoothly in/out.
    Item {
        id: lockMorphWidgetsLayer

        objectName: "lockMorphWidgetsLayer"
        anchors.fill: parent
        z: 45
        opacity: activeContentLayer.presence
        visible: activeContentLayer.presence > 0.001

        Repeater {
            model: root.morphWidgets

            delegate: Item {
                id: morphSlot

                required property var modelData

                readonly property bool hasLock: morphSlot.modelData.lock !== null
                readonly property bool hasAod: morphSlot.modelData.aod !== null
                readonly property bool isShared: morphSlot.hasLock && morphSlot.hasAod
                readonly property var activeEntry: (root.aodActive && morphSlot.hasAod)
                                                   ? morphSlot.modelData.aod
                                                   : (morphSlot.modelData.lock || morphSlot.modelData.aod)
                readonly property bool presentOnCurrent: root.aodActive ? morphSlot.hasAod : morphSlot.hasLock
                readonly property bool useAodStyle: root.aodActive && morphSlot.hasAod
                readonly property bool masked: morphSlot.activeEntry && morphSlot.activeEntry.masked === true && morphSlot.modelData.id !== "glance" && morphSlot.modelData.id !== "lockNotifications"
                readonly property real contentW: morphSlot.masked ? morphMaskedPill.implicitWidth : morphWidget.implicitWidth
                readonly property real contentH: morphSlot.masked ? morphMaskedPill.implicitHeight : morphWidget.implicitHeight
                readonly property real baseX: Math.max(16, Math.min(root.width - morphSlot.contentW - 16,
                                                                    Math.round((morphSlot.activeEntry ? morphSlot.activeEntry.x : 0) * root.width)))
                readonly property real baseY: Math.max(16, Math.min(root.height - morphSlot.contentH - 16,
                                                                    Math.round((morphSlot.activeEntry ? morphSlot.activeEntry.y : 0) * root.height)))

                objectName: "lockMorphWidget." + morphSlot.modelData.id
                width: contentW
                height: contentH
                x: morphSlot.baseX + (morphSlot.useAodStyle ? root.aodOffset.x : 0)
                y: morphSlot.baseY + (morphSlot.useAodStyle ? root.aodOffset.y : 0)
                opacity: morphSlot.presentOnCurrent
                         ? (morphSlot.useAodStyle ? Lock.clampBrightness(root.aodBrightness) : 1.0)
                         : 0.0
                scale: morphSlot.presentOnCurrent ? 1.0 : 0.94
                visible: opacity > 0.005

                Behavior on x {
                    NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutCubic }
                }
                Behavior on y {
                    NumberAnimation { duration: VitrailTokens.duration("slow"); easing.type: Easing.OutCubic }
                }
                Behavior on opacity {
                    NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                }

                DesktopWidget {
                    id: morphWidget

                    visible: !morphSlot.masked
                    width: implicitWidth
                    height: implicitHeight
                    widgetId: morphSlot.masked || !morphSlot.activeEntry ? "" : morphSlot.activeEntry.id
                    size: morphSlot.activeEntry && morphSlot.activeEntry.size ? morphSlot.activeEntry.size : "md"
                    widgetScale: morphSlot.activeEntry && morphSlot.activeEntry.scale !== undefined ? morphSlot.activeEntry.scale : 1
                    customWidth: morphSlot.activeEntry ? (morphSlot.activeEntry.w || 0) : 0
                    customHeight: morphSlot.activeEntry ? (morphSlot.activeEntry.h || 0) : 0
                    style: morphSlot.activeEntry ? (morphSlot.activeEntry.style || "") : ""
                    analogBg: morphSlot.activeEntry ? (morphSlot.activeEntry.analogBg || "") : ""
                    analogHands: morphSlot.activeEntry ? (morphSlot.activeEntry.analogHands || "") : ""
                    bgOpacity: morphSlot.activeEntry && morphSlot.activeEntry.bgOpacity !== undefined ? morphSlot.activeEntry.bgOpacity : -1
                    edgeMargin: morphSlot.activeEntry && morphSlot.activeEntry.edgeMargin !== undefined ? morphSlot.activeEntry.edgeMargin : -1
                    showDate: morphSlot.activeEntry && morphSlot.activeEntry.showDate !== undefined ? morphSlot.activeEntry.showDate : null
                    showSeconds: morphSlot.activeEntry && morphSlot.activeEntry.showSeconds !== undefined ? morphSlot.activeEntry.showSeconds : null
                    fontFamily: morphSlot.activeEntry ? (morphSlot.activeEntry.font || "") : ""
                    fontWeight: morphSlot.activeEntry ? (morphSlot.activeEntry.weight || "") : ""
                    italic: !!(morphSlot.activeEntry && morphSlot.activeEntry.italic === true)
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
                    weatherAdaptiveBackdrop: morphSlot.activeEntry && morphSlot.activeEntry.adaptiveBackdrop !== undefined ? morphSlot.activeEntry.adaptiveBackdrop : null
                    weatherShowDetails: morphSlot.activeEntry && morphSlot.activeEntry.showDetails !== undefined ? morphSlot.activeEntry.showDetails : null
                    weatherMonochrome: morphSlot.useAodStyle
                    readings: root.resources
                    resourcesHistory: root.resourcesHistory
                    resourcesUnits: root.resourcesUnits
                    resourcesMetrics: morphSlot.activeEntry && morphSlot.activeEntry.resourceMetrics !== undefined ? morphSlot.activeEntry.resourceMetrics : null
                    resourcesShowHardware: morphSlot.activeEntry && morphSlot.activeEntry.showHardware !== undefined ? morphSlot.activeEntry.showHardware : null
                    timerEngine: root.timerEngine
                    calendarEvents: root.calendarEvents
                    calendarOptions: root.calendarOptions
                    calendarFirstDay: morphSlot.activeEntry ? (morphSlot.activeEntry.firstDay || "") : ""
                    calendarShowWeekNumbers: morphSlot.activeEntry && morphSlot.activeEntry.showWeekNumbers !== undefined ? morphSlot.activeEntry.showWeekNumbers : null
                    calendarShowEvents: morphSlot.activeEntry && morphSlot.activeEntry.showEvents !== undefined ? morphSlot.activeEntry.showEvents : null
                    calendarInteractive: false
                    focusShowPresets: morphSlot.activeEntry && morphSlot.activeEntry.showPresets !== undefined ? morphSlot.activeEntry.showPresets : null
                    focusShowPhase: morphSlot.activeEntry && morphSlot.activeEntry.showPhase !== undefined ? morphSlot.activeEntry.showPhase : null
                    mediaPlayer: root.mediaPlayer
                    mediaPlayers: root.mediaPlayers
                    mediaIndex: root.mediaIndex
                    mediaStyle: root.mediaStyle
                    mediaOptions: root.mediaOptions
                    mediaFramed: true
                    mediaAllowIdleHide: true
                    mediaSliderStyle: morphSlot.activeEntry ? (morphSlot.activeEntry.sliderStyle || "") : ""
                    mediaAdaptiveColors: morphSlot.activeEntry && morphSlot.activeEntry.adaptiveColors !== undefined ? morphSlot.activeEntry.adaptiveColors : null
                    mediaIdleMode: morphSlot.activeEntry ? (morphSlot.activeEntry.idleMode || "") : ""
                    mediaShowShuffleLoop: morphSlot.activeEntry && morphSlot.activeEntry.showShuffleLoop !== undefined ? morphSlot.activeEntry.showShuffleLoop : null
                    mediaShowTime: morphSlot.activeEntry && morphSlot.activeEntry.showTime !== undefined ? morphSlot.activeEntry.showTime : null
                    mediaShowAppChip: morphSlot.activeEntry && morphSlot.activeEntry.showAppChip !== undefined ? morphSlot.activeEntry.showAppChip : null
                    mediaShowArtist: morphSlot.activeEntry && morphSlot.activeEntry.showArtist !== undefined ? morphSlot.activeEntry.showArtist : null
                    mediaAnimateArt: morphSlot.activeEntry && morphSlot.activeEntry.animateArt !== undefined ? morphSlot.activeEntry.animateArt : null
                    mediaMarquee: morphSlot.activeEntry && morphSlot.activeEntry.marquee !== undefined ? morphSlot.activeEntry.marquee : null
                    notes: root.notes
                    notesVisibleCount: morphSlot.activeEntry && morphSlot.activeEntry.visibleCount !== undefined ? morphSlot.activeEntry.visibleCount : -1
                    notesShowInput: morphSlot.activeEntry && morphSlot.activeEntry.showInput !== undefined ? morphSlot.activeEntry.showInput : null
                    notesShowCounter: morphSlot.activeEntry && morphSlot.activeEntry.showCounter !== undefined ? morphSlot.activeEntry.showCounter : null
                    notesStickyTone: morphSlot.activeEntry ? (morphSlot.activeEntry.stickyTone || "") : ""
                    dailyHabits: root.dailyHabits
                    userName: GreetingJS.formatUserName(root.username)
                    greetingDisplayName: morphSlot.activeEntry ? (morphSlot.activeEntry.displayName || "") : ""
                    greetingShowSummary: morphSlot.activeEntry && morphSlot.activeEntry.showSummary !== undefined ? morphSlot.activeEntry.showSummary : null
                    greetingShowStreak: morphSlot.activeEntry && morphSlot.activeEntry.showStreak !== undefined ? morphSlot.activeEntry.showStreak : null
                    greetingShowWeekDots: morphSlot.activeEntry && morphSlot.activeEntry.showWeekDots !== undefined ? morphSlot.activeEntry.showWeekDots : null
                    privacyMasked: morphSlot.useAodStyle ? root.aodPrivacy : root.privacy
                    countdownEvents: root.countdownEvents
                    countdownShowHours: morphSlot.activeEntry && morphSlot.activeEntry.showHours !== undefined ? morphSlot.activeEntry.showHours : null
                    countdownShowProgress: morphSlot.activeEntry && morphSlot.activeEntry.showProgress !== undefined ? morphSlot.activeEntry.showProgress : null
                    countdownShowDate: morphSlot.activeEntry && morphSlot.activeEntry.showDate !== undefined ? morphSlot.activeEntry.showDate : null
                    countdownInteractive: false
                    ownerText: morphSlot.activeEntry ? (morphSlot.activeEntry.ownerText || "") : ""
                    ownerIcon: morphSlot.activeEntry ? (morphSlot.activeEntry.ownerIcon || "info") : "info"
                    ownerMonochrome: morphSlot.useAodStyle
                    chargingOnlyWhenCharging: morphSlot.activeEntry && morphSlot.activeEntry.onlyWhenCharging !== undefined ? morphSlot.activeEntry.onlyWhenCharging : null
                    chargingShowEta: morphSlot.activeEntry && morphSlot.activeEntry.showEta !== undefined ? morphSlot.activeEntry.showEta : null
                    chargingMonochrome: morphSlot.useAodStyle
                    lockStatusCapsLock: root.capsLock
                    lockStatusKeyboardLayout: root.keyboardLayout
                    lockStatusNetworkKind: root.networkKind
                    lockStatusVpnOn: root.vpnOn
                    lockStatusActiveModeName: root.activeModeName
                    lockStatusPrivacySnapshot: root.privacySnapshot
                    lockStatusItems: (morphSlot.activeEntry && morphSlot.activeEntry.statusItems && morphSlot.activeEntry.statusItems.length > 0) ? morphSlot.activeEntry.statusItems : []
                    lockStatusShowInactive: morphSlot.activeEntry && morphSlot.activeEntry.showInactive !== undefined ? morphSlot.activeEntry.showInactive : null
                    lockStatusMonochrome: morphSlot.useAodStyle
                    glanceShowDate: morphSlot.activeEntry && morphSlot.activeEntry.showDate !== undefined ? morphSlot.activeEntry.showDate : null
                    glanceShowWeather: morphSlot.activeEntry && morphSlot.activeEntry.showWeather !== undefined ? morphSlot.activeEntry.showWeather : null
                    glanceShowEvent: morphSlot.activeEntry && morphSlot.activeEntry.showEvent !== undefined ? morphSlot.activeEntry.showEvent : null
                    glanceMonochrome: morphSlot.useAodStyle
                    liveRecording: root.recording
                    liveRecordStarted: root.recordStarted
                    liveDownloadsSnapshot: root.downloadsSnapshot
                    liveShowRecording: morphSlot.activeEntry && morphSlot.activeEntry.showRecording !== undefined ? morphSlot.activeEntry.showRecording : null
                    liveShowTimers: morphSlot.activeEntry && morphSlot.activeEntry.showTimers !== undefined ? morphSlot.activeEntry.showTimers : null
                    liveShowDownloads: morphSlot.activeEntry && morphSlot.activeEntry.showDownloads !== undefined ? morphSlot.activeEntry.showDownloads : null
                    liveMonochrome: morphSlot.useAodStyle
                    lockNotifRows: root.notificationRows
                    lockNotifContentMode: morphSlot.activeEntry && morphSlot.activeEntry.contentMode ? morphSlot.activeEntry.contentMode : "minimal"
                    lockNotifImportantMode: morphSlot.activeEntry && morphSlot.activeEntry.importantMode ? morphSlot.activeEntry.importantMode : "full"
                    lockNotifOnlyImportant: morphSlot.activeEntry && morphSlot.activeEntry.onlyImportant !== undefined ? morphSlot.activeEntry.onlyImportant : null
                    lockNotifGroupByApp: morphSlot.activeEntry && morphSlot.activeEntry.groupByApp !== undefined ? morphSlot.activeEntry.groupByApp : null
                    lockNotifMaxItems: morphSlot.activeEntry && morphSlot.activeEntry.maxItems !== undefined ? morphSlot.activeEntry.maxItems : 3
                    lockNotifShowBody: morphSlot.activeEntry && morphSlot.activeEntry.showBody !== undefined ? morphSlot.activeEntry.showBody : null
                    lockNotifShowDismiss: morphSlot.activeEntry && morphSlot.activeEntry.showDismiss !== undefined ? morphSlot.activeEntry.showDismiss : null
                    lockNotifMonochrome: morphSlot.useAodStyle
                    onLockNotifDismissRequested: function (nid) { root.notificationDismissRequested(nid) }
                    onLockNotifClearGroupRequested: function (groupKey) { root.notificationClearGroupRequested(groupKey) }
                    worldClockCities: root.worldClockCities
                    worldClockOffsets: root.worldClockOffsets
                    worldClockShowDifference: morphSlot.activeEntry && morphSlot.activeEntry.showDifference !== undefined ? morphSlot.activeEntry.showDifference : null
                    worldClockShowDayNight: morphSlot.activeEntry && morphSlot.activeEntry.showDayNight !== undefined ? morphSlot.activeEntry.showDayNight : null
                    worldClockInteractive: false
                    mainBattery: root.mainBattery
                    peripheralsSnapshot: root.peripheralsSnapshot
                    peripheralsHide: root.peripheralsHide
                    peripheralsLow: root.peripheralsLow
                    devicesShowMain: morphSlot.activeEntry && morphSlot.activeEntry.showMain !== undefined ? morphSlot.activeEntry.showMain : null
                    devicesShowDetails: morphSlot.activeEntry && morphSlot.activeEntry.showDetails !== undefined ? morphSlot.activeEntry.showDetails : null
                    devicesMonochrome: morphSlot.useAodStyle
                    imageSource: root.imageSource
                    imagePhotoPath: morphSlot.activeEntry ? (morphSlot.activeEntry.photoPath || "") : ""
                    imagePhotoFiles: (morphSlot.activeEntry && morphSlot.activeEntry.photoPath && root.imageFolderCache
                                      && root.imageFolderCache[morphSlot.activeEntry.photoPath])
                                     ? root.imageFolderCache[morphSlot.activeEntry.photoPath] : []
                    imageFitMode: morphSlot.activeEntry ? (morphSlot.activeEntry.fitMode || "") : ""
                    imageRotationSeconds: morphSlot.activeEntry && morphSlot.activeEntry.rotationSeconds !== undefined ? morphSlot.activeEntry.rotationSeconds : 0
                    imageCaption: morphSlot.activeEntry ? (morphSlot.activeEntry.caption || "") : ""
                    imageInteractive: false
                }

                Rectangle {
                    id: morphMaskedPill

                    objectName: morphSlot.masked
                                ? ((morphSlot.useAodStyle ? "lockAodMaskedWidget." : "lockMaskedWidget.") + morphSlot.modelData.id)
                                : ""
                    visible: morphSlot.masked
                    width: morphMaskedRow.implicitWidth + 2 * VitrailTokens.gap("md")
                    height: morphMaskedRow.implicitHeight + 2 * VitrailTokens.gap("sm")
                    implicitWidth: width
                    implicitHeight: height
                    radius: Math.round(height / 2)
                    color: morphSlot.useAodStyle ? "#000000" : VitrailTokens.solid("surface", 0.85)
                    border.width: 1
                    border.color: morphSlot.useAodStyle ? Qt.rgba(1, 1, 1, 0.35) : VitrailTokens.solid("foreground", 0.16)

                    RowLayout {
                        id: morphMaskedRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            icon: "visibility_off"
                            size: "sm"
                            color: morphSlot.useAodStyle ? "#ffffff" : VitrailTokens.color("muted", "#9aa0a6")
                        }

                        VitrailText {
                            variant: "label"
                            color: morphSlot.useAodStyle ? "#ffffff" : VitrailTokens.color("foreground", "#e2e2e9")
                            text: root.t("lock.privacy.hidden")
                        }
                    }
                }
            }
        }
    }
}
