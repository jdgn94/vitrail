// Player labels and geometry: pure, tested in tests/qml/tst_media.qml.
.pragma library

// 3:07, or 1:02:03 when it runs past an hour. Negative or unknown is 0:00.
function clock(seconds) {
    var total = Math.max(0, Math.floor(Number(seconds) || 0))
    var hours = Math.floor(total / 3600)
    var minutes = Math.floor((total % 3600) / 60)
    var rest = total % 60
    var tail = (rest < 10 ? "0" : "") + rest
    if (hours > 0)
        return hours + ":" + (minutes < 10 ? "0" : "") + minutes + ":" + tail
    return minutes + ":" + tail
}

// Browsers publish their MPRIS titles HTML-escaped: `&quot;`, `&amp;` and the
// numeric forms come back as the characters they mean.
function decode(text) {
    return String(text || "")
        .replace(/&quot;/g, '"')
        .replace(/&apos;/g, "'")
        .replace(/&#39;/g, "'")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&amp;/g, "&")
        .replace(/&#(\d+);/g, function (match, code) { return String.fromCharCode(Number(code)) })
}

// "Title — Artist", falling back to whichever exists, then to the player name.
function label(metadata, identity) {
    // Quickshell hands the raw MPRIS map, whose keys carry their namespace;
    // plain objects are accepted too, for the tests and other callers.
    var title = metadata ? String(metadata.title || metadata["xesam:title"] || "") : ""
    var artist = metadata ? String(metadata.artist || metadata["xesam:artist"] || "") : ""
    title = decode(title)
    artist = decode(artist)
    if (title && artist)
        return title + " — " + artist
    if (title)
        return title
    if (artist)
        return artist
    return identity ? String(identity) : ""
}

// The glyph of the button for the current state.
function glyph(playing) {
    return playing ? "pause" : "play_arrow"
}

function isPlaying(state) {
    return state === 1 || state === "playing"
}

// Where one mark of the disc's ring is in its bounce, 0..1: each mark is
// offset by the golden ratio from the one before.
function beat(phase, index) {
    return Math.abs(Math.sin(Math.PI * ((Number(phase) || 0) + (index * 0.618034) % 1)))
}

// A mark's length: `dot` (a round dot) when the ring is at rest, growing to
// `longest` at the top of its bounce as `energy` (0 paused .. 1 playing) rises.
function markLength(beatValue, energy, dot, longest) {
    return dot + (longest - dot) * beatValue * energy
}

// Its opacity: `idle` at rest, `low`..1 following the bounce while playing.
function markOpacity(beatValue, energy, idle, low) {
    return idle + (low + (1 - low) * beatValue - idle) * energy
}

var ART_STYLES = ["disc", "cassette", "cover", "backdrop", "minimal"]
var SLIDER_STYLES = ["wave", "bar", "bars", "dots", "glow", "oneui"]
var IDLE_MODES = ["show", "compact", "hide"]
var BAR_STYLES = ["icon", "pill", "controls", "nowbar"]
var BAR_SCROLL_ACTIONS = ["volume", "track", "none"]

function normalizeChoice(value, allowed, fallback) {
    var normalized = String(value || "").trim().toLowerCase()
    return allowed.indexOf(normalized) >= 0 ? normalized : fallback
}

function normalizeArtStyle(style) {
    return normalizeChoice(style, ART_STYLES, "disc")
}

function normalizeSliderStyle(style) {
    return normalizeChoice(style, SLIDER_STYLES, "wave")
}

function normalizeIdleMode(mode) {
    return normalizeChoice(mode, IDLE_MODES, "show")
}

function normalizeBarStyle(style) {
    return normalizeChoice(style, BAR_STYLES, "icon")
}

function trackTitle(metadata, identity) {
    var raw = metadata ? String(metadata.title || metadata["xesam:title"] || "") : ""
    var title = decode(raw).trim()
    if (title !== "")
        return title
    return identity ? String(identity) : ""
}

function trackArtist(metadata) {
    if (!metadata)
        return ""
    var raw = metadata.artist !== undefined ? metadata.artist : metadata["xesam:artist"]
    if (Array.isArray(raw))
        raw = raw.join(", ")
    return decode(raw || "").trim()
}

function waveformHeights(seed, count) {
    var total = Math.max(0, Math.floor(Number(count) || 0))
    if (total === 0)
        return []
    var text = String(seed || "vitrail")
    var hash = 2166136261
    for (var i = 0; i < text.length; i++) {
        hash ^= text.charCodeAt(i)
        hash = (hash * 16777619) >>> 0
    }
    var out = []
    var state = (hash ^ 0x9e3779b9) >>> 0
    for (var j = 0; j < total; j++) {
        state = (1664525 * state + 1013904223) >>> 0
        var n = (state >>> 16) / 65535
        var envelope = 0.55 + 0.45 * Math.sin((j / Math.max(1, total - 1)) * Math.PI)
        var phrase = 0.72 + 0.28 * Math.sin(j * 0.85 + (hash % 17))
        var h = 0.22 + 0.78 * (n * 0.55 + envelope * phrase * 0.45)
        out.push(Math.round(Math.max(0.22, Math.min(1.0, h)) * 1000) / 1000)
    }
    return out
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v))
}

function rgbToHsl(r, g, b) {
    var max = Math.max(r, g, b)
    var min = Math.min(r, g, b)
    var h = 0
    var s = 0
    var l = (max + min) / 2
    if (max !== min) {
        var d = max - min
        s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
        if (max === r)
            h = (g - b) / d + (g < b ? 6 : 0)
        else if (max === g)
            h = (b - r) / d + 2
        else
            h = (r - g) / d + 4
        h /= 6
    }
    return { h: h, s: s, l: l }
}

function hueToRgb(p, q, t) {
    if (t < 0) t += 1
    if (t > 1) t -= 1
    if (t < 1 / 6) return p + (q - p) * 6 * t
    if (t < 1 / 2) return q
    if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6
    return p
}

function hslToRgb(h, s, l) {
    var r, g, b
    if (s === 0) {
        r = g = b = l
    } else {
        var q = l < 0.5 ? l * (1 + s) : l + s - l * s
        var p = 2 * l - q
        r = hueToRgb(p, q, h + 1 / 3)
        g = hueToRgb(p, q, h)
        b = hueToRgb(p, q, h - 1 / 3)
    }
    return { r: r, g: g, b: b }
}

function hexByte(v) {
    var n = Math.round(clamp(v, 0, 1) * 255)
    var s = n.toString(16)
    return s.length < 2 ? "0" + s : s
}

function rgbToHex(rgb) {
    return "#" + hexByte(rgb.r) + hexByte(rgb.g) + hexByte(rgb.b)
}

function linearChannel(c) {
    return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4)
}

function relativeLuminance(rgb) {
    return 0.2126 * linearChannel(rgb.r) + 0.7152 * linearChannel(rgb.g) + 0.0722 * linearChannel(rgb.b)
}

function extractAccentFromPixels(rgba, isDark) {
    var dark = isDark === undefined ? true : !!isDark
    var len = rgba && rgba.length ? Math.floor(rgba.length / 4) * 4 : 0
    if (len < 4)
        return { valid: false }

    var sumR = 0, sumG = 0, sumB = 0, sumA = 0
    var bins = []
    for (var bIdx = 0; bIdx < 12; bIdx++)
        bins.push({ w: 0, r: 0, g: 0, b: 0 })

    for (var i = 0; i < len; i += 4) {
        var a = rgba[i + 3]
        if (a < 20)
            continue
        var alpha = a / 255
        var r = rgba[i] / 255
        var g = rgba[i + 1] / 255
        var bl = rgba[i + 2] / 255
        sumR += r * alpha
        sumG += g * alpha
        sumB += bl * alpha
        sumA += alpha

        var hsl = rgbToHsl(r, g, bl)
        if (hsl.s > 0.12 && hsl.l > 0.08 && hsl.l < 0.92) {
            var w = alpha * (0.15 + hsl.s * hsl.s * 2.5)
            var bin = Math.floor(hsl.h * 12) % 12
            bins[bin].w += w
            bins[bin].r += r * w
            bins[bin].g += g * w
            bins[bin].b += bl * w
        }
    }

    if (sumA <= 0)
        return { valid: false }

    var bestBin = -1
    var bestWeight = 0
    for (var k = 0; k < 12; k++) {
        if (bins[k].w > bestWeight) {
            bestWeight = bins[k].w
            bestBin = k
        }
    }

    var baseR, baseG, baseB
    if (bestBin >= 0 && bestWeight > 0) {
        var totalW = 0, accR = 0, accG = 0, accB = 0
        var neighbors = [bestBin, (bestBin + 11) % 12, (bestBin + 1) % 12]
        for (var nIdx = 0; nIdx < neighbors.length; nIdx++) {
            var nb = bins[neighbors[nIdx]]
            var factor = nIdx === 0 ? 1.0 : 0.35
            totalW += nb.w * factor
            accR += nb.r * factor
            accG += nb.g * factor
            accB += nb.b * factor
        }
        baseR = accR / totalW
        baseG = accG / totalW
        baseB = accB / totalW
    } else {
        baseR = sumR / sumA
        baseG = sumG / sumA
        baseB = sumB / sumA
    }

    var baseHsl = rgbToHsl(baseR, baseG, baseB)
    var isGray = baseHsl.s < 0.08
    var accentS = isGray ? 0.08 : clamp(Math.max(baseHsl.s, 0.52), 0.52, 0.88)
    var accentL = isGray ? (dark ? 0.74 : 0.38)
                         : (dark ? clamp(baseHsl.l, 0.68, 0.78) : clamp(baseHsl.l, 0.34, 0.46))
    var accentRgb = hslToRgb(baseHsl.h, accentS, accentL)
    var secondaryRgb = hslToRgb(baseHsl.h, isGray ? 0.06 : accentS * 0.85, dark ? 0.58 : 0.48)
    var surfaceRgb = hslToRgb(baseHsl.h, isGray ? 0.05 : Math.min(accentS, 0.42), dark ? 0.14 : 0.92)
    var accentFg = relativeLuminance(accentRgb) > 0.22 ? "#111114" : "#ffffff"

    return {
        valid: true,
        accent: rgbToHex(accentRgb),
        accentForeground: accentFg,
        surface: rgbToHex(surfaceRgb),
        secondary: rgbToHex(secondaryRgb)
    }
}

function findPlayerWindowAddress(toplevels, desktopEntry, identity) {
    var list = Array.isArray(toplevels) ? toplevels
             : (toplevels && Array.isArray(toplevels.values) ? toplevels.values : [])
    if (list.length === 0)
        return ""

    var entry = String(desktopEntry || "").trim().toLowerCase().replace(/\.desktop$/, "")
    var entryShort = entry.indexOf(".") >= 0 ? entry.split(".").pop() : entry
    var id = String(identity || "").trim().toLowerCase()

    var exactMatch = ""
    var partialMatch = ""

    for (var i = 0; i < list.length; i++) {
        var item = list[i]
        if (!item)
            continue
        var ipc = item.lastIpcObject || {}
        var addr = String(item.address || ipc.address || "")
        if (addr === "")
            continue
        var cls = String(item.class || ipc.class || "").toLowerCase()
        var initCls = String(item.initialClass || ipc.initialClass || "").toLowerCase()
        var title = String(item.title || ipc.title || "").toLowerCase()

        if (entry !== "" && (cls === entry || initCls === entry || cls === entryShort || initCls === entryShort))
            return addr
        if (id !== "" && (cls === id || initCls === id))
            exactMatch = exactMatch || addr
        if (!partialMatch) {
            if (entry !== "" && (cls.indexOf(entry) >= 0 || initCls.indexOf(entry) >= 0 || cls.indexOf(entryShort) >= 0 || title.indexOf(entryShort) >= 0))
                partialMatch = addr
            else if (id !== "" && (cls.indexOf(id) >= 0 || initCls.indexOf(id) >= 0 || title.indexOf(id) >= 0 || id.indexOf(cls) >= 0 && cls !== ""))
                partialMatch = addr
        }
    }
    return exactMatch || partialMatch
}

function equalizerHeight(phase, index, playing) {
    if (!playing)
        return 0.25
    var p = Number(phase) || 0
    var idx = Number(index) || 0
    var wave = 0.5 + 0.5 * Math.sin(p * Math.PI * 2 + idx * 1.7)
    return Math.round((0.25 + 0.75 * wave) * 1000) / 1000
}

function samplePlayer() {
    var art = 'data:image/svg+xml;utf8,'
        + '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">'
        + '<defs>'
        + '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">'
        + '<stop offset="0" stop-color="%231d2b64"/>'
        + '<stop offset="0.5" stop-color="%237b2cbf"/>'
        + '<stop offset="1" stop-color="%23f72585"/>'
        + '</linearGradient>'
        + '<linearGradient id="glow" x1="0" y1="1" x2="1" y2="0">'
        + '<stop offset="0" stop-color="%234cc9f0" stop-opacity="0.75"/>'
        + '<stop offset="1" stop-color="%23ffd166" stop-opacity="0.55"/>'
        + '</linearGradient>'
        + '</defs>'
        + '<rect width="128" height="128" fill="url(%23bg)"/>'
        + '<circle cx="88" cy="40" r="34" fill="url(%23glow)"/>'
        + '<circle cx="38" cy="84" r="26" fill="%234361ee" fill-opacity="0.55"/>'
        + '<path d="M0 92 Q 32 68 64 90 T 128 84 L 128 128 L 0 128 Z" fill="%2310002b" fill-opacity="0.45"/>'
        + '<path d="M0 108 Q 40 88 80 106 T 128 98 L 128 128 L 0 128 Z" fill="%234cc9f0" fill-opacity="0.35"/>'
        + '<circle cx="64" cy="64" r="46" fill="none" stroke="%23ffffff" stroke-opacity="0.28" stroke-width="2"/>'
        + '</svg>'
    return {
        title: "Midnight Stained Glass",
        artist: "Vitrail Ensemble",
        identity: "Vitrail Music",
        desktopEntry: "vitrail-music",
        metadata: {
            title: "Midnight Stained Glass",
            artist: "Vitrail Ensemble"
        },
        playbackState: 1,
        position: 94,
        length: 228,
        shuffle: false,
        loopState: 0,
        trackArtUrl: art
    }
}
