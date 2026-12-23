// The widgets every surface draws, in the order a surface lists them. One
// registry for the bar, the notification panel, the desktop and (later) the
// lock screen: a surface stores only which ids it shows, in which order, and
// the size and style of each one (bar/layouts.js).
//
// shapes:
//   { id, surfaces, group, labelKey, icon, sizes, styles,
//     fixed?, optional?, interactive?, panel? }
// `surfaces` names every surface that may show the widget; `labelKey` is the
// i18n key its editor row shows; `sizes` / `styles` are the values that
// widget understands (the first size is the default when "md" is absent).
// `fixed` keeps the element in its own group (the launcher, the tray and the
// power button); `optional` keeps it out of the built-in document while a
// document may still place it (the divider); `interactive` marks a desktop
// widget that takes the pointer.
.pragma library

var WIDGETS = [
    // --- the bar (bar → Editor)
    { id: "launcher", surfaces: ["bar"], group: "start", fixed: true, labelKey: "bar.widget.launcher", icon: "apps", sizes: [], styles: [] },
    { id: "workspaces", surfaces: ["bar"], group: "start", labelKey: "bar.widget.workspaces", icon: "view_column", sizes: [], styles: [] },
    { id: "notifications", surfaces: ["bar"], group: "start", labelKey: "bar.widget.notifications", icon: "notifications", sizes: [], styles: [] },
    { id: "title", surfaces: ["bar"], group: "center", labelKey: "bar.widget.title", icon: "desktop_windows", sizes: [], styles: [] },
    { id: "media", surfaces: ["bar"], group: "center", labelKey: "bar.widget.media", icon: "play_circle", sizes: [], styles: [] },
    { id: "clock", surfaces: ["bar"], group: "center", labelKey: "bar.widget.clock", icon: "schedule", sizes: [], styles: [] },
    { id: "capture", surfaces: ["bar"], group: "end", labelKey: "bar.widget.capture", icon: "screenshot_monitor", sizes: [], styles: [] },
    { id: "recording", surfaces: ["bar"], group: "end", labelKey: "bar.widget.recording", icon: "stop_circle", sizes: [], styles: [] },
    { id: "tray", surfaces: ["bar"], group: "end", fixed: true, labelKey: "bar.widget.tray", icon: "widgets", sizes: [], styles: [] },
    { id: "network", surfaces: ["bar"], group: "end", labelKey: "bar.widget.network", icon: "lan", sizes: [], styles: [] },
    { id: "bluetooth", surfaces: ["bar"], group: "end", labelKey: "bar.widget.bluetooth", icon: "bluetooth", sizes: [], styles: [] },
    { id: "vpn", surfaces: ["bar"], group: "end", labelKey: "bar.widget.vpn", icon: "shield_lock", sizes: [], styles: [] },
    { id: "profile", surfaces: ["bar"], group: "end", labelKey: "bar.widget.profile", icon: "speed", sizes: [], styles: [] },
    { id: "battery", surfaces: ["bar"], group: "end", labelKey: "bar.widget.battery", icon: "battery_full", sizes: [], styles: [] },
    { id: "volume", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.volume", icon: "volume_up", sizes: [], styles: [] },
    { id: "updates", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.updates", icon: "update", sizes: [], styles: [] },
    { id: "disks", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.disks", icon: "storage", sizes: [], styles: [] },
    { id: "containers", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.containers", icon: "deployed_code", sizes: [], styles: [] },
    { id: "peripherals", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.peripherals", icon: "battery_full", sizes: [], styles: [] },
    { id: "brightness", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.brightness", icon: "brightness_high", sizes: [], styles: [] },
    { id: "resources", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.resources", icon: "monitoring", sizes: [], styles: [] },
    { id: "netusage", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.netusage", icon: "swap_vert", sizes: [], styles: [] },
    { id: "health", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.health", icon: "warning", sizes: [], styles: [] },
    { id: "privacy", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.privacy", icon: "shield_lock", sizes: [], styles: [] },
    { id: "weather", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.weather", icon: "partly_cloudy_day", sizes: [], styles: [] },
    { id: "market", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.market", icon: "monitoring", sizes: [], styles: [] },
    { id: "downloads", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.downloads", icon: "download", sizes: [], styles: [] },
    { id: "pomodoro", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.pomodoro", icon: "timer", sizes: [], styles: [] },
    { id: "notes", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.notes", icon: "edit_note", sizes: [], styles: [] },
    { id: "dnd", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.dnd", icon: "bedtime", sizes: [], styles: [] },
    { id: "caffeine", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.caffeine", icon: "coffee", sizes: [], styles: [] },
    { id: "clipboardbar", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.clipboardbar", icon: "content_paste", sizes: [], styles: [] },
    { id: "colorpicker", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.colorpicker", icon: "colorize", sizes: [], styles: [] },
    { id: "modes", surfaces: ["bar"], group: "end", panel: true, labelKey: "bar.widget.modes", icon: "bolt", sizes: [], styles: [] },
    { id: "keyboard", surfaces: ["bar"], group: "end", labelKey: "bar.widget.keyboard", icon: "keyboard", sizes: [], styles: [] },
    { id: "power", surfaces: ["bar"], group: "end", fixed: true, labelKey: "bar.widget.power", icon: "power_settings_new", sizes: [], styles: [] },
    // A structural element a document may place as many times as it likes
    // (`divider`, `divider-2`…): a 1 px line, no content and no input.
    { id: "divider", surfaces: ["bar"], group: "center", optional: true, labelKey: "bar.widget.divider", icon: "vertical_split", sizes: [], styles: [] },

    // --- the notification panel (bar → Editor → Panel)
    { id: "media", surfaces: ["panel", "desktop", "lockscreen", "aod"], labelKey: "panel.widget.media", icon: "play_circle", sizes: ["sm", "md", "lg"], styles: ["disc", "cassette", "cover", "backdrop", "minimal"], interactive: true },
    { id: "toggles", surfaces: ["panel", "desktop"], labelKey: "panel.widget.toggles", icon: "toggle_on", sizes: ["sm", "md", "lg"], styles: ["grid", "pill", "compact"], interactive: true },
    { id: "capture", surfaces: ["panel"], labelKey: "panel.widget.capture", icon: "screenshot_monitor", sizes: ["sm", "md", "lg"], styles: [], interactive: true },
    { id: "notes", surfaces: ["panel", "desktop", "lockscreen"], labelKey: "panel.widget.notes", icon: "edit_note", sizes: ["sm", "md", "lg"], styles: ["card", "checklist", "sticky", "plain", "minimal"], interactive: true },
    { id: "session", surfaces: ["panel"], labelKey: "panel.widget.session", icon: "power_settings_new", sizes: ["sm", "md", "lg"], styles: [], interactive: true },

    // --- the desktop (bar → Editor → Desktop)
    { id: "clock", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.clock", icon: "schedule", sizes: ["sm", "md", "lg"], styles: ["full", "compact", "minimal", "stacked", "overlap", "pill", "oval", "split", "editorial", "card", "analogClassic", "analogClassicMinimal", "analogModern", "analogMinimal"], interactive: false },
    { id: "weather", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.weather", icon: "partly_cloudy_day", sizes: ["sm", "md", "lg"], styles: ["card", "pill", "forecast", "hourly", "minimal"], interactive: false },
    { id: "resources", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.resources", icon: "monitor_heart", sizes: ["sm", "md", "lg"], styles: ["mosaic", "arcs", "bars", "pills"], interactive: false },
    { id: "pomodoro", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.pomodoro", icon: "timer", sizes: ["sm", "md", "lg"], styles: ["ring", "card", "pill", "plain"], interactive: true },
    { id: "timer", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.timer", icon: "av_timer", sizes: ["sm", "md", "lg"], styles: ["ring", "card", "pill", "plain"], interactive: true },
    { id: "calendar", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.calendar", icon: "calendar_month", sizes: ["sm", "md", "lg"], styles: ["month", "day", "week", "minimal"], interactive: true },
    { id: "modes", surfaces: ["desktop"], labelKey: "bar.widget.modes", icon: "bolt", sizes: ["sm", "md", "lg"], styles: ["grid", "pills", "compact"], interactive: true },
    { id: "greeting", surfaces: ["desktop", "lockscreen"], labelKey: "panel.widget.greeting", icon: "sentiment_satisfied", sizes: ["sm", "md", "lg"], styles: ["combined", "greeting", "habits"], interactive: true },
    { id: "countdown", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.countdown", icon: "hourglass_top", sizes: ["sm", "md", "lg"], styles: ["card", "ring", "minimal"], interactive: true },
    { id: "worldclock", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.worldclock", icon: "public", sizes: ["sm", "md", "lg"], styles: ["list", "cards", "dials"], interactive: true },
    { id: "devices", surfaces: ["desktop", "lockscreen", "aod"], labelKey: "panel.widget.devices", icon: "devices", sizes: ["sm", "md", "lg"], styles: ["rings", "bars", "compact"], interactive: false },
    { id: "health", surfaces: ["desktop"], labelKey: "panel.widget.health", icon: "monitor_heart", sizes: ["sm", "md", "lg"], styles: ["card", "pills", "minimal"], interactive: true },
    { id: "netusage", surfaces: ["desktop"], labelKey: "panel.widget.netusage", icon: "swap_vert", sizes: ["sm", "md", "lg"], styles: ["graph", "compact", "pill"], interactive: false },
    { id: "disks", surfaces: ["desktop"], labelKey: "panel.widget.disks", icon: "storage", sizes: ["sm", "md", "lg"], styles: ["bars", "rings", "compact"], interactive: true },
    { id: "market", surfaces: ["desktop"], labelKey: "panel.widget.market", icon: "monitoring", sizes: ["sm", "md", "lg"], styles: ["list", "cards", "ticker"], interactive: true },
    { id: "containers", surfaces: ["desktop"], labelKey: "panel.widget.containers", icon: "deployed_code", sizes: ["sm", "md", "lg"], styles: ["list", "compact"], interactive: true },
    { id: "shortcuts", surfaces: ["desktop"], labelKey: "panel.widget.shortcuts", icon: "apps", sizes: ["sm", "md", "lg"], styles: ["grid", "dock", "list"], interactive: true },
    { id: "ownerInfo", surfaces: ["lockscreen", "aod"], labelKey: "panel.widget.ownerInfo", icon: "person", sizes: ["sm", "md", "lg"], styles: ["pill", "plain", "card"], interactive: false },
    { id: "charging", surfaces: ["lockscreen", "aod"], labelKey: "panel.widget.charging", icon: "battery_charging_full", sizes: ["sm", "md", "lg"], styles: ["pill", "ring", "bar"], interactive: false },
    { id: "lockStatus", surfaces: ["lockscreen", "aod"], labelKey: "panel.widget.lockStatus", icon: "shield_lock", sizes: ["sm", "md", "lg"], styles: ["pills", "compact", "minimal"], interactive: false },
    { id: "glance", surfaces: ["lockscreen", "aod"], labelKey: "panel.widget.glance", icon: "auto_awesome", sizes: ["sm", "md", "lg"], styles: ["inline", "stacked", "minimal"], interactive: false },
    { id: "liveActivity", surfaces: ["lockscreen", "aod"], labelKey: "panel.widget.liveActivity", icon: "hourglass_top", sizes: ["sm", "md", "lg"], styles: ["pill", "card", "minimal"], interactive: false },
    { id: "lockNotifications", surfaces: ["lockscreen", "aod"], labelKey: "panel.widget.lockNotifications", icon: "notifications", sizes: ["sm", "md", "lg"], styles: ["stack", "compact", "icons"], interactive: true },
    { id: "unlock", surfaces: ["lockscreen"], labelKey: "panel.widget.unlock", icon: "key", sizes: ["sm", "md", "lg"], styles: ["glass", "compact", "transparent", "spotlight", "bento", "bordered"], locked: true, interactive: true },
    // The picture the wallpaper library chose or a custom photo/folder frame.
    { id: "image", surfaces: ["desktop", "lockscreen"], labelKey: "panel.widget.image", icon: "image", sizes: ["sm", "md", "lg"], styles: ["rounded", "polaroid", "circle", "squircle", "cookie"], interactive: true },
    { id: "visualizer", surfaces: ["desktop"], labelKey: "panel.widget.visualizer", icon: "graphic_eq", sizes: ["sm", "md", "lg"], styles: ["bars", "horizon", "waves", "circle", "reflection"], interactive: false }
]

// The same widget id may exist on more than one surface ("media" is on the bar,
// the panel and the desktop); `find` takes the surface to tell them apart.
function on(surface) {
    var name = surface || "panel"
    return WIDGETS.filter(function (widget) {
        return widget.surfaces.indexOf(name) >= 0
    })
}

// The bar elements that have a popup body other surfaces may show (the
// clock's dashboard tabs). Registry order.
function panels() {
    return on("bar").filter(function (widget) {
        return widget.panel === true
    })
}

function find(id, surface) {
    var list = on(surface)
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id)
            return list[i]
    }
    // Every divider shares one registry entry, whatever its suffix.
    if (isDivider(id)) {
        for (var j = 0; j < list.length; j++) {
            if (list[j].id === "divider")
                return list[j]
        }
    }
    // Every photo frame shares one registry entry, whatever its suffix.
    if (isImage(id)) {
        for (var k = 0; k < list.length; k++) {
            if (list[k].id === "image")
                return list[k]
        }
    }
    return null
}

// A divider id: `divider`, then `divider-2`, `divider-3`… A document may place
// as many as it likes, so they need their own ids.
function isDivider(id) {
    return typeof id === "string" && /^divider(-\d+)?$/.test(id)
}

// A photo frame id: `image`, then `image-2`, `image-3`…
function isImage(id) {
    return typeof id === "string" && /^image(-\d+)?$/.test(id)
}

function baseId(id) {
    return isImage(id) ? "image" : (isDivider(id) ? "divider" : id)
}

function defaultSize(widget) {
    if (!widget || !widget.sizes || widget.sizes.length === 0)
        return "md"
    return widget.sizes.indexOf("md") >= 0 ? "md" : widget.sizes[0]
}

// The natural width of a desktop widget at a size. It is a layout constant of
// the registry, so the editor canvas and the real background layer agree; the
// height always comes from the widget's content.
var DESKTOP_WIDTH = {
    clock: 280, calendar: 360, weather: 320, resources: 360,
    pomodoro: 300, timer: 300, media: 360, toggles: 380, notes: 300,
    image: 340, modes: 320, greeting: 340, countdown: 320, worldclock: 340,
    devices: 320, health: 320, netusage: 340, disks: 340, market: 340, containers: 340,
    shortcuts: 340, ownerInfo: 320, charging: 280, lockStatus: 360, glance: 380, liveActivity: 340, lockNotifications: 360, unlock: 368, visualizer: 520
}

function widthOf(id, size) {
    var base = DESKTOP_WIDTH[baseId(id)] || 300
    var factor = size === "sm" ? 0.85 : (size === "lg" ? 1.25 : 1)
    return Math.round(base * factor)
}

// The registry size closest to a width: the in-place editor turns a corner
// drag into one of the widget's own sizes, so a widget is never a size the
// registry does not know.
function sizeForWidth(id, width) {
    var widget = find(id, "desktop")
    if (!widget || !widget.sizes || widget.sizes.length === 0)
        return "md"
    var best = widget.sizes[0]
    var distance = Infinity
    for (var i = 0; i < widget.sizes.length; i++) {
        var current = Math.abs(widthOf(id, widget.sizes[i]) - width)
        if (current < distance) {
            distance = current
            best = widget.sizes[i]
        }
    }
    return best
}
