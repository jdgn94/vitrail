// Pure JS math, ASCII, physics, and state engine for Vitrail's screensaver.
// Tested offscreen without QML types; every icon name is allow-listed in kit/icons.js.
.pragma library

var STYLES = [
    { id: "random", icon: "shuffle", labelKey: "screensaver.style.random", descKey: "screensaver.style.random.desc" },
    { id: "asciiMorph", icon: "terminal", labelKey: "screensaver.style.asciiMorph", descKey: "screensaver.style.asciiMorph.desc" },
    { id: "bubbles", icon: "radio_button_checked", labelKey: "screensaver.style.bubbles", descKey: "screensaver.style.bubbles.desc" },
    { id: "stainedGlass", icon: "grid_view", labelKey: "screensaver.style.stainedGlass", descKey: "screensaver.style.stainedGlass.desc" },
    { id: "constellations", icon: "auto_awesome", labelKey: "screensaver.style.constellations", descKey: "screensaver.style.constellations.desc" },
    { id: "rainPuddle", icon: "water_drop", labelKey: "screensaver.style.rainPuddle", descKey: "screensaver.style.rainPuddle.desc" },
    { id: "aurora", icon: "graphic_eq", labelKey: "screensaver.style.aurora", descKey: "screensaver.style.aurora.desc" },
    { id: "orbits", icon: "public", labelKey: "screensaver.style.orbits", descKey: "screensaver.style.orbits.desc" },
    { id: "fireflies", icon: "blur_on", labelKey: "screensaver.style.fireflies", descKey: "screensaver.style.fireflies.desc" },
    { id: "asciiTide", icon: "waves", labelKey: "screensaver.style.asciiTide", descKey: "screensaver.style.asciiTide.desc" }
]

var CONCRETE_STYLES = [
    "asciiMorph",
    "bubbles",
    "stainedGlass",
    "constellations",
    "rainPuddle",
    "aurora",
    "orbits",
    "fireflies",
    "asciiTide"
]

function resolveStyle(style, seed) {
    if (style !== "random" && CONCRETE_STYLES.indexOf(style) >= 0)
        return style
    var index = Math.abs(Math.floor(Number(seed) || 0)) % CONCRETE_STYLES.length
    return CONCRETE_STYLES[index]
}

function _rng(seed) {
    var s = (Math.floor(Number(seed) || 1) >>> 0) || 1
    return function () {
        s = (s * 1664525 + 1013904223) >>> 0
        return s / 4294967296
    }
}

function _parseHex(hex) {
    if (typeof hex !== "string")
        return null
    var m = /^#([0-9a-fA-F]{6})$/.exec(hex.trim())
    if (!m)
        return null
    var n = parseInt(m[1], 16)
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255]
}

function _toHex(rgb) {
    function byte(v) {
        var c = Math.max(0, Math.min(255, Math.round(v)))
        return (c < 16 ? "0" : "") + c.toString(16)
    }
    return "#" + byte(rgb[0]) + byte(rgb[1]) + byte(rgb[2])
}

function _mixHex(hexA, hexB, t) {
    var a = _parseHex(hexA)
    var b = _parseHex(hexB)
    if (!a || !b)
        return hexA || hexB || "#090b10"
    return _toHex([
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t
    ])
}

function _colorOr(value, fallback) {
    return (typeof value === "string" && value.trim() !== "") ? value : fallback
}

function paletteColors(mode, theme) {
    if (mode === "mono") {
        return {
            bg: "#07080a",
            primary: "#f2f4f8",
            secondary: "#b8c0cc",
            accent: "#ffffff",
            ink: "#e8ecf2",
            muted: "#8c95a3"
        }
    }
    if (mode === "vivid") {
        return {
            bg: "#080912",
            primary: "#5ef2ff",
            secondary: "#c06cff",
            accent: "#ff72b6",
            ink: "#f4f7ff",
            muted: "#9aa5c8"
        }
    }
    var src = theme || {}
    var primary = _colorOr(src.primary, "#7aa2f7")
    var secondary = _colorOr(src.info, "#7dcfff")
    var accent = _colorOr(src.warning, _mixHex(primary, "#ffffff", 0.35))
    var ink = _colorOr(src.foreground, "#e6eaf5")
    var muted = _colorOr(src.muted, "#7b849e")
    var bgBase = _colorOr(src.background, "#0a0d14")
    var bg = _parseHex(bgBase) ? _mixHex("#05070c", bgBase, 0.25) : "#07090f"
    return {
        bg: bg,
        primary: primary,
        secondary: secondary,
        accent: accent,
        ink: ink,
        muted: muted
    }
}

// --- 3D ASCII Morph -----------------------------------------------------------

var _MORPH_RAMP = " .:-=+*#%@"
var _MORPH_PERIOD = 7.0
var _MORPH_HOLD = 4.6

function _smoothstep(edge0, edge1, x) {
    var t = Math.max(0, Math.min(1, (x - edge0) / (edge1 - edge0)))
    return t * t * (3 - 2 * t)
}

function _sampleShape(shapeIndex, u, v, time) {
    // u in [0, 1), v in [0, 1)
    var tau = Math.PI * 2
    if (shapeIndex === 0) {
        // Torus
        var a = u * tau
        var b = v * tau
        var R = 1.05
        var r = 0.42
        var ca = Math.cos(a), sa = Math.sin(a)
        var cb = Math.cos(b), sb = Math.sin(b)
        return {
            x: (R + r * cb) * ca,
            y: (R + r * cb) * sa,
            z: r * sb,
            nx: cb * ca,
            ny: cb * sa,
            nz: sb
        }
    }
    if (shapeIndex === 1) {
        // Rippled Orb (Sphere)
        var theta = u * tau
        var phi = v * Math.PI
        var sp = Math.sin(phi), cp = Math.cos(phi)
        var ct = Math.cos(theta), st = Math.sin(theta)
        var rad = 1.12 + 0.14 * Math.sin(theta * 4.0 + time * 1.4) * Math.sin(phi * 3.0)
        return {
            x: rad * sp * ct,
            y: rad * sp * st,
            z: rad * cp,
            nx: sp * ct,
            ny: sp * st,
            nz: cp
        }
    }
    if (shapeIndex === 2) {
        // 3D Cube across 6 faces
        var face = Math.min(5, Math.floor(u * 6))
        var fu = ((u * 6) - face) * 2.0 - 1.0
        var fv = v * 2.0 - 1.0
        var s = 0.92
        var x = 0, y = 0, z = 0, nx = 0, ny = 0, nz = 0
        if (face === 0) { x = s; y = fu * s; z = fv * s; nx = 1 }
        else if (face === 1) { x = -s; y = -fu * s; z = fv * s; nx = -1 }
        else if (face === 2) { y = s; x = -fu * s; z = fv * s; ny = 1 }
        else if (face === 3) { y = -s; x = fu * s; z = fv * s; ny = -1 }
        else if (face === 4) { z = s; x = fu * s; y = fv * s; nz = 1 }
        else { z = -s; x = -fu * s; y = fv * s; nz = -1 }
        return { x: x, y: y, z: z, nx: nx, ny: ny, nz: nz }
    }
    // Shape 3: Double Helix (DNA)
    var strand = u < 0.5 ? 0 : 1
    var su = strand === 0 ? u * 2.0 : (u - 0.5) * 2.0
    var h = (su * 2.0 - 1.0) * 1.35
    var twist = su * Math.PI * 3.2 + strand * Math.PI
    var tube = v * tau
    var helixR = 0.72
    var tubeR = 0.22
    var cx = Math.cos(twist) * helixR
    var cy = Math.sin(twist) * helixR
    var rx = Math.cos(twist) * Math.cos(tube)
    var ry = Math.sin(twist) * Math.cos(tube)
    var rz = Math.sin(tube)
    return {
        x: cx + rx * tubeR,
        y: cy + ry * tubeR,
        z: h + rz * tubeR,
        nx: rx,
        ny: ry,
        nz: rz
    }
}

function asciiMorphFrame(time, cols, rows) {
    var w = Math.max(1, Math.floor(cols || 60))
    var h = Math.max(1, Math.floor(rows || 24))
    var t = Number(time) || 0

    var total = w * h
    var chars = new Array(total)
    var zbuf = new Array(total)
    for (var i = 0; i < total; i++) {
        chars[i] = " "
        zbuf[i] = -1e9
    }

    var cycle = ((t / _MORPH_PERIOD) % 4 + 4) % 4
    var idxA = Math.floor(cycle) % 4
    var idxB = (idxA + 1) % 4
    var localT = (cycle - Math.floor(cycle)) * _MORPH_PERIOD
    var blend = localT > _MORPH_HOLD ? _smoothstep(_MORPH_HOLD, _MORPH_PERIOD, localT) : 0.0

    var ax = t * 0.55
    var ay = t * 0.82
    var az = t * 0.31
    var cax = Math.cos(ax), sax = Math.sin(ax)
    var cay = Math.cos(ay), say = Math.sin(ay)
    var caz = Math.cos(az), saz = Math.sin(az)

    var lx = 0.42, ly = -0.48, lz = 0.77
    var uSteps = 72
    var vSteps = 36
    var scaleX = w * 0.36
    var scaleY = h * 0.40
    var camDist = 4.2

    for (var iu = 0; iu < uSteps; iu++) {
        var u = iu / uSteps
        for (var iv = 0; iv < vSteps; iv++) {
            var v = iv / vSteps
            var pA = _sampleShape(idxA, u, v, t)
            var p = pA
            if (blend > 0.0001) {
                var pB = _sampleShape(idxB, u, v, t)
                var nmx = pA.nx + (pB.nx - pA.nx) * blend
                var nmy = pA.ny + (pB.ny - pA.ny) * blend
                var nmz = pA.nz + (pB.nz - pA.nz) * blend
                var nlen = Math.hypot(nmx, nmy, nmz) || 1
                p = {
                    x: pA.x + (pB.x - pA.x) * blend,
                    y: pA.y + (pB.y - pA.y) * blend,
                    z: pA.z + (pB.z - pA.z) * blend,
                    nx: nmx / nlen,
                    ny: nmy / nlen,
                    nz: nmz / nlen
                }
            }

            // Rotate point around X, Y, Z
            var y1 = p.y * cax - p.z * sax
            var z1 = p.y * sax + p.z * cax
            var x2 = p.x * cay + z1 * say
            var z2 = -p.x * say + z1 * cay
            var x3 = x2 * caz - y1 * saz
            var y3 = x2 * saz + y1 * caz

            // Rotate normal
            var ny1 = p.ny * cax - p.nz * sax
            var nz1 = p.ny * sax + p.nz * cax
            var nx2 = p.nx * cay + nz1 * say
            var nz2 = -p.nx * say + nz1 * cay
            var nx3 = nx2 * caz - ny1 * saz
            var ny3 = nx2 * saz + ny1 * caz

            var ooz = 1.0 / (camDist - z2)
            var sx = Math.round(w * 0.5 + x3 * ooz * scaleX * 3.0)
            var sy = Math.round(h * 0.5 - y3 * ooz * scaleY * 2.2)

            if (sx >= 0 && sx < w && sy >= 0 && sy < h) {
                var idx = sy * w + sx
                if (ooz > zbuf[idx]) {
                    zbuf[idx] = ooz
                    var lum = nx3 * lx + ny3 * ly + nz2 * lz
                    var shade = Math.max(0, Math.min(1, lum * 0.65 + 0.35))
                    var rampIdx = Math.min(_MORPH_RAMP.length - 1, Math.floor(shade * (_MORPH_RAMP.length - 1)))
                    chars[idx] = _MORPH_RAMP[rampIdx]
                }
            }
        }
    }

    var lines = new Array(h)
    for (var row = 0; row < h; row++) {
        lines[row] = chars.slice(row * w, (row + 1) * w).join("")
    }
    return lines.join("\n")
}

// --- ASCII Tide ---------------------------------------------------------------

var _TIDE_RAMP = " ·.:░▒▓╱╲"

function asciiTideFrame(time, cols, rows) {
    var w = Math.max(1, Math.floor(cols || 60))
    var h = Math.max(1, Math.floor(rows || 24))
    var t = Number(time) || 0
    var rampLen = _TIDE_RAMP.length
    var lines = new Array(h)

    for (var y = 0; y < h; y++) {
        var row = ""
        var ny = y / Math.max(1, h - 1)
        for (var x = 0; x < w; x++) {
            var nx = x / Math.max(1, w - 1)
            var w1 = Math.sin(nx * 6.2 + t * 0.9 + Math.cos(ny * 4.0 - t * 0.5))
            var w2 = Math.cos(ny * 5.4 - t * 0.7 + Math.sin(nx * 3.5 + t * 0.4))
            var w3 = Math.sin((nx + ny) * 8.0 - t * 1.15)
            var field = (w1 * 0.45 + w2 * 0.35 + w3 * 0.20) * 0.5 + 0.5
            var idx = Math.max(0, Math.min(rampLen - 1, Math.floor(field * (rampLen - 0.01))))
            row += _TIDE_RAMP[idx]
        }
        lines[y] = row
    }
    return lines.join("\n")
}

// --- Bubbles (elastic walls + pairwise collisions) ----------------------------

function createBubbles(count, width, height, seed) {
    var rand = _rng(seed)
    var w = Math.max(64, Number(width) || 800)
    var h = Math.max(64, Number(height) || 600)
    var list = []
    var n = Math.max(0, Math.floor(count || 0))
    for (var i = 0; i < n; i++) {
        var r = 18 + rand() * 34
        var x = r + rand() * Math.max(1, w - 2 * r)
        var y = r + rand() * Math.max(1, h - 2 * r)
        var angle = rand() * Math.PI * 2
        var speed = 28 + rand() * 52
        list.push({
            x: x,
            y: y,
            vx: Math.cos(angle) * speed,
            vy: Math.sin(angle) * speed,
            r: r,
            hue: rand(),
            wobblePhase: rand() * Math.PI * 2
        })
    }
    return list
}

function stepBubbles(bubbles, dt, width, height) {
    if (!bubbles || !bubbles.length)
        return bubbles
    var step = Math.max(0, Math.min(0.1, Number(dt) || 0))
    var w = Math.max(1, Number(width) || 800)
    var h = Math.max(1, Number(height) || 600)
    var i, j, b, a

    for (i = 0; i < bubbles.length; i++) {
        b = bubbles[i]
        b.x += b.vx * step
        b.y += b.vy * step
        b.wobblePhase = (b.wobblePhase || 0) + step * 2.2

        if (b.x < b.r) {
            b.x = b.r
            b.vx = Math.abs(b.vx)
        } else if (b.x > w - b.r) {
            b.x = w - b.r
            b.vx = -Math.abs(b.vx)
        }
        if (b.y < b.r) {
            b.y = b.r
            b.vy = Math.abs(b.vy)
        } else if (b.y > h - b.r) {
            b.y = h - b.r
            b.vy = -Math.abs(b.vy)
        }
    }

    for (i = 0; i < bubbles.length; i++) {
        a = bubbles[i]
        for (j = i + 1; j < bubbles.length; j++) {
            b = bubbles[j]
            var dx = b.x - a.x
            var dy = b.y - a.y
            var minDist = a.r + b.r
            var distSq = dx * dx + dy * dy
            if (distSq >= minDist * minDist)
                continue

            var dist = Math.sqrt(distSq)
            var nx = dist > 1e-6 ? dx / dist : 1.0
            var ny = dist > 1e-6 ? dy / dist : 0.0
            var overlap = minDist - dist

            var ma = Math.max(1, a.r * a.r)
            var mb = Math.max(1, b.r * b.r)
            var invMa = 1.0 / ma
            var invMb = 1.0 / mb
            var invSum = invMa + invMb

            // Positional separation proportional to inverse mass
            a.x -= nx * overlap * (invMa / invSum)
            a.y -= ny * overlap * (invMa / invSum)
            b.x += nx * overlap * (invMb / invSum)
            b.y += ny * overlap * (invMb / invSum)

            // Elastic impulse along collision normal
            var rvx = b.vx - a.vx
            var rvy = b.vy - a.vy
            var vn = rvx * nx + rvy * ny
            if (vn < 0) {
                var impulse = -2.0 * vn / invSum
                a.vx -= impulse * invMa * nx
                a.vy -= impulse * invMa * ny
                b.vx += impulse * invMb * nx
                b.vy += impulse * invMb * ny
            }
        }
    }
    return bubbles
}

// --- Fireflies (Boids) --------------------------------------------------------

function createFireflies(count, width, height, seed) {
    var rand = _rng(seed)
    var w = Math.max(64, Number(width) || 800)
    var h = Math.max(64, Number(height) || 600)
    var list = []
    var n = Math.max(0, Math.floor(count || 0))
    for (var i = 0; i < n; i++) {
        var angle = rand() * Math.PI * 2
        var speed = 24 + rand() * 36
        var depth = 0.4 + rand() * 0.6
        list.push({
            x: rand() * w,
            y: rand() * h,
            vx: Math.cos(angle) * speed,
            vy: Math.sin(angle) * speed,
            depth: depth,
            phase: rand() * Math.PI * 2,
            size: 2.2 + depth * 3.0
        })
    }
    return list
}

function stepFireflies(boids, dt, width, height) {
    if (!boids || !boids.length)
        return boids
    var step = Math.max(0, Math.min(0.1, Number(dt) || 0))
    var w = Math.max(1, Number(width) || 800)
    var h = Math.max(1, Number(height) || 600)
    var neighborDist = 110
    var sepDist = 36
    var margin = Math.min(80, Math.min(w, h) * 0.12)
    var minSpeed = 20
    var maxSpeed = 88

    for (var i = 0; i < boids.length; i++) {
        var b = boids[i]
        var sepX = 0, sepY = 0
        var aliX = 0, aliY = 0
        var cohX = 0, cohY = 0
        var neighbors = 0

        for (var j = 0; j < boids.length; j++) {
            if (i === j)
                continue
            var o = boids[j]
            var dx = o.x - b.x
            var dy = o.y - b.y
            var d = Math.hypot(dx, dy)
            if (d > 0 && d < neighborDist) {
                aliX += o.vx
                aliY += o.vy
                cohX += o.x
                cohY += o.y
                neighbors++
                if (d < sepDist) {
                    var push = (sepDist - d) / sepDist
                    sepX -= (dx / d) * push
                    sepY -= (dy / d) * push
                }
            }
        }

        var ax = sepX * 95
        var ay = sepY * 95
        if (neighbors > 0) {
            ax += ((aliX / neighbors) - b.vx) * 0.9
            ay += ((aliY / neighbors) - b.vy) * 0.9
            ax += ((cohX / neighbors) - b.x) * 0.35
            ay += ((cohY / neighbors) - b.y) * 0.35
        }

        // Gentle wander + soft edge turnback
        b.phase += step * 2.4
        ax += Math.cos(b.phase * 1.3 + i) * 18
        ay += Math.sin(b.phase * 1.1 - i) * 18

        if (b.x < margin) ax += 120 * (1 - b.x / margin)
        else if (b.x > w - margin) ax -= 120 * (1 - (w - b.x) / margin)
        if (b.y < margin) ay += 120 * (1 - b.y / margin)
        else if (b.y > h - margin) ay -= 120 * (1 - (h - b.y) / margin)

        b.vx += ax * step
        b.vy += ay * step

        var spd = Math.hypot(b.vx, b.vy)
        if (spd > maxSpeed) {
            b.vx = (b.vx / spd) * maxSpeed
            b.vy = (b.vy / spd) * maxSpeed
        } else if (spd > 1e-4 && spd < minSpeed) {
            b.vx = (b.vx / spd) * minSpeed
            b.vy = (b.vy / spd) * minSpeed
        }

        b.x = Math.max(0, Math.min(w, b.x + b.vx * step))
        b.y = Math.max(0, Math.min(h, b.y + b.vy * step))
    }
    return boids
}

// --- Constellations -----------------------------------------------------------

function createConstellations(count, width, height, seed) {
    var rand = _rng(seed)
    var w = Math.max(64, Number(width) || 800)
    var h = Math.max(64, Number(height) || 600)
    var list = []
    var n = Math.max(0, Math.floor(count || 0))
    for (var i = 0; i < n; i++) {
        var angle = rand() * Math.PI * 2
        var speed = 8 + rand() * 18
        list.push({
            x: rand() * w,
            y: rand() * h,
            vx: Math.cos(angle) * speed,
            vy: Math.sin(angle) * speed,
            r: 1.5 + rand() * 2.5,
            phase: rand() * Math.PI * 2
        })
    }
    return list
}

function stepConstellations(nodes, dt, width, height) {
    if (!nodes || !nodes.length)
        return nodes
    var step = Math.max(0, Math.min(0.1, Number(dt) || 0))
    var w = Math.max(1, Number(width) || 800)
    var h = Math.max(1, Number(height) || 600)
    for (var i = 0; i < nodes.length; i++) {
        var n = nodes[i]
        n.x += n.vx * step
        n.y += n.vy * step
        n.phase = (n.phase || 0) + step * 1.6
        if (n.x < 0) { n.x = 0; n.vx = Math.abs(n.vx) }
        else if (n.x > w) { n.x = w; n.vx = -Math.abs(n.vx) }
        if (n.y < 0) { n.y = 0; n.vy = Math.abs(n.vy) }
        else if (n.y > h) { n.y = h; n.vy = -Math.abs(n.vy) }
    }
    return nodes
}

function constellationLinks(nodes, maxDist) {
    var links = []
    if (!nodes || nodes.length < 2)
        return links
    var limit = Math.max(1, Number(maxDist) || 140)
    var limitSq = limit * limit
    for (var i = 0; i < nodes.length; i++) {
        for (var j = i + 1; j < nodes.length; j++) {
            var dx = nodes[j].x - nodes[i].x
            var dy = nodes[j].y - nodes[i].y
            var dSq = dx * dx + dy * dy
            if (dSq < limitSq) {
                var d = Math.sqrt(dSq)
                links.push({ i: i, j: j, alpha: 1.0 - d / limit })
            }
        }
    }
    return links
}

// --- Orbits (Evolving Lissajous / Harmonic Mandala) ---------------------------

function orbitPoint(t, layerIndex, cx, cy, rx, ry) {
    var layer = Number(layerIndex) || 0
    var time = Number(t) || 0
    var fx = 2.0 + layer * 0.5 + Math.sin(time * 0.03 + layer) * 0.35
    var fy = 3.0 + layer * 0.7 + Math.cos(time * 0.025 + layer * 1.7) * 0.35
    var phase = time * 0.12 + layer * 1.05
    var theta = time * (0.45 + layer * 0.08)
    var x = cx + Math.sin(fx * theta + phase) * rx
    var y = cy + Math.sin(fy * theta) * ry
    return { x: x, y: y }
}

// --- Stained Glass Seeds (Voronoi) --------------------------------------------

function createStainedSeeds(count, width, height, seed) {
    var rand = _rng(seed)
    var w = Math.max(64, Number(width) || 800)
    var h = Math.max(64, Number(height) || 600)
    var list = []
    var n = Math.max(0, Math.floor(count || 0))
    for (var i = 0; i < n; i++) {
        var angle = rand() * Math.PI * 2
        var speed = 10 + rand() * 20
        list.push({
            x: rand() * w,
            y: rand() * h,
            vx: Math.cos(angle) * speed,
            vy: Math.sin(angle) * speed,
            slot: i % 4
        })
    }
    return list
}

function stepStainedSeeds(seeds, dt, width, height) {
    if (!seeds || !seeds.length)
        return seeds
    var step = Math.max(0, Math.min(0.1, Number(dt) || 0))
    var w = Math.max(1, Number(width) || 800)
    var h = Math.max(1, Number(height) || 600)
    for (var i = 0; i < seeds.length; i++) {
        var s = seeds[i]
        s.x += s.vx * step
        s.y += s.vy * step
        if (s.x < 0) { s.x = 0; s.vx = Math.abs(s.vx) }
        else if (s.x > w) { s.x = w; s.vx = -Math.abs(s.vx) }
        if (s.y < 0) { s.y = 0; s.vy = Math.abs(s.vy) }
        else if (s.y > h) { s.y = h; s.vy = -Math.abs(s.vy) }
    }
    return seeds
}

// --- Per-Monitor Static Activation Decision -----------------------------------

function shouldActivateStaticMonitor(state, nowMs, timeoutMs) {
    if (!state || !state.enabled || state.locked || state.inhibited ||
            state.caffeine || state.pointerInside || state.active ||
            state.fullscreenBlocked === true) {
        return false
    }
    if (state.focused && state.userInputIdle !== true)
        return false
    return (Number(nowMs) - Number(state.lastActivityMs)) >= Number(timeoutMs)
}
