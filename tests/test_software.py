"""The Applications page's backend: installed apps and packages, startup,
default apps, Flatpak permissions and cleanup.

Everything here is driven through injected command runners and temporary roots;
no test calls pacman, flatpak, xdg-mime, hyprctl or systemd.
"""

from __future__ import annotations

import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from vitrail import software


def roots_for(root: Path) -> software.Roots:
    home = root / "home"
    return software.Roots(
        home=home,
        config=home / ".config/vitrail",
        state=home / ".local/state/vitrail",
        data_home=home / ".local/share",
        config_dirs=(root / "etc",),
        data_dirs=(root / "usr/share",),
        cache=home / ".cache/vitrail",
    )


def desktop(name: str, exec_line: str = "app %U", extra: str = "") -> str:
    return (
        "[Desktop Entry]\n"
        "Type=Application\n"
        f"Name={name}\n"
        f"Exec={exec_line}\n"
        f"Icon={name.lower()}\n"
        "Comment=A test app\n"
        f"{extra}"
    )


def runner(
    answers: dict[tuple[str, ...], tuple[int, str, str]] | None = None, default: tuple[int, str, str] = (1, "", "")
):
    answers = answers or {}
    calls: list[list[str]] = []

    def run(argv: list[str]) -> tuple[int, str, str]:
        calls.append(argv)
        value = answers.get(tuple(argv), default)
        return value() if callable(value) else value

    run.calls = calls  # type: ignore[attr-defined]
    return run


def qi_block(
    name: str,
    version: str = "1.0-1",
    *,
    size: str = "1.00 MiB",
    reason: str = "Explicitly installed",
    required: str = "None",
    description: str = "Test package",
) -> str:
    return (
        f"Name            : {name}\n"
        f"Version         : {version}\n"
        f"Description     : {description}\n"
        f"Required By     : {required}\n"
        f"Installed Size  : {size}\n"
        f"Install Reason  : {reason}\n\n"
    )


class ExecTests(unittest.TestCase):
    def test_field_codes_are_removed(self) -> None:
        self.assertEqual(software.exec_line("Telegram -- %U"), ["Telegram"])
        self.assertEqual(software.exec_line("deal_with_it.sh %u %f"), ["deal_with_it.sh"])
        self.assertEqual(software.exec_line("app --pattern=%%x %f"), ["app", "--pattern=%x"])

    def test_an_option_whose_whole_value_is_a_field_code_is_dropped(self) -> None:
        self.assertEqual(software.exec_line("spotify --uri=%u"), ["spotify"])
        self.assertEqual(software.exec_line("spotify --uri=%u --minimized"), ["spotify", "--minimized"])

    def test_field_codes_inside_a_shell_string_are_kept(self) -> None:
        self.assertEqual(software.exec_line('sh -c "echo %f"'), ["sh", "-c", "echo %f"])

    def test_quoted_arguments_survive(self) -> None:
        self.assertEqual(software.exec_line('/opt/bin/app --name="A B" %U'), ["/opt/bin/app", "--name=A B"])
        self.assertEqual(software.exec_line('app "one two"'), ["app", "one two"])


class DesktopTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def write(self, path: Path, text: str) -> Path:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def test_parse_desktop_reads_the_fields_the_page_uses(self) -> None:
        text = desktop(
            "Spotify",
            "spotify --uri=%u",
            "Categories=AudioVideo;Audio;Player;\nTerminal=true\nNoDisplay=true\nStartupWMClass=spotify\nX-Flatpak=com.spotify.Client\n",
        )
        entry = software.parse_desktop(text, "spotify.desktop", "/usr/share/applications/spotify.desktop")
        self.assertEqual(entry["id"], "spotify.desktop")
        self.assertEqual(entry["name"], "Spotify")
        self.assertEqual(entry["comment"], "A test app")
        self.assertEqual(entry["icon"], "spotify")
        self.assertEqual(entry["exec"], ["spotify"])
        self.assertEqual(entry["categories"], ["AudioVideo", "Audio", "Player"])
        self.assertTrue(entry["terminal"])
        self.assertTrue(entry["noDisplay"])
        self.assertEqual(entry["startupWMClass"], "spotify")
        self.assertEqual(entry["flatpakId"], "com.spotify.Client")
        self.assertEqual(entry["desktopPath"], "/usr/share/applications/spotify.desktop")
        with_mimes = software.parse_desktop(
            desktop("Code", "code %F", "MimeType=application/json;text/plain;\n"), "code.desktop", "/x/code.desktop"
        )
        self.assertEqual(with_mimes["mimeTypes"], ["application/json", "text/plain"])

    def test_desktop_entries_scans_user_flatpak_and_system_and_user_wins(self) -> None:
        self.write(self.roots.data_home / "applications" / "local.desktop", desktop("Local"))
        self.write(self.roots.data_home / "applications" / "shared.desktop", desktop("User Shared"))
        self.write(
            self.roots.data_home / "flatpak" / "exports" / "share" / "applications" / "com.x.Flat.desktop",
            desktop("Flat", "flatpak run com.x.Flat"),
        )
        self.write(self.roots.data_dirs[0] / "applications" / "shared.desktop", desktop("System Shared"))
        self.write(self.roots.data_dirs[0] / "applications" / "system.desktop", desktop("System"))
        self.write(self.roots.data_dirs[0] / "applications" / "gone.desktop", desktop("Gone", extra="Hidden=true\n"))

        entries = software.desktop_entries(self.roots)
        names = [one["name"] for one in entries]
        self.assertEqual(names, sorted(names, key=lambda value: value.casefold()))
        ids = [one["id"] for one in entries]
        self.assertIn("local.desktop", ids)
        self.assertIn("com.x.Flat.desktop", ids)
        self.assertIn("system.desktop", ids)
        self.assertNotIn("gone.desktop", ids)
        shared = next(one for one in entries if one["id"] == "shared.desktop")
        self.assertEqual(shared["name"], "User Shared")

    def test_a_desktop_entry_without_name_falls_back_to_its_id(self) -> None:
        entry = software.parse_desktop("[Desktop Entry]\nExec=foo\n", "foo.desktop", "/x/foo.desktop")
        self.assertEqual(entry["name"], "foo.desktop")


class PacmanTests(unittest.TestCase):
    def test_sizes(self) -> None:
        self.assertEqual(software.parse_size("6.45 MiB"), int(6.45 * 1024 * 1024))
        self.assertEqual(software.parse_size("96.00 KiB"), 96 * 1024)
        self.assertEqual(software.parse_size("2.00 GiB"), 2 * 1024**3)
        self.assertEqual(software.parse_size("512 B"), 512)
        self.assertEqual(software.parse_size("garbage"), 0)
        self.assertEqual(software.parse_size(""), 0)

    def test_parse_pacman_qi(self) -> None:
        text = qi_block("7zip", "26.06-1", size="6.45 MiB") + qi_block(
            "libfoo", "1.0-1", size="96.00 KiB", reason="Installed as a dependency", required="7zip abc"
        )
        packages = software.parse_pacman_qi(text)
        self.assertEqual(len(packages), 2)
        seven = packages[0]
        self.assertEqual(seven["name"], "7zip")
        self.assertEqual(seven["version"], "26.06-1")
        self.assertEqual(seven["description"], "Test package")
        self.assertEqual(seven["size"], int(6.45 * 1024 * 1024))
        self.assertTrue(seven["explicit"])
        self.assertEqual(seven["requiredBy"], [])
        lib = packages[1]
        self.assertFalse(lib["explicit"])
        self.assertEqual(lib["requiredBy"], ["7zip", "abc"])

    def test_protection_rules(self) -> None:
        self.assertTrue(software.is_protected("systemd"))
        self.assertTrue(software.is_protected("linux-zen"))
        self.assertTrue(software.is_protected("hyprland"))
        self.assertFalse(software.is_protected("7zip"))
        self.assertEqual(software.protected_reason({"name": "systemd"}), "protected")
        self.assertEqual(software.protected_reason({"name": "x", "requiredBy": ["y"], "explicit": True}), "required")
        self.assertEqual(software.protected_reason({"name": "x", "requiredBy": [], "explicit": False}), "dependency")
        self.assertEqual(software.protected_reason({"name": "x", "requiredBy": [], "explicit": True}), "")

    def test_pacman_packages_sources_and_removability(self) -> None:
        text = (
            qi_block("7zip")
            + qi_block("yay-bin")
            + qi_block("libfoo", reason="Installed as a dependency")
            + qi_block("base")
        )
        run = runner({("pacman", "-Qi"): (0, text, ""), ("pacman", "-Qqem"): (0, "yay-bin\n", "")})
        packages = {one["name"]: one for one in software.pacman_packages(run=run)}
        self.assertEqual(packages["7zip"]["source"], "native")
        self.assertEqual(packages["yay-bin"]["source"], "aur")
        self.assertTrue(packages["7zip"]["removable"])
        self.assertTrue(packages["yay-bin"]["removable"])
        self.assertFalse(packages["base"]["removable"])
        self.assertEqual(packages["base"]["reason"], "protected")
        self.assertIn("hyprland", software.PROTECTED)

    def test_desktop_owners_reads_only_desktop_files(self) -> None:
        text = (
            "app /usr/share/applications/app.desktop\napp /usr/bin/app\nother /usr/share/applications/other.desktop\n"
        )
        run = runner({("pacman", "-Ql"): (0, text, "")})
        owners = software.desktop_owners(run=run)
        self.assertEqual(
            owners,
            {
                "/usr/share/applications/app.desktop": "app",
                "/usr/share/applications/other.desktop": "other",
            },
        )


class FlatpakTests(unittest.TestCase):
    def test_parse_flatpak_list(self) -> None:
        text = "com.rini.kaghez\tkaghez\t1.2\tsystem\norg.telegram.desktop\tTelegram\t5.0\tuser\n"
        apps = software.parse_flatpak_list(text)
        self.assertEqual(
            apps[0], {"id": "com.rini.kaghez", "name": "kaghez", "version": "1.2", "installation": "system"}
        )
        self.assertEqual(apps[1]["id"], "org.telegram.desktop")
        self.assertEqual(apps[1]["installation"], "user")

    def test_parse_permissions_reads_context_lists(self) -> None:
        text = (
            "[Context]\n"
            "shared=ipc;network;\n"
            "sockets=fallback-x11;wayland;pulseaudio;\n"
            "devices=dri;usb;\n"
            "filesystems=xdg-config/gtk-3.0:ro;home;host;\n"
            "\n[Session Bus Policy]\norg.kde.kdeconnect=talk\n"
        )
        perms = software.parse_permissions(text)
        self.assertEqual(
            perms,
            {"network": True, "home": True, "host": True, "wayland": True, "x11": True, "audio": True, "usb": True},
        )

    def test_parse_permissions_defaults_all_off(self) -> None:
        self.assertEqual(
            software.parse_permissions("[Context]\ndevices=dri;\n"), {one["key"]: False for one in software.PERMISSIONS}
        )

    def test_read_only_home_counts_as_home(self) -> None:
        perms = software.parse_permissions("[Context]\nfilesystems=home:ro;\n")
        self.assertTrue(perms["home"])
        self.assertFalse(perms["host"])


class DefaultsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)
        apps = self.roots.data_dirs[0] / "applications"
        apps.mkdir(parents=True)
        (apps / "firefox.desktop").write_text(
            desktop("Firefox", "firefox %u", "Categories=Network;WebBrowser;\n"), encoding="utf-8"
        )
        (apps / "thunderbird.desktop").write_text(
            desktop("Thunderbird", "thunderbird %u", "Categories=Network;Email;\n"), encoding="utf-8"
        )
        (apps / "spotify.desktop").write_text(
            desktop("Spotify", "spotify --uri=%u", "Categories=AudioVideo;Audio;Player;\n"), encoding="utf-8"
        )
        (apps / "loupe.desktop").write_text(
            desktop(
                "Loupe",
                "loupe %U",
                "Categories=Graphics;Viewer;\nMimeType=image/png;image/jpeg;image/gif;image/webp;image/bmp;\n",
            ),
            encoding="utf-8",
        )

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_defaults_state_lists_candidates_and_current(self) -> None:
        answers = {
            ("xdg-mime", "query", "default", "x-scheme-handler/http"): (0, "firefox.desktop\n", ""),
            ("xdg-mime", "query", "default", "x-scheme-handler/mailto"): (0, "thunderbird.desktop\n", ""),
            ("xdg-mime", "query", "default", "inode/directory"): (0, "", ""),
            ("xdg-mime", "query", "default", "x-scheme-handler/terminal"): (0, "", ""),
            ("xdg-mime", "query", "default", "audio/mpeg"): (0, "spotify.desktop\n", ""),
        }
        run = runner(answers)
        entries = software.desktop_entries(self.roots)
        defaults = {row["key"]: row for row in software.defaults_state(self.roots, entries, run=run)}
        browser = defaults["browser"]
        self.assertEqual(browser["current"], "firefox.desktop")
        self.assertEqual([option["id"] for option in browser["options"]], ["firefox.desktop"])
        self.assertEqual(defaults["files"]["current"], "")
        self.assertEqual(defaults["files"]["options"], [])
        self.assertEqual([option["id"] for option in defaults["music"]["options"]], ["spotify.desktop"])
        self.assertTrue(all("mimes" not in row for row in defaults.values()))

    def test_images_row_lists_image_viewers_and_sets_every_image_mime(self) -> None:
        answers = {
            ("xdg-mime", "query", "default", "image/png"): (0, "loupe.desktop\n", ""),
        }
        run = runner(answers)
        entries = software.desktop_entries(self.roots)
        defaults = {row["key"]: row for row in software.defaults_state(self.roots, entries, run=run)}
        images = defaults["images"]
        compare_set = [option["id"] for option in images["options"]]
        self.assertEqual(compare_set, ["loupe.desktop"])
        self.assertEqual(images["current"], "loupe.desktop")
        writes = runner(default=(0, "", ""))
        self.assertEqual(software.apply("defaults:images:loupe.desktop", self.roots, run=writes), 0)
        written = [call for call in writes.calls if call[:2] == ["xdg-mime", "default"]]
        self.assertEqual(
            written,
            [
                ["xdg-mime", "default", "loupe.desktop", "image/png"],
                ["xdg-mime", "default", "loupe.desktop", "image/jpeg"],
                ["xdg-mime", "default", "loupe.desktop", "image/gif"],
                ["xdg-mime", "default", "loupe.desktop", "image/webp"],
                ["xdg-mime", "default", "loupe.desktop", "image/bmp"],
            ],
        )

    def test_defaults_apply_sets_every_mime_of_the_row(self) -> None:
        run = runner(default=(0, "", ""))
        code = software.apply("defaults:browser:firefox.desktop", self.roots, run=run)
        self.assertEqual(code, 0)
        written = [call for call in run.calls if call[:2] == ["xdg-mime", "default"]]
        self.assertEqual(
            written,
            [
                ["xdg-mime", "default", "firefox.desktop", "x-scheme-handler/http"],
                ["xdg-mime", "default", "firefox.desktop", "x-scheme-handler/https"],
                ["xdg-mime", "default", "firefox.desktop", "text/html"],
            ],
        )
        state = json.loads((self.roots.config / "apps-state.json").read_text(encoding="utf-8"))
        self.assertEqual(state["result"]["verb"], "defaults")
        self.assertEqual(state["result"]["code"], 0)

    def test_defaults_refuses_unknown_key_missing_id_and_empty_id(self) -> None:
        for request in ("defaults:nope:firefox.desktop", "defaults:browser:nope.desktop", "defaults:browser:"):
            with self.subTest(request=request):
                run = runner()
                self.assertEqual(software.apply(request, self.roots, run=run), 2)
                self.assertEqual([call for call in run.calls if call[:2] == ["xdg-mime", "default"]], [])


class RequestTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)
        apps = self.roots.data_dirs[0] / "applications"
        apps.mkdir(parents=True)
        (apps / "7zip.desktop").write_text(desktop("7-Zip", "/usr/bin/7z %f"), encoding="utf-8")
        (apps / "com.x.Flat.desktop").write_text(desktop("Flat", "flatpak run com.x.Flat"), encoding="utf-8")
        (apps / "local.desktop").write_text(desktop("Local", "local-app %u"), encoding="utf-8")
        (apps / "protected.desktop").write_text(desktop("Hyprland", "hyprland %u"), encoding="utf-8")
        self.qi = qi_block("7zip") + qi_block("systemd") + qi_block("hyprland") + qi_block("flatpkg")
        self.owners = f"7zip {apps / '7zip.desktop'}\nsystemd {apps / 'protected.desktop'}\n"
        self.flatpak = "com.x.Flat\tFlat\t1.0\tsystem\n"

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def answers(self, extra=None):
        base = {
            ("pacman", "-Qi"): (0, self.qi, ""),
            ("pacman", "-Qqem"): (0, "", ""),
            ("pacman", "-Ql"): (0, self.owners, ""),
            ("pacman", "-Qdtq"): (0, "", ""),
            ("flatpak", "list", "--app", "--columns=application,name,version,installation"): (0, self.flatpak, ""),
            ("flatpak", "info", "--show-permissions", "com.x.Flat"): (0, "[Context]\nshared=network;\n", ""),
            ("hyprctl", "monitors", "-j"): (0, "[]", ""),
        }
        for key in list(base):
            if key[0] == "xdg-mime":
                break
        for mime in (
            "x-scheme-handler/http",
            "x-scheme-handler/mailto",
            "inode/directory",
            "x-scheme-handler/terminal",
            "audio/mpeg",
        ):
            base[("xdg-mime", "query", "default", mime)] = (0, "", "")
        if extra:
            base.update(extra)
        return base

    def make(self, extra=None):
        return runner(self.answers(extra), (0, "", ""))

    def test_parse_request_decodes_payloads(self) -> None:
        verb, args = software.parse_request("remove-app:my%20app%3Aname.desktop")
        self.assertEqual(verb, "remove-app")
        self.assertEqual(args, ["my app:name.desktop"])
        with self.assertRaises(ValueError):
            software.parse_request("")
        with self.assertRaises(ValueError):
            software.parse_request("Bad Verb")
        with self.assertRaises(ValueError):
            software.parse_request("bad_verb:x")

    def test_remove_package_runs_pkexec_for_a_removable_package(self) -> None:
        extra = {("pkexec", "pacman", "-Rns", "--noconfirm", "7zip"): (0, "removed", "")}
        run = self.make(extra)
        self.assertEqual(software.apply("remove-package:7zip", self.roots, run=run, env={}), 0)
        self.assertIn(["pkexec", "pacman", "-Rns", "--noconfirm", "7zip"], run.calls)

    def test_remove_package_refuses_protected_and_required_packages(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("remove-package:systemd", self.roots, run=run, env={}), 2)
        self.assertEqual([call for call in run.calls if call[0] == "pkexec"], [])
        state = json.loads((self.roots.config / "apps-state.json").read_text(encoding="utf-8"))
        self.assertEqual(state["result"]["code"], 2)

    def test_remove_package_refuses_unknown_packages(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("remove-package:nope", self.roots, run=run, env={}), 1)
        self.assertEqual([call for call in run.calls if call[0] == "pkexec"], [])

    def test_remove_app_uses_pkexec_for_a_pacman_app(self) -> None:
        extra = {("pkexec", "pacman", "-Rns", "--noconfirm", "7zip"): (0, "", "")}
        run = self.make(extra)
        self.assertEqual(software.apply("remove-app:7zip.desktop", self.roots, run=run, env={}), 0)
        self.assertIn(["pkexec", "pacman", "-Rns", "--noconfirm", "7zip"], run.calls)

    def test_remove_app_uses_flatpak_for_a_flatpak_app(self) -> None:
        extra = {("flatpak", "uninstall", "--noninteractive", "--system", "com.x.Flat"): (0, "", "")}
        run = self.make(extra)
        self.assertEqual(software.apply("remove-app:com.x.Flat.desktop", self.roots, run=run, env={}), 0)
        self.assertIn(["flatpak", "uninstall", "--noninteractive", "--system", "com.x.Flat"], run.calls)

    def test_remove_app_uses_flatpak_user_for_a_user_installation(self) -> None:
        flatpak = "com.x.Flat\tFlat\t1.0\tuser\n"
        extra = {
            ("flatpak", "list", "--app", "--columns=application,name,version,installation"): (0, flatpak, ""),
            ("flatpak", "uninstall", "--noninteractive", "--user", "com.x.Flat"): (0, "", ""),
        }
        run = self.make(extra)
        self.assertEqual(software.apply("remove-app:com.x.Flat.desktop", self.roots, run=run, env={}), 0)
        self.assertIn(["flatpak", "uninstall", "--noninteractive", "--user", "com.x.Flat"], run.calls)

    def test_remove_app_refuses_protected_and_unowned(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("remove-app:protected.desktop", self.roots, run=run, env={}), 2)
        self.assertEqual(software.apply("remove-app:local.desktop", self.roots, run=run, env={}), 2)
        self.assertEqual(
            [
                call
                for call in run.calls
                if call[0] in ("pkexec", "flatpak") and call[1:2] != ["list"] and call[1:2] != ["info"]
            ],
            [],
        )

    def test_remove_app_unknown_is_an_error(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("remove-app:nope.desktop", self.roots, run=run, env={}), 1)

    def test_open_app_opens_the_desktop_files_folder(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("open-app:7zip.desktop", self.roots, run=run, env={}), 0)
        path = str(self.roots.data_dirs[0] / "applications")
        file_manager = [call for call in run.calls if call[-1:] == [path]]
        self.assertTrue(file_manager, run.calls)
        self.assertEqual(file_manager[0][-1], path)

    def test_open_package_prefers_the_desktop_file_folder(self) -> None:
        files = "/usr/bin/7z\n/usr/share/applications/7zip.desktop\n/usr/share/doc/7zip/README\n"
        extra = {("pacman", "-Qlq", "7zip"): (0, files, "")}
        run = self.make(extra)
        self.assertEqual(software.apply("open-package:7zip", self.roots, run=run, env={}), 0)
        opened = [call for call in run.calls if call[-1:] == ["/usr/share/applications"]]
        self.assertTrue(opened, run.calls)

    def test_open_package_falls_back_to_the_binary_folder(self) -> None:
        files = "/usr/bin/7z\n/usr/share/doc/7zip/README\n"
        extra = {("pacman", "-Qlq", "7zip"): (0, files, "")}
        run = self.make(extra)
        self.assertEqual(software.apply("open-package:7zip", self.roots, run=run, env={}), 0)
        opened = [call for call in run.calls if call[-1:] == ["/usr/bin"]]
        self.assertTrue(opened, run.calls)

    def test_open_package_without_files_is_an_error(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("open-package:nope", self.roots, run=run, env={}), 1)

    def test_copy_detaches_wl_copy_with_the_quoted_command(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("copy:7zip.desktop", self.roots, run=run, env={}), 0)
        copies = [call for call in run.calls if "wl-copy" in call]
        self.assertTrue(copies, run.calls)
        self.assertIn("wl-copy", copies[0])
        self.assertIn("/usr/bin/7z", copies[0])

    def test_run_without_hyprland_detaches_through_systemd_run(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("run:7zip.desktop", self.roots, run=run, env={}), 0)
        detached = [call for call in run.calls if call[:1] == ["systemd-run"]]
        self.assertTrue(detached, run.calls)
        self.assertEqual(detached[0][-1], "/usr/bin/7z")

    def test_clean_orphans_filters_protected_and_removes_the_rest(self) -> None:
        extra = {
            ("pacman", "-Qdtq"): (0, "systemd\norphan-a\nlinux-headers\norphan-b\n", ""),
            ("pkexec", "pacman", "-Rns", "--noconfirm", "orphan-a", "orphan-b"): (0, "", ""),
        }
        run = self.make(extra)
        self.assertEqual(software.apply("clean-orphans", self.roots, run=run, env={}), 0)
        self.assertIn(["pkexec", "pacman", "-Rns", "--noconfirm", "orphan-a", "orphan-b"], run.calls)

    def test_clean_orphans_with_none_does_nothing(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("clean-orphans", self.roots, run=run, env={}), 0)
        self.assertEqual([call for call in run.calls if call[0] == "pkexec"], [])

    def test_clean_flatpak_runs_user_and_system(self) -> None:
        extra = {
            ("flatpak", "uninstall", "--unused", "--noninteractive", "--user"): (0, "", ""),
            ("flatpak", "uninstall", "--unused", "--noninteractive", "--system"): (0, "", ""),
        }
        run = self.make(extra)
        self.assertEqual(software.apply("clean-flatpak", self.roots, run=run, env={}), 0)
        self.assertIn(["flatpak", "uninstall", "--unused", "--noninteractive", "--user"], run.calls)
        self.assertIn(["flatpak", "uninstall", "--unused", "--noninteractive", "--system"], run.calls)

    def test_flatpak_permission_toggle_runs_override(self) -> None:
        extra = {
            ("flatpak", "override", "--user", "--unshare=network", "com.x.Flat"): (0, "", ""),
            ("flatpak", "override", "--user", "--device=usb", "com.x.Flat"): (0, "", ""),
        }
        run = self.make(extra)
        self.assertEqual(software.apply("flatpak-permission:com.x.Flat:network:off", self.roots, run=run, env={}), 0)
        self.assertEqual(software.apply("flatpak-permission:com.x.Flat:usb:on", self.roots, run=run, env={}), 0)
        self.assertIn(["flatpak", "override", "--user", "--unshare=network", "com.x.Flat"], run.calls)
        self.assertIn(["flatpak", "override", "--user", "--device=usb", "com.x.Flat"], run.calls)

    def test_flatpak_permission_refuses_unknown_key_and_bad_toggle(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("flatpak-permission:com.x.Flat:nope:on", self.roots, run=run, env={}), 2)
        self.assertEqual(software.apply("flatpak-permission:com.x.Flat:usb:maybe", self.roots, run=run, env={}), 2)
        self.assertEqual(software.apply("flatpak-reset:", self.roots, run=run, env={}), 2)

    def test_flatpak_reset_runs_reset(self) -> None:
        extra = {("flatpak", "override", "--user", "--reset", "com.x.Flat"): (0, "", "")}
        run = self.make(extra)
        self.assertEqual(software.apply("flatpak-reset:com.x.Flat", self.roots, run=run, env={}), 0)
        self.assertIn(["flatpak", "override", "--user", "--reset", "com.x.Flat"], run.calls)

    def test_unknown_request_is_refused(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("explode:now", self.roots, run=run, env={}), 2)

    def test_refresh_rewrites_state(self) -> None:
        run = self.make()
        self.assertEqual(software.apply("refresh", self.roots, run=run, env={}), 0)
        state = json.loads((self.roots.config / "apps-state.json").read_text(encoding="utf-8"))
        self.assertEqual(state["result"]["verb"], "refresh")
        self.assertTrue(state["updated"] > 0)


class FileDefaultsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)
        apps = self.roots.data_dirs[0] / "applications"
        apps.mkdir(parents=True)
        (apps / "code.desktop").write_text(
            desktop(
                "Visual Studio Code",
                "code %F",
                "Categories=TextEditor;Development;IDE;\nMimeType=application/x-code-workspace;\n",
            ),
            encoding="utf-8",
        )
        (apps / "firefox.desktop").write_text(
            desktop("Firefox", "firefox %u", "Categories=Network;WebBrowser;\nMimeType=application/json;text/html;\n"),
            encoding="utf-8",
        )
        (apps / "loupe.desktop").write_text(
            desktop("Loupe", "loupe %U", "Categories=Graphics;Viewer;\nMimeType=image/png;image/jpeg;\n"),
            encoding="utf-8",
        )
        self.roots.config.parent.mkdir(parents=True, exist_ok=True)
        (self.roots.config.parent / "mimeapps.list").write_text(
            "[Default Applications]\n"
            "application/json=code.desktop\n"
            "image/png=loupe.desktop\n"
            "\n[Added Associations]\n"
            "application/json=firefox.desktop;code.desktop;\n",
            encoding="utf-8",
        )

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_parse_mimeapps_reads_only_default_associations(self) -> None:
        defaults = software.parse_mimeapps(
            "# comment\n[Default Applications]\napplication/json=code.desktop;firefox.desktop;\n"
            "text/plain=vim.desktop\n[Added Associations]\ntext/plain=code.desktop\n"
        )
        self.assertEqual(defaults, {"application/json": "code.desktop", "text/plain": "vim.desktop"})

    def test_parse_globs_lists_extension_patterns(self) -> None:
        globs = software.parse_globs(
            "50:application/json:*.json\n50:application/json:*.jsonc\n50:image/png:*.png\n"
            "80:text/plain:*.txt\n50:application/xml:*.xml\n"
        )
        self.assertEqual(globs["application/json"], ["*.json", "*.jsonc"])
        self.assertEqual(globs["image/png"], ["*.png"])

    def test_file_defaults_include_configured_and_common_types_with_compatible_apps(self) -> None:
        answers = {
            ("xdg-mime", "query", "default", "text/markdown"): (0, "code.desktop\n", ""),
            ("xdg-mime", "query", "default", "application/json"): (0, "firefox.desktop\n", ""),
        }
        run = runner(answers)
        entries = software.desktop_entries(self.roots)
        rows = software.file_defaults_state(self.roots, entries, run=run, globs={"application/json": ["*.json"]})
        by_mime = {row["mime"]: row for row in rows}
        self.assertIn("application/json", by_mime)
        self.assertIn("image/png", by_mime)
        self.assertIn("text/markdown", by_mime, "a common type is always listed")
        json_row = by_mime["application/json"]
        self.assertEqual(json_row["current"], "code.desktop", "the configured default wins over the query")
        self.assertEqual(json_row["globs"], ["*.json"])
        self.assertEqual(json_row["mime"], "application/json")
        ids = {option["id"] for option in json_row["options"]}
        self.assertIn("code.desktop", ids, "an editor is compatible with JSON even without MimeType")
        self.assertIn("firefox.desktop", ids, "the declared MimeType makes Firefox compatible")
        self.assertNotIn("loupe.desktop", ids)
        image_row = by_mime["image/png"]
        self.assertEqual(image_row["current"], "loupe.desktop")
        self.assertIn("loupe.desktop", {option["id"] for option in image_row["options"]})
        markdown = by_mime["text/markdown"]
        self.assertEqual(markdown["current"], "code.desktop")
        self.assertIn("code.desktop", {option["id"] for option in markdown["options"]})

    def test_file_default_request_sets_the_mime_and_refuses_bad_input(self) -> None:
        run = runner(default=(0, "", ""))
        self.assertEqual(software.apply("file-default:application%2Fjson:code.desktop", self.roots, run=run, env={}), 0)
        self.assertIn(["xdg-mime", "default", "code.desktop", "application/json"], run.calls)
        writes = runner(default=(0, "", ""))
        self.assertEqual(software.apply("file-default:not-a-mime:code.desktop", self.roots, run=writes, env={}), 2)
        self.assertEqual(
            software.apply("file-default:application/json:nope.desktop", self.roots, run=writes, env={}), 2
        )
        self.assertEqual(software.apply("file-default:application/json:", self.roots, run=writes, env={}), 2)
        self.assertEqual([call for call in writes.calls if call[:2] == ["xdg-mime", "default"]], [])


class DetachTests(unittest.TestCase):
    def test_hyprland_dispatch_escapes_the_command_and_rules(self) -> None:
        run = runner(default=(0, "", ""))
        code = software.detach(
            ["playerctl", "play"],
            {"workspace": "2 silent"},
            run=run,
            which=lambda name: "/usr/bin/hyprctl" if name == "hyprctl" else None,
            env={"HYPRLAND_INSTANCE_SIGNATURE": "abc"},
        )
        self.assertEqual(code, 0)
        call = run.calls[0]
        self.assertEqual(call[:2], ["hyprctl", "dispatch"])
        self.assertEqual(call[2], 'hl.dsp.exec_cmd("playerctl play", { workspace = "2 silent" })')

    def test_hyprland_dispatch_escapes_quotes(self) -> None:
        self.assertEqual(
            software.hypr_dispatch(["sh", "-c", 'echo "hi"'], {}),
            'hl.dsp.exec_cmd("sh -c \'echo \\"hi\\"\'", {})',
        )

    def test_without_hyprland_it_uses_systemd_run(self) -> None:
        run = runner(default=(0, "", ""))
        code = software.detach(["kitty"], None, run=run, which=lambda name: None, env={})
        self.assertEqual(code, 0)
        self.assertEqual(run.calls[0], ["systemd-run", "--user", "--collect", "--quiet", "--", "kitty"])

    def test_without_hyprland_session_it_uses_systemd_run_even_if_hyprctl_exists(self) -> None:
        run = runner(default=(0, "", ""))
        software.detach(["kitty"], None, run=run, which=lambda name: "/usr/bin/hyprctl", env={})
        self.assertEqual(run.calls[0][0], "systemd-run")


class StateTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)
        apps = self.roots.data_dirs[0] / "applications"
        apps.mkdir(parents=True)
        (apps / "7zip.desktop").write_text(desktop("7-Zip", "/usr/bin/7z %f"), encoding="utf-8")
        (apps / "com.x.Flat.desktop").write_text(desktop("Flat", "flatpak run com.x.Flat"), encoding="utf-8")
        (apps / "hidden.desktop").write_text(desktop("Hidden App", "hidden %u"), encoding="utf-8")
        (apps / "nodisplay.desktop").write_text(
            desktop("No Display", "nodisplay %u", "NoDisplay=true\n"), encoding="utf-8"
        )
        self.roots.state.mkdir(parents=True)
        (self.roots.state / "launcher.json").write_text(json.dumps({"hidden": ["hidden.desktop"]}), encoding="utf-8")
        self.roots.config.mkdir(parents=True)
        (self.roots.config / "apps.ini").write_text(
            '[apps]\nstartupApps="[{\\"id\\":\\"flat.desktop\\",\\"workspace\\":2,\\"monitor\\":\\"DP-1\\",\\"mode\\":\\"background\\",\\"delay\\":5},'
            '{\\"id\\":\\"gone.desktop\\",\\"workspace\\":0,\\"monitor\\":\\"\\",\\"mode\\":\\"window\\",\\"delay\\":0}]"\n',
            encoding="utf-8",
        )
        self.qi = qi_block("7zip") + qi_block("systemd")
        self.owners = f"7zip {apps / '7zip.desktop'}\nsystemd {apps / 'nodisplay.desktop'}\n"

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def command(self):
        answers = {
            ("pacman", "-Qi"): (0, self.qi, ""),
            ("pacman", "-Qqem"): (0, "", ""),
            ("pacman", "-Ql"): (0, self.owners, ""),
            ("pacman", "-Qdtq"): (0, "orphan-a\nsystemd\n", ""),
            ("flatpak", "list", "--app", "--columns=application,name,version,installation"): (
                0,
                "com.x.Flat\tFlat\t1.0\tsystem\n",
                "",
            ),
            ("flatpak", "info", "--show-permissions", "com.x.Flat"): (0, "[Context]\nshared=network;\n", ""),
            ("hyprctl", "monitors", "-j"): (0, json.dumps([{"name": "DP-1"}, {"description": "none"}]), ""),
        }
        for mime in (
            "x-scheme-handler/http",
            "x-scheme-handler/mailto",
            "inode/directory",
            "x-scheme-handler/terminal",
            "audio/mpeg",
        ):
            answers[("xdg-mime", "query", "default", mime)] = (0, "", "")
        return runner(answers)

    def test_state_separates_apps_and_packages_and_resolves_sources(self) -> None:
        data = software.state(self.roots, run=self.command(), which=lambda name: None, env={})
        apps = {one["id"]: one for one in data["apps"]}
        self.assertNotIn("nodisplay.desktop", apps)
        seven = apps["7zip.desktop"]
        self.assertEqual(seven["source"], "pacman")
        self.assertEqual(seven["package"], "7zip")
        self.assertEqual(seven["version"], "1.0-1")
        self.assertTrue(seven["removable"])
        flat = apps["com.x.Flat.desktop"]
        self.assertEqual(flat["source"], "flatpak")
        self.assertEqual(flat["package"], "com.x.Flat")
        self.assertTrue(flat["removable"])
        self.assertTrue(apps["hidden.desktop"]["hidden"])
        self.assertEqual(data["hidden"], ["hidden.desktop"])
        packages = {one["name"]: one for one in data["packages"]}
        self.assertTrue(packages["7zip"]["removable"])
        self.assertFalse(packages["systemd"]["removable"])
        self.assertEqual(packages["systemd"]["reason"], "protected")
        self.assertEqual(data["orphans"], ["orphan-a"])
        self.assertEqual(data["monitors"], ["DP-1"])

    def test_state_resolves_startup_and_background_capability(self) -> None:
        apps = self.roots.data_dirs[0] / "applications"
        (apps / "org.telegram.desktop.desktop").write_text(desktop("Telegram", "Telegram -- %U"), encoding="utf-8")
        (apps / "spotify.desktop").write_text(desktop("Spotify", "spotify --uri=%u"), encoding="utf-8")
        self.roots.config.mkdir(parents=True, exist_ok=True)
        (self.roots.config / "apps.ini").write_text(
            '[apps]\nstartupApps="[{\\"id\\":\\"org.telegram.desktop.desktop\\",\\"workspace\\":1,\\"monitor\\":\\"\\",\\"mode\\":\\"background\\",\\"delay\\":0},'
            '{\\"id\\":\\"spotify.desktop\\",\\"workspace\\":0,\\"monitor\\":\\"\\",\\"mode\\":\\"background\\",\\"delay\\":3},'
            '{\\"id\\":\\"gone.desktop\\",\\"workspace\\":0,\\"monitor\\":\\"\\",\\"mode\\":\\"window\\",\\"delay\\":0}]"\n',
            encoding="utf-8",
        )
        data = software.state(self.roots, run=self.command(), which=lambda name: None, env={})
        startup = {one["id"]: one for one in data["startup"]}
        telegram = startup["org.telegram.desktop.desktop"]
        self.assertTrue(telegram["background"])
        self.assertEqual(telegram["mode"], "background")
        self.assertEqual(telegram["workspace"], 1)
        self.assertTrue(startup["gone.desktop"]["missing"])
        self.assertEqual(startup["gone.desktop"]["name"], "gone.desktop")
        flat = next(one for one in data["flatpaks"] if one["id"] == "com.x.Flat")
        self.assertEqual(flat["permissions"]["network"], True)
        self.assertEqual(flat["permissions"]["usb"], False)

    def test_state_system_autostart_entries(self) -> None:
        user_auto = self.roots.home / ".config" / "autostart"
        user_auto.mkdir(parents=True)
        (user_auto / "spotify.desktop").write_text(desktop("Spotify", "spotify"), encoding="utf-8")
        system_auto = self.roots.config_dirs[0] / "autostart"
        system_auto.mkdir(parents=True)
        (system_auto / "kde-only.desktop").write_text(desktop("KDE", "kde", "OnlyShowIn=KDE;\n"), encoding="utf-8")
        (system_auto / "daemon.desktop").write_text(desktop("Daemon", "daemon"), encoding="utf-8")
        data = software.state(
            self.roots, run=self.command(), which=lambda name: None, env={"XDG_CURRENT_DESKTOP": "Hyprland"}
        )
        entries = {one["id"]: one for one in data["systemAutostart"]}
        self.assertIn("spotify.desktop", entries)
        self.assertEqual(entries["spotify.desktop"]["source"], "user")
        self.assertTrue(entries["spotify.desktop"]["enabled"])
        self.assertIn("daemon.desktop", entries)
        self.assertEqual(entries["daemon.desktop"]["source"], "system")
        self.assertNotIn("kde-only.desktop", entries)

    def test_state_apps_carry_background_support(self) -> None:
        apps = self.roots.data_dirs[0] / "applications"
        (apps / "org.telegram.desktop.desktop").write_text(desktop("Telegram", "Telegram -- %U"), encoding="utf-8")
        (apps / "toolbox.desktop").write_text(
            desktop("Toolbox", "/opt/jetbrains-toolbox/bin/jetbrains-toolbox %u"), encoding="utf-8"
        )
        (apps / "spotify.desktop").write_text(desktop("Spotify", "spotify --uri=%u"), encoding="utf-8")
        (apps / "7zip.desktop").write_text(desktop("7-Zip", "/usr/bin/7z %f"), encoding="utf-8")
        data = software.state(self.roots, run=self.command(), which=lambda name: None, env={})
        apps = {one["id"]: one for one in data["apps"]}
        self.assertTrue(apps["org.telegram.desktop.desktop"]["background"])
        self.assertTrue(apps["toolbox.desktop"]["background"])
        self.assertTrue(apps["spotify.desktop"]["background"])
        self.assertFalse(apps["7zip.desktop"]["background"])

    def test_write_state_is_atomic_and_updated_only_grows(self) -> None:
        folder = self.roots.config
        path = folder / "apps-state.json"
        software.write_state({"updated": 100, "apps": []}, folder)
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        first = json.loads(path.read_text(encoding="utf-8"))["updated"]
        self.assertEqual(first, 100)
        software.write_state({"updated": 100, "apps": []}, folder)
        second = json.loads(path.read_text(encoding="utf-8"))["updated"]
        self.assertGreater(second, first)
        software.write_state({"updated": 99, "apps": []}, folder)
        third = json.loads(path.read_text(encoding="utf-8"))["updated"]
        self.assertGreater(third, second)
        self.assertEqual(list(folder.glob("*.tmp")), [])

    def test_state_updated_grows_even_when_written_twice_in_one_millisecond(self) -> None:
        data = software.state(self.roots, run=self.command(), which=lambda name: None, env={})
        software.write_state(data, self.roots.config)
        first = json.loads((self.roots.config / "apps-state.json").read_text(encoding="utf-8"))["updated"]
        data = software.state(self.roots, run=self.command(), which=lambda name: None, env={})
        software.write_state(data, self.roots.config)
        second = json.loads((self.roots.config / "apps-state.json").read_text(encoding="utf-8"))["updated"]
        self.assertGreater(second, first)


class HiddenTests(unittest.TestCase):
    def test_launcher_hidden_reads_the_state_file(self) -> None:
        with TemporaryDirectory() as folder:
            root = Path(folder)
            roots = roots_for(root)
            roots.state.mkdir(parents=True)
            (roots.state / "launcher.json").write_text(
                json.dumps({"hidden": ["a.desktop", 3, "b.desktop"]}), encoding="utf-8"
            )
            self.assertEqual(software.launcher_hidden(roots), ["a.desktop", "b.desktop"])

    def test_launcher_hidden_without_or_with_broken_file_is_empty(self) -> None:
        with TemporaryDirectory() as folder:
            roots = roots_for(Path(folder))
            self.assertEqual(software.launcher_hidden(roots), [])
            roots.state.mkdir(parents=True)
            (roots.state / "launcher.json").write_text("{not json", encoding="utf-8")
            self.assertEqual(software.launcher_hidden(roots), [])


class AutostartTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)
        self.user = self.roots.home / ".config" / "autostart"
        self.system = self.roots.config_dirs[0] / "autostart"
        self.user.mkdir(parents=True)
        self.system.mkdir(parents=True)

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_parse_autostart_reads_the_xdg_fields(self) -> None:
        fields = software.parse_autostart(
            "[Desktop Entry]\nName=Spotify\nExec=spotify --uri=%u\nHidden=true\n"
            "X-GNOME-Autostart-enabled=false\nOnlyShowIn=KDE;GNOME;\nNotShowIn=XFCE;\n"
        )
        self.assertEqual(fields["name"], "Spotify")
        self.assertEqual(fields["exec"], "spotify --uri=%u")
        self.assertTrue(fields["hidden"])
        self.assertFalse(fields["gnomeEnabled"])
        self.assertEqual(fields["onlyShowIn"], ["KDE", "GNOME"])
        self.assertEqual(fields["notShowIn"], ["XFCE"])

    def test_applicability_respects_the_current_desktop(self) -> None:
        (self.system / "kde.desktop").write_text(desktop("KDE", "kde", "OnlyShowIn=KDE;\n"), encoding="utf-8")
        (self.system / "notkde.desktop").write_text(desktop("No KDE", "notkde", "NotShowIn=KDE;\n"), encoding="utf-8")
        (self.system / "any.desktop").write_text(desktop("Any", "any"), encoding="utf-8")
        hypr = {one["id"] for one in software.autostart_entries(self.roots, env={"XDG_CURRENT_DESKTOP": "Hyprland"})}
        self.assertEqual(hypr, {"notkde.desktop", "any.desktop"})
        kde = {one["id"] for one in software.autostart_entries(self.roots, env={"XDG_CURRENT_DESKTOP": "KDE"})}
        self.assertEqual(kde, {"kde.desktop", "any.desktop"})

    def test_a_mask_override_shadows_the_system_entry(self) -> None:
        (self.system / "daemon.desktop").write_text(desktop("Daemon", "daemon"), encoding="utf-8")
        (self.user / "daemon.desktop").write_text("[Desktop Entry]\nHidden=true\n", encoding="utf-8")
        entries = software.autostart_entries(self.roots, env={"XDG_CURRENT_DESKTOP": "Hyprland"})
        daemon = next(one for one in entries if one["id"] == "daemon.desktop")
        self.assertEqual(daemon["name"], "Daemon")
        self.assertFalse(daemon["enabled"])
        self.assertTrue(daemon["overridden"])
        self.assertEqual(daemon["source"], "system")

    def test_toggle_user_entry_off_and_on(self) -> None:
        path = self.user / "spotify.desktop"
        path.write_text(desktop("Spotify", "spotify") + "X-GNOME-Autostart-enabled=true\n", encoding="utf-8")
        run = runner()
        self.assertEqual(software.toggle_autostart("spotify.desktop", False, self.roots, run=run), 0)
        text = path.read_text(encoding="utf-8")
        self.assertIn("Hidden=true", text)
        self.assertIn("Name=Spotify", text)
        self.assertIn(["systemctl", "--user", "daemon-reload"], run.calls)
        self.assertEqual(software.toggle_autostart("spotify.desktop", True, self.roots, run=run), 0)
        text = path.read_text(encoding="utf-8")
        self.assertNotIn("Hidden=", text)

    def test_toggle_user_entry_on_clears_gnome_disabled(self) -> None:
        path = self.user / "mail.desktop"
        path.write_text(desktop("Mail", "mail") + "X-GNOME-Autostart-enabled=false\n", encoding="utf-8")
        run = runner()
        software.toggle_autostart("mail.desktop", True, self.roots, run=run)
        text = path.read_text(encoding="utf-8")
        self.assertIn("X-GNOME-Autostart-enabled=true", text)
        entry = next(
            one
            for one in software.autostart_entries(self.roots, env={"XDG_CURRENT_DESKTOP": "Hyprland"})
            if one["id"] == "mail.desktop"
        )
        self.assertTrue(entry["enabled"])

    def test_toggle_system_entry_creates_and_removes_a_mask(self) -> None:
        system_file = self.system / "daemon.desktop"
        system_file.write_text(desktop("Daemon", "daemon"), encoding="utf-8")
        run = runner()
        self.assertEqual(software.toggle_autostart("daemon.desktop", False, self.roots, run=run), 0)
        override = self.user / "daemon.desktop"
        self.assertTrue(override.is_file())
        self.assertIn("Hidden=true", override.read_text(encoding="utf-8"))
        self.assertIn("Exec=daemon", override.read_text(encoding="utf-8"))
        self.assertEqual(software.toggle_autostart("daemon.desktop", True, self.roots, run=run), 0)
        self.assertFalse(override.exists())
        self.assertEqual(system_file.read_text(encoding="utf-8").count("Hidden"), 0)

    def test_enabling_a_system_entry_disabled_in_its_own_file_writes_a_cleared_copy(self) -> None:
        (self.system / "thing.desktop").write_text(
            desktop("Thing", "thing") + "Hidden=true\nX-GNOME-Autostart-enabled=false\n", encoding="utf-8"
        )
        run = runner()
        self.assertEqual(software.toggle_autostart("thing.desktop", True, self.roots, run=run), 0)
        override = self.user / "thing.desktop"
        self.assertTrue(override.is_file())
        text = override.read_text(encoding="utf-8")
        self.assertNotIn("Hidden=true", text)
        self.assertNotIn("X-GNOME-Autostart-enabled=false", text)

    def test_toggle_refuses_a_path_traversal_or_unknown_entry(self) -> None:
        run = runner()
        self.assertEqual(software.toggle_autostart("../evil.desktop", False, self.roots, run=run), 2)
        self.assertEqual(software.toggle_autostart("nope.desktop", False, self.roots, run=run), 2)
        self.assertEqual([call for call in run.calls if call[:1] == ["systemctl"]], [])


class StartupTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.roots = roots_for(self.root)
        apps = self.roots.data_dirs[0] / "applications"
        apps.mkdir(parents=True)
        (apps / "org.telegram.desktop.desktop").write_text(desktop("Telegram", "Telegram -- %U"), encoding="utf-8")
        (apps / "spotify.desktop").write_text(desktop("Spotify", "spotify --uri=%u"), encoding="utf-8")
        (apps / "toolbox.desktop").write_text(
            desktop("Toolbox", "/opt/jetbrains-toolbox/bin/jetbrains-toolbox %u"), encoding="utf-8"
        )
        (apps / "7zip.desktop").write_text(desktop("7-Zip", "/usr/bin/7z %f"), encoding="utf-8")
        self.roots.config.mkdir(parents=True)

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def save_startup(self, items: list[dict]) -> None:
        (self.roots.config / "apps.ini").write_text(
            "[apps]\nstartupApps=" + software_quote(json.dumps(items)) + "\n", encoding="utf-8"
        )

    def test_startup_entries_resolve_saved_items_and_clamp(self) -> None:
        self.save_startup(
            [
                {"id": "spotify.desktop", "workspace": 99, "monitor": "DP-1", "mode": "background", "delay": 500},
                {"id": "7zip.desktop", "workspace": 2, "monitor": "", "mode": "background", "delay": 0},
                {"id": "gone.desktop", "workspace": 1, "monitor": "", "mode": "window", "delay": 0},
            ]
        )
        entries = {one["id"]: one for one in software.startup_entries(self.roots)}
        spotify = entries["spotify.desktop"]
        self.assertTrue(spotify["background"])
        self.assertEqual(spotify["mode"], "background")
        self.assertEqual(spotify["workspace"], 10)
        self.assertEqual(spotify["delay"], 60)
        self.assertEqual(spotify["monitor"], "DP-1")
        seven = entries["7zip.desktop"]
        self.assertFalse(seven["background"])
        self.assertEqual(seven["mode"], "window", "background falls back when unsupported")
        gone = entries["gone.desktop"]
        self.assertTrue(gone["missing"])
        self.assertEqual(gone["name"], "gone.desktop")

    def test_startup_entries_tolerate_broken_json(self) -> None:
        (self.roots.config / "apps.ini").write_text('[apps]\nstartupApps="[{bad"\n', encoding="utf-8")
        self.assertEqual(software.startup_entries(self.roots), [])

    def test_launch_window_on_workspace_and_monitor(self) -> None:
        entry = software.desktop_entries(self.roots)
        seven = next(one for one in entry if one["id"] == "7zip.desktop")
        run = runner(default=(0, "", ""))
        code = software.launch(
            seven,
            workspace=2,
            monitor="DP-1",
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
        )
        self.assertEqual(code, 0)
        self.assertEqual(run.calls[0][:2], ["hyprctl", "dispatch"])
        self.assertEqual(
            run.calls[0][2], 'hl.dsp.exec_cmd("/usr/bin/7z", { workspace = "2 silent", monitor = "DP-1 silent" })'
        )

    def test_launch_background_appends_flag_and_hides_window(self) -> None:
        entries = {one["id"]: one for one in software.desktop_entries(self.roots)}
        run = runner(default=(0, "", ""))
        software.launch(
            entries["org.telegram.desktop.desktop"],
            mode="background",
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
        )
        self.assertEqual(
            run.calls[0][2],
            'hl.dsp.exec_cmd("Telegram -startintray", { workspace = "special:vitrail-background silent" })',
        )
        software.launch(
            entries["spotify.desktop"],
            mode="background",
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
        )
        self.assertEqual(
            run.calls[1][2], 'hl.dsp.exec_cmd("spotify", { workspace = "special:vitrail-background silent" })'
        )

    def test_launch_toolbox_uses_minimize(self) -> None:
        entries = {one["id"]: one for one in software.desktop_entries(self.roots)}
        run = runner(default=(0, "", ""))
        software.launch(
            entries["toolbox.desktop"],
            mode="background",
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
        )
        self.assertEqual(
            run.calls[0][2],
            'hl.dsp.exec_cmd("/opt/jetbrains-toolbox/bin/jetbrains-toolbox --minimize", '
            '{ workspace = "special:vitrail-background silent" })',
        )

    def test_launch_without_workspace_has_empty_rules(self) -> None:
        entries = {one["id"]: one for one in software.desktop_entries(self.roots)}
        run = runner(default=(0, "", ""))
        software.launch(
            entries["spotify.desktop"],
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
        )
        self.assertEqual(run.calls[0][2], 'hl.dsp.exec_cmd("spotify", {})')

    def test_autostart_runs_in_order_with_delays_and_skips_missing(self) -> None:
        self.save_startup(
            [
                {"id": "spotify.desktop", "workspace": 0, "monitor": "", "mode": "background", "delay": 2},
                {"id": "gone.desktop", "workspace": 0, "monitor": "", "mode": "window", "delay": 9},
                {"id": "7zip.desktop", "workspace": 3, "monitor": "", "mode": "window", "delay": 4},
            ]
        )
        run = runner(default=(0, "", ""))
        slept: list[float] = []
        said: list[str] = []
        code = software.autostart(
            self.roots,
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
            sleep=slept.append,
            log=said.append,
        )
        self.assertEqual(code, 0)
        self.assertEqual(slept, [2, 4], "missing entries are skipped without sleeping")
        self.assertEqual(len(run.calls), 2)
        self.assertIn("spotify", run.calls[0][2])
        self.assertIn('workspace = "3 silent"', run.calls[1][2])
        self.assertEqual(len(said), 2)

    def test_test_startup_request_launches_with_the_saved_rules(self) -> None:
        entries = {one["id"]: one for one in software.desktop_entries(self.roots)}
        self.save_startup([{"id": "7zip.desktop", "workspace": 3, "monitor": "", "mode": "window", "delay": 5}])
        qi = qi_block("7zip")
        answers = {
            ("pacman", "-Qi"): (0, qi, ""),
            ("pacman", "-Qqem"): (0, "", ""),
            ("pacman", "-Ql"): (0, f"7zip {entries['7zip.desktop']['desktopPath']}\n", ""),
            ("pacman", "-Qdtq"): (0, "", ""),
            ("hyprctl", "monitors", "-j"): (0, "[]", ""),
        }
        for mime in (
            "x-scheme-handler/http",
            "x-scheme-handler/mailto",
            "inode/directory",
            "x-scheme-handler/terminal",
            "audio/mpeg",
        ):
            answers[("xdg-mime", "query", "default", mime)] = (0, "", "")
        run = runner(answers, default=(0, "", ""))
        code = software.apply(
            "test-startup:7zip.desktop",
            self.roots,
            run=run,
            which=lambda name: "/usr/bin/hyprctl",
            env={"HYPRLAND_INSTANCE_SIGNATURE": "x"},
        )
        self.assertEqual(code, 0)
        dispatch = [call for call in run.calls if call[:2] == ["hyprctl", "dispatch"]]
        self.assertEqual(dispatch[0][2], 'hl.dsp.exec_cmd("/usr/bin/7z", { workspace = "3 silent" })')
        self.assertEqual(software.apply("test-startup:gone.desktop", self.roots, run=run, env={}), 1)


def software_quote(value: str) -> str:
    from vitrail import prefs

    return prefs.quote(value)


class IconTests(unittest.TestCase):
    def test_resolve_icon_follows_theme_inheritance_and_flatpaks(self) -> None:
        with TemporaryDirectory() as folder:
            roots = roots_for(Path(folder))
            theme = roots.data_dirs[0] / "icons" / "TestTheme"
            (theme / "48x48" / "apps").mkdir(parents=True)
            (theme / "scalable" / "apps").mkdir(parents=True)
            (theme / "index.theme").write_text(
                "[Icon Theme]\nName=TestTheme\nDirectories=48x48/apps,scalable/apps\nInherits=hicolor\n",
                encoding="utf-8",
            )
            (theme / "48x48" / "apps" / "foo.png").write_bytes(b"x")
            (theme / "scalable" / "apps" / "bar.svg").write_text("<svg/>", encoding="utf-8")
            hicolor = roots.data_dirs[0] / "icons" / "hicolor"
            (hicolor / "48x48" / "apps").mkdir(parents=True)
            (hicolor / "index.theme").write_text("[Icon Theme]\nDirectories=48x48/apps\n", encoding="utf-8")
            (hicolor / "48x48" / "apps" / "baz.png").write_bytes(b"x")
            self.assertEqual(
                software.resolve_icon("foo", roots, "TestTheme"), str(theme / "48x48" / "apps" / "foo.png")
            )
            self.assertEqual(
                software.resolve_icon("bar", roots, "TestTheme"), str(theme / "scalable" / "apps" / "bar.svg")
            )
            self.assertEqual(
                software.resolve_icon("baz", roots, "TestTheme"), str(hicolor / "48x48" / "apps" / "baz.png")
            )
            self.assertEqual(software.resolve_icon("missing", roots, "TestTheme"), "")

    def test_resolve_icon_accepts_an_absolute_path(self) -> None:
        with TemporaryDirectory() as folder:
            root = Path(folder)
            roots = roots_for(root)
            icon = root / "icon.png"
            icon.write_bytes(b"x")
            self.assertEqual(software.resolve_icon(str(icon), roots, ""), str(icon))


if __name__ == "__main__":
    unittest.main()
