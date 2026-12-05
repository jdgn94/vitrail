# Bar elements: order and settings in the in-place editor

Approved by the user (2026-11-28): the «Elementos de la barra» page leaves
Settings; its blocks move into a new **Elementos** tab of the desktop editor,
as an accordion inside the bar's element list (order + configuration in one
place). Gear buttons open that tab on their element.

## Decisions

- New tab `elements` between `bar` and `desktop`; the desktop stays default.
- The tab owns: the preview strip, the monitor selector, density, fullscreen,
  the per-group lists (drag, visibility, chips, dividers) and each element's
  settings, expanded under its own row (one open at a time).
- The `bar` tab keeps the bar's look: edge, per-monitor position, OSD edge,
  tray style, chips, style, screens, opacity, size, plus its preview.
- Settings loses the `bar-elements` category, its page, its search results.
- Every popup gear calls `shell.openElementSettings(id)`: the editor opens on
  `elements` with that row expanded, on the popup's monitor.
- Element preferences are written from the bar (`vitrail.cli config set`,
  already in `shell.setPref`); Settings no longer writes them.
- Settings blocks are split per element under `bar/desktop/settings/`, the
  contract for a new element (docs/bar-elements.md).

## Tasks

- [x] T1 Settings blocks split into `bar/settings/` (a nested folder would
  import past `bar/`; the design test forbids it)
  - [x] `BarElementSection.qml` and `DisksBootList.qml` moved (row/pageRow gone)
  - [x] one `<Id>Settings.qml` per element, `elements.js` page groups retired
- [x] T2 Preference model for the editor (`editorprefs.js`, `Prefs.keysOf`)
- [x] T3 `ElementsTab.qml` (list + accordion) and `BarEditTab` slimmed
- [x] T4 Editor wiring: tab, `element`, `DesktopEditLayer`, shell props
- [x] T5 Gears and `openElementSettings` in `bar/shell.qml`
- [x] T6 Settings window: category, page, search entries removed
- [x] T7 Tests (QML + Python) and docs/i18n updated
- [x] T8 Full run: unittest, qmllint, qml tests, qml_smoke.sh
- [x] T9 The block sits on its own surface under the row, without a second
  title; the chevron (`expand_more`/`expand_less`) opens it

## Result

- Settings: the `bar-elements` category, `shell/pages/BarElementsPage.qml` and
  its search entries are gone.
- Editor: a fifth tab, `elements` (right after `bar`), holds the preview, the
  monitor/density/fullscreen/drag controls and the grouped list; each row's
  chevron opens `bar/settings/<Id>Settings.qml` on a surface under the row
  (one at a time, scrolled into view).
- Gears: every popup's gear calls `shell.openElementSettings(id)`, which opens
  the editor on that tab, on that element, on the popup's screen.
- Preferences: `bar/desktop/editorprefs.js` gives the blocks `prefs.<key>`
  reads and writes over `bar.ini` (writes persist through
  `vitrail.cli config set`; a revision makes them immediate).
- Tests: 1554 Python, 1801 QML, 124 smoke checks, all green.

## Incident 2026-11-28 15:35 — the bar was down

Two separate causes, both fixed:

1. **The bar process had died.** `coredumpctl` shows a SIGSEGV at 14:55:57 in
   `quickshell 0.3.2` inside `QIcon::fromTheme`, called from a QML binding
   while a `Repeater` rebuilt its delegates (the log's last lines are the
   desktop-entry scan). The icon is resolved by the dock/launcher, not by the
   kit (`VitrailIcon` draws the ligature). Nothing restarts the bar: Hyprland
   starts it once at login (`hyprland.lua`), so it stayed down. Restarted it
   with the live `HYPRLAND_INSTANCE_SIGNATURE` (the session had restarted the
   compositor at 14:03), and it comes up with no QML errors.
2. **A real bug the tests missed.** Quickshell does not import a component's
   own folder implicitly when a `Loader` loads it by URL, so
   `bar/settings/*Settings.qml` could not resolve `BarElementSection` and the
   accordion came up empty (only a console warning). Qt's test runner does
   import the folder, so all 1801 QML tests passed. Fixed with
   `bar/settings/qmldir`; guarded by `tests/fixtures/editor_smoke.qml` (a real
   offscreen Quickshell process: the block loads and writes a preference, via
   `tests/qml_smoke.sh`) and by a `test_bar_elements.py` check that every file
   in the folder is listed.

## Phase 2 — the bar's own listing (2026-11-28)

Asked for: the three groups side by side (less vertical scroll), elements
dragged between columns and seen in the preview, the preview always visible
and drawn like the real bar with the real elements, and no inactive/hidden
element in it.

- `ElementsTab.qml`: the preview and the bar-wide options (monitor, density,
  fullscreen, drag) are a fixed band on top; **Inicio, Centro and Final are
  three columns**, each with its own Flickable. Dragging across a column moves
  the element to that group (the drop zones and the preview follow; the group
  selector and arrows stay for the keyboard). A chip's member candidates sit
  behind `+ Add member`.
- `BarPreview.qml`: the shell hands in its own element components
  (`componentFor`) and visibility rule (`entryVisible`), so the strip wears the
  elements' live faces; it draws `Layouts.entries(..., hidden, ...)`, so hidden
  elements, empty chips and hidden members are **not in the strip**. The strip
  is inert (`enabled: false`), and in the Elements tab it always lies across
  the editor, even for a side bar.
- Shell plumbing: `monitor.widgetComponent` / `monitor.entryVisible` reach the
  editor through `DesktopEditLayer` → `DesktopEditMode` → the tabs.
- Tests: `tst_bar_preview.qml` rewritten (live components, hidden left out),
  `tst_editor_elements.qml` (a cross-column drag, the preview above the
  columns), and the editor smoke now also checks a preview element.

## Phase 3 — everything in the Bar tab (2026-11-28)

Asked for: no separate Elements tab; every element's item lives inside the
bar's own section of the editor, with the current styles.

- `BarEditTab.qml` is now the whole bar: the preview strip (always visible,
  across the editor), the bar's own look in a column on the left (edge,
  per-monitor position, OSD edge, tray style, chips, style, screens, opacity,
  size — the same controls, same styles), and the three element columns on the
  right with their rows, drag between columns and the settings accordion.
- `ElementsTab.qml` is gone; `DesktopEditMode` has four tabs again
  (bar, desktop, dock, panel).
- A popup's gear opens the Bar tab on its element: `openElementSettings(id)`
  → `startDesktopEdit(screen, "bar", id)`.
- The options column is a quarter of the editor (400–640 px), so its
  segmented controls fit; the columns keep the rest.
- Tests: the editor tests run against the Bar tab, a new test checks the group
  selector holds the three columns (the merge lost `groupOptions` for a
  moment and only the live shell said so), and the editor smoke loads the
  block from the Bar tab.

## Phase 4 — one window: Settings → Bar (2026-11-28)

Asked for: all the element options in the bar settings section, everything in
a single window, keeping the options the Bar category already had.

- The blocks moved back to the settings window:
  `shell/pages/elements/` (`<Id>Settings.qml`, `BarElementSection`,
  `DisksBootList`, `registry.js`, `qmldir`, `ElementBlock.qml`). They import
  the settings window's kit (`../../../kit`), so they share its singleton
  (a `bar/kit` import would have given them a second, unconfigured
  `VitrailTokens` — tested).
- Settings → Bar keeps its six tabs and gains **Elements**: the blocks grouped
  as `PAGE_GROUPS` (restored in `bar/elements.js`) with its headings, the
  clock's block last, and a gear landing on one through `--tab
  elements:<id>`.
- The editor's Bar tab keeps the bar's own look, the preview and the three
  columns (drag, visibility, chips, dividers) and loses the settings accordion,
  the chevron and the `editorPrefs` model: the arrangement stays in the editor,
  the options live in the one settings window.
- A popup's gear: `openSettingsAt("bar", "elements:" + id)`.
- Tests: `tst_bar_elements_tab.qml` (every block rendered, options present,
  gear scroll), `tst_editor_bar_columns.qml` (columns, drag across, preview
  above), editor smoke (the preview's live components), and a smoke check that
  the Elements tab renders.

## Phase 5 — the bar's whole settings in the editor (2026-11-28)

Asked for: every bar setting that lived in the settings window moved to the
bar's own settings (the editor's Bar tab), separated by tabs within the Bar
category; the settings window loses them; the preview exactly like the screen,
frame borders included, inert.

- The Bar tab (`bar/desktop/BarTab.qml`) now has its own strip: **Layout**,
  **Elements**, **Frame and panels**, **Notifications**, **OSD**, **Widgets**,
  **Background**, **Capture**. `BarLayoutTab.qml` keeps the arrangement,
  `BarElementsTab.qml` + `bar/elements/` keep the blocks, `BarSettings.qml`
  carries the settings pages moved from `shell/pages/BarPage.qml` (deleted).
- The settings window has no Bar category: the rail entry, the page, the search
  entries and the now-unused words are gone.
- Preference reads and writes go through `bar/desktop/editorprefs.js` again
  (booleans/numbers coerced, writes through `vitrail.cli config set`).
- The preview follows the bar's edge and draws the screen frame at that edge
  (`frameVariant` + `VitrailFrame`, the frame is the bar when it is docked and
  not islands). It shows the shell's live element components, only the entries
  the bar would draw, and is inert.
- Gears open the editor on the Bar tab's Elements sub-tab, on the element's
  block (`startDesktopEdit(screen, "bar", id)`).

## Phase 6 — the final shape of the bar configuration (2026-11-28)

Asked for: the bar-wide switches inside Bar options; the settings tabs back in
the settings window; the element rows centred with a gear that opens that
element's settings dialog; no sub-tabs; the preview exactly like the screen.

- The **Bar tab** of the editor has no sub-tabs: the preview, one column of
  bar options (now including Monitor, Density, Hide on fullscreen and Drag to
  reorder), and the three element columns. Rows are centred; each row's gear
  (`editorBarConfigure-<id>`) opens `bar/desktop/ElementDialog.qml` with that
  element's block, and a popup's gear opens the editor on the same dialog.
- **Settings → Bar** is back with its six tabs (Frame and panels,
  Notifications, OSD, Widgets, Background, Capture) in
  `shell/pages/BarPage.qml`; the elements' blocks are not a page there.
- `bar/desktop/BarTab.qml`, `BarElementsTab.qml` and `BarSettings.qml` are
  gone; `BarLayoutTab.qml` is the editor's Bar tab.
- The preview follows the bar's edge and draws the frame at that edge when it
  has borders (a docked, non-islands bar is the frame's thick side).

## Phase 7 — the output menu (2026-12-04)

- `vitrail.audio state` gains `outputs`: one row per physical output. A card's
  HDMI/DisplayPort ports are each a row (two monitors, two choices); any other
  card is one row on the port it plays on (an analog output and its S/PDIF
  sibling are the same speakers). `form` says what the device is (monitor,
  headphones, Bluetooth, speakers) from the port, the card's hints and its
  headset input.
- `output <device> <profile-index> <profile-name>` switches a port and makes
  the sink it exposes the default. The chosen profile keeps the card's input
  when it has one (duplex), so choosing an output no longer loses the mic.
- The OSD's device card and the volume popup's output chooser use the list,
  with the device glyph and the radio. The three OSD cards read their list when
  they open (outputs, microphones and the displays' brightness), not in the
  background; an answer identical to the last one changes nothing, so selecting
  a device never rebuilds the rows. A name longer than its row shows in a
  tooltip beside the list (right, or left when there is no room), level with
  its row, so it covers no other option.
- The popup's device menus (the output and input choosers, and a stream's
  "play on") keep their option array until its content changes, and read it
  again when the menu opens; the 250 ms snapshot poll no longer rebuilds an
  open list.

## Phase 8 — per-app output menu and the missing analog port (2026-12-05)

- A non-video card lists its playing port plus every port it marks available, so
  a PC playing on S/PDIF still offers its analog line out. An unconfirmed
  sibling port (a headset's second jack) is not a second choice.
- A right click on an app's volume row in the OSD opens `bar/osd/StreamMenu.qml`
  beside the card: **Default** (the global sink) and every output the card
  shows (ports included, so both monitors are choices). A live sink moves every
  stream of the app with `pactl move-sink-input`; an inactive port is switched
  first (`audio output`) and the app follows the new default. The app's current
  output comes from the snapshot's streams. The menu is drawn by its own
  `VitrailLiquid`/`VitrailLiquidSkin`, like the card it comes from, is in the
  OSD window's mask, and joins the card's hover while it is used.
- The OSD, volume-popup and brightness sliders pass their wheel step as the
  slider's `stepSize`, so a high-resolution wheel accumulates partial turns
  into whole steps (5 % by default) instead of moving 1 % at a time.

## Phase 9 — rows, modal colours and the clock's popup widgets (2026-12-05)

Asked for: the editor rows with the glyph and name on the left and the controls
flush right; the element dialogs following the theme colours; and the clock
popup configured with any widget, each tab showing that widget's popup body with
its own style.

- [x] Row layout (`BarLayoutTab.qml`): the leading and trailing spacers are
  gone; a single flexible space after the label pushes the switch, the group
  selector, the gear and the arrows against the right edge.
- [x] Element dialog colours: `palette` collides with `Item.palette` (Qt 6.12);
  a binding to a plain JS object arrives `undefined` and every slider/switch
  fell back to black. The contract is `colors` from `BarLayoutTab` →
  `ElementDialog` → `ElementBlock` → `BarElementSection`/`DisksBootList` and
  every `<Id>Settings.qml`. The card reaches the theme's opacity instead of
  `opacity * 0.83`.
- [x] Clock popup: `dashboardWidgets` can hold the dashboard's own five or any
  bar element with a popup body (`panel: true` in `bar/widgets.js`). The tab
  loads the element's own `<Id>Panel.qml` through `DashboardPopout.panelFor`
  (the shell's `dashboardPanelFor`); the shell keeps that reader on while the
  tab is on screen (`dashboardShows` / `dashboardTab`) and refreshes it on the
  tab change (`dashboardRefresh` → `refreshPopupData`). Empty still means the
  five.
- [x] Tests: row placement and dialog colour in the QML suite; the dashboard
  extra page and its registry naming; `tst_clock_widgets`; the new
  `tests/fixtures/dashboard_smoke.qml` (a real offscreen Quickshell process
  loads an extra panel and sees the refresh ask); `test_dashboard_widgets.py`
  for the registry, the shell mapping and the data readers.
- Verification: 1574 Python, 1820 QML, 126 smoke checks, all green.
## Phase 10 — select menus, city search and reordering the clock (2026-12-05)

- The element blocks' `colors` contract lacked `surfaceHigh`: every `VitrailSelect`
  passed `panel: colors.surfaceHigh` and the menu opened black. It is now in
  `BarLayoutTab.colors`, and a test compares the menu panel with the theme.
- The development `sample` is no longer a clock widget: its registry entry lost
  `panel: true`, and the shell's `dashboardPanelFor` no longer maps it. The bar
  keeps the element as the reference.
- Weather settings: the city field is a search. It asks Open-Meteo's geocoder
  (`Weather.searchUrl` / `Weather.places`) only after the typing stops
  (`VitrailTokens.duration("slow") * 2`), ignores answers to older queries and
  shows the matching places; picking one fills the name. Add is one centred
  button under the field. New words in all six languages.
- Clock settings: the on widgets stay first, a divider separates them from the
  off ones, and a shown row reorders by dragging its grip (`BarDragHandle`).
  `Dash.moveTo` is the pure gap-to-order write; the preference is written once,
  on release, and the arrows remain as the keyboard path.
- Tests: `tst_element_dialog` (select panel, debounce, centred Add),
  `tst_clock_widgets` (`moveTo`, divider, drag handles, finish), `tst_weather`
  (search URL, geocoder places), `test_dashboard_widgets.py` (sample excluded,
  component mapping). 1574 Python, 1827 QML, 126 smoke checks green.
