.pragma library

var STYLES = ["month", "day", "week", "minimal"]
var COLORS = ["primary", "info", "warning", "error", "success"]

var FALLBACK_WEEKDAYS = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

function normalizeStyle(style) {
    if (style === "full")
        return "month"
    if (style === "compact")
        return "week"
    return STYLES.indexOf(style) >= 0 ? style : "month"
}

function firstDayIndex(pref) {
    return pref === "sunday" ? 0 : 1
}

function pad2(n) {
    return n < 10 ? "0" + n : "" + n
}

function dateKey(date) {
    var d = date instanceof Date ? date : new Date(date)
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function isoWeekNumber(date) {
    var src = date instanceof Date ? date : new Date(date)
    var d = new Date(Date.UTC(src.getFullYear(), src.getMonth(), src.getDate()))
    var dayNum = d.getUTCDay() || 7
    d.setUTCDate(d.getUTCDate() + 4 - dayNum)
    var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
    return Math.ceil((((d - yearStart) / 86400000) + 1) / 7)
}

function resolveFirstDay(firstDay) {
    if (firstDay === 0 || firstDay === "sunday")
        return 0
    return 1
}

function weekdayHeaders(localeName, firstDay) {
    var start = resolveFirstDay(firstDay)
    var locale = (typeof Qt !== "undefined" && Qt.locale) ? Qt.locale(localeName || "en") : null
    var out = []
    for (var i = 0; i < 7; i++) {
        var dow = (start + i) % 7
        var label = FALLBACK_WEEKDAYS[dow]
        if (locale) {
            // 2026-01-04 is a Sunday (dow === 0).
            var sample = new Date(2026, 0, 4 + dow)
            var raw = sample.toLocaleDateString(locale, "ddd").replace(/\./g, "").trim()
            if (raw.length >= 2)
                label = raw.charAt(0).toUpperCase() + raw.slice(1, 2).toLowerCase()
            else if (raw.length === 1)
                label = raw.toUpperCase()
        }
        out.push(label)
    }
    return out
}

function dayEntry(d, refYear, refMonth, todayKey) {
    var key = dateKey(d)
    return {
        year: d.getFullYear(),
        month: d.getMonth(),
        day: d.getDate(),
        key: key,
        inMonth: d.getFullYear() === refYear && d.getMonth() === refMonth,
        isToday: key === todayKey,
        weekNumber: isoWeekNumber(d)
    }
}

function monthGridDays(year, month, firstDay, todayDate) {
    var startDow = resolveFirstDay(firstDay)
    var todayKey = dateKey(todayDate || new Date())
    var firstOfMonth = new Date(year, month, 1)
    var lead = (firstOfMonth.getDay() - startDow + 7) % 7
    var days = []
    for (var i = 0; i < 42; i++) {
        var d = new Date(year, month, 1 - lead + i)
        days.push(dayEntry(d, year, month, todayKey))
    }
    return days
}

function weekStripDays(anchorDate, firstDay, todayDate) {
    var anchor = anchorDate instanceof Date ? anchorDate : new Date()
    var startDow = resolveFirstDay(firstDay)
    var todayKey = dateKey(todayDate || new Date())
    var offset = (anchor.getDay() - startDow + 7) % 7
    var days = []
    for (var i = 0; i < 7; i++) {
        var d = new Date(anchor.getFullYear(), anchor.getMonth(), anchor.getDate() - offset + i)
        days.push(dayEntry(d, anchor.getFullYear(), anchor.getMonth(), todayKey))
    }
    return days
}

function eventsByDate(events) {
    var map = {}
    if (!Array.isArray(events))
        return map
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        if (!ev || typeof ev.date !== "string" || !ev.date)
            continue
        if (!map[ev.date])
            map[ev.date] = []
        map[ev.date].push(ev)
    }
    return map
}

function eventsForDate(events, key) {
    if (!Array.isArray(events) || typeof key !== "string" || !key)
        return []
    var out = []
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        if (ev && ev.date === key)
            out.push(ev)
    }
    return out
}

function upcomingEvents(events, fromDate, limit) {
    if (!events || events.length === undefined)
        return []
    var floorKey = typeof fromDate === "string" ? fromDate : dateKey(fromDate || new Date())
    var maxCount = (typeof limit === "number" && limit >= 0) ? limit : 5
    var filtered = []
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        if (ev && typeof ev.date === "string" && ev.date >= floorKey)
            filtered.push(ev)
    }
    filtered.sort(function (a, b) {
        if (a.date !== b.date)
            return a.date < b.date ? -1 : 1
        var aAll = a.allDay === true ? 0 : 1
        var bAll = b.allDay === true ? 0 : 1
        if (aAll !== bAll)
            return aAll - bAll
        var at = a.startTime || ""
        var bt = b.startTime || ""
        if (at !== bt)
            return at < bt ? -1 : 1
        return (a.title || "") < (b.title || "") ? -1 : ((a.title || "") > (b.title || "") ? 1 : 0)
    })
    return filtered.slice(0, maxCount)
}

function sampleEvents(nowDate) {
    var base = nowDate instanceof Date ? nowDate : new Date()
    var d0 = new Date(base.getFullYear(), base.getMonth(), base.getDate())
    var d1 = new Date(base.getFullYear(), base.getMonth(), base.getDate() + 1)
    var d3 = new Date(base.getFullYear(), base.getMonth(), base.getDate() + 3)
    var k0 = dateKey(d0)
    var k1 = dateKey(d1)
    var k3 = dateKey(d3)
    return [
        {
            id: "sample-1",
            title: "Design Standup",
            date: k0,
            startTime: "09:30",
            endTime: "10:00",
            allDay: false,
            location: "Studio A",
            sourceId: "sample-work",
            sourceName: "Work",
            color: "primary"
        },
        {
            id: "sample-2",
            title: "Lunch with Alex",
            date: k0,
            startTime: "13:00",
            endTime: "14:00",
            allDay: false,
            location: "Bistro Central",
            sourceId: "sample-personal",
            sourceName: "Personal",
            color: "info"
        },
        {
            id: "sample-3",
            title: "Release Review",
            date: k1,
            startTime: "15:00",
            endTime: "16:00",
            allDay: false,
            location: "Online",
            sourceId: "sample-team",
            sourceName: "Team",
            color: "warning"
        },
        {
            id: "sample-4",
            title: "Weekend Hike",
            date: k3,
            startTime: "",
            endTime: "",
            allDay: true,
            location: "Ridge Trail",
            sourceId: "sample-outdoors",
            sourceName: "Outdoors",
            color: "success"
        }
    ]
}

function normalizeColor(color) {
    return COLORS.indexOf(color) >= 0 ? color : "primary"
}

function parseSources(text) {
    if (typeof text !== "string" || !text.trim())
        return []
    var parsed
    try {
        parsed = JSON.parse(text)
    } catch (error) {
        return []
    }
    if (!Array.isArray(parsed))
        return []
    var out = []
    for (var i = 0; i < parsed.length; i++) {
        var entry = parsed[i]
        if (!entry || typeof entry !== "object" || Array.isArray(entry))
            continue
        var url = typeof entry.url === "string" ? entry.url.trim() : ""
        if (!url)
            continue
        var id = typeof entry.id === "string" && entry.id.trim() ? entry.id.trim() : ("src-" + i)
        var name = typeof entry.name === "string" && entry.name.trim() ? entry.name.trim() : url
        out.push({
            id: id,
            name: name,
            url: url,
            color: normalizeColor(entry.color),
            enabled: entry.enabled !== false
        })
    }
    return out
}

function serializeSources(list) {
    return JSON.stringify(Array.isArray(list) ? list : [])
}

function slugify(value) {
    var clean = String(value || "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "")
    return clean.slice(0, 24) || "calendar"
}

function addSource(text, name, url, color) {
    var list = parseSources(text)
    var cleanUrl = typeof url === "string" ? url.trim() : ""
    if (!cleanUrl)
        return serializeSources(list)
    var cleanName = (typeof name === "string" ? name.trim() : "") || cleanUrl
    var baseId = slugify(cleanName) + "-" + Date.now()
    var id = baseId
    var taken = {}
    for (var i = 0; i < list.length; i++)
        taken[list[i].id] = true
    var suffix = 1
    while (taken[id]) {
        id = baseId + "-" + suffix
        suffix++
    }
    list.push({
        id: id,
        name: cleanName,
        url: cleanUrl,
        color: normalizeColor(color),
        enabled: true
    })
    return serializeSources(list)
}

function toggleSource(text, id) {
    var list = parseSources(text)
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id) {
            list[i].enabled = !list[i].enabled
            break
        }
    }
    return serializeSources(list)
}

function removeSource(text, id) {
    var list = parseSources(text)
    var out = []
    for (var i = 0; i < list.length; i++) {
        if (list[i].id !== id)
            out.push(list[i])
    }
    return serializeSources(out)
}
