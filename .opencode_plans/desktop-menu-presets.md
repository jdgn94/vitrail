# Desktop menu + look presets

Goal: the desktop's right-click menu becomes a launcher for the wallpaper
queue, quick colors, saved looks, the layout editor and Settings; the same
looks get a page in the settings window.

## Tasks

- [x] `kit/presets.js`: pure factory/encode/decode/capture/apply helpers.
- [x] `appearance.ini` `lookPresets` key in `vitrail/prefs.map` and
      `shell/Prefs.qml`; README.
- [x] Settings window: new **Presets** category in the Look group, page with
      factory looks, saved looks, save/apply/rename/delete, and a search entry.
- [x] Desktop menu: wallpaper strip (images and video first frames), arrows,
      more tile, Colors & themes, Presets, Edit layout, Settings; keyboard
      focus while open; Esc closes.
- [x] Shell wiring: pick a wallpaper, apply a preset, open Settings at a page.
- [x] Tokens for the wider menu and the strip; design reference updated.
- [x] i18n keys in all six languages.
- [x] Tests: presets unit test, presets page, desktop menu signals, search
      index; QML smoke (130 passed), design-system and prefs-map checks.

## Crash triage (2026-12-06)

The bar's crash report is Quickshell 0.3.2 aborting inside
`QIcon::pixmap` → `QPixmap::load` while an app/tray icon is loaded during a
hot reload (`Terminate called without active C++ exception`; Qt SVG also
logged "requested buffer size is too big"). The same stack exists in the
14:11 crash, before this feature, and the 28 Nov one (`QIcon::fromTheme`).
The menu does not use QIcon: it draws wallpapers with QML `Image`/`MultiEffect`
and glyphs with the Material Symbols font. Rebuilt and tested live on DP-2:
open, Colors page, thumbnail pick and page swaps all keep the bar up, with no
QML error from the new files.
