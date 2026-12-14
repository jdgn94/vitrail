import QtQuick
import QtTest
import "../../bar/hyprland.js" as Hyprl

// The dispatchers, in the form Hyprland's Lua config takes them: the legacy
// "workspace 2" string is a Lua syntax error and silently does nothing.
TestCase {
    name: "HyprlandDispatch"

    function test_a_workspace_focuses_by_number() {
        compare(Hyprl.focusWorkspace(2), "hl.dsp.focus({ workspace = 2 })")
        compare(Hyprl.focusWorkspace("3"), "hl.dsp.focus({ workspace = 3 })")
        compare(Hyprl.focusWorkspace(0), "")
        compare(Hyprl.focusWorkspace(""), "")
        compare(Hyprl.focusWorkspace(undefined), "")
    }

    function test_a_window_focuses_by_address() {
        compare(Hyprl.focusWindow("0x5580d347a0a0"),
                'hl.dsp.focus({ window = "address:0x5580d347a0a0" })')
        compare(Hyprl.focusWindow("5580d347a0a0"),
                'hl.dsp.focus({ window = "address:0x5580d347a0a0" })')
        compare(Hyprl.focusWindow(""), "")
    }

    function test_a_monitor_focuses_by_name() {
        compare(Hyprl.focusMonitor("DP-1"), 'hl.dsp.focus({ monitor = "DP-1" })')
        compare(Hyprl.focusMonitor(""), "")
    }

    function test_a_window_closes_and_moves_to_workspace() {
        compare(Hyprl.closeWindow("0x5580d347a0a0"),
                'hl.dsp.window.close({ window = "address:0x5580d347a0a0" })')
        compare(Hyprl.closeWindow("5580d347a0a0"),
                'hl.dsp.window.close({ window = "address:0x5580d347a0a0" })')
        compare(Hyprl.closeWindow(""), "")

        compare(Hyprl.moveWindowToWorkspace("0x5580d347a0a0", 4),
                'hl.dsp.window.move({ workspace = 4, window = "address:0x5580d347a0a0" })')
        compare(Hyprl.moveWindowToWorkspace("5580d347a0a0", "7"),
                'hl.dsp.window.move({ workspace = 7, window = "address:0x5580d347a0a0" })')
        compare(Hyprl.moveWindowToWorkspace("", 4), "")
        compare(Hyprl.moveWindowToWorkspace("0x1", 0), "")
        compare(Hyprl.moveWindowToWorkspace("0x1", -2), "")
    }
}
