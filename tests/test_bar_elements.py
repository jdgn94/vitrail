"""The bar element foundation: the contract every element ships with
(docs/bar-elements.md)."""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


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
    (bar/elements/registry.js)."""
    source = (ROOT / "bar" / "elements" / "registry.js").read_text(encoding="utf-8")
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
                self.assertIn(element, registry, "no settings file in bar/elements/registry.js")
                path = ROOT / "bar" / "elements" / registry[element]
                self.assertTrue(path.exists(), f"{path.relative_to(ROOT)} is missing")
                text = path.read_text(encoding="utf-8")
                self.assertIn(f'elementId: "{element}"', text)
                self.assertRegex(text, r"(?m)^BarElementSection \{")

    def test_the_directory_lists_every_block_for_the_shell(self) -> None:
        # Quickshell does not import a component's folder implicitly when a
        # Loader loads it by URL, so bar/elements/qmldir is what makes the
        # block compile in the real shell (tests/fixtures/editor_smoke.qml).
        qmldir = (ROOT / "bar" / "elements" / "qmldir").read_text(encoding="utf-8")
        listed = dict(re.findall(r"(?m)^(\w+) 1\.0 (\w+\.qml)$", qmldir))
        for element, name in settings_registry().items():
            with self.subTest(element=element):
                self.assertEqual(listed.get(name.split(".qml")[0]), name)
        self.assertIn("BarElementSection", listed)
        self.assertIn("DisksBootList", listed)
        for path in sorted((ROOT / "bar" / "elements").glob("*.qml")):
            with self.subTest(file=path.name):
                self.assertIn(path.stem, listed, "add the file to bar/elements/qmldir")

    def test_the_workspaces_block_is_wired(self) -> None:
        # The workspaces element is not a BarElementBase button, so it is not
        # in element_ids(); its block still lives in the same registry.
        registry = settings_registry()
        self.assertIn("workspaces", registry)
        path = ROOT / "bar" / "elements" / registry["workspaces"]
        self.assertTrue(path.exists(), f"{path.relative_to(ROOT)} is missing")
        text = path.read_text(encoding="utf-8")
        self.assertIn('elementId: "workspaces"', text)
        self.assertRegex(text, r"(?m)^BarElementSection \{")

    def test_the_registry_never_names_an_element_the_bar_does_not_know(self) -> None:
        known = set(element_ids()) | {"clock", "workspaces", "tray", "media"}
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
        section = (ROOT / "bar" / "elements" / "BarElementSection.qml").read_text(encoding="utf-8")
        self.assertIn('icon: section.titled ? Elements.icon(section.elementId) : ""', section)
        # The registry is the one place: no block names its own glyph.
        for element, name in settings_registry().items():
            block = (ROOT / "bar" / "elements" / name).read_text(encoding="utf-8")
            with self.subTest(element=element):
                self.assertNotRegex(block, r"(?m)^    icon:")
        editor = (ROOT / "bar" / "desktop" / "BarLayoutTab.qml").read_text(encoding="utf-8")
        self.assertIn("Elements.icon(entry)", editor)
        self.assertNotIn("widget: {", editor, "a second icon table in the editor")

    def test_each_element_opens_its_block_in_a_dialog(self) -> None:
        # The editor arranges the bar; a row's gear opens that element's block
        # in a dialog, and the bar's own settings stay in Settings → Bar.
        layout = (ROOT / "bar" / "desktop" / "BarLayoutTab.qml").read_text(encoding="utf-8")
        for marker in (
            "BarPreview {",
            'Layouts.groups("bar")',
            "editorBarEdge",
            "editorBarConfigure-",
            "ElementDialog {",
            "openElement(",
        ):
            with self.subTest(marker=marker):
                self.assertIn(marker, layout)
        dialog = (ROOT / "bar" / "desktop" / "ElementDialog.qml").read_text(encoding="utf-8")
        for marker in ("ElementBlock {", 'root.t("bar.widget." + root.elementId)'):
            with self.subTest(marker=marker):
                self.assertIn(marker, dialog)
        self.assertFalse((ROOT / "bar" / "desktop" / "BarElementsTab.qml").exists())
        self.assertFalse((ROOT / "bar" / "desktop" / "BarTab.qml").exists())
        main = (ROOT / "shell" / "main.qml").read_text(encoding="utf-8")
        self.assertIn('key: "bar", group:', main)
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

    def test_every_element_is_hidden_by_default(self) -> None:
        layouts = (ROOT / "bar" / "layouts.js").read_text(encoding="utf-8")
        hidden = re.search(r"var DEFAULT_HIDDEN = \{ bar: \[([^\]]*)\]", layouts).group(1)
        for element in element_ids():
            with self.subTest(element=element):
                self.assertIn(f'"{element}"', hidden)

    def test_every_element_is_wired_in_the_shell_and_the_settings(self) -> None:
        shell = (ROOT / "bar" / "shell.qml").read_text(encoding="utf-8")
        page = "".join(
            path.read_text(encoding="utf-8") for path in sorted((ROOT / "bar" / "elements").glob("*Settings.qml"))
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


if __name__ == "__main__":
    unittest.main()
