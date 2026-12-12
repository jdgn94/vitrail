"""The clock popup's widgets are a preference, a gear and a settings section.

`dashboardWidgets` (bar.ini) is one JSON array of widget keys in the order the
popup shows them; the popup builds its tabs from it, the gear opens its section
and the section writes it back. The clock's own five have a page written for
the dashboard; every other key is a bar element with a popup body (`panel:
true` in bar/widgets.js), shown with its own panel.
"""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

from vitrail import prefs

ROOT = Path(__file__).resolve().parent.parent
DASHBOARD = ROOT / "bar" / "dashboard" / "Dashboard.qml"
POPOUT = ROOT / "bar" / "dashboard" / "DashboardPopout.qml"
SCRIPT = ROOT / "bar" / "dashboard" / "dashboard.js"
REGISTRY = ROOT / "bar" / "widgets.js"
SHELL = ROOT / "bar" / "shell.qml"
PAGE = ROOT / "bar" / "elements" / "ClockSettings.qml"
SEARCH = ROOT / "shell" / "search.js"

BUILTIN = ["calendar", "weather", "performance", "focus", "media"]
PANELS = [
    "volume",
    "updates",
    "disks",
    "containers",
    "peripherals",
    "brightness",
    "resources",
    "netusage",
    "health",
    "privacy",
    "market",
    "downloads",
    "dnd",
    "caffeine",
    "pomodoro",
    "notes",
    "clipboardbar",
    "colorpicker",
    "modes",
]
KEYS = (
    "bar.clock.widgets.help",
    *(f"dashboard.tab.{widget}" for widget in BUILTIN),
    *(f"bar.widget.{widget}" for widget in PANELS),
)


class PreferenceTests(unittest.TestCase):
    def test_the_preference_lives_in_bar_ini(self) -> None:
        self.assertEqual(prefs.file_of("dashboardWidgets"), "bar")

    def test_the_window_declares_and_aliases_it(self) -> None:
        text = (ROOT / "shell" / "Prefs.qml").read_text(encoding="utf-8")
        self.assertIn("property alias dashboardWidgets: barFile.dashboardWidgets", text)
        self.assertIn("property string dashboardWidgets:", text)

    def test_the_readme_lists_it(self) -> None:
        row = next(
            line
            for line in (ROOT / "README.md").read_text(encoding="utf-8").splitlines()
            if line.startswith("| `bar.ini` |")
        )
        self.assertIn("`dashboardWidgets`", row)


class RegistryTests(unittest.TestCase):
    def test_every_clock_panel_is_marked_in_the_registry(self) -> None:
        text = REGISTRY.read_text(encoding="utf-8")
        for widget in PANELS:
            with self.subTest(widget=widget):
                self.assertRegex(
                    text,
                    rf'id: "{widget}", surfaces: \["bar"\], group: "end", panel: true,',
                )

    def test_the_registry_offers_the_panels(self) -> None:
        text = REGISTRY.read_text(encoding="utf-8")
        self.assertIn("function panels()", text)
        self.assertIn('on("bar").filter', text)
        # The sample is the development reference, not a clock widget.
        self.assertNotRegex(text, r'id: "sample"[^\n]*panel: true')


class PopupTests(unittest.TestCase):
    def test_the_content_builds_its_tabs_from_the_preference(self) -> None:
        text = DASHBOARD.read_text(encoding="utf-8")
        self.assertIn('property string dashboardWidgets: ""', text)
        self.assertIn("Dash.shownWidgets(root.dashboardWidgets)", text)
        for key in ("calendarPage", "weatherPage", "performancePage", "focusPage", "mediaPage"):
            with self.subTest(page=key):
                self.assertIn(key, text)
        # Every other key is a bar popup body the host supplies.
        self.assertIn("property var panelFor", text)
        self.assertIn("root.extraKeys", text)
        self.assertIn("extraPages", text)
        self.assertIn('"dashboardPage-" + extraPage.modelData', text)

    def test_the_script_offers_the_bar_panels(self) -> None:
        text = SCRIPT.read_text(encoding="utf-8")
        self.assertIn('import "../widgets.js" as Widgets', text)
        self.assertIn("function availableWidgets()", text)
        self.assertIn("Widgets.panels()", text)
        self.assertIn("function meta(key)", text)
        # An empty preference still opens on the clock's own five.
        self.assertIn("return keys.length > 0 ? keys : allWidgets()", text)

    def test_the_host_passes_it_and_reports_the_gear(self) -> None:
        text = POPOUT.read_text(encoding="utf-8")
        self.assertIn('property string dashboardWidgets: ""', text)
        self.assertIn("dashboardWidgets: root.dashboardWidgets", text)
        self.assertIn("panelFor: root.panelFor", text)
        self.assertIn("property var refreshFor: function (key) {}", text)
        self.assertIn("function onCurrentTabChanged()", text)
        self.assertIn("onOpenChanged: if (root.open) root.refreshFor(panel.currentTab)", text)
        self.assertIn("signal settingsRequested()", text)
        self.assertIn("onSettingsRequested: root.settingsRequested()", text)

    def test_the_shell_feeds_it_and_opens_the_clock_section(self) -> None:
        text = SHELL.read_text(encoding="utf-8")
        self.assertIn('dashboardWidgets: shell.prefs.dashboardWidgets || ""', text)
        self.assertIn("panelFor: shell.dashboardPanelFor", text)
        self.assertIn("refreshFor: shell.dashboardRefresh", text)
        self.assertIn('onSettingsRequested: shell.openElementSettings("clock")', text)
        self.assertIn("function dashboardPanelFor(key)", text)
        self.assertIn("function dashboardShows(id)", text)

    def test_every_panel_reaches_a_component(self) -> None:
        text = SHELL.read_text(encoding="utf-8")
        block = text[text.index("function dashboardPanelFor(key)") :]
        block = block[: block.index("\n    }\n") + 1]
        found = re.findall(r'case "(\w+)": return (\w+Component)', block)
        self.assertEqual([name for name, _ in found], PANELS)
        for _, component in found:
            with self.subTest(component=component):
                # The id the switch returns must be declared in the shell.
                self.assertRegex(text, rf"\bid: {component}\b")

    def test_the_data_runs_while_the_clock_shows_a_widget(self) -> None:
        text = SHELL.read_text(encoding="utf-8")
        # Every data reader the dashboard can show stays on while its tab is up.
        for widget in (
            "volume",
            "updates",
            "health",
            "privacy",
            "disks",
            "containers",
            "peripherals",
            "market",
            "downloads",
            "brightness",
            "clipboardbar",
        ):
            with self.subTest(widget=widget):
                self.assertIn(f'dashboardShows("{widget}")', text)
        self.assertIn('dashboardShows("resources")', text)
        self.assertIn('dashboardShows("netusage")', text)
        self.assertIn("shell.dashboardTab === id", text)


class SettingsTests(unittest.TestCase):
    def test_the_clock_section_reuses_the_shared_component(self) -> None:
        text = PAGE.read_text(encoding="utf-8")
        self.assertIn('elementId: "clock"', text)
        self.assertIn("Dash.widgetRows(prefs.dashboardWidgets)", text)
        self.assertIn("Dash.withWidget(prefs.dashboardWidgets", text)
        self.assertIn('objectName: "dashboardWidgetDrag-" + widgetRow.modelData.key', text)
        self.assertNotIn("dashboardWidgetMoveUp", text)
        self.assertIn("Dash.meta(widgetRow.modelData.key)", text)

    def test_the_settings_search_points_at_the_bar_category(self) -> None:
        # The clock's own options are the element's dialog in the editor; the
        # bar's settings stay a category of the settings window.
        text = SEARCH.read_text(encoding="utf-8")
        self.assertRegex(text, r'category: "bar", tab: "frame"')
        self.assertNotIn('"bar-elements"', text)


class TranslationTests(unittest.TestCase):
    def test_all_six_files_name_the_widgets_and_the_actions(self) -> None:
        for path in sorted((ROOT / "kit" / "i18n").glob("*.json")):
            table = json.loads(path.read_text(encoding="utf-8"))
            with self.subTest(language=path.stem):
                for key in KEYS:
                    self.assertIn(key, table)
                    self.assertTrue(table[key].strip())


if __name__ == "__main__":
    unittest.main()
