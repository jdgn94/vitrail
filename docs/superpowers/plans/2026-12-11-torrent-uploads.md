# Torrent Uploads and Multi-Client Support Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show seeding torrents (upload speed, uploaded total, ratio) in the Downloads element and read them from qBittorrent, Deluge and Transmission, not only qBittorrent.

**Architecture:** `vitrail/torrents.py` becomes a small provider registry over read-only local state. A `Roots` value carries the XDG config/data/home paths so tests never touch the user's state. `downloads.state()` merges torrent entries (direction down/up) with the file watcher; the QML splits the snapshot into a `Downloading` and a `Seeding` section.

**Tech Stack:** Python 3.12 (stdlib only: `bencode` reader already in `torrents.py`), Quickshell QML, `unittest`, Qt Quick Test.

**Spec:** `docs/superpowers/specs/2026-12-11-torrent-uploads-design.md`

## Global Constraints

- Read-only: never write another application's state or config; no network, no RPC, no `pickle`.
- A malformed, half-written or missing state file is skipped, never raised.
- No new dependencies.
- One entry per torrent; `direction` is `"down"` or `"up"`; a paused torrent is not an entry.
- Upload rows have no Cancel action and no progress track.
- Every user-facing string exists in all six `kit/i18n/*.json` files.
- Tests: `uv run python -m unittest discover -s tests -p 'test_*.py'` and `tests/qml_smoke.sh`.

## Review Focus

- A paused torrent must not appear as activity.
- A seeding torrent with 0 B/s must still appear with its uploaded total and ratio.
- A malformed Deluge/Transmission resume must be skipped, not crash the snapshot.
- A torrent with `downloaded == 0` must not divide by zero when computing ratio.
- Hiding seeding must remove the rows *and* the button's count/tooltip activity.

---

### Task 1: Roots and qBittorrent seeding

**Files:**
- Modify: `vitrail/torrents.py`
- Test: `tests/test_torrents.py`

**Interfaces:**
- Consumes: existing `bdecode`, `_total`, `_done`.
- Produces:
  - `@dataclass(frozen=True) class Roots: config: Path; data: Path; home: Path`
  - `Roots.discover(home: Path | None = None) -> Roots`
  - `entries(roots: Roots | None = None) -> list[dict]`
  - `save_paths(roots: Roots | None = None) -> list[Path]`
  - entry fields `direction`, `uploaded`, `ratio` as in the spec.

- [x] **Step 1: Write the failing tests**

Extend the `Folder` fixture so it owns `self.roots = torrents.Roots(config=self.root / "config", data=self.home / ".local" / "share", home=self.home)` and writes fastresumes under `self.roots.data / "qBittorrent" / "BT_backup"`. Extend `add_torrent(..., seed_status=0, uploaded=0, downloaded=0, seeding_time=0)` to write `b"qBt-seedStatus"`, `b"total_uploaded"`, `b"total_downloaded"`, `b"seeding_time"`.

```python
def test_a_complete_torrent_that_seeds_is_an_upload(self) -> None:
    self.add_torrent(completed=(True, True), seed_status=1,
                     uploaded=2_000, downloaded=1_000, seeding_time=3_600)
    entry = torrents.entries(self.roots)[0]
    self.assertEqual(entry["direction"], "up")
    self.assertEqual(entry["percent"], 100)
    self.assertEqual(entry["uploaded"], 2_000)
    self.assertEqual(entry["ratio"], 2.0)
    self.assertEqual(entry["elapsed"], 3_600)

def test_a_complete_but_paused_torrent_is_not_listed(self) -> None:
    self.add_torrent(completed=(True, True), seed_status=1, paused=1)
    self.assertEqual(torrents.entries(self.roots), [])

def test_a_torrent_with_no_downloaded_bytes_still_gets_a_ratio(self) -> None:
    self.add_torrent(files=((4, ("a",)), (4, ("b",))), completed=(True, True),
                     seed_status=1, uploaded=8, downloaded=0)
    self.assertEqual(torrents.entries(self.roots)[0]["ratio"], 1.0)
```

- [x] **Step 2: Run the tests to verify they fail**

Run: `uv run python -m unittest tests.test_torrents -v`
Expected: FAIL because `Roots` does not exist.

- [x] **Step 3: Implement `Roots` and the upload entry**

In `vitrail/torrents.py`:

```python
@dataclass(frozen=True)
class Roots:
    config: Path
    data: Path
    home: Path

    @classmethod
    def discover(cls, home: Path | None = None) -> Roots:
        home = home or Path.home()
        config = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
        data = Path(os.environ.get("XDG_DATA_HOME") or home / ".local" / "share")
        return cls(config=config, data=data, home=home)
```

Refactor `_entry` into a shared `_resume_entry(resume, info, state_path, app, icon)`; `entries(roots)` reads `roots.data / "qBittorrent" / "BT_backup"`. For a complete torrent include it only when `paused == 0` and (`qBt-seedStatus` truthy or `seeding_time > 0`); set `direction="up"`, `size=total`, `percent=100`, `uploaded=total_uploaded`, `ratio=uploaded / max(1, downloaded or total)`, `elapsed=seeding_time`. Incomplete keeps the existing `direction="down"`, `uploaded=0`, `ratio=0.0`, `elapsed=0.0`.

Make `save_paths(roots)` use the same `Roots`; keep the existing config `DefaultSavePath`/`SavePathHistory` fallbacks.

- [x] **Step 4: Run the tests to verify they pass**

Run: `uv run python -m unittest tests.test_torrents -v`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add vitrail/torrents.py tests/test_torrents.py
git commit -m "feat(downloads): read qBittorrent seeding state"
```

---

### Task 2: Deluge provider

**Files:**
- Modify: `vitrail/torrents.py`
- Test: `tests/test_torrents.py`

**Interfaces:**
- Consumes: `Roots`, `_resume_entry`, `_total`.
- Produces: `deluge_entries(roots: Roots) -> list[dict]`; `save_paths` also returns Deluge `save_path`s.

- [x] **Step 1: Write the failing test**

Fixture: `roots.config / "deluge" / "state" / "torrents.fastresume"` is `bencode({b"abc": {b"save_path": str(save), b"pieces": bits, b"paused": 0, b"total_uploaded": 2_000, b"total_downloaded": 1_000}})`; `abc.torrent` holds `{b"info": {b"name": b"Big Pack", b"piece length": 4, b"files": [...]}}`.

```python
def test_deluge_lists_downloads_and_seeds(self) -> None:
    self.add_deluge(stem="abc", completed=(True, False), uploaded=0, downloaded=0)
    entry = torrents.entries(self.roots)[0]
    self.assertEqual((entry["app"], entry["icon"], entry["direction"]), ("Deluge", "deluge", "down"))

    self.add_deluge(stem="def", name="Big Pack 2", completed=(True, True), uploaded=2_000, downloaded=1_000)
    entries = {entry["name"]: entry for entry in torrents.entries(self.roots)}
    self.assertEqual(entries["Big Pack 2"]["direction"], "up")
    self.assertEqual(entries["Big Pack 2"]["ratio"], 2.0)
    self.assertEqual(entries["Big Pack"]["direction"], "down")

def test_deluge_save_paths_are_watched(self) -> None:
    self.add_deluge(stem="abc", completed=(True, False))
    self.assertIn(self.save, torrents.save_paths(self.roots))

def test_a_malformed_deluge_resume_is_skipped(self) -> None:
    self.add_deluge(stem="abc", completed=(True, False))
    (self.roots.config / "deluge" / "state" / "torrents.fastresume").write_bytes(b"not bencode")
    self.assertEqual(torrents.entries(self.roots), [])
```

- [x] **Step 2: Run to verify failure**

Run: `uv run python -m unittest tests.test_torrents -v`
Expected: FAIL (no Deluge entries).

- [x] **Step 3: Implement `deluge_entries`**

Read `roots.config / "deluge" / "state" / "torrents.fastresume"` with `bdecode`; top-level keys are bytes and decode to torrent ids. For each id with `<id>.torrent` in the same directory, call `_resume_entry` with `app="Deluge"`, `icon="deluge"`. Feed its `save_path` into `save_paths`. Skip any file that raises `OSError`, `ValueError`, `KeyError`, `TypeError`.

- [x] **Step 4: Run to verify pass**

Run: `uv run python -m unittest tests.test_torrents -v`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add vitrail/torrents.py tests/test_torrents.py
git commit -m "feat(downloads): read Deluge torrent state"
```

---

### Task 3: Transmission provider

**Files:**
- Modify: `vitrail/torrents.py`
- Test: `tests/test_torrents.py`

**Interfaces:**
- Produces: `transmission_entries(roots: Roots) -> list[dict]`; `_transmission_progress(value, total, piece_length) -> float`; `save_paths` includes Transmission `destination`s.

- [x] **Step 1: Write the failing test**

Fixture: `roots.config / "transmission" / "torrents" / "abc.torrent"`; `roots.config / "transmission" / "resume" / "abc.resume"` with:

```python
{
    b"destination": str(self.save).encode(),
    b"name": b"Big Pack",
    b"uploaded": 2_000,
    b"downloaded": 1_000,
    b"paused": 0,
    b"seeding_time_seconds": 3_600,
    b"progress": {b"pieces": b"all"},
}
```

```python
def test_transmission_lists_a_seed_with_its_ratio(self) -> None:
    self.add_transmission(complete=True, uploaded=2_000, downloaded=1_000)
    entry = torrents.entries(self.roots)[0]
    self.assertEqual((entry["app"], entry["icon"], entry["direction"]), ("Transmission", "transmission", "up"))
    self.assertEqual((entry["uploaded"], entry["ratio"], entry["elapsed"]), (2_000, 2.0, 3_600))

def test_transmission_reads_a_partial_piece_set(self) -> None:
    self.add_transmission(complete=False, pieces=b"\x80")  # one of two pieces
    entry = torrents.entries(self.roots)[0]
    self.assertEqual(entry["direction"], "down")
    self.assertEqual(entry["percent"], 50)

def test_a_malformed_transmission_resume_is_skipped(self) -> None:
    self.add_transmission(complete=True)
    (self.roots.config / "transmission" / "resume" / "abc.resume").write_bytes(b"not bencode")
    self.assertEqual(torrents.entries(self.roots), [])
```

- [x] **Step 2: Run to verify failure**

Run: `uv run python -m unittest tests.test_torrents -v`
Expected: FAIL.

- [x] **Step 3: Implement `transmission_entries`**

Scan both `roots.config / "transmission"` and `roots.config / "transmission-daemon"`. For each `.torrent` in `torrents/`, read its `info` and total. Find the resume at `resume/<stem>.resume`; if absent, scan resumes and match `name`. Parse `destination`, `uploaded`, `downloaded`, `paused`, `seeding_time_seconds`. Compute progress from `progress` with `_transmission_progress`: a float/int is taken as-is; `pieces == b"all"` is 1.0, `b"none"` is 0.0, a raw bitfield is `set_bits / piece_count`; a dict without `pieces` falls back to its `blocks` bitfield. Complete and unpaused → `up` (percent 100, size total); incomplete → `down` (size `round(progress * total)`). Ratio is `uploaded / max(1, downloaded or total)`.

- [x] **Step 4: Run to verify pass**

Run: `uv run python -m unittest tests.test_torrents -v`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add vitrail/torrents.py tests/test_torrents.py
git commit -m "feat(downloads): read Transmission torrent state"
```

---

### Task 4: Snapshot fields and upload speed

**Files:**
- Modify: `vitrail/downloads.py`
- Test: `tests/test_downloads.py`, `tests/test_torrents.py`

**Interfaces:**
- Consumes: `torrents.Roots`, `torrents.entries`, `torrents.save_paths`.
- Produces: `downloads.state(..., torrents_roots: torrents.Roots | None = None)`; entries carry `direction`, `uploaded`, `ratio`; `kept` records carry `uploaded`.

- [x] **Step 1: Write the failing tests**

```python
def test_a_seed_gets_its_upload_speed_from_the_previous_poll(self) -> None:
    self.add_torrent(completed=(True, True), seed_status=1, uploaded=1_000, downloaded=500)
    first = downloads.state(dirs=[], cache=self.root / "cache",
                            torrents_roots=self.roots, now=1_000)["active"][0]
    self.assertEqual(first["direction"], "up")
    self.assertEqual(first["speed"], 0)

    self.add_torrent(completed=(True, True), seed_status=1, uploaded=3_000, downloaded=500)
    second = downloads.state(dirs=[], cache=self.root / "cache",
                             torrents_roots=self.roots, now=1_002)["active"][0]
    self.assertEqual(second["speed"], 1_000)
    self.assertEqual(second["elapsed"], 2)

def test_a_torrent_that_finishes_and_seeds_does_not_report_a_false_burst(self) -> None:
    self.add_torrent(completed=(True, False), seed_status=0, uploaded=0, downloaded=0)
    downloads.state(dirs=[], cache=self.root / "cache", torrents_roots=self.roots, now=1_000)
    self.add_torrent(completed=(True, True), seed_status=1, uploaded=9_000, downloaded=8)
    entry = downloads.state(dirs=[], cache=self.root / "cache",
                            torrents_roots=self.roots, now=1_001)["active"][0]
    self.assertEqual((entry["direction"], entry["speed"]), ("up", 0))
```

In `tests/test_downloads.py`, change the existing `state(..., torrents_dir=...)` calls to `torrents_roots=torrents.Roots(...)` and add a file-download test asserting `direction == "down"`, `uploaded == 0`, `ratio == 0.0`.

- [x] **Step 2: Run to verify failure**

Run: `uv run python -m unittest tests.test_downloads tests.test_torrents -v`
Expected: FAIL (`torrents_roots` unknown, no `direction`).

- [x] **Step 3: Implement**

`downloads.state` takes `torrents_roots`; `running = torrents.entries(torrents_roots)`. In the output loop:
- `first` as today; `speed` from `entry["size"]` for `down`, from `entry["uploaded"]` for `up`; `elapsed = max(entry["elapsed"], now - first)`.
- `kept` stores `"uploaded": int(entry.get("uploaded", 0))` and `"direction": entry["direction"]`.
- When `before` exists and `before.get("direction", "down") != entry["direction"]` (a torrent that just finished and started seeding), reset `first = now` and `speed = 0`; otherwise compute the speed from the matching counter.
- `active_entry` (files) adds `direction: "down"`, `uploaded: 0`, `ratio: 0.0`.
- The recent loop ignores previous records with `direction == "up"`.
- `download_dirs` calls `torrents.save_paths(torrents.Roots.discover(home=...))`; for an explicit `home`, use `Roots(config=config, data=home / ".local" / "share", home=home)`.

- [x] **Step 4: Run to verify pass**

Run: `uv run python -m unittest tests.test_downloads tests.test_torrents -v`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add vitrail/downloads.py tests/test_downloads.py tests/test_torrents.py
git commit -m "feat(downloads): merge seeding entries and upload speed"
```

---

### Task 5: JS helpers and the bar button

**Files:**
- Modify: `bar/downloads/downloads.js`, `bar/downloads/DownloadsButton.qml`, `bar/shell.qml`
- Test: `tests/qml/tst_downloads.qml`

**Interfaces:**
- Produces: `Downloads.downloading(snapshot)`, `Downloads.seeding(snapshot)`, `Downloads.totalUpload(list)`, `Downloads.stats(item, t)` (upload branch), `Downloads.title(snapshot, t, showSeeding = true)`.
- `DownloadsButton` gains `property bool showSeeding: true`.

- [x] **Step 1: Write the failing QML tests**

```qml
function test_an_upload_is_not_part_of_the_download_percentage() {
    var upload = item("Big Pack", 8, 8, 100)
    upload.direction = "up"; upload.uploaded = 2000; upload.ratio = 2
    var snapshot = make([upload], [])
    compare(Downloads.aggregate(snapshot), -1)
    compare(Downloads.seeding(snapshot).length, 1)
    compare(Downloads.downloading(snapshot).length, 0)
}

function test_upload_stats_show_speed_uploaded_and_ratio() {
    var upload = item("Big Pack", 8, 8, 100)
    upload.direction = "up"; upload.uploaded = 2000; upload.ratio = 2; upload.speed = 1000
    compare(Downloads.stats(upload, t), "↑ 1.0 KB/s · 2.0 KB uploaded · ratio 2.00")
    compare(Downloads.title(make([upload], []), t), "1 torrent sharing")
}

function test_hiding_seeding_removes_it_from_the_button_count() {
    var upload = item("Big Pack", 8, 8, 100)
    upload.direction = "up"
    compare(Downloads.title(make([upload], []), t, false), "No downloads")
}
```

Add `downloads.uploaded`, `downloads.ratio`, `bar.downloads.sharing.one` and the other new keys to the test's `strings` table.

- [x] **Step 2: Run to verify failure**

Run: `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import tests/qml/stubs -input tests/qml -name Downloads` (or the full smoke) and expect FAIL.

- [x] **Step 3: Implement**

- `downloads.js`: `downloading`/`seeding` filter `direction`; `aggregate` uses `downloading`; `stats` branches on `direction === "up"` and omits the elapsed time (upload rows show speed, uploaded and ratio); `title` counts both and accepts `showSeeding`.
- `DownloadsButton`: `downloading` filters the aggregate/indeterminate; `active` counts both; `showSeeding` filters seeds; pass `showSeeding: shell.prefBool("downloadsShowSeeding", true)` in `bar/shell.qml`.
- Add the keys to **all six** `kit/i18n/*.json` files (the i18n test compares key sets). English values:

```json
"downloads.uploaded": "uploaded",
"downloads.ratio": "ratio %1",
"bar.downloads.seeding": "Seeding",
"bar.downloads.sharing.one": "1 torrent sharing",
"bar.downloads.sharing.many": "%1 torrents sharing",
"bar.downloads.tooltip.seeding": "%1 · %2/s",
"bar.downloads.tooltip.both": "%1 downloading · %2 sharing · %3/s",
"bar.downloads.tooltip.both.nospeed": "%1 downloading · %2 sharing"
```

- [x] **Step 4: Run to verify pass**

Run: `uv run python -m unittest tests.test_i18n -v && tests/qml_smoke.sh`
Expected: PASS and `131 passed, 0 failed`.

- [x] **Step 5: Commit**

```bash
git add bar/downloads/downloads.js bar/downloads/DownloadsButton.qml bar/shell.qml tests/qml/tst_downloads.qml kit/i18n
git commit -m "feat(downloads): count and label seeding in the bar button"
```

---

### Task 6: DownloadRow and the two popup sections

**Files:**
- Create: `bar/downloads/DownloadRow.qml`
- Modify: `bar/downloads/DownloadsPanel.qml`
- Test: `tests/qml/tst_downloads.qml`

**Interfaces:**
- `DownloadRow` properties: `download: var`, `strings: var`; signals `openFolderRequested(string)`, `openFileRequested(string)`, `cancelRequested(string)`; `objectName` is `"downloadRow"` for down and `"seedRow"` for up.
- `DownloadsPanel` gains `property bool showSeeding: true`, `downloadingRows`, `seedingRows`.

- [x] **Step 1: Write the failing QML tests**

```qml
function test_the_panel_separates_downloads_and_seeds() {
    var upload = item("Big Pack", 8, 8, 100)
    upload.direction = "up"; upload.uploaded = 2000; upload.ratio = 2
    var panel = build(panelComponent, { snapshot: make([item("big.iso", 1, 2, 50), upload], []) })
    compare(find(panel, "downloadRow").length, 1)
    compare(find(panel, "seedRow").length, 1)
    verify(find(panel, "seedingHeader")[0].visible)
}

function test_a_seed_row_has_no_cancel_or_track() {
    var upload = item("Big Pack", 8, 8, 100)
    upload.direction = "up"
    var panel = build(panelComponent, { snapshot: make([upload], []) })
    var row = find(panel, "seedRow")[0]
    verify(!find(row, "cancel")[0].visible)
    verify(!find(row, "bar")[0].visible)
}

function test_hiding_seeding_removes_the_rows_and_the_header() {
    var upload = item("Big Pack", 8, 8, 100)
    upload.direction = "up"
    var panel = build(panelComponent, { snapshot: make([upload], []), showSeeding: false })
    compare(find(panel, "seedRow").length, 0)
    verify(!find(panel, "seedingHeader")[0].visible)
}
```

- [x] **Step 2: Run to verify failure**

Run: `tests/qml_smoke.sh`
Expected: FAIL.

- [x] **Step 3: Implement**

Move the existing active-row body into `DownloadRow.qml` unchanged except: `objectName: root.uploading ? "seedRow" : "downloadRow"`, hide the progress track and percent/measuring for uploads, show `Downloads.stats(...)`, hide Cancel for uploads, and use the row's `strings` for `t()`. In `DownloadsPanel`, create `DownUnder`/`Seeding` section headers (`objectName: "seedingHeader"` on the second) and two Repeaters of `DownloadRow`, forwarding the three signals. `empty` is true only when both visible lists are empty.

- [x] **Step 4: Run to verify pass**

Run: `tests/qml_smoke.sh`
Expected: `131 passed, 0 failed`.

- [x] **Step 5: Commit**

```bash
git add bar/downloads/DownloadRow.qml bar/downloads/DownloadsPanel.qml tests/qml/tst_downloads.qml
git commit -m "feat(downloads): split the popup into downloading and seeding"
```

---

### Task 7: Preference, settings, translations and README

**Files:**
- Modify: `vitrail/prefs.map`, `shell/Prefs.qml`, `bar/elements/DownloadsSettings.qml`, `README.md`, all six `kit/i18n/*.json`
- Test: `tests/test_prefs_map.py`, `tests/test_i18n.py`, `tests/qml_smoke.sh`

**Interfaces:**
- `downloadsShowSeeding` is a boolean `bar.ini` key, default `true`, declared in `shell/Prefs.qml` and read by `shell.qml` as `shell.prefBool("downloadsShowSeeding", true)`.

- [x] **Step 1: Write the failing tests**

Extend `tests/test_prefs_map.py` by the normal key scan (it already fails when a used key is unmapped); add a `DownloadsSettings` QML smoke check only insofar as the settings page renders. The i18n test already fails on missing keys.

- [x] **Step 2: Run to verify failure**

Run: `uv run python -m unittest tests.test_prefs_map tests.test_i18n -v`
Expected: FAIL for `downloadsShowSeeding`/missing keys.

- [x] **Step 3: Implement**

- `vitrail/prefs.map`: `bar downloadsShowSeeding`.
- `shell/Prefs.qml`: alias + `property bool downloadsShowSeeding: true`.
- `bar/elements/DownloadsSettings.qml`: `VitrailSettingRow` + `VitrailSwitch` labeled `bar.downloads.seedingOption`, help `bar.downloads.seedingOption.help`.
- Add `bar.downloads.seedingOption` and `bar.downloads.seedingOption.help` to all six languages; update the README's `bar.ini` key list and downloads paragraph.

- [x] **Step 4: Run to verify pass**

Run: `uv run python -m unittest tests.test_prefs_map tests.test_i18n -v && tests/qml_smoke.sh`
Expected: PASS and `131 passed, 0 failed`.

- [x] **Step 5: Commit**

```bash
git add vitrail/prefs.map shell/Prefs.qml bar/elements/DownloadsSettings.qml README.md kit/i18n tests
git commit -m "feat(downloads): add the show-seeding preference"
```

---

### Task 8: Design reference and full verification

**Files:**
- Modify: `.agents/skills/vitrail-design/references/components.md`
- Verify: all tests

- [x] **Step 1: Document the seeding rows**

Add a short paragraph to the progress-track section: uploads share the row but hide the track and cancel, and show `↑ speed · uploaded · ratio`.

- [x] **Step 2: Run the full suite**

Run: `uv run python -m unittest discover -s tests -p 'test_*.py'`
Expected: all tests pass.

- [x] **Step 3: Run the QML smoke**

Run: `tests/qml_smoke.sh`
Expected: `131 passed, 0 failed`.

- [x] **Step 4: Verify the real qBittorrent seeding torrent**

Run: `uv run python -m vitrail.downloads state`
Expected: the completed `GTA6.Xbox.v1.0.2.1-CYBERLEEK` torrent appears with `"direction": "up"`, `"percent": 100`, `"uploaded" > 0` and a ratio around 0.12.

- [x] **Step 5: Commit**

```bash
git add .agents/skills/vitrail-design/references/components.md
git commit -m "docs(downloads): describe the seeding rows"
```
