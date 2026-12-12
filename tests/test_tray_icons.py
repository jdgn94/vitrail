"""The tray icons keep their own colours.

A single-colour tint flattens a full-colour icon (Spotify's green circle and
black logo) into a solid silhouette. The hover / open plate carries the state;
the app's artwork stays as it is, like the dock's and the launcher's icons.
"""

from __future__ import annotations

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILES = ("TrayItems.qml", "TrayPanel.qml")


class TrayIconTests(unittest.TestCase):
    def test_the_glyph_keeps_its_own_colours(self) -> None:
        for name in FILES:
            with self.subTest(file=name):
                text = (ROOT / "bar" / "tray" / name).read_text(encoding="utf-8")
                self.assertIn("IconImage {", text)
                self.assertNotIn("MultiEffect", text)
                self.assertNotIn("colorization", text)


if __name__ == "__main__":
    unittest.main()
