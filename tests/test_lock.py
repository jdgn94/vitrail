"""Native Wayland lockscreen & AOD wiring checks."""

from __future__ import annotations

import os
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class LockscreenTests(unittest.TestCase):
    def test_vitrail_lock_cli_supports_lock_aod_and_fallback(self) -> None:
        cli = ROOT / "bin" / "vitrail-lock"
        self.assertTrue(cli.is_file(), "bin/vitrail-lock must exist")
        self.assertTrue(os.access(cli, os.X_OK), "bin/vitrail-lock must be executable")
        text = cli.read_text(encoding="utf-8")
        self.assertIn("ipc call lock", text)
        self.assertIn("--aod", text)
        self.assertIn("hyprlock", text)

    def test_install_sh_symlinks_vitrail_lock(self) -> None:
        text = (ROOT / "install.sh").read_text(encoding="utf-8")
        self.assertIn("vitrail-lock", text)

    def test_hyprland_binds_super_l_to_vitrail_lock(self) -> None:
        text = (ROOT / "dots" / ".config" / "hypr" / "hyprland.lua").read_text(encoding="utf-8")
        self.assertRegex(
            text,
            r'hl\.bind\(mod\s*\.\.\s*" \+ L",\s*hl\.dsp\.exec_cmd\([^)]*vitrail-lock[^)]*\)\s*,\s*\{\s*description\s*=\s*"shell/lock"\s*\}\)',
        )

    def test_session_lock_layer_declares_wayland_lock_pam_and_idle(self) -> None:
        qml = ROOT / "bar" / "lock" / "SessionLockLayer.qml"
        self.assertTrue(qml.is_file(), "bar/lock/SessionLockLayer.qml must exist")
        text = qml.read_text(encoding="utf-8")
        for symbol in ("WlSessionLock", "WlSessionLockSurface", "PamContext", "IdleMonitor"):
            with self.subTest(symbol=symbol):
                self.assertIn(symbol, text)

    def test_shell_wires_session_lock_layer_ipc_and_video_pause(self) -> None:
        text = (ROOT / "bar" / "shell.qml").read_text(encoding="utf-8")
        self.assertIn('import "lock"', text)
        self.assertRegex(text, r"(?m)^\s*SessionLockLayer\s*\{")
        self.assertRegex(text, r'IpcHandler\s*\{\s*target:\s*"lock"')
        self.assertRegex(
            text, r"wallpaperExternallyHeld[\s\S]*shell\.locked\s*&&\s*shell\.prefBool\(\"lockscreenVideoPause\""
        )

    def test_hyprland_enables_dpms_wake_on_input(self) -> None:
        text = (ROOT / "dots" / ".config" / "hypr" / "hyprland.lua").read_text(encoding="utf-8")
        self.assertRegex(text, r"mouse_move_enables_dpms\s*=\s*true")
        self.assertRegex(text, r"key_press_enables_dpms\s*=\s*true")

    def test_shell_wires_autolock_and_display_off_idle_monitors(self) -> None:
        text = (ROOT / "bar" / "shell.qml").read_text(encoding="utf-8")
        self.assertIn("id: autoLockIdle", text)
        self.assertIn("id: displayOffIdle", text)
        self.assertIn("Hyprl.setDpms", text)

    def test_shell_wires_idle_power_action_monitor(self) -> None:
        text = (ROOT / "bar" / "shell.qml").read_text(encoding="utf-8")
        self.assertIn("id: idlePowerIdle", text)
        self.assertIn("LockJS.idlePowerCommand", text)

    def test_settings_main_wires_power_group_and_lockscreen_category(self) -> None:
        text = (ROOT / "shell" / "main.qml").read_text(encoding="utf-8")
        self.assertIn('power: app.t("nav.group.power")', text)
        self.assertIn('{ key: "lockscreen", group: "power"', text)
        self.assertIn("LockPowerPage {", text)

    def test_lock_power_page_exposes_lock_aod_display_off_and_idle_power_controls(self) -> None:
        page = ROOT / "shell" / "pages" / "LockPowerPage.qml"
        self.assertTrue(page.is_file(), "shell/pages/LockPowerPage.qml must exist")
        text = page.read_text(encoding="utf-8")
        for marker in (
            "lockscreenAutoLock",
            "lockscreenTimeout",
            "aodTimeout",
            "displayOffEnabled",
            "displayOffTimeout",
            "idlePowerAction",
            "idlePowerTimeout",
            "VitrailSelect",
        ):
            with self.subTest(marker=marker):
                self.assertIn(marker, text)


if __name__ == "__main__":
    unittest.main()
