"""What the machine is doing: CPU, memory, temperature, network and disk.

    python3 -m vitrail.resources state
    python3 -m vitrail.resources state --tick [--top]
    python3 -m vitrail.resources kill PID [--force]

Everything comes from the kernel's own files (`/proc/stat`, `/proc/meminfo`,
`/sys/class/thermal/thermal_zone*/temp`, `/proc/net/dev`) and `shutil`, so there
is no dependency and no program to run. CPU is a percentage between two
readings: the first one has no delta (`cpu: null`) and keeps its counters under
`cpuTicks`, which the caller passes back as `previous`. Network counters are
the totals since boot, loopback aside, in bytes.

`state --tick` is the shell's shared sampler: one cheap read per tick, no pause.
What the next tick needs (the CPU ticks, the network counters, each process's
ticks) is kept in a small cache file, so the CPU percentage and the network
rate are real from the second tick on. `--top` adds the busiest processes,
read from `/proc/<pid>/stat` (never `ps`). `kill` sends one signal to one
process, never to pid 1, this program or the shell that started it.

The kernel counts network bytes since boot, not since midnight: the tick also
carries `today`, the bytes received and sent since the day began. Its baseline
(date and the totals at the day's first reading) lives in
`~/.cache/vitrail/netusage.json`, outside the runtime cache, because a day
outlives a reboot.
"""

from __future__ import annotations

import json
import math
import os
import re
import shlex
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
from collections.abc import Callable
from pathlib import Path

PROC = Path("/proc")
THERMAL = Path("/sys/class/thermal")
HWMON = Path("/sys/class/hwmon")
DRM = Path("/sys/class/drm")
SYS_CPU = Path("/sys/devices/system/cpu")
SYS_NET = Path("/sys/class/net")
CPU_HWMON = ("k10temp", "coretemp", "zenpower", "zenergy", "cpu_thermal", "acpitz")
RAM_HWMON = ("spd5118", "jc42", "ddr5", "dimm")
GPU_HWMON = ("amdgpu", "nouveau", "radeon", "xe", "i915", "nvidia")
SAMPLE_SECONDS = 0.2
# Loopback traffic says nothing about the machine's network.
EXCLUDED_INTERFACES = {"lo"}
DiskUsage = Callable[[str], tuple[int, int, int]]
TOP_LIMIT = 5
# A cache older than this says nothing about "now": the rate would be an average
# over a gap, not a speed.
CACHE_MAX_AGE = 60.0
Sender = Callable[[int, int], None]


def _read(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def cpu_times(text: str) -> dict | None:
    """The total and idle ticks of the `cpu` line, or None when it is missing.

    The guest fields are already counted in user and nice, so they stay out.
    """
    for line in text.splitlines():
        if not line.startswith("cpu "):
            continue
        try:
            fields = [int(field) for field in line.split()[1:9]]
        except ValueError:
            return None
        if len(fields) < 5:
            return None
        return {"total": sum(fields), "idle": fields[3] + fields[4]}
    return None


def cpu_percent(before: dict | None, after: dict | None) -> float | None:
    """Busy time between two readings, 0-100; None without a usable delta."""
    if not before or not after:
        return None
    total = after["total"] - before["total"]
    idle = after["idle"] - before["idle"]
    if total <= 0 or idle < 0:
        return None
    return round(100 * (total - idle) / total, 1)


def _meminfo_values(text: str) -> dict[str, int]:
    """Parse `/proc/meminfo` lines into byte counts keyed by field name."""
    values: dict[str, int] = {}
    for line in text.splitlines():
        key, _, rest = line.partition(":")
        fields = rest.split()
        if fields and fields[0].isdigit():
            values[key] = int(fields[0]) * 1024
    return values


def _available_memory(values: dict[str, int]) -> int:
    available = values.get("MemAvailable")
    if available is not None:
        return available
    return values.get("MemFree", 0) + values.get("Buffers", 0) + values.get("Cached", 0)


def parse_meminfo(text: str) -> dict:
    """Used, total and percentage of RAM, in bytes (the kernel counts kB)."""
    values = _meminfo_values(text)
    total = values.get("MemTotal", 0)
    available = _available_memory(values)
    used = max(total - available, 0) if total else 0
    return {"used": used, "total": total, "percent": round(100 * used / total, 1) if total else 0.0}


def parse_memory_specs(text: str) -> dict:
    """Static and swap memory specs in bytes: total, available, cached, swapUsed, swapTotal."""
    values = _meminfo_values(text)
    total = max(values.get("MemTotal", 0), 0)
    available = max(_available_memory(values), 0)
    cached = max(values.get("Cached", 0), 0)
    swap_total = max(values.get("SwapTotal", 0), 0)
    swap_free = max(values.get("SwapFree", 0), 0)
    swap_used = max(swap_total - swap_free, 0) if swap_total else 0
    return {
        "total": total,
        "available": available,
        "cached": cached,
        "swapUsed": swap_used,
        "swapTotal": swap_total,
    }


def parse_network(text: str) -> dict:
    """Bytes received and sent over every interface but loopback."""
    rx = tx = 0
    for line in text.splitlines():
        name, separator, rest = line.partition(":")
        name = name.strip()
        if not separator or not name or name in EXCLUDED_INTERFACES:
            continue
        fields = rest.split()
        if len(fields) < 9:
            continue
        try:
            rx += int(fields[0])
            tx += int(fields[8])
        except ValueError:
            continue
    return {"rx": rx, "tx": tx}


def temperature(folder: Path = THERMAL) -> float | None:
    """The hottest thermal zone in °C; None without a sensor that answers."""
    hottest = None
    try:
        zones = sorted(folder.glob("thermal_zone*/temp"))
    except OSError:
        return None
    for path in zones:
        try:
            celsius = int(path.read_text(encoding="utf-8").strip()) / 1000
        except (OSError, ValueError):
            continue
        if celsius <= 0:
            continue
        if hottest is None or celsius > hottest:
            hottest = celsius
    return round(hottest, 1) if hottest is not None else None


def _read_temp_input(path: Path) -> float | None:
    """Read one hwmon `temp*_input` file (millidegrees °C); None when unreadable or <= 0."""
    try:
        val = int(path.read_text(encoding="utf-8", errors="replace").strip())
    except (OSError, ValueError):
        return None
    return round(val / 1000, 1) if val > 0 else None


def _hwmon_device_temp(device: Path, preferred_labels: tuple[str, ...]) -> float | None:
    """Pick the preferred labeled temperature from a hwmon device, or the first valid one."""
    try:
        inputs = sorted(device.glob("temp*_input"))
    except OSError:
        return None
    by_label: dict[str, float] = {}
    first_valid: float | None = None
    for path in inputs:
        temp = _read_temp_input(path)
        if temp is None:
            continue
        if first_valid is None:
            first_valid = temp
        label_name = path.name[: -len("_input")] + "_label"
        label = _read(device / label_name).strip().lower()
        if label and label not in by_label:
            by_label[label] = temp
    for wanted in preferred_labels:
        if wanted in by_label:
            return by_label[wanted]
    return first_valid


def hwmon_temperatures(hwmon: Path = HWMON) -> dict[str, float | None]:
    """Read CPU, RAM, and GPU temperatures in °C from `/sys/class/hwmon`."""
    cpu_by_driver: dict[str, float] = {}
    gpu_by_driver: dict[str, float] = {}
    ram_temps: list[float] = []
    try:
        devices = sorted(hwmon.glob("hwmon*"))
    except OSError:
        devices = []
    for device in devices:
        name = _read(device / "name").strip().lower()
        if not name:
            continue
        if name in CPU_HWMON and name not in cpu_by_driver:
            temp = _hwmon_device_temp(device, ("tctl", "tdie", "package id 0", "core 0"))
            if temp is not None:
                cpu_by_driver[name] = temp
        if name in RAM_HWMON:
            temp = _hwmon_device_temp(device, ())
            if temp is not None:
                ram_temps.append(temp)
        if name in GPU_HWMON and name not in gpu_by_driver:
            temp = _hwmon_device_temp(device, ("edge", "junction"))
            if temp is not None:
                gpu_by_driver[name] = temp
    return {
        "cpu": next((cpu_by_driver[drv] for drv in CPU_HWMON if drv in cpu_by_driver), None),
        "ram": max(ram_temps) if ram_temps else None,
        "gpu": next((gpu_by_driver[drv] for drv in GPU_HWMON if drv in gpu_by_driver), None),
    }


def clean_cpu_name(raw: str) -> str:
    """Strip trademark tags, integrated-graphics suffixes, core counts and clock tags."""
    name = re.sub(r"\((?:R|TM|C)\)", "", raw, flags=re.IGNORECASE)
    name = re.sub(r"\s+(?:w/|with)\s+.*?\bGraphics\b", "", name, flags=re.IGNORECASE)
    name = re.sub(r"\b\d+-Core\s+Processor\b", "", name, flags=re.IGNORECASE)
    name = re.sub(r"\bProcessor\b", "", name, flags=re.IGNORECASE)
    name = re.sub(r"\s*@\s*\d+(?:\.\d+)?\s*[GM]Hz\b", "", name, flags=re.IGNORECASE)
    name = re.sub(r"\bCPU\b", "", name, flags=re.IGNORECASE)
    return " ".join(name.split())


def _positive_float(text: str) -> float | None:
    try:
        value = float(text.strip())
    except ValueError:
        return None
    return value if math.isfinite(value) and value > 0 else None


def parse_cpu_info(cpuinfo: str, max_freq_khz: str = "", cur_freq_khz: str = "") -> dict:
    """Parse `/proc/cpuinfo` and optional cpufreq kHz values into CPU model, topology and GHz."""
    name: str | None = None
    threads = 0
    cpu_cores_fallback: int | None = None
    max_mhz: float | None = None
    core_pairs: set[tuple[str, str]] = set()
    phys_id: str | None = None
    core_id: str | None = None

    def flush_block() -> None:
        if phys_id is not None and core_id is not None:
            core_pairs.add((phys_id, core_id))

    for line in cpuinfo.splitlines():
        if not line.strip():
            flush_block()
            phys_id = None
            core_id = None
            continue
        key, sep, value = line.partition(":")
        if not sep:
            continue
        key = key.strip()
        value = value.strip()
        if key == "processor":
            flush_block()
            phys_id = None
            core_id = None
            threads += 1
        elif key == "model name" and name is None and value:
            cleaned = clean_cpu_name(value)
            name = cleaned or None
        elif key == "physical id" and value:
            phys_id = value
        elif key == "core id" and value:
            core_id = value
        elif key == "cpu cores" and cpu_cores_fallback is None and value.isdigit():
            parsed = int(value)
            if parsed > 0:
                cpu_cores_fallback = parsed
        elif key == "cpu MHz":
            mhz = _positive_float(value)
            if mhz is not None and (max_mhz is None or mhz > max_mhz):
                max_mhz = mhz
    flush_block()

    thread_count = threads if threads > 0 else None
    cores = len(core_pairs) if core_pairs else (cpu_cores_fallback if cpu_cores_fallback is not None else thread_count)

    freq_ghz: float | None = None
    for candidate in (max_freq_khz, cur_freq_khz):
        khz = _positive_float(candidate)
        if khz is not None:
            freq_ghz = round(khz / 1_000_000, 1)
            break
    if freq_ghz is None and max_mhz is not None:
        freq_ghz = round(max_mhz / 1000, 1)

    return {"name": name, "cores": cores, "threads": thread_count, "freqGHz": freq_ghz}


def _drm_cards(drm: Path) -> list[Path]:
    """Return sorted `/sys/class/drm/cardN` directories, ignoring connector entries."""
    try:
        entries = sorted(drm.glob("card*"))
    except OSError:
        return []
    return [entry for entry in entries if entry.name[4:].isdigit()]


def _primary_drm_card(drm: Path) -> Path | None:
    """Pick the primary DRM card, preferring active/discrete GPUs over simple connectors."""
    cards = _drm_cards(drm)
    if not cards:
        return None
    for card in cards:
        device = card / "device"
        if (device / "gpu_busy_percent").is_file() or (device / "mem_info_vram_total").is_file():
            return card
    for card in cards:
        if _read(card / "device" / "boot_vga").strip() == "1":
            return card
    return cards[0]


def gpu_percent(drm: Path = DRM) -> float | None:
    """First readable GPU busy percentage (0.0-100.0) from `/sys/class/drm/card*`."""
    for card in _drm_cards(drm):
        for candidate in (card / "device" / "gpu_busy_percent", card / "gt" / "gt0" / "busy_percent"):
            text = _read(candidate).strip()
            if not text:
                continue
            try:
                value = float(text)
            except ValueError:
                continue
            if not math.isfinite(value):
                continue
            return round(min(max(value, 0.0), 100.0), 1)
    return None


_GPU_BRAND_RE = re.compile(r"\b(?:Radeon|GeForce|RTX|GTX|Arc|Iris|UHD|RX|Quadro|Vega)\b", re.IGNORECASE)


def clean_gpu_name(raw: str) -> str:
    """Extract the marketing GPU model name from an `lspci -mm` device field."""
    brackets = [" ".join(part.split()) for part in re.findall(r"\[([^\]]+)\]", raw) if part.strip()]
    if brackets:
        for candidate in brackets:
            if _GPU_BRAND_RE.search(candidate):
                return candidate
        return brackets[-1]
    return " ".join(raw.split())


def _read_nonneg_int(path: Path) -> int | None:
    if not path.is_file():
        return None
    text = _read(path).strip()
    if not text.isdigit():
        return None
    return int(text)


def _default_lspci_runner(cmd: list[str]) -> str:
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=1.0, check=False)
    except (OSError, subprocess.SubprocessError):
        return ""
    return result.stdout


def _parse_lspci_gpu(output: str, *, filter_display: bool) -> str | None:
    for line in output.splitlines():
        if not line.strip():
            continue
        try:
            fields = shlex.split(line)
        except ValueError:
            continue
        if len(fields) < 4:
            continue
        if filter_display and not any(tag in fields[1] for tag in ("VGA", "3D", "Display")):
            continue
        cleaned = clean_gpu_name(fields[3])
        if cleaned:
            return cleaned
    return None


def read_gpu_info(
    drm: Path = DRM,
    *,
    lspci_runner: Callable[[list[str]], str] | None = None,
    cached_name: str | None = None,
    allow_lspci: bool = True,
) -> dict:
    """Read primary GPU name, driver and VRAM bytes from DRM sysfs and optional `lspci`."""
    card = _primary_drm_card(drm)
    driver: str | None = None
    slot: str | None = None
    vram_used: int | None = None
    vram_total: int | None = None

    if card is not None:
        device = card / "device"
        for line in _read(device / "uevent").splitlines():
            key, sep, value = line.partition("=")
            if not sep:
                continue
            value = value.strip()
            if key == "DRIVER" and value:
                driver = value
            elif key == "PCI_SLOT_NAME" and value:
                slot = value
        if driver is None:
            drv_link = device / "driver"
            try:
                if drv_link.is_symlink():
                    driver = Path(os.readlink(drv_link)).name or None
                elif drv_link.exists():
                    driver = drv_link.resolve().name or None
            except OSError:
                driver = None
        vram_used = _read_nonneg_int(device / "mem_info_vram_used")
        vram_total = _read_nonneg_int(device / "mem_info_vram_total")

    name: str | None = cached_name.strip() if isinstance(cached_name, str) and cached_name.strip() else None
    if name is None and (allow_lspci or lspci_runner is not None):
        runner = lspci_runner or _default_lspci_runner
        cmd = ["lspci", "-s", slot, "-mm"] if slot else ["lspci", "-mm"]
        try:
            output = runner(cmd)
        except Exception:
            output = ""
        name = _parse_lspci_gpu(output or "", filter_display=slot is None)
    if name is None:
        name = driver

    return {
        "name": name,
        "driver": driver,
        "vramUsed": vram_used,
        "vramTotal": vram_total,
    }


def parse_default_route(text: str) -> str | None:
    """Return the non-loopback interface carrying the default route with lowest metric."""
    best: tuple[int, str] | None = None
    lines = text.splitlines()
    for line in lines[1:]:
        fields = line.split()
        if len(fields) < 2:
            continue
        iface, destination = fields[0], fields[1]
        if iface in EXCLUDED_INTERFACES or destination != "00000000":
            continue
        metric = 0
        if len(fields) > 6:
            try:
                metric = int(fields[6])
            except ValueError:
                metric = 0
        if best is None or metric < best[0]:
            best = (metric, iface)
    return best[1] if best is not None else None


def _probe_local_ip() -> str | None:
    sock: socket.socket | None = None
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.connect(("1.1.1.1", 80))
        ip = sock.getsockname()[0]
        return str(ip) if ip else None
    except OSError:
        return None
    finally:
        if sock is not None:
            try:
                sock.close()
            except OSError:
                pass


def read_network_info(
    proc: Path = PROC,
    sys_net: Path = SYS_NET,
    *,
    ip_probe: Callable[[], str | None] | None = None,
    allow_socket: bool = True,
) -> dict:
    """Read active network interface, link kind (`wifi`/`ethernet`), speedMbps and local IP."""
    iface = parse_default_route(_read(proc / "net" / "route"))
    if iface is None:
        try:
            candidates = sorted(sys_net.iterdir(), key=lambda entry: entry.name)
        except OSError:
            candidates = []
        for entry in candidates:
            if entry.name in EXCLUDED_INTERFACES:
                continue
            if _read(entry / "operstate").strip().lower() == "up":
                iface = entry.name
                break

    if iface is None:
        return {"iface": None, "kind": None, "speedMbps": None, "ip": None}

    iface_dir = sys_net / iface
    kind = "wifi" if (iface_dir / "wireless").exists() else "ethernet"
    speed_mbps: int | None = None
    speed_text = _read(iface_dir / "speed").strip()
    if speed_text:
        try:
            parsed_speed = int(speed_text)
        except ValueError:
            parsed_speed = 0
        if parsed_speed > 0:
            speed_mbps = parsed_speed

    ip: str | None = None
    if ip_probe is not None:
        ip = ip_probe()
    elif allow_socket:
        ip = _probe_local_ip()

    return {"iface": iface, "kind": kind, "speedMbps": speed_mbps, "ip": ip}


def parse_disk(usage: DiskUsage = shutil.disk_usage, path: str = "/") -> dict:
    """Used, total, free and percentage of a filesystem; zeros when it cannot be read."""
    try:
        total, used, free = usage(path)
    except OSError:
        return {"used": 0, "total": 0, "free": 0, "percent": 0.0}
    return {
        "used": used,
        "total": total,
        "free": free,
        "percent": round(100 * used / total, 1) if total else 0.0,
    }


def network_rate(before: dict | None, after: dict | None, seconds: float) -> dict | None:
    """Bytes per second received and sent between two counter readings; None
    without a usable pair (the first tick, a gap, a counter that went back)."""
    if not before or not after or seconds <= 0:
        return None
    rx = after["rx"] - before["rx"]
    tx = after["tx"] - before["tx"]
    if rx < 0 or tx < 0:
        return None
    return {"rx": round(rx / seconds), "tx": round(tx / seconds)}


def _counter(value: object) -> int | None:
    """A byte counter as a non-negative integer; anything else is absent."""
    if isinstance(value, bool) or not isinstance(value, (int, float)) or value < 0:
        return None
    return int(value)


def today(previous: dict | None, current: dict, date: str) -> tuple[dict, dict]:
    """The day's baseline and the bytes used since it began.

    `previous` is the stored baseline (`{"date", "rx", "tx"}`) or None, `current`
    the network counters now and `date` the local day ("YYYY-MM-DD"). The first
    reading of a day, and the first after a missed one, starts the baseline at
    `current` and reads zero. A counter that went back within the day is a
    reboot: that direction restarts at `current` too, so a total is never
    negative. Returns `(baseline, {"rx", "tx"})`, both pure.
    """
    now = {"rx": _counter(current.get("rx")) or 0, "tx": _counter(current.get("tx")) or 0}
    baseline = dict(now)
    used = {"rx": 0, "tx": 0}
    if isinstance(previous, dict) and previous.get("date") == date:
        for key in ("rx", "tx"):
            start = _counter(previous.get(key))
            if start is not None and start <= now[key]:
                baseline[key] = start
                used[key] = now[key] - start
    return {"date": date, **baseline}, used


def cpu_count(text: str) -> int:
    """How many `cpuN` lines /proc/stat has (at least 1)."""
    count = sum(1 for line in text.splitlines() if line.startswith("cpu") and line[3:4].isdigit())
    return max(count, 1)


def parse_process(pid: int, text: str, page_size: int) -> dict | None:
    """One `/proc/<pid>/stat` line: name, busy ticks and resident bytes.

    The name sits in parentheses and may hold spaces and parentheses itself,
    so the fields after it are counted from the last closing one.
    """
    start = text.find("(")
    end = text.rfind(")")
    if start < 0 or end < start:
        return None
    rest = text[end + 1 :].split()
    # rest[0] is the state (field 3); utime and stime are fields 14 and 15, rss 24.
    if len(rest) < 22:
        return None
    try:
        ticks = int(rest[11]) + int(rest[12])
        rss = int(rest[21]) * page_size
    except ValueError:
        return None
    return {"pid": pid, "name": text[start + 1 : end], "ticks": ticks, "rss": max(rss, 0)}


def read_processes(proc: Path = PROC, page_size: int | None = None) -> dict[int, dict]:
    """Every readable process, by pid. One that exits mid-read is skipped."""
    size = page_size or os.sysconf("SC_PAGE_SIZE")
    found: dict[int, dict] = {}
    try:
        entries = list(proc.iterdir())
    except OSError:
        return found
    for entry in entries:
        if not entry.name.isdigit():
            continue
        parsed = parse_process(int(entry.name), _read(entry / "stat"), size)
        if parsed:
            found[parsed["pid"]] = parsed
    return found


def top(
    current: dict[int, dict],
    previous: dict | None,
    elapsed: float,
    cpus: int,
    memory_total: int,
    *,
    limit: int = TOP_LIMIT,
    skip: tuple[int, ...] = (),
) -> list[dict]:
    """The busiest processes. `previous` maps a pid (as text) to its ticks at
    the last tick and `elapsed` is how many ticks all CPUs gained since, so
    `cpu` is a share of one core (it can pass 100) and None without a delta.
    Sorted by CPU, then by memory."""
    rows = []
    per_core = elapsed / cpus if cpus and elapsed > 0 else 0
    for pid, item in current.items():
        if pid in skip:
            continue
        before = previous.get(str(pid)) if isinstance(previous, dict) else None
        cpu = None
        if per_core > 0 and before is not None and item["ticks"] >= before:
            cpu = round(100 * (item["ticks"] - before) / per_core, 1)
        rows.append(
            {
                "pid": pid,
                "name": item["name"],
                "cpu": cpu,
                "memory": item["rss"],
                "percent": round(100 * item["rss"] / memory_total, 1) if memory_total else 0.0,
            }
        )
    rows.sort(key=lambda row: (row["cpu"] or 0, row["memory"]), reverse=True)
    return rows[:limit]


def kill_plan(pid: object, force: bool = False, *, own: tuple[int, ...] | None = None) -> dict:
    """What a click may do to `pid`: `{"signal": n}`, or `{"error": code}`.

    SIGTERM by default; SIGKILL only when `force` is asked for. Pid 1 and
    anything below it, this program and the shell that started it are refused.
    """
    protected = (os.getpid(), os.getppid()) if own is None else own
    if isinstance(pid, bool) or not isinstance(pid, int) or pid <= 1:
        return {"error": "refused"}
    if pid in protected:
        return {"error": "refused"}
    return {"signal": int(signal.SIGKILL if force else signal.SIGTERM)}


def kill(pid: object, force: bool = False, *, sender: Sender = os.kill, own: tuple[int, ...] | None = None) -> dict:
    """Send the signal `kill_plan` allows. `{"ok": true}` or `{"error": code}`
    (`refused`, `gone`, `denied`, `failed`); never raises."""
    plan = kill_plan(pid, force, own=own)
    if "error" in plan:
        return plan
    try:
        sender(pid, plan["signal"])
    except ProcessLookupError:
        return {"error": "gone"}
    except PermissionError:
        return {"error": "denied"}
    except OSError:
        return {"error": "failed"}
    return {"ok": True}


def cache_path() -> Path:
    base = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
    return Path(base) / f"vitrail-resources-{os.getuid()}.json"


def day_path() -> Path:
    """Where today's network baseline lives: outside the runtime folder, since
    a day outlives a reboot."""
    base = os.environ.get("XDG_CACHE_HOME") or (Path.home() / ".cache")
    return Path(base) / "vitrail" / "netusage.json"


def _load_day(path: Path) -> dict | None:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    return data if isinstance(data, dict) else None


def _store_day(path: Path, data: dict) -> None:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        temporary = path.with_name(path.name + ".tmp")
        temporary.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
        temporary.replace(path)
    except OSError:
        pass


def _load_cache(path: Path, now: float) -> dict | None:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    at = data.get("at") if isinstance(data, dict) else None
    if not isinstance(at, (int, float)) or isinstance(at, bool) or not 0 <= now - at <= CACHE_MAX_AGE:
        return None
    return data


def _store_cache(path: Path, data: dict) -> None:
    try:
        temporary = path.with_name(path.name + ".tmp")
        temporary.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
        temporary.replace(path)
    except OSError:
        pass


def tick(
    with_top: bool = False,
    *,
    cache: Path | None = None,
    day_file: Path | None = None,
    clock: Callable[[], float] = time.time,
    proc: Path = PROC,
    thermal: Path = THERMAL,
    hwmon: Path = HWMON,
    drm: Path = DRM,
    sys_cpu: Path | None = None,
    sys_net: Path | None = None,
    disk: str = "/",
    usage: DiskUsage = shutil.disk_usage,
    page_size: int | None = None,
    skip: tuple[int, ...] | None = None,
    lspci_runner: Callable[[list[str]], str] | None = None,
    ip_probe: Callable[[], str | None] | None = None,
) -> dict:
    """One shared-sampler reading against the last one in the cache.

    `network` is the counters, `rate` bytes per second (None on the first
    tick), `today` the bytes since local midnight, `top` the busiest processes
    when asked (cpu None until a tick has seen them twice). Never raises: a
    missing source is None or zeros.
    """
    path = cache or cache_path()
    now = clock()
    previous = _load_cache(path, now)
    seconds = now - previous["at"] if previous else 0.0
    cached_gpu_name = previous.get("gpuName") if isinstance(previous, dict) else None
    data = state(
        previous,
        proc=proc,
        thermal=thermal,
        hwmon=hwmon,
        drm=drm,
        sys_cpu=sys_cpu,
        sys_net=sys_net,
        disk=disk,
        usage=usage,
        lspci_runner=lspci_runner,
        ip_probe=ip_probe,
        cached_gpu_name=cached_gpu_name,
    )
    ticks = data.pop("cpuTicks")
    data["at"] = round(now, 3)
    data["rate"] = network_rate(previous.get("network") if previous else None, data["network"], seconds)
    baseline_file = day_file or day_path()
    day = time.strftime("%Y-%m-%d", time.localtime(now))
    baseline, data["today"] = today(_load_day(baseline_file), data["network"], day)
    _store_day(baseline_file, baseline)
    saved = {
        "at": now,
        "cpuTicks": ticks,
        "network": data["network"],
        "gpuName": data["hardware"]["gpu"]["name"],
    }
    if with_top:
        current = read_processes(proc, page_size)
        before = previous.get("procs") if previous else None
        elapsed = (
            ticks["total"] - previous["cpuTicks"]["total"] if previous and previous.get("cpuTicks") and ticks else 0
        )
        data["top"] = top(
            current,
            before,
            elapsed,
            cpu_count(_read(proc / "stat")),
            data["memory"]["total"],
            skip=(os.getpid(),) if skip is None else skip,
        )
        saved["procs"] = {str(pid): item["ticks"] for pid, item in current.items()}
    _store_cache(path, saved)
    return data


def state(
    previous: dict | None = None,
    *,
    proc: Path = PROC,
    thermal: Path = THERMAL,
    hwmon: Path = HWMON,
    drm: Path = DRM,
    sys_cpu: Path | None = None,
    sys_net: Path | None = None,
    disk: str = "/",
    usage: DiskUsage = shutil.disk_usage,
    lspci_runner: Callable[[list[str]], str] | None = None,
    ip_probe: Callable[[], str | None] | None = None,
    cached_gpu_name: str | None = None,
) -> dict:
    """The machine's state. `previous` is the last state (or its `cpuTicks`),
    so the CPU can be a percentage; without it the first reading has none."""
    ticks = cpu_times(_read(proc / "stat"))
    before = previous.get("cpuTicks") if isinstance(previous, dict) else previous
    temps = hwmon_temperatures(hwmon)
    cpu_temp = temps["cpu"] if temps["cpu"] is not None else temperature(thermal)
    meminfo_text = _read(proc / "meminfo")
    cpu_root = sys_cpu if sys_cpu is not None else (proc / "_no_sys_cpu" if proc != PROC else SYS_CPU)
    net_root = sys_net if sys_net is not None else (proc / "_no_sys_net" if proc != PROC else SYS_NET)
    max_freq_khz = _read(cpu_root / "cpu0" / "cpufreq" / "cpuinfo_max_freq")
    cur_freq_khz = _read(cpu_root / "cpu0" / "cpufreq" / "scaling_cur_freq")
    allow_lspci = drm == DRM or lspci_runner is not None
    allow_socket = proc == PROC or ip_probe is not None
    return {
        "cpu": cpu_percent(before, ticks),
        "cpuTicks": ticks,
        "memory": parse_meminfo(meminfo_text),
        "temperature": cpu_temp,
        "cpuTemperature": cpu_temp,
        "ramTemperature": temps["ram"],
        "gpu": gpu_percent(drm),
        "gpuTemperature": temps["gpu"],
        "network": parse_network(_read(proc / "net" / "dev")),
        "disk": parse_disk(usage, disk),
        "hardware": {
            "cpu": parse_cpu_info(_read(proc / "cpuinfo"), max_freq_khz, cur_freq_khz),
            "memory": parse_memory_specs(meminfo_text),
            "gpu": read_gpu_info(
                drm,
                lspci_runner=lspci_runner,
                cached_name=cached_gpu_name,
                allow_lspci=allow_lspci,
            ),
            "network": read_network_info(
                proc,
                net_root,
                ip_probe=ip_probe,
                allow_socket=allow_socket,
            ),
        },
    }


def sample(seconds: float = SAMPLE_SECONDS, **kwargs) -> dict:
    """Two readings with a pause between: a one-shot command still gives a CPU
    percentage instead of the first reading's None."""
    first = state(**kwargs)
    time.sleep(seconds)
    return state(first, **kwargs)


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if args == ["state"]:
        print(json.dumps(sample(), separators=(",", ":")))
        return 0
    if args[:2] == ["state", "--tick"] and args[2:] in ([], ["--top"]):
        print(json.dumps(tick(args[2:] == ["--top"]), separators=(",", ":")))
        return 0
    if len(args) in (2, 3) and args[0] == "kill" and args[2:] in ([], ["--force"]) and args[1].isdigit():
        result = kill(int(args[1]), args[2:] == ["--force"])
        print(json.dumps(result, separators=(",", ":")))
        return 0 if result.get("ok") else 1
    print("usage: resources state [--tick [--top]] | resources kill PID [--force]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
