// Pure logic for the Multi-Monitor Workspace Overview (Expose).
//
// Nothing here touches a Quickshell type so every rule can be verified
// offscreen in tests/qml/tst_overview.qml.
.pragma library
.import "../workspaces/workspaces.js" as Workspaces

function collectWindows(toplevels, activeAddress) {
    var out = []
    var list = Workspaces.listOf(toplevels)
    var wanted = Workspaces.text(activeAddress)
    for (var i = 0; i < list.length; i++) {
        var top = list[i]
        if (!top)
            continue
        var ipc = top.lastIpcObject || ({})
        var address = Workspaces.text(top.address || ipc.address)
        if (address === "")
            continue
        var workspaceId = Number((ipc.workspace && ipc.workspace.id)
                                 || (top.workspace && top.workspace.id)
                                 || 0)
        if (!isFinite(workspaceId) || workspaceId <= 0)
            continue
        out.push({
            address: address,
            workspaceId: workspaceId,
            klass: Workspaces.classOf(top),
            title: Workspaces.titleOf(top),
            monitor: ipc.monitor !== undefined ? String(ipc.monitor) : "",
            floating: !!(ipc.floating || top.floating),
            fullscreen: !!(ipc.fullscreen || top.fullscreen),
            urgent: !!(top.urgent || ipc.urgent),
            active: wanted !== "" && address === wanted
        })
    }
    return out
}

function batchSlots(workspaces, windows, block, maxWorkspaces, numerals, showEmpty, activeWorkspaceId) {
    var total = Workspaces.normalizeTotal(maxWorkspaces)
    var index = Workspaces.normalizeBlock(block, total)
    var count = total / 10
    var start = index * 10 + 1
    var end = Math.min(start + 9, total)

    var wsById = ({})
    var wsList = Workspaces.listOf(workspaces)
    for (var i = 0; i < wsList.length; i++) {
        var ws = wsList[i]
        if (!ws)
            continue
        var wsId = Number(ws.id)
        if (isFinite(wsId) && wsId > 0)
            wsById[wsId] = ws
    }

    var winsByWs = ({})
    var winList = Workspaces.listOf(windows)
    for (var j = 0; j < winList.length; j++) {
        var win = winList[j]
        if (!win)
            continue
        var targetId = Number(win.workspaceId)
        if (!isFinite(targetId) || targetId <= 0)
            continue
        if (!winsByWs[targetId])
            winsByWs[targetId] = []
        winsByWs[targetId].push(win)
    }

    var slots = []
    var activeNum = Number(activeWorkspaceId)
    for (var id = start; id <= end; id++) {
        var foundWs = wsById[id] || null
        var slotWins = winsByWs[id] || []
        var hasUrgent = !!(foundWs && foundWs.urgent)
        if (!hasUrgent) {
            for (var k = 0; k < slotWins.length; k++) {
                if (slotWins[k] && slotWins[k].urgent) {
                    hasUrgent = true
                    break
                }
            }
        }
        slots.push({
            id: id,
            name: foundWs ? String(foundWs.name || id) : String(id),
            label: foundWs ? Workspaces.labelOf(foundWs, numerals) : Workspaces.numberLabel(id, numerals),
            active: (foundWs && foundWs.active === true) || activeNum === id,
            onMonitor: !!(foundWs && foundWs.onMonitor),
            occupied: slotWins.length > 0 || !!(foundWs && foundWs.occupied),
            urgent: hasUrgent,
            windows: slotWins
        })
    }

    var result = slots
    if (showEmpty === false) {
        result = slots.filter(function (slot) {
            return slot.windows.length > 0 || slot.active || slot.onMonitor
        })
        if (result.length === 0 && slots.length > 0)
            result = [slots[0]]
    }

    return {
        block: index,
        count: count,
        start: start,
        end: end,
        slots: result
    }
}

function filterSlots(slots, query) {
    var trimmed = String(query || "").trim().toLowerCase()
    if (trimmed === "")
        return slots
    var terms = trimmed.split(/\s+/)
    var list = Workspaces.listOf(slots)
    var out = []
    for (var i = 0; i < list.length; i++) {
        var slot = list[i]
        if (!slot)
            continue
        var slotWins = Workspaces.listOf(slot.windows)
        var matched = []
        for (var j = 0; j < slotWins.length; j++) {
            var win = slotWins[j]
            if (!win)
                continue
            var haystack = (Workspaces.text(win.klass) + " " + Workspaces.text(win.title)).toLowerCase()
            var ok = true
            for (var t = 0; t < terms.length; t++) {
                if (haystack.indexOf(terms[t]) < 0) {
                    ok = false
                    break
                }
            }
            if (ok)
                matched.push(win)
        }
        if (matched.length > 0) {
            out.push({
                id: slot.id,
                name: slot.name,
                label: slot.label,
                active: slot.active,
                onMonitor: slot.onMonitor,
                occupied: slot.occupied,
                urgent: slot.urgent,
                windows: matched
            })
        }
    }
    return out
}

function dropTargetWorkspace(x, y, rects) {
    var list = Workspaces.listOf(rects)
    for (var i = 0; i < list.length; i++) {
        var r = list[i]
        if (!r)
            continue
        if (x >= r.x && x <= r.x + r.w && y >= r.y && y <= r.y + r.h)
            return Number(r.id) || 0
    }
    return 0
}

function batchRangeLabel(start, end, numerals) {
    return Workspaces.numberLabel(start, numerals) + " – " + Workspaces.numberLabel(end, numerals)
}
