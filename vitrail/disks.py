"""The removable drives, for the bar's Disks popup.

    python3 -m vitrail.disks state
    python3 -m vitrail.disks mount /dev/sdb1
    python3 -m vitrail.disks unmount /dev/sdb1
    python3 -m vitrail.disks eject /dev/sdb1
    python3 -m vitrail.disks open /run/media/juan/KINGSTON

`lsblk --json --bytes` names the devices; this keeps the ones that are
removable or hotplug (loop and zram aside), folds each partition into the
parent disk's transport and model, and adds the used/free space of the mounted
ones. `udisksctl` mounts, unmounts and powers them off as the user, so no root
or password is involved; its error text comes back unchanged, as JSON, instead
of an exception. Opening a mounted drive uses the desktop's own file manager
(`vitrail/files.py`), the one "open folder" already calls.

`state` also keeps the internal drives in `~/.cache/vitrail/disks.json`
(rewritten only when that list changes): the settings window cannot ask
udisks itself, and its "mount at start" switches read the drives from there.

The popup sees a stick arrive when its `name` appears in `devices` (and leaves
when it disappears); `mounted`, `mountpoint`, `used` and `free` change when it
is mounted or unmounted, and `total` is the number of entries.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from collections.abc import Callable
from pathlib import Path

from . import files

DiskUsage = Callable[[str], tuple[int, int, int]]
Runner = Callable[[list[str]], tuple[int, str, str]]
Spawn = Callable[[list[str]], object]

# `--bytes` keeps SIZE an integer, and the explicit columns are the ones the
# popup reads: MOUNTPOINTS and HOTPLUG are absent from lsblk's default output.
LSBLK = [
    "lsblk",
    "--json",
    "--bytes",
    "--output",
    "NAME,RM,HOTPLUG,TRAN,MOUNTPOINTS,FSTYPE,LABEL,UUID,SIZE,MODEL,TYPE",
]
# Kernel pseudo-devices that are never a drive the user plugged in.
IGNORED_TYPES = {"loop", "zram"}
# The internal drives, for the settings window's "mount at start" switches.
CACHE_FILE = "disks.json"
# The fields that name a drive; space is left out so the file only changes
# when a drive does.
CACHE_FIELDS = ("name", "label", "uuid", "fstype", "size", "model")
# udisksctl can wait for a slow USB bridge; lsblk answers at once.
TIMEOUT = 30


def run_text(argv: list[str]) -> tuple[int, str, str]:
    """(status, stdout, stderr) of one command; a missing or hung one never
    raises out of here."""
    try:
        done = subprocess.run(argv, capture_output=True, text=True, check=False, timeout=TIMEOUT)
    except (OSError, subprocess.SubprocessError) as error:
        return 127, "", str(error)
    return done.returncode, done.stdout, done.stderr


def _text(value: object) -> str:
    return "" if value is None else str(value).strip()


def _size(value: object) -> int:
    try:
        return int(value)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return 0


def _mountpoints(entry: dict) -> list[str]:
    """The real mount points of one lsblk node; `[SWAP]` and null are not paths."""
    raw = entry.get("mountpoints")
    if raw is None:
        raw = [entry.get("mountpoint")]
    if not isinstance(raw, list):
        raw = [raw]
    return [str(one) for one in raw if one and str(one).startswith("/")]


def _device(entry: dict, parent: dict) -> dict:
    """One partition (or a whole unpartitioned disk) in the popup's shape.

    TRAN and MODEL usually sit on the disk, not on its partitions, so an empty
    child field takes the parent's.
    """
    name = _text(entry.get("name"))
    points = _mountpoints(entry)
    return {
        "name": name if name.startswith("/dev/") else f"/dev/{name}",
        "label": _text(entry.get("label")),
        "uuid": _text(entry.get("uuid")),
        "fstype": _text(entry.get("fstype")),
        "size": _size(entry.get("size")),
        "model": _text(entry.get("model")) or _text(parent.get("model")),
        "transport": _text(entry.get("tran")) or _text(parent.get("tran")),
        "mounted": bool(points),
        "mountpoint": points[0] if points else "",
        "used": None,
        "free": None,
    }


def _removable(entry: dict) -> bool:
    """A drive the user can unplug: removable, hotplug, or on USB (some USB
    bridges report a fixed disk). Fixed NVMe/SATA disks are never here."""
    name = _text(entry.get("name")).lower()
    if _text(entry.get("type")) in IGNORED_TYPES or name.startswith(("loop", "zram")):
        return False
    return bool(entry.get("rm")) or bool(entry.get("hotplug")) or _text(entry.get("tran")) == "usb"


def _data(entry: dict) -> bool:
    """An internal partition the bar may offer: a real filesystem, never the
    one the system booted from (root, boot, ESP) and never swap."""
    if _text(entry.get("type")) in IGNORED_TYPES:
        return False
    if _text(entry.get("name")).startswith(("loop", "zram")):
        return False
    if _text(entry.get("fstype")) in ("", "swap"):
        return False
    # The EFI system partition is a small unmounted vfat: no data to offer.
    if _text(entry.get("fstype")) == "vfat" and _size(entry.get("size")) < 1024**3:
        return False
    for point in _mountpoints(entry):
        if point == "/" or point.startswith(("/boot", "/efi")):
            return False
    return True


def parse(text: str) -> list[dict]:
    """The drives the bar offers, in lsblk's order.

    A removable drive is always listed (an ejected stick has no filesystem to
    check); an internal one only when it holds a data filesystem that is not
    the system's own. A disk with partitions contributes them, each carrying
    the disk's transport and model; a disk without partitions contributes
    itself. An unreadable document is no devices, never an exception.
    """
    try:
        document = json.loads(text)
    except (TypeError, ValueError):
        return []
    if not isinstance(document, dict):
        return []
    found: list[dict] = []
    for disk in document.get("blockdevices") or []:
        if not isinstance(disk, dict):
            continue
        removable = _removable(disk)
        children = [child for child in disk.get("children") or [] if isinstance(child, dict)]
        entries = children if children else [disk]
        for entry in entries:
            if _text(entry.get("type")) in IGNORED_TYPES or _text(entry.get("name")).startswith(("loop", "zram")):
                continue
            if not removable and not _data(entry):
                continue
            device = _device(entry, disk)
            device["removable"] = removable
            device["internal"] = not removable
            found.append(device)
    return found


def state(run: Runner = run_text, usage: DiskUsage = shutil.disk_usage) -> dict:
    """Every removable device, the used and free bytes of the mounted ones, and
    how many there are. A missing or failing lsblk is an empty document."""
    status, out, _err = run(LSBLK)
    devices = parse(out) if status == 0 else []
    for one in devices:
        if not one["mounted"]:
            continue
        try:
            _total, used, free = usage(one["mountpoint"])
        except OSError:
            continue
        one["used"], one["free"] = used, free
    return {"devices": devices, "total": len(devices)}


def cache_file(folder: Path | None = None) -> Path:
    """The drives file, under ~/.cache/vitrail unless a folder is given."""
    base = folder or Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "vitrail"
    return base / CACHE_FILE


def drives(devices: list[dict]) -> dict:
    """The document the settings window reads: the internal drives, by the
    fields that name them."""
    return {"drives": [{key: one.get(key) for key in CACHE_FIELDS} for one in devices if one.get("internal")]}


def remember(devices: list[dict], folder: Path | None = None) -> bool:
    """Write the internal drives when they differ from the file; True when it
    was written. A cache that cannot be written is left alone, never an error:
    the bar's snapshot matters more than the settings list."""
    path = cache_file(folder)
    text = json.dumps(drives(devices), separators=(",", ":"), sort_keys=True)
    try:
        if path.read_text(encoding="utf-8") == text:
            return False
    except (OSError, UnicodeDecodeError):
        pass
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        partial = path.with_name(path.name + ".partial")
        partial.write_text(text, encoding="utf-8")
        os.replace(partial, path)
    except OSError:
        return False
    return True


def mount(device: str) -> list[str]:
    return ["udisksctl", "mount", "-b", device]


def unmount(device: str) -> list[str]:
    return ["udisksctl", "unmount", "-b", device]


def eject(device: str) -> list[str]:
    """Power the drive off, so the user can unplug it safely."""
    return ["udisksctl", "power-off", "-b", device]


def open_command(mountpoint: str, manager: Callable[[], list[str]] = files.file_manager) -> list[str]:
    """The argv that opens a mount point in the desktop's file manager."""
    return [*manager(), str(mountpoint)]


def invoke(argv: list[str], run: Runner = run_text) -> dict:
    """Run one action; `ok`, its output and udisksctl's error text, never a raise."""
    status, out, err = run(argv)
    if status == 0:
        return {"ok": True, "output": out.strip(), "error": None}
    return {
        "ok": False,
        "output": out.strip(),
        "error": err.strip() or out.strip() or f"{argv[0]} exited with status {status}",
    }


def main(
    argv: list[str] | None = None,
    run: Runner = run_text,
    usage: DiskUsage = shutil.disk_usage,
    spawn: Spawn = subprocess.Popen,
    cache: Path | None = None,
) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if args == ["state"]:
        if shutil.which("lsblk") is None:
            print("disks: lsblk is not installed (util-linux)", file=sys.stderr)
            return 1
        snapshot = state(run, usage)
        remember(snapshot["devices"], cache)
        print(json.dumps(snapshot, separators=(",", ":")))
        return 0
    if len(args) == 2 and args[0] in ("mount", "unmount", "eject"):
        if shutil.which("udisksctl") is None:
            print("disks: udisksctl is not installed (udisks2)", file=sys.stderr)
            return 1
        action = {"mount": mount, "unmount": unmount, "eject": eject}[args[0]]
        result = invoke(action(args[1]), run)
        print(json.dumps(result, separators=(",", ":")))
        return 0 if result["ok"] else 1
    if len(args) == 2 and args[0] == "open":
        try:
            spawn(open_command(args[1]))
        except OSError as error:
            print(f"disks: {error}", file=sys.stderr)
            return 1
        return 0
    print(
        "usage: disks state | mount <device> | unmount <device> | eject <device> | open <mountpoint>",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
