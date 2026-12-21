"""The desktop widget layer sits above the wallpaper and maps only when ready.

Two cold-start races hid widgets until Desktop Edit Mode toggled visibility:
1. Placing widget windows on WlrLayer.Background put them on the same layer as
   the wallpaper, so a wallpaper mapped afterwards painted over them.
2. Mapping a PanelWindow before its async Loader resolved to non-zero size
   caused wlr-layer-shell to drop 0-sized maps.
"""

from __future__ import annotations

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DESKTOP_LAYER = ROOT / "bar" / "desktop" / "DesktopLayer.qml"


class DesktopLayerTests(unittest.TestCase):
    def test_widgets_sit_on_bottom_layer_with_dedicated_namespace(self) -> None:
        text = DESKTOP_LAYER.read_text(encoding="utf-8")
        code = "\n".join(line for line in text.splitlines() if not line.lstrip().startswith("//"))
        self.assertIn("WlrLayershell.layer: WlrLayer.Bottom", code)
        self.assertNotIn("WlrLayer.Background", code)
        self.assertIn('WlrLayershell.namespace: "vitrail-desktop"', code)

    def test_visibility_and_size_are_gated_on_measured_dimensions(self) -> None:
        text = DESKTOP_LAYER.read_text(encoding="utf-8")
        for expected in (
            "readonly property int measuredWidth: Math.ceil(host.implicitWidth)",
            "readonly property int measuredHeight: Math.ceil(host.implicitHeight)",
            "readonly property bool ready: window.measuredWidth > 0 && window.measuredHeight > 0",
            "&& window.ready",
            "implicitWidth: Math.max(1, window.measuredWidth)",
            "implicitHeight: Math.max(1, window.measuredHeight)",
        ):
            with self.subTest(expected=expected):
                self.assertIn(expected, text)

    def test_text_input_widgets_request_on_demand_keyboard_focus(self) -> None:
        text = DESKTOP_LAYER.read_text(encoding="utf-8")
        for expected in (
            'window.modelData.id === "notes"',
            'window.modelData.id === "greeting"',
            'window.modelData.id === "countdown"',
            'window.modelData.id === "worldclock"',
            "WlrLayershell.keyboardFocus: window.needsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None",
            "signal countdownAdded(string title, string target, string icon, bool alarm)",
            "onCountdownAdded: function (title, target, icon, alarm) { root.countdownAdded(title, target, icon, alarm) }",
            "signal worldClockCityAdded(string tz, string label)",
            "onWorldClockCityAdded: function (tz, label) { root.worldClockCityAdded(tz, label) }",
        ):
            with self.subTest(expected=expected):
                self.assertIn(expected, text)

    def test_visualizer_is_filtered_out_of_bottom_layer(self) -> None:
        text = DESKTOP_LAYER.read_text(encoding="utf-8")
        self.assertIn('w.id !== "visualizer"', text)
        self.assertIn("model: root.foregroundPlaced", text)


if __name__ == "__main__":
    unittest.main()
