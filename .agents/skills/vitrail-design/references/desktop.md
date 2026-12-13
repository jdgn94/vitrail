# Desktop widgets

Widgets on the wallpaper are placed per monitor from **Bar → Elements →
Desktop**, or in place from the desktop's own right-click → **Edit**. They share
the registry and the components of the bar and the notification panel; the lock
screen is not part of this surface yet.

## Where it lives

- `bar/widgets.js` — the shared `WIDGETS` registry. A desktop entry has
  `surfaces: ["desktop"]`, `sizes` (`sm` / `md` / `lg`), `styles` (`full` /
  `compact` / `minimal`, `card` / `plain` / `minimal`, the player's `disc` /
  `cassette` / `minimal`, the image's `cover` / `contain` / `frame`) and
  `interactive`.
- `bar/widgets/DashboardClock.qml`, `DashboardCalendar.qml`,
  `DashboardWeather.qml`, `DashboardResources.qml`, `DashboardFocus.qml` — the
  dashboard's pieces, extracted with the common `size` / `variant` API so the
  popup and the desktop draw the same thing. `FocusWidget.qml` is their common
  card. The player, toggles and notes reuse `PanelWidget`; the image widget is
  `DesktopImage.qml` and follows the monitor's wallpaper from the library.
- `bar/widgets/DesktopWidget.qml` — one host: id → the right component, with
  the registry's width (`widthOf(id, size)`) and the content's height.
- `bar/desktop/DesktopData.qml` — weather/resources services, started once
  while any desktop widget exists.
- `bar/desktop/DesktopLayer.qml` — one `Scope` per monitor. Each placed widget
  is a small `PanelWindow` on the Background layer (`vitrail-wallpaper`
  namespace, so the existing background stack and its blur rule are reused);
  a non-interactive widget has an empty mask, an interactive one takes the
  pointer only inside itself. `hiddenFullscreen` follows the bar's
  `hideFullscreen` switch and the editor.
- `bar/layouts.js` — the `desktop` surface: `sanitize`, `effective`,
  `desktopAdd/Remove/Move/Configure`, `desktopCount`, `write`.
- `bar/desktop/DesktopEditMode.qml` + `DesktopEditLayer.qml` — the in-place
  editor (an Item for the tests, a Wayland overlay for the shell).
- `bar/desktop/DesktopMenu.qml` + `DesktopMenuLayer.qml` — the right-click menu
  (wallpaper strip, colors, presets, **Edit**, **Settings**) and
  `DesktopClickCatcher.qml` for the wallpaper's secondary button.
  `DesktopWallpaperTile.qml` draws one queued picture (a video shows its
  published first frame).
- `bar/desktop/policy.js` — the fullscreen/editor policy the shell follows:
  the notification panel and toasts leave with a fullscreen window or the
  editor; the OSD never does; the bar's window stays alive for the OSD even
  when the bar and frame stop drawing.

## Document

`bar.ini` `desktopLayout`; coordinates are **0..1 from the monitor's top-left**
and are clamped by `sanitize`:

```json
{"monitors": {"DP-1": {"widgets": [
  {"id": "clock", "x": 0.35, "y": 0.30, "size": "lg", "style": "full"}
]}}}
```

An empty document draws nothing. Each monitor has its own list; one widget per
id, unknown ids and duplicates dropped, size/style checked against the
registry.

## Right-click menu

The outer shell (`VitrailSurface` at `desktopEdit.menuRadius` with a 1 px
`outline` hairline border and `desktopEdit.menuPad` inner padding) starts with
the rotation queue as a horizontal carousel (`desktopEdit.strip`): the active
wallpaper (`wallpaper`, or `wallpaperLight` when `wallpaperSplit` is active in
light mode) renders as a wider hero tile (`strip.activeWidth`) with a
bottom-left circular check badge, while inactive neighbours peek beside it at
`strip.tile` width (`strip.height` tall, `strip.radius` corners). Images load
from `cache/previews/images/<stem>.jpg` first and fall back to the original
file on error; videos show `cache/previews/videos/<stem>.jpg`. Arrows and the
wheel scroll the strip, ending with a full-height rounded **+** tile that opens
Settings → Wallpaper. A click picks that picture with the usual transition and
palette pass, then closes the menu.

Below the carousel (separated by `desktopEdit.menuPad`), **Colors & themes**,
**Presets**, **Edit layout** and **Settings** (Súper + coma) sit as a grouped
stack of tonal row cards (`desktopEdit.menuRow`) with `gap` (3 px) micro-gaps,
`radiusOuter` on the group's outer corners and `radiusInner` on the inner
seams, plus a circular left icon badge (`badge`, `icon`). The **Colors &
themes** and **Presets** sub-pages use the same grouped geometry: a top-rounded
back row (`radiusOuter` top, `radiusInner` bottom) above either a bottom-rounded
tonal controls card or a scrollable stack of tonal preset rows ending in the
bottom-rounded **Save current look** row/form. Changing a color keeps the menu
open with the new value shown optimistically while the preference file catches
up; applying a preset or opening the editor/settings closes it.

The layer takes keyboard focus while open: Escape closes the menu (or returns
from a sub-page) and a saved look can be named in its field. The panel is
`VitrailTokens.desktopEdit.menu` wide; the carousel, grouped row, and preset
list scroll height are tokens too.

Presets are the shared document of `kit/presets.js`: factory looks plus the
user's saved ones, each a set of preference keys. The settings window's
**Presets** page edits the same `appearance.ini` `lookPresets` array.

## In-place editor

Right-click the desktop (`bar.ini` `desktopMenu`, on by default) → **Edit**
opens `DesktopEditLayer` on that monitor. The real widget windows leave (only
the edited monitor's), the bar and frame stop drawing, the notification panel
is disabled, and the desktop shrinks to 85% inside a full-screen container.
`Esc` or **Done** closes it; every change was already written to the document.

- Three tabs, desktop in the middle: **Bar**, **Desktop**, **Panel**. Phase 1
  edits the desktop; the other two show a coming-soon card in the same chrome.
- The bottom palette lists the four base widgets (`clock`, `media`, `image`,
  `notes`); a family opens its three registry `styles`, and choosing one places
  it (or restyles the placed one) through `desktopAdd` + `desktopConfigure`.
- A placed widget is a card at its normalised point, dragged with a
  `DragHandler`; the corner handle turns the drag width into the nearest
  registry size (`Widgets.sizeForWidth`), never a free pixel size. Selecting a
  card opens the inspector: size, style, font, weight, italic and remove.
- The editor is a plain `Item`; `DesktopEditLayer` only wraps it in the overlay
  and loads `fc-list` for the font picker. That is what makes the QML tests
  possible without a compositor.

## Editor canvas

Bar → Elements → Desktop shows the selected output's aspect ratio as a
`VitrailSurface` canvas. A card per placed widget is dragged with a
`DragHandler` (`target` the card, clamped to the canvas); the release writes
the normalised point. Adding is a row of kit buttons for the registry entries
not placed; the rows below the canvas set size, style or removal. The canvas
is the source of truth: the desktop itself is not edited in place.

## Adding a widget

1. Add the entry to `WIDGETS` with `surfaces: ["desktop"]`, its sizes/styles
   and whether it is interactive; add its `DESKTOP_WIDTH` entry if its content
   has no useful implicit width.
2. Build it from kit primitives with `size` / `variant` (or reuse an existing
   component).
3. Add a `Component` to `DesktopWidget.qml`; the registry and the editor pick
   it up automatically.
4. Keep the six `kit/i18n/*.json` files in sync (`panel.widget.<id>`, style
   names) and extend `tests/qml/tst_widgets.qml`.
