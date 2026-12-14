"""The launch droplet's wiring: the launcher resets, launching drops, focusing not."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAUNCHER = ROOT / "bar" / "launcher" / "Launcher.qml"
SCREEN = ROOT / "bar" / "launcher" / "LauncherScreen.qml"
SHELL = ROOT / "bar" / "shell.qml"
LAYER = ROOT / "bar" / "droplet" / "LaunchDropletLayer.qml"


def function_body(text: str, name: str) -> str:
    match = re.search(rf"function {name}\([^)]*\)\s*\{{(.*?)\n    \}}", text, re.S)
    return match.group(1) if match else ""


class LauncherResetTests(unittest.TestCase):
    def test_the_launcher_has_one_reset_that_clears_the_previous_opening(self) -> None:
        text = LAUNCHER.read_text(encoding="utf-8")
        body = function_body(text, "reset")
        self.assertTrue(body, "Launcher.reset() is missing")
        for field in (
            "field.text",
            "root.current",
            "root.tab",
            "root.expanded",
            "root.menu",
            "root.menuCurrent",
            "root.fileQuery",
            "root.fileItems",
            "root.wallpaperFiles",
            "root.wallpaperLoaded",
            "root.modeBefore",
        ):
            with self.subTest(field=field):
                self.assertIn(field, body)

    def test_a_fresh_launcher_and_every_reopening_call_reset(self) -> None:
        launcher = LAUNCHER.read_text(encoding="utf-8")
        self.assertIn("root.reset()", launcher)
        screen = SCREEN.read_text(encoding="utf-8")
        self.assertIn("onOpenChanged", screen)
        self.assertIn("resetContent()", screen)
        self.assertIn("item.reset()", screen)


class DropletWiringTests(unittest.TestCase):
    def test_launching_starts_the_drop_and_focusing_does_not(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        launch = function_body(shell, "launchDockApp")
        self.assertIn("beginLaunch(app, rect, screen, entries[i])", launch)
        self.assertNotIn("entries[i].execute()", launch)
        focus = function_body(shell, "focusDockApp")
        self.assertNotIn("beginLaunch", focus)
        # The window dispatcher lives in bar/hyprland.js (the Lua form).
        self.assertIn("Hyprl.focusWindow", focus)

    def test_dock_and_launcher_defer_the_entry_to_the_shell(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        begin = function_body(shell, "beginLaunch")
        track = function_body(shell, "trackLaunch")
        self.assertIn("DropletJS.schedule(", begin)
        self.assertIn("launchAt", begin)
        self.assertIn('VitrailTokens.duration("slow")', begin)
        self.assertIn("DropletJS.launch(request, now)", track)
        launcher = function_body(LAUNCHER.read_text(encoding="utf-8"), "launchApp")
        self.assertIn("root.launched(item", launcher)
        self.assertNotIn(".execute()", launcher)
        self.assertNotIn("root.detach(", launcher)
        self.assertIn("item.entry", function_body(shell, "launchFromLauncher"))

    def test_the_layer_takes_no_input_and_tracks_a_window(self) -> None:
        text = LAYER.read_text(encoding="utf-8")
        self.assertIn("WlrLayer.Overlay", text)
        self.assertIn("WlrKeyboardFocus.None", text)
        self.assertIn("mask: Region {}", text)
        self.assertIn("ExclusionMode.Ignore", text)
        shell = SHELL.read_text(encoding="utf-8")
        self.assertIn("DropletJS.arrival(", shell)
        self.assertIn("DropletJS.timeout(", shell)

    def test_a_mapped_window_settles_before_the_drop_takes_its_rect(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        track = function_body(shell, "trackLaunch")
        self.assertIn("DropletJS.watch(", track)
        self.assertIn("DropletJS.settle(", track)

    def test_a_dock_launch_reserves_the_predicted_slot_or_the_icon(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        begin = function_body(shell, "beginLaunch")
        self.assertNotIn("DropletJS.lastRect(", begin)
        self.assertNotIn("DropletJS.fallback(", begin)
        self.assertIn("hyprctl", begin)
        self.assertIn("cursorpos", begin)
        predict = function_body(shell, "predictLaunch")
        self.assertIn('request.phase !== "hold"', predict)
        self.assertIn("DropletJS.forecast(", predict)
        self.assertIn("DropletJS.local(", predict)
        droplet = (ROOT / "bar" / "droplet" / "droplet.js").read_text(encoding="utf-8")
        tokens = (ROOT / "kit" / "tokens.js").read_text(encoding="utf-8")
        self.assertNotIn("function lastRect(", droplet)
        self.assertNotIn("function fallback(", droplet)
        self.assertNotIn("fallbackWidth", tokens)

    def test_a_mapped_window_gets_the_drop_handed_over_at_once(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        track = function_body(shell, "trackLaunch")
        self.assertIn("DropletJS.near(", track)
        self.assertIn("VitrailTokens.droplet.match", track)
        self.assertEqual(track.count("shell.handOver("), 2)
        hand = function_body(shell, "handOver")
        self.assertIn("DropletJS.fade(", hand)
        self.assertIn("launchFade.restart()", function_body(shell, "finishLaunch"))
        for gone in ("launchHold", "DropletJS.arrive(", '"placing"'):
            self.assertNotIn(gone, shell)

    def test_only_the_bar_gives_a_window_a_drop_everything_else_animates_natively(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        droplet = (ROOT / "bar" / "droplet" / "droplet.js").read_text(encoding="utf-8")
        for gone in ("keyboardPointer", "pointerRun", "result.added"):
            self.assertNotIn(gone, shell)
        for gone in ("function pointerOrigin(", "function claim(", "function arrive("):
            self.assertNotIn(gone, droplet)
        lua = (ROOT / "dots" / ".config" / "hypr" / "hyprland.lua").read_text(encoding="utf-8")
        for leaf in ("windowsIn", "windowsOut", "windowsMove", "fadeIn", "fadeOut"):
            self.assertIn(f'leaf = "{leaf}"', lua)

    def test_a_closed_window_keeps_its_last_rect_for_the_drop(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        sync = function_body(shell, "syncToplevels")
        close = function_body(shell, "beginClose")
        self.assertIn("DropletJS.sync(", sync)
        self.assertIn("beginClose(", sync)
        self.assertIn("DropletJS.closing(", close)
        self.assertIn("DropletJS.own(", close)
        self.assertIn("shell.pumpClose()", close)
        self.assertIn("closeFade.restart()", function_body(shell, "pumpClose"))

    def test_the_startup_baseline_ignores_windows_already_open(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        sync = function_body(shell, "syncToplevels")
        self.assertIn("!shell.liveWarm", sync)
        self.assertNotIn("liveReady", shell)
        self.assertIn("DropletJS.sync(({}), Hyprland.toplevels.values)", shell)
        self.assertIn("Hyprland.refreshToplevels()", sync)

    def test_the_close_burst_uses_the_burst_tokens(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        close = function_body(shell, "beginClose")
        self.assertNotIn("puff", close)
        self.assertIn("VitrailTokens.droplet.burst.duration", shell)
        tokens = (ROOT / "kit" / "tokens.js").read_text(encoding="utf-8")
        self.assertIn("burst: {", tokens)
        self.assertIn("count: 7", tokens)
        self.assertIn("duration: 250", tokens)
        burst = (ROOT / "bar" / "droplet" / "burst.js").read_text(encoding="utf-8")
        self.assertIn("function particles(", burst)
        self.assertNotIn("import", burst)

    def test_back_to_back_closes_wait_in_a_fifo_queue(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        close = function_body(shell, "beginClose")
        self.assertIn("DropletJS.enqueueClose(", close)
        self.assertIn("shell.pumpClose()", close)
        self.assertIn("DropletJS.nextClose(", function_body(shell, "pumpClose"))
        self.assertIn("shell.pumpClose()", function_body(shell, "endLaunch"))
        self.assertIn("shell.endClose()", shell)

    def test_the_gallery_shows_both_droplet_phases(self) -> None:
        gallery = (ROOT / "gallery" / "Main.qml").read_text(encoding="utf-8")
        self.assertIn("Launch droplet", gallery)
        self.assertIn('phase: "open"', gallery)
        self.assertIn('phase: "burst"', gallery)
        self.assertTrue((ROOT / "gallery" / "DropletPreview.qml").exists())

    def test_the_droplet_ignores_edit_mode(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        self.assertIn("shell.editMode", function_body(shell, "syncToplevels"))
        self.assertIn("shell.editMode", function_body(shell, "beginLaunch"))


class LauncherContextMenuWiringTests(unittest.TestCase):
    def test_launcher_uses_launcher_menu_and_open_to_action(self) -> None:
        launcher = LAUNCHER.read_text(encoding="utf-8")
        self.assertIn("LauncherMenu {", launcher)
        self.assertIn("dock.menu.openTo", launcher)
        self.assertIn('case "openTo":', launcher)
        self.assertIn("launchedToWorkspace", launcher)
        self.assertIn("root.menuPage", function_body(launcher, "reset"))

    def test_screen_and_shell_forward_workspace_context_and_launch_to_workspace(self) -> None:
        screen = SCREEN.read_text(encoding="utf-8")
        shell = SHELL.read_text(encoding="utf-8")
        for prop in ("activeWorkspace", "maxWorkspaces", "workspaces", "numerals", "launchedToWorkspace"):
            with self.subTest(screen_prop=prop):
                self.assertIn(prop, screen)
        for prop in ("activeWorkspace", "maxWorkspaces", "workspaces", "numerals", "onLaunchedToWorkspace"):
            with self.subTest(shell_prop=prop):
                self.assertIn(prop, shell)
        self.assertIn("launchFromLauncherToWorkspace", shell)
        launch_ws = function_body(shell, "launchFromLauncherToWorkspace")
        self.assertTrue(launch_ws, "shell.launchFromLauncherToWorkspace() is missing")
        self.assertIn("Hyprl.focusWorkspace(workspaceId)", launch_ws)
        self.assertIn("shell.beginLaunch(item, rect, screen, item.entry)", launch_ws)


class CrossMonitorDismissTests(unittest.TestCase):
    def test_menu_layers_support_dismiss_only_and_on_demand_focus(self) -> None:
        for path in (
            ROOT / "bar" / "desktop" / "DesktopMenuLayer.qml",
            ROOT / "bar" / "dock" / "DockMenuLayer.qml",
        ):
            text = path.read_text(encoding="utf-8")
            with self.subTest(path=path.name):
                self.assertIn("property bool dismissOnly: false", text)
                self.assertIn("WlrKeyboardFocus.OnDemand", text)
                self.assertIn("onPressed: if (root.dismissOnly) root.dismissed()", text)

    def test_shell_wires_cross_monitor_dismiss_for_single_monitor_modals(self) -> None:
        shell = SHELL.read_text(encoding="utf-8")
        for needle in (
            "dismissOnly: shell.desktopMenuOpen && shell.desktopMenuScreen !== monitor.modelData",
            "dismissOnly: shell.dockMenuOpen && shell.dockMenuScreen !== monitor.modelData",
            "readonly property bool dismissOnly: shell.launcherOpen && shell.launcherScreen !== monitor.modelData",
            "readonly property bool dismissOnly: shell.sessionOpen",
            "readonly property bool dismissOnly: shell.clipboardOpen && !clipboardLayer.here",
        ):
            with self.subTest(needle=needle):
                self.assertIn(needle, shell)
        active_toplevel = function_body(shell, "onActiveToplevelChanged")
        self.assertTrue(active_toplevel, "Hyprland.onActiveToplevelChanged() is missing")
        for screen_prop in (
            "desktopMenuScreen",
            "dockMenuScreen",
            "launcherScreen",
            "sessionScreen",
        ):
            with self.subTest(screen_prop=screen_prop):
                self.assertIn(screen_prop, active_toplevel)

    def test_tray_menu_uses_shared_row_tokens_and_separate_level_component(self) -> None:
        tray_menu = (ROOT / "bar" / "tray" / "TrayMenu.qml").read_text(encoding="utf-8")
        tray_level = (ROOT / "bar" / "tray" / "TrayMenuLevel.qml").read_text(encoding="utf-8")
        self.assertNotIn("component MenuLevel:", tray_menu)
        self.assertIn("TrayMenuLevel {", tray_menu)
        self.assertIn("VitrailTokens.desktopEdit.menuRow", tray_level)


if __name__ == "__main__":
    unittest.main()
