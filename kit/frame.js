// Screen frame geometry: the content hole, the bar slot and the exclusive
// zones, for any frame variant × bar variant × edge. Pure, so it is tested.
.pragma library

var edges = ["left", "top", "right", "bottom"]

// frame, bar: resolved variants; bar is null on a screen without a bar.
// sizes: { frame, bar, gap, radius } in px.
function layout(frame, bar, edge, sizes) {
    var side = edges.indexOf(edge) < 0 ? "left" : edge
    var border = frame.border ? sizes.frame : 0
    var radius = frame.corners ? sizes.radius : 0
    var hole = { left: border, top: border, right: border, bottom: border }
    var reserve = { left: border, top: border, right: border, bottom: border }

    if (bar && bar.docked && bar.islands) {
        // Islands rise out of a thin frame; windows still keep clear of them.
        reserve[side] = sizes.bar
    } else if (bar && bar.docked) {
        hole[side] = sizes.bar
        reserve[side] = sizes.bar
    } else if (bar) {
        reserve[side] = border + sizes.gap + sizes.bar
    }

    // Fixes the bar's inner face, measured from the screen edge.
    var start = reserve[side]

    var docked = !bar || bar.docked
    // Where cards docked into the frame (popups, the notification stack) hang
    // from: the hole, or past the islands of an islands bar.
    var dock = {}
    edges.forEach(function (name) {
        dock[name] = docked ? Math.max(hole[name], reserve[name]) : hole[name]
    })
    var floatInset = docked ? 0 : border + sizes.gap
    return {
        edge: side,
        hole: hole,
        dock: dock,
        // The bar's inner face, measured from its screen edge; tooltips use it.
        face: start,
        // The screen's rounded corners (0 without them); `fillet` is the radius
        // of the cards docked into the frame (bar islands, popups), which keeps
        // the window rounding even when the frame draws no screen corner.
        radius: radius,
        fillet: sizes.radius,
        reserve: reserve,
        bar: {
            offset: floatInset,
            margin: floatInset,
            // Docked content clears the inner corners where the frame curves;
            // an island sits in the corner, so only the frame border.
            padding: !docked ? 0 : bar && bar.islands ? border : border + radius
        }
    }
}

// Screen point for a point in the frame turned so that `edge` is on the left,
// and back. Rotations only, so arc sweeps keep their meaning.
function turn(edge, width, height, x, y) {
    switch (edge) {
    case "top": return [width - y, x]
    case "right": return [width - x, height - y]
    case "bottom": return [y, height - x]
    default: return [x, y]
    }
}

function unturn(edge, width, height, x, y) {
    switch (edge) {
    case "top": return [y, width - x]
    case "right": return [width - x, height - y]
    case "bottom": return [height - y, x]
    default: return [x, y]
    }
}

// The islands of an islands bar: one rect per slot group, in screen
// coordinates. groups = [{ at: "start" | "center" | "end", rect }] are the
// content rects of the non-empty groups; sizes = { bar, pad, inset }: the bar
// thickness, the padding around a group and the distance of the island from
// the screen edge (0 docked, frame + gap floating). merge (docked) stretches
// the first and last group to the screen ends, into the corner.
function islands(groups, edge, width, height, sizes, merge) {
    var side = edges.indexOf(edge) < 0 ? "left" : edge
    var vertical = side === "left" || side === "right"
    var length = vertical ? height : width
    return groups.map(function (group) {
        var r = group.rect
        var from = (vertical ? r.y : r.x) - sizes.pad
        var to = (vertical ? r.y + r.height : r.x + r.width) + sizes.pad
        if (merge && group.at === "start")
            from = 0
        if (merge && group.at === "end")
            to = length
        var across = side === "right" ? width - sizes.inset - sizes.bar
                   : side === "bottom" ? height - sizes.inset - sizes.bar : sizes.inset
        return vertical ? { x: across, y: from, width: sizes.bar, height: to - from }
                        : { x: from, y: across, width: to - from, height: sizes.bar }
    })
}

// How deep the tabs on one edge reach along it, between lo and hi (the hole's
// ends): the max depth over every interval, adjacent equal depths merged.
// Segments run from the far end (hi) back to the near one (lo), the way the
// edge is walked: [{ s, e, d, k }] with s < e; k is the fillet swell of the
// deepest tab there (1 = normal).
function profile(bumps, lo, hi, trackVis) {
    var cuts = [lo, hi]
    bumps.forEach(function (u) { cuts.push(Math.max(lo, u.s), Math.min(hi, u.e)) })
    cuts.sort(function (x, y) { return x - y })
    var kept = [cuts[0]]
    cuts.forEach(function (c) {
        if (c - kept[kept.length - 1] > 0.5)
            kept.push(c)
    })
    kept[kept.length - 1] = hi

    var out = []
    for (var i = kept.length - 1; i > 0; i--) {
        var mid = (kept[i - 1] + kept[i]) / 2
        var d = 0, k = 1, vis = true
        bumps.forEach(function (u) {
            if (u.s < mid && mid < u.e && (u.d > d || (u.d === d && u.k > k))) {
                d = u.d
                k = u.k
                vis = !!u.vis
            }
        })
        if (d === 0)
            vis = true
        var last = out[out.length - 1]
        if (last && Math.abs(last.d - d) < 0.01 && (!trackVis || last.vis === vis)) {
            last.s = kept[i - 1]
            last.k = Math.max(last.k, k)
        } else {
            out.push({ s: kept[i - 1], e: kept[i], d: d, k: k, vis: vis })
        }
    }
    return out.length > 0 ? out : [{ s: lo, e: hi, d: 0, k: 1, vis: true }]
}

// --- corners ----------------------------------------------------------------
// A tab spans along its edge and reaches `depth` in from that edge's hole
// line. The two ends of an edge are its `near` one (the corner the walk leaves
// it at, into `next`) and its `far` one (the corner it entered from, out of
// `prev`). See holePath's walk order: left, top, right, bottom.
function endsOf(edge, width, height, hole) {
    var horizontal = edge === "top" || edge === "bottom"
    var lo = horizontal ? hole.left : hole.top
    var hi = horizontal ? width - hole.right : height - hole.bottom
    switch (edge) {
    case "top": return { lo: lo, hi: hi, near: hi, far: lo, next: "right", prev: "left",
                         nearHigh: true, farHigh: false }
    case "right": return { lo: lo, hi: hi, near: hi, far: lo, next: "bottom", prev: "top",
                           nearHigh: true, farHigh: false }
    case "bottom": return { lo: lo, hi: hi, near: lo, far: hi, next: "left", prev: "right",
                            nearHigh: false, farHigh: true }
    default: return { lo: lo, hi: hi, near: lo, far: hi, next: "top", prev: "bottom",
                      nearHigh: false, farHigh: true }
    }
}

// The tab's span along its own edge, low to high, in screen coordinates.
function spanOf(tab) {
    var r = tab.rect
    return tab.edge === "top" || tab.edge === "bottom"
        ? [Math.min(r.x, r.x + r.width), Math.max(r.x, r.x + r.width)]
        : [Math.min(r.y, r.y + r.height), Math.max(r.y, r.y + r.height)]
}

// The line where a tab of depth d ends, away from its own edge.
function innerLine(edge, d, width, height, hole) {
    switch (edge) {
    case "bottom": return height - hole.bottom - d
    case "left": return hole.left + d
    case "right": return width - hole.right - d
    default: return hole.top + d
    }
}

// A tab's depth from its edge's hole line: full at reveal 1, and as revealed.
function depthsOf(tab, width, height, hole) {
    var r = tab.rect
    var full
    switch (tab.edge) {
    case "bottom": full = height - Math.min(r.y, r.y + r.height) - hole.bottom; break
    case "left": full = Math.max(r.x, r.x + r.width) - hole.left; break
    case "right": full = width - Math.min(r.x, r.x + r.width) - hole.right; break
    default: full = Math.max(r.y, r.y + r.height) - hole.top
    }
    var base = Math.min(full, tab.base || 0)
    var reveal = tab.reveal === undefined ? 1 : tab.reveal
    return { full: full, d: base + (full - base) * reveal }
}

// Copy of `tab` extended along its own edge to include `at` (a corner of the
// hole), preserving its depth, reveal, base and swell.
function extendTo(tab, at) {
    var r = tab.rect
    var rect
    if (tab.edge === "top" || tab.edge === "bottom") {
        var x0 = Math.min(r.x, r.x + r.width, at)
        var x1 = Math.max(r.x, r.x + r.width, at)
        rect = Qt.rect(x0, r.y, x1 - x0, r.height)
    } else {
        var y0 = Math.min(r.y, r.y + r.height, at)
        var y1 = Math.max(r.y, r.y + r.height, at)
        rect = Qt.rect(r.x, y0, r.width, y1 - y0)
    }
    return { edge: tab.edge, rect: rect, reveal: tab.reveal, base: tab.base, swell: tab.swell,
             visualiser: !!tab.visualiser }
}

// How a tab running into a corner (`near`: true for near end, false for far)
// joins any perpendicular tab(s) starting at its inner face:
// - If a touching perpendicular tab is at least as deep as this tab's width
//   from the corner (and nothing else on this edge overlaps it), this tab hands
//   the corner off and moves onto the perpendicular edge ("handoff").
// - If this tab is wider than every touching perpendicular tab (e.g. a wide bar
//   island over the notification panel or toast stack), this tab stays on its
//   own edge and those perpendicular tabs extend into the corner ("extend"), so
//   holePath joins both profiles with one concave fillet and no seam.
function cornerJoin(tab, width, height, hole, near, tabs) {
    var ends = endsOf(tab.edge, width, height, hole)
    var span = spanOf(tab)
    var dep = depthsOf(tab, width, height, hole)
    if (!(dep.d > 0.01))
        return null
    var corner = near ? ends.near : ends.far
    var high = near ? ends.nearHigh : ends.farHigh
    if (high ? span[1] < corner : span[0] > corner)
        return null
    var nearEdge = high ? span[0] : span[1]
    var depth = Math.abs(corner - nearEdge)
    if (!(depth > 0.01))
        return null

    // The perpendicular edge, its corner, and the tabs that start at this inner face.
    var other = near ? ends.next : ends.prev
    var inner = innerLine(tab.edge, dep.full, width, height, hole)
    var otherEnds = endsOf(other, width, height, hole)
    var at = near ? otherEnds.far : otherEnds.near
    var atHigh = near ? otherEnds.farHigh : otherEnds.nearHigh
    var touching = []
    var maxDepth = 0
    for (var i = 0; i < tabs.length; i++) {
        var o = tabs[i]
        if (o.edge !== other)
            continue
        var os = spanOf(o)
        if (Math.abs((atHigh ? os[1] : os[0]) - inner) >= 0.5)
            continue
        var od = depthsOf(o, width, height, hole).d
        if (!(od > 0.01))
            continue
        touching.push(i)
        if (od > maxDepth)
            maxDepth = od
    }
    if (touching.length === 0)
        return null

    if (maxDepth < depth) {
        // Another deeper tab on this edge may already occupy part of the corner.
        var avail = depth
        for (var j = 0; j < tabs.length; j++) {
            var p = tabs[j]
            if (p === tab || p.edge !== tab.edge || !(depthsOf(p, width, height, hole).d > dep.d))
                continue
            var ps = spanOf(p)
            if (high && ps[1] > nearEdge + 0.5)
                avail = Math.min(avail, corner - ps[1])
            else if (!high && ps[0] < nearEdge - 0.5)
                avail = Math.min(avail, ps[0] - corner)
        }
        if (maxDepth >= avail)
            return null
        return { kind: "extend", at: at, indices: touching }
    }

    // Another tab on this edge would lose the depth this one gives it.
    var overlapping = tabs.some(function (o) {
        if (o === tab || o.edge !== tab.edge)
            return false
        var os = spanOf(o)
        return os[0] < span[1] - 0.5 && os[1] > span[0] + 0.5
    })
    if (overlapping)
        return null

    // The corner region, as a tab of the perpendicular edge.
    var from = innerLine(tab.edge, dep.d, width, height, hole)
    var lo = Math.max(otherEnds.lo, Math.min(at, from))
    var hi = Math.min(otherEnds.hi, Math.max(at, from))
    if (!(hi - lo > 0.01))
        return null
    var rect
    switch (other) {
    case "right": rect = Qt.rect(width - hole.right - depth, lo, depth, hi - lo); break
    case "left": rect = Qt.rect(hole.left, lo, depth, hi - lo); break
    case "bottom": rect = Qt.rect(lo, height - hole.bottom - depth, hi - lo, depth); break
    default: rect = Qt.rect(lo, hole.top, hi - lo, depth)
    }
    return { kind: "handoff", other: other, rect: rect }
}

// Hole tabs with every perpendicular corner join resolved (see cornerJoin).
function corners(width, height, hole, tabs) {
    var work = tabs.slice()
    var handed = {}
    var moved = []
    for (var i = 0; i < tabs.length; i++) {
        var tab = tabs[i]
        var joins = [cornerJoin(tab, width, height, hole, true, tabs),
                     cornerJoin(tab, width, height, hole, false, tabs)]
        for (var k = 0; k < joins.length; k++) {
            var join = joins[k]
            if (!join)
                continue
            if (join.kind === "handoff" && !handed[i]) {
                handed[i] = true
                moved.push({ edge: join.other, rect: join.rect, reveal: 1, swell: tab.swell || 1,
                             visualiser: !!tab.visualiser })
                break
            }
            if (join.kind === "extend") {
                for (var m = 0; m < join.indices.length; m++) {
                    var idx = join.indices[m]
                    work[idx] = extendTo(work[idx], join.at)
                }
            }
        }
    }
    var out = []
    for (var n = 0; n < work.length; n++) {
        if (!handed[n])
            out.push(work[n])
    }
    return out.concat(moved)
}

// SVG outline of the content hole. Each tab { edge, rect, reveal } is the
// screen rect of a card docked on that edge (a bar popup, the notification
// stack, an island of the bar): the hole bends around it, so the frame grows
// a rounded tongue joined to the edge by concave fillets. reveal (0..1, may
// overshoot a little) scales its depth past `base` (px, default 0: the depth
// it starts from, e.g. the island it grows out of); swell (default 1)
// multiplies the radius of its fillets. Tabs on one edge may overlap (a popup rising out of an
// island): they merge into a depth profile and every step of it is rounded,
// the corner at the shallower depth bending like a base fillet, the one at
// the deeper depth like a tab corner. A profile flush with an end of its edge
// takes that corner and joins the perpendicular edge too. `fillet` is the
// radius of the tabs' fillets (default: `radius`), so a screen without rounded
// corners still rounds the cards docked into it like the windows.
function holePath(width, height, hole, radius, tabs, fillet, visualiser) {
    var R = radius
    var F = fillet === undefined ? R : fillet
    var visActive = !!(visualiser && visualiser.active
                       && visualiser.edges && visualiser.edges.length > 0
                       && Number(visualiser.maxDepth) > 0)
    var visEdges = visActive ? visualiser.edges : []
    var frames = {}
    var bumps = {}

    tabs = corners(width, height, hole, tabs || [])
    var profiles = {}
    var out = []

    function n(v) { return String(Math.round(v * 100) / 100) }

    // Every edge is walked in its own turned frame, where it is the left
    // side and the walk runs up it: left, top, right, bottom is clockwise.
    edges.forEach(function (side, at) {
        var turned = side === "top" || side === "bottom"
        frames[side] = {
            w: turned ? height : width, h: turned ? width : height,
            l: hole[side], t: hole[edges[(at + 1) % 4]],
            r: hole[edges[(at + 2) % 4]], b: hole[edges[(at + 3) % 4]]
        }
        bumps[side] = []
    })

    ;(tabs || []).forEach(function (tab) {
        var side = edges.indexOf(tab.edge) < 0 ? "left" : tab.edge
        var k = frames[side]
        var a = unturn(side, width, height, tab.rect.x, tab.rect.y)
        var z = unturn(side, width, height, tab.rect.x + tab.rect.width, tab.rect.y + tab.rect.height)
        var full = Math.max(a[0], z[0]) - k.l
        var base = Math.min(full, tab.base || 0)
        var d = base + (full - base) * (tab.reveal === undefined ? 1 : tab.reveal)
        var s = Math.min(a[1], z[1]), e = Math.max(a[1], z[1])
        if (d > 0 && e > s)
            bumps[side].push({ d: d, s: s, e: e, k: tab.swell || 1, vis: !!tab.visualiser })
    })

    edges.forEach(function (side) {
        var k = frames[side]
        profiles[side] = profile(bumps[side], k.t, k.h - k.b, visActive)
    })

    function visibleLen(pSegs, pPrevEnd, pNext0, idx) {
        var s = pSegs[idx]
        var len = s.e - s.s
        if (idx === 0 && s.d > 0 && pPrevEnd.d > 0)
            len -= pPrevEnd.d
        if (idx === pSegs.length - 1 && s.d > 0 && pNext0.d > 0)
            len -= pNext0.d
        return Math.max(0, len)
    }

    var cornerF0 = [0, 0, 0, 0]
    var cornerF1 = [0, 0, 0, 0]
    var cornerFc = [0, 0, 0, 0]

    edges.forEach(function (side, at) {
        var k = frames[side]
        var segs = profiles[side]
        var prev = profiles[edges[(at + 3) % 4]]
        var prevEnd = prev[prev.length - 1]
        var next = profiles[edges[(at + 1) % 4]]
        var next0 = next[0]
        var end = segs[segs.length - 1]
        var farShared = segs[0].d > 0 && prevEnd.d > 0
        var nearShared = end.d > 0 && next0.d > 0

        if (segs[0].d > 0 && !farShared)
            cornerF0[at] = k.b > 0 || R > 0 ? Math.min(F * segs[0].k, segs[0].d) : 0

        if (nearShared) {
            var nextNext = profiles[edges[(at + 2) % 4]]
            var endRoom = visibleLen(segs, prevEnd, next0, segs.length - 1)
            var nextRoom = visibleLen(next, end, nextNext[0], 0)
            if (segs.length > 1 || farShared || k.b > 0 || R > 0)
                endRoom /= 2
            if (next.length > 1 || (next.length === 1 && next[0].d > 0 && nextNext[0].d > 0)
                    || frames[edges[(at + 1) % 4]].t > 0 || R > 0)
                nextRoom /= 2
            var fc = Math.min(F * Math.max(end.k, next0.k), endRoom, nextRoom)
            if (k.t === 0 && R === 0)
                fc = Math.min(fc, next0.d)
            if (k.l === 0 && R === 0)
                fc = Math.min(fc, end.d)
            cornerFc[at] = Math.max(0, fc)
        } else if (end.d > 0) {
            cornerF1[at] = k.t > 0 || R > 0 ? Math.min(F * end.k, end.d) : 0
        }
    })

    function emitVisSegment(side, k, seg, yStart, yEnd, pt, line, arc) {
        if (!visActive || visEdges.indexOf(side) < 0 || !seg.vis || (yStart - yEnd) <= 12)
            return
        var l = k.l, t = k.t, h = k.h, b = k.b
        var baseX = l + seg.d
        var maxAmp = Math.min(Number(visualiser.maxDepth) || 0, Math.max(0, k.w * 0.38 - baseX))
        if (!(maxAmp > 0))
            return
        var vals = visualiser.values || []
        var mirror = side === "right" || side === "bottom"
        var edgeLen = Math.max(1, (h - b) - t)

        if (visualiser.style === "bars") {
            var refLen = Math.max(width, height)
            var baseBars = Math.max(8, Math.floor(visualiser.bars || 64))
            var edgeBars = Math.max(6, Math.round(baseBars * edgeLen / Math.max(1, refLen)))
            var cell = edgeLen / edgeBars
            var coverage = Math.max(0.2, Math.min(0.85, Number(visualiser.coverage) || 0.52))
            var barW = Math.max(2, cell * coverage)
            var gap = Math.max(1, cell - barW)
            var endPad = Math.min(gap / 2, 1)
            var taper = Math.max(1, Math.min(cell * 1.25, 24))

            out.push(line(baseX, yStart))
            for (var bi = edgeBars - 1; bi >= 0; bi--) {
                var cy0 = t + bi * cell + (cell - barW) / 2
                var cy1 = cy0 + barW
                if (cy0 < yEnd + endPad || cy1 > yStart - endPad)
                    continue
                var idx = edgeBars > 1 && vals.length > 0
                          ? Math.round(bi * (vals.length - 1) / (edgeBars - 1)) : 0
                if (mirror && vals.length > 0)
                    idx = vals.length - 1 - idx
                var lvl = vals.length > 0 ? clamp(Number(vals[idx]) || 0, 0, 100) / 100 : 0
                var cyMid = (cy0 + cy1) / 2
                var distEnd = Math.min(yStart - cyMid, cyMid - yEnd)
                var env = distEnd >= taper ? 1 : (0.55 + 0.45 * clamp(distEnd / taper, 0, 1))
                var amp = lvl * maxAmp * env
                if (amp < 1.5)
                    continue
                var rTip = Math.max(0, Math.min(barW / 2, amp * 0.55))
                var rBase = Math.max(0, Math.min(gap / 2, amp - rTip, 4, yStart - cy1, cy0 - yEnd))
                out.push(line(baseX, cy1 + rBase))
                if (rBase > 0.1)
                    out.push(arc(rBase, 1, baseX + rBase, cy1))
                out.push(line(baseX + amp - rTip, cy1))
                if (rTip > 0.1)
                    out.push(arc(rTip, 0, baseX + amp, cy1 - rTip))
                out.push(line(baseX + amp, cy0 + rTip))
                if (rTip > 0.1)
                    out.push(arc(rTip, 0, baseX + amp - rTip, cy0))
                out.push(line(baseX + rBase, cy0))
                if (rBase > 0.1)
                    out.push(arc(rBase, 1, baseX, cy0 - rBase))
            }
            return
        }

        // Smooth horizon wave contour: rises and lands tangent at amp === 0.
        var span = yStart - yEnd
        var count = Math.max(6, Math.min(Math.max(12, vals.length || 32), Math.round(span / 22)))
        var taperLen = Math.max(8, Math.min(32, span * 0.14))
        var pts = []
        for (var hi = 0; hi < count; hi++) {
            var y = yStart - span * (hi / (count - 1))
            var u = clamp((y - t) / edgeLen, 0, 1)
            if (mirror)
                u = 1 - u
            var raw = 0
            if (vals.length === 1) {
                raw = Number(vals[0]) || 0
            } else if (vals.length > 1) {
                var pos = u * (vals.length - 1)
                var i0 = Math.floor(pos)
                var i1 = Math.min(vals.length - 1, i0 + 1)
                var frac = pos - i0
                raw = (Number(vals[i0]) || 0) * (1 - frac) + (Number(vals[i1]) || 0) * frac
            }
            var hLvl = clamp(raw, 0, 100) / 100
            var hDist = Math.min(yStart - y, y - yEnd)
            var hEnv = smoothstep(clamp(hDist / taperLen, 0, 1))
            pts.push({ x: baseX + hLvl * maxAmp * hEnv, y: y })
        }
        out.push(line(baseX, yStart))
        for (var qi = 0; qi < pts.length - 1; qi++) {
            var mx = (pts[qi].x + pts[qi + 1].x) / 2
            var my = (pts[qi].y + pts[qi + 1].y) / 2
            out.push("Q" + pt(pts[qi].x, pts[qi].y) + " " + pt(mx, my))
        }
        out.push(line(baseX, yEnd))
    }

    edges.forEach(function (side, at) {
        var k = frames[side]
        var l = k.l, t = k.t, h = k.h, b = k.b
        var segs = profiles[side]
        var prev = profiles[edges[(at + 3) % 4]]
        var prevEnd = prev[prev.length - 1]
        var next = profiles[edges[(at + 1) % 4]]
        var next0 = next[0]
        var end = segs[segs.length - 1]
        var farShared = segs[0].d > 0 && prevEnd.d > 0
        var nearShared = end.d > 0 && next0.d > 0
        function pt(x, y) { var p = turn(side, width, height, x, y); return n(p[0]) + " " + n(p[1]) }
        function line(x, y) { return "L" + pt(x, y) }
        function arc(rad, sweep, x, y) { return "A" + n(rad) + " " + n(rad) + " 0 0 " + sweep + " " + pt(x, y) }

        var stepRFrom = []
        var stepRTo = []
        var edge = l === 0 && R === 0
        for (var si = 0; si + 1 < segs.length; si++) {
            var sFrom = segs[si], sTo = segs[si + 1]
            var sFromLen = visibleLen(segs, prevEnd, next0, si)
            var sToLen = visibleLen(segs, prevEnd, next0, si + 1)
            var sRad = Math.max(0, Math.min(F * Math.max(sFrom.k, sTo.k), Math.abs(sTo.d - sFrom.d) / 2,
                                            sFromLen / 2, sToLen / 2))
            stepRFrom.push(sFrom.d === 0 && edge ? 0 : sRad)
            stepRTo.push(sTo.d === 0 && edge ? 0 : sRad)
        }

        var yStart0 = farShared ? h - b - prevEnd.d - cornerFc[(at + 3) % 4]
                    : segs[0].d > 0 ? h - b - cornerF0[at]
                    : prevEnd.d > 0 ? h - b - prevEnd.d - cornerF1[(at + 3) % 4]
                    : h - b - R
        var nearEndY = nearShared ? t + next0.d + cornerFc[at]
                     : end.d > 0 ? t + cornerF1[at]
                     : next0.d > 0 ? t + next0.d + cornerF0[(at + 1) % 4]
                     : t + R

        // A profile that starts at the far end takes the corner into the edge,
        // unless the previous edge already joined it via a shared corner fillet.
        // With no frame border and square screen corners that corner is the
        // screen's own, so it stays square too.
        if (segs[0].d > 0 && !farShared) {
            var f0 = cornerF0[at]
            out.push(line(l + segs[0].d + f0, h - b), arc(f0, 1, l + segs[0].d, h - b - f0))
        }

        emitVisSegment(side, k, segs[0], yStart0, segs.length > 1 ? segs[0].s + stepRFrom[0] : nearEndY,
                       pt, line, arc)

        // Each step between two segments: up to the deeper one, or back.
        for (var i = 0; i + 1 < segs.length; i++) {
            var from = segs[i], to = segs[i + 1]
            var p = from.s
            // The corner at the hole line is on the screen edge when there is no
            // frame border and no rounded screen corner: it stays square.
            var rFrom = stepRFrom[i]
            var rTo = stepRTo[i]
            if (to.d > from.d)
                out.push(line(l + from.d, p + rFrom), arc(rFrom, 1, l + from.d + rFrom, p),
                         line(l + to.d - rTo, p), arc(rTo, 0, l + to.d, p - rTo))
            else
                out.push(line(l + from.d, p + rFrom), arc(rFrom, 0, l + from.d - rFrom, p),
                         line(l + to.d + rTo, p), arc(rTo, 1, l + to.d, p - rTo))
            emitVisSegment(side, k, to, p - rTo, i + 2 < segs.length ? to.s + stepRFrom[i + 1] : nearEndY,
                           pt, line, arc)
        }

        // Two perpendicular tabs meeting at this corner join at their inner
        // faces with one concave fillet; otherwise a single tab takes the corner.
        if (nearShared) {
            var fc = cornerFc[at]
            out.push(line(l + end.d, t + next0.d + fc), arc(fc, 1, l + end.d + fc, t + next0.d))
        } else if (end.d > 0) {
            var f1 = cornerF1[at]
            out.push(line(l + end.d, t + f1), arc(f1, 1, l + end.d + f1, t))
        }

        // The corner into the next edge, unless a profile on either side took it.
        if (end.d <= 0 && next0.d <= 0)
            out.push(line(l, t + R), arc(R, 1, l + R, t))
    })

    out[0] = "M" + out[0].slice(1)
    out.push("Z")
    return out.join(" ")
}

// Where a bar popup starts along the bar, between the hole ends lo and hi:
// centred on its anchor. Docked, one that would come within a corner and a
// fillet of an end snaps flush to it; floating, it keeps a gap from both.
function popupAlong(anchor, size, lo, hi, docked, gap, radius) {
    var min = docked ? lo : lo + gap
    var max = docked ? hi - size : hi - size - gap
    var at = Math.max(min, Math.min(anchor - size / 2, max))
    if (docked && at < min + 2 * radius)
        return min
    if (docked && at > max - 2 * radius)
        return max
    return at
}

// Where a w x h card sits beside `card` (a screen rect), toward the inside of
// the screen from the bar's edge, `gap` clear of it, and along the bar centred
// on `anchor` (a screen point) within the hole's insets like popupAlong.
function besideAt(edge, card, w, h, anchor, hole, gap, width, height) {
    var x = popupAlong(anchor.x, w, hole.left, width - hole.right, false, gap, 0)
    var y = popupAlong(anchor.y, h, hole.top, height - hole.bottom, false, gap, 0)
    switch (edge) {
    case "bottom": return { x: x, y: card.y - gap - h }
    case "left": return { x: card.x + card.width + gap, y: y }
    case "right": return { x: card.x - gap - w, y: y }
    default: return { x: x, y: card.y + card.height + gap }
    }
}

// Where the notification stack sits for a position such as "top-right".
// Docked, flush with the hole, as a tab of the frame on its top or bottom
// edge; floating, a gap inside the space the bar and the frame leave. On an
// islands bar (islands: its screen rects) a stack that overlaps no island
// hangs from the thin frame instead of below the island strip.
function stackRect(position, width, height, w, h, layout, docked, gap, islands) {
    var parts = position.split("-")
    var vertical = parts[0] === "bottom" ? "bottom" : "top"
    var across = parts[1] === "left" || parts[1] === "center" ? parts[1] : "right"
    var bounds = docked ? layout.dock : layout.reserve
    var g = docked ? 0 : gap
    var x = across === "left" ? bounds.left + g
          : across === "right" ? width - bounds.right - g - w
          : bounds.left + (width - bounds.left - bounds.right - w) / 2
    var y = vertical === "top" ? bounds.top + g : height - bounds.bottom - g - h
    if (docked && islands && islands.length > 0 && layout.dock[vertical] > layout.hole[vertical]
            && !islands.some(function (r) { return r.x < x + w && r.x + r.width > x }))
        y = vertical === "top" ? layout.hole.top : height - layout.hole.bottom - h
    return { x: x, y: y, edge: vertical }
}

// --- liquid motion ------------------------------------------------------------
// A popup (or the notification stack) opens like a drop of liquid in glass and
// as a short smooth fade in solid. Both are functions of one timeline t (0
// closed .. 1 open), so the same curves run backwards when it closes, and a
// preview can freeze any frame. p are the tokens of the motion (tokens.js).

function clamp(x, lo, hi) {
    return Math.max(lo, Math.min(hi, x))
}

function outCubic(x) {
    var u = 1 - x
    return 1 - u * u * u
}

function outBack(x, overshoot) {
    var u = x - 1
    return 1 + (overshoot + 1) * u * u * u + overshoot * u * u
}

function smoothstep(x) {
    return x * x * (3 - 2 * x)
}

// What the shape does at time t:
//   reveal  depth of a docked tab, 0..1 with a small spring overshoot
//   grow    the same for a floating card (1 in solid, which only fades)
//   spread  how far its length along the bar has stretched from the button
//   swell   multiplier of the fillet radius (surface tension)
//   pull    extra distance (in gaps) a floating card detaches while moving
//   bond    thickness of the neck that joins a floating card to its bar, 0
//           once it has snapped
//   content opacity of what is inside; it waits for the shape
//   fade, scale, shift   whole-card opacity, scale and slide (px, towards the
//           bar) of the solid motion
//   stretch how far a card in motion reaches ahead of itself (see liquidRect)
function liquid(t, p) {
    var x = clamp(t, 0, 1)
    var bell = Math.sin(Math.PI * clamp(x / p.swellEnd, 0, 1))
    var reveal = outBack(x, p.overshoot)
    return {
        reveal: reveal,
        grow: reveal,
        spread: outCubic(clamp(x / p.spreadEnd, 0, 1)),
        swell: 1 + p.swell * bell,
        pull: p.pull * bell,
        bond: 1 - smoothstep(clamp(x / p.snapAt, 0, 1)),
        content: smoothstep(clamp((x - p.contentAt) / (1 - p.contentAt), 0, 1)),
        fade: 1,
        scale: 1,
        shift: 0,
        stretch: p.stretch
    }
}

function smooth(t, p) {
    var x = clamp(t, 0, 1)
    var eased = outCubic(x)
    return {
        reveal: eased,
        grow: 1,
        spread: 1,
        swell: 1,
        pull: 0,
        bond: 0,
        content: smoothstep(clamp((x - p.contentAt) / (1 - p.contentAt), 0, 1)),
        fade: smoothstep(x),
        scale: p.scale + (1 - p.scale) * eased,
        shift: p.shift * (1 - eased),
        stretch: p.stretch
    }
}

function isVertical(edge) {
    return edge === "left" || edge === "right"
}

// The card rect with its length along the bar (the bar edge) stretched
// `spread` of the way from the button's rect to its own; a card still gliding
// to a new button (lag = where it is going - where it is, px along the bar)
// reaches ahead of itself by lag * stretch. No button: it starts as a point at
// its centre.
function liquidRect(rect, edge, origin, spread, lag, stretch) {
    var v = isVertical(edge)
    var s = v ? rect.y : rect.x, len = v ? rect.height : rect.width
    var from = origin ? (v ? origin.y : origin.x) : s + len / 2
    var fromLen = origin ? (v ? origin.height : origin.width) : 0
    var a = from + (s - from) * spread
    var l = fromLen + (len - fromLen) * spread
    var reach = lag * stretch
    if (reach < 0) {
        a += reach
        l -= reach
    } else {
        l += reach
    }
    return v ? Qt.rect(rect.x, a, rect.width, l) : Qt.rect(a, rect.y, l, rect.height)
}

// A floating card while it moves: `rect` is where it rests, `gap` the distance
// of its near face from the bar's face. Liquid, it leaves the bar face as a
// drop (its depth and distance grow with look.grow, it detaches further than
// rest while look.pull is up); solid, it keeps its size and slides in from the
// bar, scaled down.
function floatRect(rect, edge, origin, look, gap, lag) {
    var v = isVertical(edge)
    var along = liquidRect(rect, edge, origin, look.spread, lag, look.stretch)
    var dir = edge === "right" || edge === "bottom" ? -1 : 1
    var d0 = v ? along.x : along.y
    var dl = v ? along.width : along.height
    var near = dir > 0 ? d0 : d0 + dl
    var face = near - dir * gap
    var start = face + dir * (gap * (look.grow + look.pull) - look.shift)
    var length = Math.max(0, dl * look.grow * look.scale)
    var lo = dir > 0 ? start : start - length
    var a0 = v ? along.y : along.x
    var al = v ? along.height : along.width
    var shrink = al * (1 - look.scale) / 2
    a0 += shrink
    al -= 2 * shrink
    return v ? Qt.rect(lo, a0, length, al) : Qt.rect(a0, lo, al, length)
}

// The liquid neck between the island (or bar) a floating card came out of and
// the card: an hourglass whose waist thins with bond (1 = as wide as the faces
// allow, 0 = snapped). Null when there is no neck to draw. Returns
// { path, sides, waist, width, length }: the closed outline and the two
// concave sides (to stroke the glass edge), in screen coordinates.
function neck(width, height, edge, island, card, bond, radius) {
    if (bond <= 0.01)
        return null
    var side = edges.indexOf(edge) < 0 ? "left" : edge
    function span(r) {
        var a = unturn(side, width, height, r.x, r.y)
        var z = unturn(side, width, height, r.x + r.width, r.y + r.height)
        return { x0: Math.min(a[0], z[0]), x1: Math.max(a[0], z[0]),
                 y0: Math.min(a[1], z[1]), y1: Math.max(a[1], z[1]) }
    }
    var i = span(island), c = span(card)
    var from = i.x1, to = c.x0
    // The neck leaves the straight part of both faces (a corner radius in), or
    // a quarter of the overlap in when the island is narrow.
    var from0 = Math.max(i.y0, c.y0), to0 = Math.min(i.y1, c.y1)
    var inset = Math.min(radius, (to0 - from0) / 4)
    var lo = from0 + inset, hi = to0 - inset
    if (to - from < 0.5 || hi - lo < 1)
        return null
    var mid = (lo + hi) / 2
    var half = (hi - lo) / 2 * (0.5 + 0.5 * bond)
    var waist = half * bond
    var bow = 2 * waist - half
    var centre = (from + to) / 2
    function n(v) { return String(Math.round(v * 100) / 100) }
    function pt(x, y) { var p = turn(side, width, height, x, y); return n(p[0]) + " " + n(p[1]) }
    var upper = "M" + pt(from, mid - half) + " Q" + pt(centre, mid - bow) + " " + pt(to, mid - half)
    var lower = "M" + pt(from, mid + half) + " Q" + pt(centre, mid + bow) + " " + pt(to, mid + half)
    var path = upper + " L" + pt(to, mid + half) + " Q" + pt(centre, mid + bow) + " " + pt(from, mid + half) + " Z"
    return { path: path, sides: [upper, lower], waist: 2 * waist, width: 2 * half, length: to - from }
}

// The launch drop is one winding-filled outline: a circle at its birth point,
// a cubic neck along the centres (including diagonals), and a rounded mass
// whose straight sides bow with surface tension. The subpaths overlap inside
// the same fill, so there is no translucent seam and no axis-overlap rule.
function goo(origin, mass, bond, radius, swell) {
    var o = origin || ({ x: 0, y: 0, width: 0, height: 0 })
    var m = mass || ({ x: 0, y: 0, width: 0, height: 0 })
    var k = 0.552284749831
    function number(value, fallback) {
        var parsed = Number(value)
        return isFinite(parsed) ? parsed : fallback
    }
    function n(value) { return String(Math.round(value * 100) / 100) }
    function p(x, y) { return n(x) + " " + n(y) }

    function circle(box) {
        if (!(box.width > 0) || !(box.height > 0))
            return ""
        var rx = box.width / 2, ry = box.height / 2
        var cx = box.x + rx, cy = box.y + ry
        return "M" + p(cx, cy - ry)
               + " C" + p(cx + k * rx, cy - ry) + " " + p(cx + rx, cy - k * ry) + " " + p(cx + rx, cy)
               + " C" + p(cx + rx, cy + k * ry) + " " + p(cx + k * rx, cy + ry) + " " + p(cx, cy + ry)
               + " C" + p(cx - k * rx, cy + ry) + " " + p(cx - rx, cy + k * ry) + " " + p(cx - rx, cy)
               + " C" + p(cx - rx, cy - k * ry) + " " + p(cx - k * rx, cy - ry) + " " + p(cx, cy - ry) + " Z"
    }

    function blob(box) {
        if (!(box.width > 0) || !(box.height > 0))
            return ""
        var x = box.x, y = box.y, w = box.width, h = box.height
        var r = Math.max(0, Math.min(number(radius, 0), w / 2, h / 2))
        var bow = Math.min(w, h) * 0.08 * Math.max(0, number(swell, 1) - 1)
        var top = w - 2 * r, side = h - 2 * r
        return "M" + p(x + r, y)
               + " C" + p(x + r + top / 3, y - bow) + " " + p(x + w - r - top / 3, y - bow) + " " + p(x + w - r, y)
               + " C" + p(x + w - r + k * r, y) + " " + p(x + w, y + r - k * r) + " " + p(x + w, y + r)
               + " C" + p(x + w + bow, y + r + side / 3) + " " + p(x + w + bow, y + h - r - side / 3) + " " + p(x + w, y + h - r)
               + " C" + p(x + w, y + h - r + k * r) + " " + p(x + w - r + k * r, y + h) + " " + p(x + w - r, y + h)
               + " C" + p(x + w - r - top / 3, y + h + bow) + " " + p(x + r + top / 3, y + h + bow) + " " + p(x + r, y + h)
               + " C" + p(x + r - k * r, y + h) + " " + p(x, y + h - r + k * r) + " " + p(x, y + h - r)
               + " C" + p(x - bow, y + h - r - side / 3) + " " + p(x - bow, y + r + side / 3) + " " + p(x, y + r)
               + " C" + p(x, y + r - k * r) + " " + p(x + r - k * r, y) + " " + p(x + r, y) + " Z"
    }

    function bridge() {
        var strength = clamp(number(bond, 0), 0, 1)
        var ox = o.x + o.width / 2, oy = o.y + o.height / 2
        var mx = m.x + m.width / 2, my = m.y + m.height / 2
        var dx = mx - ox, dy = my - oy
        var distance = Math.sqrt(dx * dx + dy * dy)
        if (strength <= 0.01 || distance < 0.5 || !(o.width > 0) || !(o.height > 0)
                || !(m.width > 0) || !(m.height > 0))
            return null
        var ux = dx / distance, uy = dy / distance
        var nx = uy, ny = -ux
        var r0 = Math.min(o.width, o.height) / 2
        var tx = Math.abs(ux) > 0.0001 ? (m.width / 2) / Math.abs(ux) : Infinity
        var ty = Math.abs(uy) > 0.0001 ? (m.height / 2) / Math.abs(uy) : Infinity
        var edge = Math.min(tx, ty)
        var startAt = r0 * 0.45
        var endAt = Math.max(0, edge - Math.min(number(radius, 0), edge) * 0.6)
        var length = distance - startAt - endAt
        if (length < 0.5)
            return null
        var sx = ox + ux * startAt, sy = oy + uy * startAt
        var ex = mx - ux * endAt, ey = my - uy * endAt
        var from = Math.max(0.5, r0 * (0.35 + 0.45 * strength))
        var to = Math.max(from * 0.5, Math.min(number(radius, 0), Math.min(m.width, m.height) * 0.25)
                                    * (0.5 + 0.5 * strength))
        var waist = Math.min(from, to) * strength * 0.55
        var c1 = length * 0.38, c2 = length * 0.62
        var path = "M" + p(sx + nx * from, sy + ny * from)
                   + " C" + p(sx + ux * c1 + nx * waist, sy + uy * c1 + ny * waist)
                   + " " + p(sx + ux * c2 + nx * waist, sy + uy * c2 + ny * waist)
                   + " " + p(ex + nx * to, ey + ny * to)
                   + " L" + p(ex - nx * to, ey - ny * to)
                   + " C" + p(sx + ux * c2 - nx * waist, sy + uy * c2 - ny * waist)
                   + " " + p(sx + ux * c1 - nx * waist, sy + uy * c1 - ny * waist)
                   + " " + p(sx - nx * from, sy - ny * from) + " Z"
        return { path: path, length: length, waist: 2 * waist,
                 angle: Math.atan2(dy, dx) }
    }

    var originPath = circle(o)
    var massPath = blob(m)
    var neck = bridge()
    return { originPath: originPath, massPath: massPath, neck: neck,
             path: massPath + (neck ? " " + originPath + " " + neck.path : "") }
}

// The rect nearest to a screen point: the one under it, else the closest.
function nearestRect(rects, x, y) {
    var best = null, far = Infinity
    rects.forEach(function (r) {
        var dx = Math.max(r.x - x, 0, x - (r.x + r.width))
        var dy = Math.max(r.y - y, 0, y - (r.y + r.height))
        var d = dx * dx + dy * dy
        if (d < far) {
            far = d
            best = r
        }
    })
    return best
}

// Where a tooltip of w x h sits for a bar element (`target`, a screen rect):
// `offset` past the screen edge (the bar's inner face) plus a gap, on the side
// away from the bar's edge, centred on the element along the bar and kept a
// gap inside the screen.
function tooltipAt(edge, target, w, h, offset, gap, width, height) {
    var along = function (centre, size, extent) {
        return Math.max(gap, Math.min(centre - size / 2, extent - size - gap))
    }
    var x = along(target.x + target.width / 2, w, width)
    var y = along(target.y + target.height / 2, h, height)
    switch (edge) {
    case "bottom": return { x: x, y: height - offset - gap - h }
    case "left": return { x: offset + gap, y: y }
    case "right": return { x: width - offset - gap - w, y: y }
    default: return { x: x, y: offset + gap }
    }
}
