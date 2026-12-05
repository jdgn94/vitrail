"""Preferences: one INI file per area under ~/.config/vitrail/.

`prefs.map` says which file holds each key (appearance.ini, bar.ini,
wallpaper.ini…); a key it does not list lives in misc.ini. Everything that
reads or writes a preference goes through this module by key, so no caller
knows the file layout. The old single settings.ini is split once by migrate().
"""

from __future__ import annotations

import fcntl
import os
import re
from pathlib import Path

MAP = Path(__file__).with_name("prefs.map")
MISC = "misc"
LEGACY = "settings.ini"
BACKUP = "settings.ini.before-split"

# Bumped when the files change shape. migrate() stamps it; validate() refuses
# to reason about files written by a newer Vitrail.
SCHEMA = 3
SCHEMA_FILE = "schema"

# Key -> the values it may take, for the settings the launcher's actions change.
CHOICES = {
    "appearance": {"light", "dark", "auto"},
    "surfaceStyle": {"glass", "solid"},
    "weatherUnits": {"metric", "imperial"},
}

# Keys that take a number inside a range. `clipboardMax` is what the clipboard
# store keeps: 50 is the least that is still useful, 1000 the most the panel
# can list without a search.
RANGES = {
    "clipboardMax": (50, 1000),
}


def parse_map(text: str) -> list[tuple[str, str]]:
    """The (file, key) pairs of a map; a key listed twice is an error."""
    pairs: list[tuple[str, str]] = []
    seen: set[str] = set()
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        name, key = line.split()
        if key in seen:
            raise ValueError(f"{key} is listed in more than one file")
        seen.add(key)
        pairs.append((name, key))
    return pairs


PAIRS = parse_map(MAP.read_text(encoding="utf-8"))
FILES = list(dict.fromkeys([*(name for name, _key in PAIRS), MISC]))
_FILE_OF = {key: name for name, key in PAIRS}


def config_dir() -> Path:
    base = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    return base / "vitrail"


def file_of(key: str) -> str:
    return _FILE_OF.get(key, MISC)


def schema_version(config: Path) -> int:
    try:
        return int((config / SCHEMA_FILE).read_text(encoding="utf-8").strip())
    except (OSError, ValueError):
        return 0


def write_schema(config: Path, version: int = SCHEMA) -> None:
    config.mkdir(parents=True, exist_ok=True)
    (config / SCHEMA_FILE).write_text(f"{version}\n", encoding="utf-8")


def validate(config: Path) -> list[str]:
    """Problems with the preference files: unknown, misplaced or future keys.

    Values are never touched: a key the map does not list is reported, not
    deleted, because it may belong to a plugin or to a newer Vitrail.
    """
    issues: list[str] = []
    version = schema_version(config)
    if version > SCHEMA:
        issues.append(f"settings were written by a newer Vitrail (schema {version} > {SCHEMA})")
    for path in sorted(config.glob("*.ini")):
        name = path.stem
        for key, _value in _items(_read_text(path)):
            owner = _FILE_OF.get(key)
            if owner is None:
                if name != MISC:
                    issues.append(f"{key} is not in prefs.map (found in {path.name})")
            elif owner != name:
                issues.append(f"{key} belongs in {owner}.ini, found in {path.name}")
    return issues


def _items(text: str) -> list[tuple[str, str]]:
    """The key=value lines of an INI text, whatever their section."""
    items = []
    for line in text.splitlines():
        line = line.strip()
        if not line or line[0] in "#;[" or "=" not in line:
            continue
        key, _, value = line.partition("=")
        items.append((key.strip(), value.strip()))
    return items


_ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "a": "\a", "b": "\b", "f": "\f", "v": "\v"}
_ESCAPE = re.compile(r"\\(x[0-9A-Fa-f]+|.)", re.S)


def unquote(value: str) -> str:
    """A value the settings window wrote through QSettings: one with commas,
    quotes or backslashes (a JSON document) is stored in double quotes with
    backslash escapes. Anything not wrapped in quotes is returned as is."""
    if len(value) < 2 or not (value[0] == value[-1] == '"'):
        return value

    def one(found: re.Match) -> str:
        code = found.group(1)
        return chr(int(code[1:], 16)) if code[0] == "x" and len(code) > 1 else _ESCAPES.get(code, code)

    return _ESCAPE.sub(one, value[1:-1])


def _read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except OSError:
        return ""


def read_prefs(config: Path) -> dict[str, str]:
    """Every preference of every file, merged."""
    merged: dict[str, str] = {}
    for name in FILES:
        merged.update((key, unquote(value)) for key, value in _items(_read_text(config / f"{name}.ini")))
    return merged


def _replace(path: Path, text: str) -> None:
    # The settings watchers must never see a half-written file.
    temporary = path.with_name(f".{path.name}.part")
    temporary.write_text(text, encoding="utf-8")
    os.replace(temporary, path)


# What Qt's INI reader would split or unescape: a comma becomes a list, a
# quote starts a quoted string. QSettings (the settings window) reads such a
# value unquoted as its default, and the next change writes that default back
# over the document. Values with any of these are stored quoted, as QSettings
# itself writes them, and both readers here unquote.
_QUOTED = re.compile(r'[,;\\"\[\]{}]|^\s|\s$')


def quote(value: str) -> str:
    """A value as QSettings expects it: quoted when it holds separators."""
    if not _QUOTED.search(value):
        return value
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


def _write_keys(config: Path, name: str, values: dict[str, str]) -> None:
    """Sets keys of one file in one atomic write, leaving other lines be."""
    path = config / f"{name}.ini"
    lines = _read_text(path).splitlines()
    pending = dict(values)
    for index, line in enumerate(lines):
        key = line.partition("=")[0].strip()
        if "=" in line and key in pending and line.strip()[0] not in "#;[":
            lines[index] = f"{key}={quote(pending.pop(key))}"
    if not any(line.strip().startswith("[") for line in lines):
        lines.insert(0, f"[{name}]")
    lines.extend(f"{key}={quote(value)}" for key, value in pending.items())
    config.mkdir(parents=True, exist_ok=True)
    _replace(path, "\n".join(lines) + "\n")


def check(key: str, value: str) -> None:
    """Raises ValueError when the key does not take that value."""
    if key not in RANGES:
        return
    low, high = RANGES[key]
    try:
        number = int(str(value).strip())
    except (TypeError, ValueError):
        raise ValueError(f"{key} takes a number between {low} and {high}") from None
    if not low <= number <= high:
        raise ValueError(f"{key} must be between {low} and {high}")


def write_pref(config: Path, key: str, value: str) -> None:
    check(key, value)
    _write_keys(config, file_of(key), {key: value})


def remove_pref(config: Path, key: str) -> None:
    """Drops one key from its file, leaving every other line be."""
    path = config / f"{file_of(key)}.ini"
    lines = _read_text(path).splitlines()
    kept = [line for line in lines if line.partition("=")[0].strip() != key]
    if kept != lines:
        _replace(path, "\n".join(kept) + "\n")


def set_pref(key: str, value: str, config: Path | None = None) -> None:
    """Writes one of the CHOICES, leaving every other key alone."""
    if value not in CHOICES.get(key, set()):
        raise ValueError(f"{key} does not take {value!r}")
    write_pref(config or config_dir(), key, value)


def _unique(path: Path) -> Path:
    candidate, counter = path, 1
    while candidate.exists():
        candidate = path.with_name(f"{path.name}.{counter}")
        counter += 1
    return candidate


# Retired: the wallpaper always covers the whole screen, so the old fit
# preference holds a choice that no longer exists.
RETIRED = {"wallpaperMode"}


def _drop_retired(config: Path) -> bool:
    """Removes the keys the shell stopped reading, from their new file and
    from misc.ini (where a legacy settings.ini put a key the map no longer
    names)."""
    changed = False
    for name in ("wallpaper", MISC):
        path = config / f"{name}.ini"
        lines = _read_text(path).splitlines()
        kept = [line for line in lines if line.partition("=")[0].strip() not in RETIRED]
        if kept != lines:
            _replace(path, "\n".join(kept) + "\n")
            changed = True
    return changed


LEGACY_DOCK_MAGNIFY = {"scale", "lift"}


def _normalise_dock_magnify(config: Path) -> bool:
    """The dock's old scale/lift pair becomes planet, once."""
    path = config / "dock.ini"
    text = _read_text(path)
    if not text:
        return False
    changed = False
    for key, value in _items(text):
        if key == "dockMagnify" and unquote(value).strip().lower() in LEGACY_DOCK_MAGNIFY:
            write_pref(config, key, "planet")
            changed = True
    return changed


def _normalise_positions(config: Path) -> bool:
    """`notificationPosition` is "<top|bottom>-<left|center|right>"; the old
    bare "left"/"right" (and anything unreadable) gets its full form."""
    path = config / "bar.ini"
    text = _read_text(path)
    if not text:
        return False
    changed = False
    for key, value in _items(text):
        if key != "notificationPosition":
            continue
        vertical = "bottom" if "bottom" in value else "top"
        across = next((word for word in ("left", "center") if word in value), "right")
        full = f"{vertical}-{across}"
        if value != full:
            write_pref(config, key, full)
            changed = True
    return changed


def _normalise_cursor(config: Path) -> bool:
    """`vitrail-<pack>` cursor values become the pack plus the adaptive flag.

    The stable theme's own name is not a pack and stays as it is.
    """
    from . import cursor as cursor_engine

    text = _read_text(config / "fonts.ini")
    if not text:
        return False
    values = dict(_items(text))
    updates: dict[str, str] = {}
    for key in ("cursorTheme", "cursorThemeLight", "cursorThemeDark"):
        value = values.get(key, "")
        if value.startswith(cursor_engine.PREFIX) and value != cursor_engine.STABLE:
            updates[key] = value[len(cursor_engine.PREFIX) :]
    if not updates:
        return False
    updates["cursorAdaptive"] = "true"
    _write_keys(config, "fonts", updates)
    return True


def _normalise_icon(config: Path) -> bool:
    """`vitrail-icons-<pack>[@style]` becomes the pack plus the adaptive flag.

    The solid fill is the default: it paints the folder body with the system
    colour, as the cursor does. `pack` and `light` stay available as choices.
    """
    from . import icons as icon_engine

    text = _read_text(config / "fonts.ini")
    if not text:
        return False
    values = dict(_items(text))
    updates: dict[str, str] = {}
    value = values.get("iconTheme", "")
    if value.startswith(icon_engine.PREFIX):
        pack, style = icon_engine.split_design(value)
        if not pack:
            return False
        updates["iconTheme"] = pack
        updates["iconAdaptive"] = "true"
        if style:
            updates["iconFill"] = style
    if values.get("iconFill") in (None, "", "pack") and "iconFill" not in updates:
        updates["iconFill"] = "solid"
    if not updates:
        return False
    _write_keys(config, "fonts", updates)
    return True


def migrate(config: Path) -> bool:
    """Splits a legacy settings.ini into the per-area files, once.

    Safe to run from several places at the same time and again after an
    interruption: a lock serialises runs, files already split keep their
    values, each file is written atomically, and the legacy file is renamed to
    its backup last. Returns whether there was anything to migrate.
    """
    changed = _drop_retired(config)
    changed = _normalise_positions(config) or changed
    changed = _normalise_dock_magnify(config) or changed
    changed = _normalise_cursor(config) or changed
    changed = _normalise_icon(config) or changed
    legacy = config / LEGACY
    if not legacy.exists():
        if changed:
            write_schema(config)
        return changed
    with (config / ".migrate.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if not legacy.exists():
            return False
        by_file: dict[str, dict[str, str]] = {}
        for key, value in _items(legacy.read_text(encoding="utf-8")):
            by_file.setdefault(file_of(key), {})[key] = value
        for name, values in by_file.items():
            present = dict(_items(_read_text(config / f"{name}.ini")))
            missing = {key: value for key, value in values.items() if key not in present}
            if missing:
                _write_keys(config, name, missing)
        os.replace(legacy, _unique(config / BACKUP))
        write_schema(config)
    # A legacy file can carry `cursorTheme=vitrail-X`; normalise after the
    # split so the new fonts.ini is seen in the same pass.
    _normalise_cursor(config)
    _normalise_icon(config)
    _drop_retired(config)
    return True
