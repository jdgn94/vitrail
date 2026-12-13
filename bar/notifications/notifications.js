// Where notifications live: pure geometry-free rules, tested in
// tests/qml/tst_notifications.qml.
.pragma library

// The action the updates element's own notice carries. The notice is posted by
// the bar through D-Bus, so its sender is already gone: pressing the button
// runs the action in the shell that drew the card instead of crossing back.
var UPDATES_ACTION = "vitrail-updates"

// The configured side, unless the bar owns it: notifications never open on the
// bar's edge. Legacy values ("top-right") are tolerated until the preference
// migration rewrites them to "left" / "right".
function sideFor(position, barEdge) {
    var text = String(position || "right")
    var want = text.indexOf("left") >= 0 ? "left" : "right"
    if (want === barEdge)
        return want === "left" ? "right" : "left"
    return want
}

// "top" / "bottom" and "left" / "center" / "right" of a position such as
// "bottom-center". A legacy value ("right") has no edge and hangs from the top;
// one with no place is on the right.
function edgeOf(position) {
    return String(position || "").indexOf("bottom") >= 0 ? "bottom" : "top"
}

function placeOf(position) {
    var text = String(position || "")
    return text.indexOf("left") >= 0 ? "left" : text.indexOf("center") >= 0 ? "center" : "right"
}

// Where the toasts go: the preferred edge and place, except that the side the
// bar leaves free (`side`, from sideFor) replaces a left/right the bar owns.
function stackPosition(position, side) {
    return edgeOf(position) + "-" + (placeOf(position) === "center" ? "center" : side)
}

// The screen edge the toasts come out of and go back into, container and cards
// alike: the side they are stuck to, or, centred, up or down.
function exitEdge(position) {
    var place = placeOf(position)
    return place === "center" ? edgeOf(position) : place
}

// A notification is listed but never raised as a toast while the panel is
// open, or while Do Not Disturb is on. Preferences arrive as booleans or as
// the strings the INI file holds, so both are read.
function enabled(value) {
    return value === true || value === "true"
}

// An app list is one preference, comma-separated ("Telegram Desktop|Discord"
// would need escaping; a comma in an app name is rarer than a pipe).
function list(text) {
    var words = String(text || "").split(",")
    var out = []
    for (var i = 0; i < words.length; i++) {
        var word = words[i].trim()
        if (word !== "" && out.indexOf(word) < 0)
            out.push(word)
    }
    return out
}

function joined(words) {
    var out = []
    for (var i = 0; i < words.length; i++) {
        var word = String(words[i]).trim()
        if (word !== "" && out.indexOf(word) < 0)
            out.push(word)
    }
    return out.join(",")
}

// Muted: listed, never toasted, whatever Do Not Disturb says.
function muted(appName, mutedText) {
    return list(mutedText).indexOf(appName) >= 0
}

// How long a toast stays, in ms; 0 is until something closes it. The app's own
// timeout (`expireTimeout`, ms as Quickshell reports it; -1 when the app gave
// none) wins: 0 means it never expires. Without one, a critical notification
// stays and the rest go after TOAST_MS.
var TOAST_MS = 5000

function toastTimeout(notification) {
    if (!notification)
        return 0
    var asked = notification.expireTimeout
    if (asked > 0)
        return Math.round(asked)
    if (asked === 0)
        return 0
    return notification.urgency >= 2 ? 0 : TOAST_MS
}

// What a toast keeps showing while it leaves, after the notification may be
// gone: plain data with the fields the card reads, and actions that do nothing.
function snapshot(notification) {
    if (!notification)
        return null
    return {
        id: notification.id,
        urgency: notification.urgency,
        summary: notification.summary,
        body: notification.body,
        appName: notification.appName,
        appIcon: notification.appIcon,
        image: notification.image,
        expireTimeout: notification.expireTimeout,
        hints: notification.hints,
        hasInlineReply: false,
        inlineReplyPlaceholder: "",
        actions: (notification.actions || []).map(function (action) {
            return { identifier: action.identifier, text: action.text, invoke: function () {} }
        })
    }
}

// Urgent: the app asked for it (critical), or it is in the user's list.
function urgent(notification, urgentText) {
    if (!notification)
        return false
    if (notification.urgency !== undefined && notification.urgency >= 2)
        return true
    return list(urgentText).indexOf(notification.appName || "") >= 0
}

// The category hint freedesktop defines for instant messages and the chat
// apps whose notifications name the conversation in the summary.
var CHAT_APPS = ["Telegram Desktop", "Telegram", "Discord", "Signal", "WhatsApp", "Element",
                 "Slack", "Matrix", "Fractal", "Nheko", "Cinny", "Thunderbird"]

function messaging(notification) {
    if (!notification)
        return false
    var hints = notification.hints || {}
    var category = String(hints["category"] || "")
    if (category.indexOf("im.") === 0)
        return true
    return CHAT_APPS.indexOf(notification.appName || "") >= 0
}

// The conversation a notification belongs to: its own hint when the app sends
// one, else the summary (the chat's name in the apps above), else "".
function conversation(notification) {
    if (!notification)
        return ""
    var hints = notification.hints || {}
    var hinted = hints["x-vitrail-conversation"]
    if (hinted !== undefined && hinted !== null && String(hinted) !== "")
        return String(hinted)
    return messaging(notification) ? String(notification.summary || "") : ""
}

// A notification's image when it can still be drawn after the bar restarts.
// `image://qsimage/N/1` is a handle into this process's image provider: the
// next process answers "unknown handle", and the failing Image logs on every
// frame. A file or the icon provider survives.
function persistedImage(image) {
    var text = String(image || "")
    return text.indexOf("image://qsimage/") === 0 ? "" : text
}

// A body rendered as StyledText: its bare URLs become links, without touching
// the ones the app already wrapped (`onLinkActivated` opens them).
function linkify(text) {
    if (!text)
        return ""
    var parts = String(text).split(/(<a\s[^>]*>[\s\S]*?<\/a>)/i)
    for (var i = 0; i < parts.length; i++) {
        if (i % 2 === 1)  // the app's own anchor, kept as it is
            continue
        parts[i] = parts[i].replace(/(https?:\/\/[^\s<"']+)/g, function (url) {
            return '<a href="' + url + '">' + url + "</a>"
        })
    }
    return parts.join("")
}

// When a snooze comes back: 15 min, 1 h, or tomorrow at 08:00 (local).
function wakeTime(kind, now) {
    var at = new Date(now)
    if (kind === "15m")
        return at.getTime() + 15 * 60000
    if (kind === "1h")
        return at.getTime() + 60 * 60000
    at.setDate(at.getDate() + 1)
    at.setHours(8, 0, 0, 0)
    return at.getTime()
}

// The snoozed cards, as one JSON text in a preference.
function parseSnoozes(text) {
    var found
    try {
        found = JSON.parse(text || "[]")
    } catch (error) {
        found = []
    }
    if (!Array.isArray(found))
        return []
    return found.filter(function (one) {
        return one && typeof one === "object" && typeof one.until === "number"
    })
}

function addSnooze(text, row, until) {
    var found = parseSnoozes(text)
    found.push({ until: until, summary: row.summary || "", body: row.body || "",
                 appName: row.appName || "", icon: row.icon || "" })
    return JSON.stringify(found)
}

// The ones whose time is up, and what stays asleep.
function dueSnoozes(text, now) {
    var due = []
    var rest = []
    var found = parseSnoozes(text)
    for (var i = 0; i < found.length; i++)
        (found[i].until <= now ? due : rest).push(found[i])
    return { due: due, rest: JSON.stringify(rest) }
}

// The local day of a timestamp, as the stats key.
function dayOf(milliseconds) {
    var at = new Date(milliseconds)
    var two = function (number) { return (number < 10 ? "0" : "") + number }
    return at.getFullYear() + "-" + two(at.getMonth() + 1) + "-" + two(at.getDate())
}

// Per app, how many arrived and how many the user acted on today, from the
// queue's stats ({day: {app: [seen, acted]}}): the panel's small summary, so a
// noisy app can be muted with evidence.
function statsList(stats, now) {
    var today = dayOf(now)
    var day = (stats || {})[today] || {}
    var out = []
    for (var app in day) {
        if (!Array.isArray(day[app]))
            continue
        out.push({ app: app, seen: day[app][0] || 0, acted: day[app][1] || 0 })
    }
    out.sort(function (a, b) { return b.seen - a.seen || (a.app < b.app ? -1 : 1) })
    return out
}

// A normalized key so appName, desktopEntry, window class and icon names meet.
function appKey(value) {
    return String(value === undefined || value === null ? "" : value)
        .trim().toLowerCase().replace(/\.desktop$/, "").replace(/[^a-z0-9]+/g, "")
}

function isIconName(value) {
    var v = String(value || "").trim()
    return v !== "" && v.indexOf("/") !== 0 && v.indexOf("://") < 0
}

function addUniqueKey(out, seen, raw) {
    var key = appKey(raw)
    if (key !== "" && !seen[key]) {
        seen[key] = true
        out.push(key)
    }
}

// All normalized keys identifying a notification row, expanded with any
// matching desktop entry's id, startupClass, name, and icon name.
function rowKeys(row, desktopEntries) {
    if (!row)
        return []
    var out = []
    var seen = {}
    addUniqueKey(out, seen, row.appName)
    addUniqueKey(out, seen, row.desktopEntry)
    if (isIconName(row.icon))
        addUniqueKey(out, seen, row.icon)
    if (out.length === 0)
        return out
    var base = {}
    for (var k = 0; k < out.length; k++)
        base[out[k]] = true
    if (desktopEntries && desktopEntries.length) {
        for (var i = 0; i < desktopEntries.length; i++) {
            var entry = desktopEntries[i]
            if (!entry)
                continue
            var matches = base[appKey(entry.id)]
                || base[appKey(entry.startupClass)]
                || base[appKey(entry.name)]
                || (isIconName(entry.icon) && base[appKey(entry.icon)])
            if (!matches)
                continue
            addUniqueKey(out, seen, entry.id)
            addUniqueKey(out, seen, entry.startupClass)
            addUniqueKey(out, seen, entry.name)
            if (isIconName(entry.icon))
                addUniqueKey(out, seen, entry.icon)
        }
    }
    return out
}

function unseenEntries(rows, desktopEntries) {
    var out = []
    if (!rows || !rows.length)
        return out
    for (var i = 0; i < rows.length; i++) {
        var row = rows[i]
        var keys = rowKeys(row, desktopEntries)
        if (keys.length > 0)
            out.push({ keys: keys, urgent: !!(row && row.urgent === true) })
    }
    return out
}

function countForApp(unseenList, candidates) {
    var target = {}
    var hasTarget = false
    if (candidates && candidates.length) {
        for (var i = 0; i < candidates.length; i++) {
            var key = appKey(candidates[i])
            if (key !== "") {
                target[key] = true
                hasTarget = true
            }
        }
    }
    var count = 0
    var urgent = false
    if (!hasTarget || !unseenList || !unseenList.length)
        return { count: 0, urgent: false }
    for (var j = 0; j < unseenList.length; j++) {
        var entry = unseenList[j]
        var entryKeys = entry && entry.keys
        if (!entryKeys || !entryKeys.length)
            continue
        var matched = false
        for (var m = 0; m < entryKeys.length; m++) {
            if (target[entryKeys[m]]) {
                matched = true
                break
            }
        }
        if (matched) {
            count += 1
            urgent = urgent || entry.urgent === true
        }
    }
    return { count: count, urgent: urgent }
}

function matchesAny(entryKeys, candidateKeys) {
    if (!entryKeys || !entryKeys.length || !candidateKeys || !candidateKeys.length)
        return false
    var target = {}
    var hasTarget = false
    for (var i = 0; i < candidateKeys.length; i++) {
        var key = appKey(candidateKeys[i])
        if (key !== "") {
            target[key] = true
            hasTarget = true
        }
    }
    if (!hasTarget)
        return false
    for (var j = 0; j < entryKeys.length; j++) {
        var entryKey = appKey(entryKeys[j])
        if (entryKey !== "" && target[entryKey])
            return true
    }
    return false
}
