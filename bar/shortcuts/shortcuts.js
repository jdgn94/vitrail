// Pure data model for the Desktop Shortcuts widget (apps, folders, commands).
// No QML or Quickshell imports so `tests/qml/tst_shortcuts.qml` tests it directly.
.pragma library

var MAX_ITEMS = 12
var VALID_KINDS = ["app", "folder", "command"]

function isList(value) {
    return Array.isArray(value)
           || (value !== null && value !== undefined && typeof value === "object"
               && typeof value.length === "number" && value.length >= 0)
}

function toArray(value) {
    if (!isList(value))
        return []
    var out = []
    for (var i = 0; i < value.length; i++)
        out.push(value[i])
    return out
}

function cleanKind(kind) {
    var k = String(kind || "").trim().toLowerCase()
    return VALID_KINDS.indexOf(k) >= 0 ? k : "app"
}

function defaultIcon(kind) {
    var k = cleanKind(kind)
    if (k === "folder")
        return "folder"
    if (k === "command")
        return "terminal"
    return "apps"
}

function kindLabelKey(kind) {
    var k = cleanKind(kind)
    if (k === "folder")
        return "shortcuts.kind.folder"
    if (k === "command")
        return "shortcuts.kind.command"
    return "shortcuts.kind.app"
}

function deriveLabel(kind, target) {
    var text = String(target || "").trim()
    if (text === "")
        return ""
    var k = cleanKind(kind)
    if (k === "folder") {
        var trimmed = text.replace(/\/+$/, "")
        var parts = trimmed.split("/")
        var leaf = parts[parts.length - 1]
        return (leaf !== "" ? leaf : trimmed).slice(0, 40)
    }
    if (k === "app")
        return text.replace(/\.desktop$/i, "").slice(0, 40)
    return text.slice(0, 40)
}

function normalizeItem(raw, fallbackIndex, usedIds) {
    if (!raw || typeof raw !== "object")
        return null
    var target = String(raw.target || "").trim().slice(0, 512)
    if (target === "")
        return null
    var kind = cleanKind(raw.kind)
    var label = String(raw.label || "").trim().slice(0, 40)
    if (label === "")
        label = deriveLabel(kind, target)
    var icon = String(raw.icon || "").trim().slice(0, 256)
    if (icon === "")
        icon = defaultIcon(kind)
    var id = String(raw.id || "").trim().slice(0, 48)
    if (id === "")
        id = "sc-" + (fallbackIndex + 1)
    if (usedIds) {
        var base = id
        var suffix = 2
        while (usedIds[id]) {
            id = base + "-" + suffix
            suffix++
        }
        usedIds[id] = true
    }
    return {
        id: id,
        kind: kind,
        label: label,
        target: target,
        icon: icon
    }
}

function parseItems(raw) {
    var list = []
    if (typeof raw === "string") {
        var text = raw.trim()
        if (text === "")
            return []
        try {
            var parsed = JSON.parse(text)
            list = toArray(parsed)
        } catch (e) {
            return []
        }
    } else {
        list = toArray(raw)
    }
    var out = []
    var used = {}
    for (var i = 0; i < list.length && out.length < MAX_ITEMS; i++) {
        var item = normalizeItem(list[i], i, used)
        if (item)
            out.push(item)
    }
    return out
}

function serializeItems(list) {
    var items = parseItems(list)
    return JSON.stringify(items)
}

function nextId(list) {
    var taken = {}
    for (var i = 0; i < list.length; i++) {
        if (list[i] && list[i].id)
            taken[list[i].id] = true
    }
    var n = 1
    while (taken["sc-" + n])
        n++
    return "sc-" + n
}

function addItem(list, kind, label, target, icon) {
    var items = parseItems(list)
    if (items.length >= MAX_ITEMS)
        return items
    var cleanTarget = String(target || "").trim().slice(0, 512)
    if (cleanTarget === "")
        return items
    var k = cleanKind(kind)
    var cleanLabel = String(label || "").trim().slice(0, 40)
    if (cleanLabel === "")
        cleanLabel = deriveLabel(k, cleanTarget)
    var cleanIcon = String(icon || "").trim().slice(0, 256)
    if (cleanIcon === "")
        cleanIcon = defaultIcon(k)
    items.push({
        id: nextId(items),
        kind: k,
        label: cleanLabel,
        target: cleanTarget,
        icon: cleanIcon
    })
    return items
}

function removeItem(list, id) {
    var items = parseItems(list)
    var needle = String(id || "")
    return items.filter(function (item) { return item.id !== needle })
}

function moveItem(list, fromIndex, toIndex) {
    var items = parseItems(list)
    if (items.length <= 1)
        return items
    var from = Math.max(0, Math.min(items.length - 1, Math.round(Number(fromIndex))))
    var to = Math.max(0, Math.min(items.length - 1, Math.round(Number(toIndex))))
    if (from === to)
        return items
    var moved = items.splice(from, 1)[0]
    items.splice(to, 0, moved)
    return items
}

function updateItem(list, id, patch) {
    var items = parseItems(list)
    var needle = String(id || "")
    var p = patch && typeof patch === "object" ? patch : ({})
    var out = []
    for (var i = 0; i < items.length; i++) {
        var cur = items[i]
        if (cur.id !== needle) {
            out.push(cur)
            continue
        }
        var kind = p.kind !== undefined ? cleanKind(p.kind) : cur.kind
        var target = p.target !== undefined ? String(p.target || "").trim().slice(0, 512) : cur.target
        if (target === "")
            target = cur.target
        var label = p.label !== undefined ? String(p.label || "").trim().slice(0, 40) : cur.label
        if (label === "")
            label = deriveLabel(kind, target)
        var icon = p.icon !== undefined ? String(p.icon || "").trim().slice(0, 256) : cur.icon
        if (icon === "")
            icon = defaultIcon(kind)
        out.push({
            id: cur.id,
            kind: kind,
            label: label,
            target: target,
            icon: icon
        })
    }
    return out
}

function displayTarget(item) {
    if (!item)
        return ""
    var target = String(item.target || "").trim()
    var kind = cleanKind(item.kind)
    if (kind === "app")
        return target.replace(/\.desktop$/i, "")
    if (kind === "folder")
        return target.replace(/^\/home\/[^/]+/, "~")
    return target
}

function filterApps(apps, query, limit) {
    var list = toArray(apps)
    var needle = String(query || "").trim().toLowerCase()
    var cap = Math.max(1, Math.min(60, Math.round(Number(limit) || 24)))
    var prefix = []
    var other = []
    for (var i = 0; i < list.length; i++) {
        var app = list[i]
        if (!app || typeof app !== "object")
            continue
        var name = String(app.name || app.id || "").trim()
        var id = String(app.id || "").trim()
        var subtitle = String(app.subtitle || "").trim()
        if (name === "" && id === "")
            continue
        var nameLow = name.toLowerCase()
        var idLow = id.toLowerCase()
        var subLow = subtitle.toLowerCase()
        if (needle === "") {
            prefix.push(app)
            continue
        }
        if (nameLow.indexOf(needle) === 0 || idLow.indexOf(needle) === 0)
            prefix.push(app)
        else if (nameLow.indexOf(needle) >= 0 || idLow.indexOf(needle) >= 0 || subLow.indexOf(needle) >= 0)
            other.push(app)
    }
    return prefix.concat(other).slice(0, cap)
}

function sampleItems() {
    return [
        { id: "sample-browser", kind: "app", label: "Firefox", target: "firefox.desktop", icon: "public" },
        { id: "sample-terminal", kind: "app", label: "Terminal", target: "kitty.desktop", icon: "terminal" },
        { id: "sample-downloads", kind: "folder", label: "Downloads", target: "~/Downloads", icon: "folder" },
        { id: "sample-projects", kind: "folder", label: "Projects", target: "~/Projects", icon: "folder_open" },
        { id: "sample-monitor", kind: "command", label: "Monitor", target: "kitty -e btop", icon: "monitoring" },
        { id: "sample-music", kind: "app", label: "Music", target: "spotify.desktop", icon: "music_note" }
    ]
}
