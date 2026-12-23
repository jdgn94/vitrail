# Kit primitives and content patterns

## Type and icons (Material)

- Text: `tokens.font.family` = Roboto (`VitrailTokens.fontFamily`). Every raw
  `Text`/`TextInput` in kit, bar and settings sets it; `VitrailText` does it
  from the variant.
- Icons: Material Symbols, the family the user picks in **Fonts & icons → Icons**
  (`VitrailTokens.iconFamily`, derived from `VitrailTokens.iconVariant`: Rounded,
  Sharp or Outlined). Written as a ligature name on `icon:` (`VitrailIcon`, or
  `VitrailText` with `variant: "icon"`), never as `text` and never as code
  points: `VitrailIcons.resolve` checks the name against `kit/icons.js` and draws
  `question_mark` for anything it does not know (empty means "no icon").
  Icons are **never filled**: a selected / active icon is drawn in the accent
  colour and its shape never changes with the state (no `FILL` axis, no
  `filled` property).
- New icon name? Add it to `kit/icons.js` (and check it renders as one glyph:
  `TextMetrics.advanceWidth` under ~1.25 × pixelSize, see SKILL.md verification).
  `tests/test_icon_resolver.py` fails on a name the QML draws but the table
  lacks.

## Fills on glass are opaque

Popups are blurred layers (`vitrail-glass`). A translucent final colour
(`Qt.alpha(x, 0.14)`, `Qt.rgba(..., a)`, `opacity:` on a filled Rectangle)
drawn over the translucent card smears into a dark, soft inner edge.

- Use `VitrailTokens.solid(role | colour, amount, base)`: the colour
  pre-composited over `base` (default: the card's `surface`), alpha 1. Animate
  with `ColorAnimation`, never `opacity`.
- A shape that must vanish at rest is hidden with `visible`, not drawn at
  amount 0 (that is an opaque patch of card colour over the glass).
- A translucent tint over an already opaque parent (a highlight inside the
  `surfaceHigh` list) is fine; text colours with alpha are fine.
- Bar button highlights (opened / hovered / now playing) are the same: the bar
  is glass too, so `solid(role, amount)` over `surface`, shown with `visible`.
- The sunk look (`inset` button variant) only when the user asks for it.

## VitrailSlider (`kit`)

Material 3 expressive: thick track split by a 4 px vertical handle with a
gap each side (`tokens.slider`: `sm 8 / md 16 / lg 28`, `handle`, `gap`).

- `size` or `thickness` (px) sets the track; the handle is track + 4 × gap
  tall. Pressing the pointer or turning the wheel makes it `grow` taller and
  it settles back with the style's motion (no focus ring, no fill change).
- Keyboard focus keeps the handle visible instead: `focusWidth` thicker in
  the accent colour (never taller, so a click still settles back). Pointer,
  wheel and focus stay one pure state (`kit/slider.js`, tested in
  `tests/qml/tst_slider.qml`).
- `segments: [{ to: 0.8, color }, { to: 1, color }]` colours by level
  (fractions of the range): filled piece full colour, empty piece 28 % (both
  opaque, `VitrailTokens.solid`).
  Example: brightness, primary to 80 %, `error` after.
- End stop dot hollow by default (`stopFilled` fills it); hidden once the
  fill reaches it or when `endIcon` is set.
- `icon` sits inside the fill (on `accentForeground`), or just past the
  handle while the fill is too short; `endIcon` at the far end.
- `readOnly`: no handle, but the gap between filled and empty stays.
- `orientation: Qt.Vertical` stands it up (minimum at the bottom, `length` px
  tall by default); `pressed` says the pointer holds the handle. The slider is
  drawn along x and the whole thing turned a quarter, so input follows.
- `wheelStep` (0 = off, so sliders in scrolling pages keep scrolling): value
  units per wheel notch, up / right more. `kit/wheel.js` accumulates notches
  (120 angle units, or touchpad pixels) into whole `stepSize` steps clamped to
  from / to and emits `moved`; the owner follows it like a drag.
  Under Wayland the wheel arrives as a TouchPad device, and a `WheelHandler`
  accepts only Mouse by default: set `acceptedDevices: Mouse | TouchPad` on any
  new one. QtTest's `mouseWheel` sends a mouse, so it cannot catch this; only a
  real wheel over a real layer-shell surface does.
- `snap` forces every `moved` value onto the grid `from + k * stepSize`
  (`snapped(v)`), for values that are steps rather than a continuum (a monitor
  scale); a free slider keeps the pixel value. `decimals` sets the readout's
  digits (0: whole numbers), so a 1.25 × scale reads `1.25×`, not `1×`.
- `fillOpacity` (0..1) dims the fill as an opaque pre-tinted colour; 0 hides it.
- Outer ends are pills, ends at the handle nearly square (per-corner radii).

## VitrailButton (`kit/base`)

`variant` = emphasis, `tone` = colour family (`primary`, `secondary` =
inverse neutral, `info` = tertiary, `error`), `size` sm / md / lg / xl (xl: display-size icon, the session menu's round actions). Icon-only
buttons are circles; `enabled: false` fades to 45 %. `align: "left"` keeps a
full-width button's icon and label on the leading edge (the desktop menu's
rows); the default centres them.

| variant  | look                               | use it for                              |
|----------|------------------------------------|-----------------------------------------|
| elevated | solid, shadow rises on hover       | the one CTA floating over busy content  |
| flat     | solid, no shadow (default)         | main action of a card, dialog, row      |
| inset    | solid, sunk (top shadow)           | a toggle that is on, a chosen option    |
| tonal    | 22 % tint, ink in the tone         | secondary actions beside a flat one     |
| outlined | border only                        | alternatives, cancel, "open folder"     |
| text     | no fill, tinted hover              | low emphasis in content and menus (⋮)   |
| plain    | no fill, no hover tint, opacity    | toolbar / window icons (close, menu)    |

Elevation uses `RectangularShadow` (a `MultiEffect` layer blanks the fill).

## VitrailField (`kit/base`)

One text field everywhere (dialogs, toast reply, lock/login, the launcher).
`variant` outline (label floats into a notch of an animated `Shape` outline
from `shapes.outlinePath`) or filled (fill, label rides inside, bottom indicator
grows from the centre), or **search**: the launcher's bar — a pill (`radius` =
the box's half height, never the radius token), `surfaceHigh` fill with a
hairline outline, and a `RectangularShadow` behind it that lifts from
`field.lift` (blur, drop and ink alpha at rest) a step under the pointer and
another on focus (Google's bar is the reference). No label, no notch, no
indicator. `size` sm / md / lg; `label`, `placeholder`,
`leadingIcon`, `supportingText`, `error` + `errorText`, `shake()` on a new
error, `forceActiveFocus()` (it is a FocusScope).

`type: "password"` draws one random shape per character from `Shapes.distinct` (circle, square, triangle, clover4, flower, burst: the ones that stay distinct at text size; `VitrailBusy` uses all `names`) (`shapes.js`,
`VitrailShape`) over the real TextInput, which stays invisible but keeps the
text, cursor and selection. `sync()` on `textChanged`: growth inserts at
`cursorPosition - added`, shrinking removes at `cursorPosition`, so paste and
select-all-delete work. Pop in is scale 0 to 1 `OutBack` plus rotation
-45 to 0; leaving ones shrink out. The eye (`plain` button) cross-fades shapes
and text and keeps the focus.

## VitrailBusy (`kit/base`)

Loading indicator: a shape from `shapes.js` that turns and morphs into
another random one every `motion.cycle`, outgoing shrinks out, incoming pops in
(`OutBack`). `running`, `size`, `color`, `contained` (tinted disc). It fades
out and stops its timers when not running. `VitrailButton { busy }` swaps the
icon (or starts the label) with it and ignores clicks; use it for anything that
waits (polkit check, connecting).

## Progress tracks (`bar/notifications/ProgressRow.qml`, `bar/downloads/`)

A long task draws the same thin track: `VitrailTokens.slider.thin` high,
rounded, `VitrailTokens.solid("foreground", 0.15)` under
`VitrailTokens.color("primary")`. A known total grows the fill from the left;
an unknown one slides a quarter-width fill back and forth for
`VitrailTokens.duration("slow")`, and the row says "measuring" — never a
percentage the source did not give. The notification card (`ProgressRow`) and
the downloads button and popup share the look; the downloads button puts the
track under the download glyph as its `content` face.

Each downloads row leads with the app doing the download, in the same 10 %
foreground circle the notification avatar uses (`bar/downloads/DownloadIcon`,
with a Material `download` glyph when the theme has no icon for it); the toast
carries the same app icon.

A torrent that keeps sharing after it finishes takes the same row under a
**Seeding** header: the track is hidden, the name gets a Material `upload`
glyph, and the line reads `↑ average rate · uploaded · ratio`. An upload has no
Cancel (deleting one file is not cancelling a torrent) and no percentage; the
`downloadsShowSeeding` switch hides the whole group.

## VitrailColorPicker (`kit/composed`, built from `kit/base`)

The one colour picker: a wheel, a tone slider and a hex field that are one colour
and follow each other. Used by the capture editor's custom colour and by the
settings window's system colour (`AppearancePage`).

- `VitrailColorWheel` (base): every hue around the circle, saturation from the
  centre (grey) to the rim, painted by `kit/shaders/color-wheel.frag` at the
  token lightness (`colorPicker.lightness`); a press or drag picks (beyond the
  rim is the rim); the marker holds the picker's colour. The shader needs a real
  RHI backend: the `offscreen` platform uses the software one and draws no wheel,
  so look at it under `QT_QPA_PLATFORM=wayland` (pointer maths is tested anyway).
- `VitrailToneSlider` (base), not `VitrailSlider`: the whole track is the colour's
  own tones, black to the hue and saturation (middle) to white, repainted as the
  wheel moves; Left / Right step by `colorPicker.step`.
- `VitrailColorPicker` keeps hue / saturation / lightness (so a black or a grey
  does not lose the hue the wheel is on). `color` adopts a code from outside,
  `adopt(text)` does it by call (a reopened dialog whose `color` did not change),
  `hex` / `valid` read it back, `edited(hex)` reports the user's changes, `size`
  sm / md / lg. The field takes #RGB and #RRGGBB, with or without `#`; what was
  typed is not rewritten while typing. A field takes Escape (`escaped`) but not
  Return: it reaches the dialog's own key handler, so do not also forward an
  `accepted` signal or the dialog accepts twice.
- Maths (HSL, hex, wheel point <-> hue/saturation, one angle convention shared
  with the shader) is `kit/color.js`, tested in `tst_color.qml`; sizes are the
  `colorPicker` tokens. The wheel's `.qsb` is baked with `scripts/build-shaders.sh`.
- In a settings page put it in a `Popup { parent: Overlay.overlay; modal; dim:
  false }` like `VitrailPicker` (see the system colour dialog in `AppearancePage`);
  in a layer-shell card use the card's own `EditorDialog` (a `Popup` is not used
  there).
- `VitrailColorSwatch` (`kit/base`): Material You 3-slice colour pie (`Shapes.pieTopPath`,
  `pieBottomLeftPath`, `pieBottomRightPath` in `Shape.CurveRenderer`) sized from
  `VitrailTokens.swatch.diameter` (`primaryColor` top half, `secondaryColor`
  bottom-left, `tertiaryColor` bottom-right) with an animated selection ring
  (`VitrailTokens.swatch.ring` / `ringGap`, `VitrailTokens.duration("fast")`).

## Which selector when

- **Tabs** (`VitrailTabs`) navigate: they switch which section is shown, the
  content below changes and the rest of the page stays. Use them for a page's
  subcategories.
- **Segmented** (`VitrailSegmented`) chooses a value: a setting that is one of
  a few options (`mediaStyle`, a power mode, a unit). The choice is data, not
  navigation.
- **Select** (`VitrailSelect`) opens a list when the options do not fit or are
  many; the current value stays visible. Its menu is born on the field: the
  current option sits at the field's height, the options before it above and
  the rest below, so it never gets cut against the window. The menu is as wide
  as its longest option (never narrower than the field) and slides back inside
  the window's margin; past `maxRows` it scrolls so the current option stays on
  the field (as far as the list's ends allow). Reopening after picking another
  value re-scrolls to the new one — the list keeps no stale scroll.
- Rule of thumb: a section with a title and a body is tabs; a labelled setting
  is segmented.
- **Searchable app picker**: when the choice is one installed app and the list
  is long, use the picker of the Shortcuts widget in a modal, not a
  `VitrailSelect`. A read-only `VitrailField` (leading icon `apps`, placeholder
  `App (e.g. firefox.desktop)`) opens a `Popup` on `Overlay.overlay` (`modal:
  true`, `dim: false`, padding 0, centered, Escape/outside closes) sized to
  `min(480, window - 2·gap(xl))` with a title row and close button, its own
  search `VitrailField` (`leadingIcon: "search"`) and a capped `ListView` (24
  rows, 320 px max) of icon + bold name + muted description. Rows are
  transparent with a solid `primary` 0.16 hover highlight; a tap picks the app
  and closes the modal. The search ranks name/id prefix matches first, then
  substring matches in name, id or description (`shell/appsview.js searchApps`;
  Applications → Startup in `shell/pages/AppsPage.qml`; the bar equivalent is
  `bar/widgets/DesktopShortcuts.qml`).
- **App choice in a `VitrailSelect`** (Default apps): options may carry
  `iconPath` (application icon file) next to the Material `icon`; the field
  and the menu rows draw the picture with a `VitrailIcon` fallback, so the
  closed field shows the selected app's icon and name.
- **Installed row options**: each row action sits in the same fixed 32 × 32
  cell (`RowLayout` with `spacing: gap(xs)` and `Layout.alignment:
  Qt.AlignVCenter` on the row's icon, text column and action strip), so the
  columns line up across rows. Every cell carries a tooltip through one
  page-level `VitrailTooltip` host (`z: 100`, clamped inside the page): the
  `VitrailButton` calls `showTooltip`/`hideTooltip` from `onHoveredChanged`,
  and a protected row's locked cell uses a hover `MouseArea` with the reason as
  the tooltip's second line.

## Selection indicators

`VitrailTabs` tabs are `{ key, label, icon, count }`: `variant` is `underline`
(default, for popups and compact lists — one sliding accent underline under the
row) or `pills` (for settings pages — tonal `primary` active pill with an
accent icon and `foreground` label, dashed `ShapePath.DashLine` outline when
inactive, and an optional `count` pill badge). The optional `icon` (Material
Symbol) sits before the label and never fills (`FILL` stays 0). Every settings
tab carries one (a page's tab reuses its section's glyph). One keyboard stop,
Left / Right move the tab, a ring shows the focus.

`VitrailSegmented` options are `{ key, label, icon, rotation }`: the optional
`icon` (Material Symbol) sits before the label in the label's colour and fills
when chosen; an empty label makes the segment icon-only, and `rotation` (degrees)
turns that icon alone (the monitor's turn: 0° / 90° / 180° / 270°). Every
segmented control in the settings pages carries icons (theme `light_mode` /
`dark_mode` / `contrast`, alignment `align_horizontal_*` / `vertical_align_*`,
bar edge `*_panel_open`…). Icon tables written as `icons: ({ … })` are checked
by `tests/test_icons.py`.

`VitrailSegmented` (pill) and `VitrailTabs` (underline) draw ONE indicator
bound to `repeater.itemAt(currentIndex)` geometry and animate x / width
(`base`); `settled` skips the animation on first layout. Reuse that pattern
for any single-choice control (the settings rail does the same).

A row that does not fit the width the control was given scrolls sideways (wheel,
drag, touch) and nothing is cut: the indicator travels with the content, the
chosen item is brought into view whenever it changes, and `contentX` /
`contentWidth` are readable for a caller that draws its own affordance. A
choice set before the first layout (width 0) must not scroll the row: `reveal()`
waits for a width, and a width change reveals the current item again — without
that the pill starts half cut off (the emoji groups were).

## Monitors page

The canvas and the selected output's settings share **one scroll**: the canvas
leaves the top when the settings come up (no pinned strip). Dragging freezes
the canvas frame (`page.dragFrame`): the scale must not change under the
pointer; it re-fits once on release. On release `View.drop` joins the layout:
`View.snap` puts the output flush against the nearest edge (no gap, no overlap,
a shared segment of at least `View.threshold`, keeping the side it was dropped
on and lining its offset up with the others' edges / centres within that
threshold); then `View.tidy` slides any output left stranded (taking one out of
the middle) along the axis it shares until the layout is one group again, never
moving the dropped one. Positions are not normalised to 0,0 (negatives are
valid). While dragging, `View.guides` feeds `page.guideLines`: thin primary
lines (`VitrailTokens.monitorCanvas`) where edges / centres line up, a thicker
one on the flush edge; they go on release. Every physical output shows a `MonitorEditLayer` card at the
top centre while the page is open — the output's name, the same on every
screen; the old accent frame around the screen is gone, and the canvas
ring stays as the selection. The output's picture and bar overrides live in
their own categories (Wallpaper, Bar), one block per monitor.

The position is set **only** by dragging (no X / Y fields, no "automatic"
switch); the first move pins an automatic output where it stands on screen.
The canvas `Repeater` is modelled on `page.live.length`, never on an array
derived from the draft: a new array on every move rebuilds the delegates, the
tile under the pointer is destroyed and the drag dies after its first step.
Each tile reads its rectangle from `View.rectOfName`. Tiles are rounded with
opaque `VitrailTokens.solid` fills over `page.canvasColor` (foreground tint
unselected, primary tint plus a 2 px primary border when selected, a step
stronger on hover or lift), the name centred with the resolution (or the
mirror note) under it, the star top-right, `OpenHandCursor` / `ClosedHandCursor`.
The tile follows the pointer without delay and glides to its snapped place
(`base` duration, `OutCubic`) only for the `base` span after a release.

## Settings window (shell/main.qml)

Frameless, floated + centred by the Hyprland rule `vitrail-float` (class
`org.qt-project.qml`, title contains "Vitrail"). Title centred, `plain`
close. `VitrailSidebar`: collapse toggle, items grouped (`group` key → `groups` labels: look / desktop / system),
sliding tonal pill with accent border, subtle `cookie9` `VitrailShape` halo
behind the active icon (`card.railBadge`). Content sits in a `surfaceHigh` card
with a 1 px `outline` border; the category header places its glyph inside a
scalloped `cookie9` badge (`card.headerBadge`) beside the title and an
accent-bordered status pill (`LIVE` / `ON SAVE`).
Categories: appearance (Colors & themes), fonts, wallpaper, design, presets | bar, windows, monitors, terminal, launcher |
input, sound, language, datetime, connection, plugins. Pages: `Flickable` → `Section { icon; title }` (which renders as a rounded tactile card with `card.radiusFactor`, `card.fillAlpha` tint over `surfaceHigh`, 1 px `outline` border, `cookie9` `card.sectionBadge` icon badge, hairline divider and `gap("md")` rows when titled, and stays flat with zero margins when untitled inside an editor accordion) → `VitrailSettingRow { icon;
label; description; <control> }`; sliders full width inside a Section. A page with
more than one topic splits them into `VitrailTabs { variant: "pills" }` subcategories
(`property string tab`, sections `visible: page.tab === key`, scroll reset
on tab change); single-topic pages (Language) have none. Date & time
(zone / clock) and Plugins (media / installed) are tabbed too.

### Appearance page (Colors & themes)

`shell/pages/AppearancePage.qml` combines a hero wallpaper row (rounded
`MultiEffect` desktop preview with 4-dot palette pill and `elevated` Change
wallpaper CTA on the left; stacked Lock screen and Light mode cards with
`cookie9` `VitrailShape` badges on the right opening a shared library/file
picker `Popup`) above a Colour scheme card (`cookie9` header badge, `activeSummary`
subtitle, Auto/Light/Dark mode pills, and 4 filter pills with `ShapePath.DashLine`
inactive outlines: Wallpaper colors from `schemes.json` / `Themes.wallpaperPreviews`,
32 curated `Themes.PRESET_THEMES`, user-created custom themes with dashed Add card,
and Customize for surface material, opacity and launch animation), followed by a
System color & contrast card (Auto chip, 19 Material 500 swatches, custom color
picker swatch, and `palette.contrast` segmented control — merged from the former
`ColorsPage` and `WallpaperPage`). Search jumps to `theme` / `surface` map to
`wallpaper` / `customize`.

### Every choice made by sight is one picker

`VitrailPicker` is the field that opens a mosaic: icon packs, cursor packs,
system/console fonts, and the wallpaper effects all use it. Two triggers:
`large` is the approved card for the icon and cursor pages (the whole mosaic
over the name, a real radius); the default is a select field — the value, an
optional thumbnail and a chevron — which reads like `VitrailSelect` and is what
the font and effect rows use. The dialog is always the same `GridView` mosaic
with the name under each cell, a search box (`searchHint`), tabs and buttons
under the grid (`actions`). Variants are the cells: `cellPreview` for a square
mosaic (icons, cursors), `family` for "Aa" (fonts), and
`cellArtWidth`/`cellArtHeight` for one wide, rounded picture (an effect
preview). Adding a picker to a row is one control, not a new dialog.

## Pages that act on the system (ConnectionPage)

`qml6` cannot run commands, so a page that changes the system asks and reads
through files:

- Read: `bin/vitrail-settings` injects a JSON state as an argument
  (`--network`, from `vitrail/network.py`); `main.qml` parses it with
  `Args.json` and passes it down.
- Ask: the page writes a request string and raises an integer counter in an
  ini (`connectionRequest` / `connectionSeq`, area `connection`);
  `apply-settings.sh` acts once per counter value.
- Answer: the tool rewrites a JSON file in the config folder (`updated` in
  ms); while a request waits the page polls it with `XMLHttpRequest`
  (`QML_XHR_ALLOW_FILE_READ=1`, timers `motion.poll` / `motion.patience`) and
  shows whichever copy has the larger `updated`.
- A background request (the VPN tab's `vpn-probe`) never busies the page: the
  one channel is shared through `shell/vpnqueue.js` (a click during a probe is
  the one pending request and goes out when the probe answers).
- While a real request is in flight every action control is disabled and the one
  that asked shows `VitrailButton { busy }`; the refresh button asks `refresh`.
- Rows are `VitrailSettingRow` (state icon, name, `a · b · c` description) with
  a `tonal` `VitrailButton` (`secondary` tone when it undoes: Disconnect);
  radios are a `VitrailSwitch` row. Tabs are a `VitrailTabs` with icons
  (internet / VPN / Bluetooth) beside the refresh button; the page's controls
  after it are Tab-reachable.
  A missing tool shows a one-line `content` text instead of its rows.

### Drill-in views inside a tab (ConnectionPage, VPN tab)

- A tab that needs more than a list swaps its content for a **view** instead of
  opening a dialog: `page.vpnView` is `list`, `global`, `import` or `connection`
  (`page.vpnId`), each view its own file (`VpnList`, `VpnGlobal`,
  `VpnConnection`; `import` is the reusable `VpnImport` form, also the last
  block of `VpnGlobal`, with `escaped` / `imported` signals) that takes the page as `property var page` and calls
  `page.ask`, `page.t`, `page.back()`. Deep link: `--view`.
- The row that opens a view carries a `plain` `tune` button at its LEFT; the
  button to the section's global view is a `tonal` `settings` button at the END
  of the section. A view starts with a `plain` `arrow_back` and a `title`;
  its blocks are `Section`s. Escape closes the innermost open thing (an inline
  form, a confirmation) and then leaves the view: the view root takes the
  focus when it opens, and every field forwards `onEscaped` to the same
  `dismiss()` (a QML function cannot be called `escape`).
- Anything that cannot be undone asks inline with `ConfirmRow` (message,
  `outlined` cancel with the focus, `flat` error action; Escape cancels).
  Removing a credential or a connection uses it; there is no modal.
- An item with settings of its own expands an indented form under its row
  (`page.editing`, one open at a time): fields, then a right-aligned Cancel
  and Save. Enter in a field saves; a field that rejects its input sets
  `error`, `errorText` and calls `shake()`; `onTextChanged` clears it.
- Lists that sit next to forms (`page.tunnels`, `credentials`, `domains`) are
  replaced only when their JSON changes (`page.adopt()`), so a state that says
  the same (the periodic probe) never rebuilds a Repeater and wipes what is
  being typed.
- Grouped lists are computed from the flat list each time (`shell/vpnview.js`
  `groupDomains`, same registrable-domain heuristic as `vitrail/network.py`);
  nothing derived is stored. A group row shows counts and a chevron; its
  names open under it, each with a `text` `error` `delete` button.
- Secrets: a `type: "password"` field masks input as shapes with an eye; its
  text goes to `page.sendSecret`, which hands it to `SecretFile`
  (`Qt.labs.settings` at `$XDG_RUNTIME_DIR/vitrail-secret-<nonce>.ini`) and
  sends a request that names only the nonce; the field is cleared at once and
  a request that carried a user name is erased from `connection.ini` once it
  is answered.
- File choosers use `QtQuick.Dialogs.FileDialog` next to a typed-path field
  (`bin/vitrail-settings` sets `QT_QPA_PLATFORMTHEME=xdgdesktopportal` so the
  dialog is the portal's, not Qt's plain one).
- Vitrail-only data lives in one JSON pref edited by the pure helpers of
  `shell/vpnsettings.js` (copy in, copy out, `null` = nothing changed); the
  rest is read from the tool it belongs to, never copied.
- A VPN failure shows one `content` line in the error colour above the view
  (`result` of the state); the journal has the details.
- Anything stored by the window goes through QSettings, which escapes
  quotes and backslashes even in values it does not wrap (a one-entry JSON
  has no comma, so it is unquoted but escaped); `vitrail/prefs.py`,
  `bar/prefs.js` and `network.qt_value` decode on read.

## Popup content (bar/network/NetworkPanel.qml, VpnPanel.qml)

Internet and VPN are separate bar buttons and popouts (`network`, `vpn`); they
share `Scroller.qml` (cards `gap("sm")` apart), and `network.js` / `vpn.js` hold
the pure helpers (tested in `tst_network.qml`, `tst_vpn.qml`).

- Status header: glyph on a tinted disc (`size("display")`), `subtitle`
  title, `content` status line, optional primary pill badge (the VPN panel
  shows the provider of the tunnel that is up).
- Connections, Ethernet, Wi-Fi and Bluetooth devices are `PopupCard`s (see
  `references/popups.md`, "Item cards everywhere"): glyph, name, caption, the
  VPN quality as `trailing`, and the connect / disconnect button (`tonal`
  primary to connect, `outlined` secondary on the active one) filling the row.
- Connection quality: `kit/base/VitrailQuality` (signal glyph + measurement
  in one colour: good `primary`, fair `info`, poor `error`, unknown `muted`),
  levels from `Vpn.level` in `bar/network/vpn.js` (good < 100 ms and no loss,
  fair < 250 ms and at most 10 % loss, poor; no latency is unknown, shown
  "—"). The VPN card shows it as its `trailing`; the settings VPN list shows
  it for every connection with the level word added.
- Long lists go in a `Scroller` (`visibleRows: 12` for cards, about four).
- State icons: Wi-Fi `signal_wifi_0_bar` → `network_wifi_{1,2,3}_bar` →
  `signal_wifi_4_bar`, offline `signal_wifi_off`, ethernet `lan`, VPN
  `shield_lock` (filled) / `shield`, also on the bar's VPN button.
- When NetworkManager lists no devices, `Networking.connectivity` (Full)
  still marks the system online.
