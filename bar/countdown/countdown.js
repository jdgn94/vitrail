.pragma library

var MAX_EVENTS = 8
var EVENT_ICONS = ["flag", "flight", "star", "calendar_month", "auto_awesome", "timer", "favorite", "schedule"]
var FALLBACK_MONTHS = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
]
var FALLBACK_WEEKDAYS = ["S", "M", "T", "W", "T", "F", "S"]
var SPANISH_WEEKDAYS = ["D", "L", "M", "X", "J", "V", "S"]

function pad2(n) {
    return n < 10 ? "0" + n : String(n)
}

function validDate(date) {
    return date instanceof Date && !isNaN(date.getTime()) ? date : new Date()
}

function isoDate(date) {
    var d = validDate(date)
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function parseTargetParts(str) {
    if (typeof str !== "string")
        return null
    var s = str.trim()
    var match = /^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2}))?$/.exec(s)
    if (!match)
        return null
    var y = parseInt(match[1], 10)
    var m = parseInt(match[2], 10)
    var d = parseInt(match[3], 10)
    if (!isFinite(y) || !isFinite(m) || !isFinite(d) || m < 1 || m > 12 || d < 1 || d > 31)
        return null
    var check = new Date(y, m - 1, d, 12, 0, 0, 0)
    if (check.getFullYear() !== y || check.getMonth() !== m - 1 || check.getDate() !== d)
        return null
    var hasTime = match[4] !== undefined
    var hh = hasTime ? parseInt(match[4], 10) : 0
    var mm = hasTime ? parseInt(match[5], 10) : 0
    if (hasTime && (!isFinite(hh) || !isFinite(mm) || hh < 0 || hh > 23 || mm < 0 || mm > 59))
        return null
    return { y: y, m: m, d: d, hh: hh, mm: mm, hasTime: hasTime, normalized: s }
}

function isValidTarget(str) {
    return parseTargetParts(str) !== null
}

function isFutureDate(iso, now) {
    var parts = parseTargetParts(iso)
    if (!parts || parts.hasTime)
        return false
    return parts.normalized > isoDate(validDate(now))
}

function isFutureTarget(target, now) {
    var parts = parseTargetParts(target)
    if (!parts)
        return false
    return parts.normalized.slice(0, 10) > isoDate(validDate(now))
}

function shiftIso(iso, deltaDays) {
    var parts = parseTargetParts(iso)
    if (!parts || parts.hasTime)
        return ""
    var delta = Number(deltaDays) || 0
    var local = new Date(parts.y, parts.m - 1, parts.d + delta, 12, 0, 0, 0)
    return isoDate(local)
}

function parseTargetMs(target) {
    var parts = parseTargetParts(target)
    if (!parts)
        return NaN
    return new Date(parts.y, parts.m - 1, parts.d, parts.hh, parts.mm, 0, 0).getTime()
}

function slugify(title, taken) {
    var base = String(title || "").trim().toLowerCase()
        .replace(/[^a-z0-9]+/g, "-")
        .replace(/^-+|-+$/g, "")
    if (base === "")
        base = "event"
    if (!taken[base])
        return base
    var n = 2
    while (taken[base + "-" + n])
        n++
    return base + "-" + n
}

function sanitizeEvent(item, taken) {
    if (!item || typeof item !== "object" || Array.isArray(item))
        return null
    var title = typeof item.title === "string" ? item.title.trim() : ""
    if (title === "")
        return null
    var targetParts = parseTargetParts(item.target)
    if (!targetParts)
        return null
    var id = typeof item.id === "string" ? item.id.trim() : ""
    if (id === "" || taken[id])
        id = slugify(id !== "" ? id : title, taken)
    taken[id] = true
    var createdParts = parseTargetParts(item.created)
    var icon = typeof item.icon === "string" && EVENT_ICONS.indexOf(item.icon) >= 0 ? item.icon : "flag"
    return {
        id: id,
        title: title,
        target: targetParts.normalized,
        created: createdParts ? createdParts.normalized : "",
        icon: icon,
        alarm: item.alarm !== false,
        notified: item.notified === true
    }
}

function parseEvents(raw) {
    var arr = null
    if (Array.isArray(raw)) {
        arr = raw
    } else if (typeof raw === "string") {
        var trimmed = raw.trim()
        if (trimmed === "")
            return []
        try {
            var parsed = JSON.parse(trimmed)
            if (!Array.isArray(parsed))
                return []
            arr = parsed
        } catch (e) {
            return []
        }
    } else {
        return []
    }
    var out = []
    var taken = {}
    for (var i = 0; i < arr.length && out.length < MAX_EVENTS; i++) {
        var clean = sanitizeEvent(arr[i], taken)
        if (clean)
            out.push(clean)
    }
    return out
}

function sampleEvents(now) {
    var today = isoDate(validDate(now))
    return [
        {
            id: "sample-launch",
            titleKey: "countdown.sample.launch",
            title: "",
            target: shiftIso(today, 14),
            created: shiftIso(today, -26),
            icon: "auto_awesome"
        },
        {
            id: "sample-trip",
            titleKey: "countdown.sample.trip",
            title: "",
            target: shiftIso(today, 3),
            created: shiftIso(today, -17),
            icon: "flight"
        },
        {
            id: "sample-goal",
            titleKey: "countdown.sample.goal",
            title: "",
            target: shiftIso(today, 45),
            created: shiftIso(today, -15),
            icon: "flag"
        }
    ]
}

function eventTitle(ev, t) {
    if (!ev)
        return ""
    if (typeof ev.title === "string" && ev.title.trim() !== "")
        return ev.title
    if (typeof ev.titleKey === "string" && ev.titleKey !== "") {
        var tr = typeof t === "function" ? t : function (k) { return k }
        return tr(ev.titleKey)
    }
    return ""
}

function remaining(event, now) {
    var targetMs = parseTargetMs(event ? event.target : "")
    var nowMs = now instanceof Date && !isNaN(now.getTime()) ? now.getTime() : Date.now()
    var diff = targetMs - nowMs
    var expired = !isFinite(diff) || diff <= 0
    var remMs = expired ? 0 : diff
    var days = Math.floor(remMs / 86400000)
    var hours = Math.floor((remMs % 86400000) / 3600000)
    var minutes = Math.floor((remMs % 3600000) / 60000)
    var createdMs = parseTargetMs(event ? event.created : "")
    var progress = 0
    if (isFinite(createdMs) && isFinite(targetMs) && createdMs < targetMs)
        progress = Math.max(0, Math.min(1, (nowMs - createdMs) / (targetMs - createdMs)))
    else
        progress = expired ? 1 : 0
    return {
        expired: expired,
        days: days,
        hours: hours,
        minutes: minutes,
        progress: progress,
        targetMs: targetMs
    }
}

function sortedEvents(events, now) {
    if (!Array.isArray(events))
        return []
    var upcoming = []
    var expired = []
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        if (!ev)
            continue
        var rem = remaining(ev, now)
        if (rem.expired)
            expired.push({ ev: ev, ms: isFinite(rem.targetMs) ? rem.targetMs : -Infinity })
        else
            upcoming.push({ ev: ev, ms: rem.targetMs })
    }
    upcoming.sort(function (a, b) { return a.ms - b.ms })
    expired.sort(function (a, b) { return b.ms - a.ms })
    var out = []
    for (var j = 0; j < upcoming.length; j++)
        out.push(upcoming[j].ev)
    for (var k = 0; k < expired.length; k++)
        out.push(expired[k].ev)
    return out
}

function formatPrimary(rem, showHours, t) {
    var tr = typeof t === "function" ? t : function (k) { return k }
    if (!rem || rem.expired)
        return tr("countdown.reached")
    if (rem.days > 0)
        return showHours && rem.hours > 0 ? (rem.days + "d " + rem.hours + "h") : (rem.days + "d")
    if (rem.hours > 0)
        return rem.hours + "h " + rem.minutes + "m"
    return Math.max(1, rem.minutes) + "m"
}

function formatCompact(rem, t) {
    var tr = typeof t === "function" ? t : function (k) { return k }
    if (!rem || rem.expired)
        return tr("countdown.reached")
    if (rem.days > 0)
        return rem.days + "d"
    if (rem.hours > 0)
        return rem.hours + "h"
    return Math.max(1, rem.minutes) + "m"
}

function formatTargetDate(target, language) {
    var parts = parseTargetParts(target)
    if (!parts)
        return String(target || "").slice(0, 10)
    var dt = new Date(parts.y, parts.m - 1, parts.d, parts.hh, parts.mm, 0, 0)
    var lang = String(language || "en").trim() || "en"
    if (typeof Qt !== "undefined" && Qt.locale) {
        var pat = lang.indexOf("en") === 0 ? "MMM d, yyyy" : "d MMM yyyy"
        var qStr = dt.toLocaleDateString(Qt.locale(lang), pat)
        if (qStr && String(qStr).trim() !== "")
            return String(qStr).trim()
    }
    try {
        var jsStr = dt.toLocaleDateString(lang, { month: "short", day: "numeric", year: "numeric" })
        if (jsStr && String(jsStr).trim() !== "")
            return String(jsStr).trim()
    } catch (e) {
    }
    return parts.normalized.slice(0, 10)
}

function cloneList(list) {
    var out = []
    if (!Array.isArray(list))
        return out
    var taken = {}
    for (var i = 0; i < list.length && out.length < MAX_EVENTS; i++) {
        var clean = sanitizeEvent(list[i], taken)
        if (clean)
            out.push(clean)
    }
    return out
}

function addEvent(list, title, target, icon, now, alarm, requireFuture) {
    var out = cloneList(list)
    var cleanTitle = String(title || "").trim()
    var targetParts = parseTargetParts(target)
    if (cleanTitle === "" || !targetParts || out.length >= MAX_EVENTS)
        return out
    if (requireFuture === true && !isFutureTarget(target, now))
        return out
    var taken = {}
    for (var i = 0; i < out.length; i++)
        taken[out[i].id] = true
    var chosenIcon = EVENT_ICONS.indexOf(icon) >= 0 ? icon : "flag"
    out.push({
        id: slugify(cleanTitle, taken),
        title: cleanTitle,
        target: targetParts.normalized,
        created: isoDate(validDate(now)),
        icon: chosenIcon,
        alarm: alarm !== false,
        notified: false
    })
    return out
}

function dueEvents(events, now) {
    if (!Array.isArray(events))
        return []
    var out = []
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        if (!ev || ev.notified === true)
            continue
        if (remaining(ev, now).expired)
            out.push(ev)
    }
    return out
}

function markNotified(events, ids) {
    if (!Array.isArray(events))
        return []
    var lookup = {}
    if (Array.isArray(ids)) {
        for (var i = 0; i < ids.length; i++)
            lookup[String(ids[i])] = true
    }
    var out = []
    for (var j = 0; j < events.length; j++) {
        var ev = events[j]
        if (!ev)
            continue
        var copy = {}
        for (var k in ev) {
            if (Object.prototype.hasOwnProperty.call(ev, k))
                copy[k] = ev[k]
        }
        if (lookup[String(ev.id)])
            copy.notified = true
        out.push(copy)
    }
    return out
}

function resolveFirstDay(firstDay) {
    return (firstDay === 0 || firstDay === "sunday") ? 0 : 1
}

function monthGrid(year, monthIndex, todayIso, firstDay) {
    var startDow = resolveFirstDay(firstDay)
    var today = (typeof todayIso === "string" && /^\d{4}-\d{2}-\d{2}$/.test(todayIso))
                ? todayIso
                : isoDate(new Date())
    var firstOfMonth = new Date(year, monthIndex, 1, 12, 0, 0, 0)
    var lead = (firstOfMonth.getDay() - startDow + 7) % 7
    var cells = []
    for (var i = 0; i < 42; i++) {
        var d = new Date(year, monthIndex, 1 - lead + i, 12, 0, 0, 0)
        var iso = isoDate(d)
        var isToday = iso === today
        var isPast = iso <= today
        cells.push({
            iso: iso,
            day: d.getDate(),
            inMonth: d.getFullYear() === year && d.getMonth() === monthIndex,
            isToday: isToday,
            isPast: isPast,
            selectable: iso > today
        })
    }
    return cells
}

function canGoPrevMonth(year, monthIndex, now) {
    var ref = validDate(now)
    var curY = ref.getFullYear()
    var curM = ref.getMonth()
    return year > curY || (year === curY && monthIndex > curM)
}

function monthTitle(year, monthIndex, language) {
    var dt = new Date(year, monthIndex, 1, 12, 0, 0, 0)
    var lang = String(language || "en").trim() || "en"
    if (typeof Qt !== "undefined" && Qt.locale) {
        var qStr = dt.toLocaleDateString(Qt.locale(lang), "MMMM yyyy")
        if (qStr && String(qStr).trim() !== "") {
            var trimmed = String(qStr).trim()
            return trimmed.charAt(0).toUpperCase() + trimmed.slice(1)
        }
    }
    try {
        var jsStr = dt.toLocaleDateString(lang, { month: "long", year: "numeric" })
        if (jsStr && String(jsStr).trim() !== "")
            return String(jsStr).charAt(0).toUpperCase() + String(jsStr).slice(1)
    } catch (e) {
    }
    var mIdx = ((monthIndex % 12) + 12) % 12
    return FALLBACK_MONTHS[mIdx] + " " + year
}

function weekdayHeaders(firstDay, language) {
    var startDow = resolveFirstDay(firstDay)
    var lang = String(language || "en").trim().toLowerCase()
    var locale = (typeof Qt !== "undefined" && Qt.locale) ? Qt.locale(lang || "en") : null
    var out = []
    for (var i = 0; i < 7; i++) {
        var dow = (startDow + i) % 7
        var label = lang.indexOf("es") === 0 ? SPANISH_WEEKDAYS[dow] : FALLBACK_WEEKDAYS[dow]
        if (lang.indexOf("es") !== 0 && locale) {
            // 2026-01-04 is a Sunday (dow === 0).
            var sample = new Date(2026, 0, 4 + dow, 12, 0, 0, 0)
            var raw = sample.toLocaleDateString(locale, "ddd").replace(/\./g, "").trim()
            if (raw.length >= 1)
                label = raw.charAt(0).toUpperCase()
        }
        out.push(label)
    }
    return out
}

function removeEvent(list, id) {
    var arr = cloneList(list)
    var out = []
    for (var i = 0; i < arr.length; i++) {
        if (arr[i].id !== id)
            out.push(arr[i])
    }
    return out
}

function serializeEvents(list) {
    return JSON.stringify(cloneList(list))
}
