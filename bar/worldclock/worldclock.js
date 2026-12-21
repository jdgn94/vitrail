.pragma library

var MAX_CITIES = 6

var CATALOG = [
    { tz: "America/New_York", label: "New York", fallbackOffset: -300 },
    { tz: "America/Los_Angeles", label: "Los Angeles", fallbackOffset: -480 },
    { tz: "America/Chicago", label: "Chicago", fallbackOffset: -360 },
    { tz: "America/Mexico_City", label: "Mexico City", fallbackOffset: -360 },
    { tz: "America/Bogota", label: "Bogota", fallbackOffset: -300 },
    { tz: "America/Caracas", label: "Caracas", fallbackOffset: -240 },
    { tz: "America/Santiago", label: "Santiago", fallbackOffset: -240 },
    { tz: "America/Argentina/Buenos_Aires", label: "Buenos Aires", fallbackOffset: -180 },
    { tz: "America/Sao_Paulo", label: "Sao Paulo", fallbackOffset: -180 },
    { tz: "America/Toronto", label: "Toronto", fallbackOffset: -300 },
    { tz: "Europe/London", label: "London", fallbackOffset: 0 },
    { tz: "Europe/Madrid", label: "Madrid", fallbackOffset: 60 },
    { tz: "Europe/Paris", label: "Paris", fallbackOffset: 60 },
    { tz: "Europe/Berlin", label: "Berlin", fallbackOffset: 60 },
    { tz: "Europe/Rome", label: "Rome", fallbackOffset: 60 },
    { tz: "Europe/Lisbon", label: "Lisbon", fallbackOffset: 0 },
    { tz: "Europe/Athens", label: "Athens", fallbackOffset: 120 },
    { tz: "Europe/Istanbul", label: "Istanbul", fallbackOffset: 180 },
    { tz: "Africa/Cairo", label: "Cairo", fallbackOffset: 120 },
    { tz: "Africa/Johannesburg", label: "Johannesburg", fallbackOffset: 120 },
    { tz: "Asia/Dubai", label: "Dubai", fallbackOffset: 240 },
    { tz: "Asia/Kolkata", label: "Kolkata", fallbackOffset: 330 },
    { tz: "Asia/Bangkok", label: "Bangkok", fallbackOffset: 420 },
    { tz: "Asia/Singapore", label: "Singapore", fallbackOffset: 480 },
    { tz: "Asia/Shanghai", label: "Shanghai", fallbackOffset: 480 },
    { tz: "Asia/Seoul", label: "Seoul", fallbackOffset: 540 },
    { tz: "Asia/Tokyo", label: "Tokyo", fallbackOffset: 540 },
    { tz: "Australia/Sydney", label: "Sydney", fallbackOffset: 600 },
    { tz: "Pacific/Auckland", label: "Auckland", fallbackOffset: 720 },
    { tz: "UTC", label: "UTC", fallbackOffset: 0 }
]

var DEFAULT_CITIES = [
    { tz: "America/New_York", label: "New York" },
    { tz: "Europe/London", label: "London" },
    { tz: "Asia/Tokyo", label: "Tokyo" }
]

function pad2(n) {
    return n < 10 ? "0" + n : String(n)
}

function validDate(date) {
    return date instanceof Date && !isNaN(date.getTime()) ? date : new Date()
}

function fallbackLabel(tz) {
    var parts = String(tz || "").split("/")
    var last = parts.length > 0 ? parts[parts.length - 1] : ""
    return last.replace(/_/g, " ").trim() || String(tz || "")
}

function cloneDefaultCities() {
    return DEFAULT_CITIES.map(function (c) {
        return { tz: c.tz, label: c.label }
    })
}

function catalogEntry(tz) {
    var key = typeof tz === "string" ? tz.trim() : ""
    if (key === "")
        return null
    for (var i = 0; i < CATALOG.length; i++) {
        if (CATALOG[i].tz === key)
            return CATALOG[i]
    }
    return null
}

function sanitizeList(list) {
    if (!Array.isArray(list))
        return []
    var out = []
    var seen = {}
    for (var i = 0; i < list.length && out.length < MAX_CITIES; i++) {
        var item = list[i]
        if (!item || typeof item !== "object" || Array.isArray(item))
            continue
        var tz = typeof item.tz === "string" ? item.tz.trim() : ""
        if (tz === "" || seen[tz])
            continue
        seen[tz] = true
        var rawLabel = typeof item.label === "string" ? item.label.trim() : ""
        var label = rawLabel !== "" ? rawLabel : fallbackLabel(tz)
        out.push({ tz: tz, label: label })
    }
    return out
}

function parseCities(raw) {
    if (typeof raw !== "string" || raw.trim() === "")
        return cloneDefaultCities()
    var parsed
    try {
        parsed = JSON.parse(raw)
    } catch (e) {
        return cloneDefaultCities()
    }
    if (!Array.isArray(parsed))
        return cloneDefaultCities()
    if (parsed.length === 0)
        return []
    return sanitizeList(parsed)
}

function offsetOf(tz, zoneOffsets) {
    var key = typeof tz === "string" ? tz.trim() : ""
    if (key !== "" && zoneOffsets && typeof zoneOffsets === "object"
            && typeof zoneOffsets[key] === "number" && isFinite(zoneOffsets[key])) {
        return zoneOffsets[key]
    }
    var entry = catalogEntry(key)
    return entry ? entry.fallbackOffset : 0
}

function cityTime(now, offsetMinutes) {
    var d = validDate(now)
    var off = typeof offsetMinutes === "number" && isFinite(offsetMinutes) ? offsetMinutes : 0
    var shifted = new Date(d.getTime() + off * 60000)
    var hours = shifted.getUTCHours()
    var minutes = shifted.getUTCMinutes()
    var seconds = shifted.getUTCSeconds()
    var isDay = hours >= 6 && hours < 18
    var icon = isDay ? "sunny" : "bedtime"

    var cityDayUtc = Date.UTC(shifted.getUTCFullYear(), shifted.getUTCMonth(), shifted.getUTCDate())
    var localDayUtc = Date.UTC(d.getFullYear(), d.getMonth(), d.getDate())
    var diffDays = Math.round((cityDayUtc - localDayUtc) / 86400000)
    var dayDelta = diffDays < 0 ? -1 : (diffDays > 0 ? 1 : 0)

    var localOffset = -d.getTimezoneOffset()
    var diffMinutes = Math.round(off - localOffset)

    return {
        hours: hours,
        minutes: minutes,
        seconds: seconds,
        isDay: isDay,
        icon: icon,
        dayDelta: dayDelta,
        diffMinutes: diffMinutes
    }
}

function formatTime(ct, clockFormat, showAmPm, showSeconds) {
    if (!ct)
        return ""
    var h = Number(ct.hours) || 0
    var m = Number(ct.minutes) || 0
    var s = Number(ct.seconds) || 0
    var mm = pad2(m)
    var ss = showSeconds ? (":" + pad2(s)) : ""
    if (clockFormat === "12h") {
        var amPm = showAmPm !== false ? (h >= 12 ? " PM" : " AM") : ""
        var h12 = h % 12
        if (h12 === 0)
            h12 = 12
        return h12 + ":" + mm + ss + amPm
    }
    return pad2(h) + ":" + mm + ss
}

function formatDiff(diffMinutes, t) {
    var tr = typeof t === "function" ? t : function (k) { return k }
    var diff = Math.round(Number(diffMinutes) || 0)
    if (diff === 0)
        return tr("worldclock.sameTime")
    var sign = diff > 0 ? "+" : "-"
    var abs = Math.abs(diff)
    var h = Math.floor(abs / 60)
    var m = abs % 60
    if (h === 0)
        return sign + m + "m"
    if (m === 0)
        return sign + h + "h"
    return sign + h + "h " + m + "m"
}

function formatDayDelta(dayDelta, t) {
    var tr = typeof t === "function" ? t : function (k) { return k }
    if (dayDelta < 0)
        return tr("worldclock.yesterday")
    if (dayDelta > 0)
        return tr("worldclock.tomorrow")
    return tr("worldclock.today")
}

function filterCatalog(query, existingCities) {
    var q = typeof query === "string" ? query.trim().toLowerCase() : ""
    var existing = {}
    if (Array.isArray(existingCities)) {
        for (var i = 0; i < existingCities.length; i++) {
            if (existingCities[i] && typeof existingCities[i].tz === "string")
                existing[existingCities[i].tz] = true
        }
    }
    var out = []
    for (var j = 0; j < CATALOG.length; j++) {
        var entry = CATALOG[j]
        if (existing[entry.tz])
            continue
        if (q === ""
                || entry.label.toLowerCase().indexOf(q) >= 0
                || entry.tz.toLowerCase().indexOf(q) >= 0) {
            out.push(entry)
        }
    }
    return out
}

function addCity(list, tz, label) {
    var out = sanitizeList(list)
    var cleanTz = typeof tz === "string" ? tz.trim() : ""
    if (cleanTz === "" || out.length >= MAX_CITIES)
        return out
    for (var i = 0; i < out.length; i++) {
        if (out[i].tz === cleanTz)
            return out
    }
    var cleanLabel = typeof label === "string" ? label.trim() : ""
    if (cleanLabel === "") {
        var cat = catalogEntry(cleanTz)
        cleanLabel = cat ? cat.label : fallbackLabel(cleanTz)
    }
    out.push({ tz: cleanTz, label: cleanLabel })
    return out
}

function removeCity(list, tz) {
    var cleanTz = typeof tz === "string" ? tz.trim() : ""
    var out = sanitizeList(list)
    return out.filter(function (c) { return c.tz !== cleanTz })
}

function serializeCities(list) {
    return JSON.stringify(sanitizeList(list))
}
