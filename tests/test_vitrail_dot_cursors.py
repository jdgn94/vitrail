"""The bundled Vitrail Dot cursor pack: complete, relative and parseable.

The artwork is original and built outside this repository; these tests check
the exported Xcursor themes that ship under `assets/cursors/`.
"""

from __future__ import annotations

import unittest
from pathlib import Path

from vitrail import cursor

ROOT = Path(__file__).resolve().parent.parent
CURSORS = ROOT / "assets" / "cursors"
THEMES = ("VitrailDot-Light", "VitrailDot-Dark")

CORE = (
    "left_ptr default pointer hand2 xterm text wait watch progress left_ptr_watch grab grabbing "
    "not-allowed ns-resize ew-resize nwse-resize nesw-resize n-resize s-resize e-resize w-resize "
    "ne-resize nw-resize se-resize sw-resize col-resize row-resize zoom-in zoom-out copy alias "
    "context-menu crosshair help move all-scroll cell vertical-text"
).split()


class VitrailDotCursors(unittest.TestCase):
    def test_theme_files(self) -> None:
        for theme in THEMES:
            with self.subTest(theme=theme):
                index = CURSORS / theme / "index.theme"
                self.assertTrue(index.is_file())
                self.assertIn("[Icon Theme]", index.read_text())

    def test_core_names_exist(self) -> None:
        for theme in THEMES:
            for name in CORE:
                with self.subTest(theme=theme, name=name):
                    self.assertTrue((CURSORS / theme / "cursors" / name).exists())

    def test_symlinks_are_relative_and_resolve(self) -> None:
        for theme in THEMES:
            folder = (CURSORS / theme / "cursors").resolve()
            links = [path for path in folder.iterdir() if path.is_symlink()]
            self.assertTrue(links, theme)
            for link in links:
                with self.subTest(theme=theme, link=link.name):
                    target = link.readlink()
                    self.assertFalse(target.is_absolute())
                    self.assertTrue(link.exists(), "dangling symlink")
                    self.assertEqual(link.resolve().parent, folder)

    def test_real_files_parse(self) -> None:
        for theme in THEMES:
            folder = CURSORS / theme / "cursors"
            real = [path for path in folder.iterdir() if not path.is_symlink()]
            self.assertTrue(real, theme)
            for path in real:
                with self.subTest(theme=theme, name=path.name):
                    images = cursor.read_cursor(path)
                    self.assertTrue(images)
                    sizes = {image["width"] for image in images}
                    self.assertTrue({24, 32} <= sizes, sizes)
                    for image in images:
                        self.assertEqual(image["width"], image["height"])
                        self.assertTrue(0 <= image["xhot"] < image["width"])
                        self.assertTrue(0 <= image["yhot"] < image["height"])

    def test_wait_is_animated(self) -> None:
        for theme in THEMES:
            with self.subTest(theme=theme):
                images = cursor.read_cursor(CURSORS / theme / "cursors" / "wait")
                at_32 = [image for image in images if image["width"] == 32]
                self.assertEqual(len(at_32), 12)
                self.assertTrue(all(image["delay"] > 0 for image in at_32))


if __name__ == "__main__":
    unittest.main()
