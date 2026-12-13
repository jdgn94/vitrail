.pragma library

// Pure layout, snapping, collision, and history math for the Studio Editor.
// All coordinates are in canvas pixels so QML tests can exercise every rule
// directly without pointer events.

function _num(value, fallback) {
    var n = Number(value)
    return isNaN(n) ? fallback : n
}

function _normalizeInsets(insets) {
    var src = insets || ({})
    return {
        left: Math.max(0, _num(src.left, 0)),
        top: Math.max(0, _num(src.top, 0)),
        right: Math.max(0, _num(src.right, 0)),
        bottom: Math.max(0, _num(src.bottom, 0))
    }
}

function _clamp(value, minimum, maximum) {
    return Math.max(minimum, Math.min(maximum, value))
}

function safeInsetsFor(barEdge, barSize, barShown, dockEdge, dockSize, dockShown, pad) {
    var p = (pad === undefined || pad === null) ? 16 : Math.max(0, _num(pad, 0))
    var insets = { left: p, top: p, right: p, bottom: p }
    if (barShown && insets[barEdge] !== undefined)
        insets[barEdge] += Math.max(0, _num(barSize, 0))
    if (dockShown && insets[dockEdge] !== undefined)
        insets[dockEdge] += Math.max(0, _num(dockSize, 0))
    return insets
}

function clampBox(x, y, w, h, canvasW, canvasH, insets) {
    var ins = _normalizeInsets(insets)
    var cw = Math.max(0, _num(canvasW, 0))
    var ch = Math.max(0, _num(canvasH, 0))
    var bw = Math.max(0, _num(w, 0))
    var bh = Math.max(0, _num(h, 0))
    var minX = ins.left
    var maxX = Math.max(minX, cw - ins.right - bw)
    var minY = ins.top
    var maxY = Math.max(minY, ch - ins.bottom - bh)
    return {
        x: _clamp(_num(x, 0), minX, maxX),
        y: _clamp(_num(y, 0), minY, maxY)
    }
}

function _otherSiblings(candidate, siblings) {
    if (!Array.isArray(siblings))
        return []
    var cid = candidate && candidate.id !== undefined ? candidate.id : undefined
    var out = []
    for (var i = 0; i < siblings.length; i++) {
        var s = siblings[i]
        if (!s)
            continue
        if (cid !== undefined && s.id !== undefined && s.id === cid)
            continue
        out.push({
            id: s.id,
            x: _num(s.x, 0),
            y: _num(s.y, 0),
            w: Math.max(0, _num(s.w, 0)),
            h: Math.max(0, _num(s.h, 0))
        })
    }
    return out
}

function snapWidget(candidate, siblings, canvasW, canvasH, insets, gridOn, threshold) {
    var cand = candidate || ({})
    var ins = _normalizeInsets(insets)
    var cw = Math.max(0, _num(canvasW, 0))
    var ch = Math.max(0, _num(canvasH, 0))
    var bw = Math.max(0, _num(cand.w, 0))
    var bh = Math.max(0, _num(cand.h, 0))
    var snapOn = gridOn === undefined ? true : Boolean(gridOn)
    var thresh = (threshold === undefined || threshold === null) ? 10 : Math.max(0, _num(threshold, 0))

    var start = clampBox(cand.x, cand.y, bw, bh, cw, ch, ins)
    var curX = start.x
    var curY = start.y
    var guides = []

    if (snapOn) {
        var others = _otherSiblings(cand, siblings)
        var safeLeft = ins.left
        var safeRight = Math.max(ins.left, cw - ins.right)
        var safeTop = ins.top
        var safeBottom = Math.max(ins.top, ch - ins.bottom)

        var xTargets = [
            { pos: cw / 2, kind: "center", from: safeTop, to: safeBottom },
            { pos: safeLeft, kind: "safe", from: safeTop, to: safeBottom },
            { pos: safeRight, kind: "safe", from: safeTop, to: safeBottom }
        ]
        var yTargets = [
            { pos: ch / 2, kind: "center", from: safeLeft, to: safeRight },
            { pos: safeTop, kind: "safe", from: safeLeft, to: safeRight },
            { pos: safeBottom, kind: "safe", from: safeLeft, to: safeRight }
        ]

        for (var i = 0; i < others.length; i++) {
            var s = others[i]
            xTargets.push({ pos: s.x, kind: "sibling", sibMin: s.y, sibMax: s.y + s.h })
            xTargets.push({ pos: s.x + s.w / 2, kind: "sibling", sibMin: s.y, sibMax: s.y + s.h })
            xTargets.push({ pos: s.x + s.w, kind: "sibling", sibMin: s.y, sibMax: s.y + s.h })

            yTargets.push({ pos: s.y, kind: "sibling", sibMin: s.x, sibMax: s.x + s.w })
            yTargets.push({ pos: s.y + s.h / 2, kind: "sibling", sibMin: s.x, sibMax: s.x + s.w })
            yTargets.push({ pos: s.y + s.h, kind: "sibling", sibMin: s.x, sibMax: s.x + s.w })
        }

        var xOffsets = [0, bw / 2, bw]
        var bestX = null
        var bestDistX = thresh + 0.0001
        for (var xi = 0; xi < xTargets.length; xi++) {
            var xt = xTargets[xi]
            for (var xoi = 0; xoi < xOffsets.length; xoi++) {
                var xo = xOffsets[xoi]
                var distX = Math.abs((curX + xo) - xt.pos)
                if (distX <= thresh && distX < bestDistX) {
                    var clampedX = clampBox(xt.pos - xo, curY, bw, bh, cw, ch, ins).x
                    if (Math.abs((clampedX + xo) - xt.pos) <= 0.5) {
                        bestDistX = distX
                        bestX = { target: xt, snappedX: clampedX }
                    }
                }
            }
        }

        if (bestX !== null) {
            curX = bestX.snappedX
        } else {
            var gridX = Math.round(curX / 16) * 16
            if (Math.abs(curX - gridX) <= 4)
                curX = gridX
        }

        var yOffsets = [0, bh / 2, bh]
        var bestY = null
        var bestDistY = thresh + 0.0001
        for (var yi = 0; yi < yTargets.length; yi++) {
            var yt = yTargets[yi]
            for (var yoi = 0; yoi < yOffsets.length; yoi++) {
                var yo = yOffsets[yoi]
                var distY = Math.abs((curY + yo) - yt.pos)
                if (distY <= thresh && distY < bestDistY) {
                    var clampedY = clampBox(curX, yt.pos - yo, bw, bh, cw, ch, ins).y
                    if (Math.abs((clampedY + yo) - yt.pos) <= 0.5) {
                        bestDistY = distY
                        bestY = { target: yt, snappedY: clampedY }
                    }
                }
            }
        }

        if (bestY !== null) {
            curY = bestY.snappedY
        } else {
            var gridY = Math.round(curY / 16) * 16
            if (Math.abs(curY - gridY) <= 4)
                curY = gridY
        }

        var finalPos = clampBox(curX, curY, bw, bh, cw, ch, ins)
        curX = finalPos.x
        curY = finalPos.y

        if (bestX !== null) {
            guides.push({
                axis: "x",
                pos: bestX.target.pos,
                from: bestX.target.kind === "sibling" ? Math.min(curY, bestX.target.sibMin) : bestX.target.from,
                to: bestX.target.kind === "sibling" ? Math.max(curY + bh, bestX.target.sibMax) : bestX.target.to,
                kind: bestX.target.kind
            })
        }
        if (bestY !== null) {
            guides.push({
                axis: "y",
                pos: bestY.target.pos,
                from: bestY.target.kind === "sibling" ? Math.min(curX, bestY.target.sibMin) : bestY.target.from,
                to: bestY.target.kind === "sibling" ? Math.max(curX + bw, bestY.target.sibMax) : bestY.target.to,
                kind: bestY.target.kind
            })
        }
    } else {
        var clamped = clampBox(curX, curY, bw, bh, cw, ch, ins)
        curX = clamped.x
        curY = clamped.y
    }

    return {
        x: curX,
        y: curY,
        guides: guides
    }
}

function _overlapArea(px, py, bw, bh, others, g) {
    var area = 0
    for (var i = 0; i < others.length; i++) {
        var s = others[i]
        var ox = Math.min(px + bw, s.x + s.w + g) - Math.max(px, s.x - g)
        var oy = Math.min(py + bh, s.y + s.h + g) - Math.max(py, s.y - g)
        if (ox > 0 && oy > 0)
            area += ox * oy
    }
    return area
}

function resolveCollision(candidate, siblings, canvasW, canvasH, insets, gap) {
    var cand = candidate || ({})
    var ins = _normalizeInsets(insets)
    var cw = Math.max(0, _num(canvasW, 0))
    var ch = Math.max(0, _num(canvasH, 0))
    var bw = Math.max(0, _num(cand.w, 0))
    var bh = Math.max(0, _num(cand.h, 0))
    var g = (gap === undefined || gap === null) ? 8 : Math.max(0, _num(gap, 0))
    var others = _otherSiblings(cand, siblings)

    var start = clampBox(cand.x, cand.y, bw, bh, cw, ch, ins)
    var curX = start.x
    var curY = start.y
    var collided = false

    for (var iter = 0; iter < 4; iter++) {
        var currentArea = _overlapArea(curX, curY, bw, bh, others, g)
        if (currentArea <= 0)
            break
        collided = true

        var bestPos = null
        var bestArea = currentArea
        var bestDist = Infinity

        for (var i = 0; i < others.length; i++) {
            var s = others[i]
            var ox = Math.min(curX + bw, s.x + s.w + g) - Math.max(curX, s.x - g)
            var oy = Math.min(curY + bh, s.y + s.h + g) - Math.max(curY, s.y - g)
            if (ox <= 0 || oy <= 0)
                continue

            var nudges = [
                { x: s.x - g - bw, y: curY },
                { x: s.x + s.w + g, y: curY },
                { x: curX, y: s.y - g - bh },
                { x: curX, y: s.y + s.h + g }
            ]
            for (var n = 0; n < nudges.length; n++) {
                var c = clampBox(nudges[n].x, nudges[n].y, bw, bh, cw, ch, ins)
                if (c.x === curX && c.y === curY)
                    continue
                var area = _overlapArea(c.x, c.y, bw, bh, others, g)
                var dist = Math.abs(c.x - start.x) + Math.abs(c.y - start.y)
                if (area < bestArea - 0.01 || (Math.abs(area - bestArea) <= 0.01 && dist < bestDist)) {
                    bestArea = area
                    bestDist = dist
                    bestPos = c
                }
            }
        }

        if (bestPos === null)
            break
        curX = bestPos.x
        curY = bestPos.y
    }

    return {
        x: curX,
        y: curY,
        collided: collided
    }
}

function pushHistory(history, cursor, snapshot, limit) {
    var list = Array.isArray(history) ? history.slice() : []
    var idx = (typeof cursor === "number" && !isNaN(cursor)) ? Math.floor(cursor) : (list.length - 1)
    idx = Math.max(-1, Math.min(list.length - 1, idx))
    list = idx >= 0 ? list.slice(0, idx + 1) : []

    var serialized = JSON.stringify(snapshot)
    if (list.length > 0 && JSON.stringify(list[list.length - 1]) === serialized) {
        return {
            history: list,
            cursor: list.length - 1
        }
    }

    var cloned = serialized !== undefined ? JSON.parse(serialized) : snapshot
    list.push(cloned)

    var maxLen = (limit === undefined || limit === null) ? 40 : Math.max(1, Math.floor(_num(limit, 40)))
    if (list.length > maxLen)
        list = list.slice(list.length - maxLen)

    return {
        history: list,
        cursor: list.length - 1
    }
}

function undo(history, cursor) {
    var list = Array.isArray(history) ? history : []
    if (list.length === 0)
        return { cursor: -1, snapshot: null }
    var idx = (typeof cursor === "number" && !isNaN(cursor)) ? Math.floor(cursor) : (list.length - 1)
    if (idx <= 0)
        return { cursor: 0, snapshot: null }
    var next = Math.min(idx - 1, list.length - 1)
    return { cursor: next, snapshot: list[next] }
}

function redo(history, cursor) {
    var list = Array.isArray(history) ? history : []
    if (list.length === 0)
        return { cursor: -1, snapshot: null }
    var idx = (typeof cursor === "number" && !isNaN(cursor)) ? Math.floor(cursor) : (list.length - 1)
    if (idx >= list.length - 1)
        return { cursor: list.length - 1, snapshot: null }
    var next = Math.max(0, idx + 1)
    return { cursor: next, snapshot: list[next] }
}
