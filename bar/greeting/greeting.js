.pragma library

var MAX_HABITS = 8
var MAX_HISTORY_DAYS = 30
var HABIT_ICONS = ["water_drop", "bolt", "timer", "lightbulb", "favorite", "star", "coffee", "task_alt"]

var DEFAULT_HABITS = [
    { id: "hydrate", labelKey: "greeting.habit.hydrate", label: "", icon: "water_drop", done: [] },
    { id: "focus", labelKey: "greeting.habit.focus", label: "", icon: "timer", done: [] },
    { id: "move", labelKey: "greeting.habit.move", label: "", icon: "bolt", done: [] },
    { id: "read", labelKey: "greeting.habit.read", label: "", icon: "lightbulb", done: [] }
]

var WEEKDAY_FALLBACK = ["S", "M", "T", "W", "T", "F", "S"]

function pad2(n) {
    return n < 10 ? "0" + n : String(n)
}

function validDate(date) {
    return date instanceof Date && !isNaN(date.getTime()) ? date : new Date()
}

function isValidIso(iso) {
    return typeof iso === "string" && /^\d{4}-\d{2}-\d{2}$/.test(iso)
}

function parseIsoParts(iso) {
    if (!isValidIso(iso))
        return null
    var parts = iso.split("-")
    var y = parseInt(parts[0], 10)
    var m = parseInt(parts[1], 10)
    var d = parseInt(parts[2], 10)
    if (!isFinite(y) || !isFinite(m) || !isFinite(d) || m < 1 || m > 12 || d < 1 || d > 31)
        return null
    return { y: y, m: m, d: d }
}

function isoDate(date) {
    var d = validDate(date)
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function shiftIso(iso, deltaDays) {
    var parts = parseIsoParts(iso)
    if (!parts)
        return ""
    var delta = Number(deltaDays) || 0
    var local = new Date(parts.y, parts.m - 1, parts.d + delta, 12, 0, 0)
    return isoDate(local)
}

function timePeriod(date) {
    var h = validDate(date).getHours()
    if (h >= 5 && h <= 11)
        return "morning"
    if (h >= 12 && h <= 17)
        return "afternoon"
    if (h >= 18 && h <= 20)
        return "evening"
    return "night"
}

function periodIcon(date) {
    var period = timePeriod(date)
    if (period === "morning")
        return "sunny"
    if (period === "afternoon")
        return "light_mode"
    if (period === "evening")
        return "partly_cloudy_day"
    return "bedtime"
}

function formatUserName(raw) {
    var trimmed = String(raw || "").trim()
    if (trimmed === "")
        return ""
    var first = trimmed.split(/[\s_.-]+/)[0] || ""
    if (first === "")
        return ""
    return first.charAt(0).toUpperCase() + first.slice(1).toLowerCase()
}

function greetingText(date, displayName, userName, t) {
    var tr = typeof t === "function" ? t : function (k) { return k }
    var name = String(displayName || "").trim() || String(userName || "").trim()
    var base = tr("greeting." + timePeriod(date))
    if (name !== "")
        return tr("greeting.withName").replace("%1", base).replace("%2", name)
    return base
}

function cloneHabit(item) {
    return {
        id: String(item.id || ""),
        labelKey: typeof item.labelKey === "string" ? item.labelKey : "",
        label: typeof item.label === "string" ? item.label : "",
        icon: HABIT_ICONS.indexOf(item.icon) >= 0 ? item.icon : "task_alt",
        done: Array.isArray(item.done) ? item.done.slice() : []
    }
}

function cloneDefaults() {
    var out = []
    for (var i = 0; i < DEFAULT_HABITS.length; i++)
        out.push(cloneHabit(DEFAULT_HABITS[i]))
    return out
}

function sanitizeDone(done) {
    if (!Array.isArray(done))
        return []
    var seen = {}
    var out = []
    for (var i = 0; i < done.length; i++) {
        var iso = typeof done[i] === "string" ? done[i].trim() : ""
        if (isValidIso(iso) && !seen[iso]) {
            seen[iso] = true
            out.push(iso)
        }
    }
    out.sort()
    return out
}

function sanitizeHabit(item) {
    if (!item || typeof item !== "object" || Array.isArray(item))
        return null
    var id = typeof item.id === "string" ? item.id.trim() : ""
    if (id === "")
        return null
    var label = typeof item.label === "string" ? item.label.trim() : ""
    var labelKey = typeof item.labelKey === "string" ? item.labelKey.trim() : ""
    var icon = typeof item.icon === "string" && HABIT_ICONS.indexOf(item.icon) >= 0 ? item.icon : "task_alt"
    return {
        id: id,
        labelKey: labelKey,
        label: label,
        icon: icon,
        done: sanitizeDone(item.done)
    }
}

function parseHabits(raw) {
    var arr = null
    if (Array.isArray(raw)) {
        arr = raw
    } else if (typeof raw === "string") {
        var trimmed = raw.trim()
        if (trimmed === "")
            return cloneDefaults()
        try {
            var parsed = JSON.parse(trimmed)
            if (!Array.isArray(parsed))
                return cloneDefaults()
            arr = parsed
        } catch (e) {
            return cloneDefaults()
        }
    } else {
        return cloneDefaults()
    }

    var out = []
    var seenIds = {}
    for (var i = 0; i < arr.length && out.length < MAX_HABITS; i++) {
        var clean = sanitizeHabit(arr[i])
        if (!clean || seenIds[clean.id])
            continue
        seenIds[clean.id] = true
        out.push(clean)
    }
    return out
}

function sampleHabits(todayIso) {
    var today = isValidIso(todayIso) ? todayIso : isoDate(new Date())
    return [
        {
            id: "hydrate",
            labelKey: "greeting.habit.hydrate",
            label: "",
            icon: "water_drop",
            done: [shiftIso(today, -6), shiftIso(today, -4), shiftIso(today, -2), shiftIso(today, -1), today]
        },
        {
            id: "focus",
            labelKey: "greeting.habit.focus",
            label: "",
            icon: "timer",
            done: [shiftIso(today, -5), shiftIso(today, -3), shiftIso(today, -1), today]
        },
        {
            id: "move",
            labelKey: "greeting.habit.move",
            label: "",
            icon: "bolt",
            done: [shiftIso(today, -5), shiftIso(today, -2), shiftIso(today, -1)]
        }
    ]
}

function habitLabel(habit, t) {
    if (!habit)
        return ""
    if (typeof habit.label === "string" && habit.label.trim() !== "")
        return habit.label
    if (typeof habit.labelKey === "string" && habit.labelKey !== "") {
        var tr = typeof t === "function" ? t : function (k) { return k }
        return tr(habit.labelKey)
    }
    return ""
}

function isDoneOn(habit, iso) {
    return !!(habit && Array.isArray(habit.done) && isValidIso(iso) && habit.done.indexOf(iso) >= 0)
}

function streakCount(habit, todayIso) {
    if (!habit || !Array.isArray(habit.done) || !isValidIso(todayIso))
        return 0
    var cursor = ""
    if (isDoneOn(habit, todayIso)) {
        cursor = todayIso
    } else {
        var yesterday = shiftIso(todayIso, -1)
        if (isDoneOn(habit, yesterday))
            cursor = yesterday
        else
            return 0
    }
    var count = 0
    var limit = habit.done.length + 1
    while (count < limit && isDoneOn(habit, cursor)) {
        count++
        cursor = shiftIso(cursor, -1)
    }
    return count
}

function localeFor(language) {
    var lang = String(language || "en").trim()
    return lang !== "" ? lang : "en"
}

function dayInitial(iso, language) {
    var parts = parseIsoParts(iso)
    if (!parts)
        return ""
    var d = new Date(parts.y, parts.m - 1, parts.d, 12, 0, 0)
    if (typeof Qt !== "undefined" && Qt.locale) {
        var str = d.toLocaleDateString(Qt.locale(localeFor(language)), "ddd")
        var ch = String(str || "").trim().charAt(0).toUpperCase()
        if (ch !== "")
            return ch
    }
    try {
        var jsStr = d.toLocaleDateString(localeFor(language), { weekday: "narrow" })
        var jsCh = String(jsStr || "").trim().charAt(0).toUpperCase()
        if (jsCh !== "")
            return jsCh
    } catch (e) {
    }
    return WEEKDAY_FALLBACK[d.getDay()] || ""
}

function weekDots(habit, todayIso, language) {
    var today = isValidIso(todayIso) ? todayIso : isoDate(new Date())
    var dots = []
    for (var offset = -6; offset <= 0; offset++) {
        var iso = shiftIso(today, offset)
        dots.push({
            iso: iso,
            done: isDoneOn(habit, iso),
            isToday: offset === 0,
            label: dayInitial(iso, language)
        })
    }
    return dots
}

function todayProgress(list, todayIso) {
    var arr = Array.isArray(list) ? list : []
    var total = arr.length
    var done = 0
    for (var i = 0; i < arr.length; i++) {
        if (isDoneOn(arr[i], todayIso))
            done++
    }
    return {
        done: done,
        total: total,
        ratio: total > 0 ? done / total : 0
    }
}

function pruneDone(done, todayIso) {
    var cutoff = shiftIso(todayIso, -MAX_HISTORY_DAYS)
    var clean = sanitizeDone(done)
    var out = []
    for (var i = 0; i < clean.length; i++) {
        if (clean[i] >= cutoff)
            out.push(clean[i])
    }
    return out
}

function toggleToday(list, id, todayIso) {
    var arr = Array.isArray(list) ? list : []
    var today = isValidIso(todayIso) ? todayIso : isoDate(new Date())
    var out = []
    for (var i = 0; i < arr.length; i++) {
        var copy = cloneHabit(arr[i])
        if (copy.id === id) {
            var pruned = pruneDone(copy.done, today)
            var idx = pruned.indexOf(today)
            if (idx >= 0) {
                pruned.splice(idx, 1)
            } else {
                pruned.push(today)
                pruned.sort()
            }
            copy.done = pruned
        }
        out.push(copy)
    }
    return out
}

function slugify(label, existingList) {
    var base = String(label || "").trim().toLowerCase()
        .replace(/[^a-z0-9]+/g, "-")
        .replace(/^-+|-+$/g, "")
    if (base === "")
        base = "habit"
    var taken = {}
    for (var i = 0; i < existingList.length; i++)
        taken[existingList[i].id] = true
    if (!taken[base])
        return base
    var n = 2
    while (taken[base + "-" + n])
        n++
    return base + "-" + n
}

function addHabit(list, label, icon) {
    var arr = Array.isArray(list) ? list : []
    var out = []
    for (var i = 0; i < arr.length; i++)
        out.push(cloneHabit(arr[i]))
    var cleanLabel = String(label || "").trim()
    if (cleanLabel === "" || out.length >= MAX_HABITS)
        return out
    var chosenIcon = HABIT_ICONS.indexOf(icon) >= 0 ? icon : HABIT_ICONS[out.length % HABIT_ICONS.length]
    out.push({
        id: slugify(cleanLabel, out),
        labelKey: "",
        label: cleanLabel,
        icon: chosenIcon,
        done: []
    })
    return out
}

function removeHabit(list, id) {
    var arr = Array.isArray(list) ? list : []
    var out = []
    for (var i = 0; i < arr.length; i++) {
        if (arr[i] && arr[i].id !== id)
            out.push(cloneHabit(arr[i]))
    }
    return out
}

function serializeHabits(list) {
    return JSON.stringify(Array.isArray(list) ? list : [])
}

function shortLocalizedDate(date, language) {
    var d = validDate(date)
    if (typeof Qt !== "undefined" && Qt.locale) {
        var str = d.toLocaleDateString(Qt.locale(localeFor(language)), "ddd, d MMM")
        if (str && String(str).trim() !== "")
            return String(str).trim()
    }
    try {
        var jsStr = d.toLocaleDateString(localeFor(language), { weekday: "short", day: "numeric", month: "short" })
        if (jsStr && String(jsStr).trim() !== "")
            return String(jsStr).trim()
    } catch (e) {
    }
    return isoDate(d)
}

function summaryParts(date, language, weather, eventsCount, progress, showStreak, t) {
    var tr = typeof t === "function" ? t : function (k) { return k }
    var parts = [shortLocalizedDate(date, language)]

    var rawTemp = weather && weather.current && weather.current.temperature !== undefined
                  ? weather.current.temperature
                  : (weather ? weather.temperature : undefined)
    if (rawTemp !== undefined && rawTemp !== null && rawTemp !== "" && typeof rawTemp !== "boolean") {
        var numTemp = Number(rawTemp)
        if (isFinite(numTemp))
            parts.push(Math.round(numTemp) + "°")
    }

    var ev = Number(eventsCount) || 0
    if (ev > 0)
        parts.push(tr("greeting.summary.events").replace("%1", String(ev)))

    if (showStreak && progress && progress.total > 0) {
        parts.push(
            tr("greeting.summary.habits")
                .replace("%1", String(progress.done))
                .replace("%2", String(progress.total))
        )
    }

    return parts.join(" · ")
}
