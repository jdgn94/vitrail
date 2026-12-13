# Features

## Bar element foundation

`BarElementBase` (bar/BarElementBase.qml) is the base of every new bar element: the icon button with its tooltip, click, middle click, right click and wheel, a custom face when a button does not fit, and the "only while active" switch (bar editor (right click → Edit → Bar), the element's gear, one `barActiveOnly` preference for all elements). `BarSnapshot` brings an element's data from a Python module as one JSON snapshot, polled only while the element is in a bar. In bar editor (right click → Edit → Bar), the element's gear has one block per element. See docs/bar-elements.md for the recipe.

## Workspaces bar element

The bar's workspace pills, in blocks of ten numbers (1–10, 11–20, …). A block shows at least `workspacesMin` numbers (5–10, default 5) and grows to the highest workspace that has a window or that a monitor is showing; the gaps inside that reach are empty slots. `workspacesMax` (10–1000, in steps of ten; default 50) is the total navigable range, and the arrows walk the blocks, wrapping from the last to the first and back; `workspacesArrows` hides them. The block follows the active workspace when the focus changes, even with the arrows hidden. `workspacesEmpty` chooses what an empty workspace draws (`number` or `none`) and `workspacesOccupied` what a window draws (`icon`, `number` or `none`); a `none` still marks the slot with one small dot (muted while empty, in the accent while it holds an app), and the active fill stays. `workspacesNumerals` writes the numbers in `arabic`, `japanese` (一, 二, … 十一) or `roman` (I, II, …), while a named workspace keeps its name. An empty slot is still a click target: it switches to (or creates) that workspace. The settings live in the bar editor (right click → Edit → Bar), the element's gear; the workspaces are always live, so its block has no "only while active" row.

## Volume bar element

An icon that follows the default output's level (muted, none, low, high) and, with `volumePercent`, the level as text. The wheel moves the master volume by `volumeStep` (1–25 %, default 5), a middle click mutes, and a click opens the popup: the master slider with its device's name and mute, one row per application stream (slider, mute, and an output chooser that moves the stream to another sink), the output and input device choosers and the microphone mute. The output chooser lists each card's ports — two monitors are two choices — with the device's own glyph (monitor, headphones, speaker or Bluetooth), and a port switch keeps the card's microphone. A name longer than its row shows in a tooltip. `volumeHideSilent` leaves paused streams out. The data is `vitrail.audio`'s snapshot (`pw-dump`), polled only while the element is in a bar; every change is one `python3 -m vitrail.audio` process. Without PipeWire or `pw-dump` the icon goes neutral and the popup says it cannot read the audio server. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where its block holds the three options.

## Updates bar element

The number of pending packages, and nothing while there are none. `checkupdates` (pacman-contrib) fills the official repositories, `paru -Qua` or `yay -Qua` the AUR and `flatpak remote-ls --updates` Flatpak; `updatesSources` picks the three and `updatesAurHelper` fixes the AUR helper (`auto` follows what is installed). `updatesInterval` sets how often the snapshot is polled (minutes, 60 by default). The popup groups the rows by source (`name from → to`), turns what does not fit into "and N more", shows a source's failure as a calm line with its code, refreshes on demand and offers one Update per source that runs the snapshot's own argv (`sudo pacman -Syu`, `paru -Sua`, `flatpak update -y`) in a kitty terminal. When the total grows and at least one package is new, one notification offers the popup; the first snapshot after start is the silent baseline. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active": at zero it leaves the bar until it has something to say.

## Disks bar element

One drive glyph in the bar while a drive is connected, from `vitrail.disks`' snapshot (`lsblk --json`); its tooltip names the drive and its space. The popup draws one card per drive: a USB glyph and "Removable" or a fixed disk and "Internal" (internal data partitions are listed, never root, boot, the ESP or swap), its name, model and filesystem; a meter of how full it is in three tones (the accent, orange from 70 %, red from 90 %) with its percentage and the total size beside it; the used/total line and its mount point. An unmounted drive has no reading: the meter keeps its quiet track and no percentage is shown. One unit convention everywhere (`Disks.humanSize`, binary steps named KB/MB/GB). The actions are **Mount** or **Unmount** in one place, **Open** (while mounted, in the desktop's file manager through `vitrail.files`) and **Eject** (removable drives only, while unmounted). They go through `udisksctl` as the user, without root or a password; a disabled action keeps its place with its reason underneath, and a failed answer is a calm line with the text `udisksctl` returned. `disksIgnore` (labels or UUIDs, one JSON array) leaves drives out of both the bar and the popup, and `disksAutomount` (off by default) mounts a newly seen drive through the same action: a drive is recorded before its mount starts, so it is never mounted twice, and it is forgotten when unplugged so a re-plug mounts again. **Mount at start** lives in bar editor (right click → Edit → Bar), the element's gear → Disks, never in the popup: one switch per internal drive, with its name and size, writing its UUID to `disksBootMount`; the bar mounts those once per session. The settings window cannot ask udisks, so `vitrail.disks state` also keeps the internal drives in `~/.cache/vitrail/disks.json` (rewritten only when a drive changes) and the page reads it; without that file the list falls back to typed labels, UUIDs or nodes. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active": with nothing plugged in the element has no drive to name and leaves the bar.

## Containers bar element

The number of containers running, from `vitrail.containers`' snapshot (`docker ps -a --format json`, or `podman` when docker is absent). The popup lists one row per container with its name, its image, its state and health and its ports, pinned containers first with a pin toggle. **Start** is offered while a container is stopped, **Stop** while it runs, and **Logs** always, in a kitty terminal (`--tail 200`); no action ever runs without a click, and the snapshot refreshes after each one. `containersEngine` chooses the engine (`auto` follows docker, then podman) and `containersPinned` holds the names pinned first (one JSON array). Neither engine is a dependency: with neither installed the element's `active` is false, so its default "only while active" mode leaves the bar entirely and the popup would say which engines were looked for. Hidden by default (bar editor (right click → Edit → Bar), the element's gear).

## Peripherals battery bar element

The lowest battery among the watched mouse, keyboard, headset and gamepad, from `vitrail.battery`'s snapshot (`upower -e` and `upower -i`, one JSON object; the machine's own battery, line power and UPower's synthetic display device are already left out). The button writes that percentage beside a battery glyph and turns into a warning below `peripheralsLow` (5–50 %, default 20) while the device discharges; a charging device takes the bolt and the primary tone instead. The tooltip names the device and its level and, below, the other watched devices or the single device's state. The popup draws one row per watched device with its kind glyph, a level bar, the percentage and the state ("charging", "discharging", "full") plus the time left when UPower knows it; no device is one calm line, not an empty card. `peripheralsHide` (one JSON array of `mouse`, `keyboard`, `headphones` and `gamepad`) leaves whole kinds out of the bar and the popup, so the lowest is chosen among the devices still watched; "headset" is accepted for `headphones`. The lowest follows UPower's own rule: a discharging device wins over a lower charging one, and charging, full and unknown devices only compete when nothing discharges. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active": without a watched device that reports a percentage there is no number for the bar.
## Brightness bar element

A sun glyph that follows the primary monitor's level (the OSD's own `brightness_low`/`medium`/`high`); the wheel moves that monitor by `brightnessStep` (1–20 %, default 5), and a click opens the popup. The popup draws one row per monitor Hyprland reports: a laptop panel is read and written through `brightnessctl`, an external display over DDC/CI through `ddcutil`, and a display that cannot be read shows the reason instead of a slider. The night light section has its switch, a colour temperature slider (1000–10000 K, 4000 K by default), and a schedule: off, fixed hours, or sunset/sunrise from the weather module. `nightLightTemperature` and `nightLightSchedule` hold the values, `nightLightEnabled` the switch; the next change ("On at 19:42") is computed by `vitrail.nightlight`'s `plan()`, and one timer runs `vitrail.nightlight apply` at most once a minute while the switch is on, even with the popup closed. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where its block holds the step, the switch, the temperature and the schedule.

## Resources bar element

Two stacked mini bars (CPU in the accent, RAM in the info tone) or two numbers, chosen by `resourcesBar` (`both`, `cpu`, `ram` or `numbers`); the tooltip gives CPU, RAM and, when the machine has a thermal zone, the temperature, with the free disk space and the network rate on its second line. The popup draws five graphs from the sampler's history (CPU, memory, temperature, free disk, network down and up) with the current value and its unit, then the five busiest processes. **End** sends SIGTERM; a process that is still there offers **Force quit**, which asks "Sure?" before it sends SIGKILL, and nothing is killed without a click (`vitrail.resources kill` refuses pid 1, itself and the shell). A metric the machine does not have (no thermal zone, no disk) is one calm line in place of its graph. `resourcesInterval` (1–10 s, default 2) and `resourcesUnits` (`auto`: memory in KiB/MiB/GiB, disks and networks in kB/MB/GB; or `binary`/`decimal` everywhere) live in bar editor (right click → Edit → Bar), the element's gear. One sampler serves every consumer: `python3 -m vitrail.resources state --tick` once per tick through `bar/resources/ResourcesSampler.qml`, only while an element that reads it is in a bar (`--top` only while the popup is open), with one 60-point history ring. The previous CPU ticks and network counters live in a small cache under `$XDG_RUNTIME_DIR`, so a tick needs no pause. Hidden by default (bar editor (right click → Edit → Bar), the element's gear).

## Network usage bar element

The down and up speeds as two short lines with their arrows (both, or one of them, chosen by `netusageBar`), read from the same resources sampler as the Resources element: `resourcesInterval` sets the tick and the element adds no process and no timer of its own. The tooltip carries both rates and, below, the bytes received and sent since local midnight. The popup draws both directions on one graph from the sampler's 60-point history (down in the accent, up in the info tone) on the axis they share, the current rates, and today's received and sent totals in `netusageUnits` (`auto` counts networks in decimal units; `binary` or `decimal` everywhere). The kernel counts since boot, not since midnight, so `vitrail.resources` keeps the day's baseline — the local date and the network totals at that day's first reading — in `~/.cache/vitrail/netusage.json`: a new day, a missed day or a reboot starts it again at the current totals, and a total is never negative. A sampler with no counters yet is one calm line, an idle link is 0 B/s, and the element is always active. Hidden by default (bar editor (right click → Edit → Bar), the element's gear).

## System health bar element

A warning glyph that appears only when something is wrong, with the number of problems when there are several (the tooltip names the first and says "and N more"). `vitrail.health` checks failed user and system services (`systemctl --failed`), local filesystems under the free-space threshold, the errors `hyprctl configerrors` reports while Hyprland runs, and `vitrail doctor`; the shell adds the `bar` problem when one of its own bar entries could not load its component (`BarEntry.failed`, a `Loader.Error`). The icon takes the `error` tone when any problem is an error and the `info` tone while there are only warnings (the kit has no warning family). The popup lists one row per problem: a severity dot, the title (translated in QML from the problem's id, never an English code), the detail wrapped and capped at three lines, **Logs** and **Fix** when the problem has them. Both open the problem's argv in a kitty terminal the user sees (`--hold`), so nothing is ever fixed silently; a clean machine shows one calm "Everything is fine" line. `healthDiskThreshold` (1–50 %, default 5) and `healthChecks` (a JSON array of `services`, `disk`, `hyprland`, `doctor`; default all) live in bar editor (right click → Edit → Bar), the element's gear. The snapshot is read once a minute, only while the element is in a bar, and again when the popup opens or either setting changes. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active".

## Privacy bar element

One small dot that appears only while a watched microphone, camera or screen share is in use, and leaves the bar when the capture ends. `vitrail.privacy` reads the PipeWire graph (`pw-dump`): a running capture stream is a use, a camera that is merely present is not, a stream that reads a sink's monitor is not a microphone, and a stream fed by the screencast portal is a screen (its blind spots, such as X11 or `wlr-screencopy` captures, are listed in the module's docstring and are not widened in QML). The tooltip names the kinds in use and the first two applications ("and N more"); a use whose application has no name is still counted and shows its stream's name. The popup has one block per kind in use (an idle kind draws nothing), a row per application with its stream label, and **Cut off**, which says only "in use", never "recording", since the snapshot does not know that. Cut off runs `python3 -m vitrail.privacy stop KIND NODE`, which reads the graph again and destroys that one stream node (`pw-cli destroy`) only while it is still that use; the application is not killed and may reconnect. `privacyWatch` (a JSON array of `microphone`, `camera`, `screen`; default all) and `privacyDotColor` (`error`, `primary` or `info`, a palette role, never a literal; default `error`) live in bar editor (right click → Edit → Bar), the element's gear. The snapshot is read every two seconds, only while the element is in a bar, and again when the popup opens. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active"; "always" keeps a shield glyph in place while nothing is captured.

## Weather bar element

The condition glyph and the current temperature with its unit, from `vitrail.weather`'s Open-Meteo snapshot. The popup draws now (condition, temperature, today's high/low and the wind when the answer has it), the next twelve hours in a strip and the next five days, all through the same formatting helpers as the desktop weather widget (`temperature`, `degrees`, `condition` and `weekday` in `bar/dashboard/dashboard.js`). A city switcher over `weatherCities` writes `weatherLocation`, the preference the module already reads; `weatherUnits` is `metric` or `imperial`, and `weatherInterval` (minutes, 15 by default) is how often the bar asks for a snapshot, only while the element is in a bar or the night light's sun schedule needs the times. With a warm cache an offline answer keeps the last reading and adds one calm line; with no cache the state is only that line and the button hides in "only while active" (its default), since there is no temperature to show. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where its block holds the cities, the units and the interval. The city field searches Open-Meteo's geocoder a moment after the typing stops and suggests the matching places; Add is the one centred action under it.
## Market bar element

The price of the first chosen symbol, with the day's trend as the icon's glyph and colour: up takes the primary tone, down the error tone and a flat day the muted one. `vitrail.market` calls CoinGecko's public `/coins/markets` endpoint with no API key, one request per refresh whatever the number of symbols, and caches the answer in `~/.cache/vitrail/market.json` for five minutes. The popup lists one row per chosen symbol (name, price, the day's arrow and percentage coloured by sign, and the sparkline from the snapshot), a EUR/USD currency chooser, the refresh button with the age of the data ("updated 3 min ago", "cached · updated 3 min ago" after a network failure) and, in small print, that the prices come from CoinGecko over the internet; a symbol the answer does not carry is a calm "No price" row, and a failed request is a calm line with its code. The prices are information, never a suggestion to buy or sell. `marketSymbols` holds the CoinGecko ids in display order (one JSON array, default `["bitcoin"]`), `marketCurrency` the currency (`eur` or `usd`, default `eur`) and `marketInterval` how often the module is polled (minutes, 15 by default; the floor is the module's five-minute cache, so a poll never asks CoinGecko for an answer it already has). Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active": with a warm cache the last price stays through a network failure; with no price at all (a cold cache and no network) the element has no number and leaves the bar.

## Pomodoro / timer bar element

The countdown of the shell's one `TimerEngine` (bar/dashboard/TimerEngine.qml, the same instance the dashboard's focus tab draws): the bar and the dashboard never keep two timers. While a pomodoro or a quick timer runs or is paused with time left, the button writes `mm:ss` beside a small progress ring; a fresh or finished session has no time to show, so the element's default "only while active" mode leaves the bar empty (and `elements.js` keeps the `pomodoro` id in `DEFAULT_ACTIVE_ONLY`). The tooltip names the remaining time and the phase (work, break or quick timer); its second line is the round (`2/4`) or the quick timer's length. The popup starts, pauses and resets the pomodoro through the same `DashboardFocus` card, shows the work/break lengths and the rounds from `pomodoroWork`, `pomodoroRest` and `pomodoroCycles`, and starts a 5, 10 or 25-minute free timer; while that timer is active the popup also offers its pause/resume and reset. The engine lives in the shell, persists its end time in `misc.ini` (`pomodoroState`, `timerState`) and catches up every phase the clock crossed, so closing the popup or reloading the bar does not lose the session. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where its block holds the four existing clock keys.

## Notes bar element

A note glyph with the number of quick notes, from the same `quickNotes` value the notification panel writes (`bar/notes/notes.js`, one store). Its `active` is "there is at least one note"; the tooltip gives the count and the newest note's first line. The popup lists the newest notes with their first line and age (`notesPopupMax`, 1–20, default 5), a click on a row opens the full notes card in the notification panel, and the field writes a new note with Enter through `notes.js` — no second store, and notes added from the bar keep the moment they were written so their age is honest. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where its block holds the list cap.
## Do Not Disturb bar element

A moon that fills while notifications are held back. A left or middle click turns it on for `dndDefaultMinutes` (30 minutes, 1 hour, or until tomorrow at 08:00) and a right click opens the popup: the switch, the three durations and the notifications layer's allowed applications (`notificationUrgentApps`, with `notificationUrgentBypass`). It keeps no state of its own: `notificationDnd` and `notificationMuteUntil` are the notifications layer's keys, so the bell, the notification panel and this element always agree, and a timed silence ends through the same check that ends the bell's one-hour silence. The tooltip gives the state with the time left and the applications that may still come through. Hidden by default (bar editor (right click → Edit → Bar), the element's gear); the duration lives in its block, and the allowed applications are edited on Bar → Notifications (the block links there).

## Caffeine bar element

A cup that fills while the screen is kept awake. A left or middle click turns it on for `caffeineMinutes` (15 minutes, 30 minutes, 1 hour, or until turned off) and a right click opens the popup with the switch, the four durations and the state Quickshell's `IdleInhibitor` reports. The inhibitor is a `LazyLoader` on the primary monitor's bar surface, so it exists only while the element is on: no `systemd-inhibit`, no helper process, and no state beyond the remembered duration (the on/off state is session state and is not written to `~/.config`). A timed inhibitor stops itself and the cup empties. Hidden by default (bar editor (right click → Edit → Bar), the element's gear).

## On-screen display

The volume, microphone and brightness sliders appear on the screen edge opposite
the notifications when a media key moves them. Their wheel moves in whole steps
(5 % by default): a high-resolution wheel's partial turns add up instead of
becoming 1 % steps. A right click on a slider opens
its card: the available outputs of every card (a monitor is an HDMI/DisplayPort
port, so two monitors are two choices; a headset stays one device) or the
microphones, read once when the card opens, and the displays' brightness. A
right click on an application's volume row opens that application's output
menu: **Default** (the global output) or any of the outputs the device card
shows (a card's ports, so both monitors appear). A live sink moves every stream
of the app (`pactl move-sink-input`); a port that is not playing yet switches
first, then the app follows it. The menu leaves the card with the same liquid
reveal and surface. A name longer than its row shows in a tooltip beside the
list.

## The bar and the frame

A single bar on any screen edge (top, bottom, left or right), with or without
the stained-glass frame. It holds the launcher, clock, background apps, network,
VPN, power profile, the session menu and the recording chip. Every element
declares a live tooltip; the frame and the bar follow the palette.

## The panel

Opening the panel's hot zone (no bar button) shows the notification centre: one
card per app with its notifications, Do Not Disturb, clear per app or all, and
the widgets slot:

- now playing (MPRIS: art, title, artist, controls),
- quick toggles (Wi-Fi, Bluetooth, microphone, DND, VPN, airplane),
- capture (the area overlay, the toolbar and recording),
- quick notes (kept in `misc.ini`),
- the session row (lock, log out, reboot, power off).

## Launcher

`Mod+D`: applications, windows, files, calculator, clipboard and web, with
inline actions (`>` run, `=` calculate, `/` files, `;` clipboard). The
`wallpaper:` mode lists the library's pictures as thumbnails and the eighteen
effects: choosing one shows that wallpaper (`vitrail wallpaper pick`) or sets
the effect for the whole screen. Keyboard only; the clip panel is `Mod+V` (`Mod+.` emojis, `Mod+P` colours, `Mod+Shift+P` pick from screen):
hovering a history row (or moving onto it with the arrows) opens a card with
the copy as its source styled it (font, size, weight, italics, colour,
spacing, lists) or the image, and picking a styled entry pastes the style into
apps that take HTML. Settings: Launcher → Clipboard.

## Capture

The bar's camera button opens the capture overlay (`vitrail/capture.py`): the
screen freezes, the area can be dragged and resized with its eight handles —
even across monitors — and a toolbar outside it offers the actions. `Enter`
or `Ctrl`+`C` takes the picture and copies it (in record mode `Enter` records and `Ctrl`+`C` still copies), `G` or `Ctrl`+`S` saves it under `~/Pictures/Screenshots`,
`A` opens it in the editor (pencil, text, shapes, arrows; undo; save or copy at the picture's own size), `R` records that area with `wf-recorder` — one monitor per
recording — (a red chip in the bar stops it), `T` sets a 3 or 5 second countdown, `W` picks a window
(a click takes it), `F` takes the whole layout and `Esc` leaves; the toolbar
appears once there is an area; each button's tooltip names its key. Once the
selection rests (300 ms) the overlay looks in it, locally and in the
background, for text (`tesseract`) and codes (`zbarimg`): **Copy text** (`O`)
and **Translate** (`L`) are enabled only when text was found ("No text
detected" otherwise) and the **QR / bar code** button (`Q`) appears only when a
code was found (Bar → Capture can turn the detection off, which offers them
always). Copy text reads the area and copies the text, with a notification that
previews it; the languages are `ocrLanguages` (default: the system language
plus English, only the installed `tesseract-data-*`). Translate shows the text
translated by `translate-shell` in a card beside the area (loading and error
states, a copy button) into `translateTarget` (default: the system language) —
it sends the text to Google Translate online. The QR button copies the code's
content and, for a web link, the card offers to open it. **Colour
palette** (`C`) shows the area's main colours on a card (swatch, hex and share,
loading and error states): ImageMagick quantizes the area locally and similar
shades merge. A click on a swatch puts that colour in the clipboard and in the
colour history of `Super+P`; the card's copy button takes them all, one hex per
line. The number of colours is Bar → Capture → *Colours in the palette*. **Pin** (`P`) keeps
the area on screen as a floating glass window on its monitor: drag it, zoom with
the wheel, change its opacity with `Ctrl`+wheel or the bar that appears on
hover, close it with `Esc`, a double click or the close button; any number of
pins, and they outlive the overlay. The **editor** (`A`) opens the area in a
glass window centred on its monitor: pencil (`P`, with a highlighter mode), text
(`T`, typed in place), shapes (`F`) and arrows (`A`), each with its colour (six
swatches and a custom one), width and options; undo and redo take one element at
a time, the view zoom never changes the saved picture, **Copy** (`Ctrl`+`C`) and
**Save** (`Ctrl`+`S`) draw the picture and its marks at its own pixel size, and
`Esc` discards (asking first when something would be lost). Bar → Capture sets
its starting tool and whether it remembers the last options. `I`
(Ask AI) opens a question field beside the area; `Enter` opens the default
browser on Google Lens with the picture and the question (its AI Overview
answers it, and the AI Mode tab continues with both). Nothing is sent before
`Enter`, only to Google, and the Bar → Capture switch removes the button and the
key. Letters are plain keys: with `Ctrl`, `Alt` or `Meta` they do nothing, except `Ctrl`+`C` and
`Ctrl`+`S`; on a card `Ctrl`+`C` copies its content (the colours, the QR content or
the translation). Every action says what it did in a notification: screenshot
copied (its size) or saved (its path), editor result (saved or copied), area pinned, countdown
started, recording started and saved (the file) and Ask AI opening Google.
`PRINT` opens the
same overlay (and `Super+PRINT` with the whole layout selected). The folders and
the recording flags live in `capture.ini` (Bar → Capture).

## The settings window

Categories: Appearance, Fonts & icons, Wallpaper, Colors, Design, Bar, Windows,
Monitors, Terminal, Launcher, Input, Sound, Language, Date & time, Connection,
Plugins. Every preference is applied within a second by
`scripts/apply-settings.sh`; the window never runs commands itself.

## Networking and VPN

The Connection page lists Ethernet, Wi-Fi, VPN and Bluetooth with their real
state; the VPN module (`vpn/`) is Vitrail's own, with a domain-based split
tunnel.

## Downloads bar element

A download glyph with a thin progress bar, from `vitrail.downloads`' one-shot snapshot (`python3 -m vitrail.downloads state`), polled once a second only while the element is in a bar. The bar is determinate and the button's text is the aggregate percentage only when every running download reserved its final size; one growing file leaves the bar indeterminate and the text empty, and the popup says "measuring" rather than inventing a number. The tooltip gives the count and the combined speed and names the file being written. The popup lists the running downloads with their name, size (of the total when known), speed, elapsed time and **Open folder**, **Open file** (enabled once the final file exists) and **Cancel**, then the finished ones with their final name, size and the two open buttons; `downloadsRecent` (0–20, default 5) says how many of those it keeps, and a calm line stands in when there is nothing. Cancel runs `python3 -m vitrail.downloads cancel PATH`, which removes only a downloader's part file inside an XDG download folder — the element itself never deletes or moves anything. The snapshot's small history (start time, last size, the finished files) lives in `~/.cache/vitrail/downloads-state.json`, since every poll is a fresh process. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where it starts in "only while active": with nothing downloading there is nothing to report. The download's own notification stays while the file is being written; when it finishes (or is cancelled, deleted or lost) it becomes an ordinary toast and closes itself after five seconds.

## Clipboard bar element

A clipboard glyph whose tooltip gives the number of copies the history holds and the newest one's first line, with the oldest copy the popup shows on the second line; a line that looks like a secret (a password, token or key, a URL's credentials, a private key) keeps its key and loses its value, the same redaction the history's own rows use. A click opens the popup: the newest copies with the same rich preview the history shows on hover (the source's styled text, an image or a path), `clipboardbarRecent` of them (1–10, default 5), each copying on a click through the history's own `cliphist decode | wl-copy` path, and one button that opens the full history with the existing `Super+V`/`clipboard toggle` panel. The list is the shell's clipboard history (`cliphist list`), re-read while the element is in a bar and again when the popup opens, so it follows copies made anywhere. Colours are not copies: the element leaves colour entries out, and every colour the palette or the picker copies is dropped from the history by `vitrail clipboard forget-colour` once the watcher has stored it. Hidden by default (bar editor (right click → Edit → Bar), the element's gear), where its block holds how many copies the popup keeps.

## Colour picker bar element

An eyedropper. A click picks a colour from the screen with `hyprpicker -f hex`, the tool the colour tab already uses, copies it in the palette's format and remembers it; the popup, opened with a right click, lists the recent colours as swatches with their hex, each copying on a click, and a button that opens the palette with the existing `Super+P`/`clipboard colors` panel. The picker keeps its own bounded list in `colorpickerColors` (`bar.ini`, up to 24) beside the palette's ten in `misc.ini` (`clipboardColors`); both are written when either copies a colour, so a colour picked anywhere appears in both. `colorpickerRecent` (4–24, default 12) says how many the popup shows. Copying a history entry never touches either colour list. Hidden by default (bar editor (right click → Edit → Bar), the element's gear).
