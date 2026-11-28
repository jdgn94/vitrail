"""The bar element foundation: the sample's Python snapshot and the contract
every element ships with (docs/bar-elements.md)."""

from __future__ import annotations

import contextlib
import io
import json
import os
import re
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from vitrail import sample

ROOT = Path(__file__).resolve().parent.parent


class SampleSnapshotTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.cache = Path(self._tmp.name)

    def state(self, now: float) -> dict:
        return sample.state(cache=self.cache, now=now)

    def test_the_first_snapshot_is_numbers_only(self) -> None:
        self.assertEqual(self.state(1000), {"counter": 1, "updated": 1000})

    def test_the_cache_serves_the_same_snapshot_inside_its_window(self) -> None:
        first = self.state(1000)
        self.assertEqual(self.state(1000 + sample.CACHE_SECONDS - 1), first)

    def test_the_counter_moves_once_the_cache_expires(self) -> None:
        self.state(1000)
        later = self.state(1000 + sample.CACHE_SECONDS)
        self.assertEqual(later, {"counter": 2, "updated": 1000 + sample.CACHE_SECONDS})

    def test_a_clock_that_went_backwards_does_not_freeze_the_cache(self) -> None:
        self.state(5000)
        self.assertEqual(self.state(100)["counter"], 2)

    def test_a_broken_cache_is_replaced_not_raised(self) -> None:
        path = sample.cache_file(self.cache)
        for broken in ("{not json", "[]", '{"saved_at": "x"}', '{"saved_at": 1, "state": {"counter": "a"}}'):
            with self.subTest(broken=broken):
                path.write_text(broken, encoding="utf-8")
                self.assertEqual(self.state(1000)["counter"], 1)

    def test_an_unwritable_cache_is_an_error_in_the_data_not_a_traceback(self) -> None:
        blocked = self.cache / "file"
        blocked.write_text("", encoding="utf-8")
        result = sample.state(cache=blocked / "inside", now=1000)
        self.assertEqual(result, {"counter": 1, "updated": 1000, "error": "cache"})

    def run_main(self, args: list[str]) -> tuple[int, str, str]:
        out, err = io.StringIO(), io.StringIO()
        env = {"XDG_CACHE_HOME": str(self.cache)}
        with mock.patch.dict(os.environ, env), contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = sample.main(args)
        return code, out.getvalue(), err.getvalue()

    def test_state_prints_one_json_object_and_exits_zero(self) -> None:
        code, out, _ = self.run_main(["state"])
        self.assertEqual(code, 0)
        self.assertEqual(set(json.loads(out)), {"counter", "updated"})
        self.assertTrue((self.cache / "vitrail" / "sample.json").exists())

    def test_state_with_an_error_exits_one_and_still_prints_json(self) -> None:
        (self.cache / "vitrail").write_text("", encoding="utf-8")
        code, out, _ = self.run_main(["state"])
        self.assertEqual(code, 1)
        self.assertEqual(json.loads(out)["error"], "cache")

    def test_anything_else_is_usage_on_stderr_and_nothing_on_stdout(self) -> None:
        for args in (["bad"], [], ["state", "extra"]):
            with self.subTest(args=args):
                code, out, err = self.run_main(args)
                self.assertEqual((code, out), (2, ""))
                self.assertIn("usage", err)


def widget_ids() -> list[str]:
    source = (ROOT / "bar" / "widgets.js").read_text(encoding="utf-8")
    return re.findall(r'\{ id: "([\w-]+)", surfaces: \["bar"\]', source)


def element_ids() -> list[str]:
    """The widgets whose button extends BarElementBase (bar/<id>/*Button.qml)."""
    # The peripherals battery's element id is "peripherals", while its folder
    # is named for the area it reads (bar/battery/), so its files can sit next
    # to battery.js. Every other element's folder is its id.
    folders = {"battery": "peripherals"}
    found = []
    for widget in widget_ids():
        folder = ROOT / "bar" / widget
        if not folder.is_dir():
            continue
        element = folders.get(widget, widget)
        for path in folder.glob("*Button.qml"):
            if re.search(r"^BarElementBase\s*\{", path.read_text(encoding="utf-8"), re.M):
                if element not in found:
                    found.append(element)
    return found


def settings_registry() -> dict[str, str]:
    """Every element with a settings block, by id, and the file that draws it
    (shell/pages/elements/registry.js)."""
    source = (ROOT / "shell" / "pages" / "elements" / "registry.js").read_text(encoding="utf-8")
    block = source.split("var FILES = {", 1)[1].split("\n}", 1)[0]
    return dict(re.findall(r'"([\w-]+)": "([\w]+\.qml)"', block))


def registry_icons() -> dict[str, str]:
    source = (ROOT / "bar" / "widgets.js").read_text(encoding="utf-8")
    return dict(re.findall(r'\{ id: "([\w-]+)", surfaces: \["bar"\][^}]*?icon: "(\w+)"', source))


class ElementSettingsTests(unittest.TestCase):
    """The Bar tab: a block per element, its registry line and its file."""

    def test_every_element_with_options_has_a_file_and_a_registry_line(self) -> None:
        registry = settings_registry()
        for element in element_ids():
            with self.subTest(element=element):
                self.assertIn(element, registry, "no settings file in shell/pages/elements/registry.js")
                path = ROOT / "shell" / "pages" / "elements" / registry[element]
                self.assertTrue(path.exists(), f"{path.relative_to(ROOT)} is missing")
                text = path.read_text(encoding="utf-8")
                self.assertIn(f'elementId: "{element}"', text)
                self.assertRegex(text, r"(?m)^BarElementSection \{")

    def test_the_directory_lists_every_block_for_the_shell(self) -> None:
        # Quickshell does not import a component's folder implicitly when a
        # Loader loads it by URL, so shell/pages/elements/qmldir is what makes the
        # block compile in the real shell (tests/fixtures/editor_smoke.qml).
        qmldir = (ROOT / "shell" / "pages" / "elements" / "qmldir").read_text(encoding="utf-8")
        listed = dict(re.findall(r"(?m)^(\w+) 1\.0 (\w+\.qml)$", qmldir))
        for element, name in settings_registry().items():
            with self.subTest(element=element):
                self.assertEqual(listed.get(name.split(".qml")[0]), name)
        self.assertIn("BarElementSection", listed)
        self.assertIn("DisksBootList", listed)
        for path in sorted((ROOT / "shell" / "pages" / "elements").glob("*.qml")):
            with self.subTest(file=path.name):
                self.assertIn(path.stem, listed, "add the file to shell/pages/elements/qmldir")

    def test_the_registry_never_names_an_element_the_bar_does_not_know(self) -> None:
        known = set(element_ids()) | {"clock"}  # the clock is its own dashboard
        for element in settings_registry():
            with self.subTest(element=element):
                self.assertIn(element, known)

    def test_every_element_wears_its_registry_icon(self) -> None:
        icons = registry_icons()
        table = (ROOT / "kit" / "icons.js").read_text(encoding="utf-8")
        for element in element_ids():
            with self.subTest(element=element):
                self.assertIn(element, icons, "no icon in bar/widgets.js")
                self.assertRegex(table, rf"(?m)^\s+{icons[element]}:", "icon missing from kit/icons.js")
        section = (ROOT / "shell" / "pages" / "elements" / "BarElementSection.qml").read_text(encoding="utf-8")
        self.assertIn('icon: section.titled ? Elements.icon(section.elementId) : ""', section)
        # The registry is the one place: no block names its own glyph.
        for element, name in settings_registry().items():
            block = (ROOT / "shell" / "pages" / "elements" / name).read_text(encoding="utf-8")
            with self.subTest(element=element):
                self.assertNotRegex(block, r"(?m)^    icon:")
        editor = (ROOT / "bar" / "desktop" / "BarEditTab.qml").read_text(encoding="utf-8")
        self.assertIn("Elements.icon(entry)", editor)
        self.assertNotIn("widget: {", editor, "a second icon table in the editor")

    def test_the_blocks_live_in_the_settings_window(self) -> None:
        # One window: the elements' blocks are a tab of Settings → Bar; the
        # editor keeps the arrangement (order, chips, dividers).
        page = (ROOT / "shell" / "pages" / "BarPage.qml").read_text(encoding="utf-8")
        self.assertIn('key: "elements"', page)
        self.assertIn("BarElementsTab {", page)
        self.assertIn('label: page.t("bar.tab.elements")', page)
        tab = (ROOT / "shell" / "pages" / "BarElementsTab.qml").read_text(encoding="utf-8")
        self.assertIn("ElementBlock {", tab)
        self.assertIn("Elements.PAGE_GROUPS", tab)
        editor = (ROOT / "bar" / "desktop" / "BarEditTab.qml").read_text(encoding="utf-8")
        for marker in ("BarPreview {", 'Layouts.groups("bar")', "editorBarEdge"):
            with self.subTest(marker=marker):
                self.assertIn(marker, editor)
        self.assertNotIn("ElementSettings {", editor)
        self.assertFalse((ROOT / "bar" / "desktop" / "ElementsTab.qml").exists())
        self.assertFalse((ROOT / "bar" / "settings").exists())
        main = (ROOT / "shell" / "main.qml").read_text(encoding="utf-8")
        self.assertNotIn('key: "bar-elements"', main)
        self.assertFalse((ROOT / "shell" / "pages" / "BarElementsPage.qml").exists())

    def test_every_language_keeps_the_editors_own_words(self) -> None:
        files = sorted((ROOT / "kit" / "i18n").glob("*.json"))
        self.assertEqual(len(files), 6)
        for path in files:
            table = json.loads(path.read_text(encoding="utf-8"))
            for key in (
                "bar.editor.preview.help",
                "bar.editor.chip.member.add",
                "bar.elements.showMode",
                "bar.elements.showMode.active",
            ):
                with self.subTest(language=path.stem, key=key):
                    self.assertTrue(table.get(key))


class ElementContractTests(unittest.TestCase):
    """What every BarElementBase element ships with, so the next one cannot forget."""

    def test_the_sample_is_found(self) -> None:
        self.assertIn("sample", element_ids())

    def test_every_element_is_hidden_by_default(self) -> None:
        layouts = (ROOT / "bar" / "layouts.js").read_text(encoding="utf-8")
        hidden = re.search(r"var DEFAULT_HIDDEN = \{ bar: \[([^\]]*)\]", layouts).group(1)
        for element in element_ids():
            with self.subTest(element=element):
                self.assertIn(f'"{element}"', hidden)

    def test_every_element_is_wired_in_the_shell_and_the_settings(self) -> None:
        shell = (ROOT / "bar" / "shell.qml").read_text(encoding="utf-8")
        page = "".join(
            path.read_text(encoding="utf-8")
            for path in sorted((ROOT / "shell" / "pages" / "elements").glob("*Settings.qml"))
        )
        gear = (ROOT / "tests" / "test_popup_gear.py").read_text(encoding="utf-8")
        for element in element_ids():
            with self.subTest(element=element):
                self.assertIn(f'case "{element}": return', shell, "widgetComponent")
                self.assertIn(f'name: "{element}"', shell, "its Popout")
                self.assertIn(f'togglePopup("{element}"', shell)
                self.assertIn(f'hoverPopup("{element}"', shell)
                self.assertIn(f'openElementSettings("{element}")', shell)
                self.assertIn(f'elementId: "{element}"', page, "its block in the editor's Bar tab")
                self.assertIn(f'("element", "{element}")', gear)

    def test_every_element_has_its_words_in_every_language(self) -> None:
        for path in sorted((ROOT / "kit" / "i18n").glob("*.json")):
            table = json.loads(path.read_text(encoding="utf-8"))
            for element in element_ids():
                with self.subTest(language=path.stem, element=element):
                    self.assertIn(f"bar.widget.{element}", table)

    def test_the_only_while_active_preference_is_one_mapped_key(self) -> None:
        prefs_map = (ROOT / "vitrail" / "prefs.map").read_text(encoding="utf-8")
        self.assertRegex(prefs_map, r"(?m)^bar barActiveOnly$")
        self.assertNotIn("sampleShowMode", prefs_map)


if __name__ == "__main__":
    unittest.main()
