# Vitrail

Dotfiles and a desktop layer for Arch Linux built around Hyprland.

A *vitrail* is a single stained-glass window made of many colored panes: one
visual identity, one material, many compositors.

## Intent

- **One system, many compositors.** Configuration is written once and adapted
  to the detected compositor.
- **Material + Liquid Glass, with judgement.** Real transparency, blur and
  worked animations, not stacked effects.
- **Qt for the interface.** Our own Qt/QML tools to manage theme, windows, bar
  and settings without editing files by hand.

## Install

The installer is plain bash: a fresh Arch system has no Python, so nothing
else can be required.

### Without cloning by hand

```sh
curl -fsSL https://raw.githubusercontent.com/jdgn94/vitrail/master/bootstrap.sh | bash
```

`bootstrap.sh` shallow-clones (or updates) the repository in
`~/.local/share/vitrail` and runs the installer there. `VITRAIL_REPO` overrides
the remote (an SSH URL, a fork) and `VITRAIL_HOME` the checkout's place.
Nothing is installed outside `$HOME`, `~/.local/bin` and the package manager.

### From a checkout

```sh
./install.sh          # interactive
./install.sh --dry-run
./install.sh --yes --compositor hyprland --aur yay
```

The installer records where it installed from, the commit and the choices in
`~/.local/share/vitrail/install.json`; `vitrail update` replays them.

The interactive flow uses the keyboard only:

| Key | Action |
|---|---|
| `↑` / `↓` (or `j` / `k`) | move |
| `space` | toggle the checkbox |
| `enter` | accept the selection |

It asks for the AUR helpers (`yay`, `paru`, `pikaur`; several are fine), shows a
full summary, and only writes after you confirm. Hyprland is the only desktop,
so it is not a question.

The optional assets are a checklist: wallpapers, animated wallpapers, cursor
themes and app icon packs, each with its size and only the wallpapers checked.
Without a terminal, the same choice is a flag:

```sh
./install.sh --yes --assets=images,animated,cursors,icons
./install.sh --yes --assets=cursors,icons
./install.sh --yes --assets=none
```

Omitting `--assets` keeps the old unattended behaviour: every wallpaper folder,
no cursor or icon packs. Cursor and icon packs are validated and copied to
`~/.local/share/icons`, never to the system's `/usr/share/icons`; an existing
theme of the same name moves to `.vitrail-backups/` first. The folders, the
pack layout and the licence rule are in [`docs/assets.md`](docs/assets.md).

niri is not part of Vitrail: the project needs compositor-side rounding, blur
and per-focus opacity, which niri does not provide.

What it does:

1. Verifies the system is Arch or a derivative.
2. Installs the complete official package manifest with
   `pacman -S --needed`. The manifest is the same on your machine as on a clean
   system: packages you already have are skipped, never removed from the list.
3. Installs the chosen AUR helpers, bootstrapping them with `git` + `makepkg`
   when no helper exists yet, then installs the packages listed in `aur.txt`.
4. Links `dots/**` into `$HOME`, one file at a time.
5. Imports the chosen optional assets: wallpapers through the wallpaper
   importer, cursor and icon packs after validating their `index.theme` and
   content.
6. Moves anything it is about to overwrite into `.backup/<timestamp>/`.

It never deletes: if a directory is in the way, it stops and says so.

## Update

```sh
vitrail update --check   # installed commit, remote commit, behind or not
vitrail update           # fetch the branch, move the checkout, reinstall
```

`vitrail update` reads the install record, compares the installed commit with
`origin/<branch>` (`git ls-remote`), and when they differ it fetches that branch,
moves the checkout to it and re-runs `install.sh --yes` with the recorded
compositor, AUR helper and VPN choices. The installer is idempotent, so this
also picks up packages, units and new symlinks.

Safety: the update refuses when the checkout has local changes (commit them, or
`--force` to discard them), never touches `~/.config` (preferences, wallpapers
and the palette live there), and `--dry-run` shows the installer's plan without
changing anything. A checkout that is not a git clone (a tarball or a manual
copy) has no remote: `vitrail update` reports it and does nothing.

## Applications

**Settings → Applications** manages the launcher's apps and installed packages
(open location, run, copy command, uninstall with the bar's Polkit dialog,
hidden-again apps, orphan cleanup), an ordered login startup list with
workspace, monitor, window/background mode and delays (`apps.ini`,
`vitrail-software autostart` from `vitrail-apps-autostart.service`), the XDG
autostart entries, default apps (`xdg-mime`) and Flatpak user permissions. The
window reads `~/.config/vitrail/apps-state.json` and asks through
`vitrail-software apply`; see [docs/apps.md](docs/apps.md).

## Runtime dependencies

Every program Vitrail starts at runtime is declared in `packages/*.txt`, which
`install.sh` installs, and checked by `tests/test_dependencies.py` (it scans
`bar/`, `kit/`, `shell/`, `scripts/`, `vitrail/` and the Hyprland config for
the programs they call). Adding a call to a new program means adding its
package to the manifest and a row here.

| Package | Provides | Used for |
|---|---|---|
| `hyprland`, `hyprlock` | `hyprctl`, `hyprlock` | compositor control, the keybind cheatsheet, lock screen |
| `quickshell`, `qt6-declarative` | `quickshell`, `qml6` | the bar and the settings window |
| `matugen` | `matugen` | Material palette from the wallpaper |
| `ffmpeg`, `imagemagick` | `ffmpeg`, `ffprobe`, `magick` | wallpaper import and optimisation |
| `networkmanager` | `nmcli` | wired profile, network popout |
| `glib2` | `gsettings` | GTK light/dark |
| `kitty` | `kitty` | terminal, launcher `>` mode |
| `fontconfig` | `fc-list`, `fc-match` | the installed font families the Fonts page offers, the monospaced face the ascii effect draws with |
| `libqalculate` | `qalc` | launcher calculator and conversions (`=`) |
| `plocate`, `fd` | `plocate`, `fd` | launcher file search (`/`); `plocate-updatedb.timer` is enabled by the installer |
| `cliphist`, `wl-clipboard`, `wtype`, `hyprpicker` | `cliphist`, `wl-copy`, `wl-paste`, `wtype`, `hyprpicker` | launcher clipboard history (`;`), the clipboard panel (`Mod+V` history, `Mod+.` emojis, `Mod+P` colours, `Mod+Shift+P` pick from screen), and pasting a pick into the focused window |
| `xdg-utils` | `xdg-open`, `xdg-mime` | opening files, folders and links; finding the desktop's file manager |
| `xdg-desktop-portal-phosh` | the FileChooser portal backend | every open/save dialog, drawn by Phosh's GTK 4 chooser: the settings window's, and a GTK 3 app's through `GTK_USE_PORTAL=1` (`dots/.config/xdg-desktop-portal/hyprland-portals.conf`) |
| `xorg-xrdb` | `xrdb` | the cursor theme for X11/XWayland apps |
| `flatpak` | `flatpak` | the sandbox overrides that let Flatpak apps read the theme, and the pending Flatpak updates (`remote-ls --updates`) |
| `polkit` | `pkexec` | the Applications page removes packages as root through the bar's Polkit dialog (`vitrail/software.py`) |
| `pacman-contrib` | `checkupdates` | pending repository updates for the bar's updates snapshot (`vitrail/updates.py`), with a temporary database and no root |
| `paru`, `yay` | `paru`, `yay` | the AUR helper the user installed: AUR updates (`-Qua`) and `-Sua`; Vitrail does not package AUR helpers |
| `btrfs-progs` | `btrfs` | the snapshot `vitrail update` takes on a btrfs root |
| `nautilus` | the file manager | "open folder" and "open file" of a download, with the desktop's own choice read from `xdg-mime` (Nautilus is the fallback installed with Vitrail) |
| `gnome-calendar`, `gnome-online-accounts` | `gnome-calendar` | opening the calendar app from the Calendar widget and syncing Google, Microsoft 365 / Outlook, Nextcloud and CalDAV accounts into local `.ics` feeds |
| `gtk3` | `gtk-launch` | fallback launcher for desktop shortcuts when an entry is not in `DesktopEntries` |
| `gtk4`, `python-gobject` | `gi.repository.Gdk` | the clipboard's styled re-copy (`vitrail/richclip.py`): a small helper owns the clipboard with text and HTML together, since `wl-copy` offers one type |
| `python-dbus`, `python-gobject` | — | the downloads watcher (`vitrail/downloads.py`): a notification per download and the buttons that cancel, delete or open it |
| `wireplumber`, `playerctl`, `brightnessctl` | `wpctl`, `playerctl`, `brightnessctl` | media keys, laptop panel brightness |
| `pipewire`, `libpulse` | `pw-dump`, `pw-cli`, `pactl` | the volume popup's snapshot of sinks, sources and playback streams (`vitrail/audio.py`), moving a stream to another output, and the privacy snapshot (`vitrail/privacy.py`): which application captures the microphone, the camera or the screen, and cutting a stream off |
| `cava` | `cava` | the audio visualiser's spectrum (`vitrail/visualiser.py`), written to the background layer |
| `ddcutil` | `ddcutil` | brightness of external monitors over DDC/CI (OSD); needs `/dev/i2c-*` access, set up by the installer |
| `hyprsunset` | `hyprsunset` | night light (colour temperature and schedule) in the brightness popup |
| `grim` | `grim` | the frozen screen of every monitor, and the area the overlay draws |
| `wf-recorder` | `wf-recorder` | screen recording from the panel, stopped from the bar |
| `tesseract`, `tesseract-data-eng`, `tesseract-data-spa` | `tesseract` | the capture overlay's "Copy text", the text detection that enables its buttons, and Translate's reading (OCR, local only); only the installed language data are used, so add `tesseract-data-<lang>` for more |
| `zbar` | `zbarimg` | the capture overlay's QR / bar code button: finds a code in the selection (local) and reads it |
| `translate-shell` | `trans` | the capture overlay's Translate (`trans -b :<language>`; sends the text to Google Translate online) |
| `pciutils` | `lspci` | GPU vendor detection in the installer and `vitrail doctor` |
| `networkmanager`, `bluez-utils`, `wireplumber`, `power-profiles-daemon` | `nmcli`, `bluetoothctl`, `wpctl`, `powerprofilesctl` | the panel's quick toggles, the bar's network and power-profile popups, and the settings window's Connection page (networks, Bluetooth and power profile; `vitrail.network`: Wi-Fi, Bluetooth and VPN state and requests) |
| `upower` | UPower's D-Bus service and `upower` | the battery chip's charge, state and time left (Quickshell's UPower service), and the peripherals' batteries (`vitrail/battery.py`: `upower -e`, `upower -i`) |
| `udisks2` | `udisksctl` | mounting, unmounting and ejecting removable drives from the Disks popup, as the user (no root or password); `lsblk` (from the base system's `util-linux`) lists them (`vitrail/disks.py`) |
| `awww`, `mpvpaper` | `awww`, `awww-daemon`, `mpvpaper` | still wallpapers with transitions (awww) and animated ones (mpvpaper with VA-API) |

`vitrail-vpn` comes from the VPN module (`vpn/`), not from the manifest.
`ping` (iputils, in the Arch `base` group, so not in the manifest) measures the
latency of each VPN connection for the VPN tab and for the automatic choice of
the best one. Open and save dialogs are the FileChooser portal's, served by
`xdg-desktop-portal-phosh` (`packages/base.txt`, selected by
`dots/.config/xdg-desktop-portal/hyprland-portals.conf`): the settings window's
own dialog, and every GTK 3 app's — the browser's included — which reaches the
portal through `GTK_USE_PORTAL=1` in `hyprland.lua`. One dialog, in the
wallpaper's GTK 4 colours, the same one a download shows.

## VPN

`vpn/` is the domain-based split tunnel imported from Vitrail: OpenVPN,
dnsmasq, nftables and policy routing. The installer drives it:

```sh
./install.sh --vpn split   # only the listed domains go through the tunnel
./install.sh --vpn full    # everything except the excluded domains
./install.sh --vpn none    # leave networking untouched (default unattended)
```

In the interactive installer it is a radio menu after the package questions.
Credentials live in a private sqlite vault (`~/.config/vitrail-vpn/vault.db`,
mode 600) and never in the repository; `vpn/.gitignore` blocks `*.ovpn` and
`vault.db`.

The tunnel is vitrail-vpn's own **system unit**
(`vitrail-vpn@<id>.service`, started by `vitrail-vpn connect`, with
`Restart=on-failure`), never a child of Vitrail: stopping or restarting the bar
leaves the connection exactly where it was. The **login rule** is the
`vitrail-vpn-autostart.service` user unit (installed with the dotfiles and
enabled by `install.sh` when the VPN is installed): it runs
`vitrail-network autostart`, which connects the best connection while
`~/.config/vitrail-vpn/enabled` asks for it. As a unit, it does not depend on
the bar — the tunnel comes up after a login even if Quickshell never starts.
Logs: `journalctl --user -u vitrail-vpn-autostart` for the rule and
`journalctl -u "vitrail-vpn@*"` for the tunnel.

## Network

```sh
scripts/ensure-ethernet.sh
```

Marks the wired NetworkManager profile as autoconnect, priority 100 and
infinite retries, so the Ethernet link is always the one in use.

## Scrolling layout

Hyprland 0.56 ships the scrolling layout in core (`hyprscrolling` was merged),
so Vitrail only flips options:

```lua
hl.config({
  general = { layout = "scrolling" },
  scrolling = { column_width = 0.4, follow_focus = true, wrap_focus = false }
})
```

Windows → Layout exposes the switch, the default column width and both
behaviours. Turning it off returns to `dwindle`; nothing is restarted.

## Plugins

A plugin is a folder with `plugin.json` and a QML entry:

```json
{ "name": "hello", "version": "1.0.0", "entry": "Hello.qml" }
```

Installed in `~/.local/share/vitrail/plugins/<name>/`. `vitrail plugins index`
lists them, `vitrail plugins lock` pins them in
`~/.config/vitrail/plugins.lock.json`, and the Plugins page renders each entry
inside a card. See `examples/plugins/hello/`.

Plugins run inside the Vitrail process: **there is no sandbox**. Only install
code you trust.

## Style files

```sh
vitrail style show
vitrail style export --out my-style.json
vitrail style import my-style.json
```

A style carries `spacing`, `radius`, `blur`, `opacity` and `fontBase`, which is
what the Design page edits. Typography is a scale over `fontBase`, so one value
resizes the whole interface.

## Colors from an image

```sh
vitrail colors --image ~/Pictures/wall.png
vitrail colors --image https://example.com/wall.jpg --scheme vibrant --mode light
vitrail colors --image wall.png --out ~/.cache/vitrail/generated --reload
```

Accepts a local path or a URL (downloaded and cached in
`~/.cache/vitrail/wallpapers`). The engine is **matugen** (Material You); the
glass layer is computed by Vitrail.

- **Schemes:** `tonal` (default), `content`, `expressive`, `fidelity`,
  `vibrant`, `neutral`, `monochrome`, `rainbow`, `fruit-salad`, `smart`.
- **Mode:** `dark`, `light`, `smart` (picked from the image).
- **Contrast:** `--contrast -1..1`.

It writes themes for everything that supports live reload:

| File | Application |
|---|---|
| `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css` | GTK and libadwaita |
| `qt/vitrail.qss` + `qml/VitrailTheme.qml` | Qt Widgets and Qt Quick |
| `hypr/colors.conf` | Hyprland (`$vitrail_*`) |
| `terminal/kitty.conf` | kitty |
| `theme.json` | Material roles + glass tokens |

`theme.json` is the stable interface: the Qt GUI reads from it, never from
matugen directly.

### Window decorations

Vitrail asks for the smallest possible decoration:

- `QT_WAYLAND_DISABLE_WINDOWDECORATION=1` for Qt apps.
- `gtk-decoration-layout=:close` for the few GTK clients that still draw
  client-side decorations, so only a close button remains.

A close button drawn by Vitrail around another application's window is not
possible on Wayland: a client cannot frame another client's surface. Closing is
ours through `Mod+Q`.

### Applying settings

`scripts/apply-settings.sh` pushes the stored settings to the running session.
Hyprland 0.56 with a Lua config uses non-legacy parsers, where
`hyprctl keyword` is refused, so everything goes through `hyprctl eval`:

```lua
hl.config({
  general = { border_size = 2 },
  decoration = {
    rounding = 14,
    active_opacity = 0.97,
    inactive_opacity = 0.88,
    blur = { enabled = true, size = 6, passes = 3, ignore_opacity = false }
  },
  input = { follow_mouse = 1, kb_layout = "us,es", ... }
})
```

A legacy `hyprctl keyword` path is kept as a fallback for non-Lua configs.

The same block is also written to `~/.config/hypr/vitrail-settings.lua`
(`python3 -m vitrail.hyprsettings`, run by apply-settings even when Hyprland is
not running). `hyprland.lua` loads it right after its own defaults, so a login
starts with the saved keyboard layouts, borders, opacity and blur instead of the
shipped defaults. Without the file the defaults stand.

Glass is the only surface style that turns blur on. Solid keeps the opacity the
user chose but draws no blur, so a translucent window shows the wallpaper
unfiltered. Blur itself is a single configurable value (`blurStrength`).

Applying is automatic: `vitrail-settings.path` (systemd user unit) watches
every preference file (one `PathChanged=` each; the directory is not watched,
because apply-settings writes its own files there) and runs
`vitrail-apply-settings` on every change, so the panel is live without a button.

### Preference files

Preferences are split by area into `~/.config/vitrail/<file>.ini`, named after
the category of the settings window that shows the key.
[`vitrail/prefs.map`](vitrail/prefs.map) (`<file> <key>` per line) is the one
source of truth: `vitrail/prefs.py`, the bar (`bar/prefs.js`), the apply script
(`scripts/lib/ini.sh`) and `shell/Prefs.qml` all follow it, and
`tests/test_prefs_map.py` fails when a key is used that the map does not list,
the window declares it in another file, or the path unit watches another set.

| File | Keys |
|------|------|
| `appearance.ini` | `appearance`, `surfaceStyle`, `surfaceOpacity`, `radius`, `blurStrength`, `spacing`, `fontBase`, `uiIconFill`, `cursorThemeSplit`, `launchAnimation` (the drop that grows from an icon while an app starts), `lookPresets` (the saved looks of the desktop menu and the Presets page, one JSON array), `systemModes` (the system modes configuration, one JSON array), `activeModeManual` (manual system mode override id), `modeSnapshot` (pre-mode preferences snapshot restored on exit) |
| `bar.ini` | `barEdge`, `barScreens`, `barStyle`, `barMonitors`, `barLayout`, `panelLayout`, `desktopLayout`, `desktopSync`, `desktopMenu`, `barDragReorder`, `barSize`, `barOpacity`, `barOpacityFollow`, `frameStyle`, `frameSize`, `panelSize` (the notification panel's width), `notificationPosition`, `notificationMax`, `notificationDnd`, `notificationMuteUntil`, `notificationSnooze`, `notificationMuted`, `notificationUrgentApps`, `notificationUrgentBypass`, `notificationSnoozes`, `clipboardMax`, `clipboardPaste`, `clipboardRich` (copies keep their source's style), `clipboardPreview` (the history's hover card), `mediaStyle`, `mediaSliderStyle` (`wave`, `bar`, `bars`, `dots`, `glow`, `oneui`), `mediaAdaptiveColors`, `mediaIdleMode` (`show`, `compact`, `hide`), `mediaShowShuffleLoop`, `mediaShowTime`, `mediaShowAppChip`, `mediaShowArtist`, `mediaAnimateArt`, `mediaMarquee`, `mediaBgOpacity`, `mediaBarStyle` (`icon`, `pill`, `controls`, `nowbar`), `mediaBarShowArt`, `mediaBarShowArtist`, `mediaBarMaxWidth`, `mediaBarScrollAction` (`volume`, `track`, `none`), `mediaBarAdaptive`, `trayStyle`, `trayExpandSide` (`start`: left/up, `end`: right/down), `barBatteryChip`, `barBluetoothChip`, `barActiveOnly` (the bar elements that show only while they have something to say, a JSON array of ids), `workspacesMin` (the least workspace pills a block shows; a block never exceeds ten), `workspacesMax` (the total navigable range, in steps of ten), `workspacesArrows` (the arrows between workspace blocks), `workspacesEmpty` (what an empty workspace draws: `number` or `none`), `workspacesOccupied` (what an occupied workspace draws: `icon`, `number` or `none`), `workspacesNumerals` (`arabic`, `japanese`, `korean` or `roman`), `workspacesNotify` (pulse a workspace pill when an app on it receives a new notification), `overviewShowEmpty` (show empty workspace cards in the workspace overview), `overviewAllMonitors` (open the workspace overview on all connected monitors), `barKeyboard`, `osdKeys`, `osdKeyTime`, `osdHotZone`, `osdSize`, `osdStep`, `osdBrightnessStep`, `volumeStep` (the volume element's wheel step), `volumePercent`, `volumeHideSilent`, `updatesInterval` (minutes between checks), `updatesSources` (the sources the updates element checks), `updatesAurHelper` (`auto` or the helper to ask), `disksAutomount` (mount a newly plugged drive), `disksIgnore` (labels or UUIDs the disks element leaves alone, a JSON array), `disksBootMount` (labels, UUIDs or nodes of the internal drives mounted when the bar starts, a JSON array), `containersEngine` (the containers element's engine: `auto`, `docker` or `podman`), `containersPinned` (the containers pinned first in its popup, a JSON array of names), `peripheralsHide` (the peripheral kinds the battery element leaves out, a JSON array), `peripheralsLow` (the percentage below which it warns), `brightnessStep` (the brightness element's wheel step), `nightLightEnabled` (the night light switch), `nightLightTemperature` (kelvin), `nightLightSchedule` (off, fixed hours or sunset/sunrise, a JSON document), `resourcesInterval` (seconds between two readings of the resources sampler), `resourcesBar` (what the resources element shows: both, cpu, ram or numbers), `resourcesBarStyle` (`bars` or `arcs`), `resourcesPopupStyle` (`graphs` or `arcs`), `resourcesUnits` (auto, binary or decimal), `healthDiskThreshold` (the free space, in percent, under which a disk is a problem), `healthChecks` (the health checks that are on, a JSON array of services, disk, hyprland, doctor), `privacyWatch` (the kinds the privacy dot watches, a JSON array of microphone, camera, screen), `privacyDotColor` (the dot's palette role: error, primary or info), `marketSymbols` (the CoinGecko ids the market element shows, a JSON array), `marketCurrency` (`eur` or `usd`), `marketInterval` (minutes between market polls, never below the module's five-minute cache), `pomodoroWork`, `pomodoroRest`, `pomodoroCycles`, `timerMinutes`, `dashboardWidgets` (the clock's popup tabs, one JSON array in the order they appear: its own five widgets or any bar element with a popup; empty shows the five), `downloadsRecent` (how many finished downloads the downloads element's popup keeps), `downloadsDirs` (extra folders it watches, for torrents and downloaders that keep files elsewhere, a JSON array), `downloadsShowSeeding` (list torrents that are sharing in the popup and count them on the bar), `notesPopupMax` (how many notes the notes element lists, 1–20), `dndDefaultMinutes` (the Do Not Disturb element's remembered duration: 30, 60, or 0 for until tomorrow), `caffeineMinutes` (the caffeine element's remembered duration in minutes; 0 is until turned off), `netusageBar` (what the network usage element shows: both, down or up), `netusageUnits` (auto, binary or decimal, for its rates and today's totals), `healthDiskThreshold` (the free space, in percent, under which a disk is a problem), `healthChecks` (the health checks that are on, a JSON array of services, disk, hyprland, doctor), `privacyWatch` (the kinds the privacy dot watches, a JSON array of microphone, camera, screen), `privacyDotColor` (the dot's palette role: error, primary or info), `marketSymbols` (the CoinGecko ids the market element shows, a JSON array), `marketCurrency` (`eur` or `usd`), `marketInterval` (minutes between market polls, never below the module's five-minute cache), `pomodoroWork`, `pomodoroRest`, `pomodoroCycles`, `timerMinutes`, `dashboardWidgets` (the clock's popup tabs, one JSON array in the order they appear: its own five widgets or any bar element with a popup; empty shows the five), `downloadsRecent` (how many finished downloads the downloads element's popup keeps), `clipboardbarRecent` (how many of the newest copies the clipboard element's popup lists), `colorpickerColors` (the colour picker's recent colours, a JSON array of up to 24), `colorpickerRecent` (how many of them its popup lists), `lockscreenLayout` (the lock screen's placed widgets, one JSON document), `lockscreenSyncMonitors` (share one lock screen layout across monitors), `lockscreenSyncWallpaper` (follow the desktop wallpaper on the lock screen), `lockscreenVideoPause` (pause animated wallpapers while locked), `lockscreenBlur` (background blur strength on the lock screen, 0–12), `lockscreenDim` (background dim strength on the lock screen, 0.0–0.85), `lockscreenPrivacy` (hide sensitive widget details while locked), `lockscreenFieldStyle` (password field style: `outline`, `filled`, `pill`, `minimal`), `lockscreenFieldMask` (password masking: `shapes`, `dots`, `hidden`), `lockscreenCardStyle` (unlock card look: `glass`, `compact`, `transparent`, `spotlight`, `bento`, `bordered`), `lockscreenCardOpacity` (unlock card opacity, 0.0–1.0), `lockscreenFieldPlaceholder` (custom password placeholder text), `lockscreenShowUser` (show avatar and username on the unlock card), `lockscreenAvatarPath` (custom profile image path for the unlock avatar; empty uses `~/.face` or the primary icon fallback), `lockscreenAvatarShape` (`circle`, `rounded`, `cookie`, `clover`, `hexagon`), `lockscreenAvatarSize` (`sm`, `md`, `lg`), `lockscreenAvatarLayout` (`top`, `left`, `right`), `lockscreenAutoLock` (automatically lock after inactivity), `lockscreenTimeout` (idle seconds before auto-locking), `aodEnabled` (enable Always-On Display when idle), `aodLayout` (the Always-On Display's placed widgets, one JSON document), `aodSyncMonitors` (share one Always-On Display layout across monitors), `aodBrightness` (Always-On Display brightness, 0.25–1.0), `aodPrivacy` (hide sensitive widget details on Always-On Display), `aodTimeout` (idle seconds on the lock screen before Always-On Display appears), `displayOffEnabled` (turn off monitors via DPMS after inactivity), `displayOffTimeout` (idle seconds before turning off displays), `idlePowerAction` (final PC power action after extended inactivity: `none`, `suspend`, `hibernate`, `poweroff`), `idlePowerTimeout` (idle seconds before running the final PC power action), `screensaverEnabled` (enable the screensaver), `screensaverStyle` (active screensaver visual style or `random`), `screensaverTimeout` (idle seconds before the screensaver starts, 30–1800), `screensaverScope` (`static` per-monitor static detection or `all` monitors), `screensaverPalette` (`theme`, `mono` or `vivid`), `screensaverSpeed` (animation speed multiplier, 0.5–2.0), `screensaverShowClock` (show clock and date overlay on the screensaver), `screensaverLockOnWake` (lock the session when waking from the screensaver), `calendarSources` (synced `.ics` calendar URLs and local paths, one JSON array), `calendarLocalAuto` (auto-discover local Evolution, Khal, and Vitrail `.ics` calendars), `calendarInterval` (minutes between calendar syncs; `0` for manual), `calendarFirstDay` (`monday` or `sunday`), `calendarWeekNumbers` (show ISO week numbers in the calendar grid) |
| `dock.ini` | `dockEnabled` (show it), `dockEdge` (`bottom`, `top`, `left` or `right`), `dockAutohide` (hide until the pointer reaches the edge), `dockAttached` (flush or floating), `dockMagnify` (`none`, `planet` or `individual`; old `scale`/`lift` read as planet), `dockMagnifyRange` (1–5, planet only), `dockMagnifyScale` (1.1–2.0), `dockPinned` (the pinned apps as one JSON array, in order), `dockWidgets` (reserved for the next phase) and `dockNotify` (highlight apps with unread notifications and show their count) |
| `wallpaper.ini` | `wallpaper`, `wallpaperDir`, `wallpaperType`, `wallpaperSelection`, `wallpaperInterval`, `wallpaperOrder`, `wallpaperImport`, `wallpaperRemove`, `wallpaperEffect`, `wallpaperEffectDetail`, `wallpaperPauseFullscreen`, `wallpaperTransition`, `wallpaperTransitionTime`, `wallpaperMonitors`, `systemColor`, `lockscreenWallpaper`, `wallpaperLight`, `wallpaperSplit`, `wallpaperLightType`, `wallpaperLightSelection` (`wallpaperSeed`: legacy) |
| `background.ini` | `visualiserEnabled`, `visualiserVariant`, `visualiserHeight` |
| `windows.ini` | `windowLayout`, `visibleColumns`, `followFocus`, `wrapFocus`, `borderWidth`, `opacityFocused`, `opacityUnfocused` |
| `monitors.ini` | `monitorOverrides` |
| `input.ini` | `keyboardLayouts`, `keyboardSwitch`, `numlockOnStart`, `focusFollowsMouse` |
| `terminal.ini` | `terminalScheme`, `terminalPadding`, `fontSize`, `tabStyle`, `tabIcons`, `tabNumbers` |
| `sound.ini` | `soundOutputApps`, `soundInputApps`, `soundFocusApps`, `soundStep` |
| `colors.ini` | `colorScheme`, `colorContrast`, `colorTheme`, `customColorThemes` |
| `fonts.ini` | `fontSystem`, `fontConsole`, `uiIcons`, `iconTheme`, `iconAdaptive`, `iconFill`, `iconImport`, `iconRemove`, `cursorTheme`, `cursorThemeLight`, `cursorThemeDark`, `cursorImport`, `cursorRemove`, `cursorAdaptive`, `cursorMonochrome`, `cursorSize`, `cursorSpinner` |
| `capture.ini` | `captureDir`, `captureRecordDir`, `captureRecordAudio`, `captureRecordRegion`, `captureAnimation` (the selection glides like a drop), `editorTool` (the tool the capture editor opens with), `editorRemember` (start each tool from the options last used), `editorOptions` (those options, written by the editor), `captureAi` (the Ask AI button and `I` key), `ocrLanguages` (tesseract codes for Copy text, e.g. `spa+eng`; empty follows the system language plus English), `captureDetect` (look for text and codes in the selection to enable Copy text, Translate and QR), `capturePaletteSize` (how many colours the `C` palette shows, 3-10), `translateTarget` (Translate's language code; empty follows the system language) |
| `launcher.ini` | `launcherEngine`, `launcherBangs`, `launcherModes`, `launcherView`, `launcherClear` |
| `language.ini` | `language`, `languageSystem` |
| `datetime.ini` | `timezone`, `ntp`, `clockFormat`, `clockAmPm`, `dateFormat`, `dateFormatCustom`, `clockWidgetStyle`, `clockFont`, `clockWeight`, `clockItalic`, `clockAnalogBg`, `clockAnalogHands`, `clockBgOpacity`, `clockAnalogMargin`, `clockShowDate`, `clockShowSeconds` |
| `connection.ini` | `connectionRequest`, `connectionSeq` (the Connection page's request, run once per counter value), `networkMetrics` (the bar's latency and traffic line) |
| `apps.ini` | `appsRequest`, `appsSeq` (the Applications page's request, run once per counter value), `startupApps` (the ordered login startup list, one JSON array) |
| `weather.ini` | `weatherLocation` (the city; empty follows the IP's guess), `weatherUnits` (`metric` or `imperial`), `weatherCities` (the popup's city switcher, one JSON array), `weatherInterval` (minutes between snapshots) |
| `misc.ini` | `selftest` (written by the smoke test), `quickNotes`, `dailyHabits` (daily habits tracker JSON array), `countdownEvents` (countdown events JSON array), `worldClockCities` (world clock cities JSON array), `desktopShortcuts` (quick-launch shortcuts JSON array), `clipboardColors`, `pomodoroState`, `timerState` (the clock widgets' running state) and any key the map does not list |

The VPN keeps its own document outside these files, in a folder of its own:
`~/.config/vitrail-vpn/settings.ini` (`vpnSettings`: which connections the
automatic choice may use) and `~/.local/share/vitrail-vpn/` (the OpenVPN files
Vitrail copied there). Both are created 0700, their files 0600, and they follow
`$HOME`: every system user has its own document, files and rules, and the
migration moves the old `vpnSettings` out of `misc.ini` once.

A key shared by several pages (`radius`, `blurStrength`, `surfaceStyle`,
`surfaceOpacity`) lives with the page that owns it, Appearance. To add a
preference: add its line to `prefs.map`, declare it in `shell/Prefs.qml` (the
file's `Settings` plus an alias), and read it by key everywhere.

**Migration.** A single `settings.ini` from before the split is divided into
these files the first time `vitrail-apply-settings`, `bin/vitrail-settings` or
the bar runs (`vitrail migrate`). It is serialised with a lock, writes each file
atomically (a file already split keeps its values), and renames the old file to
`settings.ini.before-split` last, so it can be re-run after an interruption.
The old file is removed rather than replaced by a pointer: nothing reads it
any more, and a stale one would suggest two sources of truth.

## Settings window

```sh
./bin/vitrail-settings
```

Qt 6 / QML panel that edits the preference files in `~/.config/vitrail/` immediately.

- **VitrailSurface** is the base container. `solid` uses the alpha you set and
  nothing else; `glass` lowers the alpha and adds a light edge. Real backdrop
  blur comes from the compositor, so the window itself stays transparent.
- **Theme:** light, dark or auto (auto follows the clock for now).
- **Palette:** taken from the wallpaper scheme produced by `vitrail colors`.
- **Navigation:** a collapsible category rail on the left; each category opens
  its own screens as subcategory tabs on the right.
- **Appearance:** theme and surface material.
- **Presets:** the three looks Vitrail ships (Glass, Charcoal, Vivid) and the
  looks saved from the desktop menu or from this page. A look keeps the theme,
  palette scheme and contrast, system colour, surface and shape tokens, the
  wallpaper effect, and the picture on screen — never the rotation queue.
  Apply, save the current look, rename and delete; the same document
  (`appearance.ini` `lookPresets`, `kit/presets.js`) drives the desktop menu.
- **Fonts & icons:** three tabs (Text, Icons, Cursor) over the lists this
  machine has (`fc-list`, `/usr/share/icons`): one system font for the apps
  and the shell, the console font, the shell's Material Symbols family
  (outlined or container), the GTK/Qt icon pack, and the cursor pack with its
  size. Each choice opens a
  mosaic of everything installed — "Aa" in each family, eight icons per pack,
  eight real cursors per theme — with a search box and the name under every
  cell (`kit/VitrailPicker.qml`); the dialog is sized by its content and the
  trigger shows the chosen one. The application-icon and cursor triggers are
  large preview cards (the mosaic and the name) that open the same dialog. The
  cursor is one list of the installed packs; outside it, **Adaptive** tints the
  chosen pack with the wallpaper's palette and **Monochrome** drops the accent
  (one ink for every shape, `surface` for the rim). A cursor-per-theme switch
  turns the cursor into one shared picker or two large light/dark pickers; an
  empty choice follows the shared pack. Every choice is applied through the one
  name `vitrail-cursor` in `~/.local/share/icons/`, so a pack change rewrites
  what that name contains instead of renaming it (`vitrail/cursor.py`). The
  authoring guide — what makes a pack tint well, the Xcursor layout, and what
  each part of the session picks up live (X11 included, and the apps that need
  a restart) — is `docs/cursors.md`. The cursor picker imports a validated
  `.zip` (an Xcursor theme) into `~/.icons` and deletes a user pack; the
  generated `vitrail-*` themes and the system packs are never deleted.
  On the Icons tab one picker lists the installed packs. **Adaptive** recolours
  the folder icons with the palette — a **solid** accent body by default (the
  exact system colour, for every pack), a **light** body, or the pack's own
  shading — while every other icon is inherited
  (`vitrail-icons-<pack>`, `@light`, `@solid`, `vitrail/icons.py`). The
  generated theme carries the pack's directory metadata so GTK actually uses
  it, keeps each special folder's own symbol, and gives the symbolic folder
  icons the system colour too. The picker imports a validated `.zip` into
  `~/.local/share/icons` (with a backup when it replaces an existing pack) or
  deletes a pack that lives in the user's own folders; `docs/icons.md` is the
  authoring guide.
  **Flatpak and Firefox** get the same palette: `vitrail/apps.py` grants the
  sandbox read access to the theme folders and writes Firefox's `user.js` and
  `chrome/userChrome.css`; see `docs/apps.md`.
- **Capture:** the bar's camera button and the panel's widgets slot open the
  capture overlay (`vitrail/capture.py`, `vitrail-capture`): the screen is
  frozen into one PNG per monitor, the area is dragged and resized with eight
  handles (across monitors too) and a toolbar outside it offers the actions —
  `Enter` or `Ctrl`+`C` copies the picture (`Enter` records instead in record mode), `G` or `Ctrl`+`S` saves it, `A` opens it in the editor (below), `R`
  records that area with `wf-recorder` (one monitor: an area that
  crosses outputs is cut to the monitor it starts on), `T` counts down 3 or 5 seconds, `W`
  picks a window (a single click takes it), `F` takes the whole layout, `Esc`
  leaves; the selection is searched in the background (local, `tesseract` and
  `zbarimg`) so `O` copies its text, `L` translates it (`translate-shell`,
  online) on a card beside the area, and `Q` reads a QR or bar code (copied;
  the card opens a web link) — each only when there is text or a code; `C`
  shows a palette of the area's main colours on a card (ImageMagick, local;
  similar shades merged, the count is `capturePaletteSize`): a click on a swatch
  copies it into the `Super+P` colour history and the clipboard, the card's
  button takes them all (one hex per line); `P` pins the area as a floating glass window (drag, wheel zoom,
  `Ctrl`+wheel opacity, `Esc` or double click closes); and `I` asks Google about it: a question field opens beside the
  area and `Enter` opens the default browser on Google Lens with the picture
  and the question (a private page of the runtime folder posts them; the
  files are deleted after a minute). The **editor** (`A`; `bar/capture/Editor*.qml`) is a glass window centred on the
  area's monitor: pencil (`P`, with a highlighter mode), text (`T`, typed in
  place: `Enter` confirms, `Esc` cancels), shapes (`F`, rectangle or ellipse,
  with or without fill) and arrows (`A`, one or two heads, solid or dashed),
  each with its colour (six swatches and one of your own), width and options;
  undo and redo (`Ctrl`+`Z`, `Ctrl`+`Shift`+`Z`) take one element at a time; the
  view zoom (`Ctrl`+`+`, `Ctrl`+`-`, `Ctrl`+`0`) never changes the saved picture;
  **Copy** (`Ctrl`+`C`) and **Save** (`Ctrl`+`S`, into the screenshots folder)
  draw the picture and its marks at the area's own pixel size, and `Esc`
  discards (it asks first when something would be lost). Bar → Capture sets
  the tool it opens with and whether it remembers the last options of each
  tool. The saved file is
  composed from the frozen images with `magick`, so it is exactly what the
  overlay showed. The bar shows a red chip while a recording runs; the folders
  and the audio flag live in `capture.ini`. Letters are plain keys (`Ctrl`+`C` is copy, never the palette; on a card it copies the card's
  content), and every action says what it did in a notification: screenshot copied (with its size) or saved (with its path), editor result (saved or copied), area pinned, countdown started,
  recording started and saved (with the file), Ask AI opening Google, plus the existing colour, text, QR and translation ones. `PRINT` opens the same overlay, and
  `Super+PRINT` opens it with the whole layout already selected. The window cannot run
  commands, so `bin/vitrail-settings` injects `python3 -m vitrail.fonts state`
  as `--fonts`; `scripts/apply-settings.sh` runs `fonts apply` when
  `fonts.ini` changes, and a value that is not installed falls back to its
  default instead of reaching fontconfig. The palette tint is the Adaptive
  switch on the Cursor tab.
- **Windows:** border geometry and window opacity (focused and unfocused).
  Blur is a single global value and only exists in glass mode.
- **Monitors:** a drag-and-drop canvas places each output at its logical
  position; on release the outputs are joined edge to edge, with no gaps or
  overlap, and guide lines show alignment while dragging (the position is set only by
  dragging; an output placed automatically is pinned where it is dropped);
  clicking one opens its mode, scale, rotation, mirror, enabled state,
  wallpaper, bar edge and primary flag. The page keeps a draft and writes `monitorOverrides` in
  `monitors.ini` only on **Apply**; **Discard** restores the applied document,
  and a refused apply keeps the draft and shows the reason. One output may be
  primary: applying the layout moves workspace 1 there and records it in
  `monitor-state.json`. While the page is open it leaves the selected output in
  `~/.cache/vitrail/system/monitor-edit.ini`, and the bar draws an accent frame
  and "Configuring" on that screen. The Hyprland start hook runs
  `vitrail-monitors apply --force`, so a two-monitor layout with different
  scales comes back after a logout without the bar being involved.
- **Input:** keyboard layouts with variants and the switch shortcut; pointer
  focus behaviour. The bar's layout abbreviation shows the active layout
  (`hyprctl devices -j`), left click switches it and right click opens a
  floating on-screen keyboard that types through `wtype` without taking the
  window's focus; `barKeyboard` keeps the abbreviation out of the bar.
- **Connection:** Internet (Ethernet and Wi-Fi), VPN, Bluetooth and Power on
  tabs. Power shows the three profiles of `power-profiles-daemon` as one
  selector (the mode changes the CPU/GPU profile at once), the switch that lets
  the daemon follow the charger, and one switch per daemon action
  (`trickle_charge`, `amdgpu_panel_power`, `amdgpu_dpm`) — the three profiles
  themselves are the daemon's, not Vitrail's. The
  window cannot run commands, so `bin/vitrail-settings` injects the state
  (`python3 -m vitrail.network state`, as `--network`), and a click writes
  `connectionRequest` and raises `connectionSeq` in `connection.ini`.
  `scripts/apply-settings.sh` runs `python3 -m vitrail.network apply <request>`
  once per counter value (stamp: `~/.cache/vitrail/system/connection-seq`; the
  journal of `vitrail-settings.service` gets the verb, the credential's name
  and the commands without secrets) and `apply` rewrites
  `~/.config/vitrail/network-state.json`, which the page polls while it waits
  (its `result` says which verb it answers and whether it failed).
  `--tab internet|vpn|bluetooth|power` opens a tab; `--view global|<connection id>`
  opens a VPN view. The state also carries `latency` (one echo, in ms, to the
  gateway or 1.1.1.1) and `traffic` (`rx`/`tx` bytes per second since the
  previous read, from `/sys/class/net/<iface>/statistics` and a sample in
  `~/.cache/vitrail/network-traffic.json`; the first read has no rate). The bar
  asks the same measurement with `python3 -m vitrail.network link` (the
  interface in use, one `-c 1 -W 1` echo, the same counters), once every ten
  seconds while `networkMetrics` is on, and writes it as "12 ms · ↓ 1.2 MB/s ↑
  80 kB/s" in the network and VPN tooltips and popups.

  The VPN tab shows **vitrail-vpn's own model**, never a parallel list. The
  state's `vpn` has `tunnels` (id, name, provider, region, credential,
  config_path, active), `credentials` (name, username, usedBy; no password),
  `mode` (`split`/`full`), `domains` (domain, address count), `enabled` (the
  tool's `~/.config/vitrail-vpn/enabled` marker), `quality` (`{id: {latency,
  loss}}` from the last probe; the VPN's own pings only run on a probe). Four views: the
  connections (a `tune` button at the left of each row opens its settings, the
  ping and quality level (good < 100 ms and no loss, fair < 250 ms and at most
  10 % loss, poor, or "—" when unmeasured) of every connection sits left of
  Connect / Disconnect, and an "Add VPN" and a "VPN settings" button close the
  section), the import form ("Add VPN", also the last block of the global
  settings), the global settings (traffic mode,
  connect at startup, the URL list grouped by registrable domain, credentials,
  import) and one connection's settings (name, provider, region and config path
  read-only; credential; "Use for the automatic choice"; remove).
  Requests: `wifi-on`, `wifi-off`, `wifi-connect:<ssid>`, `wifi-disconnect`,
  `bt-on`, `bt-off`, `bt-connect:<mac>`, `bt-disconnect:<mac>`, `bt-scan`,
  `refresh`, and for the VPN `vpn-up:<id>`, `vpn-down:<id>`, `vpn-off`
  (disconnect), `vpn-best` (probe, then connect the best), `vpn-probe`,
  `vpn-mode:split|full`, `vpn-domain-add:<url>`, `vpn-domain-remove:<domain>`,
  `vpn-domain-refresh`, `vpn-remove:<id>`, `vpn-cred-remove:<name>` and the
  JSON ones `vpn-import:{file,name?,credential?}`,
  `vpn-cred-add:{name,user,nonce}`, `vpn-cred-update:{name,rename?,user?,nonce?}`
  and `vpn-cred-assign:{name,ids}`; anything else is refused, every argument is
  validated and reaches the tool as one argv item. The VPN tab sends
  `vpn-probe` when it opens and every minute while it is open; it is a
  background request (`shell/vpnqueue.js`): the page stays operable while it
  runs, a tick is skipped while a real request is busy or pending, and a
  request made during a probe waits as the one pending request and goes out
  when the probe's answer (or its 20 s timeout) lands. The bar's VPN popup
  shows the same ping and level beside each connection, read from
  `network-state.json`; when nothing measured them within a minute it asks for
  a `vpn-probe` the same way (`connectionRequest` then `connectionSeq`, at most
  once a minute).
  `vpn-domain-add:<url>` adds the host and the live subdomains that
  certificate transparency (crt.sh) lists for its registrable domain (at most
  50) with `domain add` each. The marker is the "Connect at startup" switch:
  on runs `vpn-best`, off runs `vpn-off`, and Connect / Disconnect on any row
  moves it through the tool; Vitrail keeps no copy.

  The automatic choice is vitrail-vpn's rule: of the connections with a
  credential (all if none has one) the measured one with the lowest latency
  (mean of the average round trips of up to three `remote` hosts of its
  config, `env LANG=C ping -c 3 -W 1`, side by side), packet loss breaking a
  tie; nothing measured, the first. Vitrail adds one filter: a connection
  switched off under "Use for the automatic choice" (`vpnSettings` in
  `~/.config/vitrail-vpn/settings.ini`, `{"connections": {"<id>": {"auto":
  false}}}`) is left out unless that leaves nothing.

  An import copies the picked `.ovpn` into `~/.local/share/vitrail-vpn` first
  (0700/0600, verified by its digest) and hands that copy to the tool, so the
  connection never depends on a file the user may move; "Move the original
  file" deletes it only after the copy is verified. At login the bar runs
  `python3 -m vitrail.network autostart` once per graphical session (a stamp
  under `$XDG_RUNTIME_DIR`, keyed by the compositor instance, so restarting the
  bar never undoes a disconnect): the marker with nothing up and a credential
  connects the best (waiting up to 30 s for NetworkManager when nothing could
  be measured), a tunnel up without the marker records the marker, otherwise
  nothing happens.

  Passwords never travel in `connection.ini`, `misc.ini`, the state, an
  argument or a log. The page writes the password with `Qt.labs.settings` to
  `$XDG_RUNTIME_DIR/vitrail-secret-<nonce>.ini` (a private tmpfs;
  `bin/vitrail-settings` passes it as `--runtime`) and the request carries only
  the random nonce; the helper reads it, gives the tool a private copy
  (`--pass-file`, mode 0600) and deletes both files whatever happens, and
  files older than five minutes are swept at every request. The file dialog of
  the import form is `QtQuick.Dialogs.FileDialog`; `bin/vitrail-settings`
  sets `QT_QPA_PLATFORMTHEME=xdgdesktopportal` for the window so it reaches the
  desktop's portal (under `qt6ct` Qt draws a plain dialog of its own). The
  settings window runs with `umask 077`, so every file it writes (the VPN
  document included) is its user's alone.
- **Language:** `ON SAVE`, everything else is `LIVE`.

`LIVE` means the value is written as soon as you change it and applied by
`scripts/apply-settings.sh`. `ON SAVE` keeps a draft until you press Save (the
language works this way, because it only takes effect in the next session).
- **Language:** English, Spanish, Portuguese, Italian, French and German.

Changes are saved as you move a control. To push them to the session:

```sh
scripts/apply-settings.sh
```

That sets Hyprland's rounding, blur and inactive opacity through `hyprctl` and
writes `~/.config/environment.d/10-vitrail-locale.conf` for the language.
Hyprland has one blur size, so focused blur maps to `blur:size` and unfocused
blur maps to `inactive_opacity`.

Two Qt constraints are worked around in the code, both verified on Qt 6.11:

- `import QtCore` together with `Qt.labs.settings` in one file makes the window
  fail to load without a message, so paths arrive as command-line arguments.
- `XMLHttpRequest` never completes for local files, so translations are a
  JavaScript library and the palette arrives as one JSON argument.

## Login and lock

Both screens share `kit/AuthScreen.qml`: same card, same material, same
username and password fields. The lock only adds widgets through the `header`
and `extras` slots (the clock is the first one).

Preview them without installing anything:

```sh
./bin/vitrail-preview login
./bin/vitrail-preview lock
```

- **Login** is an SDDM theme (`login/`). SDDM 0.21 in this repo is Qt6, so it
  loads the same QML. Authentication is not wired yet: `submitted` is the hook
  where the SDDM login call goes.
- **Lock** is the UI half only. A real locker must take `ext-session-lock-v1`
  from a native Wayland client; QML cannot do that on its own. The card, the
  fields and the slots are already the ones the native client will render.
- **Lock and the session alert.** The session menu's lock action runs
  `hyprlock`, an external `ext-session-lock` client. The protocol requires the
  compositor not to draw any other surface while a session lock is active, so
  the bar's alert layer (confirmations, the guard's list, the countdown)
  cannot appear over `hyprlock`; it is not faked. Locking is immediate and
  asks nothing, so no question is lost. Alerts work over every application and
  over the session menu, which is what the layer is for. A Vitrail-owned lock
  surface (roadmap P4.1) would draw its own alerts inside the locked client,
  not on a layer above it. The login screen (`login/`) is an SDDM theme, not a
  Quickshell surface, so the layer cannot live there either.

One QML trap worth knowing: properties whose names start with `on`
(`onSurface`, `onPrimary`) are read as signal handlers and their bindings
silently never apply. The palette therefore uses `foreground`, `muted` and
`accentForeground`.

## Development

The project uses [uv](https://docs.astral.sh/uv/): the environment lives in
`.venv` and never touches the system Python.

```sh
uv sync
uv run python -m unittest discover -s tests   # color engine + translations
bash tests/install_test.sh                    # bash installer
bash tests/qml_smoke.sh                       # QML lint + offscreen render
uv run vitrail --help
```

`graphify` (the `graphifyy` package, in the `dev` group) builds the code graph
in `graphify-out/`, which is git-ignored and never committed. The tracked hooks
in `.githooks/` do the routine work: a **pre-commit** formats the staged Python
with `ruff` (120 columns) and the staged shell with `shfmt` (4 spaces, indented
case arms, operators first), and a **post-commit** refreshes the graph in the
background (`scripts/graphify-refresh.sh`, detached, one build at a time).
Enable them once per clone:

```sh
scripts/install-hooks.sh
uv run graphify --version
graphify query "how does the frame open a popup"
```

QML and the `.pragma library` JS are hand-formatted on purpose: `qmlformat`
rewrites the import order, expands inline objects and collapses the aligned
ternaries, and Prettier cannot parse the pragma.

Graph artifacts (`graphify-out/`) are regenerated and not versioned.

## Documentation

`docs/index.md` is the map: installation, features, theming (fonts, icons,
cursors, Flatpak, Firefox), troubleshooting, the roadmap and the manual checks
a release needs.

## Structure

```
install.sh   interactive bash installer (no Python required)
bin/         vitrail-settings and vitrail-preview launchers
vpn/         split-tunnel VPN module (installer, config, CLI)
kit/         shared design system: surface, auth base, palette, i18n
shell/       Qt/QML settings window
login/       SDDM theme
lock/        lock screen UI
scripts/     apply-settings.sh (Hyprland + locale)
packages/    manifests: base, hyprland, aur
assets/      optional wallpapers, cursor packs and icon packs
dots/        what gets linked into $HOME (empty for now)
vitrail/     colors.py (theme engine) and cli.py (commands)
tests/       installer, QML smoke test, colors and translation tests
```

## License and attribution

Vitrail is free software under the **GNU General Public License v3.0**
(`LICENSE`). Its interface takes ideas from two GPL-3.0 Quickshell projects —
[caelestia-shell](https://github.com/caelestia-dots/shell) and
[illogical-impulse](https://github.com/end-4/dots-hyprland) — and any code
adapted from them keeps its authors' credit. The wallpaper effects follow the
set in [JaKooLit/Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots)
(GPL-3.0), reimplemented as `magick` argument lists. The optional Material
Design cursor pack is by [Jepri
Creations](https://www.deviantart.com/jepricreations), redistributed with
credit under the author's Agreement; see
[`assets/cursors/material-design/README.md`](assets/cursors/material-design/README.md).
The optional Vitrail Dot cursor pack is original artwork under the same GPL-3.0-only
licence; see [`assets/cursors/vitrail-dot/README.md`](assets/cursors/vitrail-dot/README.md).
The plan that lists what is taken lives in `.opencode_plans/inspired-v1.1.md`.

## Status

Interactive installer, theme engine and the first settings window are working.
Next: the dotfiles and the remaining settings pages.

## Safe mode

When a Hyprland config change leaves the session unusable:

```sh
vitrail safe-mode status     # reads hyprctl configerrors, exits 1 on errors
vitrail safe-mode enter      # arms the fallback
vitrail safe-mode session    # starts Hyprland with dots/.config/hypr/safe.lua
vitrail safe-mode exit       # back to the normal config
```

The fallback config knows four binds (`Mod+Q`, `Mod+Return`, `Mod+,`,
`Mod+Shift+Q`) and starts the bar, so the settings window is reachable even
when the normal config does not load.

## Bar and screen frame

```sh
vitrail-bar          # started by Hyprland on login (needs quickshell)
vitrail-gallery      # every frame × bar × edge combination
```

The bar has three slots, *start*, *center* and *end*: left/center/right when
it is horizontal, top/middle/bottom when it is vertical. It lives inside a
frame drawn around the whole screen whose inner corners follow the system
radius. Everything is chosen in **Settings → Bar** and applies live:

| Setting | Values |
|---|---|
| Position | left, top, right, bottom |
| Monitors | `primary` (top-left monitor, default) or `all`; the frame is drawn on every monitor |
| Bar style | `docked` (melts into the frame), `floating` (island inside it) |
| Screen frame | `full` (border), `corners` (rounded corners only), `none` (default: the wallpaper reaches the screen edges) |
| Bar opacity | like focused windows (`opacityFocused`) or its own value |
| Bar size / frame width / panel size | token ranges from `kit/tokens.js` |

### Wallpaper

**Settings → Wallpaper** lists the images and videos in `~/Pictures/Wallpapers`
(`wallpaperDir` in `wallpaper.ini` changes the folder). The bar draws the
wallpaper itself: it covers the whole screen and never moves. Windows make room
for full panels only if *Windows make room for full panels* is on.

On glass the bar and the optional frame border show a blurred copy of the
wallpaper; on solid they sit on the surface color. Choosing a wallpaper
regenerates the palette (a video lends
one frame through `ffmpeg`). Until one is chosen, any other wallpaper tool
keeps working.

**Effect** applies one of twenty-one treatments to the picture before it is
drawn and before its palette is taken: `none`, `ascii`, `b&w`, `blur`,
`charcoal`, `dots`, `edge`, `emboss`, `raise`, `sunken`, `negate`, `paint`,
`pixelart`, `posterize`, `polaroid`, `sepia`, `solarize`, `sharpen`,
`vignette`, `vignette-black`, `zoomed`. Three of them are drawn rather than
filtered: `dots` is a mosaic of large round dabs on a visible canvas,
`pixelart` takes each block's colour and grows it back with hard edges so the
picture reads as large pixels, and `ascii` draws it with coloured
characters. All three paint their ground on the theme (cream in light,
black in dark) and keep the palette of the photo itself; `charcoal` turns over
with the mode too, white lines on black in dark. The derived file is cached in
`~/.cache/vitrail/effects/<hash>-<effect>[-<detail>-<mode>].png`, so returning to
the same picture and effect costs nothing. **Detail** (`wallpaperEffectDetail`:
`fine`, `normal`, `bold`) sets the dot size, the pixel size and the ascii
column count for the drawn styles. Only images take an effect: a video is
shown as it is, with a notice.

**Transition** is how a new picture arrives. `random` (the default) picks one of
two effects for each picture — ink blobs of the new picture growing from a
point, or its contours traced over the old one before it fills in — and `none`,
`fade`, `ink` and `outline` fix it. A slider sets its length (0.6–3 s). The
choice is a hash of the picture's path, so two outputs showing the same picture
animate together, and a picture keeps its animation when it comes back. The
palette waits for the animation to end before recolouring the interface.
Videos change in place. An effect is derived first; the picture keeps the old
copy until the pass's stamp names the new effect and its copy is on disk, then
changes with the same animation. The palette waits for the pass and the
animation.

**Pause on fullscreen** (on by default) keeps the background out of a game's
way: while a fullscreen window owns a screen, its video wallpaper pauses, the
rotation of the selection waits, the visualiser's cava ends and a change skips
its animation. The rotation is one selection for every output, so it waits when
any screen is fullscreen; the video pauses only on the covered screen. A window
that is merely maximised does not count. `vitrail wallpaper show` passes the
same pause to `mpvpaper`.

**Settings → Monitors** may give one output its own picture and effect
(`wallpaperMonitors`: `{"DP-1": {"wallpaper": "/path", "effect": "blur"}}`).
The whole screen gets the global picture first and each override follows, so an
output without one — or whose file is gone — keeps the global wallpaper. The
bar draws the per-output picture on that monitor; `vitrail wallpaper show`
sends each output its own image with `awww img -o` (a video override stays on
the global player).

### Desktop menu

A right click on the wallpaper (`bar.ini` `desktopMenu`, on by default) opens a
menu on that monitor: the rotation queue as a strip of pictures (videos show
their first frame), with arrows and the wheel to scroll and a **+** tile that
opens Settings → Wallpaper. A click puts that picture on screen with the usual
transition and palette pass, then closes the menu.

**Colors & themes** opens quick switches for the theme mode, scheme, contrast
and surface; **Presets** lists the three looks Vitrail ships (Glass, Charcoal,
Vivid) and the user's saved ones, and can save the current look; **Edit
layout** opens the in-place editor below; **Settings** is the same window as
Súper + coma. Both sub-menus stay inside the card (Back returns), and the menu
keeps the keyboard while open: Escape closes it. A look keeps the theme,
palette, surface, shape tokens, wallpaper effect and the picture on screen —
never the rotation queue — in `appearance.ini` `lookPresets`
(`kit/presets.js`); **Settings → Presets** edits the same list.

### Audio visualiser

**Settings → Bar → Background** turns on an audio visualiser in the background
layer: `cava` (started by `vitrail/visualiser.py`, 64 bars at 60 fps) writes
the mix to `$XDG_RUNTIME_DIR/vitrail/cava.json`, and the bar draws it under the
wallpaper on every monitor. It runs only while the preference is on and an app
is playing audio, so an idle desktop pays nothing. The five looks are `bars`
(from the bottom edge), `reflection` (a mirrored, fading copy below the bars),
`panel` (the bars inside a rounded surface), `circle` (a radial ring of bars
around the centre) and `waves` (smooth wave lines across the strip).
`visualiserHeight` follows a token range, like every other size.

### Keyboard shortcuts

`Super + /` opens a searchable cheatsheet of every bind Hyprland reports
(`vitrail-binds`, which toggles the bar's `binds` popup). Up and Down move
through the list, Enter does nothing and Escape closes it; the search matches
the keys, the modifiers and the bind's description. `vitrail binds state`
prints the same data as JSON, and without Hyprland it reports
`{"available": false, "rows": []}`.

### Session menu

The power button opens a full-screen menu on its monitor (right click: the
compact popout). Lock runs at once; the actions that cut work — suspend,
hibernate, restart, shut down, and log out — first check what is still running
(`vitrail/session.py`: a download, a package manager, a job started through
`vitrail/jobs.py`) and, when there is something, say what it is with **Cancel**
and **Go ahead**. After that (except log out) a **30 second countdown** runs,
with **Cancel** and **Do it now**, and the action happens by itself when it
reaches zero. Escape cancels (and returns to the menu), Enter confirms; the
countdown, the command and the check live in the bar (`shell.runSession`).

### Notifications

The bar owns `org.freedesktop.Notifications` (Quickshell's server): an app's
notification becomes a card on the opposite side of the bar, the panel
(`Super + N`, or a hot zone on that side) keeps what arrived after the toast
expires, and Do Not Disturb lists arrivals without showing them. The stack
takes the newest five (`notificationMax`).

**Downloads** are notifications of their own. No D-Bus API reports a download,
so `vitrail/downloads.py` runs with the bar and watches the XDG download
folders for the files a downloader is still writing (`.part`, `.crdownload`,
`.download`, `.tmp`, qBittorrent's `.!qB` and Deluge's `.!ut`): each one is a
card with the app that is writing it, the name, the size, the speed, the
elapsed time and a bar, replaced in place as the file grows and never toasted
twice.

Torrents have two paths. qBittorrent 5 writes final names and preallocates, so
its running torrents are read from its own `BT_backup` state (the save path and
the piece bitfield): one card per torrent with the progress in the client's
last saved state, its uploaded total, share ratio and average seeding rate;
its save folders are watched automatically, including a different disk. Deluge
and Transmission keep comparable local state and are read the same way; a client
that is not running is not listed, even while its state files remain. Clients that write a partial file first (`.part`, `.!qB`,
`.!ut`) still go through the file rule, with two folder levels and the
element's extra folders (`downloadsDirs`); grouping a multi-file torrent there
would need its API, which is deliberately out of scope. Every row and toast
carries the themed icon of the app doing the download (qBittorrent included),
and a download glyph when the theme has none.

Finished torrents that keep sharing get their own **Seeding** section: the row
shows the upload speed, the uploaded total, the share ratio and no Cancel. The
`downloadsShowSeeding` switch (on by default) hides that section and leaves the
button counting downloads only. The total is only known when the
downloader reserved the final size, so the card shows a percentage when it can
and an indeterminate bar otherwise — never an invented one. The X at the end of
the bar removes the partial file (if the app keeps writing, the card says so);
when the file becomes its final name the card says how long it took and closes
itself after five seconds like any other toast (a live download stays until it
ends), offering **Delete**, **Open folder** and **Open file**, which use the
file manager the desktop is configured with (`xdg-mime query default
inode/directory`, Nautilus as the fallback).

Every card offers **Copy** (through the clipboard store), **Snooze** (15
minutes, 1 hour or tomorrow: it leaves the list and comes back by itself) and
**Mute** for its app. A bell beside the launcher opens the centre on its
monitor (left click) and silences everything for an hour (right click; a second
right click turns it back on). The panel comes in from its whole edge, its
groups follow one another, and **Clear all** runs the cards back out that way
before they leave. It groups a chat by conversation (`Telegram Desktop · Ana`,
with its unread count), lists the muted apps and shows today's counts per app —
how many arrived, how many were acted on — so a noisy app can be muted with
evidence. A notification marked urgent (a critical urgency, or an app in
`notificationUrgentApps`) wears a marked border and bypasses Do Not Disturb
when `notificationUrgentBypass` is on. A picture or file attachment opens with
the file manager, and bare URLs in the body are links. The last 300 rows and
the counts live in `~/.local/state/vitrail/notifications.json`
(`vitrail/notify.py`), so they survive a reload.

Any other long task uses the same card through one small API:
`python3 -m vitrail.jobs run --name "Updating packages" -- pacman -Syu`, or the
`Job` class for a progress the tool can report (`job.update(done, total)`);
Cancel stops the child process.
