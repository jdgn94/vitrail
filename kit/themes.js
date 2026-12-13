// Curated colour themes, wallpaper scheme previews and user-created custom
// themes, free of QML.
// Pure, tested in tests/qml/tst_themes.qml.
.pragma library
.import "color.js" as Color

var WALLPAPER_SCHEMES = [
    "tonal",
    "content",
    "expressive",
    "fidelity",
    "vibrant",
    "neutral",
    "monochrome",
    "rainbow",
    "fruit-salad",
    "smart"
]

var PRESET_THEMES = [
    {
        id: "catppuccin-mocha",
        name: "Catppuccin Mocha",
        seed: "#89b4fa",
        scheme: "tonal",
        dark: ["#a8c8ff", "#dbbce1", "#254777"],
        light: ["#3f5f90", "#6f5675", "#d5e3ff"]
    },
    {
        id: "catppuccin-macchiato",
        name: "Catppuccin Macchiato",
        seed: "#c6a0f6",
        scheme: "tonal",
        dark: ["#d8bafb", "#f2b7c1", "#533b72"],
        light: ["#6c538c", "#80525a", "#eedcff"]
    },
    {
        id: "catppuccin-frappe",
        name: "Catppuccin Frappe",
        seed: "#81c8be",
        scheme: "content",
        dark: ["#9ce4da", "#ded0ff", "#81c8be"],
        light: ["#1c6961", "#645788", "#81c8be"]
    },
    {
        id: "catppuccin-latte",
        name: "Catppuccin Latte",
        seed: "#1e66f5",
        scheme: "fidelity",
        dark: ["#b3c5ff", "#ffb599", "#1e66f5"],
        light: ["#004ecb", "#9c3700", "#1e66f5"]
    },
    {
        id: "nord",
        name: "Nord",
        seed: "#88c0d0",
        scheme: "neutral",
        dark: ["#b9c9cf", "#b2cbd2", "#3a494e"],
        light: ["#516166", "#4b6269", "#d5e5eb"]
    },
    {
        id: "nord-frost",
        name: "Nord Frost",
        seed: "#5e81ac",
        scheme: "tonal",
        dark: ["#a1c9fd", "#d7bde4", "#1b4975"],
        light: ["#37618e", "#6b5778", "#d2e4ff"]
    },
    {
        id: "gruvbox",
        name: "Gruvbox",
        seed: "#d79921",
        scheme: "fidelity",
        dark: ["#feba43", "#97cbff", "#d79921"],
        light: ["#7f5700", "#00639c", "#d79921"]
    },
    {
        id: "gruvbox-material",
        name: "Gruvbox Material",
        seed: "#e78a4e",
        scheme: "tonal",
        dark: ["#ffb68b", "#ccc992", "#6f3811"],
        light: ["#8c4f27", "#626033", "#ffdbc8"]
    },
    {
        id: "rose-pine",
        name: "Rose Pine",
        seed: "#ebbcba",
        scheme: "tonal",
        dark: ["#ffb3b1", "#e3c28d", "#733333"],
        light: ["#904a49", "#745a2e", "#ffdad8"]
    },
    {
        id: "rose-pine-moon",
        name: "Rose Pine Moon",
        seed: "#ea9a97",
        scheme: "fidelity",
        dark: ["#ffb9b6", "#96d8bb", "#ea9a97"],
        light: ["#8c4c4a", "#286952", "#ea9a97"]
    },
    {
        id: "tokyo-night",
        name: "Tokyo Night",
        seed: "#7aa2f7",
        scheme: "vibrant",
        dark: ["#aec6ff", "#cdbef7", "#004397"],
        light: ["#0059c5", "#635789", "#d8e2ff"]
    },
    {
        id: "tokyo-storm",
        name: "Tokyo Storm",
        seed: "#2ac3de",
        scheme: "vibrant",
        dark: ["#00d9f9", "#a3caf4", "#004e5b"],
        light: ["#006878", "#3a6186", "#a6eeff"]
    },
    {
        id: "dracula",
        name: "Dracula",
        seed: "#bd93f9",
        scheme: "vibrant",
        dark: ["#d7baff", "#eab6e5", "#6100bd"],
        light: ["#8000f6", "#7a5079", "#eddcff"]
    },
    {
        id: "everforest",
        name: "Everforest",
        seed: "#83a568",
        scheme: "tonal",
        dark: ["#add28e", "#a0cfce", "#304f1a"],
        light: ["#47672f", "#386665", "#c8eea8"]
    },
    {
        id: "kanagawa",
        name: "Kanagawa",
        seed: "#7e9cd8",
        scheme: "content",
        dark: ["#acc7ff", "#efb3ef", "#7e9cd8"],
        light: ["#3f5e96", "#7e4c81", "#7e9cd8"]
    },
    {
        id: "kanagawa-dragon",
        name: "Kanagawa Dragon",
        seed: "#8ba4b0",
        scheme: "neutral",
        dark: ["#bac9d1", "#b4cad5", "#3b494f"],
        light: ["#526067", "#4c616b", "#d6e5ed"]
    },
    {
        id: "solarized",
        name: "Solarized",
        seed: "#268bd2",
        scheme: "fidelity",
        dark: ["#97cbff", "#ffb869", "#3897de"],
        light: ["#006098", "#855000", "#007abe"]
    },
    {
        id: "one-dark",
        name: "One Dark",
        seed: "#61afef",
        scheme: "tonal",
        dark: ["#9acbfa", "#d2bfe7", "#0b4a72"],
        light: ["#2e628c", "#67587a", "#cde5ff"]
    },
    {
        id: "ayu-mirage",
        name: "Ayu Mirage",
        seed: "#ffcc66",
        scheme: "content",
        dark: ["#ffeed3", "#e8f994", "#ffcc66"],
        light: ["#7b5900", "#57640f", "#ffcc66"]
    },
    {
        id: "monokai",
        name: "Monokai",
        seed: "#a6e22e",
        scheme: "fidelity",
        dark: ["#c2ff51", "#fae5ff", "#a6e22e"],
        light: ["#486800", "#755087", "#a6e22e"]
    },
    {
        id: "material-ocean",
        name: "Material Ocean",
        seed: "#3f51b5",
        scheme: "tonal",
        dark: ["#bac3ff", "#e6bad7", "#394379"],
        light: ["#515b92", "#77536d", "#dee0ff"]
    },
    {
        id: "horizon",
        name: "Horizon",
        seed: "#e95678",
        scheme: "fidelity",
        dark: ["#ffb2bd", "#5fdf7e", "#f25d7f"],
        light: ["#ac274c", "#006b2d", "#cd4163"]
    },
    {
        id: "oxocarbon",
        name: "Oxocarbon",
        seed: "#ee5396",
        scheme: "vibrant",
        dark: ["#ffb0ca", "#ffb3ad", "#8d004e"],
        light: ["#b90067", "#8b4d48", "#ffd9e3"]
    },
    {
        id: "flexoki",
        name: "Flexoki",
        seed: "#da702c",
        scheme: "content",
        dark: ["#ffb68e", "#c7ce46", "#de732f"],
        light: ["#984300", "#5c6000", "#bb5814"]
    },
    {
        id: "poimandres",
        name: "Poimandres",
        seed: "#5de4c7",
        scheme: "tonal",
        dark: ["#85d6c1", "#aacbe4", "#005143"],
        light: ["#086b5a", "#426278", "#a1f2dd"]
    },
    {
        id: "vesper",
        name: "Vesper",
        seed: "#ffc799",
        scheme: "neutral",
        dark: ["#dcc2ae", "#e3c0a5", "#564334"],
        light: ["#6f5a4a", "#745943", "#f9ddc9"]
    },
    {
        id: "nightfox",
        name: "Nightfox",
        seed: "#719cd6",
        scheme: "fidelity",
        dark: ["#a3c9ff", "#f2be61", "#719cd6"],
        light: ["#326096", "#7d5700", "#719cd6"]
    },
    {
        id: "decay",
        name: "Decay",
        seed: "#70a5eb",
        scheme: "content",
        dark: ["#a4c9ff", "#f2affc", "#70a5eb"],
        light: ["#2260a1", "#81488d", "#70a5eb"]
    },
    {
        id: "eldritch",
        name: "Eldritch",
        seed: "#37f499",
        scheme: "vibrant",
        dark: ["#00e389", "#8dd3cb", "#00522e"],
        light: ["#006d3f", "#1c6962", "#57ffa6"]
    },
    {
        id: "synthwave",
        name: "Synthwave",
        seed: "#ff7edb",
        scheme: "vibrant",
        dark: ["#ffade3", "#ffb2bf", "#860070"],
        light: ["#af0093", "#894c58", "#ffd8ee"]
    },
    {
        id: "cobalt",
        name: "Cobalt",
        seed: "#ffc600",
        scheme: "vibrant",
        dark: ["#f6bf00", "#ceca7e", "#594400"],
        light: ["#765a00", "#636121", "#ffdf96"]
    },
    {
        id: "palenight",
        name: "Palenight",
        seed: "#c792ea",
        scheme: "tonal",
        dark: ["#dfb8f6", "#f4b7ba", "#593a6e"],
        light: ["#725188", "#815154", "#f3daff"]
    }
]

function clamp01(value) {
    return Math.max(0, Math.min(1, value))
}

function validScheme(scheme) {
    return WALLPAPER_SCHEMES.indexOf(scheme) >= 0 ? scheme : "tonal"
}

function clampContrast(contrast) {
    var num = Number(contrast)
    if (!isFinite(num))
        return 0
    return Math.max(-1, Math.min(1, num))
}

// Synthetic 3-slice Material preview [primary, tertiary, primary_container]
// derived from a seed hex when matugen's schemes.json is absent.
function previewForSeed(seed, scheme, dark) {
    var hex = Color.normalizeHex(seed) || "#a8c7fa"
    var hsl = Color.hexToHsl(hex)
    var kind = validScheme(scheme)
    var isDark = dark === undefined ? true : Boolean(dark)

    var pSat = hsl.s
    var tHue = hsl.h + 45
    var tSat = hsl.s
    var cHue = hsl.h
    var cSat = hsl.s

    if (kind === "monochrome") {
        pSat = 0
        tSat = 0
        cSat = 0
    } else if (kind === "neutral") {
        pSat = Math.min(0.14, hsl.s * 0.25)
        tSat = Math.min(0.12, hsl.s * 0.22)
        cSat = Math.min(0.10, hsl.s * 0.20)
        tHue = hsl.h + 25
    } else if (kind === "vibrant") {
        pSat = Math.max(0.78, hsl.s)
        tSat = Math.max(0.75, hsl.s)
        cSat = Math.max(0.65, hsl.s * 0.85)
        tHue = hsl.h + 55
    } else if (kind === "rainbow") {
        pSat = Math.max(0.70, hsl.s)
        tSat = Math.max(0.75, hsl.s)
        cSat = Math.max(0.60, hsl.s * 0.80)
        tHue = hsl.h + 120
        cHue = hsl.h + 240
    } else if (kind === "fruit-salad") {
        pSat = Math.max(0.72, hsl.s)
        tSat = Math.max(0.75, hsl.s)
        cSat = Math.max(0.62, hsl.s * 0.82)
        tHue = hsl.h + 150
        cHue = hsl.h + 30
    } else if (kind === "expressive") {
        pSat = clamp01(Math.max(0.58, hsl.s * 0.92))
        tSat = clamp01(Math.max(0.64, hsl.s * 0.95))
        cSat = clamp01(Math.max(0.48, hsl.s * 0.78))
        tHue = hsl.h + 85
        cHue = hsl.h + 15
    } else if (kind === "content") {
        pSat = hsl.s
        tSat = clamp01(hsl.s * 0.88)
        cSat = clamp01(hsl.s * 0.75)
        tHue = hsl.h + 30
    } else if (kind === "fidelity") {
        pSat = hsl.s
        tSat = clamp01(hsl.s * 0.92)
        cSat = clamp01(hsl.s * 0.85)
        tHue = hsl.h + 18
    } else {
        // tonal / smart
        pSat = clamp01(Math.max(0.45, Math.min(0.80, hsl.s || 0.55)))
        tSat = clamp01(Math.max(0.40, Math.min(0.75, hsl.s * 0.85 || 0.50)))
        cSat = clamp01(Math.max(0.32, Math.min(0.65, hsl.s * 0.72 || 0.45)))
        tHue = hsl.h + 45
    }

    var pLight = isDark ? 0.76 : 0.42
    var tLight = isDark ? 0.74 : 0.44
    var cLight = isDark ? 0.28 : 0.86

    return [
        Color.hslToHex(hsl.h, clamp01(pSat), pLight),
        Color.hslToHex(tHue, clamp01(tSat), tLight),
        Color.hslToHex(cHue, clamp01(cSat), cLight)
    ]
}

function validTriplet(list) {
    return Array.isArray(list) && list.length === 3 &&
        Color.isHex(list[0]) && Color.isHex(list[1]) && Color.isHex(list[2])
}

function wallpaperPreviews(schemesDoc, paletteData, dark) {
    var isDark = dark === undefined ? true : Boolean(dark)
    var modeKey = isDark ? "dark" : "light"
    var seedFromPalette = (paletteData && (paletteData.source_color || paletteData.primary)) || "#a8c7fa"
    var doc = schemesDoc || ({})
    var out = []
    for (var i = 0; i < WALLPAPER_SCHEMES.length; i++) {
        var key = WALLPAPER_SCHEMES[i]
        var entry = doc[key]
        var colors = entry && validTriplet(entry[modeKey])
            ? [entry[modeKey][0], entry[modeKey][1], entry[modeKey][2]]
            : previewForSeed(seedFromPalette, key, isDark)
        out.push({ key: key, colors: colors })
    }
    return out
}

function cleanCustomEntry(entry) {
    if (!entry || typeof entry !== "object")
        return null
    var id = String(entry.id || "").trim()
    var name = String(entry.name || "").trim()
    if (id === "" || name === "")
        return null
    return {
        id: id,
        name: name,
        seed: Color.normalizeHex(entry.seed) || "#a8c7fa",
        scheme: validScheme(String(entry.scheme || "tonal")),
        contrast: clampContrast(entry.contrast)
    }
}

function decodeCustom(text) {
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
        var clean = cleanCustomEntry(document[i])
        if (clean)
            out.push(clean)
    }
    return out
}

function encodeCustom(list) {
    var source = Array.isArray(list) ? list : []
    var out = []
    for (var i = 0; i < source.length; i++) {
        var clean = cleanCustomEntry(source[i])
        if (clean)
            out.push(clean)
    }
    return JSON.stringify(out)
}

function addCustom(list, name, seed, scheme, contrast) {
    var base = Array.isArray(list) ? list : []
    var trimmed = String(name || "").trim()
    if (trimmed === "")
        return base
    var id = "custom-" + Date.now().toString(36)
    while (base.some(function (entry) { return entry.id === id }))
        id += "x"
    return base.concat([{
        id: id,
        name: trimmed,
        seed: Color.normalizeHex(seed) || "#a8c7fa",
        scheme: validScheme(String(scheme || "tonal")),
        contrast: clampContrast(contrast)
    }])
}

function updateCustom(list, id, name, seed, scheme, contrast) {
    var base = Array.isArray(list) ? list : []
    var trimmed = String(name || "").trim()
    if (trimmed === "")
        return base
    return base.map(function (entry) {
        if (entry.id !== id)
            return entry
        return {
            id: entry.id,
            name: trimmed,
            seed: Color.normalizeHex(seed) || "#a8c7fa",
            scheme: validScheme(String(scheme || "tonal")),
            contrast: clampContrast(contrast)
        }
    })
}

function removeCustom(list, id) {
    var base = Array.isArray(list) ? list : []
    return base.filter(function (entry) { return entry.id !== id })
}

function findPreset(id) {
    for (var i = 0; i < PRESET_THEMES.length; i++) {
        if (PRESET_THEMES[i].id === id)
            return PRESET_THEMES[i]
    }
    return null
}

function findCustom(list, id) {
    var base = Array.isArray(list) ? list : []
    for (var i = 0; i < base.length; i++) {
        if (base[i].id === id)
            return base[i]
    }
    return null
}

function activeSummary(prefs, customList, t) {
    var translate = typeof t === "function" ? t : function (key) { return key }
    var themeId = prefs && prefs.colorTheme ? String(prefs.colorTheme) : ""
    if (themeId !== "") {
        var preset = findPreset(themeId)
        if (preset) {
            return {
                kind: "theme",
                name: preset.name,
                source: translate("palette.scheme." + preset.scheme)
            }
        }
        var custom = findCustom(customList, themeId)
        if (custom) {
            return {
                kind: "custom",
                name: custom.name,
                source: translate("palette.scheme." + custom.scheme)
            }
        }
    }
    var schemeKey = prefs && prefs.colorScheme ? validScheme(String(prefs.colorScheme)) : "tonal"
    var manual = prefs && prefs.systemColor ? Color.normalizeHex(prefs.systemColor) : ""
    return {
        kind: "wallpaper",
        name: translate("palette.scheme." + schemeKey),
        source: manual !== "" ? translate("wallpaper.systemColor.custom") + " · " + manual : translate("palette.source")
    }
}
