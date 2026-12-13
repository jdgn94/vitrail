// System modes: automatic and manual desktop profiles that switch look
// presets, DND, night light, visualiser, wallpaper pause, and app automation.
.pragma library
.import "presets.js" as Presets

var ICONS = [
    "sports_esports",
    "terminal",
    "music_note",
    "bedtime",
    "movie",
    "bolt",
    "star",
    "palette",
    "layers",
    "shield"
]

var GAME_PATTERNS = [
    "steam_app_*",
    "gamescope",
    "lutris",
    "heroic",
    "retroarch",
    "minecraft*",
    "*.exe",
    "wine*",
    "proton*",
    "bottles",
    "prism*"
]

var DEFAULTS = [
    {
        id: "gaming",
        name: "",
        nameKey: "modes.default.gaming",
        icon: "sports_esports",
        enabled: true,
        priority: 90,
        triggers: {
            detectGames: true,
            fullscreenGame: true,
            apps: [],
            appMatch: "open",
            schedule: { enabled: false, start: "09:00", end: "18:00", days: [1, 2, 3, 4, 5, 6, 7] }
        },
        rules: {
            blockIfApps: [],
            requireApps: []
        },
        actions: {
            presetId: "",
            dnd: true,
            nightLight: "",
            visualiser: "",
            pauseWallpaper: true
        },
        automation: {
            launchApps: [],
            closeAppsOnExit: []
        }
    },
    {
        id: "work",
        name: "",
        nameKey: "modes.default.work",
        icon: "terminal",
        enabled: true,
        priority: 50,
        triggers: {
            detectGames: false,
            fullscreenGame: false,
            apps: [],
            appMatch: "open",
            schedule: { enabled: false, start: "09:00", end: "18:00", days: [1, 2, 3, 4, 5] }
        },
        rules: {
            blockIfApps: ["steam_app_*", "gamescope"],
            requireApps: []
        },
        actions: {
            presetId: "",
            dnd: true,
            nightLight: "",
            visualiser: "",
            pauseWallpaper: false
        },
        automation: {
            launchApps: [],
            closeAppsOnExit: []
        }
    },
    {
        id: "music",
        name: "",
        nameKey: "modes.default.music",
        icon: "music_note",
        enabled: true,
        priority: 60,
        triggers: {
            detectGames: false,
            fullscreenGame: false,
            apps: ["spotify", "youtube-music", "amberol", "rhythmbox", "clementine"],
            appMatch: "open",
            schedule: { enabled: false, start: "09:00", end: "18:00", days: [1, 2, 3, 4, 5, 6, 7] }
        },
        rules: {
            blockIfApps: ["steam_app_*", "gamescope"],
            requireApps: []
        },
        actions: {
            presetId: "",
            dnd: false,
            nightLight: "",
            visualiser: "on",
            pauseWallpaper: false
        },
        automation: {
            launchApps: [],
            closeAppsOnExit: []
        }
    },
    {
        id: "night",
        name: "",
        nameKey: "modes.default.night",
        icon: "bedtime",
        enabled: true,
        priority: 30,
        triggers: {
            detectGames: false,
            fullscreenGame: false,
            apps: [],
            appMatch: "open",
            schedule: { enabled: false, start: "22:30", end: "07:00", days: [1, 2, 3, 4, 5, 6, 7] }
        },
        rules: {
            blockIfApps: ["steam_app_*", "gamescope", "vlc", "mpv", "zoom", "obs"],
            requireApps: []
        },
        actions: {
            presetId: "",
            dnd: true,
            nightLight: "on",
            visualiser: "",
            pauseWallpaper: false
        },
        automation: {
            launchApps: [],
            closeAppsOnExit: []
        }
    },
    {
        id: "cinema",
        name: "",
        nameKey: "modes.default.cinema",
        icon: "movie",
        enabled: true,
        priority: 75,
        triggers: {
            detectGames: false,
            fullscreenGame: false,
            apps: ["vlc", "mpv", "plex", "kodi", "celluloid", "haruna"],
            appMatch: "focused",
            schedule: { enabled: false, start: "09:00", end: "18:00", days: [1, 2, 3, 4, 5, 6, 7] }
        },
        rules: {
            blockIfApps: [],
            requireApps: []
        },
        actions: {
            presetId: "",
            dnd: true,
            nightLight: "",
            visualiser: "",
            pauseWallpaper: true
        },
        automation: {
            launchApps: [],
            closeAppsOnExit: []
        }
    }
]

var PREF_DEFAULTS = {
    appearance: "auto",
    surfaceStyle: "glass",
    surfaceOpacity: "0.9",
    radius: "14",
    blurStrength: "6",
    spacing: "12",
    fontBase: "13",
    colorScheme: "tonal",
    colorContrast: "0",
    colorTheme: "",
    systemColor: "",
    wallpaperEffect: "none",
    notificationDnd: "false",
    nightLightEnabled: "false",
    visualiserEnabled: "false"
}

function cleanStringList(value) {
    if (typeof value === "string")
        return parseList(value)
    if (!Array.isArray(value))
        return []
    var out = []
    for (var i = 0; i < value.length; i++) {
        var item = String(value[i] || "").trim()
        if (item !== "" && out.indexOf(item) < 0)
            out.push(item)
    }
    return out
}

function cleanTime(value, fallback) {
    var raw = String(value || "").trim()
    var match = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(raw)
    if (!match)
        return fallback
    var hh = match[1].length === 1 ? "0" + match[1] : match[1]
    return hh + ":" + match[2]
}

function cleanDays(days) {
    if (!Array.isArray(days))
        return [1, 2, 3, 4, 5, 6, 7]
    var out = []
    for (var i = 0; i < days.length; i++) {
        var d = Math.floor(Number(days[i]))
        if (isFinite(d) && d >= 1 && d <= 7 && out.indexOf(d) < 0)
            out.push(d)
    }
    return out
}

function cleanTriState(value) {
    var s = String(value || "").trim().toLowerCase()
    return (s === "on" || s === "off") ? s : ""
}

function parseMinutes(hhmm) {
    var match = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(String(hhmm || "").trim())
    if (!match)
        return -1
    return Number(match[1]) * 60 + Number(match[2])
}

function parseList(text) {
    if (Array.isArray(text))
        return cleanStringList(text)
    var parts = String(text || "").split(/[\n,]+/)
    var out = []
    for (var i = 0; i < parts.length; i++) {
        var item = parts[i].trim()
        if (item !== "" && out.indexOf(item) < 0)
            out.push(item)
    }
    return out
}

function sanitize(entry) {
    var src = (entry && typeof entry === "object") ? entry : ({})
    var t = (src.triggers && typeof src.triggers === "object") ? src.triggers : ({})
    var sched = (t.schedule && typeof t.schedule === "object") ? t.schedule : ({})
    var r = (src.rules && typeof src.rules === "object") ? src.rules : ({})
    var a = (src.actions && typeof src.actions === "object") ? src.actions : ({})
    var auto = (src.automation && typeof src.automation === "object") ? src.automation : ({})
    var icon = String(src.icon || "").trim()
    var prio = Number(src.priority)

    return {
        id: String(src.id || "").trim(),
        name: String(src.name || ""),
        nameKey: String(src.nameKey || ""),
        icon: ICONS.indexOf(icon) >= 0 ? icon : ICONS[0],
        enabled: src.enabled === undefined ? true : Boolean(src.enabled),
        priority: isFinite(prio) ? prio : 50,
        triggers: {
            detectGames: Boolean(t.detectGames),
            fullscreenGame: Boolean(t.fullscreenGame),
            apps: cleanStringList(t.apps),
            appMatch: t.appMatch === "focused" ? "focused" : "open",
            schedule: {
                enabled: Boolean(sched.enabled),
                start: cleanTime(sched.start, "09:00"),
                end: cleanTime(sched.end, "18:00"),
                days: cleanDays(sched.days)
            }
        },
        rules: {
            blockIfApps: cleanStringList(r.blockIfApps),
            requireApps: cleanStringList(r.requireApps)
        },
        actions: {
            presetId: String(a.presetId || ""),
            dnd: Boolean(a.dnd),
            nightLight: cleanTriState(a.nightLight),
            visualiser: cleanTriState(a.visualiser),
            pauseWallpaper: Boolean(a.pauseWallpaper)
        },
        automation: {
            launchApps: cleanStringList(auto.launchApps),
            closeAppsOnExit: cleanStringList(auto.closeAppsOnExit)
        }
    }
}

function defaults() {
    var out = []
    for (var i = 0; i < DEFAULTS.length; i++)
        out.push(sanitize(DEFAULTS[i]))
    return out
}

function decode(text) {
    var raw = String(text === undefined || text === null ? "" : text).trim()
    if (raw === "")
        return defaults()
    var document = null
    try {
        document = JSON.parse(raw)
    } catch (error) {
        return defaults()
    }
    if (!Array.isArray(document))
        return defaults()
    var out = []
    for (var i = 0; i < document.length; i++) {
        var entry = document[i]
        if (!entry || typeof entry !== "object")
            continue
        var clean = sanitize(entry)
        if (clean.id === "")
            continue
        out.push(clean)
    }
    return out
}

function encode(list) {
    var out = []
    var source = Array.isArray(list) ? list : []
    for (var i = 0; i < source.length; i++) {
        var clean = sanitize(source[i])
        if (clean.id !== "")
            out.push(clean)
    }
    return JSON.stringify(out)
}

function add(list, entry) {
    var current = Array.isArray(list) ? list.slice() : []
    var clean = sanitize(entry)
    if (clean.id === "") {
        var id = "m" + Date.now().toString(36)
        while (current.some(function (item) { return item && item.id === id }))
            id += "x"
        clean.id = id
    } else if (current.some(function (item) { return item && item.id === clean.id })) {
        var suffix = 2
        while (current.some(function (item) { return item && item.id === clean.id + "_" + suffix }))
            suffix += 1
        clean.id = clean.id + "_" + suffix
    }
    return current.concat([clean])
}

function mergeSection(base, patch) {
    var out = {}
    var b = (base && typeof base === "object") ? base : ({})
    var p = (patch && typeof patch === "object") ? patch : ({})
    for (var k in b)
        out[k] = b[k]
    for (var pk in p)
        out[pk] = p[pk]
    return out
}

function update(list, id, patch) {
    var target = String(id || "")
    var p = (patch && typeof patch === "object") ? patch : ({})
    return (Array.isArray(list) ? list : []).map(function (entry) {
        if (!entry || entry.id !== target)
            return entry
        var merged = mergeSection(entry, p)
        merged.id = entry.id
        if (p.triggers) {
            merged.triggers = mergeSection(entry.triggers, p.triggers)
            if (p.triggers.schedule && entry.triggers)
                merged.triggers.schedule = mergeSection(entry.triggers.schedule, p.triggers.schedule)
        }
        if (p.rules)
            merged.rules = mergeSection(entry.rules, p.rules)
        if (p.actions)
            merged.actions = mergeSection(entry.actions, p.actions)
        if (p.automation)
            merged.automation = mergeSection(entry.automation, p.automation)
        return sanitize(merged)
    })
}

function remove(list, id) {
    var target = String(id || "")
    return (Array.isArray(list) ? list : []).filter(function (entry) {
        return entry && entry.id !== target
    })
}

function displayName(mode, t) {
    if (!mode)
        return ""
    var custom = String(mode.name || "").trim()
    if (custom !== "")
        return custom
    if (mode.nameKey && typeof t === "function")
        return t(mode.nameKey)
    return String(mode.nameKey || mode.id || "")
}

function matchApp(pattern, cls) {
    var p = String(pattern || "").trim()
    var c = String(cls || "").trim()
    if (p === "" || c === "")
        return false
    var escaped = ""
    for (var i = 0; i < p.length; i++) {
        var ch = p[i]
        if (ch === "*")
            escaped += ".*"
        else if (ch === "?")
            escaped += "."
        else if ("\\^$.|+()[]{}".indexOf(ch) >= 0)
            escaped += "\\" + ch
        else
            escaped += ch
    }
    var regex = new RegExp("^" + escaped + "$", "i")
    return regex.test(c)
}

function anyAppMatches(patterns, classes) {
    var pats = Array.isArray(patterns) ? patterns : []
    var list = Array.isArray(classes) ? classes : []
    for (var i = 0; i < pats.length; i++) {
        for (var j = 0; j < list.length; j++) {
            if (matchApp(pats[i], list[j]))
                return true
        }
    }
    return false
}

function isGameClass(cls) {
    var c = String(cls || "").trim()
    if (c === "")
        return false
    for (var i = 0; i < GAME_PATTERNS.length; i++) {
        if (matchApp(GAME_PATTERNS[i], c))
            return true
    }
    return false
}

function isoWeekday(date) {
    var d = date.getDay()
    return d === 0 ? 7 : d
}

function inSchedule(schedule, date) {
    if (!schedule || !schedule.enabled)
        return false
    var now = date instanceof Date ? date : new Date()
    var startMins = parseMinutes(schedule.start)
    var endMins = parseMinutes(schedule.end)
    if (startMins < 0 || endMins < 0 || startMins === endMins)
        return false
    var days = cleanDays(schedule.days)
    if (days.length === 0)
        return false
    var mins = now.getHours() * 60 + now.getMinutes()
    var today = isoWeekday(now)

    if (startMins < endMins) {
        return days.indexOf(today) >= 0 && mins >= startMins && mins < endMins
    }

    // Overnight window (e.g. 22:30 - 07:00): post-midnight hours belong to
    // the shift that started the previous day.
    if (mins >= startMins)
        return days.indexOf(today) >= 0
    if (mins < endMins) {
        var yesterday = today === 1 ? 7 : today - 1
        return days.indexOf(yesterday) >= 0
    }
    return false
}

function evaluate(modes, ctx) {
    var list = Array.isArray(modes) ? modes : []
    var context = (ctx && typeof ctx === "object") ? ctx : ({})
    var manualId = String(context.manualId || "").trim()

    if (manualId !== "") {
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === manualId)
                return { mode: list[i], reason: "manual" }
        }
    }

    var focusedClass = String(context.focusedClass || "").trim()
    var openClasses = []
    var rawOpen = Array.isArray(context.openClasses) ? context.openClasses : []
    for (var j = 0; j < rawOpen.length; j++) {
        var cls = String(rawOpen[j] || "").trim()
        if (cls !== "" && openClasses.indexOf(cls) < 0)
            openClasses.push(cls)
    }
    var allClasses = openClasses.slice()
    if (focusedClass !== "" && allClasses.indexOf(focusedClass) < 0)
        allClasses.push(focusedClass)

    var now = context.now instanceof Date ? context.now : new Date()
    var fullscreen = Boolean(context.fullscreen)
    var candidates = []

    for (var k = 0; k < list.length; k++) {
        var mode = list[k]
        if (!mode || mode.enabled === false)
            continue

        var rules = mode.rules || ({})
        var blockIf = Array.isArray(rules.blockIfApps) ? rules.blockIfApps : []
        if (blockIf.length > 0 && anyAppMatches(blockIf, allClasses))
            continue

        var requireApps = Array.isArray(rules.requireApps) ? rules.requireApps : []
        if (requireApps.length > 0 && !anyAppMatches(requireApps, allClasses))
            continue

        var triggers = mode.triggers || ({})
        var reason = ""
        var kindRank = 0

        if (triggers.detectGames && anyAppMatches(GAME_PATTERNS, allClasses)) {
            reason = "game"
            kindRank = 3
        } else if (triggers.fullscreenGame && fullscreen && isGameClass(focusedClass)) {
            reason = "game"
            kindRank = 3
        } else if (Array.isArray(triggers.apps) && triggers.apps.length > 0) {
            var pool = triggers.appMatch === "focused"
                ? (focusedClass !== "" ? [focusedClass] : [])
                : allClasses
            if (anyAppMatches(triggers.apps, pool)) {
                reason = "app"
                kindRank = 2
            }
        }

        if (reason === "" && triggers.schedule && inSchedule(triggers.schedule, now)) {
            reason = "schedule"
            kindRank = 1
        }

        if (reason !== "") {
            candidates.push({
                mode: mode,
                reason: reason,
                priority: isFinite(Number(mode.priority)) ? Number(mode.priority) : 0,
                kindRank: kindRank,
                index: k
            })
        }
    }

    if (candidates.length === 0)
        return { mode: null, reason: "none" }

    candidates.sort(function (a, b) {
        if (b.priority !== a.priority)
            return b.priority - a.priority
        if (b.kindRank !== a.kindRank)
            return b.kindRank - a.kindRank
        return a.index - b.index
    })

    return { mode: candidates[0].mode, reason: candidates[0].reason }
}

function enterPlan(mode, currentPrefs, savedPresets) {
    var source = (currentPrefs && typeof currentPrefs === "object") ? currentPrefs : ({})
    var actions = (mode && mode.actions && typeof mode.actions === "object") ? mode.actions : ({})
    var desired = {}

    if (actions.presetId) {
        var preset = Presets.byId(savedPresets, actions.presetId)
        if (preset && preset.values) {
            for (var pKey in preset.values) {
                if (Object.prototype.hasOwnProperty.call(preset.values, pKey))
                    desired[pKey] = preset.values[pKey]
            }
        }
    }

    if (actions.dnd === true)
        desired.notificationDnd = "true"
    if (actions.nightLight === "on" || actions.nightLight === "off")
        desired.nightLightEnabled = actions.nightLight === "on" ? "true" : "false"
    if (actions.visualiser === "on" || actions.visualiser === "off")
        desired.visualiserEnabled = actions.visualiser === "on" ? "true" : "false"

    var changes = {}
    var snapshot = {}
    for (var key in desired) {
        if (!Object.prototype.hasOwnProperty.call(desired, key))
            continue
        var prior = source[key] !== undefined
            ? source[key]
            : (PREF_DEFAULTS[key] !== undefined ? PREF_DEFAULTS[key] : "")
        if (String(prior) !== String(desired[key])) {
            changes[key] = desired[key]
            snapshot[key] = prior
        }
    }

    return { changes: changes, snapshot: snapshot }
}

function exitPlan(snapshot) {
    var source = snapshot
    if (typeof source === "string") {
        var trimmed = source.trim()
        if (trimmed === "")
            return {}
        try {
            source = JSON.parse(trimmed)
        } catch (error) {
            return {}
        }
    }
    if (!source || typeof source !== "object" || Array.isArray(source))
        return {}
    var out = {}
    for (var key in source) {
        if (Object.prototype.hasOwnProperty.call(source, key))
            out[key] = source[key]
    }
    return out
}
