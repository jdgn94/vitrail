// The weather element's plain logic: what the button shows, the WMO code to
// condition glyph mapping, the hourly and daily slices of the popup, and the
// city/interval preferences. The formatting helpers are the dashboard's own
// (bar/dashboard/dashboard.js), so the bar and the desktop widget cannot drift.
.pragma library
.import "../dashboard/dashboard.js" as Dash

// Open-Meteo's WMO codes, in the groups the icons distinguish.
var ICONS = {
    0: "sunny",
    1: "partly_cloudy_day",
    2: "partly_cloudy_day",
    3: "cloud",
    45: "foggy",
    48: "foggy",
    51: "rainy",
    53: "rainy",
    55: "rainy",
    56: "rainy",
    57: "rainy",
    61: "rainy",
    63: "rainy",
    65: "rainy",
    66: "rainy",
    67: "rainy",
    71: "weather_snowy",
    73: "weather_snowy",
    75: "weather_snowy",
    77: "weather_snowy",
    80: "rainy",
    81: "rainy",
    82: "rainy",
    85: "weather_snowy",
    86: "weather_snowy",
    95: "thunderstorm",
    96: "thunderstorm",
    99: "thunderstorm"
}
var DEFAULT_ICON = "partly_cloudy_day"
var DAYS_SHOWN = 5
// The refresh interval (`weatherInterval`), in whole minutes.
var INTERVAL_MIN = 5
var INTERVAL_MAX = 720
var INTERVAL_DEFAULT = 15
var MINUTE = 60000

function current(snapshot) {
    var now = (snapshot || ({})).current
    return now && typeof now === "object" ? now : ({})
}

function units(snapshot) {
    var table = (snapshot || ({})).units
    return {
        temperature: table && table.temperature ? table.temperature : "°",
        humidity: table && table.humidity ? table.humidity : "%",
        wind: table && table.wind ? table.wind : ""
    }
}

// A snapshot the button can draw: a number right now, not a stale word.
function ready(snapshot) {
    var value = current(snapshot).temperature
    return typeof value === "number" && isFinite(value)
}

function iconOf(code) {
    var icon = ICONS[Number(code)]
    return icon === undefined ? DEFAULT_ICON : icon
}

// The dashboard's own mapping, shared rather than copied.
function condition(strings, code, fallback) {
    return Dash.condition(strings, code, fallback)
}

function weekday(iso, language) {
    return Dash.weekday(iso, language)
}

function hours(snapshot) {
    var list = (snapshot || ({})).hourly
    return Array.isArray(list) ? list : []
}

function days(snapshot, count) {
    var list = (snapshot || ({})).daily
    if (!Array.isArray(list))
        return []
    return list.slice(0, count || DAYS_SHOWN)
}

function today(snapshot) {
    var list = days(snapshot, 1)
    return list.length > 0 ? list[0] : ({})
}

// "2026-11-04T15:00" -> "15:00"; anything else has no hour to name.
function hourLabel(iso) {
    var text = String(iso || "")
    if (text.indexOf("T") < 0)
        return ""
    var clock = text.split("T").pop().slice(0, 5)
    return /^\d{2}:\d{2}$/.test(clock) ? clock : ""
}

function highLow(snapshot) {
    var first = today(snapshot)
    return {
        high: first.high === undefined ? null : first.high,
        low: first.low === undefined ? null : first.low
    }
}

// The wind line, or "" when the answer has no wind (the row then leaves).
function wind(snapshot) {
    var value = current(snapshot).wind
    if (value === null || value === undefined || value === "" || !isFinite(Number(value)))
        return ""
    var unit = units(snapshot).wind
    return Math.round(Number(value)) + (unit === "" ? "" : " " + unit)
}

// The configured cities, one JSON array of names. An empty or broken value
// follows the city of the snapshot, which is the module's own default.
function cities(text, currentCity) {
    var list = []
    try {
        list = JSON.parse(String(text || "[]"))
    } catch (error) {
        list = []
    }
    var out = []
    if (Array.isArray(list)) {
        for (var i = 0; i < list.length; i++) {
            var name = typeof list[i] === "string" ? list[i].trim() : ""
            if (name !== "" && out.indexOf(name) < 0)
                out.push(name)
        }
    }
    var now = String(currentCity || "").trim()
    if (out.length === 0 && now !== "")
        out.push(now)
    else if (now !== "" && out.indexOf(now) < 0)
        out.unshift(now)
    return out
}

function withCities(names) {
    var out = []
    for (var i = 0; i < (names || []).length; i++) {
        var name = typeof names[i] === "string" ? names[i].trim() : ""
        if (name !== "" && out.indexOf(name) < 0)
            out.push(name)
    }
    return JSON.stringify(out)
}

// The city switcher's options: the snapshot's city first (the live one), then
// every configured city, each once.
function cityOptions(text, currentCity) {
    return cities(text, currentCity).map(function (name) {
        return { key: name, label: name }
    })
}

// The geocoder the settings search asks (Open-Meteo, the module's own service).
var GEOCODE_URL = "https://geocoding-api.open-meteo.com/v1/search"

// The suggestion request for what the user typed. The search only runs after
// the typing stops (the settings block debounces it).
function searchUrl(query, count, language) {
    return GEOCODE_URL
        + "?name=" + encodeURIComponent(String(query || "").trim())
        + "&count=" + (count || 6)
        + "&language=" + (language || "en")
        + "&format=json"
}

// The geocoder's answer as suggestion rows: { key, label, name }. The label
// names the region and country so two cities with one name stay apart; the
// stored city is the plain name the module geocodes. A broken answer has no
// suggestions.
function places(text) {
    var data = null
    try {
        data = JSON.parse(String(text || ""))
    } catch (error) {
        return []
    }
    var results = data && Array.isArray(data.results) ? data.results : []
    var out = []
    for (var i = 0; i < results.length; i++) {
        var row = results[i] || ({})
        var name = String(row.name || "").trim()
        if (name === "")
            continue
        var admin = String(row.admin1 || "").trim()
        var country = String(row.country || "").trim()
        var parts = [name]
        if (admin !== "" && admin !== name && parts.indexOf(admin) < 0)
            parts.push(admin)
        if (country !== "" && country !== name && parts.indexOf(country) < 0)
            parts.push(country)
        var label = parts.join(", ")
        var seen = false
        for (var j = 0; j < out.length; j++) {
            if (out[j].label === label)
                seen = true
        }
        if (!seen)
            out.push({ key: label, label: label, name: name })
    }
    return out
}

function intervalMinutes(value) {
    var number = Math.round(Number(value))
    if (!isFinite(number))
        return INTERVAL_DEFAULT
    return Math.max(INTERVAL_MIN, Math.min(INTERVAL_MAX, number))
}

// What BarSnapshot polls with.
function intervalMs(value) {
    return intervalMinutes(value) * MINUTE
}

function parseClockMinutes(text) {
    var m = /^(\d{1,2}):(\d{2})$/.exec(String(text || "").trim())
    if (!m)
        return -1
    var h = Number(m[1])
    var min = Number(m[2])
    if (h < 0 || h > 23 || min < 0 || min > 59)
        return -1
    return h * 60 + min
}

function isNight(snapshot, now) {
    var d = now instanceof Date && !isNaN(now.getTime()) ? now : new Date()
    var minutes = d.getHours() * 60 + d.getMinutes()
    var first = today(snapshot)
    var sun = (snapshot && snapshot.sun && typeof snapshot.sun === "object") ? snapshot.sun : ({})
    var sunriseText = first.sunrise !== undefined ? first.sunrise : sun.sunrise
    var sunsetText = first.sunset !== undefined ? first.sunset : sun.sunset
    var rise = parseClockMinutes(sunriseText)
    var set = parseClockMinutes(sunsetText)
    if (rise >= 0 && set >= 0 && rise < set)
        return minutes < rise || minutes >= set
    var hour = d.getHours()
    return hour < 6 || hour >= 20
}

function backdropMood(code, night) {
    var n = Number(code)
    if (n === 0 || n === 1)
        return night ? "clearNight" : "clearDay"
    if (n === 2 || n === 3 || n === 45 || n === 48)
        return "cloudy"
    if ((n >= 51 && n <= 67) || (n >= 80 && n <= 82))
        return "rain"
    if ((n >= 71 && n <= 77) || n === 85 || n === 86)
        return "snow"
    if (n >= 95 && n <= 99)
        return "storm"
    return night ? "clearNight" : "cloudy"
}

function iconFor(code, night) {
    var n = Number(code)
    if (night && (n === 0 || n === 1))
        return "bedtime"
    return iconOf(code)
}

function pad2(n) {
    return n < 10 ? "0" + n : String(n)
}

function isoDateStr(d) {
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function sampleSnapshot(now) {
    var base = now instanceof Date && !isNaN(now.getTime()) ? now : new Date()
    var hourTemps = [22, 23, 21, 19, 17, 16]
    var hourCodes = [2, 0, 1, 2, 3, 1]
    var hourly = []
    for (var i = 0; i < 6; i++) {
        var hd = new Date(base.getFullYear(), base.getMonth(), base.getDate(), base.getHours() + 1 + i, 0, 0, 0)
        hourly.push({
            time: isoDateStr(hd) + "T" + pad2(hd.getHours()) + ":00",
            temperature: hourTemps[i],
            code: hourCodes[i]
        })
    }
    var dailySpecs = [
        { high: 24, low: 14, code: 2, condition: "Partly cloudy" },
        { high: 25, low: 15, code: 0, condition: "Clear sky" },
        { high: 21, low: 13, code: 3, condition: "Overcast" },
        { high: 19, low: 12, code: 61, condition: "Light rain" },
        { high: 22, low: 13, code: 1, condition: "Mainly clear" }
    ]
    var daily = []
    for (var j = 0; j < dailySpecs.length; j++) {
        var dd = new Date(base.getFullYear(), base.getMonth(), base.getDate() + j, 12, 0, 0, 0)
        daily.push({
            date: isoDateStr(dd),
            high: dailySpecs[j].high,
            low: dailySpecs[j].low,
            code: dailySpecs[j].code,
            condition: dailySpecs[j].condition,
            sunrise: "07:15",
            sunset: "19:45"
        })
    }
    return {
        location: { name: "Madrid" },
        current: { temperature: 22, humidity: 48, wind: 12, code: 2, condition: "Partly cloudy" },
        units: { temperature: "°C", humidity: "%", wind: "km/h" },
        hourly: hourly,
        daily: daily,
        sun: { sunrise: "07:15", sunset: "19:45" }
    }
}
