// The workspaces the bar's pills draw: one entry per existing workspace, the
// app it holds (by the active window's class) and what the pointer reads.
//
// Nothing here touches a Quickshell type: the component maps
// `Hyprland.workspaces.values` to the plain objects this file takes, so the
// rules can be tested offscreen (tests/qml/tst_bar_workspaces_title.qml).
.pragma library

function text(value) {
    return String(value === undefined || value === null ? "" : value)
}

// The raw model list. Quickshell hands a `list<T>` property to QML as a
// QJSValue sequence: it has `length` and indices, but `Array.isArray` is
// false, so a plain array check would silently empty the pills.
function listOf(source) {
    if (!source)
        return []
    if (Array.isArray(source))
        return source
    if (Array.isArray(source.values))
        return source.values
    if (typeof source.length === "number") {
        var out = []
        for (var i = 0; i < source.length; i++)
            out.push(source[i])
        return out
    }
    return source.values && typeof source.values.length === "number" ? listOf(source.values) : []
}

// The windows of one workspace, as the plain toplevels Hyprland hands out.
function windowsOf(workspace) {
    if (!workspace)
        return []
    return listOf(workspace.toplevels)
}

// The app class of a toplevel: Hyprland keeps it in the IPC object.
function classOf(toplevel) {
    var ipc = toplevel && toplevel.lastIpcObject ? toplevel.lastIpcObject : ({})
    return text(ipc["class"] || (toplevel && toplevel["class"]))
}

function titleOf(toplevel) {
    var ipc = toplevel && toplevel.lastIpcObject ? toplevel.lastIpcObject : ({})
    return text((toplevel && toplevel.title) || ipc.title)
}

// The window that names a workspace: the one with the focus when it has it,
// otherwise the last window, which is what Hyprland itself calls the last one.
function namedWindow(windows, activeAddress) {
    var chosen = null
    var wanted = text(activeAddress)
    for (var i = 0; i < windows.length; i++) {
        var window = windows[i]
        if (classOf(window) === "" && titleOf(window) === "")
            continue
        chosen = window
        if (wanted !== "" && text(window.address) === wanted)
            return window
    }
    return chosen
}

// One entry per workspace Hyprland knows (special workspaces have a negative
// id and cannot be dispatched by number, so they stay out of the pills).
// `focused` wins over `active`; `active` is the fallback for a model that only
// carries one of the two. `occupied` is a window count, from the toplevels or
// the workspace's own `windows`. `onMonitor` marks the workspace a monitor is
// showing, and `exists` is what the pills list: an empty workspace that no
// monitor shows stays out of the block.
function collect(workspaces, activeAddress) {
    var out = []
    var list = listOf(workspaces)
    for (var i = 0; i < list.length; i++) {
        var workspace = list[i]
        if (!workspace)
            continue
        var id = Number(workspace.id)
        if (!isFinite(id) || id <= 0)
            continue
        var windows = windowsOf(workspace)
        var chosen = namedWindow(windows, activeAddress)
        var occupied = windows.length > 0 || Number(workspace.windows) > 0
        var onMonitor = workspace.active === true
        var classes = []
        var urgent = false
        for (var j = 0; j < windows.length; j++) {
            var win = windows[j]
            var winClass = classOf(win)
            if (winClass !== "" && classes.indexOf(winClass) < 0)
                classes.push(winClass)
            if (win && (win.urgent === true || (win.lastIpcObject && win.lastIpcObject.urgent === true)))
                urgent = true
        }
        out.push({
            id: id,
            name: text(workspace.name) || String(id),
            label: text(workspace.name) || String(id),
            active: workspace.focused === true
                    || (workspace.focused === undefined && workspace.active === true),
            onMonitor: onMonitor,
            occupied: occupied,
            exists: occupied || onMonitor || workspace.focused === true,
            klass: classOf(chosen),
            title: titleOf(chosen),
            classes: classes,
            urgent: urgent,
            attention: false
        })
    }
    out.sort(function (a, b) { return a.id - b.id })
    return out
}

// --- blocks -----------------------------------------------------------------
// A block is ten consecutive workspace numbers: 1-10, 11-20, and so on. The
// user's total is a multiple of ten, so the last block can be shorter.

function normalizeTotal(value) {
    var total = Math.round(Number(value) / 10) * 10
    if (!isFinite(total) || total < 10)
        total = 10
    return Math.min(1000, total)
}

function blockCount(maxWorkspaces) {
    return normalizeTotal(maxWorkspaces) / 10
}

function blockOf(id) {
    var number = Math.floor(Number(id))
    if (!isFinite(number) || number < 1)
        return 0
    return Math.floor((number - 1) / 10)
}

function blockFor(id, maxWorkspaces) {
    return Math.min(blockCount(maxWorkspaces) - 1, blockOf(id))
}

function normalizeBlock(block, maxWorkspaces) {
    var count = blockCount(maxWorkspaces)
    var index = Math.round(Number(block)) || 0
    return ((index % count) + count) % count
}

// The numeral systems the pills can write. Only a numeric workspace name is
// translated; a named workspace keeps the name the compositor gave it.
var KANJI = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
var HANGUL = ["", "일", "이", "삼", "사", "오", "육", "칠", "팔", "구"]

function cjkPositional(number, digits, ten, hundred, thousand) {
    if (number === 1000)
        return thousand
    if (number < 1 || number > 999)
        return String(number)
    var out = ""
    var hundreds = Math.floor(number / 100)
    var tens = Math.floor((number % 100) / 10)
    var ones = number % 10
    if (hundreds > 0)
        out += (hundreds === 1 ? "" : digits[hundreds]) + hundred
    if (tens > 0)
        out += (tens === 1 ? "" : digits[tens]) + ten
    if (ones > 0)
        out += digits[ones]
    return out === "" ? String(number) : out
}

function japanese(number) {
    return cjkPositional(number, KANJI, "十", "百", "千")
}

function korean(number) {
    return cjkPositional(number, HANGUL, "십", "백", "천")
}

function roman(number) {
    if (number < 1 || number > 1000 || number !== Math.floor(number))
        return String(number)
    var pairs = [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"],
                 [100, "C"], [90, "XC"], [50, "L"], [40, "XL"],
                 [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
    var out = ""
    var rest = number
    for (var i = 0; i < pairs.length; i++) {
        while (rest >= pairs[i][0]) {
            out += pairs[i][1]
            rest -= pairs[i][0]
        }
    }
    return out
}

function numberLabel(id, numerals) {
    var number = Number(id)
    if (!isFinite(number) || number < 1)
        return String(id)
    var system = text(numerals).trim().toLowerCase()
    if (system === "japanese")
        return japanese(number)
    if (system === "korean")
        return korean(number)
    if (system === "roman")
        return roman(number)
    return String(number)
}

function labelOf(entry, numerals) {
    var name = text(entry && (entry.name || entry.label || entry.id))
    return /^\d+$/.test(name) ? numberLabel(Number(name), numerals) : name
}

function placeholder(id, numerals) {
    return {
        id: id,
        name: String(id),
        label: numberLabel(id, numerals),
        active: false,
        occupied: false,
        klass: "",
        title: "",
        classes: [],
        urgent: false,
        attention: false,
        exists: false
    }
}

// The pills of one block: at least `minVisible` numbers from its first, then
// up to ten, as far as the highest workspace that exists (a window or a
// monitor showing it). Missing numbers inside that reach are placeholders.
function page(entries, block, minVisible, maxWorkspaces, numerals) {
    var total = normalizeTotal(maxWorkspaces)
    var index = normalizeBlock(block, total)
    var start = index * 10 + 1
    var end = Math.min(start + 9, total)
    var least = Math.round(Number(minVisible))
    if (!isFinite(least))
        least = 5
    least = Math.max(1, Math.min(10, least))

    var byId = ({})
    var list = entries || []
    for (var i = 0; i < list.length; i++) {
        var entry = list[i]
        if (!entry || entry.exists === false)
            continue
        var id = Number(entry.id)
        if (id >= start && id <= end)
            byId[id] = entry
    }

    var highest = start - 1
    for (var at = start; at <= end; at++) {
        if (byId[at] !== undefined)
            highest = at
    }
    var last = Math.min(end, Math.max(start + least - 1, highest))

    var out = []
    for (var number = start; number <= last; number++) {
        var found = byId[number]
        out.push(found ? {
            id: found.id,
            name: text(found.name),
            label: labelOf(found, numerals),
            active: found.active === true,
            occupied: found.occupied === true,
            klass: text(found.klass),
            title: text(found.title),
            classes: Array.isArray(found.classes) ? found.classes.slice()
                     : (found.classes && typeof found.classes === "object" ? listOf(found.classes) : []),
            urgent: found.urgent === true,
            attention: found.attention === true,
            exists: true
        } : placeholder(number, numerals))
    }
    return { block: index, count: total / 10, entries: out }
}

// The block arrows' pointer text: the direction and the position in the total.
function arrowTooltip(strings, next, block, count) {
    var words = strings || ({})
    var key = next ? "bar.workspaces.next" : "bar.workspaces.prev"
    var label = text(words[key]) || (next ? "Next block" : "Previous block")
    var template = text(words["bar.workspaces.block"]) || "Block %1 of %2"
    return {
        tooltip: label,
        tooltipDetail: template.replace("%1", block + 1).replace("%2", count)
    }
}

// The key an app class and a desktop id meet on: the dock's own rule
// (bar/dock/dock.js), so a pill and the dock agree on what one app is.
function appKey(value) {
    return text(value).trim().toLowerCase().replace(/\.desktop$/, "").replace(/[^a-z0-9]+/g, "")
}

function copyEntry(entry, attention, urgent) {
    var out = ({})
    for (var key in entry) {
        if (Object.prototype.hasOwnProperty.call(entry, key))
            out[key] = entry[key]
    }
    out.attention = attention
    out.urgent = urgent
    return out
}

function annotate(entries, alerts, enabled) {
    var list = listOf(entries)
    var alertList = listOf(alerts)
    var out = []
    for (var i = 0; i < list.length; i++) {
        var entry = list[i]
        if (!entry)
            continue
        if (enabled === false) {
            out.push(copyEntry(entry, false, entry.urgent === true))
            continue
        }
        var keySet = ({})
        var classes = Array.isArray(entry.classes) ? entry.classes
                      : (entry.classes && typeof entry.classes === "object" ? listOf(entry.classes) : [])
        for (var c = 0; c < classes.length; c++) {
            var k = appKey(classes[c])
            if (k !== "")
                keySet[k] = true
        }
        var klassKey = appKey(entry.klass)
        if (klassKey !== "")
            keySet[klassKey] = true

        var matched = false
        var matchedUrgent = false
        for (var a = 0; a < alertList.length; a++) {
            var alert = alertList[a]
            if (!alert)
                continue
            var alertKeys = listOf(alert.keys)
            var hit = false
            for (var ak = 0; ak < alertKeys.length; ak++) {
                var norm = appKey(alertKeys[ak])
                if (norm !== "" && keySet[norm] === true) {
                    hit = true
                    break
                }
            }
            if (hit) {
                matched = true
                if (alert.urgent === true)
                    matchedUrgent = true
            }
        }
        var isUrgent = entry.urgent === true || matchedUrgent
        var hasAttention = entry.active !== true && (entry.urgent === true || matched)
        out.push(copyEntry(entry, hasAttention, isUrgent))
    }
    return out
}

// The icon of the desktop entry a window class belongs to. The class, the
// entry's startup class and its name all meet on `appKey`; without a match the
// class itself is an icon name (the launcher's fallback), which the caller
// turns into a path. An empty icon name means no icon.
function iconFor(entries, klass) {
    var wanted = appKey(klass)
    if (wanted === "")
        return ""
    var list = entries || []
    for (var i = 0; i < list.length; i++) {
        var entry = list[i]
        if (!entry)
            continue
        if (appKey(entry.id) === wanted || appKey(entry.startupClass) === wanted
                || appKey(entry.name) === wanted)
            return text(entry.icon)
    }
    return text(klass).trim().toLowerCase()
}

// What the pointer reads on a pill: the workspace, and the app it holds (or
// what a click does when it is empty).
function tooltip(entry, strings) {
    var words = strings || ({})
    var template = words["bar.widget.workspaces.tooltip"] || "Workspace %1"
    return template.replace("%1", entry ? entry.label : "")
}

function tooltipDetail(entry, strings) {
    var app = entry ? [entry.klass, entry.title].filter(function (part) {
        return part !== ""
    }).join(" · ") : ""
    if (app !== "")
        return app
    return Object.prototype.hasOwnProperty.call(strings || ({}), "bar.widget.workspaces.help")
           ? strings["bar.widget.workspaces.help"] : ""
}
