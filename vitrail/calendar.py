"""Calendar sync backend: pure-Python RFC 5545 (.ics) parser and cache.

    python3 -m vitrail.calendar state
    python3 -m vitrail.calendar sync

Reads `calendarSources`, `calendarLocalAuto` and `calendarInterval` from Vitrail
preferences, fetches configured remote/local `.ics` feeds plus optional local
Evolution/Khal/Vitrail `.ics` files, expands recurring events, and writes an
atomic `0o600` cache at `~/.cache/vitrail/calendar.json`.
"""

from __future__ import annotations

import datetime as dt
import hashlib
import http.client
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from collections.abc import Callable
from pathlib import Path
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from vitrail import prefs

CACHE_FILE = "calendar.json"
DEFAULT_INTERVAL_MINUTES = 30
TIMEOUT = 8
MAX_ICS_BYTES = 2 * 1024 * 1024
MAX_LOCAL_FILES = 64
MAX_OCCURRENCES = 400
MAX_RRULE_STEPS = 50000
WINDOW_PAST_DAYS = 35
WINDOW_FUTURE_DAYS = 180

VALID_COLORS = ("primary", "info", "warning", "error", "success")
LOCAL_CALENDAR_DIRS = (
    ".local/share/evolution/calendar",
    ".cache/evolution/calendar",
    ".calendars",
    ".local/share/khal",
    ".local/share/vitrail/calendars",
)
WEEKDAY_MAP = {"MO": 0, "TU": 1, "WE": 2, "TH": 3, "FR": 4, "SA": 5, "SU": 6}
_ESCAPE_RE = re.compile(r"\\([\\,;nN])")
_BYDAY_RE = re.compile(r"^([+-]?\d+)?(MO|TU|WE|TH|FR|SA|SU)$")

Fetcher = Callable[[str], str]


def cache_file(cache_path: Path | None = None) -> Path:
    """Return the cache file path, respecting XDG_CACHE_HOME by default."""
    if cache_path is not None:
        return cache_path if cache_path.suffix == ".json" else cache_path / CACHE_FILE
    base = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "vitrail"
    return base / CACHE_FILE


def http_get(url: str) -> str:
    """Fetch a remote `.ics` document; raises OSError on network/HTTP failure."""
    request = urllib.request.Request(
        url,
        headers={
            "User-Agent": "vitrail",
            "Accept": "text/calendar, text/plain;q=0.9, */*;q=0.5",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=TIMEOUT) as answer:
            return answer.read(MAX_ICS_BYTES).decode("utf-8", "replace")
    except (http.client.HTTPException, urllib.error.URLError) as error:
        raise OSError(str(error)) from error


def normalize_feed_url(url: str) -> str:
    """Normalize `webcal://` / `webcals://` URLs to `https://`."""
    text = str(url or "").strip()
    lower = text.lower()
    if lower.startswith("webcals://"):
        return "https://" + text[10:]
    if lower.startswith("webcal://"):
        return "https://" + text[9:]
    return text


def _local_timezone(local_tz: dt.tzinfo | str | None = None) -> dt.tzinfo:
    if isinstance(local_tz, dt.tzinfo):
        return local_tz
    if isinstance(local_tz, str) and local_tz.strip():
        try:
            return ZoneInfo(local_tz.strip())
        except ZoneInfoNotFoundError:
            pass
    return dt.datetime.now().astimezone().tzinfo or dt.timezone.utc


def _resolve_tzid(tzid: str | None, fallback: dt.tzinfo) -> dt.tzinfo:
    if not tzid:
        return fallback
    cleaned = tzid.strip().strip('"')
    if not cleaned:
        return fallback
    try:
        return ZoneInfo(cleaned)
    except ZoneInfoNotFoundError:
        return fallback


def _unescape_text(value: str) -> str:
    def _sub(match: re.Match[str]) -> str:
        token = match.group(1)
        if token == "\\":
            return "\\"
        if token in ("n", "N"):
            return " "
        return token

    return _ESCAPE_RE.sub(_sub, value)


def _split_prop_line(line: str) -> tuple[str, dict[str, str], str] | None:
    """Split an unfolded RFC 5545 property line into (NAME, PARAMS, VALUE)."""
    in_quotes = False
    colon_idx = -1
    for idx, ch in enumerate(line):
        if ch == '"':
            in_quotes = not in_quotes
        elif ch == ":" and not in_quotes:
            colon_idx = idx
            break
    if colon_idx <= 0:
        return None
    left = line[:colon_idx]
    value = line[colon_idx + 1 :]

    parts: list[str] = []
    start = 0
    in_quotes = False
    for idx, ch in enumerate(left):
        if ch == '"':
            in_quotes = not in_quotes
        elif ch == ";" and not in_quotes:
            parts.append(left[start:idx])
            start = idx + 1
    parts.append(left[start:])

    name = parts[0].strip().upper()
    if not name:
        return None
    params: dict[str, str] = {}
    for raw_param in parts[1:]:
        if "=" not in raw_param:
            continue
        k, _, v = raw_param.partition("=")
        k = k.strip().upper()
        v = v.strip()
        if len(v) >= 2 and v[0] == '"' and v[-1] == '"':
            v = v[1:-1]
        params[k] = v
    return name, params, value


def _parse_ics_datetime(
    raw: str, params: dict[str, str], local_tz: dt.tzinfo
) -> tuple[dt.date | dt.datetime, bool] | None:
    """Parse an RFC 5545 DATE or DATE-TIME value into (value, is_all_day)."""
    text = raw.strip()
    if not text:
        return None
    is_date = params.get("VALUE", "").upper() == "DATE" or (len(text) == 8 and text.isdigit())
    if is_date:
        digits = text[:8]
        if len(digits) != 8 or not digits.isdigit():
            return None
        try:
            return dt.date(int(digits[0:4]), int(digits[4:6]), int(digits[6:8])), True
        except ValueError:
            return None

    is_utc = text.endswith("Z") or text.endswith("z")
    core = text[:-1] if is_utc else text
    if "T" not in core:
        return None
    date_part, _, time_part = core.partition("T")
    if len(date_part) != 8 or not date_part.isdigit() or len(time_part) < 4 or not time_part[:4].isdigit():
        return None
    hour = int(time_part[0:2])
    minute = int(time_part[2:4])
    second = int(time_part[4:6]) if len(time_part) >= 6 and time_part[4:6].isdigit() else 0
    try:
        naive = dt.datetime(int(date_part[0:4]), int(date_part[4:6]), int(date_part[6:8]), hour, minute, second)
    except ValueError:
        return None

    if is_utc:
        return naive.replace(tzinfo=dt.timezone.utc), False
    tz = _resolve_tzid(params.get("TZID"), local_tz)
    return naive.replace(tzinfo=tz), False


def _parse_duration(raw: str) -> dt.timedelta | None:
    match = re.fullmatch(
        r"([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?",
        raw.strip().upper(),
    )
    if not match:
        return None
    sign = -1 if match.group(1) == "-" else 1
    weeks = int(match.group(2) or 0)
    days = int(match.group(3) or 0)
    hours = int(match.group(4) or 0)
    minutes = int(match.group(5) or 0)
    seconds = int(match.group(6) or 0)
    return sign * dt.timedelta(weeks=weeks, days=days, hours=hours, minutes=minutes, seconds=seconds)


def _parse_byday(raw: str) -> list[tuple[int | None, int]]:
    out: list[tuple[int | None, int]] = []
    for token in raw.split(","):
        token = token.strip().upper()
        if not token:
            continue
        match = _BYDAY_RE.fullmatch(token)
        if not match:
            continue
        ordinal = int(match.group(1)) if match.group(1) else None
        out.append((ordinal, WEEKDAY_MAP[match.group(2)]))
    return out


def _month_byday_dates(year: int, month: int, byday: list[tuple[int | None, int]]) -> list[dt.date]:
    days_in_month: list[dt.date] = []
    cur = dt.date(year, month, 1)
    while cur.month == month:
        days_in_month.append(cur)
        cur += dt.timedelta(days=1)

    matched: set[dt.date] = set()
    for ordinal, wd in byday:
        wd_dates = [d for d in days_in_month if d.weekday() == wd]
        if not wd_dates:
            continue
        if ordinal is None:
            matched.update(wd_dates)
        elif ordinal > 0 and ordinal <= len(wd_dates):
            matched.add(wd_dates[ordinal - 1])
        elif ordinal < 0 and abs(ordinal) <= len(wd_dates):
            matched.add(wd_dates[ordinal])
    return sorted(matched)


def _parse_until(raw: str | None, local_tz: dt.tzinfo) -> tuple[dt.date | None, dt.datetime | None]:
    if not raw:
        return None, None
    parsed = _parse_ics_datetime(raw, {}, local_tz)
    if not parsed:
        return None, None
    val, is_all_day = parsed
    if is_all_day:
        assert isinstance(val, dt.date)
        return val, dt.datetime.combine(val, dt.time(23, 59, 59), tzinfo=local_tz)
    assert isinstance(val, dt.datetime)
    local_val = val.astimezone(local_tz)
    return local_val.date(), local_val


def _expand_rrule_dates(
    start_val: dt.date | dt.datetime,
    is_all_day: bool,
    rrule_str: str,
    window_start: dt.date,
    window_end: dt.date,
    local_tz: dt.tzinfo,
) -> list[dt.date]:
    """Generate occurrence dates for an event within [window_start, window_end]."""
    if is_all_day:
        assert isinstance(start_val, dt.date)
        start_date = start_val
        start_time = dt.time(0, 0)
        orig_tz = local_tz
    else:
        assert isinstance(start_val, dt.datetime)
        local_start = start_val.astimezone(local_tz)
        start_date = local_start.date()
        start_time = start_val.time()
        orig_tz = start_val.tzinfo or local_tz

    if not rrule_str.strip():
        return [start_date] if window_start <= start_date <= window_end else []

    rules: dict[str, str] = {}
    for item in rrule_str.split(";"):
        if "=" in item:
            k, _, v = item.partition("=")
            rules[k.strip().upper()] = v.strip().upper()

    freq = rules.get("FREQ", "")
    if freq not in ("DAILY", "WEEKLY", "MONTHLY", "YEARLY"):
        return [start_date] if window_start <= start_date <= window_end else []

    try:
        interval = max(1, int(rules.get("INTERVAL", "1")))
    except ValueError:
        interval = 1

    count: int | None = None
    if "COUNT" in rules:
        try:
            count = max(0, int(rules["COUNT"]))
        except ValueError:
            count = None
        if count == 0:
            return []

    until_date, until_dt = _parse_until(rules.get("UNTIL"), local_tz)
    byday = _parse_byday(rules.get("BYDAY", ""))
    bymonth: int | None = None
    if "BYMONTH" in rules and rules["BYMONTH"].isdigit():
        month_num = int(rules["BYMONTH"])
        if 1 <= month_num <= 12:
            bymonth = month_num

    def _within_until(cand_date: dt.date) -> bool:
        if until_dt is None:
            return True
        if is_all_day:
            assert until_date is not None
            return cand_date <= until_date
        cand_dt = dt.datetime.combine(cand_date, start_time, tzinfo=orig_tz).astimezone(local_tz)
        return cand_dt <= until_dt

    results: list[dt.date] = []
    generated = 0
    steps = 0

    def _accept(cand: dt.date) -> bool:
        """Record candidate; returns False when iteration should terminate."""
        nonlocal generated
        if cand > window_end or not _within_until(cand):
            return False
        generated += 1
        if cand >= window_start:
            results.append(cand)
        if len(results) >= MAX_OCCURRENCES:
            return False
        if count is not None and generated >= count:
            return False
        return True

    if freq == "DAILY":
        allowed_wd = {wd for _ord, wd in byday} if byday else None
        if count is None and allowed_wd is None and start_date < window_start:
            skip = (window_start - start_date).days // interval
            cur = start_date + dt.timedelta(days=skip * interval)
        else:
            cur = start_date
        while cur <= window_end and steps < MAX_RRULE_STEPS:
            steps += 1
            if not _within_until(cur):
                break
            if allowed_wd is None or cur.weekday() in allowed_wd:
                if not _accept(cur):
                    break
            cur += dt.timedelta(days=interval)

    elif freq == "WEEKLY":
        start_week_mon = start_date - dt.timedelta(days=start_date.weekday())
        target_days = sorted({wd for _ord, wd in byday}) if byday else [start_date.weekday()]
        if count is None and start_week_mon < window_start:
            weeks_diff = (window_start - start_week_mon).days // 7
            skip = max(0, weeks_diff // interval - 1)
            week_mon = start_week_mon + dt.timedelta(weeks=skip * interval)
        else:
            week_mon = start_week_mon
        while week_mon <= window_end and steps < MAX_RRULE_STEPS:
            steps += 1
            done = False
            for wd in target_days:
                cand = week_mon + dt.timedelta(days=wd)
                if cand < start_date:
                    continue
                if not _accept(cand):
                    done = True
                    break
            if done:
                break
            week_mon += dt.timedelta(weeks=interval)

    elif freq == "MONTHLY":
        start_ym = start_date.year * 12 + (start_date.month - 1)
        if count is None and start_date < window_start:
            win_ym = window_start.year * 12 + (window_start.month - 1)
            skip = max(0, (win_ym - start_ym) // interval)
            ym = start_ym + skip * interval
        else:
            ym = start_ym
        while steps < MAX_RRULE_STEPS:
            steps += 1
            y, m0 = divmod(ym, 12)
            m = m0 + 1
            if dt.date(y, m, 1) > window_end:
                break
            if byday:
                cands = _month_byday_dates(y, m, byday)
            else:
                try:
                    cands = [dt.date(y, m, start_date.day)]
                except ValueError:
                    cands = []
            done = False
            for cand in cands:
                if cand < start_date:
                    continue
                if not _accept(cand):
                    done = True
                    break
            if done:
                break
            ym += interval

    elif freq == "YEARLY":
        target_month = bymonth or start_date.month
        if count is None and start_date.year < window_start.year:
            skip = max(0, (window_start.year - start_date.year) // interval)
            y = start_date.year + skip * interval
        else:
            y = start_date.year
        while y <= window_end.year and steps < MAX_RRULE_STEPS:
            steps += 1
            if byday:
                cands = _month_byday_dates(y, target_month, byday)
            else:
                try:
                    cands = [dt.date(y, target_month, start_date.day)]
                except ValueError:
                    cands = []
            done = False
            for cand in cands:
                if cand < start_date:
                    continue
                if not _accept(cand):
                    done = True
                    break
            if done:
                break
            y += interval

    return results


def _normalize_window_date(value: dt.date | dt.datetime) -> dt.date:
    return value.date() if isinstance(value, dt.datetime) else value


def parse_ics(
    text: str,
    *,
    source_id: str = "default",
    source_name: str = "Calendar",
    color: str = "primary",
    window_start: dt.date | dt.datetime,
    window_end: dt.date | dt.datetime,
    local_tz: dt.tzinfo | str | None = None,
) -> list[dict]:
    """Parse an RFC 5545 `.ics` document into sorted, deduplicated event dicts."""
    tz = _local_timezone(local_tz)
    win_start = _normalize_window_date(window_start)
    win_end = _normalize_window_date(window_end)
    safe_color = color if color in VALID_COLORS else "primary"

    unfolded = re.sub(r"\r?\n[ \t]", "", text or "")
    lines = re.split(r"\r?\n", unfolded)

    stack: list[str] = []
    current: dict | None = None
    raw_events: list[dict] = []

    for line in lines:
        if not line:
            continue
        parsed_line = _split_prop_line(line)
        if parsed_line is None:
            continue
        name, params, value = parsed_line
        if name == "BEGIN":
            comp = value.strip().upper()
            stack.append(comp)
            if comp == "VEVENT" and len(stack) >= 1 and stack[-1] == "VEVENT":
                current = {
                    "uid": "",
                    "summary": "",
                    "location": "",
                    "status": "",
                    "dtstart": None,
                    "dtend": None,
                    "duration": "",
                    "rrule": "",
                    "exdates": [],
                }
            continue
        if name == "END":
            comp = value.strip().upper()
            if stack and stack[-1] == comp:
                if comp == "VEVENT" and current is not None:
                    raw_events.append(current)
                    current = None
                stack.pop()
            continue

        if current is None or not stack or stack[-1] != "VEVENT":
            continue

        if name == "UID":
            current["uid"] = value.strip()
        elif name == "SUMMARY":
            current["summary"] = _unescape_text(value).strip()
        elif name == "LOCATION":
            current["location"] = _unescape_text(value).strip()
        elif name == "STATUS":
            current["status"] = value.strip().upper()
        elif name == "DTSTART":
            current["dtstart"] = _parse_ics_datetime(value, params, tz)
        elif name == "DTEND":
            current["dtend"] = _parse_ics_datetime(value, params, tz)
        elif name == "DURATION":
            current["duration"] = value.strip()
        elif name == "RRULE":
            current["rrule"] = value.strip()
        elif name == "EXDATE":
            for item in value.split(","):
                ex = _parse_ics_datetime(item, params, tz)
                if ex is not None:
                    current["exdates"].append(ex)

    emitted: list[dict] = []
    seen: set[tuple[str, str, str, str]] = set()

    for ev in raw_events:
        if ev["status"] == "CANCELLED" or ev["dtstart"] is None:
            continue
        start_val, is_all_day = ev["dtstart"]

        ex_dates: set[dt.date] = set()
        ex_datetimes: set[dt.datetime] = set()
        for ex_val, ex_all_day in ev["exdates"]:
            if ex_all_day:
                assert isinstance(ex_val, dt.date)
                ex_dates.add(ex_val)
            else:
                assert isinstance(ex_val, dt.datetime)
                ex_datetimes.add(ex_val.astimezone(tz))

        # Compute duration / span
        span_days = 1
        end_time_str = ""
        timed_duration: dt.timedelta | None = None
        if ev["dtend"] is not None:
            end_val, end_all_day = ev["dtend"]
            if is_all_day and end_all_day:
                assert isinstance(start_val, dt.date) and isinstance(end_val, dt.date)
                span_days = max(1, (end_val - start_val).days)
            elif not is_all_day and not end_all_day:
                assert isinstance(start_val, dt.datetime) and isinstance(end_val, dt.datetime)
                timed_duration = end_val.astimezone(tz) - start_val.astimezone(tz)
        elif ev["duration"]:
            delta = _parse_duration(ev["duration"])
            if delta is not None:
                if is_all_day:
                    span_days = max(1, delta.days)
                else:
                    timed_duration = delta

        # For multi-day non-recurring all-day events starting before window_start,
        # step window_start back by span_days so trailing days inside the window appear.
        effective_start = win_start - dt.timedelta(days=span_days - 1) if (is_all_day and span_days > 1) else win_start
        occ_dates = _expand_rrule_dates(start_val, is_all_day, ev["rrule"], effective_start, win_end, tz)

        count_for_event = 0
        for occ_date in occ_dates:
            if count_for_event >= MAX_OCCURRENCES:
                break
            if occ_date in ex_dates:
                continue

            if is_all_day:
                for offset in range(span_days):
                    day = occ_date + dt.timedelta(days=offset)
                    if day < win_start or day > win_end or day in ex_dates:
                        continue
                    date_str = day.isoformat()
                    dedup_key = (date_str, "", ev["summary"], source_id)
                    if dedup_key in seen:
                        continue
                    seen.add(dedup_key)
                    ev_id = hashlib.sha1(
                        f"{source_id}|{ev['uid']}|{date_str}||{ev['summary']}".encode("utf-8")
                    ).hexdigest()[:16]
                    emitted.append(
                        {
                            "id": ev_id,
                            "title": ev["summary"],
                            "date": date_str,
                            "startTime": "",
                            "endTime": "",
                            "allDay": True,
                            "location": ev["location"],
                            "sourceId": source_id,
                            "sourceName": source_name,
                            "color": safe_color,
                        }
                    )
                    count_for_event += 1
                    if count_for_event >= MAX_OCCURRENCES:
                        break
            else:
                assert isinstance(start_val, dt.datetime)
                orig_tz = start_val.tzinfo or tz
                occ_dt = dt.datetime.combine(occ_date, start_val.time(), tzinfo=orig_tz).astimezone(tz)
                if occ_dt in ex_datetimes:
                    continue
                local_date = occ_dt.date()
                if local_date < win_start or local_date > win_end:
                    continue
                date_str = local_date.isoformat()
                start_str = occ_dt.strftime("%H:%M")
                if timed_duration is not None:
                    end_time_str = (occ_dt + timed_duration).strftime("%H:%M")
                else:
                    end_time_str = ""
                dedup_key = (date_str, start_str, ev["summary"], source_id)
                if dedup_key in seen:
                    continue
                seen.add(dedup_key)
                ev_id = hashlib.sha1(
                    f"{source_id}|{ev['uid']}|{date_str}|{start_str}|{ev['summary']}".encode("utf-8")
                ).hexdigest()[:16]
                emitted.append(
                    {
                        "id": ev_id,
                        "title": ev["summary"],
                        "date": date_str,
                        "startTime": start_str,
                        "endTime": end_time_str,
                        "allDay": False,
                        "location": ev["location"],
                        "sourceId": source_id,
                        "sourceName": source_name,
                        "color": safe_color,
                    }
                )
                count_for_event += 1

    emitted.sort(key=lambda item: (item["date"], not item["allDay"], item["startTime"], item["title"]))
    return emitted


def _is_readable_ics(path: Path) -> bool:
    try:
        if not path.is_file() or not os.access(path, os.R_OK):
            return False
        return path.stat().st_size <= MAX_ICS_BYTES
    except OSError:
        return False


def discover_local_ics(home: Path | None = None) -> list[Path]:
    """Auto-discover readable local `.ics` files (max 64 files, max 2 MB each)."""
    base = home if home is not None else Path.home()
    discovered: list[Path] = []
    seen: set[Path] = set()
    for rel in LOCAL_CALENDAR_DIRS:
        root = base / rel
        if not root.is_dir():
            continue
        try:
            candidates = sorted(root.rglob("*.ics"))
        except OSError:
            continue
        for candidate in candidates:
            if len(discovered) >= MAX_LOCAL_FILES:
                return discovered
            try:
                resolved = candidate.resolve()
            except OSError:
                continue
            if resolved in seen or not _is_readable_ics(candidate):
                continue
            seen.add(resolved)
            discovered.append(candidate)
    return discovered


def _parse_sources_pref(raw: str) -> list[dict]:
    try:
        data = json.loads(raw or "[]")
    except ValueError:
        return []
    if not isinstance(data, list):
        return []
    out: list[dict] = []
    for idx, entry in enumerate(data):
        if not isinstance(entry, dict):
            continue
        url = str(entry.get("url") or "").strip()
        if not url:
            continue
        color = str(entry.get("color") or "primary")
        if color not in VALID_COLORS:
            color = "primary"
        src_id = str(entry.get("id") or f"src-{idx}")
        name = str(entry.get("name") or "").strip() or url
        enabled = entry.get("enabled") is not False
        out.append({"id": src_id, "name": name, "url": url, "color": color, "enabled": enabled})
    return out


def _read_local_path(target: Path) -> list[str]:
    if target.is_file():
        if not _is_readable_ics(target):
            raise OSError(f"unreadable or oversized file: {target}")
        return [target.read_text(encoding="utf-8", errors="replace")]
    if target.is_dir():
        texts: list[str] = []
        for candidate in sorted(target.rglob("*.ics")):
            if len(texts) >= MAX_LOCAL_FILES:
                break
            if _is_readable_ics(candidate):
                try:
                    texts.append(candidate.read_text(encoding="utf-8", errors="replace"))
                except OSError:
                    continue
        return texts
    raise OSError(f"path not found: {target}")


def _resolve_local_url(url: str, home: Path | None) -> Path | None:
    if url.startswith("~/"):
        base = home if home is not None else Path.home()
        return base / url[2:]
    if url.startswith("/"):
        return Path(url)
    if url.lower().startswith("file://"):
        return Path(url[7:])
    return None


def _now_pair(now: float | int | dt.datetime | None) -> tuple[float, dt.datetime]:
    if now is None:
        ts = time.time()
        return ts, dt.datetime.fromtimestamp(ts).astimezone()
    if isinstance(now, dt.datetime):
        aware = now if now.tzinfo is not None else now.replace(tzinfo=_local_timezone())
        return aware.timestamp(), aware.astimezone()
    ts = float(now)
    return ts, dt.datetime.fromtimestamp(ts).astimezone()


def _sources_hash(sources: list[dict], local_auto: bool) -> str:
    payload = json.dumps({"sources": sources, "localAuto": bool(local_auto)}, sort_keys=True, separators=(",", ":"))
    return hashlib.sha256(payload.encode("utf-8")).hexdigest()


def _load_cache(path: Path) -> dict | None:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    return data if isinstance(data, dict) else None


def _save_cache(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    partial = path.with_name(f".{path.name}.part")
    data = json.dumps(payload, separators=(",", ":"))
    fd = os.open(partial, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    try:
        os.write(fd, data.encode("utf-8"))
    finally:
        os.close(fd)
    os.chmod(partial, 0o600)
    os.replace(partial, path)


def sync_calendars(
    *,
    sources: list[dict],
    local_auto: bool = True,
    cache_path: Path | None = None,
    fetcher: Fetcher | None = None,
    home: Path | None = None,
    now: float | int | dt.datetime | None = None,
) -> dict:
    """Sync configured and optional auto-discovered calendars and persist cache."""
    now_ts, now_dt = _now_pair(now)
    tz = now_dt.tzinfo or _local_timezone()
    win_start = now_dt.date() - dt.timedelta(days=WINDOW_PAST_DAYS)
    win_end = now_dt.date() + dt.timedelta(days=WINDOW_FUTURE_DAYS)
    fetch = fetcher or http_get

    all_events: list[dict] = []
    source_statuses: list[dict] = []
    errors: list[str] = []
    explicit_paths: set[Path] = set()

    for entry in sources:
        if not isinstance(entry, dict) or entry.get("enabled") is False:
            continue
        url = str(entry.get("url") or "").strip()
        if not url:
            continue
        src_id = str(entry.get("id") or hashlib.sha1(url.encode("utf-8")).hexdigest()[:8])
        src_name = str(entry.get("name") or "").strip() or url
        color = str(entry.get("color") or "primary")
        if color not in VALID_COLORS:
            color = "primary"

        local_path = _resolve_local_url(url, home)
        try:
            if local_path is not None:
                try:
                    explicit_paths.add(local_path.resolve())
                except OSError:
                    pass
                docs = _read_local_path(local_path)
            else:
                docs = [fetch(normalize_feed_url(url))]
            src_events: list[dict] = []
            for doc in docs:
                src_events.extend(
                    parse_ics(
                        doc,
                        source_id=src_id,
                        source_name=src_name,
                        color=color,
                        window_start=win_start,
                        window_end=win_end,
                        local_tz=tz,
                    )
                )
            all_events.extend(src_events)
            source_statuses.append(
                {"id": src_id, "name": src_name, "color": color, "ok": True, "count": len(src_events)}
            )
        except (OSError, ValueError, urllib.error.URLError) as exc:
            msg = str(exc)
            errors.append(f"{src_name}: {msg}")
            source_statuses.append(
                {"id": src_id, "name": src_name, "color": color, "ok": False, "count": 0, "error": msg}
            )

    if local_auto:
        for path in discover_local_ics(home=home):
            try:
                resolved = path.resolve()
                if resolved in explicit_paths:
                    continue
                doc = path.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue
            src_id = f"local:{hashlib.sha1(str(path).encode('utf-8')).hexdigest()[:8]}"
            src_name = path.stem
            src_events = parse_ics(
                doc,
                source_id=src_id,
                source_name=src_name,
                color="info",
                window_start=win_start,
                window_end=win_end,
                local_tz=tz,
            )
            all_events.extend(src_events)
            source_statuses.append(
                {"id": src_id, "name": src_name, "color": "info", "ok": True, "count": len(src_events)}
            )

    # Global deduplication & sorting across sources
    seen: set[tuple[str, str, str, str]] = set()
    unique_events: list[dict] = []
    for ev in all_events:
        key = (ev["date"], ev["startTime"], ev["title"], ev["sourceId"])
        if key in seen:
            continue
        seen.add(key)
        unique_events.append(ev)
    unique_events.sort(key=lambda item: (item["date"], not item["allDay"], item["startTime"], item["title"]))

    result: dict = {
        "events": unique_events,
        "sources": source_statuses,
        "updated": int(now_ts),
        "cached": False,
    }
    if errors:
        result["error"] = "; ".join(errors)

    target_cache = cache_file(cache_path)
    _save_cache(
        target_cache,
        {
            "saved_at": now_ts,
            "sources_hash": _sources_hash(sources, local_auto),
            "state": {k: v for k, v in result.items() if k != "cached"},
        },
    )
    return result


def _bool_pref(values: dict[str, str], key: str, default: bool) -> bool:
    raw = values.get(key)
    if raw is None or raw == "":
        return default
    return raw.strip().lower() not in ("false", "0", "no", "off")


def _int_pref(values: dict[str, str], key: str, default: int) -> int:
    raw = values.get(key)
    if raw is None or raw == "":
        return default
    try:
        return max(0, int(str(raw).strip()))
    except ValueError:
        return default


def state(
    *,
    force: bool = False,
    config_dir: Path | None = None,
    cache_path: Path | None = None,
    fetcher: Fetcher | None = None,
    home: Path | None = None,
    now: float | int | dt.datetime | None = None,
) -> dict:
    """Return calendar state from cache if fresh, otherwise sync sources."""
    cfg = config_dir or prefs.config_dir()
    values = prefs.read_prefs(cfg)
    sources = _parse_sources_pref(values.get("calendarSources", "[]"))
    local_auto = _bool_pref(values, "calendarLocalAuto", True)
    interval = _int_pref(values, "calendarInterval", DEFAULT_INTERVAL_MINUTES)

    now_ts, _ = _now_pair(now)
    target_cache = cache_file(cache_path)
    stored = _load_cache(target_cache)
    current_hash = _sources_hash(sources, local_auto)

    if (
        not force
        and interval > 0
        and stored is not None
        and isinstance(stored.get("state"), dict)
        and stored.get("sources_hash") == current_hash
    ):
        saved_at = stored.get("saved_at")
        if isinstance(saved_at, (int, float)):
            age_minutes = (now_ts - float(saved_at)) / 60.0
            if 0 <= age_minutes < interval:
                return {**stored["state"], "cached": True}

    return sync_calendars(
        sources=sources,
        local_auto=local_auto,
        cache_path=target_cache,
        fetcher=fetcher,
        home=home,
        now=now_ts,
    )


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if args == ["state"]:
        data = state()
        print(json.dumps(data, separators=(",", ":")))
        return 0
    if args == ["sync"]:
        data = state(force=True)
        print(json.dumps(data, separators=(",", ":")))
        return 0
    print("usage: calendar state | sync", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
