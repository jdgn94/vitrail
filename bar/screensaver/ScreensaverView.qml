pragma ComponentBehavior: Bound
import QtQuick
import "../kit"
import "screensaver.js" as Screensaver

// Pure QtQuick multi-style screensaver renderer: shaders (rainPuddle, aurora),
// 2D Canvas (bubbles, stainedGlass, constellations, orbits, fireflies), and
// monospace ASCII grids (asciiMorph, asciiTide) with a drifting clock and wake handler.
Item {
    id: root

    property bool active: false
    property bool interactive: true
    property string style: "asciiMorph"
    property int seed: 1
    property string paletteMode: "theme"
    property real speed: 1.0
    property bool showClock: true
    property string snapshotPath: ""
    property string wallpaperPath: ""
    property string monoFont: "monospace"
    property var strings: ({})
    property date now: new Date()

    readonly property string resolvedStyle: Screensaver.resolveStyle(root.style, root.seed)
    readonly property var colors: Screensaver.paletteColors(root.paletteMode, {
        primary: String(VitrailTokens.color("primary", "#7aa2f7")),
        info: String(VitrailTokens.color("info", "#7dcfff")),
        warning: String(VitrailTokens.color("warning", "#e0af68")),
        foreground: String(VitrailTokens.color("foreground", "#e6eaf5")),
        muted: String(VitrailTokens.color("muted", "#7b849e")),
        background: String(VitrailTokens.color("surface", "#0a0d14")),
        surface: String(VitrailTokens.color("surface", "#0a0d14"))
    })

    readonly property bool isAscii: root.resolvedStyle === "asciiMorph" || root.resolvedStyle === "asciiTide"
    readonly property bool isCanvas: root.resolvedStyle === "bubbles"
                                     || root.resolvedStyle === "stainedGlass"
                                     || root.resolvedStyle === "constellations"
                                     || root.resolvedStyle === "orbits"
                                     || root.resolvedStyle === "fireflies"

    readonly property int asciiPixelSize: Math.max(8, Math.min(18, Math.floor(Math.min(Math.max(100, root.width) / 52, Math.max(80, root.height) / 28))))
    readonly property int asciiCols: Math.max(24, Math.min(110, Math.floor(Math.max(100, root.width) / (root.asciiPixelSize * 0.62))))
    readonly property int asciiRows: Math.max(12, Math.min(48, Math.floor(Math.max(80, root.height) / (root.asciiPixelSize * 1.05))))
    readonly property bool compactHud: root.width < 500

    property real elapsed: 0
    property real asciiAccum: 0
    property string asciiText: ""

    property var bubblesState: []
    property var firefliesState: []
    property var constellationsState: []
    property var stainedState: []
    property bool orbitsCleared: false
    property real stateWidth: 0
    property real stateHeight: 0
    property string stateStyle: ""
    property int stateSeed: -1

    signal wakeRequested()

    function t(key) {
        var value = root.strings ? root.strings[key] : undefined
        return value === undefined ? key : value
    }

    function hexToRgba(hex, alpha) {
        var s = String(hex || "#07090f").trim()
        var m = /^#([0-9a-fA-F]{6})$/.exec(s)
        if (!m) {
            var c = Qt.color(s)
            return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + alpha + ")"
        }
        var n = parseInt(m[1], 16)
        return "rgba(" + ((n >> 16) & 255) + "," + ((n >> 8) & 255) + "," + (n & 255) + "," + alpha + ")"
    }

    function updateAscii(force) {
        if (!root.isAscii)
            return
        if (!force && root.asciiAccum < 0.042)
            return
        root.asciiAccum = 0
        var tScaled = root.elapsed * Math.max(0.1, root.speed)
        root.asciiText = root.resolvedStyle === "asciiTide"
                         ? Screensaver.asciiTideFrame(tScaled, root.asciiCols, root.asciiRows)
                         : Screensaver.asciiMorphFrame(tScaled, root.asciiCols, root.asciiRows)
    }

    function ensureCanvasState() {
        var w = Math.max(64, root.width)
        var h = Math.max(64, root.height)
        if (root.stateWidth === w && root.stateHeight === h && root.stateStyle === root.resolvedStyle && root.stateSeed === root.seed)
            return
        root.stateWidth = w
        root.stateHeight = h
        root.stateStyle = root.resolvedStyle
        root.stateSeed = root.seed
        root.orbitsCleared = false

        var scale = root.compactHud ? 0.65 : 1.0
        if (root.resolvedStyle === "bubbles") {
            var bCount = Math.max(7, Math.round(14 * scale))
            root.bubblesState = Screensaver.createBubbles(bCount, w, h, root.seed)
            if (root.compactHud) {
                for (var bi = 0; bi < root.bubblesState.length; bi++)
                    root.bubblesState[bi].r *= 0.52
            }
        } else if (root.resolvedStyle === "fireflies") {
            root.firefliesState = Screensaver.createFireflies(Math.max(18, Math.round(38 * scale)), w, h, root.seed)
        } else if (root.resolvedStyle === "constellations") {
            root.constellationsState = Screensaver.createConstellations(Math.max(20, Math.round(42 * scale)), w, h, root.seed)
        } else if (root.resolvedStyle === "stainedGlass") {
            root.stainedState = Screensaver.createStainedSeeds(Math.max(12, Math.round(20 * scale)), w, h, root.seed)
        }
    }

    function stepFrame(dt) {
        var clamped = Math.min(0.05, Math.max(0.008, Number(dt) || 0.016))
        root.elapsed += clamped
        var simDt = clamped * Math.max(0.1, root.speed)

        if (root.isAscii) {
            root.asciiAccum += clamped
            root.updateAscii(false)
            return
        }

        if (root.isCanvas) {
            root.ensureCanvasState()
            var w = Math.max(64, root.width)
            var h = Math.max(64, root.height)
            if (root.resolvedStyle === "bubbles")
                Screensaver.stepBubbles(root.bubblesState, simDt, w, h)
            else if (root.resolvedStyle === "fireflies")
                Screensaver.stepFireflies(root.firefliesState, simDt, w, h)
            else if (root.resolvedStyle === "constellations")
                Screensaver.stepConstellations(root.constellationsState, simDt, w, h)
            else if (root.resolvedStyle === "stainedGlass")
                Screensaver.stepStainedSeeds(root.stainedState, simDt, w, h)
            sceneCanvas.requestPaint()
        }
    }

    function clipVoronoiPolygon(poly, ax, ay, bx, by) {
        var mx = (ax + bx) * 0.5
        var my = (ay + by) * 0.5
        var nx = ax - bx
        var ny = ay - by
        var out = []
        var len = poly.length
        if (len === 0)
            return out
        for (var i = 0; i < len; i++) {
            var cur = poly[i]
            var prev = poly[(i + len - 1) % len]
            var curD = (cur.x - mx) * nx + (cur.y - my) * ny
            var prevD = (prev.x - mx) * nx + (prev.y - my) * ny
            if (curD >= 0) {
                if (prevD < 0) {
                    var t1 = prevD / (prevD - curD)
                    out.push({ x: prev.x + (cur.x - prev.x) * t1, y: prev.y + (cur.y - prev.y) * t1 })
                }
                out.push(cur)
            } else if (prevD >= 0) {
                var t2 = prevD / (prevD - curD)
                out.push({ x: prev.x + (cur.x - prev.x) * t2, y: prev.y + (cur.y - prev.y) * t2 })
            }
        }
        return out
    }

    function resetWakePointer() {
        wakeArea.armed = false
        wakeArea.startX = -1
        wakeArea.startY = -1
    }

    onResolvedStyleChanged: {
        root.orbitsCleared = false
        if (root.isAscii)
            root.updateAscii(true)
        else if (root.isCanvas) {
            root.ensureCanvasState()
            sceneCanvas.requestPaint()
        }
    }

    onPaletteModeChanged: {
        root.orbitsCleared = false
        if (root.isCanvas)
            sceneCanvas.requestPaint()
    }

    onWidthChanged: {
        root.orbitsCleared = false
        if (root.isAscii)
            root.updateAscii(true)
        else if (root.isCanvas) {
            root.ensureCanvasState()
            sceneCanvas.requestPaint()
        }
    }

    onHeightChanged: {
        root.orbitsCleared = false
        if (root.isAscii)
            root.updateAscii(true)
        else if (root.isCanvas) {
            root.ensureCanvasState()
            sceneCanvas.requestPaint()
        }
    }

    onActiveChanged: {
        root.resetWakePointer()
        if (root.active) {
            root.now = new Date()
            if (root.isAscii)
                root.updateAscii(true)
            else if (root.isCanvas) {
                root.ensureCanvasState()
                sceneCanvas.requestPaint()
            }
        }
    }

    Component.onCompleted: {
        if (root.isAscii)
            root.updateAscii(true)
        else if (root.isCanvas) {
            root.ensureCanvasState()
            sceneCanvas.requestPaint()
        }
    }

    focus: root.interactive && root.active
    Keys.onPressed: function (event) {
        if (root.interactive && root.active) {
            event.accepted = true
            root.wakeRequested()
        }
    }

    FrameAnimation {
        id: anim

        running: root.active && root.visible && root.width > 0 && root.height > 0
        onTriggered: root.stepFrame(Math.min(0.05, Math.max(0.008, frameTime)))
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active && root.showClock
        onTriggered: root.now = new Date()
    }

    // 1. Rain Puddle (GLSL Shader)
    Item {
        id: sceneRainPuddle
        objectName: "sceneRainPuddle"
        anchors.fill: parent
        visible: root.resolvedStyle === "rainPuddle"

        Item {
            id: puddleSourceHost
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.colors.bg }
                    GradientStop { position: 0.55; color: root.hexToRgba(root.colors.secondary, 0.28) }
                    GradientStop { position: 1.0; color: root.hexToRgba(root.colors.primary, 0.22) }
                }
            }

            Image {
                id: puddleImg

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                cache: false
                asynchronous: false
                source: root.snapshotPath !== ""
                        ? ("file://" + root.snapshotPath)
                        : (root.wallpaperPath !== ""
                           ? (root.wallpaperPath.indexOf("://") >= 0 ? root.wallpaperPath : ("file://" + root.wallpaperPath))
                           : "")
                visible: source !== "" && status === Image.Ready
            }
        }

        ShaderEffectSource {
            id: puddleTex

            sourceItem: puddleSourceHost
            hideSource: true
            live: sceneRainPuddle.visible
        }

        ShaderEffect {
            anchors.fill: parent
            visible: sceneRainPuddle.visible
            fragmentShader: Qt.resolvedUrl("../kit/shaders/screensaver-rain.frag.qsb")
            property var source: puddleTex
            property real time: root.elapsed
            property real speed: root.speed
            property real intensity: 1.0
            property size resolution: Qt.size(Math.max(1, width), Math.max(1, height))
            property color tint: root.colors.primary
        }
    }

    // 2. Fluid Aurora (GLSL Shader)
    ShaderEffect {
        id: sceneAurora
        objectName: "sceneAurora"
        anchors.fill: parent
        visible: root.resolvedStyle === "aurora"
        fragmentShader: Qt.resolvedUrl("../kit/shaders/screensaver-aurora.frag.qsb")
        property real time: root.elapsed
        property real speed: root.speed
        property size resolution: Qt.size(Math.max(1, width), Math.max(1, height))
        property color bgColor: root.colors.bg
        property color colorA: root.colors.primary
        property color colorB: root.colors.secondary
        property color colorC: root.colors.accent
    }

    // 3. ASCII Morph & ASCII Tide
    Rectangle {
        id: sceneAscii
        objectName: "sceneAscii"
        anchors.fill: parent
        visible: root.isAscii
        color: root.colors.bg

        Text {
            objectName: "asciiGrid"
            anchors.centerIn: parent
            text: root.asciiText
            color: root.colors.primary
            font.family: root.monoFont
            font.pixelSize: root.asciiPixelSize
            lineHeight: 0.95
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    // 4. Canvas Scenes (bubbles, stainedGlass, constellations, orbits, fireflies)
    Canvas {
        id: sceneCanvas
        objectName: "sceneCanvas"
        anchors.fill: parent
        visible: root.isCanvas
        renderStrategy: Canvas.Cooperative

        onPaint: {
            var ctx = getContext("2d")
            var w = width
            var h = height
            if (w <= 0 || h <= 0)
                return

            var c = root.colors
            var style = root.resolvedStyle

            if (style === "orbits") {
                if (!root.orbitsCleared) {
                    ctx.fillStyle = c.bg
                    ctx.fillRect(0, 0, w, h)
                    root.orbitsCleared = true
                } else {
                    ctx.fillStyle = root.hexToRgba(c.bg, 0.06)
                    ctx.fillRect(0, 0, w, h)
                }

                var cx = w * 0.5
                var cy = h * 0.5
                var rx = w * 0.36
                var ry = h * 0.34
                var tNow = root.elapsed * Math.max(0.1, root.speed)
                var paletteArr = [c.primary, c.secondary, c.accent]
                for (var layer = 0; layer < 3; layer++) {
                    var segs = 12
                    ctx.beginPath()
                    for (var s = 0; s <= segs; s++) {
                        var pt = Screensaver.orbitPoint(tNow - (segs - s) * 0.032, layer, cx, cy, rx, ry)
                        if (s === 0)
                            ctx.moveTo(pt.x, pt.y)
                        else
                            ctx.lineTo(pt.x, pt.y)
                    }
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"
                    ctx.strokeStyle = root.hexToRgba(paletteArr[layer], 0.25)
                    ctx.lineWidth = root.compactHud ? 4.5 : 7.0
                    ctx.stroke()
                    ctx.strokeStyle = root.hexToRgba(paletteArr[layer], 0.92)
                    ctx.lineWidth = root.compactHud ? 1.5 : 2.4
                    ctx.stroke()

                    var head = Screensaver.orbitPoint(tNow, layer, cx, cy, rx, ry)
                    ctx.beginPath()
                    ctx.arc(head.x, head.y, root.compactHud ? 2.5 : 4.0, 0, Math.PI * 2)
                    ctx.fillStyle = c.ink
                    ctx.fill()
                }
                return
            }

            ctx.fillStyle = c.bg
            ctx.fillRect(0, 0, w, h)

            if (style === "bubbles") {
                var bubbles = root.bubblesState
                var tints = [c.primary, c.secondary, c.accent]
                for (var bi = 0; bi < bubbles.length; bi++) {
                    var b = bubbles[bi]
                    var tint = tints[Math.floor(b.hue * tints.length) % tints.length]
                    var grad = ctx.createRadialGradient(b.x - b.r * 0.28, b.y - b.r * 0.28, b.r * 0.1, b.x, b.y, b.r)
                    grad.addColorStop(0.0, root.hexToRgba(c.ink, 0.16))
                    grad.addColorStop(0.55, root.hexToRgba(tint, 0.14))
                    grad.addColorStop(0.88, root.hexToRgba(tint, 0.42))
                    grad.addColorStop(1.0, root.hexToRgba(c.ink, 0.72))

                    ctx.beginPath()
                    ctx.arc(b.x, b.y, b.r, 0, Math.PI * 2)
                    ctx.fillStyle = grad
                    ctx.fill()

                    ctx.lineWidth = root.compactHud ? 1.1 : 1.6
                    ctx.strokeStyle = root.hexToRgba(tint, 0.68)
                    ctx.stroke()

                    // Specular crescent highlight
                    ctx.beginPath()
                    ctx.arc(b.x, b.y, b.r * 0.76, Math.PI * 1.12, Math.PI * 1.48)
                    ctx.lineWidth = Math.max(1.5, b.r * 0.08)
                    ctx.lineCap = "round"
                    ctx.strokeStyle = root.hexToRgba(c.ink, 0.65)
                    ctx.stroke()
                }
            } else if (style === "stainedGlass") {
                var seeds = root.stainedState
                var slotColors = [c.primary, c.secondary, c.accent, c.muted]
                var bounds = [{ x: -2, y: -2 }, { x: w + 2, y: -2 }, { x: w + 2, y: h + 2 }, { x: -2, y: h + 2 }]
                for (var si = 0; si < seeds.length; si++) {
                    var site = seeds[si]
                    var poly = bounds
                    for (var sj = 0; sj < seeds.length; sj++) {
                        if (si === sj)
                            continue
                        poly = root.clipVoronoiPolygon(poly, site.x, site.y, seeds[sj].x, seeds[sj].y)
                        if (poly.length < 3)
                            break
                    }
                    if (poly.length < 3)
                        continue

                    var paneTone = slotColors[site.slot % slotColors.length]
                    var paneGrad = ctx.createRadialGradient(site.x, site.y, 4, site.x, site.y, Math.max(w, h) * 0.34)
                    paneGrad.addColorStop(0.0, root.hexToRgba(paneTone, 0.44))
                    paneGrad.addColorStop(1.0, root.hexToRgba(paneTone, 0.14))

                    ctx.beginPath()
                    ctx.moveTo(poly[0].x, poly[0].y)
                    for (var pk = 1; pk < poly.length; pk++)
                        ctx.lineTo(poly[pk].x, poly[pk].y)
                    ctx.closePath()
                    ctx.fillStyle = paneGrad
                    ctx.fill()

                    ctx.lineWidth = root.compactHud ? 2.0 : 3.2
                    ctx.strokeStyle = "#080a0f"
                    ctx.stroke()
                    ctx.lineWidth = 1.0
                    ctx.strokeStyle = root.hexToRgba(c.ink, 0.16)
                    ctx.stroke()
                }
            } else if (style === "constellations") {
                var neb = ctx.createRadialGradient(w * 0.5, h * 0.5, 10, w * 0.5, h * 0.5, Math.max(w, h) * 0.6)
                neb.addColorStop(0.0, root.hexToRgba(c.secondary, 0.14))
                neb.addColorStop(1.0, "rgba(0,0,0,0)")
                ctx.fillStyle = neb
                ctx.fillRect(0, 0, w, h)

                var nodes = root.constellationsState
                var maxDist = Math.min(w, h) * 0.30
                var links = Screensaver.constellationLinks(nodes, maxDist)
                ctx.lineWidth = root.compactHud ? 0.9 : 1.2
                for (var li = 0; li < links.length; li++) {
                    var lk = links[li]
                    var na = nodes[lk.i]
                    var nb = nodes[lk.j]
                    ctx.beginPath()
                    ctx.moveTo(na.x, na.y)
                    ctx.lineTo(nb.x, nb.y)
                    ctx.strokeStyle = root.hexToRgba(c.primary, lk.alpha * 0.65)
                    ctx.stroke()
                }

                for (var ni = 0; ni < nodes.length; ni++) {
                    var nd = nodes[ni]
                    var pulse = 0.65 + 0.35 * Math.sin(nd.phase)
                    var haloR = nd.r * (root.compactHud ? 2.5 : 3.8)
                    var halo = ctx.createRadialGradient(nd.x, nd.y, 0, nd.x, nd.y, haloR)
                    halo.addColorStop(0.0, root.hexToRgba(c.accent, 0.75 * pulse))
                    halo.addColorStop(1.0, "rgba(0,0,0,0)")
                    ctx.fillStyle = halo
                    ctx.beginPath()
                    ctx.arc(nd.x, nd.y, haloR, 0, Math.PI * 2)
                    ctx.fill()

                    ctx.beginPath()
                    ctx.arc(nd.x, nd.y, nd.r * (root.compactHud ? 0.75 : 1.0), 0, Math.PI * 2)
                    ctx.fillStyle = c.ink
                    ctx.fill()
                }
            } else if (style === "fireflies") {
                var flies = root.firefliesState
                for (var fi = 0; fi < flies.length; fi++) {
                    var f = flies[fi]
                    var glow = 0.42 + 0.58 * (0.5 + 0.5 * Math.sin(f.phase))
                    var rCore = f.size * (root.compactHud ? 0.65 : 1.0)
                    var rHalo = rCore * (3.2 + f.depth * 3.0)
                    var flyColor = (fi % 3 === 0) ? c.accent : ((fi % 3 === 1) ? c.primary : c.secondary)

                    var fg = ctx.createRadialGradient(f.x, f.y, 0, f.x, f.y, rHalo)
                    fg.addColorStop(0.0, root.hexToRgba(c.ink, 0.9 * glow))
                    fg.addColorStop(0.28, root.hexToRgba(flyColor, 0.65 * glow))
                    fg.addColorStop(1.0, "rgba(0,0,0,0)")
                    ctx.fillStyle = fg
                    ctx.beginPath()
                    ctx.arc(f.x, f.y, rHalo, 0, Math.PI * 2)
                    ctx.fill()

                    ctx.beginPath()
                    ctx.arc(f.x, f.y, rCore * 0.55, 0, Math.PI * 2)
                    ctx.fillStyle = root.hexToRgba(c.ink, 0.95 * glow)
                    ctx.fill()
                }
            }
        }
    }

    // Discreet drifting clock & optional wake hint
    Rectangle {
        id: screensaverClock
        objectName: "screensaverClock"

        readonly property real margin: root.compactHud ? 10 : 28
        readonly property real driftX: root.compactHud ? 4 : 18
        readonly property real driftY: root.compactHud ? 3 : 12

        visible: root.showClock
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: margin + Math.round((Math.sin(root.elapsed * 0.05) + 1.0) * 0.5 * driftX)
        anchors.bottomMargin: margin + Math.round((Math.cos(root.elapsed * 0.04) + 1.0) * 0.5 * driftY)

        implicitWidth: clockCol.implicitWidth + (root.compactHud ? 16 : 28)
        implicitHeight: clockCol.implicitHeight + (root.compactHud ? 10 : 16)
        radius: root.compactHud ? 10 : 14
        color: root.hexToRgba(root.colors.bg, 0.68)
        border.width: 1
        border.color: root.hexToRgba(root.colors.ink, 0.16)

        Column {
            id: clockCol
            anchors.centerIn: parent
            spacing: root.compactHud ? 1 : 2

            Text {
                anchors.right: parent.right
                text: Qt.formatTime(root.now, "HH:mm")
                color: root.colors.ink
                font.family: VitrailTokens.fontFamily
                font.pixelSize: root.compactHud ? 16 : 28
                font.weight: Font.Light
            }

            Text {
                anchors.right: parent.right
                text: Qt.formatDate(root.now, "ddd, d MMM")
                color: root.colors.muted
                font.family: VitrailTokens.fontFamily
                font.pixelSize: root.compactHud ? 10 : 12
            }

            Text {
                anchors.right: parent.right
                visible: !root.compactHud && root.interactive
                text: root.t("screensaver.wakeHint")
                color: root.colors.muted
                opacity: 0.72
                font.family: VitrailTokens.fontFamily
                font.pixelSize: 10
            }
        }
    }

    // Wake input handler (pointer move > 12px, click, or any key when interactive)
    MouseArea {
        id: wakeArea

        property real startX: -1
        property real startY: -1
        property bool armed: false

        anchors.fill: parent
        visible: root.interactive && root.active
        enabled: root.interactive && root.active
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.BlankCursor

        onEntered: function () {
            if (!wakeArea.armed) {
                wakeArea.startX = mouseX
                wakeArea.startY = mouseY
                wakeArea.armed = true
            }
        }

        onPositionChanged: function (mouse) {
            if (!wakeArea.armed) {
                wakeArea.startX = mouse.x
                wakeArea.startY = mouse.y
                wakeArea.armed = true
                return
            }
            if (Math.hypot(mouse.x - wakeArea.startX, mouse.y - wakeArea.startY) > 12)
                root.wakeRequested()
        }

        onClicked: root.wakeRequested()
    }
}
