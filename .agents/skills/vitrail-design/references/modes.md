# System modes

Automatic and manual desktop profiles that switch look presets, Do Not Disturb,
night light, audio visualiser, wallpaper pause, and app automation.

## Layers

```
kit/modes.js                       pure model, defaults, CRUD, evaluate(), enterPlan() / exitPlan()
bar/shell.qml                      live evaluator, preference snapshot/restore, app runner, IPC `modes`
shell/pages/ModesPage.qml          status card, mode cards, rounded Popup editor
shell/main.qml + shell/search.js   category `modes` under `look` + search entries
vitrail/prefs.map + shell/Prefs.qml `systemModes`, `activeModeManual`, `modeSnapshot`
```

## Pure engine (`kit/modes.js`)

- `DEFAULTS` ships five built-in modes: `gaming`, `work`, `music`, `night`, `cinema`.
- `decode("")` returns the five defaults; `decode("[]")` returns `[]` so deleting
  all modes stays empty until `restoreDefaults()` clears `systemModes` back to `""`.
- `evaluate(modes, ctx)` resolves `manualId` first, then enabled modes passing
  `rules.blockIfApps` / `rules.requireApps` ranked by `priority`, trigger kind
  (`game` > `app` > `schedule`), and list order.
- `enterPlan` / `exitPlan` compute preference overrides and store prior values in
  `modeSnapshot` so leaving a mode restores what it changed.

## Live evaluator & IPC (`bar/shell.qml`)

- Binds `activeModeEval` to `systemModesList`, `activeModeManual`, open/focused
  Hyprland window classes, `fullscreenAnywhere`, and `shell.now`.
- `reconcileActiveMode()` restores `modeSnapshot`, closes `closeAppsOnExit`
  windows, applies the next mode's `enterPlan`, and launches missing `launchApps`.
- `IpcHandler { target: "modes" }` exposes `toggle(id)`, `clear()`, and `status()`.

## Settings page (`shell/pages/ModesPage.qml`)

- Top `Section` (`bolt`) shows active manual override or automatic status, plus
  **New mode** and **Restore defaults** buttons.
- List `Section` (`layers`) renders one card per mode (`cookie9` icon badge,
  priority pill, trigger/action chips, manual toggle, enable switch, edit, and
  two-click delete confirmation).
- Rounded editor `Popup` edits name, `Modes.ICONS`, priority, triggers (games,
  app classes/match, schedule + weekdays), exceptions, actions, and automations.
