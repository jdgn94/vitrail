// The Applications page's pure helpers: request encoding, search filters,
// size text, startup list edits and state parsing. Tested in
// tests/qml/tst_apps_view.qml.
.pragma library

// An id payload for a request: no comma, quote or space reaches QSettings.
function encode(value) {
    return encodeURIComponent(String(value === undefined || value === null ? "" : value))
}

function request(verb, args) {
    var parts = [String(verb)]
    ;(args || []).forEach(function (value) { parts.push(encode(value)) })
    return parts.join(":")
}

function formatSize(bytes) {
    var value = Number(bytes) || 0
    if (value <= 0)
        return ""
    if (value < 1024)
        return Math.round(value) + " B"
    var units = ["KiB", "MiB", "GiB", "TiB"]
    var index = -1
    do {
        value /= 1024
        index += 1
    } while (value >= 1024 && index < units.length - 1)
    var shown = value >= 10 ? Math.round(value) : Math.round(value * 10) / 10
    return shown + " " + units[index]
}

function matches(haystack, query) {
    var folded = String(query === undefined || query === null ? "" : query).trim().toLowerCase()
    if (folded === "")
        return true
    var text = String(haystack === undefined || haystack === null ? "" : haystack).toLowerCase()
    return folded.split(/\s+/).every(function (word) { return text.indexOf(word) >= 0 })
}

function filterApps(apps, query) {
    return (apps || []).filter(function (app) {
        return matches([app.name, app.id, app.comment, app.package, app.description].join(" "), query)
    })
}

function filterPackages(packages, query) {
    return (packages || []).filter(function (pkg) {
        return matches([pkg.name, pkg.description, pkg.version].join(" "), query)
    })
}

// Searchable picker order (same idea as the Shortcuts widget): name or id
// prefix matches first, then substring matches in name, id or description.
function searchApps(apps, query, limit) {
    var list = apps || []
    var needle = String(query === undefined || query === null ? "" : query).trim().toLowerCase()
    var cap = Math.max(1, Math.min(60, Math.round(Number(limit) || 24)))
    var prefix = []
    var other = []
    for (var i = 0; i < list.length; i++) {
        var app = list[i]
        if (!app || typeof app !== "object")
            continue
        var name = String(app.name || app.id || "").trim()
        var id = String(app.id || "").trim()
        var subtitle = String(app.subtitle || app.comment || app.description || "").trim()
        if (name === "" && id === "")
            continue
        if (needle === "") {
            prefix.push(app)
            continue
        }
        var nameLow = name.toLowerCase()
        var idLow = id.toLowerCase()
        var subLow = subtitle.toLowerCase()
        if (nameLow.indexOf(needle) === 0 || idLow.indexOf(needle) === 0)
            prefix.push(app)
        else if (nameLow.indexOf(needle) >= 0 || idLow.indexOf(needle) >= 0 || subLow.indexOf(needle) >= 0)
            other.push(app)
    }
    return prefix.concat(other).slice(0, cap)
}

function parseState(text) {
    try {
        var data = JSON.parse(text)
        if (!data || typeof data !== "object" || Array.isArray(data))
            return null
        return data
    } catch (error) {
        return null
    }
}

function parseStartup(text) {
    try {
        var data = JSON.parse(text || "[]")
        if (!Array.isArray(data))
            return []
        return data.filter(function (one) {
            return one && typeof one === "object" && typeof one.id === "string" && one.id !== ""
        }).map(function (one) {
            return {
                id: one.id,
                workspace: Math.max(0, Math.min(10, Number(one.workspace) || 0)),
                monitor: String(one.monitor || ""),
                mode: one.mode === "background" ? "background" : "window",
                delay: Math.max(0, Math.min(60, Number(one.delay) || 0))
            }
        })
    } catch (error) {
        return []
    }
}

function stringifyStartup(list) {
    return JSON.stringify((list || []).map(function (one) {
        return {
            id: String(one.id || ""),
            workspace: Math.max(0, Math.min(10, Number(one.workspace) || 0)),
            monitor: String(one.monitor || ""),
            mode: one.mode === "background" ? "background" : "window",
            delay: Math.max(0, Math.min(60, Number(one.delay) || 0))
        }
    }))
}

function move(list, index, delta) {
    var out = (list || []).slice()
    var target = index + delta
    if (index < 0 || index >= out.length || target < 0 || target >= out.length)
        return out
    var item = out[index]
    out[index] = out[target]
    out[target] = item
    return out
}

function addStartup(list, appId) {
    var out = (list || []).slice()
    if (!appId || out.some(function (one) { return one.id === appId }))
        return out
    out.push({ id: appId, workspace: 0, monitor: "", mode: "window", delay: 0 })
    return out
}

function removeStartup(list, appId) {
    return (list || []).filter(function (one) { return one.id !== appId })
}

function updateStartup(list, appId, patch) {
    return (list || []).map(function (one) {
        if (one.id !== appId)
            return one
        var next = Object.assign({}, one, patch || {})
        return {
            id: one.id,
            workspace: Math.max(0, Math.min(10, Number(next.workspace) || 0)),
            monitor: String(next.monitor || ""),
            mode: next.mode === "background" ? "background" : "window",
            delay: Math.max(0, Math.min(60, Number(next.delay) || 0))
        }
    })
}

// The XDG autostart entry matching a launcher app, by desktop id only.
function systemMatch(systemAutostart, appId) {
    return (systemAutostart || []).find(function (entry) { return entry.id === appId }) || null
}

// The command a desktop entry launches, for "Copy command".
function commandText(exec) {
    return (exec || []).map(function (word) {
        return /^[\w@%+=:,./-]+$/.test(word) ? word : "'" + String(word).replace(/'/g, "'\\''") + "'"
    }).join(" ")
}
