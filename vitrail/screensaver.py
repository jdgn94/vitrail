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


def _read_baseline(path: Path) -> list[int] | None:
    try:
        doc = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    if isinstance(doc, dict) and isinstance(doc.get("grid"), list):
        grid = doc["grid"]
        if all(isinstance(v, int) for v in grid):
            return grid
    return None


def sample(output: str, *, runtime: Path | None = None, runner: ByteRunner | None = None) -> dict:
    """Samples one monitor at low resolution and compares against its prior baseline."""
    safe = safe_output(output)
    if not safe:
        return {"output": output, "error": "invalid output"}
    folder = runtime or runtime_dir()
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)

    run = runner or run_bytes
    raw = run(["grim", "-o", output, "-s", "0.04", "-t", "ppm", "-"])
    if raw is None:
        return {"output": output, "error": "grim failed"}

    try:
        width, height, rgb = parse_ppm_p6(raw)
        grid = luma_grid(width, height, rgb)
    except ValueError as exc:
        return {"output": output, "error": str(exc)}

    baseline = _baseline_path(folder, safe)
    prev = _read_baseline(baseline)
    changed, ratio = is_visual_change(prev, grid)
    try:
        _write_atomic(baseline, json.dumps({"grid": grid}, separators=(",", ":")).encode("utf-8"))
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


USAGE = "usage: screensaver <sample|snapshot|reset> <output>"


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if len(args) != 2 or args[0] not in ("sample", "snapshot", "reset"):
        print(USAGE, file=sys.stderr)
        return 2
    action, output = args
    if action == "sample":
        result = sample(output)
    elif action == "snapshot":
        result = snapshot(output)
    else:
        result = reset(output)
    print(json.dumps(result, separators=(",", ":")))
    return 0 if "error" not in result else 1


if __name__ == "__main__":
    raise SystemExit(main())
