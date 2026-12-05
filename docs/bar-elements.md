# Bar elements

A bar element is its button, its popup and its data. `bar/BarElementBase.qml`
draws the button, `bar/BarSnapshot.qml` brings the data from Python, and
`bar/elements.js` holds the shared logic. `bar/sample/` is the reference: copy
it, then rename. Names below use `<id>` for the element's id (`sample`).

## The pieces

| Piece | File | What it owns |
|-------|------|--------------|
| Button | `bar/<id>/<Id>Button.qml` | root `BarElementBase`; binds `tooltip`, `tooltipDetail`, `active` to live data |
| Popup | `bar/<id>/<Id>Panel.qml` | the body only (the card is shared); `VitrailPopupGear` last in its first row, `signal settingsRequested()` |
| Data | `vitrail/<id>.py` + `BarSnapshot` | `python3 -m vitrail.<id> state` → one JSON object, polled while the element is in a bar |
| Settings | `bar/elements/<Id>Settings.qml` + `registry.js` | one block per element in the editor's Bar → Elements; its gear lands there |

### `BarElementBase`

| Member | Use |
|--------|-----|
| `icon`, `text`, `tone`, `size` | the button's face (`text` empty: icon only; `size` defaults to `sm`) |
| `tooltip`, `tooltipDetail` | live, from real data. Both are required (`tests/test_tooltips.py`) |
| `showMode`, `active`, `shown` | `shown` is true unless `showMode` is `"active"` and `active` is false. The shell binds `showMode`; the element binds `active` |
| `opened` | this element's popup is open (the button turns tonal) |
| `clicked`, `middleClicked`, `rightClicked`, `wheeled(int delta)` | the four inputs; `delta` is `angleDelta.y` (120 per notch, up positive). Wire the ones the element uses |
| `content` | a `Component` that replaces the button (a dot, a pair of bars); the root sizes from it and a left click still emits `clicked` |
| `strings`, `t(key)` | the translations; do not copy `t()` into the element |

Do not name a property `data` in an element: `Item.data` is the children list.
Call it `snapshot`.

### "Only while active"

Every element offers two modes: **always** (the default) and **only while
active** (hidden whenever its `active` is false: no data, nothing to report).
The choice is the `barActiveOnly` preference, one JSON array of element ids in
`bar.ini`; `BarElementSection` writes it and the shell reads it with
`Elements.showMode(shell.activeOnlyIds, "<id>")`. An element decides what
"active" means: the dot of the privacy indicator is `active: anyUse`, the
sample's is "the last snapshot has no error".

### Snapshots

`vitrail/<id>.py` follows `vitrail/sample.py`:

- `state()` returns a dict of numbers, booleans and short codes, no words (words
  are translated in QML). Cache it on disk so a poll is cheap.
- A failure is data: `{"error": "<code>"}`, or a normal snapshot with `error`
  when part of it is usable. `main()` always prints one JSON object and never a
  traceback; exit 0 for a usable snapshot, 1 with an `error`, 2 for usage.
- `BarSnapshot { module: "<id>"; interval: ...; active: shell.barShows("<id>") }`
  runs it one at a time while the element is in a bar, and turns anything that
  is not a JSON object into `{"error": "unreadable"}`.

An element with no Python side (the volume reads Quickshell's own services)
skips this part and keeps the rest.

## Adding an element

1. `bar/widgets.js`: `{ id: "<id>", surfaces: ["bar"], group: "end",
   labelKey: "bar.widget.<id>", icon, sizes: [], styles: [] }`, placed where it
   belongs by default (an old saved layout appends it to the end of its group).
2. `bar/layouts.js`: add `"<id>"` to `DEFAULT_HIDDEN.bar`.
3. Button and panel in `bar/<id>/`, from `kit/` only: no literal colour, radius,
   duration or spacing; a list in the popup is one `PopupCard` (`import ".."`)
   per item. Add `import "<id>"` to `bar/shell.qml`.
4. `bar/shell.qml`: a `BarSnapshot` if it has data; a `Component { id:
   <id>Widget }` next to `sampleWidget` (click → `togglePopup`, hover →
   `tooltips.hover` + `hoverPopup`, `showMode`); `case "<id>"` in
   `widgetComponent` and in the anchor function; a `Popout { name: "<id>" }` and
   its `Component`; `onSettingsRequested: shell.openElementSettings("<id>")`,
   which opens the editor's Bar tab on that element. Popup kinds must
   agree (`tests/test_bar_popup_kinds.py`).
5. Preferences of its own: `vitrail/prefs.map` first, then `shell/Prefs.qml`,
   and the README's "Preference files" table. Name them for the area
   (`volumeStep`), not for the element's file.
6. Settings: a `bar/elements/<Id>Settings.qml` (`BarElementSection {
   elementId: "<id>" }` with its own rows inside) and one line in that folder's
   `registry.js` and `qmldir`; the gear in `tests/test_popup_gear.py`
   (`POPUPS`). The block opens from the element's gear in the editor.
7. Words in all six `kit/i18n/*.json`: `bar.widget.<id>` (the label, also the
   section's title) and the tooltip's. Placeholders (`%1`) must match.
8. Programs it runs: `packages/*.txt`, `tests/test_dependencies.py`, the
   README's "Runtime dependencies" table.
9. Gallery: its button and panel in `gallery/Main.qml`.
10. Tests: QML (`tests/qml/tst_<id>.qml`: the logic and the button's states),
    Python for its module, and `tests/test_bar_elements.py` already checks the
    wiring above for every `BarElementBase` button.
11. Docs: a line in `docs/features.md`, a checklist in `docs/manual-checks.md`.

Run `uv run python -m unittest discover -s tests` and `bash tests/qml_smoke.sh`.

## The element's dialog

Every configurable element has its own settings dialog in the editor: the gearon its row (`editorBarConfigure-<id>`) opens `bar/desktop/ElementDialog.qml`
with that element's block, and the clock's bundled controls, the gear of a
chip's member and a popup's gear (`startDesktopEdit(screen, "bar", "<id>")`)
land on the same dialog. The scrim, Escape and the close button shut it; the
block is a `BarElementSection` (its glyph, its title and the "only while
active" switch) with its own rows. `bar/elements/registry.js` names the file of
each element's block, and the folder's `qmldir` lists them so the Loader
resolves the sibling types (`BarElementSection`, `DisksBootList`).

Reading and writing go through the editor's preference model
(`bar/desktop/editorprefs.js`): `prefs.<key>` reads the file (booleans and
numbers converted as QSettings did) and `prefs.<key> = value` persists through
`vitrail.cli config set`, exactly like every other bar preference.

## The clock's dashboard

The clock popup shows tabs: the dashboard's own five (calendar, weather,
performance, focus and media) and the popup body of any bar element marked
`panel: true` in `bar/widgets.js` (volume, resources, weather, market, disks…).
The element keeps its own `<Id>Panel.qml` and its own style; `bar/shell.qml`
hands each panel to `DashboardPopout` (`dashboardPanelFor`) and keeps that
element's data reader on while its tab is on screen, even when the element is
not in the bar. The list and its order are `dashboardWidgets` in `bar.ini`;
empty means the dashboard's own five.

## The Bar category (Settings)

The bar's own settings keep their home in the settings window: **Bar** keeps
its tabs Frame and panels, Notifications, On-screen display, Widgets, Background
and Capture (`shell/pages/BarPage.qml`), as every other category. The editor
owns where the bar and its elements go; Settings owns how they look and behave.

## The Bar tab's arrangement

The editor's Bar tab places the elements: the three groups sit side by side as
the bar hangs them — **Inicio**, **Centro** and **Final** are three columns,
each scrolling on its own — with the bar's own look in a column beside them
(edge, per-monitor position, OSD edge, tray style, chips, style, screens,
opacity, size) and the bar-wide switches on top (monitor, density, hide in
fullscreen, drag to reorder). Each row is centred in its column: its glyph and
name, the gear that opens its settings, the visibility switch, the group
selector, the arrows and the grip. Dragging a row across a column moves the
element to that group (the selectors and arrows stay as the keyboard
alternative), and a drop in a chip's list puts the element in that chip. The
chip's member candidates are behind "+ Add member", so a long chip does not
fill its column.

## The editor's preview strip

The editor's preview (`bar/desktop/BarPreview.qml`) is the bar, exactly as the
screen draws it: the shell hands it its own element components
(`componentFor`) and its visibility rule (`entryVisible`), so every row wears
the element's live face — the clock's time, the volume's level, the workspaces —
and never a stand-in. It draws the document the editor is about to write, on
the bar's own edge, with the bar's style (docked: square and flush; floating: a
rounded island; islands: one per group), opacity and density, its chips as the
bar's `BarChip` and its dividers as `BarDivider`. It also draws the screen
frame at the bar's edge (`frameVariant`, `VitrailFrame`) when the frame has a
border — a docked, non-islands bar is that frame's thick side, so the strip is
the frame itself.

It draws exactly what the bar would draw: a hidden element, an empty chip, a
hidden chip member and an element with nothing to show are **not in the strip**
(`Layouts.entries` with the document's `hidden`). The strip is inert (no
clicks, no tooltips, no popups; the element components sit under a disabled
container), and it stays above the columns while they scroll. During a drag the
strip draws the proposed document and tints the group or chip the drop would
land in. A strip longer than its box is scaled to fit.

## The sample

Hidden by default. Show it in the bar's editor (→ Bar). Its popup shows
the snapshot's run number and time, and the gear opens its block in Settings →
Bar → Elements. Its snapshot changes every five
minutes, which is enough to see "only while active" work: break the cache folder
and the element disappears.
