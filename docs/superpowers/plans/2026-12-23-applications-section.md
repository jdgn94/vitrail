# Applications settings section Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Add an Applications category to the Vitrail settings window with installed apps/packages management, ordered login startup (workspace, monitor, window/background), XDG autostart toggles, default apps, Flatpak permissions, launcher-hidden restore and cleanup.

**Architecture:** New stdlib backend `vitrail/software.py` (state JSON + request handler + login runner) exposed through `bin/vitrail-software`. The settings page `shell/pages/AppsPage.qml` reads `~/.config/vitrail/apps-state.json` via XHR and sends actions through `apps.ini` (`appsRequest`/`appsSeq`), processed by `scripts/apply-settings.sh`. A systemd user service runs the ordered startup list at login.

**Tech Stack:** Python 3.12 stdlib, Qt6 QML (plain `qml6` settings window), Hyprland 0.57 Lua dispatcher (`hl.dsp.exec_cmd`), systemd user units, `unittest`, Qt Quick Test.

**Spec:** `docs/superpowers/specs/2026-12-23-applications-section-design.md`

## Global Constraints

- The settings window never runs commands: read `apps-state.json`, write prefs/requests only.
- Every user-visible string exists in all six `kit/i18n/*.json` files (`en`, `es`, `pt`, `it`, `fr`, `de`).
- New preference keys go in `vitrail/prefs.map`, `shell/Prefs.qml`, `dots/.config/systemd/user/vitrail-settings.path`, and the README table.
- Every runtime program is declared in `packages/*.txt` or the base-system list of `tests/test_dependencies.py` and documented in README.
- Visual elements come from `kit/` (`Section`, `VitrailTabs`, `VitrailField`, `VitrailSelect`, `VitrailSwitch`, `VitrailButton`, `VitrailIcon`, `VitrailSettingRow`, `ConfirmRow`).
- Privileged actions use `pkexec` (bar Polkit agent), never a new password dialog; pacman uses `-Rns --noconfirm`, never `-Rdd`.
- Detached processes: Hyprland dispatcher when available, else `systemd-run --user --collect --quiet -- argv`; never bare `Popen` from a oneshot service.
- Do not touch unrelated in-progress files in the dirty worktree; do not create git commits while the tree holds other changes.
- `PROTECTED` packages (exact list in the spec) and `linux-*` are never removable and are filtered out of the orphan cleanup.
- Request ids are percent-encoded by the page and decoded by Python; requests contain no commas/quotes.
- Baseline unrelated failures (media/shortcuts/packaging tests) are pre-existing; do not fix them here.

## Review Focus

- A pacman uninstall request naming a protected package or a required package must be refused by the backend, not only hidden in the UI.
- An app launched while a delayed order is still pending must not be killed when the oneshot service exits (Hyprland or `systemd-run` path), including `wl-copy` keeping the clipboard.
- An XDG system entry masked by a user override must round-trip off → on without leaving a zombie override (or a stale `X-GNOME-Autostart-enabled=false`).
- A percent-encoded id containing `:`/`/`/spaces must survive request → apply → state unchanged.
- Choosing "None" in Default apps must not erase an existing `mimeapps.list` association, and the state must still show the configured default.
- `pacman -Qi` / `flatpak` / `xdg-mime` producing localized or broken output must degrade to empty data, never crash `state` or `apply`.

---

### Task 1: Backend core — desktop entries, packages, ownership, protection, state

**Files:**
- Create: `vitrail/software.py`
- Create: `tests/test_software.py`

**Interfaces:**
- Produces:
  - `@dataclass(frozen=True) class Roots` with `home: Path`, `config: Path`, `state: Path`, `data_home: Path`, `config_dirs: tuple[Path, ...]`, `data_dirs: tuple[Path, ...]`, `cache: Path`; `Roots.discover(home: Path | None = None, env: dict | None = None) -> Roots`.
  - `Command = Callable[[list[str]], tuple[int, str, str]]`; `run_command(argv: list[str]) -> tuple[int, str, str]` (runs with `LC_ALL=C`, returns `(code, stdout, stderr)`).
  - `exec_line(text: str) -> list[str]` (uses `files.exec_argv`, drops `--option=%code` tokens and trailing `--`).
  - `parse_desktop(text: str, desktop_id: str, path: str) -> dict` (`id, name, comment, icon, execString, exec, terminal, noDisplay, categories, desktopPath, startupWMClass`).
  - `desktop_entries(roots: Roots) -> list[dict]` (XDG application dirs + Flatpak exports, first id wins, order as in spec).
  - `parse_pacman_qi(text: str) -> list[dict]` (`name, version, description, size, explicit, requiredBy`).
  - `parse_size(text: str) -> int` (B/KiB/MiB/GiB/Bytes).
  - `is_protected(name: str) -> bool` (PROTECTED tuple + `linux-*`).
  - `protected_reason(pkg: dict) -> str` (`"protected"`, `"required"`, `"dependency"`, `""`).
  - `pacman_packages(roots: Roots, command=run_command) -> list[dict]` (source `native`/`aur`).
  - `flatpak_apps(command=run_command) -> list[dict]` (`id, name, version, installation`), `parse_flatpak_list(text) -> list[dict]`.
  - `state(roots: Roots, command=run_command, which=shutil.which) -> dict` returning the JSON shape from the spec (`updated`, `apps`, `packages`, `hidden`, `startup`, `systemAutostart`, `defaults`, `flatpaks`, `orphans`, `monitors`, `result`).
  - `write_state(data: dict, folder: Path | None = None) -> Path` (atomic, 0600, `updated` strictly increasing).

- [x] **Step 1: Write failing tests** in `tests/test_software.py` covering: `exec_line("Telegram -- %U") == ["Telegram"]`, `exec_line("spotify --uri=%u") == ["spotify"]`, `exec_line('sh -c "echo %f"') == ["sh", "-c", "echo %f"]`; desktop parsing incl. `NoDisplay`, categories, flatpak export dirs and shadowing; `parse_pacman_qi` with a sample block (size `6.45 MiB` → bytes, `Required By : None` → `[]`, `Explicitly installed` → `True`); `parse_size` units; `protected_reason` for protected name, `linux-zen`, required package, dependency, removable package; ownership via desktop path (only `applications/*.desktop` lines of a fake `pacman -Ql`); `is_protected`; `write_state` atomic + increasing `updated`. Build fixtures in `tempfile.TemporaryDirectory()`.
- [x] **Step 2: Run tests** `python3 -m unittest tests.test_software -v` — FAIL (module missing).
- [x] **Step 3: Implement `vitrail/software.py` core** per Interfaces. No user-facing strings. `parse_pacman_qi` splits blocks on blank lines and strips `Key : value`; only the needed keys are stored. `flatpak_apps` runs `flatpak list --app --columns=application,name,version,installation` and returns `[]` when flatpak is missing/fails. Ownership map built from one `pacman -Ql` pass. `state` reads prefs for `startupApps`, launcher.json for hidden, and keeps stubs for sections completed in tasks 2–3.
- [x] **Step 4: Run tests** — PASS.
- [x] **Step 5: Update plan checkboxes.**

### Task 2: Backend actions — remove, cleanup, open/run/copy, defaults, Flatpak, hidden apps

**Files:**
- Modify: `vitrail/software.py`
- Modify: `tests/test_software.py`

**Interfaces:**
- Produces:
  - `parse_request(request: str) -> tuple[str, list[str]]` (verb + decoded args; raises `ValueError` on bad shape).
  - `apply(request: str, roots: Roots | None = None, *, command=run_command, which=shutil.which) -> int` — runs one request, writes state with `result = {verb, code, detail}`, returns code (0/1/2).
  - `DEFAULTS: list[dict]` (5 rows from spec); `defaults_state(roots, command) -> list[dict]`; `parse_permissions(text: str) -> dict[str, bool]`; `PERMISSIONS: list[dict]` (7 rows with metadata key/values and on/off flags); `flatpaks_state(command) -> list[dict]`.
  - `detach(argv: list[str], rules: dict | None = None, *, command=run_command, which=shutil.which, env: dict | None = None) -> int`.
  - `lua_rules(rules: dict) -> str` and `hypr_dispatch(argv, rules) -> list[str]`.
- [x] **Step 1: Write failing tests**: `remove-package:<protected>` returns 2 without running pkexec; `remove-package:7zip` runs `["pkexec","pacman","-Rns","--noconfirm","7zip"]`; `remove-app` for a pacman-owned app vs a Flatpak app (`flatpak uninstall --noninteractive --system <id>`); `open-app` detaches file manager argv on the `.desktop` **parent folder**; `open-package` uses the `/usr/share/applications/*.desktop` parent then `/usr/bin` parent; `copy` detaches `wl-copy -- <command>`; `clean-orphans` filters protected and runs `pkexec pacman -Rns --noconfirm <pkgs>`; `clean-flatpak` runs user+system unused; `defaults:<key>:<id>` runs `xdg-mime default` for every MIME of the row and rejects unknown keys/ids/empty; `flatpak-permission:<id>:<key>:<on|off>` runs the exact override flags; `flatpak-reset:<id>` runs `flatpak override --user --reset <id>`; percent-encoded id round-trips through `parse_request`; `detach` uses `hyprctl dispatch 'hl.dsp.exec_cmd("...", { ... })'` with escaped quotes when Hyprland env exists, else `systemd-run --user --collect --quiet -- argv`; hidden apps read from `launcher.json`.
- [x] **Step 2: Run tests** — FAIL.
- [x] **Step 3: Implement** the request table, actions, permission table/parsing, defaults, detach/lua helpers in `vitrail/software.py`; `write_state` included on every `apply`. On failed commands record `code=1` and stderr/stdout tail as `detail`. Missing commands (`which` None / `run` returns None) produce `code=1` with a short detail, never raise.
- [x] **Step 4: Run tests** — PASS.
- [x] **Step 5: Update plan checkboxes.**

### Task 3: Backend startup — XDG entries, startup list, launch rules, login runner

**Files:**
- Modify: `vitrail/software.py`
- Modify: `tests/test_software.py`

**Interfaces:**
- Produces:
  - `parse_autostart(text: str) -> dict` (`name, exec, hidden, enabled` honoring `Hidden`/`X-GNOME-Autostart-enabled`/`OnlyShowIn`/`NotShowIn` for `XDG_CURRENT_DESKTOP`); `autostart_entries(roots: Roots, env=None) -> list[dict]` merged user/system; `toggle_autostart(name: str, on: bool, roots: Roots, command=run_command) -> int` writing overrides + `systemctl --user daemon-reload`.
  - `startup_entries(roots: Roots, entries: list[dict]) -> list[dict]` (resolve saved JSON `startupApps`; `missing: true` when no desktop entry; `background: bool` from `BACKGROUND`).
  - `launch(entry: dict, workspace: int = 0, monitor: str = "", mode: str = "window", *, command=run_command, which=shutil.which, env=None) -> int` (argv + background args; Hyprland rules: window workspace/monitor `silent`, background `special:vitrail-background silent` + monitor; rules passed to `detach`).
  - `autostart(roots: Roots, *, command=run_command, which=shutil.which, env=None, sleep=time.sleep, log=print) -> int` (in order, delay before each, skip missing).
  - `launcher_hidden(roots) -> list[str]`; `parse_launcher_state(text) -> list[str]`.
  - `state` now fills `systemAutostart`, `startup`, `monitors` (via `hyprctl monitors -j`), `orphans`; `apply` supports `autostart-toggle:<file>:<on|off>` and `test-startup:<id>`.
- [x] **Step 1: Write failing tests**: autostart parse/toggle for user file (`Hidden` + `X-GNOME-Autostart-enabled=false` cleared on enable), system-only mask creation `Hidden=true` and deletion on enable, system file with `Hidden=true` gets full user copy on enable, `OnlyShowIn=KDE` skipped under `Hyprland`, daemon-reload argv; startup resolution order/missing/background catalog matching id stem and exec basename (Telegram `-startintray`, Toolbox `--minimize`, Mail `--background`, Spotify no args); `launch` Hyprland dispatch for window+workspace+monitor, background special workspace, no-Hyprland `systemd-run` fallback; `autostart` sleeps delays in order and skips missing; `launcher_hidden`.
- [x] **Step 2: Run tests** — FAIL.
- [x] **Step 3: Implement** Task 3 pieces; `hyprctl monitors -j` parsing with graceful `[]`.
- [x] **Step 4: Run tests** — PASS.
- [x] **Step 5: Update plan checkboxes.**

### Task 4: CLI, preferences, apply service, settings wiring, i18n

**Files:**
- Create: `bin/vitrail-software`
- Modify: `vitrail/prefs.map`, `shell/Prefs.qml`, `dots/.config/systemd/user/vitrail-settings.path`, `scripts/apply-settings.sh`, `scripts/lib/system.sh`, `bin/vitrail-settings`, `shell/main.qml`, `shell/search.js`, `bar/launcher/actions.js`, `kit/i18n/*.json`, `tests/test_prefs_map.py` (README assertion driven), `tests/qml/tst_search.qml`

**Interfaces:**
- Produces: `vitrail-software state|apply <request>|autostart`; prefs keys `appsRequest`, `appsSeq`, `startupApps` in `apps.ini`; category `apps` in settings; i18n keys from the spec.
- [x] **Step 1: Write failing tests / checks**: add `apps.ini` keys to map/Prefs/path unit/README (tests in `test_prefs_map.py` will enforce); add `tst_search.qml` expected entries for `["apps",""]` + 4 tabs; add i18n keys in all six JSON files.
- [x] **Step 2: Run** `python3 -m unittest tests.test_prefs_map tests.test_i18n` and `qmltestrunner -input tests/qml` on tst_search — FAIL.
- [x] **Step 3: Implement** `bin/vitrail-software` (wrapper like `bin/vitrail-monitors`), `vitrail/software.py` `main()` (`state` prints JSON, `apply <request>`, `autostart`), prefs block `Settings { fileName: .../apps.ini; category: "apps"; property string appsRequest: ""; property int appsSeq: 0; property string startupApps: "[]" }` + aliases, path unit line, `apply_apps` in `scripts/lib/system.sh` and call in `apply-settings.sh` (stamp `apps-seq`, run `python3 -m vitrail.software apply "<request>"`); `bin/vitrail-settings` writes `apps-state.json` atomically in the parallel helper block; `shell/main.qml` category + LazyPage placeholder `AppsPage` (page created in task 5, create a minimal stub file now so selftest loads) ; search index + actions PAGES; all i18n keys/translations.
- [x] **Step 4: Run tests** — PASS.
- [x] **Step 5: Update plan checkboxes.**

### Task 5: AppsPage UI and `shell/appsview.js`

**Files:**
- Create: `shell/appsview.js`, `shell/pages/AppsPage.qml`
- Create: `tests/qml/tst_apps_view.qml`, `tests/qml/tst_apps_page.qml`

**Interfaces:**
- Produces: `shell/appsview.js` with `formatSize(bytes)`, `filterApps(apps, query)`, `filterPackages(packages, query)`, `request(verb, ...args)` (percent-encode ids), `systemEntryFor(systemAutostart, appId)`, `move(list, index, delta)`, `addStartup(list, appId)`, `removeStartup(list, appId)`, `updateStartup(list, appId, patch)`, `parseState(text)`; `AppsPage` properties `palette, prefs, strings, configDir, tab` and methods `dispatch(request)`, `adopt(text)`, `removeApp(id)`, `removePackage(name)`, `toggleSystem(id, on)`, `adoptSystem(entry)`, `addStartup(appId)`, `testStartup(id)`, `showHidden(id)`, `setDefault(key, id)`, `togglePermission(appId, key, on)`, `resetFlatpak(appId)`, `confirm...` state.
- [x] **Step 1: Write failing QML tests** (`tst_apps_view.qml`) for the JS functions incl. percent-encoded requests, size formatting, filters, order moves, adopt matching, state parsing; (`tst_apps_page.qml`) page loads with mock prefs/state, four tabs render, busy/queue dispatch writes `appsRequest`/`appsSeq`, confirm row appears before uninstall/clean/reset, show hidden writes `launcherClear` with `Date.now()*1000` scale + `:unhide:`, startup add/remove/reorder write `startupApps` JSON, system toggle/adopt dispatch expected requests, defaults and Flatpak toggles dispatch requests.
- [x] **Step 2: Run** `qmltestrunner -import tests/qml/stubs -input tests/qml` (or the two files) — FAIL.
- [x] **Step 3: Implement** `shell/appsview.js` and `shell/pages/AppsPage.qml` with the layouts per spec (installed search + Applications list + Packages virtualized ListView + hidden block + cleanup; startup list + add select + system entries; defaults; Flatpak). Use XHR to `configDir + "/apps-state.json"`, poll timer while busy/patience like ConnectionPage, reuse `shell/vpnqueue.js` for the one-request queue. Keep page selftest-safe with empty state. Replace the stub from task 4.
- [x] **Step 4: Run** QML tests + `bash tests/qml_smoke.sh` — PASS (except pre-existing baseline).
- [x] **Step 5: Update plan checkboxes.**

### Task 6: Launcher hidden restore

**Files:**
- Modify: `bar/launcher/history.js`, `shell/pages/LauncherPage.qml`, `tests/qml/tst_launcher_state.qml`

**Interfaces:**
- Produces: `history.js` `applyRequest` supports `<nonce>:unhide:<encoded-id>` (removes decoded id from `hidden`) alongside `clear` and `hidden` clear; all nonces use the same `Date.now() * 1000` scale in `LauncherPage.qml` and `AppsPage`.
- [x] **Step 1: Write failing tests** in `tst_launcher_state.qml`: new-scale clear still clears; clear-hidden still clears hidden; `:unhide:<encoded>` removes one id and keeps history/favourites; old millisecond nonces lose to new microsecond ones; an older nonce is ignored.
- [x] **Step 2: Run** qml test — FAIL.
- [x] **Step 3: Implement** `applyRequest` extension; update the two `LauncherPage` button expressions to `String(Date.now() * 1000)` and `Date.now() * 1000 + ":hidden"`.
- [x] **Step 4: Run** qml tests — PASS.
- [x] **Step 5: Update plan checkboxes.**

### Task 7: Installer, service, dependencies, docs

**Files:**
- Create: `dots/.config/systemd/user/vitrail-apps-autostart.service`
- Modify: `install.sh`, `uninstall.sh`, `packages/base.txt`, `tests/test_dependencies.py`, `tests/install_test.sh`, `tests/uninstall_test.sh`, `README.md`, `docs/apps.md`, `docs/manual-checks.md`

**Interfaces:**
- Produces: unit with `Wants=xdg-desktop-autostart.target`, `After=graphical-session.target xdg-desktop-autostart.target`, `PartOf=graphical-session.target`, `Type=oneshot`, `TimeoutStartSec=0`, `ExecStart=%h/.local/bin/vitrail-software autostart`, `WantedBy=graphical-session.target`; `install.sh` links `vitrail-software` and enables the unit; `uninstall.sh` reverses; `PROVIDED_BY["pkexec"] = "polkit"`, `polkit` in `packages/base.txt`, `pacman`/`systemd-run` in `SYSTEM`; README rows for `apps.ini` and `polkit`; docs updates.
- [x] **Step 1: Write failing tests** (extend `install_test.sh`/`uninstall_test.sh` with fake-systemctl expectations for enabling/disabling the new unit; dependency test additions).
- [x] **Step 2: Run** `bash tests/install_test.sh` / `python3 -m unittest tests.test_dependencies` — FAIL.
- [x] **Step 3: Implement** unit, installer/uninstaller, manifest/README/deps list, docs (`README` `apps.ini` row, runtime deps, section; `docs/apps.md` section; `docs/manual-checks.md` checks).
- [x] **Step 4: Run** gates: `python3 -m unittest discover -s tests -p 'test_*.py'` (only pre-existing baseline failures), `uv run ruff check .`, `bash tests/install_test.sh`, `bash tests/uninstall_test.sh`, `bash tests/qml_smoke.sh`.
- [x] **Step 5: Update plan checkboxes and report.**


## Outcome (2026-12-23)

All tasks implemented in the working tree without commits (the tree also holds
unrelated in-progress changes). Verification:

- `python3 -m unittest tests.test_software` — 72 passed.
- `tests/qml/tst_apps_view.qml`, `tst_apps_page.qml`, `tst_launcher_apps.qml`,
  `tst_search.qml` — pass.
- `bash tests/install_test.sh` — 88 passed; `bash tests/uninstall_test.sh` — 7 passed.
- `ruff check` on the new/modified Python — clean.
- Full Python suite: only the pre-existing failures from unrelated in-progress
  work remain (media element settings, visualiser/gtk-launch dependency scan,
  packaging gnome-calendar/gnome-online-accounts, lockscreen QML test).


## Follow-up (2026-12-23): startup picker

- The Startup app selector is now an inline autocomplete picker like the
  Shortcuts widget: a read-only field opens a card with its own search field
  (`apps.startup.search`) and a capped list of icon + name + description rows
  (`View.searchApps` ranks prefix matches first); tapping a row adds the app.
- Each startup row keeps an explicit "Remove from startup" (`Quitar del
  inicio`) button so a selected app can be removed from the list at a glance.
- Tests: `tst_apps_view` (11), `tst_apps_page` (19), `test_i18n`; selftest
  renders category `apps`.

## Follow-up (2026-12-23): modal picker and default-app icons

- The Startup picker now opens in a modal `Popup` (`Overlay.overlay`, `modal:
  true`, `dim: false`) with its own search field and the icon/name/description
  list; Escape, outside click and the close button dismiss it.
- `VitrailSelect` options accept `iconPath`; Default apps pass each app's
  resolved icon so the closed field shows icon + name and the menu rows show
  the icons too (`kit/VitrailSelect.qml`, `tst_select.qml`).
- Tests: `tst_apps_page` 21, `tst_apps_view` 11, `tst_select` 21; design
  system, icon resolver, i18n, prefs map and the `apps` selftest pass.

## Follow-up (2026-12-23): installed-row tooltips and alignment

- Installed apps and packages rows share fixed 32 × 32 action cells
  (`appActions`/`packageActions` in `AppsPage.qml`) with vertical centering, so
  run/copy/open/remove or lock columns line up across rows.
- One page-level `VitrailTooltip` host shows the icon tooltips (and the
  protected reason as a second line); tested for hover and show/hide.
- Default apps: verified the selector request path (`pick` sends `defaults:...`)
  and restored the user session's `vitrail-settings.path` watcher, which had
  been disabled by running `tests/uninstall_test.sh` against the real session;
  `uninstall_test.sh` now fakes `systemctl` so it cannot touch real units.

## Follow-up (2026-12-23): image default and per-file-type defaults

- `DEFAULTS` gains an `images` row (`image/png`, `image/jpeg`, `image/gif`,
  `image/webp`, `image/bmp`); compatibility uses both `MimeType=` declarations
  and the category fallback (`Graphics`, `Viewer`, …).
- Backend reads `MimeType=` from desktop entries and the user's
  `mimeapps.list` `[Default Applications]`, adds common types (JSON, plain
  text, Markdown, XML, PDF, ZIP, images, audio, video) and extension globs
  from `/usr/share/mime/globs2`; new state key `fileDefaults` and request
  `file-default:<mime>:<desktop-id>` (validated, runs `xdg-mime default`).
- Default apps tab has a **File types** section with one icon+name select per
  type; the images row is a normal role row. i18n keys added in all six
  languages; tests in `test_software.py` and `tst_apps_page.qml`.
