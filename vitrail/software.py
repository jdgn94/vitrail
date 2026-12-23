"""Applications: installed apps and packages, login startup, defaults, Flatpak.

The settings window cannot run commands, so this module does both halves:

    python3 -m vitrail.software state          prints the JSON state
    python3 -m vitrail.software apply <req>    runs one page request, rewrites
                                               ~/.config/vitrail/apps-state.json
    python3 -m vitrail.software autostart      starts the ordered startup list

`state` lists the launcher's desktop entries, the installed pacman packages and
Flatpak apps, the user's XDG autostart entries, the default-app choices and the
Flatpak permissions. `apply` handles the page's requests: uninstall, cleanup,
run/copy/open, startup toggle, test launch, defaults and Flatpak permissions.
`autostart` is the login runner (systemd user service). Every subprocess is an
injectable runner so the tests never touch the real session.
"""

from __future__ import annotations

import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable
from urllib.parse import unquote

from . import files, prefs
from .hyprsettings import lua_string

Command = Callable[[list[str]], "tuple[int, str, str]"]
Which = Callable[[str], "str | None"]

STATE_FILE = "apps-state.json"
BACKGROUND_WORKSPACE = "special:vitrail-background"

# Essential and Vitrail-critical packages. `linux-*` is protected as well.
PROTECTED = (
    "base",
    "base-devel",
    "linux",
    "linux-firmware",
    "systemd",
    "pacman",
    "mkinitcpio",
    "grub",
    "efibootmgr",
    "refind",
    "limine",
    "hyprland",
    "quickshell",
    "vitrail",
    "networkmanager",
    "pipewire",
    "pipewire-pulse",
    "wireplumber",
    "sddm",
    "greetd",
    "flatpak",
    "xdg-utils",
    "nautilus",
    "python",
    "polkit",
    "polkit-gnome",
    "qt6-base",
    "qt6-declarative",
    "qt6-wayland",
    "kitty",
    "fontconfig",
    "matugen",
    "ffmpeg",
    "imagemagick",
    "udisks2",
    "bluez-utils",
    "upower",
    "power-profiles-daemon",
    "wl-clipboard",
    "cliphist",
    "wtype",
    "hyprpicker",
    "grim",
    "wf-recorder",
    "cava",
    "libqalculate",
    "plocate",
    "fd",
)

# Apps known to live in the tray (or start hidden). Matched by desktop id stem
# or executable basename; the args are appended when mode is "background".
BACKGROUND = (
    {"ids": ("org.telegram.desktop", "telegram-desktop", "telegram"), "args": ("-startintray",)},
    {"ids": ("jetbrains-toolbox",), "args": ("--minimize",)},
    {"ids": ("io.elementary.mail",), "args": ("--background",)},
    {"ids": ("spotify",), "args": ()},
)

DEFAULTS = (
    {
        "key": "browser",
        "mimes": ("x-scheme-handler/http", "x-scheme-handler/https", "text/html"),
        "categories": ("WebBrowser",),
    },
    {"key": "mail", "mimes": ("x-scheme-handler/mailto",), "categories": ("Email",)},
    {"key": "files", "mimes": ("inode/directory",), "categories": ("FileManager",)},
    {"key": "terminal", "mimes": ("x-scheme-handler/terminal",), "categories": ("TerminalEmulator",)},
    {
        "key": "music",
        "mimes": ("audio/mpeg", "audio/flac", "audio/ogg", "audio/x-vorbis+ogg"),
        "categories": ("AudioPlayer",),
    },
    {
        "key": "images",
        "mimes": ("image/png", "image/jpeg", "image/gif", "image/webp", "image/bmp"),
        "categories": ("Graphics", "Viewer", "Photograph", "RasterGraphics", "2DGraphics", "ImageEditor"),
    },
)

# File types always offered in Default apps, alongside the user's mimeapps.list.
COMMON_FILE_TYPES = (
    "application/json",
    "text/plain",
    "text/markdown",
    "application/xml",
    "application/pdf",
    "application/zip",
    "image/png",
    "image/jpeg",
    "image/gif",
    "image/webp",
    "image/svg+xml",
    "audio/mpeg",
    "audio/flac",
    "audio/ogg",
    "video/mp4",
    "video/webm",
)

MIME_CATEGORIES = (
    ("image/", ("Graphics", "Viewer", "Photograph", "RasterGraphics", "2DGraphics", "ImageEditor")),
    ("audio/", ("AudioPlayer", "AudioVideo", "Player")),
    ("video/", ("Video", "AudioVideo", "Player")),
    ("text/", ("TextEditor", "Development", "IDE")),
)
TEXT_APPLICATIONS = {
    "application/json",
    "application/xml",
    "application/javascript",
    "application/x-javascript",
    "application/x-yaml",
    "application/yaml",
    "application/toml",
    "application/x-toml",
    "application/sql",
}
MIME_PATTERN = re.compile(r"^[A-Za-z0-9][A-Za-z0-9.+-]*/[A-Za-z0-9][A-Za-z0-9.+-]*$")
GLOBS_FILE = Path("/usr/share/mime/globs2")

PERMISSIONS = (
    {
        "key": "network",
        "section": "shared",
        "values": ("network",),
        "on": ("--share=network",),
        "off": ("--unshare=network",),
    },
    {
        "key": "home",
        "section": "filesystems",
        "values": ("home",),
        "on": ("--filesystem=home",),
        "off": ("--nofilesystem=home",),
    },
    {
        "key": "host",
        "section": "filesystems",
        "values": ("host",),
        "on": ("--filesystem=host",),
        "off": ("--nofilesystem=host",),
    },
    {
        "key": "wayland",
        "section": "sockets",
        "values": ("wayland",),
        "on": ("--socket=wayland",),
        "off": ("--nosocket=wayland",),
    },
    {
        "key": "x11",
        "section": "sockets",
        "values": ("x11", "fallback-x11"),
        "on": ("--socket=x11",),
        "off": ("--nosocket=x11", "--nosocket=fallback-x11"),
    },
    {
        "key": "audio",
        "section": "sockets",
        "values": ("pulseaudio",),
        "on": ("--socket=pulseaudio",),
        "off": ("--nosocket=pulseaudio",),
    },
    {
        "key": "usb",
        "section": "devices",
        "values": ("usb", "all"),
        "on": ("--device=usb",),
        "off": ("--nodevice=usb",),
    },
)
PERMISSION_BY_KEY = {one["key"]: one for one in PERMISSIONS}

SIZE_UNITS = {
    "B": 1,
    "BYTES": 1,
    "KIB": 1024,
    "MIB": 1024**2,
    "GIB": 1024**3,
    "TIB": 1024**4,
    "KB": 1000,
    "MB": 1000**2,
    "GB": 1000**3,
    "TB": 1000**4,
}
OPTION_FIELD = re.compile(r"^--?[^=\s]+=%[fFuUdiIckmv]$")
ICON_EXTS = (".png", ".svg", ".xpm")


def log(message: str) -> None:
    print(f"vitrail-software: {message}", file=sys.stderr, flush=True)


def run_command(argv: list[str], timeout: float | None = 600) -> tuple[int, str, str]:
    """Runs a command with an unchanging (C) locale; never raises."""
    try:
        done = subprocess.run(
            argv,
            capture_output=True,
            text=True,
            check=False,
            timeout=timeout,
            env={**os.environ, "LC_ALL": "C"},
        )
    except (OSError, subprocess.SubprocessError) as error:
        return 127, "", str(error)
    return done.returncode, done.stdout, done.stderr


def output(run: Command, argv: list[str]) -> str | None:
    code, out, _err = run(argv)
    return out if code == 0 else None


@dataclass(frozen=True)
class Roots:
    home: Path
    config: Path
    state: Path
    data_home: Path
    config_dirs: tuple[Path, ...]
    data_dirs: tuple[Path, ...]
    cache: Path

    @classmethod
    def discover(cls, home: Path | None = None, env: dict | None = None) -> "Roots":
        env = os.environ if env is None else env
        base = Path(home) if home is not None else Path(env.get("HOME") or Path.home())

        def folder(variable: str, fallback: Path) -> Path:
            value = env.get(variable)
            return Path(value) if value else fallback

        config_home = folder("XDG_CONFIG_HOME", base / ".config")
        state_home = folder("XDG_STATE_HOME", base / ".local/state")
        data_home = folder("XDG_DATA_HOME", base / ".local/share")
        cache_home = folder("XDG_CACHE_HOME", base / ".cache")
        config_dirs = tuple(Path(one) for one in (env.get("XDG_CONFIG_DIRS") or "/etc/xdg").split(":") if one)
        data_dirs = tuple(
            Path(one) for one in (env.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if one
        )
        return cls(
            home=base,
            config=config_home / "vitrail",
            state=state_home / "vitrail",
            data_home=data_home,
            config_dirs=config_dirs,
            data_dirs=data_dirs,
            cache=cache_home / "vitrail",
        )

    @property
    def autostart_user(self) -> Path:
        return self.config.parent / "autostart"

    @property
    def autostart_system(self) -> list[Path]:
        return [folder / "autostart" for folder in self.config_dirs]


# --- desktop entries ---------------------------------------------------------


def _sections(text: str) -> dict[str, dict[str, str]]:
    """An INI-like file as {section: {key: value}}; first key wins."""
    sections: dict[str, dict[str, str]] = {}
    section = ""
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
            sections.setdefault(section, {})
            continue
        if "=" not in line:
            continue
        key, _, value = line.partition("=")
        sections.setdefault(section, {}).setdefault(key.strip(), value.strip())
    return sections


def _desktop_fields(text: str) -> dict[str, str]:
    return _sections(text).get("Desktop Entry", {})


def exec_line(text: str) -> list[str]:
    """A desktop entry's Exec as an argv ready to run.

    Uses `files.exec_argv` (whole field codes dropped, `%%` unescaped), then
    drops an option whose whole value is a field code (`--uri=%u`) and a
    trailing `--` left behind by the dropped arguments.
    """
    try:
        words = files.exec_argv(text or "")
    except ValueError:
        return []
    out = []
    for word in words:
        if OPTION_FIELD.match(word):
            continue
        out.append(word)
    while out and out[-1] == "--":
        out.pop()
    return out


def parse_desktop(text: str, desktop_id: str, path: str) -> dict:
    fields = _desktop_fields(text)
    categories = [one for one in fields.get("Categories", "").split(";") if one]
    return {
        "id": desktop_id,
        "name": fields.get("Name") or desktop_id,
        "comment": fields.get("Comment", ""),
        "icon": fields.get("Icon", ""),
        "execString": fields.get("Exec", ""),
        "exec": exec_line(fields.get("Exec", "")),
        "terminal": fields.get("Terminal") == "true",
        "noDisplay": fields.get("NoDisplay") == "true",
        "hidden": fields.get("Hidden") == "true",
        "categories": categories,
        "desktopPath": path,
        "startupWMClass": fields.get("StartupWMClass", ""),
        "flatpakId": fields.get("X-Flatpak", ""),
        "mimeTypes": [one for one in fields.get("MimeType", "").split(";") if one],
    }


def application_dirs(roots: Roots) -> list[Path]:
    return [
        roots.data_home / "applications",
        roots.data_home / "flatpak" / "exports" / "share" / "applications",
        Path("/var/lib/flatpak/exports/share/applications"),
        *(folder / "applications" for folder in roots.data_dirs),
    ]


def desktop_entries(roots: Roots) -> list[dict]:
    found: dict[str, dict] = {}
    for folder in application_dirs(roots):
        if not folder.is_dir():
            continue
        try:
            paths = sorted(folder.glob("*.desktop"))
        except OSError:
            continue
        for path in paths:
            if path.name in found:
                continue
            try:
                text = path.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue
            entry = parse_desktop(text, path.name, str(path))
            if entry["hidden"]:
                continue
            found[path.name] = entry
    return sorted(found.values(), key=lambda one: (one["name"].casefold(), one["id"]))


# --- icons -------------------------------------------------------------------


def _icon_roots(roots: Roots) -> list[Path]:
    return [
        roots.data_home / "icons",
        roots.home / ".icons",
        roots.data_home / "flatpak" / "exports" / "share" / "icons",
        Path("/var/lib/flatpak/exports/share/icons"),
        *(folder / "icons" for folder in roots.data_dirs),
        Path("/usr/share/pixmaps"),
    ]


def resolve_icon(name: str, roots: Roots, theme: str = "", cache: dict | None = None) -> str:
    """The file of an icon name through the theme chain, or ""."""
    if not name:
        return ""
    if name.startswith("/"):
        return name if Path(name).is_file() else ""
    if cache is not None and name in cache:
        return cache[name]
    icon_roots = _icon_roots(roots)
    queue = [theme] if theme else []
    queue.append("hicolor")
    seen: set[str] = set()
    result = ""
    while queue and not result:
        current = queue.pop(0)
        if not current or current in seen:
            continue
        seen.add(current)
        for root in icon_roots:
            base = root / current
            index = base / "index.theme"
            if not index.is_file():
                continue
            try:
                info = _sections(index.read_text(encoding="utf-8", errors="replace")).get("Icon Theme", {})
            except OSError:
                continue
            directories = [one for one in info.get("Directories", "").split(",") if one]
            directories += [one for one in info.get("ScaledDirectories", "").split(",") if one]
            for directory in directories:
                for extension in ICON_EXTS:
                    candidate = base / directory / f"{name}{extension}"
                    if candidate.is_file():
                        result = str(candidate)
                        break
                if result:
                    break
            if result:
                break
            for inherited in info.get("Inherits", "").split(","):
                inherited = inherited.strip()
                if inherited and inherited not in seen:
                    queue.append(inherited)
    if not result:
        for root in icon_roots:
            for extension in ICON_EXTS:
                candidate = root / f"{name}{extension}"
                if candidate.is_file():
                    result = str(candidate)
                    break
            if result:
                break
    if cache is not None:
        cache[name] = result
    return result


# --- pacman ------------------------------------------------------------------


def parse_size(text: str) -> int:
    match = re.match(r"^\s*([\d.]+)\s*([A-Za-z]*)\s*$", str(text or ""))
    if not match:
        return 0
    try:
        number = float(match.group(1))
    except ValueError:
        return 0
    unit = (match.group(2) or "B").upper()
    return int(number * SIZE_UNITS.get(unit, 1))


def parse_pacman_qi(text: str) -> list[dict]:
    packages: list[dict] = []
    fields: dict[str, str] = {}
    for line in [*str(text or "").splitlines(), ""]:
        if not line.strip():
            name = fields.get("Name")
            if name:
                required = fields.get("Required By", "None").strip()
                packages.append(
                    {
                        "name": name,
                        "version": fields.get("Version", ""),
                        "description": fields.get("Description", ""),
                        "size": parse_size(fields.get("Installed Size", "")),
                        "explicit": fields.get("Install Reason", "").strip().lower().startswith("explicitly"),
                        "requiredBy": [] if required in ("", "None") else required.split(),
                    }
                )
            fields = {}
            continue
        if " : " in line:
            key, _, value = line.partition(" : ")
        elif ":" in line:
            key, _, value = line.partition(":")
        else:
            continue
        fields[key.strip()] = value.strip()
    return packages


def is_protected(name: str) -> bool:
    return name in PROTECTED or name.startswith("linux-")


def protected_reason(pkg: dict) -> str:
    name = str(pkg.get("name", ""))
    if is_protected(name):
        return "protected"
    if pkg.get("requiredBy"):
        return "required"
    if pkg.get("explicit") is False:
        return "dependency"
    return ""


def pacman_packages(run: Command = run_command) -> list[dict]:
    info = output(run, ["pacman", "-Qi"])
    packages = parse_pacman_qi(info or "")
    foreign = set((output(run, ["pacman", "-Qqem"]) or "").split())
    for package in packages:
        package["source"] = "aur" if package["name"] in foreign else "native"
        package["reason"] = protected_reason(package)
        package["removable"] = package["reason"] == ""
    packages.sort(key=lambda one: one["name"].casefold())
    return packages


def desktop_owners(run: Command = run_command) -> dict[str, str]:
    text = output(run, ["pacman", "-Ql"]) or ""
    owners: dict[str, str] = {}
    for line in text.splitlines():
        package, _, path = line.partition(" ")
        path = path.strip()
        if not path or "/applications/" not in path or not path.endswith(".desktop"):
            continue
        owners[path] = package
    return owners


def orphans_list(run: Command = run_command) -> list[str]:
    text = output(run, ["pacman", "-Qdtq"]) or ""
    names = sorted({line.strip() for line in text.splitlines() if line.strip()})
    return [name for name in names if not is_protected(name)]


# --- Flatpak -----------------------------------------------------------------


def parse_flatpak_list(text: str) -> list[dict]:
    apps: list[dict] = []
    for line in str(text or "").splitlines():
        if not line.strip():
            continue
        parts = line.split("\t")
        if len(parts) == 3:
            parts.append("")
        if len(parts) < 4:
            continue
        app_id, name, version, installation = (part.strip() for part in parts[:4])
        if not app_id:
            continue
        apps.append({"id": app_id, "name": name or app_id, "version": version, "installation": installation})
    return apps


def flatpak_apps(run: Command = run_command) -> list[dict]:
    text = output(run, ["flatpak", "list", "--app", "--columns=application,name,version,installation"])
    return parse_flatpak_list(text or "")


def parse_permissions(text: str) -> dict[str, bool]:
    sections = _sections(text or "")
    context = sections.get("Context", {})
    lists = {key: [value for value in raw.split(";") if value] for key, raw in context.items()}
    result: dict[str, bool] = {}
    for permission in PERMISSIONS:
        bases = [token.split(":", 1)[0] for token in lists.get(permission["section"], [])]
        result[permission["key"]] = any(base in permission["values"] for base in bases)
    return result


def permission_args(key: str, on: bool) -> tuple[str, ...]:
    permission = PERMISSION_BY_KEY[key]
    return permission["on"] if on else permission["off"]


# --- state pieces ------------------------------------------------------------


def background_args(entry: dict) -> list[str] | None:
    keys: set[str] = set()
    app_id = entry.get("id", "")
    stem = app_id[:-8] if app_id.endswith(".desktop") else app_id
    if stem:
        keys.add(stem.casefold())
    if entry.get("exec"):
        keys.add(Path(entry["exec"][0]).name.casefold())
    for item in BACKGROUND:
        if keys & set(item["ids"]):
            return list(item["args"])
    return None


def launcher_hidden(roots: Roots) -> list[str]:
    path = roots.state / "launcher.json"
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    if not isinstance(data, dict):
        return []
    hidden = data.get("hidden")
    if not isinstance(hidden, list):
        return []
    return [one for one in hidden if isinstance(one, str)]


def parse_autostart(text: str) -> dict:
    fields = _desktop_fields(text)
    gnome = fields.get("X-GNOME-Autostart-enabled")
    return {
        "name": fields.get("Name", ""),
        "exec": fields.get("Exec", ""),
        "icon": fields.get("Icon", ""),
        "hidden": fields.get("Hidden") == "true",
        "gnomeEnabled": None if gnome is None else gnome.lower() != "false",
        "onlyShowIn": [one for one in fields.get("OnlyShowIn", "").split(";") if one],
        "notShowIn": [one for one in fields.get("NotShowIn", "").split(";") if one],
        "noDisplay": fields.get("NoDisplay") == "true",
    }


def _applies(fields: dict, desktops: set[str]) -> bool:
    only = [one for one in fields.get("OnlyShowIn", "").split(";") if one]
    not_show = [one for one in fields.get("NotShowIn", "").split(";") if one]
    if only and not (set(only) & desktops):
        return False
    if not_show and (set(not_show) & desktops):
        return False
    return True


def _entry_enabled(parsed: dict) -> bool:
    return not parsed["hidden"] and parsed["gnomeEnabled"] is not False


def autostart_entries(roots: Roots, env: dict | None = None) -> list[dict]:
    env = os.environ if env is None else env
    desktops = {one for one in (env.get("XDG_CURRENT_DESKTOP") or "").split(":") if one}
    user_files: dict[str, Path] = {}
    if roots.autostart_user.is_dir():
        user_files = {path.name: path for path in roots.autostart_user.glob("*.desktop")}
    system_files: dict[str, Path] = {}
    for folder in roots.autostart_system:
        if not folder.is_dir():
            continue
        for path in sorted(folder.glob("*.desktop")):
            system_files.setdefault(path.name, path)
    out: list[dict] = []
    for name in sorted(set(user_files) | set(system_files), key=str.casefold):
        user_text = _read(user_files.get(name))
        system_text = _read(system_files.get(name))
        user_fields = _desktop_fields(user_text) if user_text else {}
        system_fields = _desktop_fields(system_text) if system_text else {}
        fields = {**system_fields, **user_fields}
        if not _applies(fields, desktops):
            continue
        parsed = parse_autostart(_fields_text(fields))
        user_full = bool(user_text) and "Exec" in user_fields
        system_full = bool(system_text) and "Exec" in system_fields
        out.append(
            {
                "id": name,
                "name": parsed["name"] or name.removesuffix(".desktop"),
                "exec": exec_line(parsed["exec"]),
                "source": "user" if user_full or not system_full else "system",
                "enabled": _entry_enabled(parsed),
                "overridden": bool(user_text and system_text),
            }
        )
    return out


def _fields_text(fields: dict[str, str]) -> str:
    return "[Desktop Entry]\n" + "".join(f"{key}={value}\n" for key, value in fields.items())


def _read(path: Path | None) -> str:
    if path is None:
        return ""
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def _set_key(text: str, key: str, value: str | None) -> str:
    lines = text.splitlines()
    out: list[str] = []
    found = False
    for line in lines:
        name = line.partition("=")[0].strip()
        if "=" in line and name == key:
            if not found and value is not None:
                out.append(f"{key}={value}")
            found = True
            continue
        out.append(line)
    if not found and value is not None:
        if "[Desktop Entry]" not in [one.strip() for one in out]:
            out.insert(0, "[Desktop Entry]")
        out.append(f"{key}={value}")
    return "\n".join(out) + "\n"


def _enable_text(text: str) -> str:
    next_text = _set_key(text, "Hidden", None)
    fields = _desktop_fields(next_text)
    if fields.get("X-GNOME-Autostart-enabled", "").lower() == "false":
        next_text = _set_key(next_text, "X-GNOME-Autostart-enabled", "true")
    return next_text


def toggle_autostart(name: str, on: bool, roots: Roots, run: Command = run_command) -> int:
    if not name or "/" in name or "\\" in name or not name.endswith(".desktop"):
        return 2
    if Path(name).name != name:
        return 2
    user_path = roots.autostart_user / name
    system_path = next(
        (folder / name for folder in roots.autostart_system if (folder / name).is_file()),
        None,
    )
    if not user_path.is_file() and system_path is None:
        return 2
    user_text = _read(user_path) if user_path.is_file() else ""
    system_text = _read(system_path) if system_path is not None else ""
    user_fields = _desktop_fields(user_text) if user_text else {}
    system_fields = _desktop_fields(system_text) if system_text else {}
    shadows = bool(user_text and system_text) and user_fields.get("Exec") == system_fields.get("Exec")
    if on:
        if user_path.is_file() and (not system_path or not shadows):
            user_path.write_text(_enable_text(user_text), encoding="utf-8")
        elif system_path is not None:
            system_parsed = parse_autostart(system_text)
            if _entry_enabled(system_parsed):
                if user_path.is_file():
                    user_path.unlink()
            else:
                cleared = _enable_text(system_text)
                user_path.parent.mkdir(parents=True, exist_ok=True)
                user_path.write_text(cleared, encoding="utf-8")
        else:
            user_path.parent.mkdir(parents=True, exist_ok=True)
            user_path.write_text(_enable_text(user_text), encoding="utf-8")
    else:
        if user_path.is_file() and (not system_path or not shadows):
            user_path.write_text(_set_key(user_text, "Hidden", "true"), encoding="utf-8")
        else:
            source = system_text if system_path is not None else user_text
            hidden = _set_key(source, "Hidden", "true")
            user_path.parent.mkdir(parents=True, exist_ok=True)
            user_path.write_text(hidden, encoding="utf-8")
    run(["systemctl", "--user", "daemon-reload"])
    return 0


def _bounded(value: object, low: int, high: int) -> int:
    try:
        number = int(value)
    except (TypeError, ValueError):
        return low
    return min(max(number, low), high)


def startup_entries(roots: Roots, entries: list[dict] | None = None) -> list[dict]:
    if entries is None:
        entries = desktop_entries(roots)
    by_id = {one["id"]: one for one in entries}
    raw = prefs.read_prefs(roots.config).get("startupApps", "")
    try:
        saved = json.loads(raw) if raw else []
    except ValueError:
        saved = []
    if not isinstance(saved, list):
        saved = []
    out: list[dict] = []
    for item in saved:
        if not isinstance(item, dict):
            continue
        app_id = str(item.get("id") or "")
        if not app_id:
            continue
        workspace = _bounded(item.get("workspace"), 0, 10)
        delay = _bounded(item.get("delay"), 0, 60)
        monitor = str(item.get("monitor") or "")
        mode = "background" if item.get("mode") == "background" else "window"
        entry = by_id.get(app_id)
        if entry is None:
            out.append(
                {
                    "id": app_id,
                    "name": app_id,
                    "icon": "",
                    "iconPath": "",
                    "workspace": workspace,
                    "monitor": monitor,
                    "mode": mode,
                    "delay": delay,
                    "background": False,
                    "missing": True,
                }
            )
            continue
        can_background = background_args(entry) is not None
        if mode == "background" and not can_background:
            mode = "window"
        out.append(
            {
                "id": app_id,
                "name": entry["name"],
                "icon": entry["icon"],
                "iconPath": "",
                "workspace": workspace,
                "monitor": monitor,
                "mode": mode,
                "delay": delay,
                "background": can_background,
                "missing": False,
            }
        )
    return out


# --- launching ---------------------------------------------------------------


def hypr_dispatch(argv: list[str], rules: dict | None = None) -> str:
    rules = rules or {}
    parts = [f"{key} = {lua_string(value)}" for key, value in rules.items() if value]
    table = "{ " + ", ".join(parts) + " }" if parts else "{}"
    return f"hl.dsp.exec_cmd({lua_string(shlex.join(argv))}, {table})"


def detach(
    argv: list[str],
    rules: dict | None = None,
    *,
    run: Command = run_command,
    which: Which = shutil.which,
    env: dict | None = None,
) -> int:
    """Starts a process that outlives the oneshot service asking for it."""
    if not argv:
        return 1
    env = os.environ if env is None else env
    if env.get("HYPRLAND_INSTANCE_SIGNATURE") and which("hyprctl"):
        code, _out, _err = run(["hyprctl", "dispatch", hypr_dispatch(argv, rules)])
        return code
    code, _out, _err = run(["systemd-run", "--user", "--collect", "--quiet", "--", *argv])
    return code


def launch(
    entry: dict,
    workspace: int = 0,
    monitor: str = "",
    mode: str = "window",
    *,
    run: Command = run_command,
    which: Which = shutil.which,
    env: dict | None = None,
) -> int:
    argv = list(entry.get("exec") or [])
    if not argv:
        return 1
    if entry.get("terminal"):
        argv = ["kitty", "-e", *argv]
    rules: dict[str, str] = {}
    if mode == "background":
        args = background_args(entry)
        if args:
            argv = argv + args
        rules["workspace"] = f"{BACKGROUND_WORKSPACE} silent"
    elif workspace:
        rules["workspace"] = f"{workspace} silent"
    if monitor:
        rules["monitor"] = f"{monitor} silent"
    return detach(argv, rules, run=run, which=which, env=env)


def autostart(
    roots: Roots,
    *,
    run: Command = run_command,
    which: Which = shutil.which,
    env: dict | None = None,
    sleep: Callable[[float], None] = time.sleep,
    log: Callable[[str], None] = log,
) -> int:
    entries = desktop_entries(roots)
    by_id = {one["id"]: one for one in entries}
    code = 0
    for item in startup_entries(roots, entries):
        if item.get("missing"):
            continue
        entry = by_id.get(item["id"])
        if entry is None:
            continue
        delay = int(item.get("delay") or 0)
        if delay > 0:
            sleep(delay)
        log(f"autostart: {item['name']} ({item['mode']})")
        if (
            launch(
                entry,
                int(item.get("workspace") or 0),
                str(item.get("monitor") or ""),
                str(item.get("mode") or "window"),
                run=run,
                which=which,
                env=env,
            )
            != 0
        ):
            code = 1
    return code


# --- defaults and Flatpak state ----------------------------------------------


def _compatible_categories(mime: str) -> tuple[str, ...]:
    for prefix, categories in MIME_CATEGORIES:
        if mime.startswith(prefix):
            return categories
    if mime in TEXT_APPLICATIONS or mime.endswith("+json") or mime.endswith("+xml"):
        return ("TextEditor", "Development", "IDE")
    return ()


def _compatible_with_row(entry: dict, row: dict) -> bool:
    if any(category in row["categories"] for category in entry["categories"]):
        return True
    declared = set(entry.get("mimeTypes") or [])
    return any(mime in declared for mime in row["mimes"])


def _compatible_with_mime(entry: dict, mime: str) -> bool:
    if mime in (entry.get("mimeTypes") or []):
        return True
    categories = _compatible_categories(mime)
    return any(category in categories for category in entry["categories"])


def parse_mimeapps(text: str) -> dict[str, str]:
    """The [Default Applications] map of a mimeapps.list (first app wins)."""
    defaults = _sections(text or "").get("Default Applications", {})
    out: dict[str, str] = {}
    for mime, value in defaults.items():
        first = next((one.strip() for one in value.split(";") if one.strip()), "")
        if mime and first:
            out[mime] = first
    return out


def mimeapps_defaults(roots: Roots) -> dict[str, str]:
    out: dict[str, str] = {}
    for path in (
        roots.data_home / "applications" / "mimeapps.list",
        roots.config.parent / "mimeapps.list",
    ):
        text = _read(path)
        if text:
            out.update(parse_mimeapps(text))
    return out


def parse_globs(text: str) -> dict[str, list[str]]:
    """mime -> extension globs from /usr/share/mime/globs2."""
    out: dict[str, list[str]] = {}
    for line in str(text or "").splitlines():
        parts = line.strip().split(":", 2)
        if len(parts) != 3:
            continue
        _weight, mime, glob = parts
        if not mime or not glob.startswith("*."):
            continue
        found = out.setdefault(mime, [])
        if glob not in found:
            found.append(glob)
    return out


def mime_globs() -> dict[str, list[str]]:
    try:
        return parse_globs(GLOBS_FILE.read_text(encoding="utf-8", errors="replace"))
    except OSError:
        return {}


def file_defaults_state(
    roots: Roots,
    entries: list[dict],
    run: Command = run_command,
    globs: dict[str, list[str]] | None = None,
) -> list[dict]:
    """Default apps per file type: the user's mimeapps.list plus common types."""
    visible = [one for one in entries if not one["noDisplay"]]
    configured = mimeapps_defaults(roots)
    patterns = mime_globs() if globs is None else globs
    names = list(configured)
    for mime in COMMON_FILE_TYPES:
        if mime not in names:
            names.append(mime)
    out: list[dict] = []
    for mime in names:
        current = configured.get(mime, "")
        if not current:
            current = (output(run, ["xdg-mime", "query", "default", mime]) or "").strip()
        matches = [one for one in visible if _compatible_with_mime(one, mime)]
        matches.sort(key=lambda one: (one["name"].casefold(), one["id"]))
        options = [{"id": one["id"], "name": one["name"]} for one in matches]
        if current and not any(option["id"] == current for option in options):
            known = next((one for one in entries if one["id"] == current), None)
            options.append({"id": current, "name": known["name"] if known else current.removesuffix(".desktop")})
        out.append({"mime": mime, "current": current, "globs": patterns.get(mime, []), "options": options})
    return out


def defaults_state(roots: Roots, entries: list[dict], run: Command = run_command) -> list[dict]:
    visible = [one for one in entries if not one["noDisplay"]]
    out: list[dict] = []
    for row in DEFAULTS:
        current = (output(run, ["xdg-mime", "query", "default", row["mimes"][0]]) or "").strip()
        matches = [one for one in visible if _compatible_with_row(one, row)]
        matches.sort(key=lambda one: (one["name"].casefold(), one["id"]))
        options = [{"id": one["id"], "name": one["name"]} for one in matches]
        if current and not any(option["id"] == current for option in options):
            known = next((one for one in entries if one["id"] == current), None)
            options.append({"id": current, "name": known["name"] if known else current.removesuffix(".desktop")})
        out.append({"key": row["key"], "current": current, "options": options})
    return out


def monitors_state(run: Command = run_command) -> list[str]:
    text = output(run, ["hyprctl", "monitors", "-j"])
    try:
        data = json.loads(text or "[]")
    except ValueError:
        return []
    if not isinstance(data, list):
        return []
    return [one["name"] for one in data if isinstance(one, dict) and one.get("name")]


# --- state -------------------------------------------------------------------


def _app_record(
    entry: dict,
    owners: dict[str, str],
    packages_by_name: dict[str, dict],
    flatpaks_by_id: dict[str, dict],
    hidden_ids: set[str],
    background: bool,
) -> dict:
    stem = entry["id"][:-8] if entry["id"].endswith(".desktop") else entry["id"]
    candidates = [one for one in (entry.get("flatpakId", ""), stem) if one]
    flatpak = next((flatpaks_by_id[one] for one in candidates if one in flatpaks_by_id), None)
    record = {
        "id": entry["id"],
        "name": entry["name"],
        "comment": entry["comment"],
        "icon": entry["icon"],
        "iconPath": "",
        "exec": entry["exec"],
        "terminal": entry["terminal"],
        "desktopPath": entry["desktopPath"],
        "source": "local",
        "package": "",
        "version": "",
        "size": 0,
        "description": entry["comment"],
        "removable": False,
        "reason": "unowned",
        "background": background,
        "hidden": entry["id"] in hidden_ids,
        "installation": "",
    }
    if flatpak is not None:
        record.update(
            source="flatpak",
            package=flatpak["id"],
            version=flatpak.get("version", ""),
            size=0,
            removable=True,
            reason="",
            installation=flatpak.get("installation", ""),
        )
        return record
    package_name = owners.get(entry["desktopPath"], "")
    package = packages_by_name.get(package_name)
    if package_name and package is not None:
        record.update(
            source="pacman",
            package=package_name,
            version=package["version"],
            size=package.get("size", 0),
            description=entry["comment"] or package.get("description", ""),
            removable=bool(package["removable"]),
            reason=package["reason"],
        )
    elif package_name:
        record.update(source="pacman", package=package_name, reason="unowned")
    return record


def _now_ms() -> int:
    return int(time.time() * 1000)


def write_state(data: dict, folder: Path | None = None) -> Path:
    """Replaces apps-state.json whole; `updated` strictly increases."""
    folder = folder or prefs.config_dir()
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / STATE_FILE
    previous = 0
    try:
        previous = int(json.loads(target.read_text(encoding="utf-8")).get("updated", 0))
    except (OSError, ValueError, TypeError):
        previous = 0
    updated = int(data.get("updated") or 0)
    if updated <= previous:
        updated = previous + 1
    payload = dict(data)
    payload["updated"] = updated
    partial = target.with_suffix(".tmp")
    handle = os.open(partial, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(handle, "w", encoding="utf-8") as out:
        out.write(json.dumps(payload, separators=(",", ":")))
    os.replace(partial, target)
    os.chmod(target, 0o600)
    return target


def state(
    roots: Roots,
    run: Command = run_command,
    which: Which = shutil.which,
    env: dict | None = None,
) -> dict:
    stored = prefs.read_prefs(roots.config)
    entries = desktop_entries(roots)
    hidden_ids = set(launcher_hidden(roots))
    packages = pacman_packages(run)
    packages_by_name = {one["name"]: one for one in packages}
    owners = desktop_owners(run)
    flatpaks = flatpak_apps(run)
    flatpaks_by_id = {one["id"]: one for one in flatpaks}
    theme = stored.get("iconTheme", "")
    icons: dict = {}
    apps: list[dict] = []
    for entry in entries:
        if entry["noDisplay"]:
            continue
        record = _app_record(
            entry, owners, packages_by_name, flatpaks_by_id, hidden_ids, background_args(entry) is not None
        )
        record["iconPath"] = resolve_icon(record["icon"], roots, theme, icons)
        apps.append(record)
    apps.sort(key=lambda one: (one["name"].casefold(), one["id"]))
    startup = startup_entries(roots, entries)
    by_id = {one["id"]: one for one in entries}
    for item in startup:
        entry = by_id.get(item["id"])
        if entry is not None:
            item["iconPath"] = resolve_icon(entry["icon"], roots, theme, icons)
    autostart_list = autostart_entries(roots, env=env)
    defaults = defaults_state(roots, entries, run)
    file_defaults = file_defaults_state(roots, entries, run)
    flatpak_state: list[dict] = []
    for app in flatpaks:
        info = output(run, ["flatpak", "info", "--show-permissions", app["id"]]) or ""
        flatpak_state.append({**app, "permissions": parse_permissions(info)})
    orphans = orphans_list(run)
    data = {
        "updated": _now_ms(),
        "apps": apps,
        "packages": packages,
        "hidden": sorted(hidden_ids),
        "startup": startup,
        "systemAutostart": autostart_list,
        "defaults": defaults,
        "fileDefaults": file_defaults,
        "flatpaks": flatpak_state,
        "orphans": orphans,
        "monitors": monitors_state(run),
        "result": None,
    }
    return data


# --- requests ----------------------------------------------------------------


def parse_request(request: str) -> tuple[str, list[str]]:
    text = str(request or "").strip()
    if not text:
        raise ValueError("empty request")
    verb, *raw = text.split(":")
    if not re.fullmatch(r"[a-z][a-z-]*", verb):
        raise ValueError("bad verb")
    return verb, [unquote(part) for part in raw]


def _text_runner(run: Command) -> Callable[[list[str]], str | None]:
    def text_run(argv: list[str]) -> str | None:
        code, out, _err = run(argv)
        return out if code == 0 else None

    return text_run


def _detail(out: str, err: str) -> str:
    text = (err or out or "").strip()
    return text[-400:]


def _find_app(roots: Roots, run: Command, which: Which, env: dict | None, app_id: str) -> dict | None:
    data = state(roots, run=run, which=which, env=env)
    return next((one for one in data["apps"] if one["id"] == app_id), None)


def _run_action(
    verb: str, args: list[str], roots: Roots, run: Command, which: Which, env: dict | None
) -> tuple[int, str]:
    if verb == "refresh":
        return 0, ""
    if verb == "run":
        app = _find_app(roots, run, which, env, args[0] if args else "")
        if app is None:
            return 1, "the app is not installed"
        code = detach(app["exec"], None, run=run, which=which, env=env)
        return (0, "") if code == 0 else (1, f"could not run {app['name']}")
    if verb == "copy":
        app = _find_app(roots, run, which, env, args[0] if args else "")
        if app is None or not app["exec"]:
            return 1, "the app is not installed"
        text = shlex.join(app["exec"])
        code = detach(["wl-copy", "--", text], None, run=run, which=which, env=env)
        return (0, "") if code == 0 else (1, "could not copy the command")
    if verb == "open-app":
        app = _find_app(roots, run, which, env, args[0] if args else "")
        if app is None:
            return 1, "the app is not installed"
        folder = Path(app["desktopPath"]).parent
        argv = [*files.file_manager(_text_runner(run)), str(folder)]
        code = detach(argv, None, run=run, which=which, env=env)
        return (0, "") if code == 0 else (1, "could not open the location")
    if verb == "open-package":
        name = args[0] if args else ""
        if not name:
            return 2, "no package named"
        listed = output(run, ["pacman", "-Qlq", name])
        paths = [Path(one.strip()) for one in (listed or "").splitlines() if one.strip()]
        target = ""
        desktop = next(
            (one for one in paths if str(one).startswith("/usr/share/applications/") and one.suffix == ".desktop"), None
        )
        if desktop is not None:
            target = str(desktop.parent)
        else:
            binary = next((one for one in paths if str(one).startswith("/usr/bin/") and one.name), None)
            if binary is not None:
                target = str(binary.parent)
            else:
                share = next((one for one in paths if str(one).startswith(f"/usr/share/{name}")), None)
                if share is not None:
                    target = str(share)
                elif paths:
                    target = str(paths[0].parent)
        if not target:
            return 1, "the package has no files to show"
        argv = [*files.file_manager(_text_runner(run)), target]
        code = detach(argv, None, run=run, which=which, env=env)
        return (0, "") if code == 0 else (1, "could not open the location")
    if verb == "remove-app":
        app_id = args[0] if args else ""
        app = _find_app(roots, run, which, env, app_id)
        if app is None:
            return 1, "the app is not installed"
        if not app["removable"]:
            return 2, app["reason"] or "not removable"
        if app["source"] == "flatpak":
            flag = "--user" if app.get("installation") == "user" else "--system"
            argv = ["flatpak", "uninstall", "--noninteractive", flag, app["package"]]
        elif app["source"] == "pacman":
            argv = ["pkexec", "pacman", "-Rns", "--noconfirm", app["package"]]
        else:
            return 2, "unowned"
        code, out, err = run(argv)
        return (0, "") if code == 0 else (1, _detail(out, err))
    if verb == "remove-package":
        name = args[0] if args else ""
        packages = pacman_packages(run)
        package = next((one for one in packages if one["name"] == name), None)
        if package is None:
            return 1, "the package is not installed"
        if not package["removable"]:
            return 2, package["reason"] or "not removable"
        code, out, err = run(["pkexec", "pacman", "-Rns", "--noconfirm", name])
        return (0, "") if code == 0 else (1, _detail(out, err))
    if verb == "clean-orphans":
        orphans = orphans_list(run)
        if not orphans:
            return 0, ""
        code, out, err = run(["pkexec", "pacman", "-Rns", "--noconfirm", *orphans])
        return (0, "") if code == 0 else (1, _detail(out, err))
    if verb == "clean-flatpak":
        failed = ""
        for flag in ("--user", "--system"):
            code, out, err = run(["flatpak", "uninstall", "--unused", "--noninteractive", flag])
            message = (out + err).lower()
            if code != 0 and "nothing" not in message and "no unused" not in message:
                failed = _detail(out, err)
        return (1, failed) if failed else (0, "")
    if verb == "autostart-toggle":
        if len(args) != 2 or args[1] not in ("on", "off"):
            return 2, "bad toggle"
        return toggle_autostart(args[0], args[1] == "on", roots, run), ""
    if verb == "test-startup":
        app_id = args[0] if args else ""
        items = {one["id"]: one for one in startup_entries(roots)}
        item = items.get(app_id)
        if item is None:
            return 1, "the app is not in the startup list"
        if item.get("missing"):
            return 1, "the app is not installed"
        entry = next((one for one in desktop_entries(roots) if one["id"] == app_id), None)
        if entry is None:
            return 1, "the app is not installed"
        code = launch(
            entry,
            int(item.get("workspace") or 0),
            str(item.get("monitor") or ""),
            str(item.get("mode") or "window"),
            run=run,
            which=which,
            env=env,
        )
        return (0, "") if code == 0 else (1, "could not start the app")
    if verb == "defaults":
        if len(args) != 2:
            return 2, "bad defaults request"
        key, desktop_id = args
        row = next((one for one in DEFAULTS if one["key"] == key), None)
        if row is None:
            return 2, "unknown default"
        if not desktop_id:
            return 2, "no desktop entry"
        ids = {one["id"] for one in desktop_entries(roots)}
        if desktop_id not in ids:
            return 2, "unknown desktop entry"
        for mime in row["mimes"]:
            code, out, err = run(["xdg-mime", "default", desktop_id, mime])
            if code != 0:
                return 1, _detail(out, err)
        return 0, ""
    if verb == "file-default":
        if len(args) != 2:
            return 2, "bad file default request"
        mime, desktop_id = args
        if not MIME_PATTERN.fullmatch(mime):
            return 2, "bad mime type"
        if not desktop_id:
            return 2, "no desktop entry"
        ids = {one["id"] for one in desktop_entries(roots)}
        if desktop_id not in ids:
            return 2, "unknown desktop entry"
        code, out, err = run(["xdg-mime", "default", desktop_id, mime])
        return (0, "") if code == 0 else (1, _detail(out, err))
    if verb == "flatpak-permission":
        if len(args) != 3:
            return 2, "bad flatpak permission request"
        app_id, key, state_word = args
        if key not in PERMISSION_BY_KEY or state_word not in ("on", "off"):
            return 2, "bad flatpak permission"
        if not app_id:
            return 2, "no flatpak app"
        flags = permission_args(key, state_word == "on")
        code, out, err = run(["flatpak", "override", "--user", *flags, app_id])
        return (0, "") if code == 0 else (1, _detail(out, err))
    if verb == "flatpak-reset":
        app_id = args[0] if args else ""
        if not app_id:
            return 2, "no flatpak app"
        code, out, err = run(["flatpak", "override", "--user", "--reset", app_id])
        return (0, "") if code == 0 else (1, _detail(out, err))
    return 2, "unknown request"


def apply(
    request: str,
    roots: Roots | None = None,
    *,
    run: Command = run_command,
    which: Which = shutil.which,
    env: dict | None = None,
) -> int:
    roots = roots or Roots.discover()
    try:
        verb, args = parse_request(request)
    except ValueError:
        return 2
    code, detail = _run_action(verb, args, roots, run, which, os.environ if env is None else env)
    data = state(roots, run=run, which=which, env=env)
    data["result"] = {"verb": verb, "code": code, "detail": detail}
    write_state(data, roots.config)
    return code


# --- CLI ---------------------------------------------------------------------


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if args == ["state"]:
        print(json.dumps(state(Roots.discover()), separators=(",", ":")))
        return 0
    if len(args) == 2 and args[0] == "apply":
        return apply(args[1])
    if args == ["autostart"]:
        return autostart(Roots.discover())
    print("usage: vitrail-software state | apply <request> | autostart", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
