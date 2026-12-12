# Torrent uploads and multi-client support — design

**Status:** approved in chat, 2026-12-11.

## Intent

The Downloads element currently reports files a downloader is still writing and
qBittorrent torrents that are still downloading. It ignores torrents that have
finished and are **seeding**, and its torrent reader only understands
qBittorrent. The user wants the same element to report uploads/seeding and to
work with the common desktop torrent clients, not only qBittorrent.

## Goals

- Show **two activities** in the popup: `Downloading` and `Seeding`.
- A seeding row shows the client's app icon, average upload rate, uploaded total
  and share ratio; it has no Cancel action (deleting one file is not cancelling
  a torrent).
- The bar element stays active while either downloading or seeding; its
  tooltip counts both.
- Read torrent state from **local files, read-only**: no client API, no network,
  no writes to another app's configuration.
- Support qBittorrent, Deluge (both keep libtorrent resume data) and
  Transmission (its own bencoded resume files), auto-discovered from the XDG
  directories.
- Browsers and other downloaders keep the existing file-watcher path.
- A `downloadsShowSeeding` preference (default on) hides/shows the seeding
  section and keeps the button count consistent.

## Non-goals

- No pause/resume/cancel of torrents: that needs each client's control API.
- No per-client Web API/RPC, authentication or daemon configuration.
- No IPC or client-specific CLI.
- Proprietary clients (KTorrent, Tixati, BiglyBT, Vuze) are not promised; the
  provider registry is the extension point for a future adapter.
- No toast notification for seeding; only the popup/button. Download toasts are
  unchanged.
- No grouping of a multi-file torrent into per-file download cards in the
  generic file watcher (unchanged).

## Data model

One entry per running torrent (download or seed), same shape for every provider:

```python
{
    "id": str,              # stable sha1
    "name": str,            # torrent name
    "path": str,            # state file path: the cache key
    "final": str,           # save_path / name
    "folder": str,          # save_path
    "size": int,            # downloaded bytes (down) or total bytes (up)
    "total": int,           # torrent total
    "percent": int,         # 0..100; 100 for an upload
    "uploaded": int,        # total uploaded bytes
    "ratio": float,         # uploaded / downloaded
    "speed": float,         # filled by state()
    "elapsed": float,       # filled by state(); seeding time for an upload
    "app": str,             # qBittorrent / Deluge / Transmission
    "icon": str,            # themed icon name
    "state": "live",
    "direction": "down" | "up",
    "finalExists": bool,
    "torrent": True,
}
```

File downloads keep their existing fields plus `"direction": "down"`,
`"uploaded": 0`, `"ratio": 0.0`.

## Providers

A `Roots` value holds the three XDG paths (`config`, `data`, `home`) so tests
never read the real user state.

- **qBittorrent** — `data/qBittorrent/BT_backup/<hash>.fastresume` and
  `<hash>.torrent`. Existing reader; an incomplete torrent is `down`, a
  complete one is `up` when `qBt-seedStatus` is set or `seeding_time > 0`.
  `total_uploaded`/`total_downloaded` give the ratio.
- **Deluge** — `config/deluge/state/torrents.fastresume` (one bencoded dict
  keyed by torrent id) and `<id>.torrent`. Values are libtorrent resume dicts:
  `save_path`, `pieces`, `paused`, `total_uploaded`, `total_downloaded`.
- **Transmission** — `config/transmission[-daemon]/torrents/*.torrent` and
  `resume/*.resume`. Resume has `destination`, `uploaded`, `downloaded`,
  `paused`, `name`, `seeding_time_seconds`, and `progress` (a float in old
  versions; a dict with `pieces`/`blocks` in current ones). Match a resume by
  file stem, then by `name`.

A malformed or half-written state file is skipped, never raised. Complete,
unpaused torrents are `up`; incomplete, unpaused are `down`; paused torrents are
not listed. Speeds are deltas between polls; seeding elapsed uses the client's
`seeding_time` when present.

## Limits

There is no universal torrent state format. The three providers cover the
common desktop clients that keep readable local state; anything else needs its
own adapter and is explicitly out of scope. The UI and data model are ready for
that adapter.

## UI

- Popup: `Downloading` section (existing rows) and `Seeding` section (upload
  rows). Upload rows show `↑ average rate · uploaded · ratio` and no progress
  track/percentage/cancel.
- Header badge counts both visible activities.
- Bar button: active with either; fill/percentage only from downloads; tooltip
  says how many download and how many share.
- Settings: `Mostrar lo que se comparte` switch in the Downloads element's
  block, default on.
