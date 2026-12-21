import QtQuick
import QtTest
import "../../bar/kit"
import "../../bar/toggles"
import "../../bar/toggles/toggles.js" as Toggles

// The quick toggles: tool output parsers, item/meta helpers, and the three
// M3E visual styles (grid, pill, compact) in QuickToggles.
TestCase {
    id: testCase

    name: "Toggles"
    when: windowShown
    visible: true
    width: 480
    height: 420

    VitrailPalette {
        id: palette
    }

    Component {
        id: togglesComponent

        QuickToggles {
            width: 380
        }
    }

    SignalSpy {
        id: toggleSpy
        signalName: "toggled"
    }

    function findChild(root, name) {
        if (!root)
            return null
        if (root.objectName === name)
            return root
        var kids = root.children || []
        for (var i = 0; i < kids.length; i++) {
            var match = findChild(kids[i], name)
            if (match)
                return match
        }
        return null
    }

    function test_wifi_reads_nmcli() {
        verify(Toggles.wifiOn("enabled\n"))
        verify(!Toggles.wifiOn("disabled\n"))
        verify(!Toggles.wifiOn(""))
    }

    function test_bluetooth_reads_bluetoothctl() {
        verify(Toggles.bluetoothOn("Controller 00:11:22:33:44:55\n  Powered: yes\n"))
        verify(!Toggles.bluetoothOn("Controller 00:11:22:33:44:55\n  Powered: no\n"))
        verify(Toggles.bluetoothPresent("Controller 00:11:22:33:44:55\n"))
        verify(!Toggles.bluetoothPresent(""))
    }

    function test_airplane_mode_is_every_radio_blocked() {
        verify(Toggles.airplaneOn('{"rfkilldevices":[{"soft":"blocked"}]}'))
        verify(!Toggles.airplaneOn('{"rfkilldevices":[{"soft":"unblocked"}]}'))
        verify(!Toggles.airplaneOn('{"rfkilldevices":[{"soft":"blocked"},{"soft":"unblocked"}]}'))
        verify(!Toggles.airplaneOn(""))
    }

    function test_the_microphone_reads_wpctl() {
        verify(Toggles.micMuted("Volume: 1.00 [MUTED]\n"))
        verify(!Toggles.micMuted("Volume: 0.55\n"))
        verify(!Toggles.micMuted(""))
    }

    function test_clean_items_and_toggle_item_helpers() {
        compare(Toggles.ALL_ITEMS, ["wifi", "bluetooth", "mic", "airplane", "dnd", "caffeine", "dark", "vpn", "modes"])
        compare(Toggles.STYLES, ["grid", "pill", "compact"])
        compare(Toggles.cleanItems(["wifi", "bogus", "wifi", "dark"]), ["wifi", "dark"])
        compare(Toggles.cleanItems("mic, vpn, mic, nope"), ["mic", "vpn"])
        compare(Toggles.cleanItems([], Toggles.DEFAULT_PANEL_ITEMS), Toggles.DEFAULT_PANEL_ITEMS)
        compare(Toggles.cleanItems(null), Toggles.DEFAULT_DESKTOP_ITEMS)

        // toggleItem adds, removes, and refuses to empty the last item
        compare(Toggles.toggleItem(["wifi", "dnd"], "dark"), ["wifi", "dnd", "dark"])
        compare(Toggles.toggleItem(["wifi", "dnd"], "wifi"), ["dnd"])
        compare(Toggles.toggleItem(["dnd"], "dnd"), ["dnd"])
        compare(Toggles.toggleItem(["dnd"], "ghost"), ["dnd"])
    }

    function test_meta_returns_verified_icons_and_tones() {
        compare(Toggles.meta("wifi"), { key: "wifi", iconOn: "wifi", iconOff: "wifi_off", labelKey: "toggles.item.wifi", toneOn: "primary" })
        compare(Toggles.meta("bluetooth"), { key: "bluetooth", iconOn: "bluetooth", iconOff: "bluetooth_disabled", labelKey: "toggles.item.bluetooth", toneOn: "primary" })
        compare(Toggles.meta("mic"), { key: "mic", iconOn: "mic_off", iconOff: "mic", labelKey: "toggles.item.mic", toneOn: "error" })
        compare(Toggles.meta("airplane"), { key: "airplane", iconOn: "airplanemode_active", iconOff: "airplanemode_inactive", labelKey: "toggles.item.airplane", toneOn: "warning" })
        compare(Toggles.meta("dnd"), { key: "dnd", iconOn: "do_not_disturb_on", iconOff: "notifications", labelKey: "toggles.item.dnd", toneOn: "primary" })
        compare(Toggles.meta("caffeine"), { key: "caffeine", iconOn: "coffee", iconOff: "coffee", labelKey: "toggles.item.caffeine", toneOn: "warning" })
        compare(Toggles.meta("dark"), { key: "dark", iconOn: "dark_mode", iconOff: "light_mode", labelKey: "toggles.item.dark", toneOn: "info" })
        compare(Toggles.meta("vpn"), { key: "vpn", iconOn: "vpn_key", iconOff: "vpn_key", labelKey: "toggles.item.vpn", toneOn: "primary" })
        compare(Toggles.meta("modes"), { key: "modes", iconOn: "bolt", iconOff: "bolt", labelKey: "toggles.item.modes", toneOn: "primary" })
    }

    function test_quick_toggles_styles_and_click_signals() {
        var view = createTemporaryObject(togglesComponent, testCase, {
            framed: true,
            bluetoothPresent: false,
            items: ["wifi", "bluetooth", "caffeine", "dark", "vpn", "modes"],
            wifiOn: true,
            darkOn: true
        })
        verify(view !== null)
        waitForRendering(view)

        compare(view.effectiveStyle, "grid")
        compare(view.visibleKeys, ["wifi", "caffeine", "dark", "vpn", "modes"])
        compare(view.effectiveColumns, 3)

        toggleSpy.target = view
        toggleSpy.clear()

        var wifiTile = findChild(view, "quickToggle_wifi")
        var modesTile = findChild(view, "quickToggle_modes")
        verify(wifiTile !== null && wifiTile.visible)
        verify(modesTile !== null && modesTile.visible)
        verify(findChild(view, "quickToggle_bluetooth") === null)

        mouseClick(wifiTile)
        mouseClick(modesTile)
        compare(toggleSpy.count, 2)
        compare(toggleSpy.signalArguments[0][0], "wifi")
        compare(toggleSpy.signalArguments[1][0], "modes")

        // Pill style
        view.style = "pill"
        view.bluetoothPresent = true
        waitForRendering(view)
        compare(view.effectiveStyle, "pill")
        var btPill = findChild(view, "quickToggle_bluetooth")
        verify(btPill !== null && btPill.visible)
        mouseClick(btPill)
        compare(toggleSpy.count, 3)
        compare(toggleSpy.signalArguments[2][0], "bluetooth")

        // Compact style
        view.style = "compact"
        waitForRendering(view)
        compare(view.effectiveStyle, "compact")
        var darkChip = findChild(view, "quickToggle_dark")
        verify(darkChip !== null && darkChip.visible)
        compare(darkChip.width, 38)
        compare(darkChip.height, 38)
        mouseClick(darkChip)
        compare(toggleSpy.count, 4)
        compare(toggleSpy.signalArguments[3][0], "dark")

        // Unframed defaults to pill
        view.style = ""
        view.framed = false
        waitForRendering(view)
        compare(view.effectiveStyle, "pill")
    }
}
