"""The file manager the desktop is configured with.

`xdg-mime query default inode/directory` names it (`org.gnome.Nautilus.desktop`);
its .desktop file gives the argv. Nothing is hardcoded: Nautilus is only the
fallback of a system whose `mimeapps.list` says nothing, and `xdg-open` the
last resort. The same program opens a folder and the files inside it, so
"open folder" and "open file" agree with what the desktop shows.
"""

from __future__ import annotations

import json
import os
import re
import secrets
import shlex
import shutil
import subprocess
import sys
from collections.abc import Callable
from pathlib import Path
from urllib.parse import unquote, urlparse

# The MIME type of a folder, and what a desktop entry may be called.
FOLDER = "inode/directory"
SUFFIX = ".desktop"
FALLBACK = "nautilus"
LAST_RESORT = "xdg-open"
# The `%f`, `%U`… field codes a launcher replaces; Vitrail passes the path.
FIELD = re.compile(r"%[fFuUdiIckmv]")
TIMEOUT = 5
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".svg", ".avif", ".gif"}


def data_dirs() -> list[Path]:
    """The folders a desktop entry may live in, in the order the spec reads them."""
    home = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
    others = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    return [Path(home), *(Path(one) for one in others.split(":") if one)]


def desktop_path(name: str) -> Path | None:
    """The entry `xdg-mime` named; None when it is not an entry or not installed."""
    if not name.endswith(SUFFIX) or "/" in name:
        return None
    for folder in data_dirs():
        path = folder / "applications" / name
        if path.is_file():
            return path
    return None


def exec_argv(text: str) -> list[str]:
    """The argv of an `Exec=` line, field codes dropped (`%%` becomes `%`)."""
    words = shlex.split(text.replace("%%", "\x00"))
    return [word.replace("\x00", "%") for word in words if word and not FIELD.fullmatch(word)]


def exec_of(path: Path) -> list[str]:
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return []
    for line in text.splitlines():
        if line.startswith("Exec="):
            return exec_argv(line.removeprefix("Exec="))
    return []


def run_text(argv: list[str]) -> str | None:
    if shutil.which(argv[0]) is None:
        return None
    try:
        done = subprocess.run(argv, capture_output=True, text=True, timeout=TIMEOUT, check=False)
    except (OSError, subprocess.SubprocessError):
        return None
    return done.stdout if done.returncode == 0 else None


Runner = Callable[[list[str]], "str | None"]


def file_manager(run: Runner = run_text) -> list[str]:
    """The configured file manager's argv; Nautilus, then `xdg-open`, when the
    desktop does not name one."""
    answer = (run(["xdg-mime", "query", "default", FOLDER]) or "").strip()
    entry = desktop_path(answer)
    argv = exec_of(entry) if entry else []
    if argv:
        return argv
    if shutil.which(FALLBACK):
        return [FALLBACK]
    return [LAST_RESORT]


def open_path(path: Path, run: Runner = run_text, spawn=subprocess.Popen) -> list[str]:
    """Opens a folder or a file with that manager; returns the argv it ran."""
    argv = [*file_manager(run), str(path)]
    spawn(argv)
    return argv


def list_images(path: Path, limit: int = 200) -> list[str]:
    """Lists supported image file paths from a file or direct children of a directory."""
    resolved = path.expanduser()
    try:
        if resolved.is_file():
            return [str(resolved)] if resolved.suffix.lower() in IMAGE_EXTENSIONS else []
        if resolved.is_dir():
            if limit <= 0:
                return []
            entries = [
                entry
                for entry in resolved.iterdir()
                if not entry.name.startswith(".") and entry.is_file() and entry.suffix.lower() in IMAGE_EXTENSIONS
            ]
            entries.sort(key=lambda entry: entry.name.lower())
            return [str(entry) for entry in entries[:limit]]
    except OSError:
        return []
    return []


def portal_request_path(sender_name: str, token: str) -> str:
    """Builds the XDG Desktop Portal Request object path for a D-Bus sender and token."""
    clean = sender_name.lstrip(":").replace(".", "_")
    return f"/org/freedesktop/portal/desktop/request/{clean}/{token}"


def uri_to_local_path(uri: str) -> str:
    """Converts a file:// URI into a local filesystem path, or returns an empty string."""
    if not uri:
        return ""
    parsed = urlparse(uri)
    if parsed.scheme != "file" or parsed.netloc not in ("", "localhost"):
        return ""
    return unquote(parsed.path)


def default_avatar_path(user: str | None = None, home: Path | None = None) -> str:
    """Returns the first readable non-empty standard Linux avatar file, or ''."""
    base_home = home if home is not None else Path.home()
    name = (user if user is not None else os.environ.get("USER") or "").strip()
    candidates = [
        base_home / ".face",
        base_home / ".face.icon",
    ]
    if name:
        candidates.append(Path("/var/lib/AccountsService/icons") / name)
    for candidate in candidates:
        try:
            if candidate.is_file() and candidate.stat().st_size > 0 and os.access(candidate, os.R_OK):
                return str(candidate)
        except OSError:
            continue
    return ""


def _portal_open(title: str, options: dict[str, object], current_folder: str = "") -> str:
    """Opens the XDG Desktop Portal FileChooser.OpenFile dialog and returns the picked path."""
    try:
        import gi

        gi.require_version("Gio", "2.0")
        from gi.repository import Gio, GLib
    except (ImportError, ValueError):
        return ""

    bus = None
    sub_ids: list[int] = []
    try:
        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        unique_name = bus.get_unique_name() or ""
        token = f"vitrail_{os.getpid()}_{secrets.token_hex(6)}"
        expected_path = portal_request_path(unique_name, token)
        loop = GLib.MainLoop()
        state: dict[str, object] = {"done": False, "path": ""}

        def on_response(_connection, _sender, _obj_path, _iface, _signal, parameters) -> None:
            response_code, results = parameters.unpack()
            if response_code == 0 and isinstance(results, dict):
                uris = results.get("uris") or []
                if uris:
                    state["path"] = uri_to_local_path(str(uris[0]))
            state["done"] = True
            if loop.is_running():
                loop.quit()

        sub_ids.append(
            bus.signal_subscribe(
                "org.freedesktop.portal.Desktop",
                "org.freedesktop.portal.Request",
                "Response",
                expected_path,
                None,
                Gio.DBusSignalFlags.NO_MATCH_RULE,
                on_response,
            )
        )

        call_options: dict[str, object] = {"handle_token": GLib.Variant("s", token), "modal": GLib.Variant("b", True)}
        for key, value in options.items():
            call_options[key] = value
        if current_folder:
            folder = Path(current_folder).expanduser()
            if folder.is_file():
                folder = folder.parent
            if folder.is_dir():
                call_options["current_folder"] = GLib.Variant("ay", os.fsencode(str(folder)) + b"\x00")

        result = bus.call_sync(
            "org.freedesktop.portal.Desktop",
            "/org/freedesktop/portal/desktop",
            "org.freedesktop.portal.FileChooser",
            "OpenFile",
            GLib.Variant("(ssa{sv})", ("", title, call_options)),
            GLib.VariantType("(o)"),
            Gio.DBusCallFlags.NONE,
            10000,
            None,
        )
        handle = result.unpack()[0]
        if handle and handle != expected_path:
            sub_ids.append(
                bus.signal_subscribe(
                    "org.freedesktop.portal.Desktop",
                    "org.freedesktop.portal.Request",
                    "Response",
                    handle,
                    None,
                    Gio.DBusSignalFlags.NO_MATCH_RULE,
                    on_response,
                )
            )
        if not state["done"]:
            loop.run()
        return str(state["path"])
    except Exception:
        return ""
    finally:
        if bus is not None:
            for sub_id in sub_ids:
                bus.signal_unsubscribe(sub_id)


def pick_folder(title: str = "Select folder", current_folder: str = "") -> str:
    """Opens the system XDG Desktop Portal folder chooser and returns the picked path."""
    try:
        from gi.repository import GLib
    except ImportError:
        return ""
    return _portal_open(title, {"directory": GLib.Variant("b", True)}, current_folder)


def pick_image(title: str = "Select image", current_folder: str = "") -> str:
    """Opens the system XDG Desktop Portal image file chooser and returns the picked path."""
    try:
        from gi.repository import GLib
    except ImportError:
        return ""
    filters = GLib.Variant("a(sa(us))", [("Images", [(1, "image/*")])])
    return _portal_open(title, {"directory": GLib.Variant("b", False), "filters": filters}, current_folder)


def main(argv: list[str] | None = None) -> int:
    """The bar's way in: a notification's attachment, a download's folder."""
    args = list(sys.argv[1:] if argv is None else argv)
    if len(args) == 2 and args[0] == "open":
        open_path(Path(args[1]))
        return 0
    if len(args) == 2 and args[0] == "folder":
        path = Path(args[1])
        open_path(path if path.is_dir() else path.parent)
        return 0
    if len(args) == 2 and args[0] == "images":
        print(json.dumps(list_images(Path(args[1])), separators=(",", ":")))
        return 0
    if len(args) == 1 and args[0] == "avatar-path":
        print(json.dumps({"path": default_avatar_path()}, separators=(",", ":")))
        return 0
    if args and args[0] == "pick-folder" and 1 <= len(args) <= 3:
        title = args[1] if len(args) >= 2 and args[1] else "Select folder"
        current_folder = args[2] if len(args) >= 3 else ""
        chosen = pick_folder(title, current_folder)
        print(json.dumps({"path": chosen}, separators=(",", ":")))
        return 0
    if args and args[0] == "pick-image" and 1 <= len(args) <= 3:
        title = args[1] if len(args) >= 2 and args[1] else "Select image"
        current_folder = args[2] if len(args) >= 3 else ""
        chosen = pick_image(title, current_folder)
        print(json.dumps({"path": chosen}, separators=(",", ":")))
        return 0
    print(
        "usage: files open <path> | folder <path> | images <path> | avatar-path | pick-folder [title] [folder] | pick-image [title] [folder]",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
