.pragma library
.import "../layouts.js" as Layouts

var AOD_OFFSETS = [
    { x: 0, y: 0 },
    { x: 6, y: -4 },
    { x: 10, y: 2 },
    { x: 8, y: 8 },
    { x: 2, y: 12 },
    { x: -6, y: 10 },
    { x: -12, y: 4 },
    { x: -10, y: -4 },
    { x: -6, y: -10 },
    { x: 0, y: -12 },
    { x: 6, y: -8 },
    { x: 12, y: -2 }
]

function resolveWallpaper(syncWallpaper, lockWallpaper, desktopWallpaper) {
    if (syncWallpaper !== false || String(lockWallpaper || "").trim() === "")
        return String(desktopWallpaper || "")
    return String(lockWallpaper || "")
}

function ensureUnlockWidget(widgets) {
    var list = Array.isArray(widgets) ? widgets.slice() : []
    for (var i = 0; i < list.length; i++) {
        if (list[i] && list[i].id === "unlock")
            return list
    }
    list.push(Layouts.defaultUnlockWidget())
    return list
}

function resolveWidgets(surface, layoutText, monitorName, syncMonitors) {
    if (surface === "lockscreen")
        return ensureUnlockWidget(Layouts.effective(layoutText, monitorName, null, "lockscreen", syncMonitors !== false).widgets)
    if (surface === "aod")
        return Layouts.effective(layoutText, monitorName, null, "aod", syncMonitors !== false).widgets.filter(function (w) {
            return w && w.id !== "unlock"
        })
    return []
}

// Unified Lockscreen ↔ AOD widget transition list keyed by widget id.
// Entries with both `lock` and `aod` animate smoothly between positions;
// single-surface entries fade/scale in and out.
function mergeTransitionWidgets(lockWidgets, aodWidgets) {
    var out = []
    var byId = {}
    var lockList = Array.isArray(lockWidgets) ? lockWidgets : []
    var aodList = Array.isArray(aodWidgets) ? aodWidgets : []
    for (var i = 0; i < lockList.length; i++) {
        var lw = lockList[i]
        if (!lw || !lw.id || lw.id === "unlock")
            continue
        var entry = { id: lw.id, lock: lw, aod: null }
        byId[lw.id] = entry
        out.push(entry)
    }
    for (var j = 0; j < aodList.length; j++) {
        var aw = aodList[j]
        if (!aw || !aw.id || aw.id === "unlock")
            continue
        if (byId[aw.id]) {
            byId[aw.id].aod = aw
        } else {
            var entry2 = { id: aw.id, lock: null, aod: aw }
            byId[aw.id] = entry2
            out.push(entry2)
        }
    }
    return out
}

function hasPlacedClock(widgets) {
    if (!Array.isArray(widgets))
        return false
    for (var i = 0; i < widgets.length; i++) {
        if (widgets[i] && widgets[i].id === "clock")
            return true
    }
    return false
}

function filterPrivacyWidgets(widgets, privacy) {
    if (!Array.isArray(widgets))
        return []
    var out = []
    for (var i = 0; i < widgets.length; i++) {
        var w = widgets[i]
        if (!w)
            continue
        var copy = {}
        for (var key in w) {
            if (Object.prototype.hasOwnProperty.call(w, key))
                copy[key] = w[key]
        }
        copy.masked = !!(privacy && (w.id === "notes" || Layouts.isImageId(w.id) || w.id === "media" || w.id === "glance" || w.id === "lockNotifications"))
        out.push(copy)
    }
    return out
}

function clampNumber(value, minVal, maxVal, fallback) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return fallback
    var num = Number(value)
    if (!isFinite(num))
        return fallback
    return Math.max(minVal, Math.min(maxVal, num))
}

function blurStrength(blurLevel) {
    return clampNumber(blurLevel, 0, 12, 0) / 12
}

function clampDim(dimLevel) {
    return clampNumber(dimLevel, 0, 0.85, 0.3)
}

function clampBrightness(value) {
    return clampNumber(value, 0.2, 1.0, 0.7)
}

function aodShiftOffset(tick) {
    var n = Number(tick)
    var index = isFinite(n) ? Math.abs(Math.floor(n)) % AOD_OFFSETS.length : 0
    var entry = AOD_OFFSETS[index]
    return { x: entry.x, y: entry.y }
}

function formatError(pamResult, pamMessage, t) {
    if (pamMessage !== null && pamMessage !== undefined && String(pamMessage).trim() !== "")
        return String(pamMessage)
    var translate = typeof t === "function" ? t : function (key) { return key }
    if (pamResult === "maxTries")
        return translate("lock.error.maxTries")
    if (pamResult === "error")
        return translate("lock.error.pam")
    return translate("lock.error.failed")
}

function transferDirection(fromScreen, toScreen) {
    if (!fromScreen || !toScreen)
        return { x: 0, y: 0 }
    var fx = (Number(fromScreen.x) || 0) + (Number(fromScreen.width) || 0) / 2
    var fy = (Number(fromScreen.y) || 0) + (Number(fromScreen.height) || 0) / 2
    var tx = (Number(toScreen.x) || 0) + (Number(toScreen.width) || 0) / 2
    var ty = (Number(toScreen.y) || 0) + (Number(toScreen.height) || 0) / 2
    var dx = tx - fx
    var dy = ty - fy
    if (Math.abs(dx) >= Math.abs(dy) && Math.abs(dx) > 1)
        return { x: dx > 0 ? 1 : -1, y: 0 }
    if (Math.abs(dy) > 1)
        return { x: 0, y: dy > 0 ? 1 : -1 }
    return { x: 0, y: 0 }
}

var LOCK_TIMEOUTS = [60, 120, 300, 600, 900, 1800, 3600]
var AOD_TIMEOUTS = [5, 10, 15, 30, 60, 120]
var DISPLAY_OFF_TIMEOUTS = [60, 120, 300, 600, 900, 1800, 3600]
var SCREENSAVER_TIMEOUTS = [30, 60, 120, 300, 600, 900, 1800]
var IDLE_POWER_TIMEOUTS = [600, 900, 1800, 2700, 3600, 7200, 10800]

var CARD_STYLES = ["glass", "compact", "transparent", "spotlight", "bento", "bordered"]
var AVATAR_SHAPES = ["circle", "rounded", "cookie", "clover", "hexagon"]
var AVATAR_SIZES = ["sm", "md", "lg"]
var AVATAR_LAYOUTS = ["top", "left", "right"]

function normalizeEnum(value, allowed, fallback) {
    var key = String(value || "").trim()
    return allowed.indexOf(key) >= 0 ? key : fallback
}

function normalizeCardStyle(value) {
    return normalizeEnum(value, CARD_STYLES, "glass")
}

function normalizeAvatarShape(value) {
    return normalizeEnum(value, AVATAR_SHAPES, "circle")
}

function normalizeAvatarSize(value) {
    return normalizeEnum(value, AVATAR_SIZES, "md")
}

function normalizeAvatarLayout(value) {
    return normalizeEnum(value, AVATAR_LAYOUTS, "top")
}

function avatarPixelSize(sizeKey) {
    var key = normalizeAvatarSize(sizeKey)
    if (key === "sm")
        return 48
    if (key === "lg")
        return 92
    return 68
}

function avatarShapeKey(shape) {
    var key = normalizeAvatarShape(shape)
    if (key === "rounded")
        return ""
    if (key === "cookie")
        return "cookie9"
    if (key === "clover")
        return "clover4"
    if (key === "hexagon")
        return "gem"
    return "circle"
}

function avatarUrl(customPath, systemPath) {
    var raw = String(customPath || "").trim()
    if (raw === "")
        raw = String(systemPath || "").trim()
    if (raw === "")
        return ""
    if (/^(file|https?|qrc|image|data):\/\//i.test(raw))
        return raw
    var encoded = raw.split("/").map(function (part) {
        return encodeURIComponent(part)
    }).join("/")
    return encoded.charAt(0) === "/" ? "file://" + encoded : "file:///" + encoded
}

function cardMetrics(styleKey) {
    var key = normalizeCardStyle(styleKey)
    if (key === "compact") {
        return { key: key, width: 416, pad: 12, radiusScale: 2.0, pill: true, fillScale: 1.0, borderWidth: 1, borderRole: "outline", borderAlpha: 0.22, bento: false, glow: false }
    }
    if (key === "transparent") {
        return { key: key, width: 376, pad: 8, radiusScale: 1.0, pill: false, fillScale: 0.0, borderWidth: 0, borderRole: "outline", borderAlpha: 0.0, bento: false, glow: false }
    }
    if (key === "spotlight") {
        return { key: key, width: 396, pad: 24, radiusScale: 1.8, pill: false, fillScale: 1.0, borderWidth: 1, borderRole: "primary", borderAlpha: 0.42, bento: false, glow: true }
    }
    if (key === "bento") {
        return { key: key, width: 404, pad: 16, radiusScale: 1.7, pill: false, fillScale: 1.0, borderWidth: 1, borderRole: "outline", borderAlpha: 0.24, bento: true, glow: false }
    }
    if (key === "bordered") {
        return { key: key, width: 388, pad: 22, radiusScale: 1.4, pill: false, fillScale: 1.0, borderWidth: 2, borderRole: "primary", borderAlpha: 0.85, bento: false, glow: false }
    }
    return { key: "glass", width: 376, pad: 22, radiusScale: 1.4, pill: false, fillScale: 1.0, borderWidth: 1, borderRole: "foreground", borderAlpha: 0.16, bento: false, glow: false }
}

function formatPresetDuration(seconds, t) {
    var s = Math.max(0, Math.round(Number(seconds) || 0))
    if (s < 60)
        return s + " s"
    if (s % 3600 === 0)
        return (s / 3600) + " h"
    return Math.round(s / 60) + " min"
}

function timerOptions(values) {
    if (!Array.isArray(values))
        return []
    return values.map(function (s) {
        return { key: String(s), label: formatPresetDuration(s) }
    })
}

function nearestPresetKey(value, values) {
    if (!Array.isArray(values) || values.length === 0)
        return ""
    var target = Number(value)
    if (!isFinite(target))
        return String(values[0])
    var best = values[0]
    var bestDiff = Math.abs(target - best)
    for (var i = 1; i < values.length; i++) {
        var diff = Math.abs(target - values[i])
        if (diff < bestDiff) {
            best = values[i]
            bestDiff = diff
        }
    }
    return String(best)
}

function idlePowerCommand(action) {
    if (action === "suspend")
        return ["systemctl", "suspend"]
    if (action === "hibernate")
        return ["systemctl", "hibernate"]
    if (action === "poweroff")
        return ["systemctl", "poweroff"]
    return []
}
