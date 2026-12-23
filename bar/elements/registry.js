// The bar elements that have a settings block of their own, and the file that
// draws it (shell/pages/elements/). The Bar category's Elements tab lists
// one block per element;
// an element that is not here has no options beyond the bar's own (the
// launcher, the workspaces, the tray...). A new element adds its file and one
// line here (docs/bar-elements.md).
.pragma library

var FILES = {
    "workspaces": "WorkspacesSettings.qml",
    "volume": "VolumeSettings.qml",
    "updates": "UpdatesSettings.qml",
    "disks": "DisksSettings.qml",
    "containers": "ContainersSettings.qml",
    "brightness": "BrightnessSettings.qml",
    "peripherals": "PeripheralsSettings.qml",
    "resources": "ResourcesSettings.qml",
    "netusage": "NetUsageSettings.qml",
    "health": "HealthSettings.qml",
    "privacy": "PrivacySettings.qml",
    "weather": "WeatherSettings.qml",
    "market": "MarketSettings.qml",
    "downloads": "DownloadsSettings.qml",
    "dnd": "DndSettings.qml",
    "caffeine": "CaffeineSettings.qml",
    "clock": "ClockSettings.qml",
    "media": "MediaSettings.qml",
    "pomodoro": "PomodoroSettings.qml",
    "notes": "NotesSettings.qml",
    "clipboardbar": "ClipboardBarSettings.qml",
    "colorpicker": "ColorPickerSettings.qml",
    "modes": "ModesSettings.qml",
    "tray": "TraySettings.qml"
}

// The block's file, relative to the tab that loads it, or "" for an element
// with no options of its own.
function file(id) {
    return FILES[id] === undefined ? "" : FILES[id]
}

function has(id) {
    return FILES[id] !== undefined
}

// Every element with a block, in the registry's order (bar/widgets.js is what
// decides the bar's order; this is only the settings list).
function ids() {
    return Object.keys(FILES)
}
