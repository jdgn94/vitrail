# Applications settings section — design

**Status:** draft, 2026-12-23. Product questions settled in chat; builder check
answered in the document; awaiting approval.

## Intent

Add an **Applications** category to the Vitrail settings window. It manages
what is installed, what starts with the session and which applications handle
which roles, using only Vitrail's own components and conventions.

The category has four tabs:

1. **Installed** — the apps shown in the launcher and the installed system
   packages, kept in two separate groups, with search, run / copy command /
   open location, uninstall when allowed, a block to restore apps hidden from
   the launcher, and a cleanup block (pacman orphans and unused Flatpak
   runtimes).
2. **Startup** — an ordered list of launcher apps that Vitrail starts at login,
   each with workspace, monitor, delay and window / background mode; a second
   block toggles the existing XDG autostart entries.
3. **Default apps** — the desktop's default browser, mail client, file manager,
   terminal and music player through `xdg-mime`.
4. **Flatpak** — the installed Flatpak apps with a small, fixed set of
   permission switches and a per-app reset.

## Goals

- **Installed → Applications**: every visible launcher entry (desktop entries
  with `NoDisplay` false, including Flatpak-exported entries and local
  `.desktop` files). Shows icon, name, description, version/size/source when
  known. Actions: run, copy command, open the `.desktop` file's location, and
  uninstall when the owning package (pacman or Flatpak) can be removed.
  Protected or dependency packages show why instead of an uninstall button.
- **Installed → Packages**: every installed pacman package (native and AUR)
  with name, version, size, description, source, whether it is explicit or a
  dependency, and the same open-location and uninstall actions. Same
  protection rules.
- **Hidden in launcher**: a block listing the launcher's hidden apps (the
  `hidden` array of the launcher's own state file) with a "Show again" action.
- **Cleanup**: list pacman orphans (`pacman -Qdtq`) and their count, remove
  them after confirmation; remove unused Flatpak runtimes after confirmation.
- **Startup → My startup apps**: pick any launcher app and add it to an ordered
  list. Each row: move up/down (order), workspace (`None` or 1–10), monitor
  (`Auto` or a connected output), mode (`Window` or `Background`), delay in
  seconds (0–60), "Test now", remove. Entries keep their order as the list
  order and are stored in one JSON preference.
- **Background mode** is offered only for apps known to live in the system tray
  or support a background start. It starts the app with its own flag when one
  is known and places any window it still creates on a hidden special
  workspace, so only the tray icon shows. Telegram, JetBrains Toolbox,
  elementary Mail and Spotify are in the initial catalog.
- **Window mode** starts the app normally; when a workspace or monitor is
  chosen the launch uses a Hyprland `silent` rule so the window opens there
  without stealing focus from the user's current workspace.
- **Startup → System entries**: list the applicable XDG autostart entries from
  `~/.config/autostart` and `/etc/xdg/autostart` (respecting
  `OnlyShowIn`/`NotShowIn` for the current desktop) with an enabled switch.
  Disabling writes a user-level `Hidden=true` override (or edits the user's own
  file); enabling removes the override / clears the flag. "Use in My apps"
  (shown only when a launcher app with the same desktop id exists) adds the
  entry to the ordered list and disables its XDG entry so it does not start
  twice.
- **Login runner**: a user systemd service starts the ordered list at session
  start (after the graphical session), applies workspace/monitor/background
  rules through `hyprctl`, waits each entry's delay in order, and pulls
  `xdg-desktop-autostart.target` so enabled XDG entries actually run on
  Hyprland.
- **Detachment**: every process started by a request or by the login runner
  must outlive the transient oneshot unit. With Hyprland running, launches go
  through `hyprctl dispatch 'hl.dsp.exec_cmd(...)'`; otherwise they go through
  `systemd-run --user --collect --quiet -- <argv>`. Plain `Popen` from a
  oneshot service is not used (the unit's cgroup kills its children).
- **Default apps**: five rows, each a selector of matching desktop entries
  (WebBrowser, Email, FileManager, TerminalEmulator, AudioPlayer). Reads with
  `xdg-mime query default`, writes with `xdg-mime default` for every MIME type
  of the row.
- **Flatpak**: permission switches for network, personal files (`home`),
  system files (`host`), Wayland, X11, audio and USB; read from
  `flatpak info --show-permissions`, written as user overrides
  (`flatpak override --user`), plus reset of the app's user overrides.
- Existing behaviour: six languages, design-system components, preferences in
  the map, README tables and tests.

## Non-goals

- No new password dialog and no askpass bridge: privileged actions go through
  `pkexec` and the bar's existing Polkit agent (`bar/shell.qml` +
  `SystemDialog.qml`). If there is no agent, the request fails with a clear
  message.
- No dependency resolution beyond `pacman -Rns`; never `-Rdd`; no AUR search or
  installation; no package upgrades (that is `vitrail update`).
- No editing `.desktop` files (apart from the `Hidden` override of XDG
  autostart entries) and no creating launcher entries.
- No background mode for arbitrary apps: only the curated catalog. No
  minimizing arbitrary windows.
- No network access, no Flatpak install/update, no repository management.
- No hiding apps from the settings window (that action already exists in the
  launcher); the settings window only lists hidden ones and restores them.
- No writing the launcher's state file directly: the launcher owns it and
  handles a request from `launcher.ini` (existing `launcherClear` channel).

## Constraints and existing patterns

- The settings window (`shell/main.qml`) never runs commands. Pages read a
  state file inside `~/.config/vitrail/` and send actions through a preference
  request + counter, processed by `scripts/apply-settings.sh`; the state file
  is rewritten after each request and the page polls it (same as
  `ConnectionPage`/`vitrail.network`).
- `vitrail/apps.py` already exists for Flatpak/Firefox theming. The new backend
  is **`vitrail/software.py`**, with `bin/vitrail-software` (same wrapper style
  as `bin/vitrail-monitors`).
- Every visual element comes from `kit/`; pages use `Section`, `VitrailTabs`,
  `VitrailField`, `VitrailSelect`, `VitrailSwitch`, `VitrailButton`,
  `VitrailIcon`, `VitrailSettingRow`, `ConfirmRow`, etc. No new kit component is
  needed.
- Every program invoked at runtime is declared in `packages/*.txt` or the base
  system list of `tests/test_dependencies.py` and documented in README.
- New preferences are added to `vitrail/prefs.map`, `shell/Prefs.qml`, the
  `vitrail-settings.path` unit and the README table first.
- All user-visible strings exist in all six `kit/i18n/*.json` files.

## Backend: `vitrail/software.py`

Stdlib only. All functions accept injectable runners/paths so tests never call
pacman, flatpak, xdg-mime, hyprctl or touch the user's files.

### Roots and paths

- `prefs.config_dir()` for state and `apps.ini`.
- XDG config/state/data dirs (`XDG_CONFIG_HOME`, `XDG_STATE_HOME`,
  `XDG_DATA_HOME`, `XDG_CONFIG_DIRS`, `XDG_DATA_DIRS`), with a `Roots`-style
  object or explicit parameters for tests.
- State file: `~/.config/vitrail/apps-state.json` (written atomically, mode
  0600, like `network-state.json`). It is JSON state, not a `.ini` preference.

### CLI (`vitrail-software`)

```
vitrail-software state                 print the state JSON to stdout
vitrail-software apply <request>       run one page request; rewrite state
vitrail-software autostart             run the ordered startup list (login)
```

- `bin/vitrail-settings` writes `state` into `apps-state.json` at launch,
  in parallel with its other helpers, atomically (`.part` + `mv`).
- `scripts/apply-settings.sh` runs `apply "$request"` when `appsSeq` changes
  (stamped like `apply_connection` in `scripts/lib/system.sh`).

### State JSON

```json
{
  "updated": 1798026630000,
  "apps": [{
    "id": "org.telegram.desktop.desktop",
    "name": "Telegram", "comment": "New era of messaging",
    "icon": "org.telegram.desktop", "iconPath": "/usr/share/icons/.../icon.png",
    "exec": ["Telegram"], "terminal": false,
    "desktopPath": "/usr/share/applications/org.telegram.desktop.desktop",
    "source": "pacman", "package": "telegram-desktop",
    "version": "5.0.0", "size": 123456,
    "removable": true, "reason": "",
    "background": true, "hidden": false
  }],
  "packages": [{
    "name": "7zip", "version": "26.06-1", "description": "...",
    "size": 6763315, "source": "native", "explicit": true,
    "requiredBy": [], "removable": true, "reason": ""
  }],
  "hidden": ["foo.desktop"],
  "startup": [{
    "id": "spotify.desktop", "name": "Spotify", "icon": "spotify",
    "iconPath": "...", "workspace": 0, "monitor": "", "mode": "background",
    "delay": 0, "background": true, "missing": false
  }],
  "systemAutostart": [{
    "id": "spotify.desktop", "name": "Spotify", "exec": ["spotify"],
    "source": "user", "enabled": true, "overridden": false
  }],
  "defaults": [{"key": "browser", "current": "firefox.desktop",
                "options": [{"id": "firefox.desktop", "name": "Firefox"}]}],
  "flatpaks": [{
    "id": "com.rini.kaghez", "name": "kaghez", "version": "",
    "installation": "system",
    "permissions": {"network": true, "home": false, "host": false,
                    "wayland": true, "x11": true, "audio": false, "usb": false}
  }],
  "orphans": ["pkg", "..."],
  "monitors": ["DP-1", "HDMI-A-1"],
  "result": {"verb": "remove-app", "code": 0, "detail": ""}
}
```

- `updated` is epoch milliseconds, strictly increasing (never equal to the
  previous write); the page compares it with the time the request was sent.
- `result` is the outcome of the last `apply` (code 0 done, 1 failed, 2
  refused) plus raw command output as `detail` when something failed.
- `reason` is one of `""`, `"protected"`, `"dependency"`, `"required"`,
  `"unowned"`; the page translates it.
- `version`, `size`, `description` may be absent/empty for local `.desktop`
  apps and Flatpak entries when unknown.
- Startup list entries lacking a matching desktop entry have `missing: true`
  and are skipped at login; the page offers removal.

### Desktop entries

- Parse XDG `.desktop` files (`Desktop Entry` group) from
  `~/.local/share/applications`, `/usr/local/share/applications`,
  `/usr/share/applications`, the Flatpak exports application dirs
  (`~/.local/share/flatpak/exports/share/applications`,
  `/var/lib/flatpak/exports/share/applications`), and `$XDG_DATA_DIRS`.
- Fields: `Name`, `Comment`, `Icon`, `Exec`, `Terminal`, `NoDisplay`,
  `Categories`, `StartupWMClass`.
- Exclude `NoDisplay=true` from the Applications group; hidden-from-launcher
  apps stay in the Applications group (a `hidden` flag marks them).
- IDs are the desktop file names (e.g. `org.telegram.desktop.desktop`).
- Exec parsing reuses `vitrail.files.exec_argv` (drops field codes, handles
  quoting). `software.py` then post-processes the argv without changing
  `files.exec_argv` (which deliberately keeps a `%f` inside a quoted `sh -c`):
  - a token shaped like `--option=%code` (an option whose whole value is one
    field code, e.g. Spotify's `--uri=%u`) is dropped entirely;
  - a trailing standalone `--` is dropped before appending any extra arguments.
  This keeps `sh -c "echo %f"` untouched and keeps existing `test_files` green.

### Ownership, protection and uninstall

- A desktop app's source/package:
  - Flatpak app id matches the desktop file stem or `X-Flatpak` → `source:
    "flatpak"`, `package: <app-id>`; removable via
    `flatpak uninstall --noninteractive [--system|--user] <app-id>` (system
    installs authorise through Flatpak's polkit helper).
  - Otherwise the file is owned by a pacman package, found with one
    `pacman -Ql` pass filtered to `applications/*.desktop` (no per-file
    `pacman -Qo` loop) → `source: "pacman"`, `package: <pkg>`; removable when
    that package is removable.
  - Otherwise `source: "local"`, not removable (`reason: "unowned"`).
- Pacman package details: one `LC_ALL=C pacman -Qi` call, parsed into `Name`,
  `Version`, `Description`, `Installed Size`, `Install Reason`, `Required By`,
  plus `pacman -Qqem` (or the `foreign` name list) for `source: "aur"` vs
  `"native"`.
- Package protection rules:
  - `PROTECTED` list: essential and Vitrail-critical packages:
    `base`, `base-devel`, `linux`, `linux-firmware`, `systemd`, `pacman`,
    `mkinitcpio`, `grub`, `efibootmgr`, `refind`, `limine`, `hyprland`,
    `quickshell`, `vitrail`, `networkmanager`, `pipewire`, `pipewire-pulse`,
    `wireplumber`, `sddm`, `greetd`, `flatpak`, `xdg-utils`, `nautilus`,
    `python`, `polkit`, `polkit-gnome`, `qt6-base`, `qt6-declarative`,
    `qt6-wayland`, `kitty`, `fontconfig`, `matugen`, `ffmpeg`, `imagemagick`,
    `udisks2`, `bluez-utils`, `upower`, `power-profiles-daemon`, `wl-clipboard`,
    `cliphist`, `wtype`, `hyprpicker`, `grim`, `wf-recorder`, `cava`,
    `libqalculate`, `plocate`, `fd`. A package whose name starts with `linux-`
    is protected as well (kernels, headers, firmware).
    → `reason: "protected"`.
  - `Required By` non-empty → `reason: "required"` (list shown in the tooltip /
    description).
  - Installed as a dependency → `reason: "dependency"` (an orphan can still be
    removed in the cleanup block).
  - Otherwise removable.
- Uninstall command: `pkexec pacman -Rns --noconfirm <pkg>`. `--noconfirm` is
  required because Vitrail already asked for confirmation and there is no
  terminal for pacman to prompt in; `pkexec` draws the bar's polkit dialog.
- Uninstall UI asks with the inline `ConfirmRow` (package name, version, what
  will happen); the request runs and the state file is rewritten.

### Cleanup

- `orphans`: `LC_ALL=C pacman -Qdtq`, sorted, with `PROTECTED` packages (and
  `linux-*`) filtered out; removed as a group with
  `pkexec pacman -Rns --noconfirm <orphans...>` after confirmation that shows
  the count and names.
- Unused Flatpak runtimes: `flatpak uninstall --unused --noninteractive` for
  both installations (`--user` and `--system`), ignoring "nothing to remove".
  No precomputed count (Flatpak has no dry-run for this); the confirmation
  explains what it does.

### Open location, run, copy command

All spawning goes through the detachment rule below.

- `detach(argv, rules?)`:
  - Hyprland available (`hyprctl` on PATH and a session signature / socket):
    `hyprctl dispatch 'hl.dsp.exec_cmd("<cmd>", <rules>)'`, where `<cmd>` is
    `shlex.join(argv)` and `<rules>` are Lua strings escaped with
    `hyprsettings.lua_string`. Works from a oneshot service because Hyprland
    spawns the process outside the unit's cgroup. An empty rules table is used
    for plain launches.
  - No Hyprland: `systemd-run --user --collect --quiet -- <argv>` (a transient
    user unit that survives the oneshot service and inherits the user
    manager's `WAYLAND_DISPLAY` / `XDG_RUNTIME_DIR`). Plain `Popen` from a
    request or the login runner is never relied on.
  - Tests inject a recorder instead of running either command.
- `open-app:<id>`: opens the **containing folder** of the `.desktop` file with
  the desktop's file manager: `argv = files.file_manager(run) + [str(parent)]`,
  detached. (A folder path opens the folder itself.)
- `open-package:<name>`: resolve lazily with `pacman -Qlq <name>`; open the
  containing folder of the package's `.desktop` file under
  `/usr/share/applications` if it has one, else the containing folder of its
  main executable in `/usr/bin`, else the directory `/usr/share/<name>` or
  `/usr/lib/<name>`; fall back to the parent of the resolved path; detached
  with the file manager.
- `run:<id>`: launch the desktop app's argv like the launcher does (terminal
  apps wrapped with `kitty -e`), detached, without startup rules.
- `copy:<id>`: write the shell-quoted command (`shlex.join(argv)`) to the
  clipboard detached as `systemd-run --user --collect --quiet -- wl-copy --
  <text>` (or Hyprland's exec when available) so `wl-copy` keeps owning the
  selection after the oneshot service exits. `wl-copy --` receives the text as
  an argument, so no stdin is needed.

### Startup list and launch rules

- Stored as one JSON array in `apps.ini` (`startupApps`), written only by the
  settings page:
  `[{"id": "...", "workspace": 0, "monitor": "", "mode": "window"|"background", "delay": 0}]`.
  Order is array order; `workspace` 0 means current/none; `delay` is 0–60.
- Resolved at state generation / startup time from the current desktop entries.
- **Background catalog** (`BACKGROUND`), matched by desktop id stem or
  executable basename (case-insensitive):
  - Telegram Desktop (`org.telegram.desktop`, `Telegram`, `telegram-desktop`):
    append `-startintray`.
  - JetBrains Toolbox (`jetbrains-toolbox`): append `--minimize`.
  - elementary Mail (`io.elementary.mail`): append `--background`.
  - Spotify (`spotify`): no extra argument; its tray icon is the background.
  An app matches only if its id stem or exec basename is in the catalog;
  `background` in the state is true only for those.
- Launching one entry:
  - `argv` = desktop `Exec` argv (terminal wrapper if `Terminal=true`) +
    catalog background args when `mode == "background"`.
  - Hyprland rules when `hyprctl` is available and a session exists:
    - window mode: `workspace = "<N> silent"` when a workspace is chosen;
      `monitor = "<output> silent"` when a monitor is chosen.
    - background mode: `workspace = "special:vitrail-background silent"`
      (plus the monitor rule when chosen), whether or not a flag was appended.
  - Dispatch with `hyprctl dispatch 'hl.dsp.exec_cmd("<cmd>", { ... })'`,
    escaping every value with `hyprsettings.lua_string`; `<cmd>` is
    `shlex.join(argv)`.
  - Without Hyprland (no `hyprctl` / no instance), the rules cannot apply:
    launch `argv` through `systemd-run --user --collect --quiet -- <argv>`
    (the detachment rule) and log that the workspace/monitor/background rule
    was skipped.
- `vitrail-software autostart` (login): iterate the startup list in order,
  sleeping each entry's `delay` before launching; skip missing entries; log
  each launch.
- `test-startup:<id>`: runs the same launch (workspace, monitor, mode) with no
  delay, so the user can verify without logging out.
- Avoid double start: matching between an XDG autostart entry and a launcher
  app is by **desktop id only** (same file name). When the page adds an app to
  the startup list and an enabled XDG entry has that id, the page also sends
  `autostart-toggle:<file>:off`. "Use in My apps" on a system entry is shown
  only when `state.apps` has an entry with the same desktop id (system entries
  with no launcher app keep only their switch), and does the same: append to
  `startupApps` + send `autostart-toggle:<file>:off`.

### XDG autostart entries

- Sources: user `~/.config/autostart` and system dirs `${XDG_CONFIG_DIRS}`
  default `/etc/xdg/autostart`. The user file shadows a system file of the
  same name (merge fields for display).
- Skip entries whose `OnlyShowIn`/`NotShowIn` do not match the current
  `XDG_CURRENT_DESKTOP` (colon-separated list, e.g. `Hyprland`); skip
  `NoDisplay`? No: show NoDisplay entries too (they are still startup
  entries), grouped under the same list with source label.
- `enabled` = `Hidden` is not true **and** `X-GNOME-Autostart-enabled` is not
  `false`.
- `autostart-toggle:<file>:<on|off>`:
  - user entry: off sets `Hidden=true`; on clears `Hidden` (removes the line or
    sets it false) **and** removes/sets `X-GNOME-Autostart-enabled=true` when
    the file had `X-GNOME-Autostart-enabled=false`. Other lines are preserved.
  - system-only entry: off writes a user override copy of the system entry
    with `Hidden=true`; on deletes that override file. If the system entry
    itself carries `Hidden=true` or `X-GNOME-Autostart-enabled=false`, on
    instead writes a full user copy with both flags cleared (the user file
    shadows the system one).
  - After any change run `systemctl --user daemon-reload` (best effort; the
    change takes effect at the next login).
- Login service also declares `Wants=xdg-desktop-autostart.target` so enabled
  entries start on Hyprland (nothing in the current session pulls that target).

### Default apps

Rows and MIME types:

| key | MIME types | candidate category |
|---|---|---|
| `browser` | `x-scheme-handler/http`, `x-scheme-handler/https`, `text/html` | `WebBrowser` |
| `mail` | `x-scheme-handler/mailto` | `Email` |
| `files` | `inode/directory` | `FileManager` |
| `terminal` | `x-scheme-handler/terminal` | `TerminalEmulator` |
| `music` | `audio/mpeg`, `audio/flac`, `audio/ogg`, `audio/x-vorbis+ogg` | `AudioPlayer` |

- Current value: `xdg-mime query default <first mime>` (empty = none).
- Options: `{ key: "", label: apps.defaults.none }` first, then the desktop
  entries whose `Categories` contain the row's category (the current entry is
  always included even if its category differs), sorted by name.
- "None" means "no default configured": it is selected when the query returns
  empty and selecting it sends nothing (no request; an existing default is not
  cleared).
- Write: validate the row key and that the chosen id is a non-empty known
  desktop entry, then `xdg-mime default <id> <mime>` for each MIME type in the
  row.

### Flatpak permissions

- Apps: `flatpak list --app --columns=application,name,version,installation`
  (LC_ALL=C); read effective permissions with
  `flatpak info --show-permissions <app-id>` (`[Context]` section,
  semicolon-separated values for `shared`, `sockets`, `devices`, `filesystems`;
  filesystem entries are matched by their base before `:ro`/`:rw`).
- Permission table:

| key | metadata | on | off |
|---|---|---|---|
| `network` | `shared` has `network` | `--share=network` | `--unshare=network` |
| `home` | `filesystems` has `home` | `--filesystem=home` | `--nofilesystem=home` |
| `host` | `filesystems` has `host` | `--filesystem=host` | `--nofilesystem=host` |
| `wayland` | `sockets` has `wayland` | `--socket=wayland` | `--nosocket=wayland` |
| `x11` | `sockets` has `x11` or `fallback-x11` | `--socket=x11` | `--nosocket=x11 --nosocket=fallback-x11` |
| `audio` | `sockets` has `pulseaudio` | `--socket=pulseaudio` | `--nosocket=pulseaudio` |
| `usb` | `devices` has `usb` or `all` | `--device=usb` | `--nodevice=usb` |

- Toggle: `flatpak override --user <on/off flags...> <app-id>`.
- Reset: `flatpak override --user --reset <app-id>` (this only clears the
  app's own overrides; Vitrail's global theme overrides without an app id are
  untouched).
- Only apps are listed, not runtimes or extensions.

### Hidden launcher apps

- State reads `$XDG_STATE_HOME/vitrail/launcher.json` (default
  `~/.local/state/vitrail/launcher.json`) `hidden` array; resolves ids to app
  rows when possible and keeps unresolved ids visible by id.
- "Show again" is not a backend request: the page writes the existing
  `launcherClear` preference with a new grammar
  `<nonce>:unhide:<percent-encoded-id>`.
- **One nonce scale for every launcher request**: `Date.now() * 1000 + counter`
  (microsecond-style). `LauncherPage.qml`'s "Clear history" and "Show hidden
  apps" buttons switch to the same scale (two expressions), so all requests
  share one monotonically increasing value; existing persisted
  `clearedAt` millisecond values are smaller and simply lose to the next
  request. `history.js` `applyRequest` keeps the single
  `nonce > state.clearedAt` gate and stores the winning nonce for every
  request (`clear`, `hidden` clear, `unhide`); `unhide` removes the decoded id
  from `hidden` and returns a new state. `LauncherStore` persists it as it
  already does. The page drops the row from its local hidden list immediately.
- Hiding stays in the launcher's own context menu.

### Request protocol

`apps.ini`: `appsRequest` (plain string) + `appsSeq` (integer counter, bumped
after writing the request). One request at a time (the page reuses the
existing one-request queue helpers from `shell/vpnqueue.js` or equivalent).

Plain request verbs (ids are percent-encoded by the page and decoded by
Python; no commas or quotes so QSettings never quotes the value):

```
refresh
run:<id>
copy:<id>
open-app:<id>
open-package:<name>
remove-app:<id>
remove-package:<name>
autostart-toggle:<file>:<on|off>
test-startup:<id>
defaults:<key>:<desktop-id>
flatpak-permission:<app-id>:<key>:<on|off>
flatpak-reset:<app-id>
clean-orphans
clean-flatpak
```

Each `apply` writes the refreshed state with `result = {verb, code, detail}`.
Uninstall/cleanup requests are sent only after the page's confirmation row;
"Test now", "Run", "Open location", "Copy command" execute immediately.

## Settings page: `shell/pages/AppsPage.qml`

- Category `apps`, group `system`, glyph `apps`, label `section.apps`
  (e.g. "Applications"), inserted before `plugins`.
- Properties: `palette`, `prefs`, `strings`, `configDir`; tab state
  (`installed` default, `startup`, `defaults`, `flatpak`), plus a
  `shell/appsview.js` helper library for filtering/sorting/formatting (size),
  request building (percent encoding) and the XDG-entry match for adopt.
- Reads `configDir + "/apps-state.json"` with XHR on load; polls on the same
  short timer as `ConnectionPage` while a request is in flight, and adopts the
  new document when `updated` changes. `result` drives a small status line
  (translated per verb/code, raw `detail` appended on failure).
- Components:
  - `VitrailTabs` with the four tabs.
  - **Installed**: `VitrailField` search; `Section` "Applications" (rows with
    icon image or `VitrailIcon` fallback, name, description, source/version,
    buttons: run, copy command, open location, uninstall / protected reason;
    inline `ConfirmRow` for uninstall); `Section` "Packages" (virtualised
    `ListView` for the ~500+ rows, same row pattern, package detail line);
    `Section` "Hidden in launcher" (hidden rows + "Show again"); `Section`
    "Cleanup" (orphans count + clean with confirmation; unused Flatpak
    runtimes + clean with confirmation). Search filters both groups.
  - **Startup**: `Section` "My startup apps": add selector (`VitrailSelect`
    with launcher apps not already in the list) + list of entries. Each row:
    app icon/name, up/down buttons (disabled at ends), workspace select
    (None, 1–10), monitor select (Auto + state.monitors), mode select
    (Window, and Background only when `background` is true; a hint explains
    background is only offered for tray-capable apps), delay field/spinner
    (0–60), "Test now" and remove. `Section` "System entries": rows with name,
    source label, enabled `VitrailSwitch`, and "Use in My apps".
  - **Default apps**: one `Section` with a `VitrailSelect` per row
    (browser, mail, files, terminal, music) with "None" included; selecting
    sends `defaults:<key>:<id>`; a help line explains it uses `xdg-mime`.
  - **Flatpak**: `Section` per app (or a list of app cards) with the seven
    `VitrailSwitch`es, a reset button with `ConfirmRow`; empty state message
    when no Flatpak app is installed.
  - Busy state disables actions while one request runs; `patience` timer frees
    the page if the apply service is not running.
- Page also bound to `--category apps` for the selftest category loop.

## Prefs, installer and service

- `vitrail/prefs.map`: new file
  ```
  apps appsRequest
  apps appsSeq
  apps startupApps
  ```
- `shell/Prefs.qml`: `Settings` block for `apps.ini` with these three
  properties and aliases (declaration/alias tests require all).
- `dots/.config/systemd/user/vitrail-settings.path`: add
  `PathChanged=%h/.config/vitrail/apps.ini`.
- `scripts/apply-settings.sh` + `scripts/lib/system.sh`: `apply_apps`
  (request + seq, stamped, calls `python3 -m vitrail.software apply
  "<request>"`).
- New `dots/.config/systemd/user/vitrail-apps-autostart.service`:
  ```
  [Unit]
  Description=Start the applications chosen in Vitrail at login
  Wants=xdg-desktop-autostart.target
  After=graphical-session.target xdg-desktop-autostart.target
  PartOf=graphical-session.target

  [Service]
  Type=oneshot
  TimeoutStartSec=0
  ExecStart=%h/.local/bin/vitrail-software autostart

  [Install]
  WantedBy=graphical-session.target
  ```
  `TimeoutStartSec=0` removes systemd's 90 s start timeout: entries may carry
  delays of up to 60 s each, applied cumulatively in order.
- `bin/vitrail-software`: bash wrapper putting the repo on `PYTHONPATH` and
  running `python3 -m vitrail.software "$@"` (like `bin/vitrail-monitors`).
- `install.sh`: link `vitrail-software`; enable
  `vitrail-apps-autostart.service` (like the VPN login rule); also
  `bin/vitrail-settings` writes the initial `apps-state.json`.
- `uninstall.sh`: remove the `vitrail-software` link and disable the new unit.
- `packages/base.txt`: add `polkit` (for `pkexec`); README runtime dependency
  row. `pacman` and `systemd-run` are base-system programs: add both to the
  scanner's `SYSTEM` set with comments; map `pkexec` to `polkit` in
  `PROVIDED_BY`; `flatpak`, `xdg-mime`, `xdg-open`, `wl-copy`, `kitty`,
  `hyprctl`, `systemctl` are already declared.
- `README.md`: `apps.ini` row in the preference-files table, runtime
  dependency row for `polkit`, short description of the Applications section
  and of `vitrail-software`; `docs/apps.md` gains the new section;
  `docs/manual-checks.md` gains manual checks (uninstall, autostart with
  workspace/background, system entry toggle, default app, Flatpak permission).
- `shell/search.js`: category `apps` + four tab entries; `tst_search.qml`
  expected list updated. `bar/launcher/actions.js` `PAGES` includes the new
  settings page.

## i18n keys (all six languages)

`section.apps`, `apps.tab.installed`, `apps.tab.startup`,
`apps.tab.defaults`, `apps.tab.flatpak`, `apps.search`,
`apps.installed.apps`, `apps.installed.packages`,
`apps.installed.expand`, `apps.installed.showMore`, `apps.installed.empty`,
`apps.installed.hidden`, `apps.installed.hidden.help`,
`apps.action.run`, `apps.action.copy`, `apps.action.open`,
`apps.action.remove`, `apps.action.show`, `apps.action.test`,
`apps.action.up`, `apps.action.down`, `apps.action.adopt`,
`apps.remove.confirm`, `apps.remove.done`, `apps.remove.failed`,
`apps.protected.help`, `apps.reason.protected`, `apps.reason.dependency`,
`apps.reason.required`, `apps.reason.unowned`,
`apps.source.pacman`, `apps.source.aur`, `apps.source.flatpak`,
`apps.source.local`, `apps.size`, `apps.dependency`,
`apps.cleanup`, `apps.cleanup.orphans`, `apps.cleanup.orphans.count`,
`apps.cleanup.orphans.confirm`, `apps.cleanup.flatpak`,
`apps.cleanup.flatpak.confirm`,
`apps.startup.title`, `apps.startup.add`, `apps.startup.add.placeholder`,
`apps.startup.empty`, `apps.startup.workspace`, `apps.startup.workspace.none`,
`apps.startup.monitor`, `apps.startup.monitor.auto`, `apps.startup.mode`,
`apps.startup.mode.window`, `apps.startup.mode.background`,
`apps.startup.mode.help`, `apps.startup.delay`, `apps.startup.missing`,
`apps.startup.system`, `apps.startup.system.help`,
`apps.defaults.help`, `apps.defaults.browser`, `apps.defaults.mail`,
`apps.defaults.files`, `apps.defaults.terminal`, `apps.defaults.music`,
`apps.defaults.none`, `apps.defaults.saved`,
`apps.flatpak.help`, `apps.flatpak.empty`, `apps.flatpak.reset`,
`apps.flatpak.reset.confirm`, `apps.flatpak.permission.network`,
`apps.flatpak.permission.home`, `apps.flatpak.permission.host`,
`apps.flatpak.permission.wayland`, `apps.flatpak.permission.x11`,
`apps.flatpak.permission.audio`, `apps.flatpak.permission.usb`,
`apps.busy`, `apps.refresh`, `apps.result.done`, `apps.result.failed`,
`apps.result.refused`.

## Tests

- `tests/test_software.py` (unittest, all runners/fixtures injected, temporary
  roots): desktop parsing and visibility; embedded `--option=%code` and
  trailing `--` post-processing; pacman `-Qi`/`-Ql` parsing and ownership;
  protected/dependency/required logic and the exact `PROTECTED` rules; orphans
  exclude protected packages; uninstall argv (pacman and Flatpak); XDG
  autostart parsing, applicability, toggle overrides (both `Hidden` and
  `X-GNOME-Autostart-enabled`), adopt readiness and daemon-reload; startup
  launch argv + background args + Hyprland dispatch string escaping +
  workspace/monitor/background rules + `systemd-run` fallback when no Hyprland;
  delay ordering with injected sleep; detachment (never plain Popen from a
  request); open-location opens the containing folder; defaults read/write and
  the "None" no-op; Flatpak permissions parsing/toggling/reset; orphans and
  unused cleanup commands; hidden-apps state reading; request parsing/percent
  decoding; state JSON shape and monotonic `updated`.
- `tests/qml/tst_apps_page.qml` + `tst_apps_view.qml`: filters/sorting/size
  formatting, request encoding, tab switching, busy/queue behaviour,
  confirmation flow, startup add/remove/order/workspace/mode/delay, hidden
  "Show again" writes `launcherClear` with the new nonce scale and grammar,
  system entry toggle request, adopt only with a matching app, defaults
  select, Flatpak permission toggle/reset.
- `tests/qml/tst_launcher_state.qml`: `applyRequest` with the shared nonce
  scale for clear, clear-hidden and unhide; `LauncherPage` expressions use the
  same scale.
- `tests/qml/tst_search.qml`: new category/tabs indexed.
- `tests/test_prefs_map.py` / README tests: `apps.ini` keys, declarations,
  aliases, README row, path unit lines.
- `tests/test_i18n.py`: same keys in all six languages; new keys exist.
- `tests/test_dependencies.py`: `pacman` in base/system, `pkexec` -> `polkit`
  declared; README mentions `polkit`.
- `tests/test_docs.py`: any documented command exists.
- `tests/install_test.sh` / `uninstall_test.sh`: `vitrail-software` linked and
  the new unit enabled/disabled (add cases beside the VPN unit's).

## Gates

```
python -m unittest discover -s tests -p 'test_*.py'
ruff check .
bash tests/qml_smoke.sh
bash tests/install_test.sh
bash tests/uninstall_test.sh
```

## Calls made (for review)

- **Name**: `vitrail/software.py` / `vitrail-software`, because `apps.py`
  already owns Flatpak/Firefox theming.
- **Privileges**: reuse the bar's Polkit agent through `pkexec`, no new
  password dialog.
- **Background**: only the catalog (Telegram, Toolbox, Mail, Spotify);
  background launches also hide any window on `special:vitrail-background`
  (`silent`); clicking the tray icon can show the window on the monitor.
- **Systems entries**: pulling `xdg-desktop-autostart.target` from the new
  unit so they actually start in this Hyprland session; toggles take effect at
  the next login.
- **Adopt**: adding an app to My apps disables its XDG entry to avoid double
  start; removing it does not re-enable the XDG entry.
- **Hidden apps**: "Show again" uses the existing `launcherClear` request
  with a `:unhide:` suffix; no direct writes to `launcher.json`. All launcher
  requests (including the two existing clear buttons) move to one nonce scale,
  `Date.now() * 1000 + counter`.
- **Processes outlive the oneshot services**: launches go through the Hyprland
  dispatcher when available, else `systemd-run --user --collect --quiet`; no
  bare `Popen` from a request or runner.
- **Open location** opens the containing folder of the `.desktop` file or
  package path, not the file itself.
- **Protected packages** are a fixed list plus `linux-*`, also excluded from
  orphan cleanup.
- **Default apps "None"** only reflects "no default"; it does not clear an
  existing default.
- **Exec parsing** post-processes in `software.py` (drops `--option=%code`
  tokens and a trailing `--`); `vitrail.files.exec_argv` stays unchanged.
- **Cleanup**: both pacman orphans and Flatpak unused runtimes live in the
  Installed tab; orphans list is precomputed and protected-filtered, Flatpak
  has no precomputed count.
- **Uninstall** is per row with inline confirmation; pacman uses `-Rns
  --noconfirm` via `pkexec`, Flatpak uses its own polkit helper.

## Limits

- Background mode only knows the four catalogued apps; a new tray app needs an
  entry in `BACKGROUND` (data, no UI change).
- Workspace/monitor rules rely on Hyprland 0.57's Lua dispatcher
  (`hl.dsp.exec_cmd`); without Hyprland, apps still launch through
  `systemd-run --user` but without workspace/monitor/background rules.
- System XDG entries without a matching launcher app can only be toggled, not
  added to the ordered list.
- The default-app rows only cover the five listed roles and MIME groups;
  other MIME associations stay in the user's `mimeapps.list`.
- Flatpak permission display uses the effective metadata merged from the app
  and user overrides; global system overrides are not editable here.
- pacman protection is a curated list plus `Required By`/dependency checks; it
  is not a full dependency solution.
