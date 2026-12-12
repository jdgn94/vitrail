"""Torrents read from the clients' own local state.

qBittorrent 5 writes a torrent's files with their final names (preallocated), so
the file watcher cannot tell an active torrent from a finished one. Its
`BT_backup` folder keeps, for every torrent, a `<hash>.fastresume` (the save
path, the piece bitfield and the uploaded totals) and a `<hash>.torrent` (the
file list and the piece length); together they say exactly how much is
downloaded and uploaded. Deluge keeps the same libtorrent resume data in
`state/torrents.fastresume`; Transmission keeps its own bencoded `resume/`
files. Reading them needs no Web UI, no network and no change to the clients'
configuration.

A `Roots` value carries the XDG config/data/home paths, so tests never read the
user's own state.
"""

from __future__ import annotations

import hashlib
import os
from dataclasses import dataclass
from pathlib import Path

from . import prefs

ICON = "qbittorrent"
QB_PROCESS = {"qbittorrent", "qbittorrent-nox"}
DELUGE_PROCESS = {"deluged", "deluge", "deluge-gtk"}
TRANSMISSION_PROCESS = {"transmission-daemon", "transmission-gtk", "transmission-qt"}


@dataclass(frozen=True)
class Roots:
    """The XDG directories a provider reads; tests build one over a temp tree."""

    config: Path
    data: Path
    home: Path

    @classmethod
    def discover(cls, home: Path | None = None) -> Roots:
        home = home or Path.home()
        config = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
        data = Path(os.environ.get("XDG_DATA_HOME") or home / ".local" / "share")
        return cls(config=config, data=data, home=home)


def _decode(data: bytes, start: int = 0):
    """One bencoded value from `data[start]`: (value, next offset)."""
    if start >= len(data):
        raise ValueError("truncated bencode")
    token = data[start : start + 1]
    if token == b"i":
        end = data.index(b"e", start)
        return int(data[start + 1 : end]), end + 1
    if token == b"l":
        values = []
        start += 1
        while data[start : start + 1] != b"e":
            value, start = _decode(data, start)
            values.append(value)
        return values, start + 1
    if token == b"d":
        values: dict[bytes, object] = {}
        start += 1
        while data[start : start + 1] != b"e":
            key, start = _decode(data, start)
            value, start = _decode(data, start)
            values[key] = value
        return values, start + 1
    colon = data.index(b":", start)
    length = int(data[start:colon])
    end = colon + 1 + length
    if end > len(data):
        raise ValueError("truncated bencode string")
    return data[colon + 1 : end], end


def bdecode(data: bytes):
    """The one value a fastresume or .torrent holds (trailing space allowed)."""
    value, end = _decode(data, 0)
    if data[end:].strip():
        raise ValueError("trailing bencode")
    return value


def values(config: Path | None) -> dict[str, str]:
    """The keys of qBittorrent's own config (read-only), or none."""
    if config is None:
        return {}
    try:
        text = (Path(config) / "qBittorrent" / "qBittorrent.conf").read_text(encoding="utf-8")
    except OSError:
        return {}
    found: dict[str, str] = {}
    for line in text.splitlines():
        key, equals, value = line.partition("=")
        if equals and not line.lstrip().startswith(("#", ";")):
            found[key.strip()] = prefs.unquote(value.strip())
    return found


def _path(value: object) -> Path | None:
    if isinstance(value, bytes):
        value = value.decode("utf-8", "replace")
    text = str(value or "").strip()
    return Path(text) if text.startswith("/") else None


def _text(value: object) -> str:
    if isinstance(value, bytes):
        return value.decode("utf-8", "replace").strip()
    return str(value or "").strip()


def _int(value: object) -> int:
    try:
        return int(value)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return 0


def _total(info: dict) -> int:
    length = info.get(b"length")
    if isinstance(length, int):
        return max(0, length)
    total = 0
    for item in info.get(b"files") or []:
        if isinstance(item, dict) and isinstance(item.get(b"length"), int):
            total += max(0, item[b"length"])
    return total


def _done(pieces: object, info: dict, total: int) -> int:
    """The bytes whose pieces are complete, from the client's bitfield."""
    if not isinstance(pieces, bytes) or total <= 0:
        return 0
    piece = info.get(b"piece length")
    if not isinstance(piece, int) or piece <= 0:
        return 0
    count = (total + piece - 1) // piece
    done = 0
    for index, byte in enumerate(pieces):
        if not byte:
            continue
        for bit in range(8):
            if byte & (0x80 >> bit):
                number = index * 8 + bit
                if number < count:
                    done += min(piece, total - number * piece)
    return done


def _resume_entry(
    resume: dict,
    info: dict,
    state_path: Path,
    app: str,
    icon: str,
    seeding: bool | None = None,
) -> dict | None:
    """One torrent from its resume dict and .torrent info, down or up."""
    save = _path(resume.get(b"save_path") or resume.get(b"qBt-savePath"))
    if save is None or b"paused" not in resume or _int(resume.get(b"paused")):
        return None
    total = _total(info)
    piece = info.get(b"piece length")
    if total <= 0 or not isinstance(piece, int) or piece <= 0:
        return None
    done = _done(resume.get(b"pieces") or b"", info, total)
    seeding_time = _int(resume.get(b"seeding_time") or resume.get(b"seeding_time_seconds"))
    if done >= total:
        if seeding is None:
            seeding = bool(_int(resume.get(b"qBt-seedStatus")) or seeding_time)
        if not seeding:
            return None
        direction = "up"
    else:
        direction = "down"
    name = _text(info.get(b"name")) or state_path.stem
    final = save / name
    uploaded = _int(resume.get(b"total_uploaded"))
    downloaded = _int(resume.get(b"total_downloaded"))
    return {
        "id": hashlib.sha1(str(state_path).encode("utf-8")).hexdigest()[:16],
        "name": name,
        "path": str(state_path),
        "final": str(final),
        "folder": str(save),
        "size": total if direction == "up" else done,
        "total": total,
        "percent": 100 if direction == "up" else max(0, min(100, int(done * 100 / total))),
        "uploaded": uploaded if direction == "up" else 0,
        "ratio": uploaded / max(1, downloaded or total) if direction == "up" else 0.0,
        "speed": 0.0,
        "average": bool(seeding_time),
        "elapsed": seeding_time if direction == "up" else 0,
        "app": app,
        "icon": icon,
        "state": "live",
        "direction": direction,
        "finalExists": final.exists(),
        "torrent": True,
    }


def _resume_entry_from_files(
    fastresume: Path,
    app: str,
    icon: str,
) -> dict | None:
    resume = bdecode(fastresume.read_bytes())
    if not isinstance(resume, dict):
        return None
    torrent = bdecode(fastresume.with_suffix(".torrent").read_bytes())
    info = torrent.get(b"info") if isinstance(torrent, dict) else None
    if not isinstance(info, dict):
        return None
    return _resume_entry(resume, info, fastresume, app, icon)


def _dedupe(paths: list[Path]) -> list[Path]:
    kept: list[Path] = []
    for path in paths:
        if path not in kept:
            kept.append(path)
    return kept


def qbittorrent_entries(roots: Roots) -> list[dict]:
    """One entry per running qBittorrent torrent (downloading or seeding)."""
    folder = roots.data / "qBittorrent" / "BT_backup"
    found: list[dict] = []
    for fastresume in sorted(folder.glob("*.fastresume")):
        try:
            item = _resume_entry_from_files(fastresume, "qBittorrent", ICON)
        except (OSError, ValueError, KeyError, TypeError, IndexError, RecursionError):
            continue
        if item is not None:
            found.append(item)
    return found


def qbittorrent_save_paths(roots: Roots) -> list[Path]:
    folder = roots.data / "qBittorrent" / "BT_backup"
    found: list[Path] = []
    for fastresume in sorted(folder.glob("*.fastresume")):
        try:
            resume = bdecode(fastresume.read_bytes())
        except (OSError, ValueError, TypeError, RecursionError):
            continue
        if not isinstance(resume, dict):
            continue
        path = _path(resume.get(b"save_path") or resume.get(b"qBt-savePath"))
        if path is not None:
            found.append(path)
    settings = values(roots.config)
    path = _path(settings.get("Session\\DefaultSavePath"))
    if path is not None:
        found.append(path)
    history = settings.get("AddNewTorrentDialog\\SavePathHistory", "").replace("\\n", "\n")
    for line in history.splitlines():
        path = _path(line)
        if path is not None:
            found.append(path)
    return found


def _transmission_progress(value: object, total: int, piece_length: int) -> float:
    """Transmission's resume progress: a float (old) or a bitfield (current)."""
    if isinstance(value, (int, float)):
        return max(0.0, min(1.0, float(value)))
    if not isinstance(value, dict) or total <= 0:
        return 0.0
    if b"pieces" in value:
        if piece_length <= 0:
            return 0.0
        return _bits_fraction(value[b"pieces"], (total + piece_length - 1) // piece_length)
    if b"blocks" in value:
        return _bits_fraction(value[b"blocks"], (total + 16383) // 16384)
    return 0.0


def _bits_fraction(bits: object, count: int) -> float:
    if bits == b"all":
        return 1.0
    if bits == b"none" or not isinstance(bits, bytes) or count <= 0:
        return 0.0
    done = 0
    for index in range(count):
        if index // 8 < len(bits) and bits[index // 8] & (0x80 >> (index % 8)):
            done += 1
    return min(1.0, done / count)


def _transmission_resumes(folder: Path) -> tuple[dict[str, tuple[Path, dict]], dict[str, tuple[Path, dict]]]:
    by_stem: dict[str, tuple[Path, dict]] = {}
    by_name: dict[str, tuple[Path, dict]] = {}
    for path in sorted(folder.glob("*.resume")):
        try:
            data = bdecode(path.read_bytes())
        except (OSError, ValueError, TypeError, RecursionError):
            continue
        if not isinstance(data, dict):
            continue
        by_stem[path.stem] = (path, data)
        name = _text(data.get(b"name"))
        if name:
            by_name.setdefault(name, (path, data))
    return by_stem, by_name


def transmission_entries(roots: Roots) -> list[dict]:
    """One entry per running Transmission torrent (its resume is bencoded)."""
    found: list[dict] = []
    for base_name in ("transmission", "transmission-daemon"):
        base = roots.config / base_name
        by_stem, by_name = _transmission_resumes(base / "resume")
        used: set[Path] = set()
        for torrent_file in sorted((base / "torrents").glob("*.torrent")):
            try:
                meta = bdecode(torrent_file.read_bytes())
                info = meta.get(b"info") if isinstance(meta, dict) else None
                if not isinstance(info, dict):
                    continue
                name = _text(info.get(b"name")) or torrent_file.stem
                total = _total(info)
                piece_length = _int(info.get(b"piece length"))
                if total <= 0 or piece_length <= 0:
                    continue
                match = by_stem.get(torrent_file.stem)
                if match is None:
                    match = by_name.get(name)
                if match is None or match[0] in used:
                    continue
                resume_path, resume = match
                used.add(resume_path)
                if b"paused" not in resume or _int(resume.get(b"paused")):
                    continue
                progress = _transmission_progress(resume.get(b"progress"), total, piece_length)
                direction = "up" if progress >= 1 else "down"
                uploaded = _int(resume.get(b"uploaded"))
                downloaded = _int(resume.get(b"downloaded"))
                save = _path(resume.get(b"destination")) or roots.home / "Downloads"
                final = save / name
                found.append(
                    {
                        "id": hashlib.sha1(str(resume_path).encode("utf-8")).hexdigest()[:16],
                        "name": name,
                        "path": str(resume_path),
                        "final": str(final),
                        "folder": str(save),
                        "size": total if direction == "up" else min(total, round(progress * total)),
                        "total": total,
                        "percent": 100 if direction == "up" else max(0, min(100, int(progress * 100))),
                        "uploaded": uploaded if direction == "up" else 0,
                        "ratio": uploaded / max(1, downloaded or total) if direction == "up" else 0.0,
                        "speed": 0.0,
                        "average": bool(_int(resume.get(b"seeding_time_seconds"))),
                        "elapsed": _int(resume.get(b"seeding_time_seconds")) if direction == "up" else 0,
                        "app": "Transmission",
                        "icon": "transmission",
                        "state": "live",
                        "direction": direction,
                        "finalExists": final.exists(),
                        "torrent": True,
                    }
                )
            except (OSError, ValueError, KeyError, TypeError, IndexError, RecursionError):
                continue
    return found


def transmission_save_paths(roots: Roots) -> list[Path]:
    found: list[Path] = []
    for base_name in ("transmission", "transmission-daemon"):
        by_stem, _by_name = _transmission_resumes(roots.config / base_name / "resume")
        for _state, data in by_stem.values():
            path = _path(data.get(b"destination"))
            if path is not None:
                found.append(path)
    return found


def running_processes() -> set[str]:
    """The process names running now (`/proc`), for the client liveness gate."""
    found: set[str] = set()
    try:
        processes = list(Path("/proc").iterdir())
    except OSError:
        return found
    for process in processes:
        if not process.name.isdigit():
            continue
        try:
            argv = (process / "cmdline").read_bytes().split(b"\0")[0]
            if argv:
                found.add(Path(os.fsdecode(argv)).name)
        except OSError:
            pass
        try:
            found.add((process / "comm").read_text(encoding="utf-8").strip())
        except OSError:
            pass
    return found


def entries(roots: Roots | None = None, running: set[str] | None = None) -> list[dict]:
    """Every running torrent the known clients report.

    A client that is not running is not activity: its state files stay on disk,
    so the process gate keeps a closed qBittorrent from leaving a frozen seed
    row behind. Tests pass their own process set.
    """
    roots = roots if roots is not None else Roots.discover()
    running = running_processes() if running is None else set(running)
    found: list[dict] = []
    if running & QB_PROCESS:
        found += qbittorrent_entries(roots)
    if running & DELUGE_PROCESS:
        found += deluge_entries(roots)
    if running & TRANSMISSION_PROCESS:
        found += transmission_entries(roots)
    kept: list[dict] = []
    seen: set[tuple[str, str]] = set()
    for item in found:
        key = (str(item["name"]), str(item["final"]))
        if key in seen:
            continue
        seen.add(key)
        kept.append(item)
    return kept


def deluge_entries(roots: Roots) -> list[dict]:
    """One entry per running Deluge torrent (its state is libtorrent resume)."""
    state = roots.config / "deluge" / "state"
    try:
        resumes = bdecode((state / "torrents.fastresume").read_bytes())
    except (OSError, ValueError, TypeError, RecursionError):
        return []
    if not isinstance(resumes, dict):
        return []
    found: list[dict] = []
    for raw_id, resume in resumes.items():
        if not isinstance(resume, dict):
            continue
        torrent_id = _text(raw_id)
        torrent_file = state / f"{torrent_id}.torrent"
        try:
            torrent = bdecode(torrent_file.read_bytes())
            info = torrent.get(b"info") if isinstance(torrent, dict) else None
            if not isinstance(info, dict):
                continue
            item = _resume_entry(resume, info, torrent_file, "Deluge", "deluge", seeding=True)
        except (OSError, ValueError, KeyError, TypeError, IndexError, RecursionError):
            continue
        if item is not None:
            found.append(item)
    return found


def deluge_save_paths(roots: Roots) -> list[Path]:
    state = roots.config / "deluge" / "state"
    try:
        resumes = bdecode((state / "torrents.fastresume").read_bytes())
    except (OSError, ValueError, TypeError, RecursionError):
        return []
    if not isinstance(resumes, dict):
        return []
    found: list[Path] = []
    for resume in resumes.values():
        if isinstance(resume, dict):
            path = _path(resume.get(b"save_path") or resume.get(b"qBt-savePath"))
            if path is not None:
                found.append(path)
    return found


def save_paths(roots: Roots | None = None) -> list[Path]:
    """The folders the known clients save torrents in."""
    roots = roots if roots is not None else Roots.discover()
    return _dedupe(qbittorrent_save_paths(roots) + deluge_save_paths(roots) + transmission_save_paths(roots))
