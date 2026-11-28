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
