.pragma library
.import "widgets.js" as Registry

// The layout document of a shell surface: which elements it draws, in which
// order, and their density. The bar writes one JSON document in bar.ini
// (`barLayout`); the notification panel writes another (`panelLayout`). The
// settings window's Bar → Editor tab is the one UI that edits them, and the
// desktop (later) will reuse this file with a document of its own.
//
// bar:
//     {
//       "order": { "start": ["launcher", "notifications"],
//                  "center": ["media", "clock"],
//                  "end": ["tray", "@connections", "power"] },
//       "hidden": [],
//       "chips": { "connections": { "members": ["network", "bluetooth",
//                                               "vpn", "profile"] } },
//       "density": "comfortable",
//       "hideFullscreen": true,
//       "monitors": { "DP-1": { "hidden": ["tray"], "order": { ... } } }
//     }
//
// A group's order names elements and, with `@<chip>`, whole chips; a divider
// is `divider`, `divider-2`… `chips` is global (a monitor override only
// replaces its order and hidden list). An element moved by hand follows its
// new group, except the fixed ones (launcher, tray, power), which always stay
// in their own group.
//
// panel (flat: one list, and the size/style/typography of each widget):
//     {
//       "order": ["media", "toggles", "capture", "notes", "session"],
//       "hidden": [],
//       "widgets": { "media": { "size": "md", "style": "",
//                               "font": "Inter", "weight": "bold", "italic": true } }
//     }
//
// desktop (a shared placed list, and one list per monitor; x/y are 0..1):
//     {
//       "shared": [
//         { "id": "clock", "x": 0.35, "y": 0.30, "size": "lg", "style": "full",
//           "font": "Inter", "weight": "bold", "italic": true }
//       ],
//       "monitors": { "DP-1": { "widgets": [ ... ] } }
//     }
//
// `shared` is the desktop of every monitor while `desktopSync` is on; the
// per-monitor `monitors` entries are the unsynced documents. A document
// written before the preference existed has no `shared`: it keeps working one
// monitor at a time until the first synced edit writes one.
//
// A widget setting carries its own typography: `font` is a family name ("" or
// a missing/unknown value inherits the shell's font), `weight` is "" (inherit)
// or one of "regular", "medium", "bold" (case and padding are normalised, an
// unknown weight inherits), and `italic` is a boolean (only `true` turns it on).
//
// An empty or invalid document is the built-in default: today's bar or today's
// panel, and no desktop widgets. Per-monitor entries replace the global field
// they name (a monitor without one follows the global value); the editor
// writes the whole field, so a monitor never inherits half an override.

// The groups of each surface, in the order the settings page lists them. An
// empty list is a flat surface (one ordered list, no groups).
var SURFACES = {
    bar: ["start", "center", "end"],
    panel: [],
    desktop: [],
    lockscreen: [],
    aod: []
}

var FLAT = { panel: true }

// Placed-widget surfaces: every monitor places its own widgets at a point of
// the screen (desktop, lockscreen, aod).
var DESKTOP = { desktop: true, lockscreen: true, aod: true }

// Elements the bar does not draw until the user asks for them: the screenshot
// button is an editor option, not a change to today's bar.
var DEFAULT_HIDDEN = { bar: ["capture", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes"] }

// Chips: several elements that share one pill. The document stores them in
// `chips` and places the chip itself with its token (`"@connections"`) in a
// group's order, so a chip moves between groups like any other entry. A
// document without `chips` keeps the built-in one, which is exactly the pill
// the bar had before chips were editable.
var DEFAULT_CHIPS = {
    bar: {
        connections: { members: ["network", "bluetooth", "vpn", "profile"] }
    }
}

// The order entry that stands for a chip: `@<chip id>`.
var CHIP_PREFIX = "@"

var DENSITIES = ["comfortable", "compact"]

// The weights a widget may ask for; "" inherits the variant's own.
var WEIGHTS = ["regular", "medium", "bold"]

var SCALE_MIN = 0.5
var SCALE_MAX = 2.5
var MAX_IMAGE_INSTANCES = 8
var WIDGET_MIN_W = 80
var WIDGET_MAX_W = 960
var WIDGET_MIN_H = 60
var WIDGET_MAX_H = 720
var VISUALIZER_MIN_W = 80
var VISUALIZER_MAX_W = 3840
var VISUALIZER_MIN_H = 36
var VISUALIZER_MAX_H = 2160
var VISUALIZER_PLACEMENTS = ["free", "bottom", "top", "left", "right", "topBottom", "leftRight", "allEdges"]
var OWNER_INFO_ICONS = ["info", "person", "shield_lock", "star"]
var LOCK_STATUS_ITEMS = ["caps", "layout", "network", "vpn", "mode", "privacy"]
var LOCK_NOTIF_MODES = ["full", "minimal", "hidden"]
var VISUALIZER_COLOR_MODES = ["frame", "theme", "gradient"]
var ANALOG_BACKGROUNDS = ["none", "circle", "filled", "squircle", "cookie", "clover", "flower", "sunny", "gem"]
var ANALOG_HANDS = ["classic", "material", "needle", "lollipop", "minimal"]
var MEDIA_SLIDER_STYLES = ["wave", "bar", "bars", "dots", "glow", "oneui"]
var MEDIA_IDLE_MODES = ["show", "compact", "hide"]
var NOTES_TONES = ["primary", "info", "warning"]
var TOGGLE_ITEMS = ["wifi", "bluetooth", "mic", "airplane", "dnd", "caffeine", "dark", "vpn", "modes"]
var CALENDAR_FIRST_DAYS = ["monday", "sunday"]
var RESOURCE_METRICS = ["cpu", "memory", "gpu", "network", "disk"]
var IMAGE_FIT_MODES = ["cover", "contain"]

function objectOf(value) {
    return value && typeof value === "object" && !Array.isArray(value) ? value : null
}

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

function parse(text) {
    try {
        return objectOf(JSON.parse(text))
    } catch (error) {
        return null
    }
}

function isFlat(surface) {
    return FLAT[surface || "bar"] === true
}

function isDesktop(surface) {
    return DESKTOP[surface || ""] === true
}

function groups(surface) {
    return (SURFACES[surface || "bar"] || []).slice()
}

function widgets(surface) {
    return Registry.on(surface || "bar")
}

function find(id, surface) {
    return Registry.find(id, surface || "bar")
}

function defaultHidden(surface) {
    return (DEFAULT_HIDDEN[surface || "bar"] || []).slice()
}

// The built-in document: every element, in this file's order, with today's
// look (only the editor-only elements hidden). A chip takes the place of its
// first member; the divider is never added on its own.
function defaults(surface) {
    var name = surface || "bar"
    if (isDesktop(name))
        return { monitors: {} }
    if (isFlat(name))
        return { order: cleanFlatList([], name), hidden: defaultHidden(name), widgets: {} }
    var chips = defaultChips(name)
    return { order: cleanOrder({}, name, chips), hidden: defaultHidden(name), chips: chips,
             density: "comfortable", hideFullscreen: true, monitors: {} }
}

function knownIds(surface) {
    var out = {}
    var list = widgets(surface)
    for (var i = 0; i < list.length; i++)
        out[list[i].id] = true
    return out
}

// Known ids in document order, each once. Every divider id counts; documents
// may place as many as they like, so a hidden list can name them too.
function cleanList(list, known) {
    var out = []
    if (!Array.isArray(list))
        return out
    for (var i = 0; i < list.length; i++) {
        var id = list[i]
        if (typeof id === "string" && (known[id] || Registry.isDivider(id)) && out.indexOf(id) < 0)
            out.push(id)
    }
    return out
}

// A whole flat order: the document's placement, then every widget it forgot in
// the registry's own order. Never loses or duplicates a widget.
function cleanFlatList(list, surface) {
    var out = cleanList(list, knownIds(surface))
    var all = widgets(surface)
    for (var i = 0; i < all.length; i++) {
        if (out.indexOf(all[i].id) < 0)
            out.push(all[i].id)
    }
    return out
}

// A whole order: the document's placement, then every element it forgot in its
// own group. Never loses or duplicates an element. The rules of the bar:
//
//   - a divider is a normal entry (one id per divider, repeatable by suffix);
//   - a chip is placed by its token; naming one of its members places the chip
//     there (an old document keeps its pill);
//   - a fixed element stays in its own group, wherever the document put it;
//   - optional elements (the divider) are never added on their own.
function cleanOrder(source, surface, chips) {
    var name = surface || "bar"
    var table = chips || defaultChips(name)
    var known = knownIds(name)
    var membership = chipMembership(table)
    var taken = {}
    var takenChips = {}
    var names = groups(name)
    var out = {}
    var raw = objectOf(source) || {}
    for (var i = 0; i < names.length; i++) {
        var group = names[i]
        out[group] = []
        var list = Array.isArray(raw[group]) ? raw[group] : []
        for (var j = 0; j < list.length; j++) {
            var entry = list[j]
            if (typeof entry !== "string")
                continue
            if (isChipToken(entry)) {
                var at = chipName(entry)
                if (table[at] && !takenChips[at]) {
                    takenChips[at] = true
                    out[group].push(entry)
                }
                continue
            }
            if (!known[entry] && !Registry.isDivider(entry))
                continue
            if (membership[entry]) {
                var chip = membership[entry]
                if (!takenChips[chip]) {
                    takenChips[chip] = true
                    out[group].push(chipToken(chip))
                }
                continue
            }
            if (taken[entry])
                continue
            var widget = find(entry, name)
            if (widget && widget.fixed && group !== widget.group)
                continue
            taken[entry] = true
            out[group].push(entry)
        }
    }
    var all = widgets(name)
    for (var k = 0; k < all.length; k++) {
        var item = all[k]
        if (item.optional)
            continue
        if (membership[item.id]) {
            var id = membership[item.id]
            if (!takenChips[id]) {
                takenChips[id] = true
                out[item.group].push(chipToken(id))
            }
            taken[item.id] = true
            continue
        }
        if (taken[item.id])
            continue
        taken[item.id] = true
        var home = out[item.group] ? item.group : names[0]
        if (out[home])
            out[home].push(item.id)
    }
    return out
}

function copyOrder(order) {
    var out = {}
    for (var group in order)
        out[group] = order[group].slice()
    return out
}

// --- chips -----------------------------------------------------------------

function isChipToken(entry) {
    return typeof entry === "string" && entry.length > 1 && entry.charAt(0) === CHIP_PREFIX
}

function chipName(token) {
    return isChipToken(token) ? token.slice(CHIP_PREFIX.length) : ""
}

function chipToken(id) {
    return CHIP_PREFIX + id
}

// One chip id per element, or none.
function chipMembership(chips) {
    var out = {}
    var table = objectOf(chips) || {}
    for (var id in table) {
        var entry = objectOf(table[id])
        if (!entry || !Array.isArray(entry.members))
            continue
        for (var i = 0; i < entry.members.length; i++)
            out[entry.members[i]] = id
    }
    return out
}

function defaultChips(surface) {
    var table = DEFAULT_CHIPS[surface || "bar"] || {}
    var out = {}
    for (var id in table)
        out[id] = { members: table[id].members.slice() }
    return out
}

function copyChips(chips) {
    var out = {}
    var table = objectOf(chips)
    if (!table)
        return out
    for (var id in table) {
        var entry = objectOf(table[id])
        if (entry && Array.isArray(entry.members))
            out[id] = { members: entry.members.slice() }
    }
    return out
}

function chipEntry(chips, id) {
    var table = objectOf(chips)
    var entry = table && has(table, id) ? objectOf(table[id]) : null
    return entry && Array.isArray(entry.members) ? entry : null
}

// The chip an element belongs to, or null.
function chipOf(chips, id) {
    var table = objectOf(chips) || {}
    for (var chip in table) {
        var entry = objectOf(table[chip])
        if (entry && Array.isArray(entry.members) && entry.members.indexOf(id) >= 0)
            return chip
    }
    return null
}

// Whether an element may join a chip: known on this surface, not fixed (it
// would leave its own group) and not structural.
function chipMember(id, surface) {
    var widget = find(id, surface)
    return !!widget && !widget.fixed && !widget.optional && !Registry.isDivider(id)
}

function cleanChipMembers(list, surface, used) {
    var out = []
    if (!Array.isArray(list))
        return out
    for (var i = 0; i < list.length; i++) {
        var id = list[i]
        if (typeof id !== "string" || used[id] || !chipMember(id, surface))
            continue
        used[id] = true
        out.push(id)
    }
    return out
}

// The document's chips, checked against the registry: an unknown or fixed
// member drops, an element belongs to one chip at most, and an invalid table
// is the built-in one. A declared empty chip survives so the editor can fill
// it; an old document without `chips` gets the built-in pill.
function cleanChips(raw, surface) {
    var source = objectOf(raw)
    if (!source)
        return defaultChips(surface)
    var out = {}
    var used = {}
    for (var id in source) {
        if (!/^[A-Za-z0-9_-]+$/.test(id))
            continue
        var entry = objectOf(source[id])
        if (!entry)
            continue
        out[id] = { members: cleanChipMembers(entry.members, surface, used) }
    }
    return out
}

// The next free chip id, so a new chip never overwrites one.
function nextChipId(chips) {
    var table = objectOf(chips) || {}
    var n = 1
    while (has(table, "chip-" + n))
        n++
    return "chip-" + n
}

// A new, empty chip at the end of a group.
function newChip(order, chips, group, surface) {
    var table = copyChips(chips)
    var id = nextChipId(table)
    var out = copyOrder(order)
    var names = groups(surface)
    var at = out[group] ? group : names[0]
    table[id] = { members: [] }
    if (out[at])
        out[at].push(chipToken(id))
    return { order: out, chips: table, id: id }
}

// Where a chip token is, or null.
function chipPlace(order, id) {
    for (var group in order) {
        var index = order[group].indexOf(chipToken(id))
        if (index >= 0)
            return { group: group, index: index }
    }
    return null
}

// One chip's members replaced: a new member leaves its old group (and its old
// chip), a removed one returns to the order beside the chip. The input is
// never changed.
function setChipMembers(order, chips, id, members, surface) {
    var table = copyChips(chips)
    var out = copyOrder(order)
    if (!table[id])
        return { order: out, chips: table }
    var wanted = cleanChipMembers(members, surface, {})
    for (var other in table) {
        if (other === id)
            continue
        var kept = []
        for (var i = 0; i < table[other].members.length; i++) {
            if (wanted.indexOf(table[other].members[i]) < 0)
                kept.push(table[other].members[i])
        }
        table[other].members = kept
    }
    var before = table[id].members
    var removed = []
    for (var j = 0; j < before.length; j++) {
        if (wanted.indexOf(before[j]) < 0)
            removed.push(before[j])
    }
    table[id].members = wanted
    for (var group in out) {
        out[group] = out[group].filter(function (entry) {
            return wanted.indexOf(entry) < 0
        })
    }
    var place = chipPlace(out, id)
    if (removed.length > 0) {
        if (place) {
            for (var k = 0; k < removed.length; k++)
                out[place.group].splice(place.index + 1 + k, 0, removed[k])
        } else {
            var names = groups(surface)
            var home = out[names[names.length - 1]] ? names[names.length - 1] : names[0]
            if (out[home])
                out[home] = out[home].concat(removed)
        }
    }
    return { order: out, chips: table }
}

// The chip removed: its members return to the order where it was.
function removeChip(order, chips, id) {
    var table = copyChips(chips)
    var out = copyOrder(order)
    if (!table[id])
        return { order: out, chips: table }
    var members = table[id].members
    var place = chipPlace(out, id)
    delete table[id]
    if (!place)
        return { order: out, chips: table }
    out[place.group].splice(place.index, 1)
    for (var i = 0; i < members.length; i++)
        out[place.group].splice(place.index + i, 0, members[i])
    return { order: out, chips: table }
}

// The next free divider id, so several dividers can share a document.
function nextDividerId(order) {
    var taken = {}
    var source = objectOf(order) || {}
    for (var group in source) {
        for (var i = 0; i < source[group].length; i++) {
            if (Registry.isDivider(source[group][i]))
                taken[source[group][i]] = true
        }
    }
    if (!taken.divider)
        return "divider"
    var n = 2
    while (taken["divider-" + n])
        n++
    return "divider-" + n
}

// A divider at a place of a group (the end by default).
function addDivider(order, group, index, surface) {
    var out = copyOrder(order)
    var names = groups(surface)
    var at = out[group] ? group : names[0]
    if (!out[at])
        return out
    var place = index === undefined ? out[at].length
                                : Math.max(0, Math.min(out[at].length, index))
    out[at].splice(place, 0, nextDividerId(out))
    return out
}

function removeDivider(order, id) {
    var out = copyOrder(order)
    for (var group in out) {
        out[group] = out[group].filter(function (entry) {
            return entry !== id
        })
    }
    return out
}

function cleanMonitors(raw, surface, chips) {
    var out = {}
    var monitors = objectOf(raw) || {}
    for (var name in monitors) {
        var entry = objectOf(monitors[name])
        if (!entry)
            continue
        var clean = {}
        if (Array.isArray(entry.hidden))
            clean.hidden = cleanList(entry.hidden, knownIds(surface))
        if (objectOf(entry.order))
            clean.order = cleanOrder(entry.order, surface, chips)
        if (clean.hidden || clean.order)
            out[name] = clean
    }
    return out
}

// One widget's size, style and typography, checked against the registry. The
// default size is the widget's "md" when it has one; no style means the
// widget's own default (for the player, the bar's `mediaStyle` preference).
// An empty font, weight or italic inherits the shell's type.
function cleanSetting(entry, widget) {
    if (!widget)
        return { size: "md", style: "", font: "", weight: "", italic: false }
    var value = objectOf(entry) || {}
    var sizes = widget.sizes || []
    var styles = widget.styles || []
    var size = sizes.indexOf(value.size) >= 0 ? value.size : Registry.defaultSize(widget)
    var rawStyle = typeof value.style === "string" ? value.style : ""
    if (widget.id === "weather") {
        if (rawStyle === "full")
            rawStyle = "forecast"
        else if (rawStyle === "compact")
            rawStyle = "card"
    }
    if (widget.id === "resources") {
        if (rawStyle === "full")
            rawStyle = "bars"
        else if (rawStyle === "compact")
            rawStyle = "pills"
    }
    if (isImageId(widget.id)) {
        if (rawStyle === "frame")
            rawStyle = "polaroid"
        else if (rawStyle === "cover" || rawStyle === "contain")
            rawStyle = "rounded"
    }
    var style = (rawStyle === "" || styles.indexOf(rawStyle) >= 0) ? rawStyle : ""
    return { size: size, style: style,
             font: cleanFont(value.font),
             weight: cleanWeight(value.weight),
             italic: value.italic === true }
}

// A family name as typed; "" inherits. Only strings count, and padding around
// the name (a hand-edited document, a copy-paste) is dropped.
function cleanFont(value) {
    return typeof value === "string" ? value.trim() : ""
}

// "" inherits; regular/medium/bold are the only weights, compared without case.
function cleanWeight(value) {
    if (typeof value !== "string")
        return ""
    var name = value.trim().toLowerCase()
    return WEIGHTS.indexOf(name) >= 0 ? name : ""
}

function copyWidgets(widgets) {
    var out = {}
    var values = objectOf(widgets)
    if (!values)
        return out
    for (var id in values) {
        var entry = objectOf(values[id])
        if (entry)
            out[id] = { size: entry.size, style: entry.style,
                        font: entry.font, weight: entry.weight, italic: entry.italic }
    }
    return out
}

// Only the widgets the document names, each size/style checked. Unknown ids and
// unknown sizes/styles fall back (a hand-edited document still shows).
function cleanWidgets(raw, surface) {
    var out = {}
    var values = objectOf(raw) || {}
    var list = widgets(surface)
    for (var i = 0; i < list.length; i++) {
        var widget = list[i]
        if (!has(values, widget.id))
            continue
        var entry = objectOf(values[widget.id])
        if (!entry)
            continue
        out[widget.id] = cleanSetting(entry, widget)
    }
    return out
}

// The widget's effective size/style in a document (the defaults when it is not
// named).
function setting(doc, id, surface) {
    var widget = find(id, surface)
    var widgets = objectOf(doc) ? objectOf(doc.widgets) : null
    return cleanSetting(widgets ? widgets[id] : null, widget)
}

// The settings object with one widget patched; the input is never changed.
function configure(widgets, id, values, surface) {
    var widget = find(id, surface)
    var out = copyWidgets(widgets)
    if (!widget)
        return out
    var current = cleanSetting(out[id], widget)
    var patch = objectOf(values) || {}
    if (has(patch, "size"))
        current.size = patch.size
    if (has(patch, "style"))
        current.style = patch.style
    if (has(patch, "font"))
        current.font = patch.font
    if (has(patch, "weight"))
        current.weight = patch.weight
    if (has(patch, "italic"))
        current.italic = patch.italic
    out[id] = cleanSetting(current, widget)
    return out
}

// --- the desktop: one placed list of widgets per monitor -------------------

// A point of the monitor: 0..1 from its top-left, clamped. A missing or
// unreadable coordinate is the centre.
function coordinate(value, fallback) {
    if (value === null || value === undefined || value === "")
        return fallback
    var number = Number(value)
    if (!isFinite(number))
        return fallback
    return Math.max(0, Math.min(1, number))
}

function scaleForSize(size) {
    return size === "sm" ? 0.85 : (size === "lg" ? 1.25 : 1.0)
}

function sizeForScale(scale) {
    var number = Number(scale)
    if (!isFinite(number))
        return "md"
    return number < 0.92 ? "sm" : (number > 1.12 ? "lg" : "md")
}

function cleanScale(value, size) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return scaleForSize(size)
    var number = Number(value)
    if (!isFinite(number))
        return scaleForSize(size)
    return Math.round(Math.max(SCALE_MIN, Math.min(SCALE_MAX, number)) * 100) / 100
}

function cleanDimension(value, minVal, maxVal) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return 0
    var number = Number(value)
    if (!isFinite(number) || number <= 0)
        return 0
    return Math.round(Math.max(minVal, Math.min(maxVal, number)))
}

function cleanOptionalEnum(value, allowed) {
    if (typeof value !== "string")
        return ""
    var trimmed = value.trim()
    return allowed.indexOf(trimmed) >= 0 ? trimmed : ""
}

function cleanOptionalUnit(value) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return -1
    var number = Number(value)
    if (!isFinite(number) || number < 0)
        return -1
    return Math.round(Math.max(0, Math.min(1, number)) * 100) / 100
}

function cleanOptionalBool(value) {
    if (value === true)
        return true
    if (value === false)
        return false
    return null
}

function cleanOptionalAngle(value) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return 0
    var number = Number(value)
    if (!isFinite(number))
        return 0
    var deg = Math.round(number) % 360
    if (deg < 0)
        deg += 360
    return deg === 0 ? 0 : deg
}

function cleanOptionalInt(value, minVal, maxVal) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return -1
    var number = Number(value)
    if (!isFinite(number) || number < 0)
        return -1
    return Math.round(Math.max(minVal, Math.min(maxVal, number)))
}

function cleanOptionalStringList(value, allowed) {
    var isList = Array.isArray(value)
                 || (value !== null && value !== undefined && typeof value === "object" && typeof value.length === "number")
    if (!isList || value.length === 0)
        return null
    var out = []
    for (var i = 0; i < value.length; i++) {
        var item = typeof value[i] === "string" ? value[i].trim() : ""
        if (item !== "" && allowed.indexOf(item) >= 0 && out.indexOf(item) < 0)
            out.push(item)
    }
    return out.length > 0 ? out : null
}

function cleanOptionalDisplayName(value) {
    if (typeof value !== "string")
        return ""
    return value.trim().slice(0, 40)
}

function hasClockOverrides(entry) {
    if (entry.id === "media" || entry.id === "notes" || entry.id === "pomodoro" || entry.id === "timer" || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "clock"
           || has(entry, "analogBg")
           || has(entry, "analogHands")
           || has(entry, "bgOpacity")
           || has(entry, "edgeMargin")
           || has(entry, "showDate")
           || has(entry, "showSeconds")
}

function hasMediaOverrides(entry) {
    if (entry.id === "clock" || entry.id === "notes" || entry.id === "pomodoro" || entry.id === "timer" || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "media"
           || has(entry, "sliderStyle")
           || has(entry, "adaptiveColors")
           || has(entry, "idleMode")
           || has(entry, "showShuffleLoop")
           || has(entry, "showTime")
           || has(entry, "showAppChip")
           || has(entry, "showArtist")
           || has(entry, "animateArt")
           || has(entry, "marquee")
           || has(entry, "bgOpacity")
}

function hasNotesOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "pomodoro" || entry.id === "timer" || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "notes"
           || has(entry, "visibleCount")
           || has(entry, "showInput")
           || has(entry, "showCounter")
           || has(entry, "stickyTone")
}

function hasFocusOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes" || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "pomodoro"
           || entry.id === "timer"
           || has(entry, "showPhase")
           || has(entry, "showPresets")
}

function hasTogglesOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "toggles"
           || has(entry, "toggleItems")
           || has(entry, "columns")
           || has(entry, "showLabels")
}

function hasCalendarOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer" || entry.id === "toggles" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "calendar"
           || has(entry, "firstDay")
           || has(entry, "showWeekNumbers")
           || has(entry, "showEvents")
}

function hasModesOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "modes"
           || has(entry, "showReason")
           || has(entry, "showCaptions")
}

function hasGreetingOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "greeting"
           || has(entry, "displayName")
           || has(entry, "showSummary")
           || has(entry, "showStreak")
           || has(entry, "showWeekDots")
}

function hasCountdownOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "worldclock" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "countdown"
           || has(entry, "showHours")
           || has(entry, "showProgress")
}

function hasWorldClockOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes" || entry.id === "greeting" || entry.id === "countdown" || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "worldclock"
           || has(entry, "showDifference")
           || has(entry, "showDayNight")
}

function hasWeatherOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock" || entry.id === "resources" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "weather"
           || has(entry, "adaptiveBackdrop")
           || has(entry, "showDetails")
}

function hasResourcesOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "devices" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "resources"
           || has(entry, "resourceMetrics")
           || has(entry, "showHardware")
}

function hasDevicesOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "health" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "devices"
           || has(entry, "showMain")
           || has(entry, "showDetails")
}

function hasHealthOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices" || entry.id === "netusage" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "health"
           || has(entry, "showUpdates")
           || has(entry, "showUptime")
           || has(entry, "showProblems")
}

function hasNetUsageOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices"
            || entry.id === "health" || entry.id === "disks" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "netusage"
           || has(entry, "showInterface")
           || has(entry, "showToday")
           || has(entry, "showVpn")
}

function hasDisksOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices"
            || entry.id === "health" || entry.id === "netusage" || entry.id === "market" || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "disks"
           || has(entry, "showRoot")
           || has(entry, "showUnmounted")
           || has(entry, "showActions")
}

function hasMarketOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices"
            || entry.id === "health" || entry.id === "netusage" || entry.id === "disks"
            || entry.id === "containers" || isImageId(entry.id) || entry.id === "shortcuts" || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "market"
           || has(entry, "showSparkline")
           || has(entry, "showChange")
}

function hasContainersOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices"
            || entry.id === "health" || entry.id === "netusage" || entry.id === "disks"
            || entry.id === "market" || entry.id === "shortcuts"
            || isImageId(entry.id) || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "containers"
           || has(entry, "runningOnly")
           || has(entry, "showActions")
}

function hasShortcutsOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices"
            || entry.id === "health" || entry.id === "netusage" || entry.id === "disks"
            || entry.id === "market" || entry.id === "containers"
            || isImageId(entry.id) || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return entry.id === "shortcuts"
           || has(entry, "showTitle")
}

function hasImageOverrides(entry) {
    if (entry.id === "clock" || entry.id === "media" || entry.id === "notes"
            || entry.id === "pomodoro" || entry.id === "timer"
            || entry.id === "toggles" || entry.id === "calendar" || entry.id === "modes"
            || entry.id === "greeting" || entry.id === "countdown" || entry.id === "worldclock"
            || entry.id === "weather" || entry.id === "resources" || entry.id === "devices"
            || entry.id === "health" || entry.id === "netusage" || entry.id === "disks"
            || entry.id === "market" || entry.id === "containers" || entry.id === "shortcuts"
            || entry.id === "ownerInfo" || entry.id === "charging" || entry.id === "lockStatus" || entry.id === "glance" || entry.id === "liveActivity" || entry.id === "lockNotifications" || entry.id === "unlock" || entry.id === "visualizer")
        return false
    return isImageId(entry.id)
           || has(entry, "photoPath")
           || has(entry, "fitMode")
           || has(entry, "rotationSeconds")
           || has(entry, "caption")
}

function hasOwnerInfoOverrides(entry) {
    return entry.id === "ownerInfo"
}

function hasChargingOverrides(entry) {
    return entry.id === "charging"
}

function hasLockStatusOverrides(entry) {
    return entry.id === "lockStatus"
}

function hasGlanceOverrides(entry) {
    return entry.id === "glance"
}

function hasLiveActivityOverrides(entry) {
    return entry.id === "liveActivity"
}

function hasLockNotificationsOverrides(entry) {
    return entry.id === "lockNotifications"
}

function hasUnlockOverrides(entry) {
    return entry.id === "unlock"
}

function hasVisualizerOverrides(entry) {
    if (entry.id !== "visualizer")
        return false
    return true
}

function applyClockOverrides(target, source) {
    target.analogBg = cleanOptionalEnum(source.analogBg, ANALOG_BACKGROUNDS)
    target.analogHands = cleanOptionalEnum(source.analogHands, ANALOG_HANDS)
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.edgeMargin = cleanOptionalUnit(source.edgeMargin)
    target.showDate = cleanOptionalBool(source.showDate)
    target.showSeconds = cleanOptionalBool(source.showSeconds)
}

function applyMediaOverrides(target, source) {
    target.sliderStyle = cleanOptionalEnum(source.sliderStyle, MEDIA_SLIDER_STYLES)
    target.adaptiveColors = cleanOptionalBool(source.adaptiveColors)
    target.idleMode = cleanOptionalEnum(source.idleMode, MEDIA_IDLE_MODES)
    target.showShuffleLoop = cleanOptionalBool(source.showShuffleLoop)
    target.showTime = cleanOptionalBool(source.showTime)
    target.showAppChip = cleanOptionalBool(source.showAppChip)
    target.showArtist = cleanOptionalBool(source.showArtist)
    target.animateArt = cleanOptionalBool(source.animateArt)
    target.marquee = cleanOptionalBool(source.marquee)
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
}

function applyNotesOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.visibleCount = cleanOptionalInt(source.visibleCount, 1, 10)
    target.showInput = cleanOptionalBool(source.showInput)
    target.showCounter = cleanOptionalBool(source.showCounter)
    target.stickyTone = cleanOptionalEnum(source.stickyTone, NOTES_TONES)
}

function applyFocusOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showPhase = cleanOptionalBool(source.showPhase)
    target.showPresets = cleanOptionalBool(source.showPresets)
}

function applyTogglesOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.toggleItems = cleanOptionalStringList(source.toggleItems, TOGGLE_ITEMS)
    target.columns = cleanOptionalInt(source.columns, 2, 4)
    target.showLabels = cleanOptionalBool(source.showLabels)
}

function applyCalendarOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.firstDay = cleanOptionalEnum(source.firstDay, CALENDAR_FIRST_DAYS)
    target.showWeekNumbers = cleanOptionalBool(source.showWeekNumbers)
    target.showEvents = cleanOptionalBool(source.showEvents)
}

function applyModesOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.columns = cleanOptionalInt(source.columns, 2, 3)
    target.showReason = cleanOptionalBool(source.showReason)
    target.showCaptions = cleanOptionalBool(source.showCaptions)
}

function applyGreetingOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.displayName = cleanOptionalDisplayName(source.displayName)
    target.showSummary = cleanOptionalBool(source.showSummary)
    target.showStreak = cleanOptionalBool(source.showStreak)
    target.showWeekDots = cleanOptionalBool(source.showWeekDots)
}

function applyCountdownOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showHours = cleanOptionalBool(source.showHours)
    target.showProgress = cleanOptionalBool(source.showProgress)
    target.showDate = cleanOptionalBool(source.showDate)
}

function applyWorldClockOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showDifference = cleanOptionalBool(source.showDifference)
    target.showDayNight = cleanOptionalBool(source.showDayNight)
    target.showSeconds = cleanOptionalBool(source.showSeconds)
}

function applyWeatherOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.adaptiveBackdrop = cleanOptionalBool(source.adaptiveBackdrop)
    target.showDetails = cleanOptionalBool(source.showDetails)
}

function applyResourcesOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.resourceMetrics = cleanOptionalStringList(source.resourceMetrics, RESOURCE_METRICS)
    target.showHardware = cleanOptionalBool(source.showHardware)
}

function applyDevicesOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showMain = cleanOptionalBool(source.showMain)
    target.showDetails = cleanOptionalBool(source.showDetails)
}

function applyHealthOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showUpdates = cleanOptionalBool(source.showUpdates)
    target.showUptime = cleanOptionalBool(source.showUptime)
    target.showProblems = cleanOptionalBool(source.showProblems)
}

function applyNetUsageOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showInterface = cleanOptionalBool(source.showInterface)
    target.showToday = cleanOptionalBool(source.showToday)
    target.showVpn = cleanOptionalBool(source.showVpn)
}

function applyDisksOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showRoot = cleanOptionalBool(source.showRoot)
    target.showUnmounted = cleanOptionalBool(source.showUnmounted)
    target.showActions = cleanOptionalBool(source.showActions)
}

function applyMarketOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showSparkline = cleanOptionalBool(source.showSparkline)
    target.showChange = cleanOptionalBool(source.showChange)
}

function applyContainersOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.runningOnly = cleanOptionalBool(source.runningOnly)
    target.showActions = cleanOptionalBool(source.showActions)
}

function applyShortcutsOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.columns = cleanOptionalInt(source.columns, 2, 4)
    target.showLabels = cleanOptionalBool(source.showLabels)
    target.showTitle = cleanOptionalBool(source.showTitle)
}

function applyImageOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.photoPath = typeof source.photoPath === "string" ? source.photoPath.trim().slice(0, 512) : ""
    target.fitMode = cleanOptionalEnum(source.fitMode, IMAGE_FIT_MODES)
    target.rotationSeconds = cleanOptionalInt(source.rotationSeconds, 0, 86400)
    target.caption = typeof source.caption === "string" ? source.caption.trim().slice(0, 80) : ""
}

function applyOwnerInfoOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.ownerText = typeof source.ownerText === "string" ? source.ownerText.trim().slice(0, 140) : ""
    target.ownerIcon = cleanOptionalEnum(source.ownerIcon, OWNER_INFO_ICONS)
}

function applyChargingOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.onlyWhenCharging = cleanOptionalBool(source.onlyWhenCharging)
    target.showEta = cleanOptionalBool(source.showEta)
}

function applyLockStatusOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.statusItems = cleanOptionalStringList(source.statusItems, LOCK_STATUS_ITEMS)
    target.showInactive = cleanOptionalBool(source.showInactive)
}

function applyGlanceOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showDate = cleanOptionalBool(source.showDate)
    target.showWeather = cleanOptionalBool(source.showWeather)
    target.showEvent = cleanOptionalBool(source.showEvent)
}

function applyLiveActivityOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.showRecording = cleanOptionalBool(source.showRecording)
    target.showTimers = cleanOptionalBool(source.showTimers)
    target.showDownloads = cleanOptionalBool(source.showDownloads)
}

function applyLockNotificationsOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.contentMode = cleanOptionalEnum(source.contentMode, LOCK_NOTIF_MODES)
    target.importantMode = cleanOptionalEnum(source.importantMode, LOCK_NOTIF_MODES)
    target.onlyImportant = cleanOptionalBool(source.onlyImportant)
    target.groupByApp = cleanOptionalBool(source.groupByApp)
    target.maxItems = cleanOptionalInt(source.maxItems, 1, 8)
    target.showBody = cleanOptionalBool(source.showBody)
    target.showDismiss = cleanOptionalBool(source.showDismiss)
}

function applyUnlockOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
}

function applyVisualizerOverrides(target, source) {
    target.bgOpacity = cleanOptionalUnit(source.bgOpacity)
    target.rotation = cleanOptionalAngle(source.rotation)
    target.adaptiveTint = cleanOptionalBool(source.adaptiveTint)
    target.hideOnSilence = cleanOptionalBool(source.hideOnSilence)
    target.placement = cleanOptionalEnum(source.placement, VISUALIZER_PLACEMENTS)
    target.colorMode = cleanOptionalEnum(source.colorMode, VISUALIZER_COLOR_MODES)
}

// A widget with its id, point and validated size/style, in a stable shape.
function cleanDesktopWidget(entry, surface) {
    var value = objectOf(entry)
    if (!value || typeof value.id !== "string")
        return null
    var widget = find(value.id, surface || "desktop")
    if (!widget)
        return null
    var setting = cleanSetting(value, widget)
    var out = { id: isImageId(value.id) ? value.id : widget.id,
                x: coordinate(value.x, 0.5),
                y: coordinate(value.y, 0.5),
                size: setting.size,
                scale: cleanScale(value.scale, setting.size),
                style: setting.style,
                font: setting.font,
                weight: setting.weight,
                italic: setting.italic }
    if (hasClockOverrides(value))
        applyClockOverrides(out, value)
    if (hasMediaOverrides(value))
        applyMediaOverrides(out, value)
    if (hasNotesOverrides(value))
        applyNotesOverrides(out, value)
    if (hasFocusOverrides(value))
        applyFocusOverrides(out, value)
    if (hasTogglesOverrides(value))
        applyTogglesOverrides(out, value)
    if (hasCalendarOverrides(value))
        applyCalendarOverrides(out, value)
    if (hasModesOverrides(value))
        applyModesOverrides(out, value)
    if (hasGreetingOverrides(value))
        applyGreetingOverrides(out, value)
    if (hasCountdownOverrides(value))
        applyCountdownOverrides(out, value)
    if (hasWorldClockOverrides(value))
        applyWorldClockOverrides(out, value)
    if (hasWeatherOverrides(value))
        applyWeatherOverrides(out, value)
    if (hasResourcesOverrides(value))
        applyResourcesOverrides(out, value)
    if (hasDevicesOverrides(value))
        applyDevicesOverrides(out, value)
    if (hasHealthOverrides(value))
        applyHealthOverrides(out, value)
    if (hasNetUsageOverrides(value))
        applyNetUsageOverrides(out, value)
    if (hasDisksOverrides(value))
        applyDisksOverrides(out, value)
    if (hasMarketOverrides(value))
        applyMarketOverrides(out, value)
    if (hasContainersOverrides(value))
        applyContainersOverrides(out, value)
    if (hasShortcutsOverrides(value))
        applyShortcutsOverrides(out, value)
    if (hasOwnerInfoOverrides(value))
        applyOwnerInfoOverrides(out, value)
    if (hasChargingOverrides(value))
        applyChargingOverrides(out, value)
    if (hasLockStatusOverrides(value))
        applyLockStatusOverrides(out, value)
    if (hasGlanceOverrides(value))
        applyGlanceOverrides(out, value)
    if (hasLiveActivityOverrides(value))
        applyLiveActivityOverrides(out, value)
    if (hasLockNotificationsOverrides(value))
        applyLockNotificationsOverrides(out, value)
    if (hasUnlockOverrides(value))
        applyUnlockOverrides(out, value)
    if (hasImageOverrides(value))
        applyImageOverrides(out, value)
    if (hasVisualizerOverrides(value))
        applyVisualizerOverrides(out, value)
    var isVis = out.id === "visualizer"
    var w = cleanDimension(value.w, isVis ? VISUALIZER_MIN_W : WIDGET_MIN_W, isVis ? VISUALIZER_MAX_W : WIDGET_MAX_W)
    if (w > 0)
        out.w = w
    var h = cleanDimension(value.h, isVis ? VISUALIZER_MIN_H : WIDGET_MIN_H, isVis ? VISUALIZER_MAX_H : WIDGET_MAX_H)
    if (h > 0)
        out.h = h
    return out
}

// One widget per id, in document order; unknown ids and duplicates drop.
// Photo frames (`image`, `image-2`, …) may appear up to MAX_IMAGE_INSTANCES.
function cleanDesktopWidgets(list, surface) {
    var target = surface || "desktop"
    var out = []
    var seen = {}
    var imageCount = 0
    if (!Array.isArray(list))
        return out
    for (var i = 0; i < list.length; i++) {
        var widget = cleanDesktopWidget(list[i], target)
        if (!widget || seen[widget.id])
            continue
        if (isImageId(widget.id)) {
            if (imageCount >= MAX_IMAGE_INSTANCES)
                continue
            imageCount++
        }
        seen[widget.id] = true
        out.push(widget)
    }
    return out
}

function copyDesktopWidgets(list) {
    var out = []
    if (!Array.isArray(list))
        return out
    for (var i = 0; i < list.length; i++) {
        var widget = objectOf(list[i])
        if (!widget)
            continue
        var copy = { id: widget.id, x: widget.x, y: widget.y,
                     size: widget.size,
                     scale: cleanScale(widget.scale, widget.size),
                     style: widget.style,
                     font: widget.font, weight: widget.weight, italic: widget.italic }
        if (hasClockOverrides(widget))
            applyClockOverrides(copy, widget)
        if (hasMediaOverrides(widget))
            applyMediaOverrides(copy, widget)
        if (hasNotesOverrides(widget))
            applyNotesOverrides(copy, widget)
        if (hasFocusOverrides(widget))
            applyFocusOverrides(copy, widget)
        if (hasTogglesOverrides(widget))
            applyTogglesOverrides(copy, widget)
        if (hasCalendarOverrides(widget))
            applyCalendarOverrides(copy, widget)
        if (hasModesOverrides(widget))
            applyModesOverrides(copy, widget)
        if (hasGreetingOverrides(widget))
            applyGreetingOverrides(copy, widget)
        if (hasCountdownOverrides(widget))
            applyCountdownOverrides(copy, widget)
        if (hasWorldClockOverrides(widget))
            applyWorldClockOverrides(copy, widget)
        if (hasWeatherOverrides(widget))
            applyWeatherOverrides(copy, widget)
        if (hasResourcesOverrides(widget))
            applyResourcesOverrides(copy, widget)
        if (hasDevicesOverrides(widget))
            applyDevicesOverrides(copy, widget)
        if (hasHealthOverrides(widget))
            applyHealthOverrides(copy, widget)
        if (hasNetUsageOverrides(widget))
            applyNetUsageOverrides(copy, widget)
        if (hasDisksOverrides(widget))
            applyDisksOverrides(copy, widget)
        if (hasMarketOverrides(widget))
            applyMarketOverrides(copy, widget)
        if (hasContainersOverrides(widget))
            applyContainersOverrides(copy, widget)
        if (hasShortcutsOverrides(widget))
            applyShortcutsOverrides(copy, widget)
        if (hasOwnerInfoOverrides(widget))
            applyOwnerInfoOverrides(copy, widget)
        if (hasChargingOverrides(widget))
            applyChargingOverrides(copy, widget)
        if (hasLockStatusOverrides(widget))
            applyLockStatusOverrides(copy, widget)
        if (hasGlanceOverrides(widget))
            applyGlanceOverrides(copy, widget)
        if (hasLiveActivityOverrides(widget))
            applyLiveActivityOverrides(copy, widget)
        if (hasLockNotificationsOverrides(widget))
            applyLockNotificationsOverrides(copy, widget)
        if (hasUnlockOverrides(widget))
            applyUnlockOverrides(copy, widget)
        if (hasImageOverrides(widget))
            applyImageOverrides(copy, widget)
        if (hasVisualizerOverrides(widget))
            applyVisualizerOverrides(copy, widget)
        var isVis = copy.id === "visualizer"
        var w = cleanDimension(widget.w, isVis ? VISUALIZER_MIN_W : WIDGET_MIN_W, isVis ? VISUALIZER_MAX_W : WIDGET_MAX_W)
        if (w > 0)
            copy.w = w
        var h = cleanDimension(widget.h, isVis ? VISUALIZER_MIN_H : WIDGET_MIN_H, isVis ? VISUALIZER_MAX_H : WIDGET_MAX_H)
        if (h > 0)
            copy.h = h
        out.push(copy)
    }
    return out
}

function cleanDesktopMonitors(raw, surface) {
    var target = surface || "desktop"
    var out = {}
    var monitors = objectOf(raw) || {}
    for (var name in monitors) {
        var entry = objectOf(monitors[name])
        if (!entry)
            continue
        var widgets = cleanDesktopWidgets(entry.widgets, target)
        if (widgets.length > 0)
            out[name] = { widgets: widgets }
    }
    return out
}

function desktopWidgets(doc, monitor, sync) {
    var values = objectOf(doc) ? doc : null
    var shared = values && Array.isArray(values.shared) ? copyDesktopWidgets(values.shared) : null
    if (sync === true && shared !== null)
        return shared
    var monitors = values ? objectOf(values.monitors) : null
    var entry = monitors && monitor ? objectOf(monitors[monitor]) : null
    return entry ? copyDesktopWidgets(entry.widgets) : []
}

// How many widgets the document places on every monitor: the shared list when
// it has one, otherwise the sum of the per-monitor documents.
function desktopCount(textOrDoc, sync, surface) {
    var doc = sanitize(textOrDoc, surface || "desktop")
    if (sync === true && Array.isArray(doc.shared))
        return doc.shared.length
    var total = 0
    for (var name in doc.monitors)
        total += doc.monitors[name].widgets.length
    return total
}

function isImageId(id) {
    return Registry.isImage(id)
}

function nextImageId(widgets) {
    var taken = {}
    var count = 0
    var list = Array.isArray(widgets) ? widgets : []
    for (var i = 0; i < list.length; i++) {
        if (list[i] && isImageId(list[i].id)) {
            if (!taken[list[i].id]) {
                taken[list[i].id] = true
                count++
            }
        }
    }
    if (count >= MAX_IMAGE_INSTANCES)
        return ""
    if (!taken.image)
        return "image"
    for (var n = 2; n <= MAX_IMAGE_INSTANCES; n++) {
        var candidate = "image-" + n
        if (!taken[candidate])
            return candidate
    }
    return ""
}

// One widget added at a point, unless it is unknown or already there.
function desktopAdd(widgets, id, x, y, surface) {
    var out = copyDesktopWidgets(widgets)
    var widget = find(id, surface || "desktop")
    if (!widget)
        return out
    var targetId = id
    var px = coordinate(x, 0.5)
    var py = coordinate(y, 0.5)
    if (isImageId(id)) {
        var imageCount = 0
        var idTaken = false
        for (var i = 0; i < out.length; i++) {
            if (isImageId(out[i].id))
                imageCount++
            if (out[i].id === id)
                idTaken = true
        }
        if (imageCount >= MAX_IMAGE_INSTANCES)
            return out
        if (idTaken) {
            if (id !== "image")
                return out
            targetId = nextImageId(out)
            if (targetId === "")
                return out
        }
        if (imageCount > 0) {
            px = Math.min(0.85, px + 0.04 * imageCount)
            py = Math.min(0.85, py + 0.04 * imageCount)
        }
    } else {
        for (var j = 0; j < out.length; j++) {
            if (out[j].id === id)
                return out
        }
    }
    var setting = cleanSetting({}, widget)
    var entry = { id: targetId,
                  x: px,
                  y: py,
                  size: setting.size,
                  scale: scaleForSize(setting.size),
                  style: setting.style,
                  font: setting.font,
                  weight: setting.weight,
                  italic: setting.italic }
    if (id === "clock") {
        entry.analogBg = ""
        entry.analogHands = ""
        entry.bgOpacity = -1
        entry.edgeMargin = -1
        entry.showDate = null
        entry.showSeconds = null
    }
    if (id === "media") {
        entry.sliderStyle = ""
        entry.adaptiveColors = null
        entry.idleMode = ""
        entry.showShuffleLoop = null
        entry.showTime = null
        entry.showAppChip = null
        entry.showArtist = null
        entry.animateArt = null
        entry.marquee = null
        entry.bgOpacity = -1
    }
    if (id === "notes") {
        entry.bgOpacity = -1
        entry.visibleCount = -1
        entry.showInput = null
        entry.showCounter = null
        entry.stickyTone = ""
    }
    if (id === "pomodoro" || id === "timer") {
        entry.bgOpacity = -1
        entry.showPhase = null
        entry.showPresets = null
    }
    if (id === "toggles") {
        entry.bgOpacity = -1
        entry.toggleItems = null
        entry.columns = -1
        entry.showLabels = null
    }
    if (id === "calendar") {
        entry.bgOpacity = -1
        entry.firstDay = ""
        entry.showWeekNumbers = null
        entry.showEvents = null
    }
    if (id === "modes") {
        entry.bgOpacity = -1
        entry.columns = -1
        entry.showReason = null
        entry.showCaptions = null
    }
    if (id === "greeting") {
        entry.bgOpacity = -1
        entry.displayName = ""
        entry.showSummary = null
        entry.showStreak = null
        entry.showWeekDots = null
    }
    if (id === "countdown") {
        entry.bgOpacity = -1
        entry.showHours = null
        entry.showProgress = null
        entry.showDate = null
    }
    if (id === "worldclock") {
        entry.bgOpacity = -1
        entry.showDifference = null
        entry.showDayNight = null
        entry.showSeconds = null
    }
    if (id === "weather") {
        entry.bgOpacity = -1
        entry.adaptiveBackdrop = null
        entry.showDetails = null
    }
    if (id === "resources") {
        entry.bgOpacity = -1
        entry.resourceMetrics = null
        entry.showHardware = null
    }
    if (id === "devices") {
        entry.bgOpacity = -1
        entry.showMain = null
        entry.showDetails = null
    }
    if (id === "health") {
        entry.bgOpacity = -1
        entry.showUpdates = null
        entry.showUptime = null
        entry.showProblems = null
    }
    if (id === "netusage") {
        entry.bgOpacity = -1
        entry.showInterface = null
        entry.showToday = null
        entry.showVpn = null
    }
    if (id === "disks") {
        entry.bgOpacity = -1
        entry.showRoot = null
        entry.showUnmounted = null
        entry.showActions = null
    }
    if (id === "market") {
        entry.bgOpacity = -1
        entry.showSparkline = null
        entry.showChange = null
    }
    if (id === "containers") {
        entry.bgOpacity = -1
        entry.runningOnly = null
        entry.showActions = null
    }
    if (isImageId(targetId)) {
        entry.bgOpacity = -1
        entry.photoPath = ""
        entry.fitMode = ""
        entry.rotationSeconds = 0
        entry.caption = ""
    }
    if (id === "visualizer") {
        entry.w = 520
        entry.h = 140
        entry.bgOpacity = -1
        entry.rotation = 0
        entry.adaptiveTint = null
        entry.hideOnSilence = null
        entry.placement = "free"
        entry.colorMode = "theme"
    }
    out.push(entry)
    return out
}

function defaultUnlockWidget() {
    return {
        id: "unlock",
        x: 0.40,
        y: 0.34,
        size: "md",
        scale: 1,
        style: "",
        font: "",
        weight: "",
        italic: false
    }
}

function desktopRemove(widgets, id, surface) {
    var meta = find(id, surface || "lockscreen")
    if (meta && meta.locked === true)
        return copyDesktopWidgets(widgets)
    var out = []
    var list = copyDesktopWidgets(widgets)
    for (var i = 0; i < list.length; i++) {
        if (list[i].id !== id)
            out.push(list[i])
    }
    return out
}

function desktopMove(widgets, id, x, y) {
    var out = copyDesktopWidgets(widgets)
    for (var i = 0; i < out.length; i++) {
        if (out[i].id === id) {
            out[i].x = coordinate(x, out[i].x)
            out[i].y = coordinate(y, out[i].y)
            break
        }
    }
    return out
}

function desktopConfigure(widgets, id, values, surface) {
    var out = copyDesktopWidgets(widgets)
    var widget = find(id, surface || "desktop")
    if (!widget)
        return out
    var patch = objectOf(values) || {}
    for (var i = 0; i < out.length; i++) {
        if (out[i].id !== id)
            continue
        var current = { size: out[i].size, style: out[i].style,
                        font: out[i].font, weight: out[i].weight, italic: out[i].italic }
        if (has(patch, "size"))
            current.size = patch.size
        if (has(patch, "style"))
            current.style = patch.style
        if (has(patch, "font"))
            current.font = patch.font
        if (has(patch, "weight"))
            current.weight = patch.weight
        if (has(patch, "italic"))
            current.italic = patch.italic
        var setting = cleanSetting(current, widget)
        out[i].size = setting.size
        out[i].style = setting.style
        out[i].font = setting.font
        out[i].weight = setting.weight
        out[i].italic = setting.italic
        if (has(patch, "scale")) {
            out[i].scale = cleanScale(patch.scale, out[i].size)
            if (!has(patch, "size"))
                out[i].size = sizeForScale(out[i].scale)
        } else if (has(patch, "size")) {
            out[i].scale = scaleForSize(setting.size)
        }
        var isVis = out[i].id === "visualizer"
        if (has(patch, "w")) {
            var w = cleanDimension(patch.w, isVis ? VISUALIZER_MIN_W : WIDGET_MIN_W, isVis ? VISUALIZER_MAX_W : WIDGET_MAX_W)
            if (w > 0)
                out[i].w = w
            else
                delete out[i].w
        }
        if (has(patch, "h")) {
            var h = cleanDimension(patch.h, isVis ? VISUALIZER_MIN_H : WIDGET_MIN_H, isVis ? VISUALIZER_MAX_H : WIDGET_MAX_H)
            if (h > 0)
                out[i].h = h
            else
                delete out[i].h
        }
        if (widget.id === "clock") {
            if (has(patch, "analogBg"))
                out[i].analogBg = cleanOptionalEnum(patch.analogBg, ANALOG_BACKGROUNDS)
            if (has(patch, "analogHands"))
                out[i].analogHands = cleanOptionalEnum(patch.analogHands, ANALOG_HANDS)
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "edgeMargin"))
                out[i].edgeMargin = cleanOptionalUnit(patch.edgeMargin)
            if (has(patch, "showDate"))
                out[i].showDate = cleanOptionalBool(patch.showDate)
            if (has(patch, "showSeconds"))
                out[i].showSeconds = cleanOptionalBool(patch.showSeconds)
        }
        if (widget.id === "media") {
            if (has(patch, "sliderStyle"))
                out[i].sliderStyle = cleanOptionalEnum(patch.sliderStyle, MEDIA_SLIDER_STYLES)
            if (has(patch, "adaptiveColors"))
                out[i].adaptiveColors = cleanOptionalBool(patch.adaptiveColors)
            if (has(patch, "idleMode"))
                out[i].idleMode = cleanOptionalEnum(patch.idleMode, MEDIA_IDLE_MODES)
            if (has(patch, "showShuffleLoop"))
                out[i].showShuffleLoop = cleanOptionalBool(patch.showShuffleLoop)
            if (has(patch, "showTime"))
                out[i].showTime = cleanOptionalBool(patch.showTime)
            if (has(patch, "showAppChip"))
                out[i].showAppChip = cleanOptionalBool(patch.showAppChip)
            if (has(patch, "showArtist"))
                out[i].showArtist = cleanOptionalBool(patch.showArtist)
            if (has(patch, "animateArt"))
                out[i].animateArt = cleanOptionalBool(patch.animateArt)
            if (has(patch, "marquee"))
                out[i].marquee = cleanOptionalBool(patch.marquee)
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
        }
        if (widget.id === "notes") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "visibleCount"))
                out[i].visibleCount = cleanOptionalInt(patch.visibleCount, 1, 10)
            if (has(patch, "showInput"))
                out[i].showInput = cleanOptionalBool(patch.showInput)
            if (has(patch, "showCounter"))
                out[i].showCounter = cleanOptionalBool(patch.showCounter)
            if (has(patch, "stickyTone"))
                out[i].stickyTone = cleanOptionalEnum(patch.stickyTone, NOTES_TONES)
        }
        if (widget.id === "pomodoro" || widget.id === "timer") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showPhase"))
                out[i].showPhase = cleanOptionalBool(patch.showPhase)
            if (has(patch, "showPresets"))
                out[i].showPresets = cleanOptionalBool(patch.showPresets)
        }
        if (widget.id === "toggles") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "toggleItems"))
                out[i].toggleItems = cleanOptionalStringList(patch.toggleItems, TOGGLE_ITEMS)
            if (has(patch, "columns"))
                out[i].columns = cleanOptionalInt(patch.columns, 2, 4)
            if (has(patch, "showLabels"))
                out[i].showLabels = cleanOptionalBool(patch.showLabels)
        }
        if (widget.id === "calendar") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "firstDay"))
                out[i].firstDay = cleanOptionalEnum(patch.firstDay, CALENDAR_FIRST_DAYS)
            if (has(patch, "showWeekNumbers"))
                out[i].showWeekNumbers = cleanOptionalBool(patch.showWeekNumbers)
            if (has(patch, "showEvents"))
                out[i].showEvents = cleanOptionalBool(patch.showEvents)
        }
        if (widget.id === "modes") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "columns"))
                out[i].columns = cleanOptionalInt(patch.columns, 2, 3)
            if (has(patch, "showReason"))
                out[i].showReason = cleanOptionalBool(patch.showReason)
            if (has(patch, "showCaptions"))
                out[i].showCaptions = cleanOptionalBool(patch.showCaptions)
        }
        if (widget.id === "greeting") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "displayName"))
                out[i].displayName = cleanOptionalDisplayName(patch.displayName)
            if (has(patch, "showSummary"))
                out[i].showSummary = cleanOptionalBool(patch.showSummary)
            if (has(patch, "showStreak"))
                out[i].showStreak = cleanOptionalBool(patch.showStreak)
            if (has(patch, "showWeekDots"))
                out[i].showWeekDots = cleanOptionalBool(patch.showWeekDots)
        }
        if (widget.id === "countdown") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showHours"))
                out[i].showHours = cleanOptionalBool(patch.showHours)
            if (has(patch, "showProgress"))
                out[i].showProgress = cleanOptionalBool(patch.showProgress)
            if (has(patch, "showDate"))
                out[i].showDate = cleanOptionalBool(patch.showDate)
        }
        if (widget.id === "worldclock") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showDifference"))
                out[i].showDifference = cleanOptionalBool(patch.showDifference)
            if (has(patch, "showDayNight"))
                out[i].showDayNight = cleanOptionalBool(patch.showDayNight)
            if (has(patch, "showSeconds"))
                out[i].showSeconds = cleanOptionalBool(patch.showSeconds)
        }
        if (widget.id === "weather") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "adaptiveBackdrop"))
                out[i].adaptiveBackdrop = cleanOptionalBool(patch.adaptiveBackdrop)
            if (has(patch, "showDetails"))
                out[i].showDetails = cleanOptionalBool(patch.showDetails)
        }
        if (widget.id === "resources") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "resourceMetrics"))
                out[i].resourceMetrics = cleanOptionalStringList(patch.resourceMetrics, RESOURCE_METRICS)
            if (has(patch, "showHardware"))
                out[i].showHardware = cleanOptionalBool(patch.showHardware)
        }
        if (widget.id === "devices") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showMain"))
                out[i].showMain = cleanOptionalBool(patch.showMain)
            if (has(patch, "showDetails"))
                out[i].showDetails = cleanOptionalBool(patch.showDetails)
        }
        if (widget.id === "health") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showUpdates"))
                out[i].showUpdates = cleanOptionalBool(patch.showUpdates)
            if (has(patch, "showUptime"))
                out[i].showUptime = cleanOptionalBool(patch.showUptime)
            if (has(patch, "showProblems"))
                out[i].showProblems = cleanOptionalBool(patch.showProblems)
        }
        if (widget.id === "netusage") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showInterface"))
                out[i].showInterface = cleanOptionalBool(patch.showInterface)
            if (has(patch, "showToday"))
                out[i].showToday = cleanOptionalBool(patch.showToday)
            if (has(patch, "showVpn"))
                out[i].showVpn = cleanOptionalBool(patch.showVpn)
        }
        if (widget.id === "disks") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showRoot"))
                out[i].showRoot = cleanOptionalBool(patch.showRoot)
            if (has(patch, "showUnmounted"))
                out[i].showUnmounted = cleanOptionalBool(patch.showUnmounted)
            if (has(patch, "showActions"))
                out[i].showActions = cleanOptionalBool(patch.showActions)
        }
        if (widget.id === "market") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showSparkline"))
                out[i].showSparkline = cleanOptionalBool(patch.showSparkline)
            if (has(patch, "showChange"))
                out[i].showChange = cleanOptionalBool(patch.showChange)
        }
        if (widget.id === "containers") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "runningOnly"))
                out[i].runningOnly = cleanOptionalBool(patch.runningOnly)
            if (has(patch, "showActions"))
                out[i].showActions = cleanOptionalBool(patch.showActions)
        }
        if (widget.id === "shortcuts") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "columns"))
                out[i].columns = cleanOptionalInt(patch.columns, 2, 4)
            if (has(patch, "showLabels"))
                out[i].showLabels = cleanOptionalBool(patch.showLabels)
            if (has(patch, "showTitle"))
                out[i].showTitle = cleanOptionalBool(patch.showTitle)
        }
        if (widget.id === "ownerInfo") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "ownerText"))
                out[i].ownerText = typeof patch.ownerText === "string" ? patch.ownerText.trim().slice(0, 140) : ""
            if (has(patch, "ownerIcon"))
                out[i].ownerIcon = cleanOptionalEnum(patch.ownerIcon, OWNER_INFO_ICONS)
        }
        if (widget.id === "charging") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "onlyWhenCharging"))
                out[i].onlyWhenCharging = cleanOptionalBool(patch.onlyWhenCharging)
            if (has(patch, "showEta"))
                out[i].showEta = cleanOptionalBool(patch.showEta)
        }
        if (widget.id === "lockStatus") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "statusItems"))
                out[i].statusItems = cleanOptionalStringList(patch.statusItems, LOCK_STATUS_ITEMS)
            if (has(patch, "showInactive"))
                out[i].showInactive = cleanOptionalBool(patch.showInactive)
        }
        if (widget.id === "glance") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showDate"))
                out[i].showDate = cleanOptionalBool(patch.showDate)
            if (has(patch, "showWeather"))
                out[i].showWeather = cleanOptionalBool(patch.showWeather)
            if (has(patch, "showEvent"))
                out[i].showEvent = cleanOptionalBool(patch.showEvent)
        }
        if (widget.id === "liveActivity") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "showRecording"))
                out[i].showRecording = cleanOptionalBool(patch.showRecording)
            if (has(patch, "showTimers"))
                out[i].showTimers = cleanOptionalBool(patch.showTimers)
            if (has(patch, "showDownloads"))
                out[i].showDownloads = cleanOptionalBool(patch.showDownloads)
        }
        if (widget.id === "lockNotifications") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "contentMode"))
                out[i].contentMode = cleanOptionalEnum(patch.contentMode, LOCK_NOTIF_MODES)
            if (has(patch, "importantMode"))
                out[i].importantMode = cleanOptionalEnum(patch.importantMode, LOCK_NOTIF_MODES)
            if (has(patch, "onlyImportant"))
                out[i].onlyImportant = cleanOptionalBool(patch.onlyImportant)
            if (has(patch, "groupByApp"))
                out[i].groupByApp = cleanOptionalBool(patch.groupByApp)
            if (has(patch, "maxItems"))
                out[i].maxItems = cleanOptionalInt(patch.maxItems, 1, 8)
            if (has(patch, "showBody"))
                out[i].showBody = cleanOptionalBool(patch.showBody)
            if (has(patch, "showDismiss"))
                out[i].showDismiss = cleanOptionalBool(patch.showDismiss)
        }
        if (widget.id === "unlock") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
        }
        if (isImageId(out[i].id)) {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "photoPath"))
                out[i].photoPath = typeof patch.photoPath === "string" ? patch.photoPath.trim().slice(0, 512) : ""
            if (has(patch, "fitMode"))
                out[i].fitMode = cleanOptionalEnum(patch.fitMode, IMAGE_FIT_MODES)
            if (has(patch, "rotationSeconds"))
                out[i].rotationSeconds = cleanOptionalInt(patch.rotationSeconds, 0, 86400)
            if (has(patch, "caption"))
                out[i].caption = typeof patch.caption === "string" ? patch.caption.trim().slice(0, 80) : ""
        }
        if (widget.id === "visualizer") {
            if (has(patch, "bgOpacity"))
                out[i].bgOpacity = cleanOptionalUnit(patch.bgOpacity)
            if (has(patch, "rotation"))
                out[i].rotation = cleanOptionalAngle(patch.rotation)
            if (has(patch, "adaptiveTint"))
                out[i].adaptiveTint = cleanOptionalBool(patch.adaptiveTint)
            if (has(patch, "hideOnSilence"))
                out[i].hideOnSilence = cleanOptionalBool(patch.hideOnSilence)
            if (has(patch, "placement"))
                out[i].placement = cleanOptionalEnum(patch.placement, VISUALIZER_PLACEMENTS)
            if (has(patch, "colorMode"))
                out[i].colorMode = cleanOptionalEnum(patch.colorMode, VISUALIZER_COLOR_MODES)
        }
        break
    }
    return out
}

// Copy placed widgets from a desktop document onto the lock screen, keeping
// only widgets supported by the "lockscreen" surface.
function copyDesktopToLockscreen(desktopDocText, monitor, desktopSync) {
    var list = effective(desktopDocText, monitor, null, "desktop", desktopSync === true).widgets
    return cleanDesktopWidgets(list, "lockscreen")
}

// The document from preference text (or an already parsed object), completed
// and type-checked. Anything that is not a valid document becomes the default.
function sanitize(text, surface) {
    var name = surface || "bar"
    var raw = typeof text === "string" ? parse(text) : objectOf(text)
    if (!raw)
        raw = {}
    if (isDesktop(name)) {
        var desktop = { monitors: cleanDesktopMonitors(raw.monitors, name) }
        if (Array.isArray(raw.shared))
            desktop.shared = cleanDesktopWidgets(raw.shared, name)
        return desktop
    }
    if (isFlat(name)) {
        return {
            order: cleanFlatList(raw.order, name),
            hidden: Array.isArray(raw.hidden) ? cleanList(raw.hidden, knownIds(name)) : defaultHidden(name),
            widgets: cleanWidgets(raw.widgets, name)
        }
    }
    var chips = cleanChips(raw.chips, name)
    var out = {}
    out.order = cleanOrder(raw.order, name, chips)
    out.hidden = Array.isArray(raw.hidden) ? cleanList(raw.hidden, knownIds(name)) : defaultHidden(name)
    out.chips = chips
    out.density = raw.density === "compact" ? "compact" : "comfortable"
    out.hideFullscreen = !(raw.hideFullscreen === false || raw.hideFullscreen === "false")
    out.monitors = cleanMonitors(raw.monitors, name, chips)
    return out
}

// What one monitor draws: the global document with that monitor's order and
// hidden list substituted when it has them. `base` is the document an empty
// preference falls back to (another surface's default, later). A flat surface
// has no per-monitor overrides. With `sync` on, the desktop's shared list wins;
// a document without one (written before the preference existed) still reads
// its per-monitor entry.
function effective(layout, monitor, base, surface, sync) {
    var name = surface || "bar"
    var source = layout === undefined || layout === null || layout === "" ? base : layout
    var doc = sanitize(source, name)
    if (isDesktop(name))
        return { widgets: desktopWidgets(doc, monitor, sync) }
    if (isFlat(name))
        return { order: doc.order.slice(), hidden: doc.hidden.slice(), widgets: copyWidgets(doc.widgets) }
    var entry = monitor && doc.monitors[monitor] ? doc.monitors[monitor] : null
    return {
        order: copyOrder(entry && entry.order ? entry.order : doc.order),
        hidden: (entry && entry.hidden ? entry.hidden : doc.hidden).slice(),
        chips: copyChips(doc.chips),
        density: doc.density,
        hideFullscreen: doc.hideFullscreen
    }
}

// The ids of one group that are not hidden, in order.
function visible(orderGroup, hidden) {
    var list = Array.isArray(orderGroup) ? orderGroup : []
    var out = []
    for (var i = 0; i < list.length; i++) {
        if ((hidden || []).indexOf(list[i]) < 0)
            out.push(list[i])
    }
    return out
}

// The fixed elements: their group is part of the bar's shape, not a choice.
function isFixed(id, surface) {
    var widget = find(id, surface)
    return !!(widget && widget.fixed)
}

// `divider`, `divider-2`…: structural entries a document may repeat.
function isDivider(id) {
    return Registry.isDivider(id)
}

function homeGroup(id, surface) {
    var widget = find(id, surface)
    var names = groups(surface)
    return widget && widget.group ? widget.group : (names.length > 0 ? names[0] : "")
}

// One visual entry per order entry: a chip brings its visible members inside
// one pill, a divider marks the line it draws, and anything else is one
// element. An empty chip (every member hidden) draws nothing at all.
function entries(orderGroup, hidden, surface, chips) {
    var table = chips || defaultChips(surface)
    var list = visible(orderGroup, hidden)
    var out = []
    var hiddenIds = hidden || []
    for (var i = 0; i < list.length; i++) {
        var id = list[i]
        if (isChipToken(id)) {
            var chip = chipEntry(table, chipName(id))
            if (!chip)
                continue
            var ids = visible(chip.members, hiddenIds)
            if (ids.length > 0)
                out.push({ chip: chipName(id), ids: ids })
        } else if (Registry.isDivider(id)) {
            out.push({ id: id, divider: true })
        } else {
            out.push({ id: id })
        }
    }
    return out
}

// One order entry moved to a group and a place in it; a new order, never the
// one passed in. A fixed element may only be reordered inside its own group;
// a chip moves by its token (`"@connections"`), and an element inside a chip
// is moved by changing the chip's members, not by this helper. Out-of-range
// places are clamped. A flat surface passes its list and an index instead.
function moveTo(order, id, group, index, surface) {
    if (Array.isArray(order)) {
        var flat = order.slice()
        var from = flat.indexOf(id)
        if (from < 0)
            return flat
        var place = index === undefined ? flat.length : index
        if (from < place)
            place -= 1
        place = Math.max(0, Math.min(flat.length - 1, place))
        flat.splice(from, 1)
        flat.splice(place, 0, id)
        return flat
    }
    var out = copyOrder(order)
    if (!out[group])
        return out
    if (!isChipToken(id) && isFixed(id, surface) && group !== homeGroup(id, surface))
        return out
    var at = null
    for (var name in out) {
        var index2 = out[name].indexOf(id)
        if (index2 >= 0) {
            at = { group: name, index: index2 }
            break
        }
    }
    if (!at)
        return out
    var target = index === undefined ? out[group].length : index
    out[at.group].splice(at.index, 1)
    if (at.group === group && at.index < target)
        target -= 1
    target = Math.max(0, Math.min(out[group].length, target))
    out[group].splice(target, 0, id)
    return out
}

// One element moved `delta` places inside its group; a new order, never the
// one passed in. A flat surface passes its list instead of the group object.
function move(order, id, delta) {
    if (Array.isArray(order)) {
        var list = order.slice()
        if (!delta)
            return list
        var at = list.indexOf(id)
        if (at < 0)
            return list
        var to = at + (delta < 0 ? -1 : 1)
        if (to < 0 || to >= list.length)
            return list
        var held = list[at]
        list[at] = list[to]
        list[to] = held
        return list
    }
    var out = copyOrder(order)
    if (!delta)
        return out
    for (var group in out) {
        var index = out[group].indexOf(id)
        if (index < 0)
            continue
        var place = index + (delta < 0 ? -1 : 1)
        if (place < 0 || place >= out[group].length)
            return out
        var swap = out[group][index]
        out[group][index] = out[group][place]
        out[group][place] = swap
        return out
    }
    return out
}

// One list entry moved to a new place, the rest shifting to make room; a new
// list, never the one passed in. Out-of-range places are clamped.
function reorder(list, from, to) {
    var out = Array.isArray(list) ? list.slice() : []
    if (from < 0 || from >= out.length)
        return out
    var target = Math.max(0, Math.min(out.length - 1, to))
    var item = out.splice(from, 1)[0]
    out.splice(target, 0, item)
    return out
}

// One element shown or hidden; a new list, never the one passed in.
function toggle(hidden, id) {
    var out = (hidden || []).slice()
    var at = out.indexOf(id)
    if (at < 0)
        out.push(id)
    else
        out.splice(at, 1)
    return out
}

// The new document text for a patch, or null when nothing changed. With a
// monitor, only that output's order and hidden list are written; without one,
// the global document (density and fullscreen hiding included). A flat
// surface writes its order, hidden list and per-widget settings. A synced
// desktop writes the one shared list, whichever monitor asked.
function write(text, monitor, patch, surface, sync) {
    var name = surface || "bar"
    var before = sanitize(text, name)
    var doc = sanitize(text, name)
    var values = objectOf(patch) || {}
    if (isDesktop(name)) {
        if (has(values, "widgets")) {
            var placed = cleanDesktopWidgets(copyDesktopWidgets(values.widgets), name)
            if (sync === true) {
                doc.shared = placed
            } else if (monitor) {
                if (placed.length > 0)
                    doc.monitors[monitor] = { widgets: placed }
                else
                    delete doc.monitors[monitor]
            }
        }
    } else if (isFlat(name)) {
        if (has(values, "order"))
            doc.order = (values.order || []).slice()
        if (has(values, "hidden"))
            doc.hidden = (values.hidden || []).slice()
        if (has(values, "widgets"))
            doc.widgets = copyWidgets(values.widgets)
    } else if (monitor) {
        var entry = doc.monitors[monitor] || {}
        if (has(values, "order"))
            entry.order = copyOrder(values.order)
        if (has(values, "hidden"))
            entry.hidden = (values.hidden || []).slice()
        // Chips belong to the whole bar, not to one monitor.
        if (has(values, "chips"))
            doc.chips = copyChips(values.chips)
        if (entry.order || entry.hidden)
            doc.monitors[monitor] = entry
    } else {
        if (values.order)
            doc.order = copyOrder(values.order)
        if (values.hidden)
            doc.hidden = values.hidden.slice()
        if (has(values, "chips"))
            doc.chips = copyChips(values.chips)
        if (values.density !== undefined)
            doc.density = values.density === "compact" ? "compact" : "comfortable"
        if (values.hideFullscreen !== undefined)
            doc.hideFullscreen = values.hideFullscreen !== false
    }
    var after = sanitize(doc, name)
    if (JSON.stringify(after) === JSON.stringify(before))
        return null
    return JSON.stringify(after)
}
