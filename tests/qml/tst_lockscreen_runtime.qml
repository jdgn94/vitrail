import QtQuick
import QtTest
import "../../bar/kit"
import "../../bar/lock"
import "../../bar/lock/lock.js" as Lock
import "../../bar/hyprland.js" as Hyprl

TestCase {
    id: testCase

    name: "LockscreenRuntime"
    when: windowShown
    visible: true
    width: 1280
    height: 800

    VitrailPalette {
        id: palette
    }

    SignalSpy {
        id: unlockSpy
        signalName: "unlockRequested"
    }

    SignalSpy {
        id: aodSpy
        signalName: "aodRequested"
    }

    SignalSpy {
        id: wakeSpy
        signalName: "wakeRequested"
    }

    SignalSpy {
        id: powerSpy
        signalName: "powerActionRequested"
    }

    SignalSpy {
        id: interactedSpy
        signalName: "userInteracted"
    }

    SignalSpy {
        id: passwordEditedSpy
        signalName: "passwordEdited"
    }

    SignalSpy {
        id: keyboardOpenSpy
        signalName: "keyboardOpenToggled"
    }

    SignalSpy {
        id: pointerEnteredSpy
        signalName: "pointerEntered"
    }

    readonly property var strings: ({
        "auth.password": "Password",
        "auth.unlock": "Unlock",
        "lock.authenticating": "Checking...",
        "lock.capsLock": "Caps Lock is on",
        "lock.aod.enter": "Sleep display",
        "lock.privacy.hidden": "Hidden while locked",
        "lock.error.failed": "Incorrect password",
        "lock.error.maxTries": "Too many attempts",
        "lock.error.pam": "Authentication service error",
        "session.reboot": "Restart",
        "session.poweroff": "Shut down"
    })

    function tr(key) {
        return testCase.strings[key] !== undefined ? testCase.strings[key] : key
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground,
            info: palette.info,
            infoForeground: palette.infoForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function makeView(props) {
        var initial = Object.assign({
            width: 1280,
            height: 800,
            username: "juan",
            strings: testCase.strings,
            now: new Date(2026, 10, 6, 14, 5)
        }, props || {})
        var view = createTemporaryObject(viewComponent, testCase, initial)
        verify(view !== null)
        return view
    }

    Component {
        id: viewComponent

        LockSurfaceView {}
    }

    function test_lock_js_wallpaper_and_widget_resolution() {
        compare(Lock.resolveWallpaper(true, "/custom.jpg", "/desktop.jpg"), "/desktop.jpg")
        compare(Lock.resolveWallpaper(false, "", "/desktop.jpg"), "/desktop.jpg")
        compare(Lock.resolveWallpaper(false, "   ", "/desktop.jpg"), "/desktop.jpg")
        compare(Lock.resolveWallpaper(false, "/custom.jpg", "/desktop.jpg"), "/custom.jpg")

        var desktopDoc = JSON.stringify({
            shared: [
                { id: "clock", x: 0.2, y: 0.2 },
                { id: "toggles", x: 0.4, y: 0.4 },
                { id: "notes", x: 0.6, y: 0.5 }
            ],
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "weather", x: 0.3, y: 0.3 },
                        { id: "toggles", x: 0.5, y: 0.5 }
                    ]
                }
            }
        })
        var lockDoc = JSON.stringify({
            shared: [{ id: "calendar", x: 0.1, y: 0.1 }],
            monitors: { "DP-1": { widgets: [{ id: "timer", x: 0.7, y: 0.7 }] } }
        })
        var aodDoc = JSON.stringify({
            shared: [
                { id: "clock", x: 0.5, y: 0.4 },
                { id: "notes", x: 0.2, y: 0.2 }
            ],
            monitors: { "DP-1": { widgets: [{ id: "pomodoro", x: 0.5, y: 0.6 }] } }
        })

        var ownSynced = Lock.resolveWidgets("lockscreen", lockDoc, desktopDoc, "DP-1", true, false)
        compare(ownSynced.map(function (w) { return w.id }), ["calendar"])

        var ownPerMon = Lock.resolveWidgets("lockscreen", lockDoc, desktopDoc, "DP-1", false, false)
        compare(ownPerMon.map(function (w) { return w.id }), ["timer"])

        var mirroredSynced = Lock.resolveWidgets("lockscreen", lockDoc, desktopDoc, "DP-1", true, true)
        compare(mirroredSynced.map(function (w) { return w.id }), ["clock", "notes"])

        var mirroredPerMon = Lock.resolveWidgets("lockscreen", lockDoc, desktopDoc, "DP-1", false, true)
        compare(mirroredPerMon.map(function (w) { return w.id }), ["weather"])

        var aodSynced = Lock.resolveWidgets("aod", aodDoc, desktopDoc, "DP-1", true, false)
        compare(aodSynced.map(function (w) { return w.id }), ["clock"])

        var aodPerMon = Lock.resolveWidgets("aod", aodDoc, desktopDoc, "DP-1", false, false)
        compare(aodPerMon.map(function (w) { return w.id }), ["pomodoro"])

        compare(Lock.resolveWidgets("unknown", lockDoc, desktopDoc, "DP-1", true, false), [])
    }

    function test_lock_js_helpers() {
        verify(Lock.hasPlacedClock([{ id: "weather" }, { id: "clock" }]))
        verify(!Lock.hasPlacedClock([{ id: "weather" }, { id: "notes" }]))
        verify(!Lock.hasPlacedClock([]))

        var input = [
            { id: "clock" },
            { id: "notes" },
            { id: "image" },
            { id: "media" }
        ]
        var unmasked = Lock.filterPrivacyWidgets(input, false)
        compare(unmasked.map(function (w) { return w.masked }), [false, false, false, false])

        var masked = Lock.filterPrivacyWidgets(input, true)
        compare(masked.map(function (w) { return w.masked }), [false, true, true, true])

        compare(Lock.blurStrength(-5), 0)
        compare(Lock.blurStrength(0), 0)
        compare(Lock.blurStrength(6), 0.5)
        compare(Lock.blurStrength(24), 1)

        compare(Lock.clampDim(-1), 0)
        compare(Lock.clampDim(0.4), 0.4)
        compare(Lock.clampDim(2), 0.85)
        compare(Lock.clampDim(undefined), 0.3)

        compare(Lock.clampBrightness(0.05), 0.2)
        compare(Lock.clampBrightness(0.75), 0.75)
        compare(Lock.clampBrightness(2.5), 1.0)
        compare(Lock.clampBrightness(null), 0.7)

        var seen = {}
        for (var i = 0; i < 12; i++) {
            var off = Lock.aodShiftOffset(i)
            verify(off.x >= -12 && off.x <= 12)
            verify(off.y >= -12 && off.y <= 12)
            seen[off.x + "," + off.y] = true
        }
        compare(Lock.aodShiftOffset(12), Lock.aodShiftOffset(0))
        verify(Object.keys(seen).length > 1)

        compare(Lock.formatError("failed", "Custom PAM msg", testCase.tr), "Custom PAM msg")
        compare(Lock.formatError("maxTries", "", testCase.tr), "Too many attempts")
        compare(Lock.formatError("error", "", testCase.tr), "Authentication service error")
        compare(Lock.formatError("failed", "", testCase.tr), "Incorrect password")
    }

    function test_timer_presets_and_idle_power_commands() {
        compare(Lock.formatPresetDuration(15), "15 s")
        compare(Lock.formatPresetDuration(60), "1 min")
        compare(Lock.formatPresetDuration(900), "15 min")
        compare(Lock.formatPresetDuration(3600), "1 h")
        compare(Lock.formatPresetDuration(7200), "2 h")

        var opts = Lock.timerOptions([15, 60, 3600])
        compare(opts.length, 3)
        compare(opts[0], { key: "15", label: "15 s" })
        compare(opts[1], { key: "60", label: "1 min" })
        compare(opts[2], { key: "3600", label: "1 h" })

        compare(Lock.nearestPresetKey(600, Lock.LOCK_TIMEOUTS), "600")
        compare(Lock.nearestPresetKey(420, Lock.LOCK_TIMEOUTS), "300")
        compare(Lock.nearestPresetKey(15, Lock.AOD_TIMEOUTS), "15")
        compare(Lock.nearestPresetKey(20, Lock.AOD_TIMEOUTS), "15")
        compare(Lock.nearestPresetKey(99999, Lock.IDLE_POWER_TIMEOUTS), "10800")

        compare(Lock.idlePowerCommand("none"), [])
        compare(Lock.idlePowerCommand(""), [])
        compare(Lock.idlePowerCommand("unknown"), [])
        compare(Lock.idlePowerCommand("suspend"), ["systemctl", "suspend"])
        compare(Lock.idlePowerCommand("hibernate"), ["systemctl", "hibernate"])
        compare(Lock.idlePowerCommand("poweroff"), ["systemctl", "poweroff"])
    }

    function test_wallpaper_sync_video_pause_and_default_clock() {
        var view = makeView({
            wallpaperPath: "/tmp/desktop.mp4",
            lockscreenWallpaper: "/tmp/lock.jpg",
            syncWallpaper: true,
            videoPaused: true
        })

        var wall = findChild(view, "lockWallpaper")
        verify(wall !== null)
        compare(wall.source, "/tmp/desktop.mp4")
        compare(wall.paused, true)

        view.syncWallpaper = false
        compare(wall.source, "/tmp/lock.jpg")

        view.videoPaused = false
        compare(wall.paused, false)
        view.aodActive = true
        compare(wall.paused, true)
        view.aodActive = false

        var defaultClock = findChild(view, "lockDefaultClock")
        verify(defaultClock !== null)
        verify(defaultClock.visible)

        view.lockscreenLayout = JSON.stringify({
            shared: [{ id: "clock", x: 0.25, y: 0.2 }]
        })
        wait(0)
        compare(defaultClock.visible, false)
    }

    function test_privacy_masks_notes_but_keeps_clock() {
        var view = makeView({
            privacy: true,
            lockscreenLayout: JSON.stringify({
                shared: [
                    { id: "clock", x: 0.1, y: 0.1 },
                    { id: "notes", x: 0.7, y: 0.2 }
                ]
            })
        })
        wait(0)

        var maskedNotes = findChild(view, "lockMaskedWidget.notes")
        verify(maskedNotes !== null)
        verify(maskedNotes.visible)

        var maskedClock = findChild(view, "lockMaskedWidget.clock")
        compare(maskedClock, null)

        view.privacy = false
        wait(0)
        compare(findChild(view, "lockMaskedWidget.notes"), null)
    }

    function test_unlock_flow_osk_and_error_state() {
        var view = makeView({
            capsLock: true,
            keyboardLayout: "en"
        })
        unlockSpy.target = view
        unlockSpy.clear()
        interactedSpy.target = view
        interactedSpy.clear()

        var caps = findChild(view, "lockCapsWarning")
        verify(caps !== null)
        verify(caps.visible)

        var field = findChild(view, "lockPasswordField")
        var unlockBtn = findChild(view, "lockUnlockButton")
        var oskToggle = findChild(view, "lockOskToggle")
        var oskCard = findChild(view, "lockKeyboardCard")
        verify(field !== null)
        verify(unlockBtn !== null)
        verify(oskToggle !== null)
        verify(oskCard !== null)
        compare(oskCard.visible, false)

        var osk = findChild(view, "lockKeyboard")
        verify(osk !== null)

        mouseClick(oskToggle)
        verify(oskCard.visible)

        osk.press("a")
        osk.press("shift")
        osk.press("b")
        compare(field.text, "aB")

        field.text = "secret"
        verify(interactedSpy.count > 0)
        mouseClick(unlockBtn)
        compare(unlockSpy.count, 1)
        compare(unlockSpy.signalArguments[0][0], "secret")

        view.errorText = "Incorrect password"
        view.triggerShake()
        var err = findChild(view, "lockErrorText")
        verify(err !== null)
        verify(err.visible)
        compare(err.text, "Incorrect password")

        view.authenticating = true
        compare(field.enabled, false)
        compare(unlockBtn.enabled, false)

        view.authenticating = false
        view.clearPassword()
        compare(field.text, "")
    }

    function test_aod_mode_wake_and_footer_actions() {
        var view = makeView({
            aodEnabled: true,
            aodBrightness: 0.55
        })
        aodSpy.target = view
        aodSpy.clear()
        wakeSpy.target = view
        wakeSpy.clear()
        powerSpy.target = view
        powerSpy.clear()

        var aodBtn = findChild(view, "lockAodButton")
        var rebootBtn = findChild(view, "lockPower-reboot")
        var poweroffBtn = findChild(view, "lockPower-poweroff")
        verify(aodBtn !== null && aodBtn.visible)
        verify(rebootBtn !== null && rebootBtn.visible)
        verify(poweroffBtn !== null && poweroffBtn.visible)

        mouseClick(aodBtn)
        compare(aodSpy.count, 1)

        mouseClick(rebootBtn)
        mouseClick(poweroffBtn)
        compare(powerSpy.count, 2)
        compare(powerSpy.signalArguments[0][0], "reboot")
        compare(powerSpy.signalArguments[1][0], "poweroff")

        view.aodActive = true
        wait(350)

        var overlay = findChild(view, "lockAodOverlay")
        var aodClock = findChild(view, "lockAodDefaultClock")
        verify(overlay !== null)
        verify(overlay.visible)
        compare(String(overlay.color), "#000000")
        verify(aodClock !== null)
        verify(aodClock.visible)

        mouseClick(overlay)
        compare(wakeSpy.count, 1)

        keyClick(Qt.Key_Space)
        compare(wakeSpy.count, 2)

        view.aodPrivacy = true
        view.aodLayout = JSON.stringify({
            shared: [
                { id: "clock", x: 0.2, y: 0.2 },
                { id: "media", x: 0.6, y: 0.5 }
            ]
        })
        wait(0)
        compare(aodClock.visible, false)
        var maskedMedia = findChild(view, "lockAodMaskedWidget.media")
        verify(maskedMedia !== null && maskedMedia.visible)
        compare(findChild(view, "lockAodMaskedWidget.clock"), null)
    }

    function test_hyprl_set_dpms_strings() {
        compare(Hyprl.setDpms(true), 'hl.dsp.dpms("on")')
        compare(Hyprl.setDpms(false), 'hl.dsp.dpms("off")')
    }

    function test_transfer_direction_between_monitors() {
        var left = { x: 0, y: 0, width: 1920, height: 1080 }
        var right = { x: 1920, y: 0, width: 1920, height: 1080 }
        var top = { x: 0, y: 0, width: 1920, height: 1080 }
        var bottom = { x: 0, y: 1080, width: 1920, height: 1080 }

        compare(Lock.transferDirection(left, right), { x: 1, y: 0 })
        compare(Lock.transferDirection(right, left), { x: -1, y: 0 })
        compare(Lock.transferDirection(top, bottom), { x: 0, y: 1 })
        compare(Lock.transferDirection(bottom, top), { x: 0, y: -1 })
        compare(Lock.transferDirection(left, left), { x: 0, y: 0 })
        compare(Lock.transferDirection(null, right), { x: 0, y: 0 })
        compare(Lock.transferDirection(left, undefined), { x: 0, y: 0 })
    }

    function test_pointer_monitor_visibility_animation_and_state_preservation() {
        var sharedState = {
            password: "",
            keyboardOpen: false
        }

        var monA = makeView({
            x: 0,
            y: 0,
            width: 640,
            height: 800,
            monitorName: "DP-1",
            pointerActive: true,
            sharedPassword: "",
            keyboardOpen: false
        })
        var monB = makeView({
            x: 640,
            y: 0,
            width: 640,
            height: 800,
            monitorName: "HDMI-A-1",
            pointerActive: false,
            sharedPassword: "",
            keyboardOpen: false
        })

        monA.passwordEdited.connect(function (text) {
            sharedState.password = text
            monB.sharedPassword = text
        })
        monB.passwordEdited.connect(function (text) {
            sharedState.password = text
            monA.sharedPassword = text
        })
        monA.keyboardOpenToggled.connect(function (open) {
            sharedState.keyboardOpen = open
            monB.keyboardOpen = open
        })
        monB.keyboardOpenToggled.connect(function (open) {
            sharedState.keyboardOpen = open
            monA.keyboardOpen = open
        })

        passwordEditedSpy.target = monA
        passwordEditedSpy.clear()
        keyboardOpenSpy.target = monA
        keyboardOpenSpy.clear()

        var contentA = findChild(monA, "lockActiveContent")
        var contentB = findChild(monB, "lockActiveContent")
        var bgB = findChild(monB, "lockBackground")
        verify(contentA !== null)
        verify(contentB !== null)
        verify(bgB !== null)

        compare(contentA.presence, 1)
        compare(contentA.visible, true)
        compare(contentB.presence, 0)
        compare(contentB.visible, false)
        compare(bgB.visible, true)

        var fieldA = findChild(monA, "lockPasswordField")
        var oskToggleA = findChild(monA, "lockOskToggle")
        verify(fieldA !== null)
        verify(oskToggleA !== null)

        fieldA.text = "secret"
        mouseClick(oskToggleA)
        verify(passwordEditedSpy.count >= 1)
        compare(passwordEditedSpy.signalArguments[passwordEditedSpy.count - 1][0], "secret")
        compare(keyboardOpenSpy.count, 1)
        compare(keyboardOpenSpy.signalArguments[0][0], true)

        // Transfer pointer from Monitor A (left) to Monitor B (right)
        monA.slideDirX = 1
        monA.slideDirY = 0
        monB.slideDirX = 1
        monB.slideDirY = 0
        monA.pointerActive = false
        monB.pointerActive = true

        tryCompare(contentB, "presence", 1, VitrailTokens.duration("base") + 250)
        tryCompare(contentA, "presence", 0, VitrailTokens.duration("base") + 250)
        compare(contentB.visible, true)
        compare(contentA.visible, false)

        var fieldB = findChild(monB, "lockPasswordField")
        var oskCardB = findChild(monB, "lockKeyboardCard")
        var aodOverlayA = findChild(monA, "lockAodOverlay")
        var aodOverlayB = findChild(monB, "lockAodOverlay")
        var aodContentA = findChild(monA, "lockAodContent")
        var aodContentB = findChild(monB, "lockAodContent")
        verify(fieldB !== null)
        verify(oskCardB !== null)
        verify(aodOverlayA !== null)
        verify(aodOverlayB !== null)
        verify(aodContentA !== null)
        verify(aodContentB !== null)
        compare(fieldB.text, "secret")
        compare(monB.keyboardOpen, true)
        compare(oskCardB.visible, true)

        monA.aodActive = true
        monB.aodActive = true
        tryCompare(aodOverlayB, "opacity", 1, VitrailTokens.duration("slow") + 250)
        tryCompare(aodOverlayA, "opacity", 1, VitrailTokens.duration("slow") + 250)
        compare(aodOverlayA.visible, true)
        compare(aodOverlayB.visible, true)
        compare(aodContentB.visible, true)
        compare(aodContentA.visible, false)
    }
}
