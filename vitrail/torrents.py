"""Torrents read from the clients' own local state.

qBittorrent 5 writes a torrent's files with their final names (preallocated), so
the file watcher cannot tell an active torrent from a finished one. Its
`BT_backup` folder keeps, for every torrent, a `<hash>.fastresume` (the save
path, the piece bitfield and the uploaded totals) and a `<hash>.torrent` (the
file list and the piece length); together they say exactly how much is
downloaded and uploaded. Reading them needs no Web UI, no network and no change
to qBittorrent's configuration.

A `Roots` value carries the XDG config/data/home paths, so tests never read the
user's own state.
"""

from __future__ import annotations

import hashlib
import os
from dataclasses import dataclass
from pathlib import Path

from . import prefs

APP = "qBittorrent"
ICON = "qbittorrent"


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
    save_default: Path | None = None,
    seeding: bool | None = None,
) -> dict | None:
    """One torrent from its resume dict and .torrent info, down or up."""
    save = _path(resume.get(b"save_path") or resume.get(b"qBt-savePath")) or save_default
    if save is None or _int(resume.get(b"paused")):
        return None
    total = _total(info)
    if total <= 0:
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
    save_default: Path | None = None,
) -> dict | None:
    resume = bdecode(fastresume.read_bytes())
    if not isinstance(resume, dict):
        return None
    torrent = bdecode(fastresume.with_suffix(".torrent").read_bytes())
    info = torrent.get(b"info") if isinstance(torrent, dict) else None
    if not isinstance(info, dict):
        return None
    return _resume_entry(resume, info, fastresume, app, icon, save_default)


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
        except (OSError, ValueError, KeyError, TypeError, IndexError):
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
        except (OSError, ValueError, TypeError):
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


def entries(roots: Roots | None = None) -> list[dict]:
    """Every running torrent the known clients report."""
    roots = roots if roots is not None else Roots.discover()
    return qbittorrent_entries(roots) + deluge_entries(roots)


def deluge_entries(roots: Roots) -> list[dict]:
    """One entry per running Deluge torrent (its state is libtorrent resume)."""
    state = roots.config / "deluge" / "state"
    try:
        resumes = bdecode((state / "torrents.fastresume").read_bytes())
    except (OSError, ValueError, TypeError):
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
        except (OSError, ValueError, KeyError, TypeError, IndexError):
            continue
        if item is not None:
            found.append(item)
    return found


def deluge_save_paths(roots: Roots) -> list[Path]:
    state = roots.config / "deluge" / "state"
    try:
        resumes = bdecode((state / "torrents.fastresume").read_bytes())
    except (OSError, ValueError, TypeError):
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
    return _dedupe(qbittorrent_save_paths(roots) + deluge_save_paths(roots))
