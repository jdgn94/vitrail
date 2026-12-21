# Frame and bar

- `VitrailFrame` = full-screen fill minus the content hole (`OddEvenFill`),
  plus a glass stroke along the hole. Hole outline: `Frame.holePath()`.
  The default frame is `none`: the wallpaper is full-bleed, so a matte over it
  would tint the picture and, on glass, the compositor would blur it at the
  screen edges. `full` and `corners` remain opt-in in Settings → Bar.
- Bar variants (`VitrailVariants.bar`):
  - `docked`: the bar is the thick side of the frame (`hole[edge] = bar`).
    No own surface; slot padding clears the inner corners (`border + radius`).
  - `floating`: own `VitrailSurface` island, inset `border + gap` from the
    screen edge; reserves `border + gap + bar`.
  - `islands` (docked): the frame stays `border` thick (`hole[edge] = border`)
    and rises to the full bar thickness under each slot group (start / centre /
    end, empty ones skipped) as tabs of the frame; start and end islands are
    stretched into the screen corners. `reserve[edge] = bar`, so windows keep
    clear of them. Input mask = the three islands (`bar.startMask` …), not the
    whole strip.
  - `floatingIslands`: like `floating`, but one `VitrailSurface` pill per
    group instead of one long bar.
  - `Frame.islands(groups, edge, w, h, { bar, pad, inset }, merge)` turns the
    group content rects into island rects (pad = bar style gap).
  - `layout.dock[edge]`: where docked cards (popup, notification stack) hang
    from: `hole`, or `bar` past the islands, so they rise out of an island.
  - `layout.fillet`: the radius of the cards docked into the frame (islands,
    popups, the stack) — the window radius, independent of the frame variant.
    A fillet whose corner sits on a screen edge stays square: with `none`
    (no border, no screen corners) the islands keep square tops and round
    only the corners away from the screen; a popup touching the screen's end
    is square there too.
- `holePath` walks each edge as a depth profile: the tabs on one edge are
  merged (max depth per interval, equal neighbours joined) so a popup rising
  out of an island, or any overlap, is one outline. Every step is rounded with
  `min(R, |b - a| / 2, half the flats on both sides)`: the corner at the
  shallower depth bends like a base fillet (sweep 1), the deeper one like a
  tab corner (sweep 0). A profile touching an end of the edge takes that
  corner.
- Two tabs on perpendicular edges can share one corner (a top bar's end island
  stretched into the corner, the notification panel or toast stack starting
  from the bar's inner face). `Frame.corners()` resolves both cases:
  - When the perpendicular tab is at least as deep as the corner tab's width
    (and nothing on the corner tab's edge overlaps it), the corner tab hands
    the corner off to the perpendicular edge, so the outline steps from one
    inner face to the other.
  - When the corner tab is wider than the perpendicular tab (e.g. a wide bar
    island over the notification panel or toast stack), the corner tab stays on
    its own edge and the perpendicular tab extends into the corner; `holePath`
    joins the two profiles at their inner-face intersection with one concave
    fillet (`sweep 1`) and no seam, clamping adjacent steps to the remaining
    visible flat.
  Left unresolved, both would trace the inner face independently — drawing a
  seam across the join and a convex corner (or a chip cut out of the frame
  corner).
- Insets/corner animate in `VitrailFrame` (`leftInset`…, `corner`); anything
  glued to the frame must follow those animated values.
- `Frame.holePath(width, height, hole, radius, tabs, fillet, visualiser)` accepts
  an optional `visualiser` spec (`{ active, edges, style, values, maxDepth,
  coverage, bars }`) to carve edge audio visualizer bars or smooth horizon waves
  directly into the frame's own path with zero overlap seam. Only flat frame
  segments (`d === 0`) and tabs explicitly tagged `visualiser: true` modulate;
  docked cards without it (`VitrailBar.islandTabs`, dock, popups, notification
  stack/panel, OSD) keep crisp flat silhouettes while neighbors taper compactly
  right up to their fillets.

## Bar layout document

`bar/layouts.js` is the one model of what the bar draws (and the panel's
widgets, the desktop and the lock screen). It holds:

- `WIDGETS`: `{ id, surface, group, label }` for every element of each
  surface. `group` is `start`, `center` or `end`; `label` is the i18n key.
- `CLUSTERS`: elements that share one pill while they are neighbours
  (`network`, `bluetooth`, `vpn`, `profile` → `connections`).
- `defaults(surface)`, `sanitize(text, surface)`, `effective(text, monitor,
  base, surface)`, `visible(group, hidden)`, `entries(group, hidden, surface)`,
  `move(order, id, delta)`, `toggle(hidden, id)` and `write(text, monitor,
  patch, surface)`.

The document lives in `bar.ini` (`barLayout`), one JSON object:

```json
{ "order": { "start": ["launcher", "notifications"],
             "center": ["media", "clock"],
             "end": ["recording", "tray", "network", "bluetooth", "vpn",
                     "profile", "battery", "keyboard", "power"] },
  "hidden": ["capture"],
  "density": "comfortable",
  "hideFullscreen": true,
  "monitors": { "DP-1": { "hidden": ["tray"] } } }
```

- Empty or invalid is `defaults()`: today's bar. `capture` (a region
  screenshot button) is the one element hidden by default.
- `sanitize` completes every group, drops unknown and duplicate ids and checks
  the types; it never loses an element.
- A monitor's `order` or `hidden` **replaces** the global field; a monitor
  without one follows the global value. The editor writes the whole field.
- `density` is `comfortable` or `compact`; `VitrailBar` scales its gaps with
  `VitrailTokens.density` and never the font.
- `hideFullscreen` (default true) hides the bar and the frame while the
  monitor's active workspace has a fullscreen window (`Hyprland.monitorFor`).

`bar/shell.qml` renders each group with a `Repeater` over `entries(...)`; a
`Loader` instantiates the element's `Component` (`widgetComponent(id)`) and
registers it in `monitor.loaded`, which `monitor.anchorFor(kind)` uses for
popups opened without a button. The settings window's Bar → Editor tab edits
the document (`shell/pages/BarPage.qml`), with a monitor selector, per-group
switches and arrows, density and the fullscreen switch.

### The editor's preview strip

`bar/desktop/BarPreview.qml` is the bar, not a schematic: only the strip (no
card, no wallpaper), placed on the side of the Bar tab's list the bar sits on
screen (a `GridLayout` with `Layout.row/column` from the edge). Geometry comes
from `Frame.layout` (`bar.margin`, `bar.padding`) and `VitrailTokens.bar`;
docked is square and flush, floating a rounded island, islands one per group.
Faces are the bar's own types: `BarElementBase` (glyph from `Elements.icon`,
the registry), `BarChip`, `BarDivider`. Hidden elements stay, at
`VitrailTokens.barPreview.hidden`; the drop target is a primary tint at
`barPreview.target`. A strip longer than its box is `scale`d, never clipped.

- An inline `component` does not see the file's ids: pass the owner in
  (`required property Item preview`).
- A delegate that may be one of several faces is a `Loader` over per-kind
  `Component`s, not every face with `visible` toggles (4× the objects).
- `createTemporaryObject(c, parent, { doc: {...} })` turns nested JS arrays
  into lists that fail `Array.isArray`: assign a document after creation.
- `gallery/Main.qml`: everything after `component Preview` is inside that
  component and is built once per frame × bar × edge tile (80×). New gallery
  sections go in the main `ColumnLayout`, before it.
