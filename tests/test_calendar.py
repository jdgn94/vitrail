"""Unit tests for the pure-Python RFC 5545 calendar sync backend (vitrail/calendar.py)."""

from __future__ import annotations

import datetime as dt
import io
import json
import os
import stat
import tempfile
import unittest
import urllib.error
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch
from zoneinfo import ZoneInfo

from vitrail import calendar, prefs


def _ics(*events: str) -> str:
    body = "\r\n".join(events)
    return f"BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Vitrail//Test//EN\r\n{body}\r\nEND:VCALENDAR\r\n"


class ParseIcsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tz = ZoneInfo("UTC")

    def test_line_unfolding_and_rfc5545_unescaping(self) -> None:
        text = (
            "BEGIN:VCALENDAR\r\n"
            "BEGIN:VEVENT\r\n"
            "UID:fold-1\r\n"
            "DTSTART:20261215T090000Z\r\n"
            "DTEND:20261215T103000Z\r\n"
            "SUMMARY:Design\\, Review\\; Q4\r\n"
            " \\nSync\\\\Plan\n"
            "\tPart 2\r\n"
            "LOCATION:Room 4\\NBuilding A\\, Floor 2\r\n"
            "END:VEVENT\r\n"
            "END:VCALENDAR\r\n"
        )
        events = calendar.parse_ics(
            text,
            source_id="work",
            source_name="Work",
            color="primary",
            window_start=dt.date(2026, 12, 1),
            window_end=dt.date(2026, 12, 31),
            local_tz=self.tz,
        )
        self.assertEqual(len(events), 1)
        ev = events[0]
        self.assertEqual(ev["title"], "Design, Review; Q4 Sync\\PlanPart 2")
        self.assertEqual(ev["location"], "Room 4 Building A, Floor 2")
        self.assertEqual(ev["date"], "2026-12-15")
        self.assertEqual(ev["startTime"], "09:00")
        self.assertEqual(ev["endTime"], "10:30")
        self.assertFalse(ev["allDay"])
        self.assertEqual(ev["sourceId"], "work")
        self.assertEqual(ev["sourceName"], "Work")
        self.assertEqual(ev["color"], "primary")

    def test_all_day_and_multiday_exclusive_dtend(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\nUID:ad-1\r\nDTSTART;VALUE=DATE:20261215\r\nDTEND;VALUE=DATE:20261216\r\nSUMMARY:Single All Day\r\nEND:VEVENT",
            "BEGIN:VEVENT\r\nUID:ad-2\r\nDTSTART:20261220\r\nDTEND:20261222\r\nSUMMARY:Two Day Retreat\r\nEND:VEVENT",
        )
        events = calendar.parse_ics(
            text,
            source_id="personal",
            source_name="Personal",
            color="info",
            window_start=dt.date(2026, 12, 1),
            window_end=dt.date(2026, 12, 31),
            local_tz=self.tz,
        )
        self.assertEqual(
            [(e["date"], e["title"], e["allDay"], e["startTime"], e["endTime"]) for e in events],
            [
                ("2026-12-15", "Single All Day", True, "", ""),
                ("2026-12-20", "Two Day Retreat", True, "", ""),
                ("2026-12-21", "Two Day Retreat", True, "", ""),
            ],
        )

    def test_utc_tzid_and_floating_datetimes(self) -> None:
        madrid = ZoneInfo("Europe/Madrid")  # UTC+1 in December
        text = _ics(
            "BEGIN:VEVENT\r\nUID:tz-utc\r\nDTSTART:20261215T120000Z\r\nDTEND:20261215T130000Z\r\nSUMMARY:UTC Call\r\nEND:VEVENT",
            'BEGIN:VEVENT\r\nUID:tz-ny\r\nDTSTART;TZID="America/New_York":20261215T090000\r\nDTEND;TZID=America/New_York:20261215T100000\r\nSUMMARY:NY Call\r\nEND:VEVENT',
            "BEGIN:VEVENT\r\nUID:tz-float\r\nDTSTART:20261215T080000\r\nSUMMARY:Floating\r\nEND:VEVENT",
            "BEGIN:VEVENT\r\nUID:tz-bad\r\nDTSTART;TZID=Mars/Olympus:20261215T070000\r\nSUMMARY:Fallback TZ\r\nEND:VEVENT",
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="warning",
            window_start=dt.date(2026, 12, 15),
            window_end=dt.date(2026, 12, 15),
            local_tz=madrid,
        )
        by_title = {e["title"]: e for e in events}
        self.assertEqual(by_title["UTC Call"]["startTime"], "13:00")
        self.assertEqual(by_title["UTC Call"]["endTime"], "14:00")
        # 09:00 EST (UTC-5) == 15:00 CET (UTC+1)
        self.assertEqual(by_title["NY Call"]["startTime"], "15:00")
        self.assertEqual(by_title["NY Call"]["endTime"], "16:00")
        self.assertEqual(by_title["Floating"]["startTime"], "08:00")
        self.assertEqual(by_title["Floating"]["endTime"], "")
        self.assertEqual(by_title["Fallback TZ"]["startTime"], "07:00")

    def test_valarm_ignored_and_cancelled_skipped(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\nUID:ev-1\r\nDTSTART:20261215T100000Z\r\nSUMMARY:Real Title\r\n"
            "BEGIN:VALARM\r\nACTION:DISPLAY\r\nSUMMARY:Alarm Title\r\nTRIGGER:-PT15M\r\nEND:VALARM\r\n"
            "END:VEVENT",
            "BEGIN:VEVENT\r\nUID:ev-2\r\nDTSTART:20261215T110000Z\r\nSUMMARY:Cancelled\r\nSTATUS:CANCELLED\r\nEND:VEVENT",
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="primary",
            window_start=dt.date(2026, 12, 1),
            window_end=dt.date(2026, 12, 31),
            local_tz=self.tz,
        )
        self.assertEqual([e["title"] for e in events], ["Real Title"])

    def test_rrule_daily_count_and_exdate(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\n"
            "UID:r-daily\r\n"
            "DTSTART:20261201T090000Z\r\n"
            "DTEND:20261201T093000Z\r\n"
            "RRULE:FREQ=DAILY;INTERVAL=2;COUNT=4\r\n"
            "EXDATE:20261203T090000Z,20261207T090000Z\r\n"
            "SUMMARY:Standup\r\n"
            "END:VEVENT"
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="primary",
            window_start=dt.date(2026, 12, 1),
            window_end=dt.date(2026, 12, 31),
            local_tz=self.tz,
        )
        self.assertEqual([e["date"] for e in events], ["2026-12-01", "2026-12-05"])

    def test_rrule_weekly_byday_until_and_old_dtstart(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\n"
            "UID:r-weekly\r\n"
            "DTSTART:20240101T140000Z\r\n"
            "RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR;UNTIL=20261218T235959Z\r\n"
            "SUMMARY:MWF Sync\r\n"
            "END:VEVENT"
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="info",
            window_start=dt.date(2026, 12, 14),
            window_end=dt.date(2026, 12, 23),
            local_tz=self.tz,
        )
        self.assertEqual([e["date"] for e in events], ["2026-12-14", "2026-12-16", "2026-12-18"])

    def test_rrule_monthly_and_yearly(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\n"
            "UID:r-month-31\r\n"
            "DTSTART;VALUE=DATE:20260131\r\n"
            "RRULE:FREQ=MONTHLY;COUNT=4\r\n"
            "SUMMARY:Month End\r\n"
            "END:VEVENT",
            "BEGIN:VEVENT\r\n"
            "UID:r-month-byday\r\n"
            "DTSTART;VALUE=DATE:20261102\r\n"
            "RRULE:FREQ=MONTHLY;BYDAY=1MO;COUNT=3\r\n"
            "SUMMARY:First Monday\r\n"
            "END:VEVENT",
            "BEGIN:VEVENT\r\n"
            "UID:r-yearly\r\n"
            "DTSTART;VALUE=DATE:20200229\r\n"
            "RRULE:FREQ=YEARLY\r\n"
            "SUMMARY:Leap Day\r\n"
            "END:VEVENT",
            "BEGIN:VEVENT\r\n"
            "UID:r-yearly-normal\r\n"
            "DTSTART;VALUE=DATE:20201225\r\n"
            "RRULE:FREQ=YEARLY\r\n"
            "SUMMARY:Holiday\r\n"
            "END:VEVENT",
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="success",
            window_start=dt.date(2026, 1, 1),
            window_end=dt.date(2026, 12, 31),
            local_tz=self.tz,
        )
        by_title: dict[str, list[str]] = {}
        for ev in events:
            by_title.setdefault(ev["title"], []).append(ev["date"])
        # Jan 31, (Feb skipped), Mar 31, (Apr skipped), May 31, (Jun skipped), Jul 31
        self.assertEqual(by_title["Month End"], ["2026-01-31", "2026-03-31", "2026-05-31", "2026-07-31"])
        # Nov 2 (Mon), Dec 7 (1st Mon of Dec 2026)
        self.assertEqual(by_title["First Monday"], ["2026-11-02", "2026-12-07"])
        # 2026 is not a leap year
        self.assertNotIn("Leap Day", by_title)
        self.assertEqual(by_title["Holiday"], ["2026-12-25"])

    def test_rrule_hard_cap_400_occurrences(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\n"
            "UID:r-cap\r\n"
            "DTSTART;VALUE=DATE:20260101\r\n"
            "RRULE:FREQ=DAILY\r\n"
            "SUMMARY:Daily Forever\r\n"
            "END:VEVENT"
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="primary",
            window_start=dt.date(2026, 1, 1),
            window_end=dt.date(2028, 12, 31),
            local_tz=self.tz,
        )
        self.assertEqual(len(events), 400)

    def test_deduplication_and_sorting(self) -> None:
        text = _ics(
            "BEGIN:VEVENT\r\nUID:a\r\nDTSTART:20261215T100000Z\r\nSUMMARY:Meeting\r\nEND:VEVENT",
            "BEGIN:VEVENT\r\nUID:b\r\nDTSTART:20261215T100000Z\r\nSUMMARY:Meeting\r\nEND:VEVENT",
            "BEGIN:VEVENT\r\nUID:c\r\nDTSTART;VALUE=DATE:20261215\r\nSUMMARY:All Day\r\nEND:VEVENT",
            "BEGIN:VEVENT\r\nUID:d\r\nDTSTART:20261215T080000Z\r\nSUMMARY:Breakfast\r\nEND:VEVENT",
        )
        events = calendar.parse_ics(
            text,
            source_id="s1",
            source_name="S1",
            color="primary",
            window_start=dt.date(2026, 12, 1),
            window_end=dt.date(2026, 12, 31),
            local_tz=self.tz,
        )
        self.assertEqual(
            [(e["allDay"], e["startTime"], e["title"]) for e in events],
            [
                (True, "", "All Day"),
                (False, "08:00", "Breakfast"),
                (False, "10:00", "Meeting"),
            ],
        )


class SyncAndCacheTests(unittest.TestCase):
    def test_discover_local_ics_paths_limits_and_permissions(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            evo = home / ".local" / "share" / "evolution" / "calendar" / "system"
            khal = home / ".local" / "share" / "khal"
            vit = home / ".local" / "share" / "vitrail" / "calendars"
            evo.mkdir(parents=True)
            khal.mkdir(parents=True)
            vit.mkdir(parents=True)

            (evo / "personal.ics").write_text("BEGIN:VCALENDAR\nEND:VCALENDAR\n", encoding="utf-8")
            (khal / "work.ics").write_text("BEGIN:VCALENDAR\nEND:VCALENDAR\n", encoding="utf-8")
            # Oversized (> 2 MB) skipped
            (vit / "huge.ics").write_bytes(b"x" * (2 * 1024 * 1024 + 1))
            # Unreadable skipped (when not root)
            unreadable = vit / "secret.ics"
            unreadable.write_text("BEGIN:VCALENDAR\nEND:VCALENDAR\n", encoding="utf-8")
            os.chmod(unreadable, 0o000)

            try:
                found = calendar.discover_local_ics(home=home)
                names = [p.name for p in found]
                self.assertIn("personal.ics", names)
                self.assertIn("work.ics", names)
                self.assertNotIn("huge.ics", names)
                if os.geteuid() != 0:
                    self.assertNotIn("secret.ics", names)

                # Hard cap of 64 files
                many_dir = home / ".calendars"
                many_dir.mkdir()
                for idx in range(70):
                    (many_dir / f"c{idx:02d}.ics").write_text("BEGIN:VCALENDAR\nEND:VCALENDAR\n", encoding="utf-8")
                capped = calendar.discover_local_ics(home=home)
                self.assertEqual(len(capped), 64)
            finally:
                os.chmod(unreadable, 0o600)

    def test_sync_webcal_normalization_local_and_error_isolation(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            local_ics = root / "local.ics"
            local_ics.write_text(
                _ics("BEGIN:VEVENT\r\nUID:l1\r\nDTSTART;VALUE=DATE:20261216\r\nSUMMARY:Local Event\r\nEND:VEVENT"),
                encoding="utf-8",
            )
            requested_urls: list[str] = []

            def fake_fetcher(url: str) -> str:
                requested_urls.append(url)
                if "broken" in url:
                    raise urllib.error.URLError("network down")
                return _ics("BEGIN:VEVENT\r\nUID:r1\r\nDTSTART:20261215T110000Z\r\nSUMMARY:Remote Event\r\nEND:VEVENT")

            sources = [
                {
                    "id": "icloud",
                    "name": "iCloud",
                    "url": "webcal://cal.example.com/feed.ics",
                    "color": "info",
                    "enabled": True,
                },
                {
                    "id": "bad",
                    "name": "Broken",
                    "url": "https://broken.example.com/feed.ics",
                    "color": "error",
                    "enabled": True,
                },
                {
                    "id": "off",
                    "name": "Disabled",
                    "url": "https://disabled.example.com/feed.ics",
                    "color": "warning",
                    "enabled": False,
                },
                {"id": "file", "name": "File", "url": str(local_ics), "color": "success", "enabled": True},
            ]
            now = dt.datetime(2026, 12, 15, 10, 0, tzinfo=dt.timezone.utc)
            res = calendar.sync_calendars(
                sources=sources,
                local_auto=False,
                cache_path=root / "calendar.json",
                fetcher=fake_fetcher,
                home=root,
                now=now,
            )
            self.assertIn("https://cal.example.com/feed.ics", requested_urls)
            self.assertNotIn("https://disabled.example.com/feed.ics", requested_urls)
            titles = [e["title"] for e in res["events"]]
            self.assertEqual(titles, ["Remote Event", "Local Event"])
            self.assertIn("error", res)
            self.assertFalse(res["cached"])
            mode = stat.S_IMODE((root / "calendar.json").stat().st_mode)
            self.assertEqual(mode, 0o600)

    def test_state_uses_fresh_cache_and_respects_interval_and_force(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            cfg = root / "cfg"
            cache = root / "cache" / "calendar.json"
            sources = [
                {
                    "id": "gcal",
                    "name": "Google",
                    "url": "https://cal.example.com/a.ics",
                    "color": "primary",
                    "enabled": True,
                }
            ]
            prefs.write_pref(cfg, "calendarSources", json.dumps(sources))
            prefs.write_pref(cfg, "calendarLocalAuto", "false")
            prefs.write_pref(cfg, "calendarInterval", "30")

            calls = 0

            def fake_fetcher(_url: str) -> str:
                nonlocal calls
                calls += 1
                return _ics(
                    "BEGIN:VEVENT\r\nUID:e1\r\nDTSTART;VALUE=DATE:20261215\r\nSUMMARY:Cached Event\r\nEND:VEVENT"
                )

            t0 = dt.datetime(2026, 12, 15, 10, 0, tzinfo=dt.timezone.utc).timestamp()
            first = calendar.state(config_dir=cfg, cache_path=cache, fetcher=fake_fetcher, home=root, now=t0)
            self.assertEqual(calls, 1)
            self.assertFalse(first["cached"])
            self.assertEqual(len(first["events"]), 1)

            # 10 minutes later (< 30) -> cached
            second = calendar.state(config_dir=cfg, cache_path=cache, fetcher=fake_fetcher, home=root, now=t0 + 600)
            self.assertEqual(calls, 1)
            self.assertTrue(second["cached"])

            # force=True bypasses cache
            third = calendar.state(
                force=True, config_dir=cfg, cache_path=cache, fetcher=fake_fetcher, home=root, now=t0 + 600
            )
            self.assertEqual(calls, 2)
            self.assertFalse(third["cached"])

            # interval == 0 bypasses cache
            prefs.write_pref(cfg, "calendarInterval", "0")
            fourth = calendar.state(config_dir=cfg, cache_path=cache, fetcher=fake_fetcher, home=root, now=t0 + 610)
            self.assertEqual(calls, 3)
            self.assertFalse(fourth["cached"])

    def test_cli_state_and_sync_print_single_line_json(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            cfg = root / "cfg"
            cache_dir = root / "xdg_cache"
            prefs.write_pref(cfg, "calendarSources", "[]")
            prefs.write_pref(cfg, "calendarLocalAuto", "false")
            with patch.dict(os.environ, {"XDG_CONFIG_HOME": str(cfg.parent), "XDG_CACHE_HOME": str(cache_dir)}):
                # Ensure config_dir() resolves to cfg by naming folder vitrail
                v_cfg = root / "vitrail_cfg" / "vitrail"
                prefs.write_pref(v_cfg, "calendarSources", "[]")
                prefs.write_pref(v_cfg, "calendarLocalAuto", "false")
                with patch.dict(os.environ, {"XDG_CONFIG_HOME": str(v_cfg.parent), "XDG_CACHE_HOME": str(cache_dir)}):
                    out_sync = io.StringIO()
                    with redirect_stdout(out_sync):
                        rc1 = calendar.main(["sync"])
                    self.assertEqual(rc1, 0)
                    lines1 = out_sync.getvalue().strip().splitlines()
                    self.assertEqual(len(lines1), 1)
                    self.assertIn("events", json.loads(lines1[0]))

                    out_state = io.StringIO()
                    with redirect_stdout(out_state):
                        rc2 = calendar.main(["state"])
                    self.assertEqual(rc2, 0)
                    lines2 = out_state.getvalue().strip().splitlines()
                    self.assertEqual(len(lines2), 1)
                    self.assertTrue(json.loads(lines2[0])["cached"])


if __name__ == "__main__":
    unittest.main()
