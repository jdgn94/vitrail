"""Wallpaper library: one folder per kind and a selection of a single kind
that rotates.

The library lives in the config folder (~/.config/vitrail/wallpapers), apart
from the user's own pictures. The settings window cannot touch files, so it
asks: `wallpaperImport` / `wallpaperRemove` hold "<nonce>|path|path…" and
sync() copies or deletes, then clears the request.

Kinds never mix: the selection holds images or videos, and the colour
extraction follows the wallpaper on screen (a video lends one frame).
"""

from __future__ import annotations

import concurrent.futures
import hashlib
import json
import os
import random
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from typing import Callable

from vitrail import colors, effects, fonts, media
from vitrail.prefs import read_prefs, remove_pref, write_pref

KINDS = {
    "image": (".png", ".jpg", ".jpeg", ".webp", ".bmp"),
    "video": (".mp4", ".webm", ".mkv", ".mov", ".m4v", ".avi", ".gif"),
}
FOLDERS = {"image": "images", "video": "videos"}
SEPARATOR = "|"


def kind_of(path: str) -> str | None:
    suffix = Path(path).suffix.lower()
    for kind, suffixes in KINDS.items():
        if suffix in suffixes:
            return kind
    return None


def ensure_folders(base: Path) -> dict[str, Path]:
    folders = {kind: base / name for kind, name in FOLDERS.items()}
    for folder in folders.values():
        folder.mkdir(parents=True, exist_ok=True)
    return folders


# First-frame thumbnails for the video tiles in the settings window. The name
# is the library file's stem, so a tile can point at it without a hash.
VIDEO_PREVIEWS = "previews/videos"
VIDEO_PREVIEW_WIDTH = 320
IMAGE_PREVIEWS = "previews/images"
IMAGE_PREVIEW_WIDTH = 320
# The three dominant colours of every library picture, keyed by its path, for
# the swatches under the tile.
COLORS_PREVIEWS = "previews/colors.json"
SOURCES_PREVIEWS = "previews/sources.json"
SCHEMES_FILE = "generated/schemes.json"
SCHEMES_STAMP = "generated/schemes.stamp"
EFFECTS_STAMP = "effects.applied"


def _read_json_dict(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def _write_json_atomic(path: Path, data: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_name(path.name + ".part")
    part.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    os.replace(part, path)


def _source_key(source: Path) -> str:
    st = source.stat()
    return f"{st.st_mtime_ns}:{st.st_size}"


def _cached_source_color(source: Path, cache: Path, sources: dict | None = None) -> str | None:
    try:
        key = _source_key(source)
    except OSError:
        return None
    table = _read_json_dict(cache / SOURCES_PREVIEWS) if sources is None else sources
    entry = table.get(str(source))
    if isinstance(entry, dict) and entry.get("key") == key:
        color = entry.get("color")
        if isinstance(color, str) and color:
            return color
    return None


def _store_source_color(source: Path, color: str, cache: Path, sources: dict | None = None) -> None:
    try:
        key = _source_key(source)
    except OSError:
        return
    table = _read_json_dict(cache / SOURCES_PREVIEWS) if sources is None else sources
    table[str(source)] = {"key": key, "color": color}
    _write_json_atomic(cache / SOURCES_PREVIEWS, table)


def _palette_roles_and_source(
    source: Path,
    scheme: str,
    contrast: float,
    seed: str | None,
    run: Callable[..., subprocess.CompletedProcess],
) -> tuple[dict[str, list[str]] | None, str | None]:
    """The Material roles in both modes plus the extracted source_color hex if present."""
    try:
        dark_theme = colors.generate(source, scheme=scheme, mode="dark", contrast=contrast, run=run, seed=seed)
        dark_palette = dark_theme.colors
        roles: dict[str, list[str]] = {
            "dark": [dark_palette["primary"], dark_palette["secondary"], dark_palette["tertiary"]],
        }
        raw_colors = dark_theme.raw.get("colors", {})
        source_color = None
        if isinstance(raw_colors, dict) and "source_color" in raw_colors:
            try:
                source_color = colors._flatten(raw_colors["source_color"], "dark")
            except ValueError:
                source_color = None
        if colors._has_both_modes(dark_theme.raw):
            light_palette = colors.Theme(raw={**dark_theme.raw, "is_dark_mode": False}).colors
        else:
            light_theme = colors.generate(source, scheme=scheme, mode="light", contrast=contrast, run=run, seed=seed)
            light_palette = light_theme.colors
        roles["light"] = [light_palette["primary"], light_palette["secondary"], light_palette["tertiary"]]
        return roles, source_color
    except (colors.ColorExtractionError, OSError, KeyError, ValueError):
        return None, None


def _palette_roles(
    source: Path,
    scheme: str,
    contrast: float,
    seed: str | None,
    run: Callable[..., subprocess.CompletedProcess],
) -> dict[str, list[str]] | None:
    """The Material roles the system would apply, in both modes."""
    return _palette_roles_and_source(source, scheme, contrast, seed, run)[0]


def _palette_frame(
    video: Path,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess],
) -> Path | None:
    """The frame the system takes its palette from (one second in)."""
    target = cache / VIDEO_PREVIEWS / f"{video.stem}-palette.png"
    if not target.is_file():
        target.parent.mkdir(parents=True, exist_ok=True)
        try:
            run(
                [
                    "ffmpeg",
                    "-loglevel",
                    "error",
                    "-y",
                    "-ss",
                    "1",
                    "-i",
                    str(video),
                    "-frames:v",
                    "1",
                    str(target),
                ],
                check=True,
            )
        except (OSError, subprocess.CalledProcessError):
            target.unlink(missing_ok=True)
    if target.is_file():
        return target
    first = cache / VIDEO_PREVIEWS / f"{video.stem}.jpg"
    return first if first.is_file() else None


def publish_colors(
    folders: dict[str, Path],
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    scheme: str = "tonal",
    contrast: float = 0.0,
    seed: str | None = None,
) -> None:
    """Writes the video first-frame thumbnails and, for every library picture,
    the primary/secondary/tertiary roles the system would apply. A video uses
    the same one-second frame the palette pipeline uses."""
    publish_image_previews(folders["image"], cache, run)
    publish_video_previews(folders["video"], cache, run)
    previous = _read_json_dict(cache / COLORS_PREVIEWS)
    sources = _read_json_dict(cache / SOURCES_PREVIEWS)
    sources_dirty = False

    fixed = _palette_roles(Path(), scheme, contrast, seed, run) if seed else None
    colours: dict[str, dict] = {}
    items: list[tuple[Path, Path]] = []
    for image in sorted(folders["image"].iterdir()):
        if image.is_file():
            items.append((image, image))
    for video in sorted(folders["video"].iterdir()):
        if not video.is_file():
            continue
        frame = _palette_frame(video, cache, run)
        if frame is not None:
            items.append((video, frame))

    pending: list[tuple[Path, Path, str, str | None]] = []
    for picture, source in items:
        key = f"{scheme}:{contrast:g}:{seed or ''}:{source.stat().st_mtime_ns}:{source.stat().st_size}"
        before = previous.get(str(picture))
        if isinstance(before, dict) and before.get("key") == key and before.get("dark") and before.get("light"):
            colours[str(picture)] = before
            continue
        if fixed is not None:
            colours[str(picture)] = {"key": key, "dark": fixed["dark"], "light": fixed["light"]}
            continue
        cached_seed = _cached_source_color(source, cache, sources)
        pending.append((picture, source, key, cached_seed))

    def _extract(
        task: tuple[Path, Path, str, str | None],
    ) -> tuple[Path, Path, str, dict[str, list[str]] | None, str | None]:
        picture, source, key, cached_seed = task
        if cached_seed:
            return picture, source, key, _palette_roles(Path(), scheme, contrast, cached_seed, run), None
        roles, src = _palette_roles_and_source(source, scheme, contrast, None, run)
        return picture, source, key, roles, src

    if pending:
        if run is subprocess.run and len(pending) > 1:
            workers = min(8, os.cpu_count() or 4)
            with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
                extracted = list(pool.map(_extract, pending))
        else:
            extracted = [_extract(task) for task in pending]

        for picture, source, key, roles, src in extracted:
            if src:
                try:
                    sources[str(source)] = {"key": _source_key(source), "color": src}
                    sources_dirty = True
                except OSError:
                    pass
            if roles is not None:
                colours[str(picture)] = {"key": key, "dark": roles["dark"], "light": roles["light"]}

    if sources_dirty:
        _write_json_atomic(cache / SOURCES_PREVIEWS, sources)
    _write_json_atomic(cache / COLORS_PREVIEWS, colours)


def _ensure_video_first_frame(
    video: Path,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> Path | None:
    """Full-resolution first frame (`<stem>-first.jpg`) used as the incoming
    still texture when transitioning into a video wallpaper."""
    target = cache / VIDEO_PREVIEWS / f"{video.stem}-first.jpg"
    if target.is_file():
        return target
    target.parent.mkdir(parents=True, exist_ok=True)
    try:
        run(
            [
                "ffmpeg",
                "-loglevel",
                "error",
                "-y",
                "-ss",
                "0",
                "-i",
                str(video),
                "-frames:v",
                "1",
                "-q:v",
                "2",
                str(target),
            ],
            check=True,
        )
    except (OSError, subprocess.CalledProcessError):
        target.unlink(missing_ok=True)
        return None
    return target if target.is_file() else None


def publish_image_previews(
    folder: Path,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> None:
    """Writes 320px JPEG thumbnails for every image in `folder` under
    `cache/previews/images/<stem>.jpg`, skipping up-to-date targets."""
    if not folder.is_dir():
        return
    target_dir = cache / IMAGE_PREVIEWS
    pending: list[tuple[Path, Path]] = []
    for image in sorted(folder.iterdir()):
        if not image.is_file() or kind_of(image.name) != "image":
            continue
        target = target_dir / f"{image.stem}.jpg"
        try:
            if target.is_file() and target.stat().st_mtime >= image.stat().st_mtime:
                continue
        except OSError:
            pass
        pending.append((image, target))
    if not pending:
        return
    target_dir.mkdir(parents=True, exist_ok=True)

    def _build_thumb(item: tuple[Path, Path]) -> None:
        image, target = item
        try:
            run(
                [
                    "magick",
                    str(image),
                    "-thumbnail",
                    f"{IMAGE_PREVIEW_WIDTH}x>",
                    "-strip",
                    "-quality",
                    "82",
                    str(target),
                ],
                check=True,
            )
        except (OSError, subprocess.CalledProcessError):
            target.unlink(missing_ok=True)

    if run is subprocess.run and len(pending) > 1:
        workers = min(8, os.cpu_count() or 4)
        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
            list(pool.map(_build_thumb, pending))
    else:
        for item in pending:
            _build_thumb(item)


def publish_video_previews(
    folder: Path,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> None:
    """One first-frame JPEG per video in the library, beside the effect previews.
    A video that cannot be read leaves its tile on the play placeholder."""
    if not folder.is_dir():
        return
    target_dir = cache / VIDEO_PREVIEWS
    for video in folder.iterdir():
        if not video.is_file() or kind_of(video.name) != "video":
            continue
        target = target_dir / f"{video.stem}.jpg"
        if not target.exists():
            target_dir.mkdir(parents=True, exist_ok=True)
            try:
                run(
                    [
                        "ffmpeg",
                        "-loglevel",
                        "error",
                        "-y",
                        "-ss",
                        "0",
                        "-i",
                        str(video),
                        "-frames:v",
                        "1",
                        "-vf",
                        f"scale={VIDEO_PREVIEW_WIDTH}:-2",
                        "-q:v",
                        "2",
                        str(target),
                    ],
                    check=True,
                )
            except (OSError, subprocess.CalledProcessError):
                target.unlink(missing_ok=True)
        _ensure_video_first_frame(video, cache, run)


def parse_selection(value: str) -> list[str]:
    return [path for path in value.split(SEPARATOR) if path]


def join_selection(paths: list[str]) -> str:
    return SEPARATOR.join(paths)


def is_split(prefs: dict[str, str]) -> bool:
    """Whether separate dark and light wallpaper selections are active."""
    return str(prefs.get("wallpaperSplit", "")).strip().lower() == "true"


def active_wallpaper(prefs: dict[str, str], mode: str | None = None) -> tuple[str, str, list[str], bool]:
    """Return (path, kind, selection, using_light) for the effective dark/light mode."""
    effective_mode = mode or fonts.active_mode(prefs.get("appearance", "auto"))
    if is_split(prefs) and effective_mode == "light":
        light_sel = parse_selection(prefs.get("wallpaperLightSelection", ""))
        light_cur = prefs.get("wallpaperLight", "")
        chosen = light_cur or (light_sel[0] if light_sel else "")
        if chosen:
            return (
                chosen,
                prefs.get("wallpaperLightType", "") or (kind_of(chosen) or ""),
                light_sel or [chosen],
                True,
            )
    cur = prefs.get("wallpaper", "")
    sel = parse_selection(prefs.get("wallpaperSelection", ""))
    return (cur, prefs.get("wallpaperType", "") or (kind_of(cur) or ""), sel, False)


def next_wallpaper(selection: list[str], current: str, order: str, rng: random.Random | None = None) -> str | None:
    if not selection:
        return None
    if len(selection) == 1:
        return selection[0]
    if order == "random":
        return (rng or random).choice([path for path in selection if path != current])
    if current not in selection:
        return selection[0]
    return selection[(selection.index(current) + 1) % len(selection)]


def system_color(prefs: dict[str, str]) -> str:
    """The fixed colour of the whole system ("" = automatic). The old
    `wallpaperSeed` counts until sync migrates it."""
    return prefs.get("systemColor") or prefs.get("wallpaperSeed", "")


def palette_seed(fixed: str) -> str | None:
    """The colour the palette grows from, or None to extract it from the
    image: a fixed system colour wins; automatic follows the image (a video
    lends a frame)."""
    return fixed or None


def library(prefs: dict[str, str], config: Path) -> Path:
    custom = prefs.get("wallpaperDir")
    return Path(custom).expanduser() if custom else config / "wallpapers"


def request_paths(value: str) -> list[str]:
    """The paths of a request; the leading nonce only makes it a new value."""
    return parse_selection(value)[1:]


def parse_monitors(value: str) -> dict[str, dict[str, str]]:
    """The per-output document of `wallpaperMonitors`: the picture one output
    shows instead of the global one. Anything malformed reads as no override;
    the effect is global and applies to whichever picture the output shows."""
    try:
        data = json.loads(value)
    except (TypeError, ValueError):
        return {}
    if not isinstance(data, dict):
        return {}
    out: dict[str, dict[str, str]] = {}
    for name, entry in data.items():
        if not isinstance(entry, dict):
            continue
        wallpaper = entry.get("wallpaper")
        out[str(name)] = {"wallpaper": wallpaper if isinstance(wallpaper, str) else ""}
    return out


def _free_name(target: Path) -> Path:
    counter = 2
    candidate = target
    while candidate.exists():
        candidate = target.with_name(f"{target.stem}-{counter}{target.suffix}")
        counter += 1
    return candidate


SOURCES = ".sources"
Optimizer = Callable[..., media.Result]
Say = Callable[[str], None]


def _no_say(_line: str) -> None:
    pass


def _sources(base: Path) -> set[str]:
    """Hashes of the files already imported (as the user had them)."""
    try:
        return set((base / SOURCES).read_text(encoding="utf-8").split())
    except OSError:
        return set()


def _add(folders: dict[str, Path], source: Path, optimize: Optimizer, say: Say, unique: bool = False) -> Path | None:
    """Brings one wallpaper into its kind folder: images and videos verified
    and optimized. Never overwrites; a file already imported (or whose
    identical copy is there) is skipped. `unique` names a bundled copy after
    its content, so it cannot collide with a user's own picture."""
    kind = kind_of(source.name)
    if kind is None or not source.is_file():
        return None
    base = folders[kind].parent
    original = hashlib.sha256(source.read_bytes()).hexdigest()
    if original in _sources(base):
        return None
    with tempfile.TemporaryDirectory() as work:
        result = optimize(source, kind, Path(work), say=say)
        say(result.report.line())
        if result.path is None:
            return None
        target = _store(folders[kind], source, result.path.read_bytes(), result.path.suffix, unique)
    with (base / SOURCES).open("a", encoding="utf-8") as record:
        record.write(original + "\n")
    return target


def _slug(name: str) -> str:
    """A short, file-name-safe version of a picture's name."""
    slug = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")
    return slug[:40].strip("-") or "wallpaper"


def _store(folder: Path, source: Path, data: bytes, suffix: str, unique: bool = False) -> Path | None:
    digest = hashlib.sha256(data).digest()
    for existing in folder.iterdir():
        if existing.is_file() and hashlib.sha256(existing.read_bytes()).digest() == digest:
            return None
    if unique:
        # Bundled assets carry their content in the name: a user's picture with
        # the same title can never be overwritten or mistaken for this one.
        target = folder / f"vitrail-{_slug(source.stem)}-{hashlib.sha256(data).hexdigest()[:10]}{suffix}"
    else:
        target = folder / (source.stem + suffix)
    target = _free_name(target)
    target.write_bytes(data)
    return target


def import_paths(
    folders: dict[str, Path],
    paths: list[Path],
    optimize: Optimizer = media.optimize,
    say: Say = _no_say,
    unique: bool = False,
) -> list[Path]:
    """Adds files, and the files directly inside folders, to the library.
    `unique` is for the bundled assets: their copies get a content-derived
    name instead of the source's."""
    added: list[Path] = []
    for path in paths:
        for source in sorted(path.iterdir()) if path.is_dir() else [path]:
            target = _add(folders, source, optimize, say, unique)
            if target:
                added.append(target)
    return added


def _migrate_system_color(config: Path, prefs: dict[str, str]) -> None:
    if "wallpaperSeed" in prefs:
        if not prefs.get("systemColor"):
            write_pref(config, "systemColor", prefs["wallpaperSeed"])
        remove_pref(config, "wallpaperSeed")


def _prune_selection(config: Path, prefs: dict[str, str]) -> None:
    """Forgets wallpapers whose file is gone or whose kind no longer exists;
    a missing one on screen gives way to the first that remains."""
    for cur_key, type_key, sel_key in (
        ("wallpaper", "wallpaperType", "wallpaperSelection"),
        ("wallpaperLight", "wallpaperLightType", "wallpaperLightSelection"),
    ):
        selection = parse_selection(prefs.get(sel_key, ""))
        alive = [path for path in selection if kind_of(path) and Path(path).is_file()]
        if alive != selection:
            write_pref(config, sel_key, join_selection(alive))
        current = prefs.get(cur_key, "")
        if current and (kind_of(current) is None or not Path(current).is_file()):
            write_pref(config, cur_key, alive[0] if alive else "")
        kind = prefs.get(type_key, "")
        if kind and kind not in KINDS:
            write_pref(config, type_key, "")


def sync(
    config: Path,
    optimize: Optimizer = media.optimize,
    cache: Path | None = None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> tuple[list[Path], list[Path]]:
    """Carries out the settings window's import and removal requests, then
    drops from the selection whatever no longer exists or is no longer a
    wallpaper kind. With a cache, it also refreshes the video tiles'
    first-frame thumbnails."""
    prefs = read_prefs(config)
    folders = ensure_folders(library(prefs, config))
    imported = import_paths(folders, [Path(path) for path in request_paths(prefs.get("wallpaperImport", ""))], optimize)
    removed: list[Path] = []
    root = library(prefs, config).resolve()
    for path in request_paths(prefs.get("wallpaperRemove", "")):
        target = Path(path).resolve()
        # Only the library's own copies: never a file of the user's.
        if target.is_file() and target.is_relative_to(root):
            target.unlink()
            removed.append(target)
    for key in ("wallpaperImport", "wallpaperRemove"):
        if prefs.get(key):
            write_pref(config, key, "")
    _prune_selection(config, prefs)
    _migrate_system_color(config, prefs)
    if cache is not None:
        seed, scheme, contrast = colors.resolve_theme(prefs)
        publish_colors(folders, cache, run, scheme, contrast, seed)
    return imported, removed


def advance(config: Path) -> str | None:
    """Moves the wallpaper to the next one of the selection."""
    prefs = read_prefs(config)
    current, _kind, selection, using_light = active_wallpaper(prefs)
    chosen = next_wallpaper(selection, current, prefs.get("wallpaperOrder", "sequential"))
    if chosen and chosen != current:
        write_pref(config, "wallpaperLight" if using_light else "wallpaper", chosen)
        return chosen
    return None


def pick(config: Path, path: str) -> str | None:
    """Shows one wallpaper at once (the launcher's choice). Another kind starts
    a new selection; one of the current kind joins it."""
    kind = kind_of(path)
    if kind is None or not Path(path).is_file():
        return None
    prefs = read_prefs(config)
    use_light = is_split(prefs) and fonts.active_mode(prefs.get("appearance", "auto")) == "light"
    cur_key, type_key, sel_key = (
        ("wallpaperLight", "wallpaperLightType", "wallpaperLightSelection")
        if use_light
        else ("wallpaper", "wallpaperType", "wallpaperSelection")
    )
    selection = parse_selection(prefs.get(sel_key, ""))
    if prefs.get(type_key) != kind:
        selection = [path]
    elif path not in selection:
        selection.append(path)
    write_pref(config, type_key, kind)
    write_pref(config, sel_key, join_selection(selection))
    write_pref(config, cur_key, path)
    return path


def _shown_copies(cache: Path, path: Path, effect: str, monitors: dict[str, dict[str, str]]) -> list[Path]:
    """The picture files the bar draws for these prefs: the global effect copy
    and one for every output with a picture of its own."""
    copies = []
    if effect not in ("", "none") and effects.is_image(path):
        copies.append(effects.shown(cache))
    for output, entry in monitors.items():
        picture = Path(entry["wallpaper"])
        if entry["wallpaper"] and effect not in ("", "none") and effects.is_image(picture):
            copies.append(effects.shown(cache, output))
    return copies


def _preview_file(cache: Path, path: Path) -> list[Path]:
    """The plain file that proves the picker's previews were published. A
    recipe magick refuses is left out of the grid, so requiring every one of
    them would redo the pass forever."""
    if not effects.is_image(path):
        return []
    return [cache / effects.PREVIEWS / "global" / "none.png"]


def _shown_image(
    picture: Path,
    effect: str,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess],
    say: Say,
    mode: str = "light",
    detail: str = "normal",
) -> Path | None:
    """The picture the bar draws for one output with `effect`: the derived
    file, or the plain picture when magick refuses it. None when the output
    takes no copy (no effect, a video, a file that is gone)."""
    if effect in ("", "none") or not picture.is_file():
        return None
    try:
        image = effects.derive(picture, effect, cache, run=run, say=say, mode=mode, detail=detail)
    except (subprocess.CalledProcessError, OSError):
        say(f"The {effect} effect was refused for {picture.name}: shown as it is")
        return picture if effects.is_image(picture) else None
    # `derive` answers with the picture itself for a kind that takes no effect.
    return image if effects.is_image(picture) else None


def _schemes_stamp(path: str, contrast: float) -> str:
    st = Path(path).stat()
    return f"{path}{SEPARATOR}{st.st_mtime_ns}{SEPARATOR}{st.st_size}{SEPARATOR}{contrast:g}"


def ensure_schemes(
    config: Path,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> Path | None:
    """Ensure generated/schemes.json matches the current wallpaper image and contrast."""
    prefs = read_prefs(config)
    path = active_wallpaper(prefs)[0]
    kind = kind_of(path)
    if not path or kind is None or not Path(path).is_file():
        return None
    _, contrast = colors.scheme_settings(prefs)
    picture = Path(path)
    stamp_key = _schemes_stamp(path, contrast)
    schemes_path = cache / SCHEMES_FILE
    stamp_path = cache / SCHEMES_STAMP
    if schemes_path.is_file() and stamp_path.is_file() and stamp_path.read_text(encoding="utf-8") == stamp_key:
        return schemes_path

    source = _palette_frame(picture, cache, run) if kind == "video" else picture
    if source is None:
        return None
    previews = colors.wallpaper_scheme_previews(source, contrast=contrast, run=run)
    if not previews:
        return None

    schemes_path.parent.mkdir(parents=True, exist_ok=True)
    # Write in place so Quickshell's FileView { watchChanges: true } keeps its inode.
    schemes_path.write_text(json.dumps(previews, separators=(",", ":")) + "\n", encoding="utf-8")
    stamp_path.write_text(stamp_key, encoding="utf-8")
    return schemes_path


def apply(
    config: Path,
    cache: Path,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    force: bool = False,
    say: Say = _no_say,
) -> str | None:
    """Regenerates the palette when the wallpaper, its effect, the per-output
    pictures or the system colour changed (always, with `force`). The effect is
    applied to the picture first: the derived file is what the palette is taken
    from and what the bar draws — each output with a picture of its own gets
    the same effect over it. The settings window's previews are refreshed in
    the same pass.

    Returns the wallpaper it themed, or None when nothing had to change.
    """
    prefs = read_prefs(config)
    ensure_folders(library(prefs, config))
    # Two effects are drawn differently in dark mode; the stamp and the cache
    # must say so, or switching the theme would keep the old picture.
    mode = fonts.active_mode(prefs.get("appearance", "auto"))
    path = active_wallpaper(prefs, mode=mode)[0]
    kind = kind_of(path)
    if not path or kind is None or not Path(path).is_file():
        return None
    effect = prefs.get("wallpaperEffect", "none")
    detail = prefs.get("wallpaperEffectDetail", "normal")
    monitors_text = prefs.get("wallpaperMonitors", "")
    monitors = parse_monitors(monitors_text)
    seed, scheme, contrast = colors.resolve_theme(prefs)
    color_theme = prefs.get("colorTheme", "")
    key = (
        f"{path}{SEPARATOR}{seed or ''}{SEPARATOR}{scheme}{SEPARATOR}{contrast:g}"
        f"{SEPARATOR}{effect}{SEPARATOR}{effects.style(effect, mode, detail)}"
        f"{SEPARATOR}{effects.VERSION}{SEPARATOR}{monitors_text}{SEPARATOR}{color_theme}"
    )
    stamp = cache / "wallpaper.applied"
    # A copy the bar points at may have been lost (a cleared cache): rebuild
    # it instead of leaving the layer blank.
    ready = _shown_copies(cache, Path(path), effect, monitors) + _preview_file(cache, Path(path))
    if (
        not force
        and stamp.exists()
        and stamp.read_text(encoding="utf-8") == key
        and all(item.exists() for item in ready)
    ):
        return None

    cache.mkdir(parents=True, exist_ok=True)
    generated = cache / "generated"
    effects_key = (
        f"{path}{SEPARATOR}{effect}{SEPARATOR}{effects.style(effect, mode, detail)}"
        f"{SEPARATOR}{effects.VERSION}{SEPARATOR}{monitors_text}"
    )
    effects_stamp = cache / EFFECTS_STAMP
    effects_fresh = (
        not force
        and effects_stamp.is_file()
        and effects_stamp.read_text(encoding="utf-8") == effects_key
        and all(item.exists() for item in ready)
    )
    if effects_fresh:
        shown = (
            effects.shown(cache)
            if effect not in ("", "none") and effects.is_image(Path(path)) and effects.shown(cache).is_file()
            else None
        )
        image = Path(path) if effect in effects.STYLED or shown is None else shown
    else:
        # The bar cannot hash: it draws the stable copy of the derived picture.
        shown = _shown_image(Path(path), effect, cache, run, say, mode, detail)
        # A drawn style repaints the picture over a canvas, so its palette is taken
        # from the photo itself; a recipe tints it, and the palette follows it.
        image = Path(path) if effect in effects.STYLED or shown is None else shown
        if shown is not None:
            shutil.copyfile(shown, effects.shown(cache))
        # Per-output pictures carry the same effect: their own stable copy for the
        # bar's layer.
        for output, entry in monitors.items():
            if not entry["wallpaper"]:
                continue
            one = _shown_image(Path(entry["wallpaper"]), effect, cache, run, say, mode, detail)
            if one is not None:
                shutil.copyfile(one, effects.shown(cache, output))
        # The settings window's picker: a small copy per effect of the picture the
        # whole screen shows. A video takes none. A copy that cannot be made (a
        # refused recipe, no font to draw with) costs the thumbnail, never the
        # wallpaper.
        try:
            effects.publish(Path(path), cache, run=run, mode=mode, detail=detail)
        except (OSError, subprocess.CalledProcessError) as error:
            say(f"The effect previews could not be drawn: {error}")
        effects_stamp.write_text(effects_key, encoding="utf-8")

    if kind == "video":
        _ensure_video_first_frame(Path(path), cache, run)
    for entry in monitors.values():
        mon_path = entry.get("wallpaper", "")
        if mon_path and kind_of(mon_path) == "video" and Path(mon_path).is_file():
            _ensure_video_first_frame(Path(mon_path), cache, run)

    if kind == "video" and seed is None:
        image = cache / "wallpaper-frame.png"
        if not effects_fresh or not image.is_file():
            run(
                ["ffmpeg", "-loglevel", "error", "-y", "-ss", "1", "-i", path, "-frames:v", "1", str(image)], check=True
            )

    cached_seed = _cached_source_color(image, cache) if seed is None and image.is_file() else None
    schemes_fresh = (
        (cache / SCHEMES_FILE).is_file()
        and (cache / SCHEMES_STAMP).is_file()
        and (cache / SCHEMES_STAMP).read_text(encoding="utf-8") == _schemes_stamp(path, contrast)
    )
    theme, written = colors.write_theme(
        image,
        generated,
        scheme=scheme,
        contrast=contrast,
        seed=seed or cached_seed,
        run=run,
        write_schemes=not schemes_fresh,
    )
    if seed is None and cached_seed is None and image.is_file():
        raw_colors = theme.raw.get("colors", {})
        if isinstance(raw_colors, dict) and "source_color" in raw_colors:
            try:
                src_hex = colors._flatten(raw_colors["source_color"], "dark")
            except ValueError:
                src_hex = None
            if src_hex:
                _store_source_color(image, src_hex, cache)
                shown_copy = effects.shown(cache)
                if shown is not None and image != shown_copy and shown_copy.is_file():
                    _store_source_color(shown_copy, src_hex, cache)
    if not schemes_fresh and (generated / "schemes.json") in written:
        (cache / SCHEMES_STAMP).write_text(_schemes_stamp(path, contrast), encoding="utf-8")
    stamp.write_text(key, encoding="utf-8")
    return path
