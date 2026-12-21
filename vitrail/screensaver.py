"""Low-resolution per-monitor static pixel detection and rain-puddle snapshots.

Called on demand by the screensaver controller:

    python3 -m vitrail.screensaver sample <output>
    python3 -m vitrail.screensaver snapshot <output>
    python3 -m vitrail.screensaver reset <output>

No external Python dependencies; uses `grim` for Wayland output capture.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Callable

ByteRunner = Callable[[list[str]], bytes | None]

_WHITESPACE = frozenset(b" \t\r\n\v\f")


def run_bytes(argv: list[str]) -> bytes | None:
    """Runs `argv` and returns raw stdout bytes on exit code 0, else None."""
    try:
        found = subprocess.run(argv, capture_output=True, check=False)
    except OSError:
        return None
    return found.stdout if found.returncode == 0 else None


def runtime_dir() -> Path:
    """Private runtime folder for screensaver baselines and puddle snapshots."""
    base = os.environ.get("XDG_RUNTIME_DIR")
    folder = Path(base) / "vitrail" / "screensaver" if base else Path("/tmp/vitrail-screensaver")
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)
    return folder


def safe_output(name: str) -> str:
    """Sanitizes a monitor output name so it cannot traverse paths."""
    cleaned = re.sub(r"[^A-Za-z0-9_.-]+", "_", (name or "").strip())
    return "" if cleaned in ("", ".", "..") else cleaned


def parse_ppm_p6(data: bytes) -> tuple[int, int, bytes]:
    """Parses a binary P6 PPM image into (width, height, rgb_bytes)."""
    if not isinstance(data, (bytes, bytearray)):
        raise ValueError("PPM data must be bytes")
    raw = bytes(data)
    length = len(raw)
    pos = 0
    tokens: list[bytes] = []

    while len(tokens) < 4:
        while pos < length:
            byte = raw[pos]
            if byte in _WHITESPACE:
                pos += 1
            elif byte == ord("#"):
                nl = raw.find(b"\n", pos)
                pos = length if nl == -1 else nl + 1
            else:
                break
        if pos >= length:
            raise ValueError("incomplete PPM header")
        start = pos
        while pos < length and raw[pos] not in _WHITESPACE and raw[pos] != ord("#"):
            pos += 1
        tokens.append(raw[start:pos])

    if pos >= length or raw[pos] not in _WHITESPACE:
        raise ValueError("missing whitespace after PPM maxval")
    # Netpbm P6 specifies a single whitespace byte between maxval and RGB data.
    pos += 1

    magic, width_raw, height_raw, maxval_raw = tokens
    if magic != b"P6":
        raise ValueError(f"unsupported PPM magic: {magic!r}")
    try:
        width = int(width_raw)
        height = int(height_raw)
        maxval = int(maxval_raw)
    except ValueError as exc:
        raise ValueError("invalid PPM dimensions or maxval") from exc

    if width <= 0 or height <= 0 or not (1 <= maxval <= 255):
        raise ValueError("invalid PPM header bounds")

    rgb = raw[pos:]
    expected = width * height * 3
    if len(rgb) != expected:
        raise ValueError(f"expected {expected} RGB bytes, got {len(rgb)}")
    return width, height, rgb


def luma_grid(width: int, height: int, rgb: bytes, cols: int = 16, rows: int = 9) -> list[int]:
    """Downsamples RGB24 pixels into `cols * rows` average luminance ints (0..255)."""
    if width <= 0 or height <= 0 or cols <= 0 or rows <= 0:
        raise ValueError("dimensions and grid size must be positive")
    if len(rgb) < width * height * 3:
        raise ValueError("RGB buffer shorter than width * height * 3")

    stride = width * 3
    grid: list[int] = []
    for row in range(rows):
        y0 = (row * height) // rows
        y1 = ((row + 1) * height) // rows
        if y1 <= y0:
            y0 = min(y0, height - 1)
            y1 = y0 + 1
        for col in range(cols):
            x0 = (col * width) // cols
            x1 = ((col + 1) * width) // cols
            if x1 <= x0:
                x0 = min(x0, width - 1)
                x1 = x0 + 1
            total = 0.0
            count = 0
            for y in range(y0, y1):
                offset = y * stride + x0 * 3
                for _x in range(x0, x1):
                    r = rgb[offset]
                    g = rgb[offset + 1]
                    b = rgb[offset + 2]
                    total += 0.299 * r + 0.587 * g + 0.114 * b
                    offset += 3
                    count += 1
            grid.append(max(0, min(255, int(total / count))))
    return grid


def diff_ratio(prev: list[int], curr: list[int], cell_threshold: int = 6) -> float:
    """Fraction (0.0..1.0) of grid cells differing by more than `cell_threshold`."""
    if not prev or not curr or len(prev) != len(curr):
        return 1.0
    changed = sum(1 for a, b in zip(prev, curr) if abs(a - b) > cell_threshold)
    return changed / len(curr)


def is_visual_change(
    prev: list[int] | None,
    curr: list[int],
    cell_threshold: int = 6,
    ratio_threshold: float = 0.03,
) -> tuple[bool, float]:
    """Detects meaningful visual change while ignoring tiny blinking cursors/clocks."""
    if prev is None:
        return False, 0.0
    ratio = diff_ratio(prev, curr, cell_threshold)
    return ratio >= ratio_threshold, round(ratio, 4)


def diff_ratio_masked(prev: list[int], curr: list[int], mask: list[bool], cell_threshold: int = 6) -> float:
    """Fraction of `True`-masked grid cells differing by more than `cell_threshold`."""
    if len(prev) != len(curr) or len(mask) != len(curr):
        return 1.0
    active = sum(1 for m in mask if m)
    if active == 0:
        return 0.0
    changed = sum(1 for a, b, m in zip(prev, curr, mask) if m and abs(a - b) > cell_threshold)
    return changed / active


def normalize_window_regions(
    monitors: list[dict],
    clients: list[dict],
    output: str,
    inset: float = 0.015,
) -> list[tuple[float, float, float, float]]:
    """Normalizes visible client window rects on `output`'s active workspace to `[0..1]`."""
    mon = next((m for m in monitors if isinstance(m, dict) and m.get("name") == output), None)
    if mon is None:
        return []

    scale = float(mon.get("scale") or 1.0)
    if scale <= 0:
        scale = 1.0
    transform = int(mon.get("transform") or 0)
    raw_w, raw_h = float(mon.get("width") or 0), float(mon.get("height") or 0)
    if transform in (1, 3, 5, 7):
        raw_w, raw_h = raw_h, raw_w
    mw, mh = raw_w / scale, raw_h / scale
    if mw <= 0 or mh <= 0:
        return []

    mx, my = float(mon.get("x") or 0), float(mon.get("y") or 0)
    active_ws = (mon.get("activeWorkspace") or {}).get("id")
    if active_ws is None:
        return []

    regions: list[tuple[float, float, float, float]] = []
    for client in clients:
        if not isinstance(client, dict):
            continue
        if client.get("mapped") is False or client.get("hidden") is True:
            continue
        if (client.get("workspace") or {}).get("id") != active_ws:
            continue
        at = client.get("at")
        size = client.get("size")
        if not isinstance(at, (list, tuple)) or not isinstance(size, (list, tuple)):
            continue
        if len(at) < 2 or len(size) < 2:
            continue
        cx, cy = float(at[0]), float(at[1])
        cw, ch = float(size[0]), float(size[1])
        if cw <= 0 or ch <= 0:
            continue

        x0 = max(0.0, min(1.0, (cx - mx) / mw))
        y0 = max(0.0, min(1.0, (cy - my) / mh))
        x1 = max(0.0, min(1.0, (cx + cw - mx) / mw))
        y1 = max(0.0, min(1.0, (cy + ch - my) / mh))
        if x1 <= x0 or y1 <= y0:
            continue
        if inset > 0 and (x1 - x0) > inset * 3 and (y1 - y0) > inset * 3:
            x0 += inset
            x1 -= inset
            y0 += inset
            y1 -= inset
        regions.append((round(x0, 4), round(y0, 4), round(x1, 4), round(y1, 4)))

    regions.sort()
    return regions


def layout_signature(regions: list[tuple[float, float, float, float]]) -> str:
    """Deterministic 2-decimal signature of window regions (ignores 1px jitter)."""
    parts: list[str] = []
    for x0, y0, x1, y1 in sorted(regions):
        vals = [0.0 if round(float(v), 2) == 0.0 else round(float(v), 2) for v in (x0, y0, x1, y1)]
        parts.append(f"{vals[0]:.2f},{vals[1]:.2f},{vals[2]:.2f},{vals[3]:.2f}")
    return ";".join(parts)


def mask_for_regions(
    regions: list[tuple[float, float, float, float]],
    cols: int = 16,
    rows: int = 9,
) -> list[bool]:
    """Boolean `cols * rows` mask covering cells inside `regions` (and each window center)."""
    mask = [False] * (max(0, cols) * max(0, rows))
    if cols <= 0 or rows <= 0 or not regions:
        return mask

    for row in range(rows):
        cy = (row + 0.5) / rows
        offset = row * cols
        for col in range(cols):
            cx = (col + 0.5) / cols
            for x0, y0, x1, y1 in regions:
                if x0 <= cx <= x1 and y0 <= cy <= y1:
                    mask[offset + col] = True
                    break

    for x0, y0, x1, y1 in regions:
        if x1 <= x0 or y1 <= y0:
            continue
        mid_x = max(0.0, min(1.0, (x0 + x1) * 0.5))
        mid_y = max(0.0, min(1.0, (y0 + y1) * 0.5))
        cc = min(cols - 1, max(0, int(mid_x * cols)))
        rr = min(rows - 1, max(0, int(mid_y * rows)))
        mask[rr * cols + cc] = True
    return mask


def query_window_regions(output: str, runner: ByteRunner) -> list[tuple[float, float, float, float]] | None:
    """Queries Hyprland for visible window regions on `output`, or None on failure."""
    mon_raw = runner(["hyprctl", "-j", "monitors"])
    cli_raw = runner(["hyprctl", "-j", "clients"])
    if mon_raw is None or cli_raw is None:
        return None
    try:
        monitors = json.loads(mon_raw.decode("utf-8"))
        clients = json.loads(cli_raw.decode("utf-8"))
    except (UnicodeDecodeError, ValueError):
        return None
    if not isinstance(monitors, list) or not isinstance(clients, list):
        return None
    if not any(isinstance(m, dict) and m.get("name") == output for m in monitors):
        return None
    return normalize_window_regions(monitors, clients, output)


def _baseline_path(folder: Path, safe: str) -> Path:
    return folder / f"{safe}.json"


def _write_atomic(path: Path, data: bytes) -> None:
    tmp = path.with_name(f".{path.name}.part.{os.getpid()}")
    descriptor = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    try:
        with os.fdopen(descriptor, "wb") as handle:
            handle.write(data)
        os.replace(tmp, path)
    except OSError:
        tmp.unlink(missing_ok=True)
        raise


def _read_baseline_state(path: Path) -> tuple[list[int], str | None, int] | None:
    try:
        doc = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    if isinstance(doc, dict) and isinstance(doc.get("grid"), list):
        grid = doc["grid"]
        if all(isinstance(v, int) and not isinstance(v, bool) for v in grid):
            sig = doc["sig"] if isinstance(doc.get("sig"), str) else None
            raw_wins = doc.get("windows")
            windows = raw_wins if isinstance(raw_wins, int) and not isinstance(raw_wins, bool) else 0
            return grid, sig, windows
    return None


def _save_baseline(path: Path, payload: dict) -> None:
    _write_atomic(path, json.dumps(payload, separators=(",", ":")).encode("utf-8"))


def sample(
    output: str,
    *,
    runtime: Path | None = None,
    runner: ByteRunner | None = None,
    auto_regions: bool = False,
    regions: list[tuple[float, float, float, float]] | None = None,
    rebaseline: bool = False,
    cell_threshold: int = 6,
    ratio_threshold: float = 0.03,
) -> dict:
    """Samples one monitor at low resolution and compares against its prior baseline."""
    safe = safe_output(output)
    if not safe:
        return {"output": output, "error": "invalid output"}
    folder = runtime or runtime_dir()
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)

    run = runner or run_bytes
    if auto_regions and regions is None:
        regions = query_window_regions(output, run)

    baseline = _baseline_path(folder, safe)
    prev = _read_baseline_state(baseline)

    # Case A: empty desktop / wallpaper-only monitor — skip grim completely.
    if regions is not None and len(regions) == 0:
        prev_windows = prev[2] if prev is not None else 0
        changed = (not rebaseline) and (prev_windows > 0)
        try:
            _save_baseline(baseline, {"grid": [], "sig": "", "windows": 0})
        except OSError as exc:
            return {"output": output, "error": str(exc)}
        return {"output": output, "changed": changed, "ratio": 0.0, "windows": 0}

    raw = run(["grim", "-o", output, "-s", "0.04", "-t", "ppm", "-"])
    if raw is None:
        return {"output": output, "error": "grim failed"}

    try:
        width, height, rgb = parse_ppm_p6(raw)
        grid = luma_grid(width, height, rgb)
    except ValueError as exc:
        return {"output": output, "error": str(exc)}

    # Case B: monitor has visible open windows — mask out desktop wallpaper gaps.
    if regions is not None:
        sig = layout_signature(regions)
        win_count = len(regions)
        if rebaseline:
            try:
                _save_baseline(baseline, {"grid": grid, "sig": sig, "windows": win_count})
            except OSError as exc:
                return {"output": output, "error": str(exc)}
            return {
                "output": output,
                "changed": False,
                "ratio": 0.0,
                "rebaselined": True,
                "windows": win_count,
            }
        if prev is None:
            changed, ratio = False, 0.0
        elif prev[1] != sig:
            changed, ratio = True, 1.0
        else:
            mask = mask_for_regions(regions)
            ratio = diff_ratio_masked(prev[0], grid, mask, cell_threshold)
            changed = ratio >= ratio_threshold
        try:
            _save_baseline(baseline, {"grid": grid, "sig": sig, "windows": win_count})
        except OSError as exc:
            return {"output": output, "error": str(exc)}
        return {"output": output, "changed": changed, "ratio": round(ratio, 4), "windows": win_count}

    # Case C: legacy full-screen mode.
    prev_grid = prev[0] if prev is not None else None
    if rebaseline:
        changed, ratio = False, 0.0
    else:
        changed, ratio = is_visual_change(prev_grid, grid, cell_threshold, ratio_threshold)
    try:
        _save_baseline(baseline, {"grid": grid})
    except OSError as exc:
        return {"output": output, "error": str(exc)}

    return {"output": output, "changed": changed, "ratio": ratio}


def snapshot(output: str, *, runtime: Path | None = None, runner: ByteRunner | None = None) -> dict:
    """Captures a full-resolution PNG of `output` for the rain-puddle shader."""
    safe = safe_output(output)
    if not safe:
        return {"output": output, "error": "invalid output"}
    folder = runtime or runtime_dir()
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)

    target = folder / f"{safe}-puddle.png"
    part = folder / f".{safe}-puddle.part.png"
    part.unlink(missing_ok=True)

    run = runner or run_bytes
    raw = run(["grim", "-o", output, str(part)])
    if raw is None:
        part.unlink(missing_ok=True)
        return {"output": output, "error": "grim failed"}

    try:
        if not part.is_file():
            if not raw:
                return {"output": output, "error": "snapshot missing"}
            _write_atomic(part, raw)
        os.replace(part, target)
    except OSError as exc:
        part.unlink(missing_ok=True)
        return {"output": output, "error": str(exc)}

    return {"output": output, "path": str(target)}


def reset(output: str, *, runtime: Path | None = None) -> dict:
    """Deletes the saved luma baseline for `output`."""
    safe = safe_output(output)
    if not safe:
        return {"output": output, "error": "invalid output"}
    folder = runtime or runtime_dir()
    _baseline_path(folder, safe).unlink(missing_ok=True)
    return {"output": output, "reset": True}


USAGE = "usage: screensaver <sample|snapshot|reset> <output> [--auto-regions] [--rebaseline] [--cell-threshold N]"


def _parse_sample_flags(flags: list[str]) -> tuple[bool, bool, int] | None:
    auto_regions = False
    rebaseline = False
    cell_threshold = 6
    idx = 0
    while idx < len(flags):
        flag = flags[idx]
        if flag == "--auto-regions":
            auto_regions = True
            idx += 1
        elif flag == "--rebaseline":
            rebaseline = True
            idx += 1
        elif flag == "--cell-threshold":
            if idx + 1 >= len(flags):
                return None
            try:
                cell_threshold = int(flags[idx + 1])
            except ValueError:
                return None
            if cell_threshold < 0:
                return None
            idx += 2
        else:
            return None
    return auto_regions, rebaseline, cell_threshold


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if len(args) < 2 or args[0] not in ("sample", "snapshot", "reset"):
        print(USAGE, file=sys.stderr)
        return 2
    action, output = args[0], args[1]
    if action == "sample":
        parsed = _parse_sample_flags(args[2:])
        if parsed is None:
            print(USAGE, file=sys.stderr)
            return 2
        auto_regions, rebaseline, cell_threshold = parsed
        result = sample(
            output,
            auto_regions=auto_regions,
            rebaseline=rebaseline,
            cell_threshold=cell_threshold,
        )
    else:
        if len(args) != 2:
            print(USAGE, file=sys.stderr)
            return 2
        result = snapshot(output) if action == "snapshot" else reset(output)
    print(json.dumps(result, separators=(",", ":")))
    return 0 if "error" not in result else 1


if __name__ == "__main__":
    raise SystemExit(main())
