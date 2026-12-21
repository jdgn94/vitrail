// The dock's model: pinned apps, the windows Hyprland has open, the order a
// drag writes and the geometry and magnification the surface draws.
//
// Nothing here touches a Quickshell type: the layer maps `Hyprland.toplevels`
// to the plain windows this file takes, so the rules can be tested offscreen.
.pragma library

// The default pinned document: a JSON array of
// { id, desktop, name, icon }. Older or hand-written documents may hold bare
// desktop ids; they are read as apps that still need their name.
var EMPTY = []

function text(value) {
    return String(value === undefined || value === null ? "" : value)
}

// The key an app answers to: the desktop id or the Hyprland window class,
// lowercased and stripped of its .desktop suffix and punctuation, so
// "firefox.desktop", "Firefox" and "firefox" meet.
function keyOf(value) {
    return text(value).trim().toLowerCase().replace(/\.desktop$/, "").replace(/[^a-z0-9]+/g, "")
}

function parsePinned(document) {
    var parsed
    try {
        parsed = JSON.parse(text(document))
    } catch (error) {
        return []
    }
    if (!Array.isArray(parsed))
        return []
    var out = []
    for (var i = 0; i < parsed.length; i++) {
        var entry = parsed[i]
        if (typeof entry === "string" || typeof entry === "number") {
            var bare = text(entry)
            if (bare !== "")
                out.push({ id: bare, desktop: bare, name: bare, icon: "" })
        } else if (entry && typeof entry === "object") {
            var id = text(entry.id || entry.desktop)
            if (id === "")
                continue
            out.push({
                id: id,
                desktop: text(entry.desktop || id),
                name: text(entry.name || id),
                icon: text(entry.icon)
            })
        }
    }
    return out
}

function serializePinned(list) {
    var out = []
    for (var i = 0; i < (list || []).length; i++) {
        var entry = list[i]
        if (!entry)
            continue
        out.push({
            id: text(entry.id || entry.desktop),
            desktop: text(entry.desktop || entry.id),
            name: text(entry.name || entry.id || entry.desktop),
            icon: text(entry.icon)
        })
    }
    return JSON.stringify(out)
}

function sameApp(entry, id) {
    if (!entry)
        return false
    var key = keyOf(id)
    return key !== "" && (keyOf(entry.id) === key || keyOf(entry.desktop) === key
                          || keyOf(entry.icon) === key)
}

function isPinned(list, id) {
    for (var i = 0; i < (list || []).length; i++) {
        if (sameApp(list[i], id))
            return true
    }
    return false
}

// The launcher's item becomes the pinned entry: the desktop file, its name and
// its icon, in the order that was already there.
function pin(list, app) {
    var out = (list || []).slice()
    var id = text(app && (app.id || app.desktop))
    if (id === "")
        return out
    if (isPinned(out, id))
        return out
    out.push({
        id: id,
        desktop: text((app && (app.desktop || app.id)) || id),
        name: text((app && app.name) || id),
        icon: text(app && app.icon)
    })
    return out
}

function unpin(list, id) {
    return (list || []).filter(function (entry) { return !sameApp(entry, id) })
}

function togglePin(list, app) {
    var id = text(app && (app.id || app.desktop))
    return isPinned(list, id) ? unpin(list, id) : pin(list, app)
}

// The launcher's context-menu row for an app. `labels` is
// { pin, unpin, glyphPin, glyphUnpin } so the row speaks the shell's language.
function menuRow(pinnedText, item, labels) {
    var onDock = isPinned(parsePinned(pinnedText), item && item.id)
    var words = labels || ({})
    return {
        title: text(onDock ? (words.unpin || "Remove from dock") : (words.pin || "Pin to dock")),
        glyph: text(onDock ? (words.glyphUnpin || "remove") : (words.glyphPin || "dock")),
        run: { kind: "dockPin", item: item },
        dock: onDock
    }
}

// Dragging moves one entry; the result is what `dockPinned` stores.
function move(list, from, to) {
    var out = (list || []).slice()
    if (out.length === 0)
        return out
    var start = Math.max(0, Math.min(out.length - 1, Math.round(from)))
    var end = Math.max(0, Math.min(out.length - 1, Math.round(to)))
    if (start === end)
        return out
    var moved = out.splice(start, 1)[0]
    out.splice(end, 0, moved)
    return out
}

// The index a horizontal or vertical drag lands on: one whole cell is one
// place, and a drag that ends between two cells keeps the nearest.
function dropIndex(from, delta, step, count) {
    if (count <= 0)
        return 0
    if (step <= 0)
        return Math.max(0, Math.min(count - 1, Math.round(from)))
    return Math.max(0, Math.min(count - 1, Math.round(from + delta / step)))
}

function dragBounds(slot, pinnedCount, totalCount) {
    var total = Math.max(0, Math.round(totalCount || 0))
    if (total <= 0)
        return { min: 0, max: 0 }
    var pinned = Math.max(0, Math.min(total, Math.round(pinnedCount || 0)))
    var index = Math.max(0, Math.min(total - 1, Math.round(slot || 0)))
    if (index < pinned)
        return { min: 0, max: Math.max(0, pinned - 1) }
    return { min: pinned, max: total - 1 }
}

function clampedDropIndex(from, delta, step, pinnedCount, totalCount) {
    var total = Math.max(0, Math.round(totalCount || 0))
    if (total <= 0)
        return 0
    var bounds = dragBounds(from, pinnedCount, total)
    if (step <= 0)
        return Math.max(bounds.min, Math.min(bounds.max, Math.round(from || 0)))
    var raw = Math.round((from || 0) + (delta || 0) / step)
    return Math.max(bounds.min, Math.min(bounds.max, raw))
}

function dragShift(slot, dragFrom, dragTo, step) {
    if (dragFrom < 0 || dragTo < 0 || dragFrom === dragTo || slot === dragFrom || !step || step <= 0)
        return 0
    if (dragFrom < dragTo && slot > dragFrom && slot <= dragTo)
        return -step
    if (dragFrom > dragTo && slot >= dragTo && slot < dragFrom)
        return step
    return 0
}

function orderOpenApps(apps, openOrder) {
    var list = (apps || []).slice()
    if (!openOrder || typeof openOrder.length !== "number" || openOrder.length === 0)
        return list
    var rank = ({})
    for (var i = 0; i < openOrder.length; i++) {
        var key = keyOf(openOrder[i])
        if (key !== "" && rank[key] === undefined)
            rank[key] = i
    }
    var ordered = []
    var rest = []
    for (var j = 0; j < list.length; j++) {
        var app = list[j]
        var appKey = keyOf(app && app.id)
        if (appKey !== "" && rank[appKey] !== undefined)
            ordered.push({ idx: rank[appKey], app: app })
        else
            rest.push(app)
    }
    ordered.sort(function (a, b) { return a.idx - b.idx })
    var out = []
    for (var k = 0; k < ordered.length; k++)
        out.push(ordered[k].app)
    for (var r = 0; r < rest.length; r++)
        out.push(rest[r])
    return out
}

function moveOpen(items, pinnedCount, fromSlot, toSlot) {
    var list = items || []
    var start = Math.max(0, Math.round(pinnedCount || 0))
    var openSlice = list.slice(start)
    if (openSlice.length === 0)
        return []
    var moved = move(openSlice, fromSlot - start, toSlot - start)
    var keys = []
    for (var i = 0; i < moved.length; i++) {
        var key = keyOf(moved[i] && moved[i].id)
        if (key !== "")
            keys.push(key)
    }
    return keys
}

// Hyprland's toplevels as the plain windows the dock groups. Each window is
// { address, title, class, active }; a class is one dock app, however many
// windows it has open.
function windowsOf(toplevels, activeAddress) {
    var out = []
    var list = toplevels || []
    for (var i = 0; i < list.length; i++) {
        var top = list[i]
        var ipc = (top && top.lastIpcObject) || ({})
        var klass = text(ipc["class"] || top["class"] || "")
        if (klass === "")
            continue
        out.push({
            address: text(top.address),
            title: text(top.title || ipc.title),
            class: klass,
            // The workspace the window sits on: a click focuses it before the
            // window, so the app is brought to the front where it lives.
            workspace: top && top.workspace ? Number(top.workspace.id) : 0,
            active: activeAddress !== undefined && text(top.address) === text(activeAddress),
            urgent: !!(top.urgent === true || ipc.urgent === true)
        })
    }
    return out
}

// One entry per class: the app's window with the focus wins, so clicking the
// dock focuses what the user was last using.
function openApps(windows) {
    var groups = []
    var at = ({})
    for (var i = 0; i < (windows || []).length; i++) {
        var window = windows[i]
        var key = keyOf(window.class || window.title)
        if (key === "")
            continue
        if (at[key] === undefined) {
            at[key] = groups.length
            groups.push({
                id: text(window.class),
                name: text(window.class),
                icon: text(window.class),
                title: text(window.title),
                open: true,
                active: window.active === true,
                urgent: window.urgent === true,
                address: text(window.address),
                workspace: Number(window.workspace) || 0,
                addresses: []
            })
        }
        var group = groups[at[key]]
        group.addresses.push(text(window.address))
        group.urgent = group.urgent || window.urgent === true
        if (window.active === true) {
            group.active = true
            group.address = text(window.address)
            group.title = text(window.title)
            group.workspace = Number(window.workspace) || group.workspace
        } else if (group.title === "" && window.title !== "") {
            group.title = text(window.title)
        }
    }
    return groups
}

function matchAlerts(alerts, candidates) {
    var list = alerts || []
    if (!list.length)
        return { count: 0, urgent: false }
    var keySet = ({})
    var hasCandidate = false
    var cands = candidates || []
    for (var i = 0; i < cands.length; i++) {
        var key = keyOf(cands[i])
        if (key !== "") {
            keySet[key] = true
            hasCandidate = true
        }
    }
    if (!hasCandidate)
        return { count: 0, urgent: false }
    var count = 0
    var urgent = false
    for (var a = 0; a < list.length; a++) {
        var alert = list[a]
        if (!alert)
            continue
        var keys = alert.keys || []
        var hit = false
        for (var k = 0; k < keys.length; k++) {
            var norm = keyOf(keys[k])
            if (norm !== "" && keySet[norm] === true) {
                hit = true
                break
            }
        }
        if (hit) {
            count++
            if (alert.urgent === true)
                urgent = true
        }
    }
    return { count: count, urgent: urgent }
}

// The pinned apps in their stored order, then the open apps that are not
// among them. A pinned app with a window is still one entry: it gains `open`,
// `active` and the window to focus.
function model(pinned, windows, alerts, openOrder) {
    var apps = openApps(windows)
    var used = ({})
    var out = []
    for (var i = 0; i < (pinned || []).length; i++) {
        var entry = pinned[i]
        var matches = []
        for (var j = 0; j < apps.length; j++) {
            if (sameApp(entry, apps[j].id) || sameApp(entry, apps[j].icon)) {
                matches.push(apps[j])
                used[apps[j].id] = true
            }
        }
        var focused = null
        for (var k = 0; k < matches.length; k++) {
            if (matches[k].active) {
                focused = matches[k]
                break
            }
        }
        if (!focused && matches.length > 0)
            focused = matches[0]
        var candidates = [entry.id, entry.desktop, entry.name, entry.icon]
        for (var w = 0; w < matches.length; w++) {
            candidates.push(matches[w].id)
            candidates.push(matches[w].icon)
        }
        var winUrgent = matches.some(function (m) { return m.urgent === true })
        var info = matchAlerts(alerts, candidates)
        out.push({
            kind: "pinned",
            key: "pinned:" + keyOf(entry.id || entry.desktop),
            id: text(entry.id),
            desktop: text(entry.desktop || entry.id),
            name: text(entry.name || entry.id),
            icon: text(entry.icon),
            open: matches.length > 0,
            active: focused !== null && focused.active,
            address: focused !== null ? focused.address : "",
            workspace: focused !== null ? Number(focused.workspace) || 0 : 0,
            title: focused !== null ? focused.title : "",
            windows: matches,
            notifications: info.count,
            urgent: winUrgent || info.urgent,
            attention: info.count > 0 || winUrgent || info.urgent
        })
    }
    var unpinned = []
    for (var m = 0; m < apps.length; m++) {
        if (used[apps[m].id] !== true)
            unpinned.push(apps[m])
    }
    var orderedOpen = orderOpenApps(unpinned, openOrder)
    for (var n = 0; n < orderedOpen.length; n++) {
        var openApp = orderedOpen[n]
        var openCandidates = [openApp.id, openApp.name, openApp.icon]
        var openWinUrgent = openApp.urgent === true
        var openInfo = matchAlerts(alerts, openCandidates)
        out.push({
            kind: "open",
            key: "open:" + keyOf(openApp.id),
            id: text(openApp.id),
            desktop: "",
            name: text(openApp.name || openApp.title || openApp.id),
            icon: text(openApp.icon),
            open: true,
            active: openApp.active === true,
            address: text(openApp.address),
            workspace: Number(openApp.workspace) || 0,
            title: text(openApp.title),
            windows: [openApp],
            notifications: openInfo.count,
            urgent: openWinUrgent || openInfo.urgent,
            attention: openInfo.count > 0 || openWinUrgent || openInfo.urgent
        })
    }
    return out
}

// --- geometry ---------------------------------------------------------------

function vertical(edge) {
    return edge === "left" || edge === "right"
}

function shown(autohide, revealed, forced) {
    return !autohide || revealed === true || forced === true
}

// A dock that stays out reserves its edge whether attached or floating; only
// an auto-hidden one may overlap, since it is out of the way until revealed.
function reserves(active, autohide) {
    return active === true && autohide !== true
}

// Attached crooks no corner; floating does.
function radius(attached, value) {
    return attached ? 0 : value
}

function margin(attached, value) {
    return attached ? 0 : value
}

// Where the card sits in the layer's edge band. Hidden, it rests just outside
// the band; the reveal slides it back to its margin.
function place(edge, bandWidth, bandHeight, width, height, gap, progress) {
    var p = Math.max(0, Math.min(1, progress))
    var shownX = (bandWidth - width) / 2
    var shownY = (bandHeight - height) / 2
    var hiddenX = shownX
    var hiddenY = shownY
    if (edge === "bottom") {
        shownY = bandHeight - height - gap
        hiddenY = bandHeight
    } else if (edge === "top") {
        shownY = gap
        hiddenY = -height
    } else if (edge === "left") {
        shownX = gap
        hiddenX = -width
    } else if (edge === "right") {
        shownX = bandWidth - width - gap
        hiddenX = bandWidth
    }
    return {
        x: hiddenX + (shownX - hiddenX) * p,
        y: hiddenY + (shownY - hiddenY) * p
    }
}

// The two magnifications, plus off. `scale` and `lift` were the old names:
// a stored value from before the planet/individual pair reads as planet.
function magnifyStyle(value) {
    var style = text(value).trim().toLowerCase()
    if (style === "none" || style === "individual")
        return style
    return "planet"
}

function magnifySpec(spec) {
    var values = spec || ({})
    var range = Number(values.range)
    var scale = Number(values.scale)
    return {
        range: isFinite(range) ? Math.max(1, Math.min(5, range)) : 2,
        scale: isFinite(scale) ? Math.max(1.1, Math.min(2, scale)) : 1.32
    }
}

// Planet: the icon under the pointer is the largest and its neighbours fall
// away smoothly until the range, where the falloff stops. Individual: only the
// hovered icon grows, whatever the range. The result is a scale around 1.
function magnify(style, distance, spec) {
    var kind = magnifyStyle(style)
    if (kind === "none")
        return { scale: 1 }
    if (distance === undefined || distance === null || distance < 0)
        return { scale: 1 }
    var values = magnifySpec(spec)
    if (kind === "individual")
        return { scale: distance < 1 ? values.scale : 1 }
    if (distance >= values.range)
        return { scale: 1 }
    var falloff = 0.5 * (1 + Math.cos(Math.PI * distance / values.range))
    return { scale: 1 + (values.scale - 1) * falloff }
}

// A pinned app that is open focuses its window; one that is not launches.
function activates(item) {
    return !!(item && item.open === true && text(item.address) !== "")
}

// --- widgets ----------------------------------------------------------------

var WIDGET_IDS = ["clock", "media"]
var WIDGET_POSITIONS = ["start", "end"]

function widgetPositionName(value) {
    return text(value).trim().toLowerCase() === "start" ? "start" : "end"
}

function parseWidgets(document) {
    var parsed
    try {
        parsed = JSON.parse(text(document))
    } catch (error) {
        return []
    }
    if (!Array.isArray(parsed))
        return []
    var out = []
    var seen = ({})
    for (var i = 0; i < parsed.length; i++) {
        var entry = parsed[i]
        var id = ""
        var pos = "end"
        if (typeof entry === "string") {
            id = text(entry).trim()
        } else if (entry && typeof entry === "object") {
            id = text(entry.id).trim()
            pos = entry.position
        }
        if (WIDGET_IDS.indexOf(id) < 0 || seen[id])
            continue
        seen[id] = true
        out.push({ id: id, position: widgetPositionName(pos) })
    }
    return out
}

function serializeWidgets(list) {
    var out = []
    var seen = ({})
    for (var i = 0; i < (list || []).length; i++) {
        var entry = list[i]
        if (!entry)
            continue
        var id = typeof entry === "string" ? text(entry).trim() : text(entry.id).trim()
        if (WIDGET_IDS.indexOf(id) < 0 || seen[id])
            continue
        seen[id] = true
        out.push({
            id: id,
            position: widgetPositionName(typeof entry === "string" ? "end" : entry.position)
        })
    }
    return JSON.stringify(out)
}

function hasWidget(list, id) {
    var target = text(id).trim()
    for (var i = 0; i < (list || []).length; i++) {
        var entry = list[i]
        if (entry && text(entry.id).trim() === target)
            return true
    }
    return false
}

function widgetPosition(list, id) {
    var target = text(id).trim()
    for (var i = 0; i < (list || []).length; i++) {
        var entry = list[i]
        if (entry && text(entry.id).trim() === target)
            return widgetPositionName(entry.position)
    }
    return "end"
}

function setWidget(list, id, enabled, position) {
    var target = text(id).trim()
    var out = []
    for (var i = 0; i < (list || []).length; i++) {
        var entry = list[i]
        if (!entry)
            continue
        var entryId = text(entry.id).trim()
        if (entryId === "" || entryId === target || WIDGET_IDS.indexOf(entryId) < 0)
            continue
        out.push({ id: entryId, position: widgetPositionName(entry.position) })
    }
    if (enabled === true && WIDGET_IDS.indexOf(target) >= 0)
        out.push({ id: target, position: widgetPositionName(position) })
    return out
}

function widgetsAt(list, position) {
    var pos = widgetPositionName(position)
    var out = []
    for (var i = 0; i < (list || []).length; i++) {
        var entry = list[i]
        if (entry && widgetPositionName(entry.position) === pos)
            out.push({ id: text(entry.id).trim(), position: pos })
    }
    return out
}

// --- context menu -----------------------------------------------------------

// Ten consecutive workspace ids (1-10, 11-20, ...) for the dock's "Open to"
// submenu, anchored to the active workspace's batch unless overridden.
function workspaceBatch(activeWorkspaceId, maxWorkspaces, occupiedList, blockOverride) {
    var active = Math.floor(Number(activeWorkspaceId))
    if (!isFinite(active) || active < 1)
        active = 1
    var activeBlock = Math.floor((active - 1) / 10)

    var maxCount = Math.round(Number(maxWorkspaces) / 10) * 10
    if (!isFinite(maxCount) || maxCount < 10)
        maxCount = 10
    maxCount = Math.min(1000, maxCount)

    var occupiedById = ({})
    var maxOccupiedBlock = 0
    if (occupiedList && typeof occupiedList.length === "number") {
        for (var i = 0; i < occupiedList.length; i++) {
            var entry = occupiedList[i]
            if (!entry)
                continue
            var wsId = Math.floor(Number(entry.id))
            if (!isFinite(wsId) || wsId < 1)
                continue
            var occ = entry.occupied === true
                      || Number(entry.windows) > 0
                      || (entry.toplevels && entry.toplevels.length > 0)
            if (occ) {
                occupiedById[wsId] = true
                maxOccupiedBlock = Math.max(maxOccupiedBlock, Math.floor((wsId - 1) / 10))
            }
        }
    }

    var totalBlocks = Math.max(1, Math.ceil(maxCount / 10), activeBlock + 1, maxOccupiedBlock + 1)
    var hasOverride = blockOverride !== undefined && blockOverride !== null && blockOverride !== ""
                      && isFinite(Number(blockOverride)) && Number(blockOverride) >= 0
    var block = hasOverride
                ? Math.max(0, Math.min(totalBlocks - 1, Math.floor(Number(blockOverride))))
                : activeBlock

    var start = block * 10 + 1
    var end = start + 9
    var items = []
    for (var id = start; id <= end; id++) {
        items.push({
            id: id,
            active: id === active,
            occupied: occupiedById[id] === true
        })
    }
    return {
        block: block,
        totalBlocks: totalBlocks,
        start: start,
        end: end,
        items: items
    }
}

// Places the dock context menu beside the clicked tile on the active edge,
// clamped within [margin, screen - menu - margin].
function menuAnchor(edge, tileRect, menuWidth, menuHeight, screenWidth, screenHeight, margin, gap) {
    var m = isFinite(Number(margin)) ? Number(margin) : 0
    var g = isFinite(Number(gap)) ? Number(gap) : 0
    var mw = Math.max(0, Number(menuWidth) || 0)
    var mh = Math.max(0, Number(menuHeight) || 0)
    var sw = Math.max(0, Number(screenWidth) || 0)
    var sh = Math.max(0, Number(screenHeight) || 0)
    var rect = tileRect || ({ x: 0, y: 0, width: 0, height: 0 })
    var rx = Number(rect.x) || 0
    var ry = Number(rect.y) || 0
    var rw = Number(rect.width) || 0
    var rh = Number(rect.height) || 0
    var cx = rx + rw / 2
    var cy = ry + rh / 2

    var x = cx - mw / 2
    var y = ry - g - mh
    if (edge === "top") {
        y = ry + rh + g
    } else if (edge === "left") {
        x = rx + rw + g
        y = cy - mh / 2
    } else if (edge === "right") {
        x = rx - g - mw
        y = cy - mh / 2
    }

    var maxX = Math.max(m, sw - mw - m)
    var maxY = Math.max(m, sh - mh - m)
    return {
        x: Math.max(m, Math.min(maxX, x)),
        y: Math.max(m, Math.min(maxY, y))
    }
}
