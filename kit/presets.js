// Look presets, shared by the desktop menu and the settings window.
//
// A preset stores the look (theme, palette, surface, shape and wallpaper
// effect) and the picture that was on screen, never the rotation queue: one
// click changes how everything looks without rewriting the playlist.
.pragma library

// Every key a preset may carry, grouped by subsystem section, and the type it
// is written back as.
var SECTIONS = {
    appearance: {
        appearance: "string",
        surfaceStyle: "string",
        surfaceOpacity: "number",
        radius: "number",
        blurStrength: "number",
        spacing: "number",
        fontBase: "number",
        colorScheme: "string",
        colorContrast: "number",
        colorTheme: "string",
        systemColor: "string"
    },
    wallpaper: {
        wallpaperEffect: "string",
        wallpaper: "string",
        wallpaperType: "string",
        wallpaperSplit: "boolean",
        wallpaperLight: "string",
        lockscreenWallpaper: "string",
        wallpaperTransition: "string",
        wallpaperTransitionTime: "number"
    },
    desktop: {
        desktopLayout: "string",
        desktopSync: "boolean"
    },
    bar: {
        barEdge: "string",
        barStyle: "string",
        barSize: "number",
        barLayout: "string",
        panelLayout: "string"
    },
    dock: {
        dockEnabled: "boolean",
        dockEdge: "string",
        dockAutohide: "boolean",
        dockAttached: "boolean",
        dockMagnify: "string"
    },
    lockscreen: {
        lockscreenLayout: "string",
        lockscreenSyncMonitors: "boolean",
        lockscreenSyncWallpaper: "boolean",
        lockscreenVideoPause: "boolean",
        lockscreenBlur: "number",
        lockscreenDim: "number",
        lockscreenPrivacy: "boolean",
        lockscreenFieldStyle: "string",
        lockscreenFieldMask: "string",
        lockscreenCardStyle: "string",
        lockscreenCardOpacity: "number",
        lockscreenFieldPlaceholder: "string",
        lockscreenShowUser: "boolean",
        lockscreenAvatarPath: "string",
        lockscreenAvatarShape: "string",
        lockscreenAvatarSize: "string",
        lockscreenAvatarLayout: "string"
    },
    aod: {
        aodEnabled: "boolean",
        aodLayout: "string",
        aodSyncMonitors: "boolean",
        aodBrightness: "number",
        aodPrivacy: "boolean"
    }
}

var SECTION_NAMES = Object.keys(SECTIONS)

var FIELDS = (function () {
    var map = {}
    for (var i = 0; i < SECTION_NAMES.length; i++) {
        var section = SECTIONS[SECTION_NAMES[i]]
        for (var key in section)
            map[key] = section[key]
    }
    return map
})()

// The three looks Vitrail ships. They leave the wallpaper alone.
var FACTORY = [
    {
        id: "glass",
        nameKey: "presets.factory.glass",
        helpKey: "presets.factory.glass.help",
        values: {
            appearance: "auto",
            surfaceStyle: "glass",
            surfaceOpacity: 0.9,
            radius: 18,
            blurStrength: 8,
            spacing: 12,
            fontBase: 13,
            colorScheme: "tonal",
            colorContrast: 0,
            colorTheme: "",
            systemColor: "",
            wallpaperEffect: "none"
        }
    },
    {
        id: "charcoal",
        nameKey: "presets.factory.charcoal",
        helpKey: "presets.factory.charcoal.help",
        values: {
            appearance: "dark",
            surfaceStyle: "solid",
            surfaceOpacity: 1,
            radius: 10,
            blurStrength: 0,
            spacing: 10,
            fontBase: 13,
            colorScheme: "neutral",
            colorContrast: 0,
            colorTheme: "",
            systemColor: "#1E1E1E",
            wallpaperEffect: "none"
        }
    },
    {
        id: "vivid",
        nameKey: "presets.factory.vivid",
        helpKey: "presets.factory.vivid.help",
        values: {
            appearance: "auto",
            surfaceStyle: "glass",
            surfaceOpacity: 0.9,
            radius: 22,
            blurStrength: 10,
            spacing: 14,
            fontBase: 13,
            colorScheme: "vibrant",
            colorContrast: 1,
            colorTheme: "",
            systemColor: "",
            wallpaperEffect: "none"
        }
    }
]

function clone(value) {
    return JSON.parse(JSON.stringify(value))
}

// Keeps only known fields, with their stored type. A missing value is left
// out so applying the preset never clears what it does not mention.
function clean(values) {
    var source = values || ({})
    var out = {}
    for (var key in FIELDS) {
        if (source[key] === undefined)
            continue
        if (FIELDS[key] === "number") {
            var number = Number(source[key])
            if (isFinite(number))
                out[key] = number
        } else if (FIELDS[key] === "boolean") {
            out[key] = source[key] === true || String(source[key]).toLowerCase() === "true"
        } else {
            out[key] = String(source[key])
        }
    }
    return out
}

// The current look (or a subset of sections), including the picture on screen.
// Without a picture the empty wallpaper keys stay out, so a saved preset never
// blanks existing choices.
function capture(prefs, sections) {
    var out = clean(prefs)
    if (!out.wallpaper)
        delete out.wallpaper
    if (!out.wallpaperType)
        delete out.wallpaperType
    if (!out.lockscreenWallpaper)
        delete out.lockscreenWallpaper
    if (!out.wallpaperLight)
        delete out.wallpaperLight
    if (sections && sections.length > 0) {
        var allowed = {}
        for (var i = 0; i < sections.length; i++) {
            var section = SECTIONS[sections[i]]
            if (!section)
                continue
            for (var key in section)
                allowed[key] = true
        }
        for (var field in out) {
            if (!allowed[field])
                delete out[field]
        }
    }
    return out
}

function sectionsOf(values) {
    var source = values || ({})
    var out = []
    for (var i = 0; i < SECTION_NAMES.length; i++) {
        var name = SECTION_NAMES[i]
        var section = SECTIONS[name]
        for (var key in section) {
            if (source[key] !== undefined) {
                out.push(name)
                break
            }
        }
    }
    return out
}

function byId(savedList, id) {
    var target = String(id || "")
    if (target === "")
        return null
    var builtin = factory()
    for (var i = 0; i < builtin.length; i++) {
        if (builtin[i].id === target)
            return builtin[i]
    }
    var list = savedList || []
    for (var j = 0; j < list.length; j++) {
        if (list[j] && list[j].id === target)
            return list[j]
    }
    return null
}

function factory() {
    return FACTORY.map(function (preset) {
        return {
            id: preset.id,
            nameKey: preset.nameKey,
            helpKey: preset.helpKey,
            values: clone(preset.values)
        }
    })
}

function decode(text) {
    var document = null
    try {
        document = JSON.parse(String(text || "[]"))
    } catch (error) {
        return []
    }
    if (!Array.isArray(document))
        return []
    var out = []
    for (var i = 0; i < document.length; i++) {
        var entry = document[i]
        if (!entry || typeof entry !== "object" || !entry.id || !entry.name)
            continue
        out.push({
            id: String(entry.id),
            name: String(entry.name),
            values: clean(entry.values)
        })
    }
    return out
}

function encode(list) {
    var out = []
    var source = list || []
    for (var i = 0; i < source.length; i++) {
        out.push({
            id: String(source[i].id),
            name: String(source[i].name),
            values: clean(source[i].values)
        })
    }
    return JSON.stringify(out)
}

function add(list, name, values) {
    var trimmed = String(name || "").trim()
    if (trimmed === "")
        return list
    var id = "u" + Date.now().toString(36)
    while ((list || []).some(function (entry) { return entry.id === id }))
        id += "x"
    return (list || []).concat([{ id: id, name: trimmed, values: clean(values) }])
}

function rename(list, id, name) {
    var trimmed = String(name || "").trim()
    if (trimmed === "")
        return list
    return (list || []).map(function (entry) {
        return entry.id === id ? { id: entry.id, name: trimmed, values: entry.values } : entry
    })
}

function remove(list, id) {
    return (list || []).filter(function (entry) { return entry.id !== id })
}

// Whether every field a preset stores already holds the same value, so the
// menu can mark the look in use.
function matches(preset, prefs) {
    var values = clean(preset && preset.values)
    var current = capture(prefs)
    for (var key in values) {
        if (current[key] === undefined && values[key] === "")
            continue
        if (String(values[key]) !== String(current[key]))
            return false
    }
    return true
}
