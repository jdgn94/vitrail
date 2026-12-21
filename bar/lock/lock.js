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

function resolveWidgets(surface, layoutText, desktopLayoutText, monitorName, syncMonitors, syncDesktop) {
    if (surface === "lockscreen") {
        if (syncDesktop === true)
            return Layouts.copyDesktopToLockscreen(desktopLayoutText, monitorName, syncMonitors !== false)
        return Layouts.effective(layoutText, monitorName, null, "lockscreen", syncMonitors !== false).widgets
    }
    if (surface === "aod")
        return Layouts.effective(layoutText, monitorName, null, "aod", syncMonitors !== false).widgets
    return []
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
        copy.masked = !!(privacy && (w.id === "notes" || Layouts.isImageId(w.id) || w.id === "media"))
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
