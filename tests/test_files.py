"""The file manager the desktop names, not a hardcoded one."""

from __future__ import annotations

import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from vitrail import files

DESKTOP = """[Desktop Entry]
Name=Files
Exec=nautilus --new-window %U
"""


class DesktopTests(unittest.TestCase):
    def test_the_exec_line_becomes_an_argv(self) -> None:
        self.assertEqual(files.exec_argv("nautilus --new-window %U"), ["nautilus", "--new-window"])
        self.assertEqual(files.exec_argv("dolphin %u"), ["dolphin"])
        self.assertEqual(files.exec_argv('sh -c "echo %f"'), ["sh", "-c", "echo %f"])
        self.assertEqual(files.exec_argv("app --pattern=%%x %f"), ["app", "--pattern=%x"])

    def test_only_a_desktop_entry_in_the_data_folders_is_read(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            apps = root / "share" / "applications"
            apps.mkdir(parents=True)
            (apps / "org.gnome.Nautilus.desktop").write_text(DESKTOP, encoding="utf-8")
            env = {"XDG_DATA_HOME": str(root / "share"), "XDG_DATA_DIRS": str(root / "none")}
            with mock.patch.dict(os.environ, env):
                self.assertEqual(files.desktop_path("org.gnome.Nautilus.desktop"), apps / "org.gnome.Nautilus.desktop")
                self.assertIsNone(files.desktop_path("/etc/passwd"))
                self.assertIsNone(files.desktop_path("missing.desktop"))
                self.assertEqual(files.exec_of(apps / "org.gnome.Nautilus.desktop"), ["nautilus", "--new-window"])

    def test_the_configured_manager_wins(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            apps = root / "applications"
            apps.mkdir()
            (apps / "org.gnome.Nautilus.desktop").write_text(DESKTOP, encoding="utf-8")
            with mock.patch.dict(os.environ, {"XDG_DATA_HOME": str(root), "XDG_DATA_DIRS": ""}):
                self.assertEqual(
                    files.file_manager(lambda argv: "org.gnome.Nautilus.desktop\n"), ["nautilus", "--new-window"]
                )

    def test_without_a_configured_entry_the_fallback_is_used_in_order(self) -> None:
        with mock.patch.object(files.shutil, "which", return_value=None):
            self.assertEqual(files.file_manager(lambda argv: None), ["xdg-open"])
        with mock.patch.object(files.shutil, "which", return_value="/usr/bin/nautilus"):
            self.assertEqual(files.file_manager(lambda argv: ""), ["nautilus"])

    def test_open_path_runs_the_manager_on_the_path(self) -> None:
        ran: list[list[str]] = []
        with mock.patch.object(files.shutil, "which", return_value="/usr/bin/nautilus"):
            argv = files.open_path(Path("/home/me/Downloads/x.iso"), run=lambda argv: "", spawn=ran.append)
        self.assertEqual(argv, ["nautilus", "/home/me/Downloads/x.iso"])
        self.assertEqual(ran, [["nautilus", "/home/me/Downloads/x.iso"]])

    def test_the_command_line_opens_a_path(self) -> None:
        with mock.patch.object(files, "open_path") as opened:
            self.assertEqual(files.main(["open", "/home/me/a.pdf"]), 0)
        opened.assert_called_once_with(Path("/home/me/a.pdf"))

    def test_the_command_line_needs_an_option(self) -> None:
        with mock.patch("sys.stderr"):
            self.assertEqual(files.main([]), 2)

    def test_list_images_single_file_and_non_image(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            pic = root / "photo.PNG"
            pic.write_bytes(b"png")
            note = root / "notes.txt"
            note.write_text("hi", encoding="utf-8")
            self.assertEqual(files.list_images(pic), [str(pic)])
            self.assertEqual(files.list_images(note), [])
            self.assertEqual(files.list_images(root / "missing.png"), [])

    def test_list_images_directory_sorts_filters_hidden_and_limits(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name in ("zeta.jpg", "Alpha.png", "beta.webp", ".hidden.png", "video.mp4", "gamma.avif"):
                (root / name).write_bytes(b"x")
            (root / "subdir.png").mkdir()
            self.assertEqual(
                files.list_images(root),
                [
                    str(root / "Alpha.png"),
                    str(root / "beta.webp"),
                    str(root / "gamma.avif"),
                    str(root / "zeta.jpg"),
                ],
            )
            self.assertEqual(
                files.list_images(root, limit=2),
                [str(root / "Alpha.png"), str(root / "beta.webp")],
            )

    def test_the_command_line_lists_images_json(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "a.png").write_bytes(b"x")
            (root / "b.jpg").write_bytes(b"x")
            stdout = mock.MagicMock()
            with mock.patch("sys.stdout", stdout):
                rc = files.main(["images", str(root)])
            self.assertEqual(rc, 0)
            printed = "".join(call.args[0] for call in stdout.write.call_args_list)
            self.assertEqual(printed.strip(), f'["{root / "a.png"}","{root / "b.jpg"}"]')

    def test_portal_request_path_formats_sender_and_token(self) -> None:
        self.assertEqual(
            files.portal_request_path(":1.42", "vitrail_123_abc"),
            "/org/freedesktop/portal/desktop/request/1_42/vitrail_123_abc",
        )
        self.assertEqual(
            files.portal_request_path("1.99.5", "tok"),
            "/org/freedesktop/portal/desktop/request/1_99_5/tok",
        )

    def test_uri_to_local_path_decodes_file_uris_and_rejects_others(self) -> None:
        self.assertEqual(
            files.uri_to_local_path("file:///home/juan/My%20Photos"),
            "/home/juan/My Photos",
        )
        self.assertEqual(
            files.uri_to_local_path("file://localhost/tmp/folder%231"),
            "/tmp/folder#1",
        )
        self.assertEqual(files.uri_to_local_path("https://example.com/photos"), "")
        self.assertEqual(files.uri_to_local_path(""), "")
        self.assertEqual(files.uri_to_local_path("file://"), "")

    def test_the_command_line_picks_folder_json(self) -> None:
        for argv, expected_args in (
            (["pick-folder"], ("Select folder", "")),
            (["pick-folder", "Select photo folder"], ("Select photo folder", "")),
            (
                ["pick-folder", "Select photo folder", "/home/juan/Pictures"],
                ("Select photo folder", "/home/juan/Pictures"),
            ),
        ):
            with self.subTest(argv=argv):
                stdout = mock.MagicMock()
                with mock.patch.object(files, "pick_folder", return_value="/home/juan/Wallpapers") as picker:
                    with mock.patch("sys.stdout", stdout):
                        rc = files.main(argv)
                self.assertEqual(rc, 0)
                picker.assert_called_once_with(*expected_args)
                printed = "".join(call.args[0] for call in stdout.write.call_args_list)
                self.assertEqual(printed.strip(), '{"path":"/home/juan/Wallpapers"}')

        with mock.patch("sys.stderr"):
            self.assertEqual(files.main(["pick-folder", "a", "b", "c"]), 2)

    def test_default_avatar_path_and_cli(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            self.assertEqual(files.default_avatar_path(user="nobody_vitrail_test", home=root), "")
            face = root / ".face"
            face.write_bytes(b"img")
            self.assertEqual(files.default_avatar_path(user="nobody_vitrail_test", home=root), str(face))

            stdout = mock.MagicMock()
            with mock.patch.object(files, "default_avatar_path", return_value=str(face)):
                with mock.patch("sys.stdout", stdout):
                    rc = files.main(["avatar-path"])
            self.assertEqual(rc, 0)
            printed = "".join(call.args[0] for call in stdout.write.call_args_list)
            self.assertEqual(printed.strip(), f'{{"path":"{face}"}}')

    def test_the_command_line_picks_image_json(self) -> None:
        stdout = mock.MagicMock()
        with mock.patch.object(files, "pick_image", return_value="/home/juan/avatar.png") as picker:
            with mock.patch("sys.stdout", stdout):
                rc = files.main(["pick-image", "Select avatar", "/home/juan"])
        self.assertEqual(rc, 0)
        picker.assert_called_once_with("Select avatar", "/home/juan")
        printed = "".join(call.args[0] for call in stdout.write.call_args_list)
        self.assertEqual(printed.strip(), '{"path":"/home/juan/avatar.png"}')


if __name__ == "__main__":
    unittest.main()
