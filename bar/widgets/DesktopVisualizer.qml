import QtQuick
import "../kit"
import "../kit/base"
import "../kit/composed"
import "../kit/visualiser.js" as VisualiserJS

// Desktop audio visualizer widget: renders cava spectrum levels (or animated
// sample frames in Studio preview) across five looks (bars, horizon, waves,
// circle, reflection), theme or spectrum gradient coloring, free placement
// with 0..359° rotation, and full-bleed edge-hugging placement modes.
Item {
    id: root

    objectName: "desktopVisualizer"

    property var values: []
    property bool audioPlaying: false
    property string size: "md"
    property string variant: ""
    property string placement: "free"
    property string colorMode: ""
    property real edgeThickness: 110
    property real cornerRadius: VitrailTokens.radius
    property real bgOpacity: 1.0
    property real angle: 0
    property bool adaptiveTint: true
    property color accentTint: "transparent"
    property bool hideOnSilence: true
    property bool previewSample: false
    property var strings: ({})
    property real samplePhase: 0

    readonly property string effectiveStyle: (["bars", "horizon", "waves", "circle", "reflection"].indexOf(root.variant) >= 0)
                                             ? root.variant : "bars"
    readonly property string effectivePlacement: (VisualiserJS.VISUALIZER_PLACEMENTS.indexOf(root.placement) >= 0)
                                                 ? root.placement : "free"
    readonly property bool isEdgeMode: root.effectivePlacement !== "free"
    readonly property bool isPerimeterMode: root.effectivePlacement === "allEdges"
    readonly property string effectiveColorMode: (root.colorMode === "frame"
                                                  || root.colorMode === "theme"
                                                  || root.colorMode === "gradient")
                                                 ? root.colorMode
                                                 : (root.isEdgeMode ? "frame" : "theme")
    readonly property real clampedEdgeThickness: Math.max(36, Math.min(400, Number(root.edgeThickness) > 0 ? Number(root.edgeThickness) : 110))
    readonly property var edgeList: {
        var map = ({
            bottom: ["bottom"],
            top: ["top"],
            left: ["left"],
            right: ["right"],
            topBottom: ["top", "bottom"],
            leftRight: ["left", "right"],
            allEdges: ["top", "bottom", "left", "right"]
        })
        return map[root.effectivePlacement] || []
    }
    readonly property bool useFreeCanvas: root.effectiveStyle === "horizon"
                                          || root.effectiveColorMode === "gradient"
                                          || root.effectiveColorMode === "frame"
    readonly property bool hasLiveAudio: root.audioPlaying && !VisualiserJS.isSilent(root.values)
    readonly property bool usingSample: root.previewSample && !root.hasLiveAudio
    readonly property var effectiveValues: root.usingSample
                                           ? VisualiserJS.sampleFrame(root.samplePhase, VitrailTokens.visualiser.bars)
                                           : root.values
    readonly property bool shown: root.usingSample || !root.hideOnSilence || root.hasLiveAudio
    readonly property color resolvedTint: (root.adaptiveTint && root.accentTint.a > 0.05)
                                          ? root.accentTint
                                          : VitrailTokens.color("primary", "#a8c7fa")
    readonly property real clampedOpacity: Math.max(0.1, Math.min(1.0, root.bgOpacity >= 0 ? root.bgOpacity : 1.0))

    implicitWidth: root.effectiveStyle === "circle" ? 260 : 520
    implicitHeight: root.effectiveStyle === "circle" ? 260 : 140

    function edgeEnvelope(i, count) {
        if (count <= 2)
            return 1.0
        var u = i / (count - 1)
        var edgeDist = Math.min(u, 1.0 - u)
        var zone = 0.06
        if (edgeDist >= zone)
            return 1.0
        var t = edgeDist / zone
        var smooth = t * t * (3 - 2 * t)
        return 0.18 + 0.82 * smooth
    }

    function perimeterEnvelope(i, count) {
        if (count <= 2)
            return 1.0
        var u = i / (count - 1)
        var edgeDist = Math.min(u, 1.0 - u)
        var zone = 0.10
        if (edgeDist >= zone)
            return 1.0
        var t = edgeDist / zone
        return t * t * (3 - 2 * t)
    }

    function spectrumBrush(ctx, width, height, mode, tint, alpha, verticalFade, perimeterThick) {
        var cInfo = Qt.color(VitrailTokens.color("info", "#a6c8ff"))
        var cPrimary = Qt.color(VitrailTokens.color("primary", "#a8c7fa"))
        var cWarning = Qt.color(VitrailTokens.color("warning", "#e8a23d"))
        var cError = Qt.color(VitrailTokens.color("error", "#ffb4ab"))
        if (mode === "gradient") {
            var hGrad = ctx.createLinearGradient(0, 0, Math.max(1, width), perimeterThick > 0 ? Math.max(1, height) : 0)
            hGrad.addColorStop(0.0, Qt.rgba(cInfo.r, cInfo.g, cInfo.b, alpha))
            hGrad.addColorStop(0.35, Qt.rgba(cPrimary.r, cPrimary.g, cPrimary.b, alpha))
            hGrad.addColorStop(0.7, Qt.rgba(cWarning.r, cWarning.g, cWarning.b, alpha))
            hGrad.addColorStop(1.0, Qt.rgba(cError.r, cError.g, cError.b, alpha))
            return hGrad
        }
        var cAcc = Qt.color(tint)
        if (mode === "frame") {
            var cSurf = Qt.color(VitrailTokens.color("surface", "#1d2024"))
            var cFg = Qt.color(VitrailTokens.color("foreground", "#e2e2e9"))
            var tipR = cSurf.r * 0.85 + cAcc.r * 0.15
            var tipG = cSurf.g * 0.85 + cAcc.g * 0.15
            var tipB = cSurf.b * 0.85 + cAcc.b * 0.15
            if (verticalFade) {
                if (perimeterThick > 0) {
                    var innerR = Math.max(1, Math.min(width, height) * 0.5 - perimeterThick)
                    var outerR = Math.max(innerR + 1, Math.max(width, height) * 0.55)
                    var rGrad = ctx.createRadialGradient(width / 2, height / 2, innerR, width / 2, height / 2, outerR)
                    rGrad.addColorStop(0.0, Qt.rgba(tipR, tipG, tipB, alpha * 0.88))
                    rGrad.addColorStop(1.0, Qt.rgba(cSurf.r, cSurf.g, cSurf.b, Math.min(1, alpha * 0.96)))
                    return rGrad
                }
                var fGrad = ctx.createLinearGradient(0, 0, 0, Math.max(1, height))
                fGrad.addColorStop(0.0, Qt.rgba(tipR, tipG, tipB, alpha * 0.88))
                fGrad.addColorStop(1.0, Qt.rgba(cSurf.r, cSurf.g, cSurf.b, Math.min(1, alpha * 0.96)))
                return fGrad
            }
            var wFg = 0.26 / 0.81
            var wAcc = 0.55 / 0.81
            return Qt.rgba(cFg.r * wFg + cAcc.r * wAcc,
                           cFg.g * wFg + cAcc.g * wAcc,
                           cFg.b * wFg + cAcc.b * wAcc,
                           Math.min(1, alpha * 0.88))
        }
        if (verticalFade) {
            if (perimeterThick > 0)
                return Qt.rgba(cAcc.r, cAcc.g, cAcc.b, alpha * 0.72)
            var vGrad = ctx.createLinearGradient(0, 0, 0, Math.max(1, height))
            vGrad.addColorStop(0.0, Qt.rgba(cAcc.r, cAcc.g, cAcc.b, alpha))
            vGrad.addColorStop(1.0, Qt.rgba(cAcc.r, cAcc.g, cAcc.b, alpha * 0.22))
            return vGrad
        }
        return Qt.rgba(cAcc.r, cAcc.g, cAcc.b, alpha)
    }

    function drawPill(ctx, x, y, w, h, r) {
        if (w <= 0 || h <= 0)
            return
        var rad = Math.max(0, Math.min(r, w / 2, h / 2))
        ctx.beginPath()
        ctx.moveTo(x + rad, y)
        ctx.lineTo(x + w - rad, y)
        ctx.arcTo(x + w, y, x + w, y + rad, rad)
        ctx.lineTo(x + w, y + h - rad)
        ctx.arcTo(x + w, y + h, x + w - rad, y + h, rad)
        ctx.lineTo(x + rad, y + h)
        ctx.arcTo(x, y + h, x, y + h - rad, rad)
        ctx.lineTo(x, y + rad)
        ctx.arcTo(x, y, x + rad, y, rad)
        ctx.closePath()
        ctx.fill()
    }

    function drawExtrudedBar(ctx, x, y, w, h, topRadius) {
        if (w <= 0 || h <= 0)
            return
        var r = Math.max(0, Math.min(topRadius, w / 2, h))
        ctx.beginPath()
        ctx.moveTo(x, y + h)
        ctx.lineTo(x, y + r)
        if (r > 0)
            ctx.arcTo(x, y, x + r, y, r)
        else
            ctx.lineTo(x, y)
        ctx.lineTo(x + w - r, y)
        if (r > 0)
            ctx.arcTo(x + w, y, x + w, y + r, r)
        else
            ctx.lineTo(x + w, y)
        ctx.lineTo(x + w, y + h)
        ctx.closePath()
        ctx.fill()
    }

    function traceHorizonSpline(ctx, pts) {
        if (!pts || pts.length < 2)
            return
        ctx.moveTo(pts[0].x, pts[0].y)
        for (var i = 0; i < pts.length - 1; i++) {
            var mx = (pts[i].x + pts[i + 1].x) / 2
            var my = (pts[i].y + pts[i + 1].y) / 2
            ctx.quadraticCurveTo(pts[i].x, pts[i].y, mx, my)
        }
        ctx.lineTo(pts[pts.length - 1].x, pts[pts.length - 1].y)
    }

    function traceClosedSpline(ctx, pts) {
        if (!pts || pts.length < 3)
            return
        var last = pts[pts.length - 1]
        var first = pts[0]
        ctx.moveTo((last.x + first.x) / 2, (last.y + first.y) / 2)
        for (var i = 0; i < pts.length; i++) {
            var cur = pts[i]
            var nxt = pts[(i + 1) % pts.length]
            ctx.quadraticCurveTo(cur.x, cur.y, (cur.x + nxt.x) / 2, (cur.y + nxt.y) / 2)
        }
        ctx.closePath()
    }

    function traceRoundedRectPathCCW(ctx, x, y, w, h, r) {
        var rad = Math.max(0, Math.min(r, w / 2, h / 2))
        ctx.moveTo(x, y + rad)
        ctx.lineTo(x, y + h - rad)
        if (rad > 0)
            ctx.arcTo(x, y + h, x + rad, y + h, rad)
        ctx.lineTo(x + w - rad, y + h)
        if (rad > 0)
            ctx.arcTo(x + w, y + h, x + w, y + h - rad, rad)
        ctx.lineTo(x + w, y + rad)
        if (rad > 0)
            ctx.arcTo(x + w, y, x + w - rad, y, rad)
        ctx.lineTo(x + rad, y)
        if (rad > 0)
            ctx.arcTo(x, y, x, y + rad, rad)
        ctx.closePath()
    }

    function traceExtrudedSilhouette(ctx, width, height, collarH, barRects, closeToBottom) {
        var baseLine = height - collarH
        ctx.beginPath()
        ctx.moveTo(0, baseLine)
        for (var k = 0; k < barRects.length; k++) {
            var b = barRects[k]
            if (b.h <= collarH)
                continue
            var by = height - b.h
            var r = b.r
            ctx.lineTo(b.x, baseLine)
            ctx.lineTo(b.x, by + r)
            if (r > 0)
                ctx.arcTo(b.x, by, b.x + r, by, r)
            else
                ctx.lineTo(b.x, by)
            ctx.lineTo(b.x + b.w - r, by)
            if (r > 0)
                ctx.arcTo(b.x + b.w, by, b.x + b.w, by + r, r)
            else
                ctx.lineTo(b.x + b.w, by)
            ctx.lineTo(b.x + b.w, baseLine)
        }
        ctx.lineTo(width, baseLine)
        if (closeToBottom) {
            ctx.lineTo(width, height)
            ctx.lineTo(0, height)
            ctx.closePath()
        }
    }

    function paintEdgeBars(ctx, width, height, mode, values, tint, reflection, drawCollar, perimeterThick) {
        var count = VitrailTokens.visualiser.bars
        var barLevels = VisualiserJS.values(values, count)
        var collarH = Math.max(3, Math.min(6, height * 0.06))
        var cell = count > 0 ? width / count : 0
        var barW = Math.max(1.5, cell * VitrailTokens.visualiser.coverage)
        var topRadius = Math.min(barW / 2, VitrailTokens.radius)
        var barRects = []
        var maxUsable = Math.max(2, height - collarH - 2)
        for (var k = 0; k < count; k++) {
            var env = root.edgeEnvelope(k, count)
            var lvl = VisualiserJS.level(barLevels[k])
            var h = collarH + (lvl > 0 ? lvl * maxUsable * env : 0)
            barRects.push({
                x: k * cell + (cell - barW) / 2,
                w: barW,
                h: Math.min(height, h),
                r: topRadius
            })
        }

        if (reflection) {
            ctx.save()
            ctx.globalAlpha = 0.28
            ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, true, perimeterThick || 0)
            var auraW = Math.min(cell * 0.92, barW * 1.45)
            var auraR = Math.min(auraW / 2, VitrailTokens.radius * 1.2)
            for (var a = 0; a < barRects.length; a++) {
                var auraLvl = VisualiserJS.level(barLevels[a])
                if (auraLvl <= 0)
                    continue
                var envA = root.edgeEnvelope(a, count)
                var auraH = Math.min(height, collarH + auraLvl * maxUsable * 1.12 * envA)
                var ax = a * cell + (cell - auraW) / 2
                var ay = height - auraH
                var drawH = drawCollar ? auraH : Math.max(0, auraH - collarH)
                root.drawExtrudedBar(ctx, ax, ay, auraW, drawH, auraR)
            }
            ctx.restore()
        }

        ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, mode === "frame" ? 1.0 : 0.92, true, perimeterThick || 0)
        if (drawCollar) {
            root.traceExtrudedSilhouette(ctx, width, height, collarH, barRects, true)
            ctx.fill()
        } else {
            for (var j = 0; j < barRects.length; j++) {
                var br = barRects[j]
                var barRise = Math.max(0, br.h - collarH)
                if (barRise > 0)
                    root.drawExtrudedBar(ctx, br.x, height - br.h, br.w, barRise, br.r)
            }
        }
    }

    function buildPerimeterPoints(width, height, levels, floorH, usable, cornerR) {
        var count = levels.length
        var rCorner = Math.max(2, cornerR - floorH)
        var spanH = Math.max(1, width - 2 * cornerR)
        var spanV = Math.max(1, height - 2 * cornerR)
        var pts = []

        for (var i = 0; i < count; i++) {
            var uT = count === 1 ? 0.5 : i / (count - 1)
            var dT = floorH + VisualiserJS.level(levels[i]) * usable * root.perimeterEnvelope(i, count)
            pts.push({ x: cornerR + uT * spanH, y: dT })
        }
        var trAngles = [-Math.PI * 0.375, -Math.PI * 0.25, -Math.PI * 0.125]
        for (var c1 = 0; c1 < trAngles.length; c1++)
            pts.push({ x: (width - cornerR) + Math.cos(trAngles[c1]) * rCorner,
                       y: cornerR + Math.sin(trAngles[c1]) * rCorner })

        for (var j = 0; j < count; j++) {
            var uR = count === 1 ? 0.5 : j / (count - 1)
            var dR = floorH + VisualiserJS.level(levels[j]) * usable * root.perimeterEnvelope(j, count)
            pts.push({ x: width - dR, y: cornerR + uR * spanV })
        }
        var brAngles = [Math.PI * 0.125, Math.PI * 0.25, Math.PI * 0.375]
        for (var c2 = 0; c2 < brAngles.length; c2++)
            pts.push({ x: (width - cornerR) + Math.cos(brAngles[c2]) * rCorner,
                       y: (height - cornerR) + Math.sin(brAngles[c2]) * rCorner })

        for (var k = 0; k < count; k++) {
            var uB = count === 1 ? 0.5 : k / (count - 1)
            var dB = floorH + VisualiserJS.level(levels[k]) * usable * root.perimeterEnvelope(k, count)
            pts.push({ x: (width - cornerR) - uB * spanH, y: height - dB })
        }
        var blAngles = [Math.PI * 0.625, Math.PI * 0.75, Math.PI * 0.875]
        for (var c3 = 0; c3 < blAngles.length; c3++)
            pts.push({ x: cornerR + Math.cos(blAngles[c3]) * rCorner,
                       y: (height - cornerR) + Math.sin(blAngles[c3]) * rCorner })

        for (var m = 0; m < count; m++) {
            var uL = count === 1 ? 0.5 : m / (count - 1)
            var dL = floorH + VisualiserJS.level(levels[m]) * usable * root.perimeterEnvelope(m, count)
            pts.push({ x: dL, y: (height - cornerR) - uL * spanV })
        }
        var tlAngles = [Math.PI * 1.125, Math.PI * 1.25, Math.PI * 1.375]
        for (var c4 = 0; c4 < tlAngles.length; c4++)
            pts.push({ x: cornerR + Math.cos(tlAngles[c4]) * rCorner,
                       y: cornerR + Math.sin(tlAngles[c4]) * rCorner })

        return pts
    }

    function paintPerimeter(ctx, width, height, style, mode, values, tint) {
        if (!ctx || width <= 0 || height <= 0)
            return
        ctx.clearRect(0, 0, width, height)

        var edgeStyle = style === "circle" ? "bars" : style
        var thick = Math.min(root.clampedEdgeThickness, Math.min(width, height) * 0.45)
        var targetRadius = root.cornerRadius >= 0 ? Number(root.cornerRadius) : VitrailTokens.radius

        if (edgeStyle === "horizon") {
            var count = VitrailTokens.visualiser.bars
            var levels = VisualiserJS.values(values, count)
            var floorH = Math.max(5, thick * 0.08)
            var topPad = Math.max(2, thick * 0.04)
            var usable = Math.max(1, thick - floorH - topPad)
            var cornerR = Math.max(floorH + 4, Math.min(targetRadius, thick * 0.6, Math.min(width, height) * 0.2))
            var pts = root.buildPerimeterPoints(width, height, levels, floorH, usable, cornerR)

            ctx.beginPath()
            ctx.moveTo(0, 0)
            ctx.lineTo(width, 0)
            ctx.lineTo(width, height)
            ctx.lineTo(0, height)
            ctx.closePath()
            root.traceClosedSpline(ctx, pts.slice().reverse())
            ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, mode === "frame" ? 0.96 : 0.62, true, thick)
            ctx.fill()

            ctx.beginPath()
            root.traceClosedSpline(ctx, pts)
            ctx.lineWidth = 2.0
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.strokeStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, thick)
            ctx.stroke()
            return
        }

        if (edgeStyle === "waves") {
            var waveCfg = VitrailTokens.visualiser.waves
            var waveLevels = VisualiserJS.values(values, waveCfg.count)
            var wFloorH = Math.max(4, thick * 0.07)
            var maxLayerFloor = wFloorH + (waveCfg.lines - 1) * Math.max(2, thick * 0.05)
            var wCornerR = Math.max(maxLayerFloor + 4, Math.min(targetRadius, thick * 0.6, Math.min(width, height) * 0.2))
            var loopList = []
            for (var l = 0; l < waveCfg.lines; l++) {
                var layerFloor = wFloorH + (waveCfg.lines - 1 - l) * Math.max(2, thick * 0.05)
                var layerReach = (0.85 - l * 0.20) * Math.max(4, thick - layerFloor - 4)
                var modLevels = []
                for (var s = 0; s < waveCfg.count; s++) {
                    var harmonic = l === 0 ? 1.0 : (0.78 + 0.22 * Math.sin(s * 0.45 + l * 1.4))
                    modLevels.push(waveLevels[s] * harmonic)
                }
                loopList.push(root.buildPerimeterPoints(width, height, modLevels, layerFloor, layerReach, wCornerR))
            }

            if (loopList.length > 0) {
                ctx.beginPath()
                ctx.moveTo(0, 0)
                ctx.lineTo(width, 0)
                ctx.lineTo(width, height)
                ctx.lineTo(0, height)
                ctx.closePath()
                root.traceClosedSpline(ctx, loopList[0].slice().reverse())
                ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, mode === "frame" ? 0.88 : 0.30, true, thick)
                ctx.fill()
            }

            ctx.lineWidth = waveCfg.thickness
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.strokeStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, thick)
            for (var p = 0; p < loopList.length; p++) {
                ctx.save()
                ctx.globalAlpha = Math.pow(waveCfg.fade, p)
                ctx.beginPath()
                root.traceClosedSpline(ctx, loopList[p])
                ctx.stroke()
                ctx.restore()
            }
            return
        }

        // bars / reflection in allEdges: continuous 4-sided collar + mitered corner-safe sides
        var collarH = Math.max(3, Math.min(6, thick * 0.06))
        var bCornerR = targetRadius > 0
                       ? Math.max(collarH + 4, Math.min(targetRadius, thick * 0.6, Math.min(width, height) * 0.2))
                       : 0
        var reflection = edgeStyle === "reflection"
        var cornerInset = Math.min(Math.min(width, height) * 0.35, Math.max(thick * 0.55, collarH + 14))
        var spanH = Math.max(8, width - 2 * cornerInset)
        var spanV = Math.max(8, height - 2 * cornerInset)

        ctx.beginPath()
        ctx.moveTo(0, 0)
        ctx.lineTo(width, 0)
        ctx.lineTo(width, height)
        ctx.lineTo(0, height)
        ctx.closePath()
        root.traceRoundedRectPathCCW(ctx, collarH, collarH, Math.max(1, width - 2 * collarH), Math.max(1, height - 2 * collarH), Math.max(0, bCornerR - collarH))
        ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, mode === "frame" ? 0.96 : 0.92, true, thick)
        ctx.fill()

        var sides = [
            { tx: cornerInset, ty: height - thick, rot: 0, span: spanH },
            { tx: width - cornerInset, ty: thick, rot: Math.PI, span: spanH },
            { tx: thick, ty: cornerInset, rot: Math.PI / 2, span: spanV },
            { tx: width - thick, ty: height - cornerInset, rot: -Math.PI / 2, span: spanV }
        ]
        for (var d = 0; d < sides.length; d++) {
            var side = sides[d]
            ctx.save()
            ctx.translate(side.tx, side.ty)
            ctx.rotate(side.rot)
            root.paintEdgeBars(ctx, side.span, thick, mode, values, tint, reflection, false, thick)
            ctx.restore()
        }
    }

    function paintSpectrum(ctx, width, height, style, mode, values, tint, edgeFused) {
        if (!ctx || width <= 0 || height <= 0)
            return
        ctx.clearRect(0, 0, width, height)

        var count = VitrailTokens.visualiser.bars
        if (style === "horizon") {
            var levels = VisualiserJS.values(values, count)
            var floorH = edgeFused ? Math.max(5, height * 0.08) : Math.max(3, height * 0.06)
            var topPad = Math.max(2, height * 0.04)
            var usable = Math.max(1, height - floorH - topPad)
            var pts = []
            for (var i = 0; i < count; i++) {
                var px = count === 1 ? 0 : width * i / (count - 1)
                var env = edgeFused ? root.edgeEnvelope(i, count) : 1.0
                var py = height - (floorH + VisualiserJS.level(levels[i]) * usable * env)
                pts.push({ x: px, y: py })
            }
            ctx.beginPath()
            ctx.moveTo(0, height)
            ctx.lineTo(pts[0].x, pts[0].y)
            for (var j = 0; j < pts.length - 1; j++) {
                var mx = (pts[j].x + pts[j + 1].x) / 2
                var my = (pts[j].y + pts[j + 1].y) / 2
                ctx.quadraticCurveTo(pts[j].x, pts[j].y, mx, my)
            }
            ctx.lineTo(pts[pts.length - 1].x, pts[pts.length - 1].y)
            ctx.lineTo(width, height)
            ctx.closePath()
            var horizonAlpha = edgeFused ? (mode === "frame" ? 0.96 : 0.62) : 0.45
            ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, horizonAlpha, true, 0)
            ctx.fill()

            ctx.beginPath()
            root.traceHorizonSpline(ctx, pts)
            ctx.lineWidth = edgeFused ? 2.0 : 2.2
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.strokeStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, 0)
            ctx.stroke()
            return
        }

        if (style === "waves") {
            var waveCfg = VitrailTokens.visualiser.waves
            if (edgeFused) {
                var wLevels = VisualiserJS.values(values, waveCfg.count)
                var wFloorH = Math.max(4, height * 0.07)
                var waveLines = []
                for (var wl = 0; wl < waveCfg.lines; wl++) {
                    var layerPts = []
                    var layerFloor = wFloorH + (waveCfg.lines - 1 - wl) * Math.max(2, height * 0.04)
                    var layerReach = (0.85 - wl * 0.20) * Math.max(4, height - layerFloor - 4)
                    for (var wi = 0; wi < waveCfg.count; wi++) {
                        var wx = waveCfg.count === 1 ? 0 : width * wi / (waveCfg.count - 1)
                        var wEnv = root.edgeEnvelope(wi, waveCfg.count)
                        var wLvl = VisualiserJS.level(wLevels[wi])
                        var harmonic = wl === 0 ? 1.0 : (0.78 + 0.22 * Math.sin(wi * 0.45 + wl * 1.4))
                        var wy = height - (layerFloor + wLvl * layerReach * harmonic * wEnv)
                        layerPts.push({ x: wx, y: wy })
                    }
                    waveLines.push(layerPts)
                }

                if (waveLines.length > 0 && waveLines[0].length > 1) {
                    var primaryPts = waveLines[0]
                    ctx.beginPath()
                    ctx.moveTo(0, height)
                    ctx.lineTo(primaryPts[0].x, primaryPts[0].y)
                    for (var pj = 0; pj < primaryPts.length - 1; pj++) {
                        var pmx = (primaryPts[pj].x + primaryPts[pj + 1].x) / 2
                        var pmy = (primaryPts[pj].y + primaryPts[pj + 1].y) / 2
                        ctx.quadraticCurveTo(primaryPts[pj].x, primaryPts[pj].y, pmx, pmy)
                    }
                    ctx.lineTo(primaryPts[primaryPts.length - 1].x, primaryPts[primaryPts.length - 1].y)
                    ctx.lineTo(width, height)
                    ctx.closePath()
                    ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, mode === "frame" ? 0.88 : 0.30, true, 0)
                    ctx.fill()
                }

                ctx.lineWidth = waveCfg.thickness
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.strokeStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, 0)
                for (var fl = 0; fl < waveLines.length; fl++) {
                    if (waveLines[fl].length < 2)
                        continue
                    ctx.save()
                    ctx.globalAlpha = Math.pow(waveCfg.fade, fl)
                    ctx.beginPath()
                    root.traceHorizonSpline(ctx, waveLines[fl])
                    ctx.stroke()
                    ctx.restore()
                }
                return
            }

            var lines = VisualiserJS.wave(values, waveCfg.count, width, height, waveCfg)
            ctx.lineWidth = waveCfg.thickness
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.strokeStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, 0)
            for (var l = 0; l < lines.length; l++) {
                var linePts = lines[l]
                if (linePts.length < 2)
                    continue
                ctx.save()
                ctx.globalAlpha = Math.pow(waveCfg.fade, l)
                ctx.beginPath()
                root.traceHorizonSpline(ctx, linePts)
                ctx.stroke()
                ctx.restore()
            }
            return
        }

        if (style === "circle") {
            var radBars = VisualiserJS.radial(values, VitrailTokens.visualiser.circle.count,
                                              width, height, VitrailTokens.visualiser.circle,
                                              VitrailTokens.visualiser.floor)
            ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, 0)
            for (var r = 0; r < radBars.length; r++) {
                var b = radBars[r]
                ctx.save()
                ctx.translate(b.x, b.y)
                ctx.rotate(b.rotation * Math.PI / 180)
                root.drawPill(ctx, -b.thickness / 2, -b.length / 2, b.thickness, b.length,
                              Math.min(b.thickness / 2, b.length / 2))
                ctx.restore()
            }
            return
        }

        if (edgeFused) {
            root.paintEdgeBars(ctx, width, height, mode, values, tint, style === "reflection", true, 0)
            return
        }

        // free-mode bars / reflection
        var barLevels = VisualiserJS.values(values, count)
        var reflection = style === "reflection"
        var baselineY = reflection ? height * VitrailTokens.visualiser.reflection.baseline : height
        var cell = count > 0 ? width / count : 0
        var barW = Math.max(1.5, cell * VitrailTokens.visualiser.coverage)
        var corner = Math.min(barW / 2, VitrailTokens.radius)
        ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, 0)
        for (var k = 0; k < count; k++) {
            var barH = Math.max(VitrailTokens.visualiser.floor * baselineY,
                                VisualiserJS.level(barLevels[k]) * baselineY)
            var bx = k * cell + (cell - barW) / 2
            root.drawPill(ctx, bx, baselineY - barH, barW, barH, corner)
        }
        if (reflection) {
            ctx.save()
            ctx.globalAlpha = VitrailTokens.visualiser.reflection.fade
            ctx.fillStyle = root.spectrumBrush(ctx, width, height, mode, tint, 1.0, false, 0)
            for (var m = 0; m < count; m++) {
                var reach = Math.max(1, VisualiserJS.level(barLevels[m])
                                        * (height - baselineY)
                                        * VitrailTokens.visualiser.reflection.reach)
                var rx = m * cell + (cell - barW) / 2
                var ry = baselineY + VitrailTokens.visualiser.reflection.gap
                root.drawPill(ctx, rx, ry, barW, reach, corner)
            }
            ctx.restore()
        }
    }

    Timer {
        interval: 50
        repeat: true
        running: root.usingSample && root.visible
        onTriggered: root.samplePhase = (root.samplePhase + 0.14) % (Math.PI * 2)
    }

    VitrailVisualiser {
        id: vis

        objectName: "desktopVisualizerCore"
        anchors.fill: parent
        visible: !root.isEdgeMode && !root.useFreeCanvas
        variant: root.effectiveStyle
        values: root.effectiveValues
        tint: root.resolvedTint
        opacityLevel: root.clampedOpacity
        rotation: VisualiserJS.normalizeAngle(root.angle)
        transformOrigin: Item.Center
        opacity: root.shown ? root.clampedOpacity : 0

        Behavior on opacity {
            enabled: !root.usingSample
            NumberAnimation {
                duration: VitrailTokens.duration("slow")
                easing.type: Easing.OutCubic
            }
        }
    }

    Canvas {
        id: freeCanvas

        objectName: "desktopVisualizerCanvas"
        anchors.fill: parent
        visible: !root.isEdgeMode && root.useFreeCanvas
        rotation: VisualiserJS.normalizeAngle(root.angle)
        transformOrigin: Item.Center
        opacity: root.shown ? root.clampedOpacity : 0

        Behavior on opacity {
            enabled: !root.usingSample
            NumberAnimation {
                duration: VitrailTokens.duration("slow")
                easing.type: Easing.OutCubic
            }
        }

        onWidthChanged: if (visible) requestPaint()
        onHeightChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            if (ctx)
                root.paintSpectrum(ctx, width, height, root.effectiveStyle, root.effectiveColorMode,
                                   root.effectiveValues, root.resolvedTint, false)
        }

        Connections {
            target: root
            function onEffectiveValuesChanged() { if (freeCanvas.visible) freeCanvas.requestPaint() }
            function onVariantChanged() { if (freeCanvas.visible) freeCanvas.requestPaint() }
            function onColorModeChanged() { if (freeCanvas.visible) freeCanvas.requestPaint() }
            function onResolvedTintChanged() { if (freeCanvas.visible) freeCanvas.requestPaint() }
        }

        Connections {
            target: VitrailTokens
            function onPaletteChanged() { if (freeCanvas.visible) freeCanvas.requestPaint() }
        }
    }

    Canvas {
        id: perimeterCanvas

        objectName: "desktopVisualizerPerimeter"
        anchors.fill: parent
        visible: root.isEdgeMode && root.isPerimeterMode
        opacity: root.shown ? root.clampedOpacity : 0

        Behavior on opacity {
            enabled: !root.usingSample
            NumberAnimation {
                duration: VitrailTokens.duration("slow")
                easing.type: Easing.OutCubic
            }
        }

        onWidthChanged: if (visible) requestPaint()
        onHeightChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            if (ctx)
                root.paintPerimeter(ctx, width, height, root.effectiveStyle, root.effectiveColorMode,
                                    root.effectiveValues, root.resolvedTint)
        }

        Connections {
            target: root
            function onEffectiveValuesChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
            function onVariantChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
            function onColorModeChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
            function onEdgeThicknessChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
            function onCornerRadiusChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
            function onResolvedTintChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
        }

        Connections {
            target: VitrailTokens
            function onPaletteChanged() { if (perimeterCanvas.visible) perimeterCanvas.requestPaint() }
        }
    }

    Repeater {
        model: root.isEdgeMode && !root.isPerimeterMode ? root.edgeList : []

        delegate: Item {
            id: edgeStrip

            required property string modelData

            readonly property bool isHorizontalEdge: modelData === "top" || modelData === "bottom"
            readonly property real stripSpan: Math.max(1, isHorizontalEdge ? root.width : root.height)
            readonly property real stripThick: Math.min(root.clampedEdgeThickness,
                                                        Math.max(1, isHorizontalEdge ? root.height : root.width))
            readonly property string edgeStyle: root.effectiveStyle === "circle" ? "bars" : root.effectiveStyle

            objectName: "desktopVisualizerEdge-" + modelData
            width: stripSpan
            height: stripThick
            x: modelData === "bottom" || modelData === "top"
               ? 0
               : (modelData === "left"
                  ? stripThick / 2 - stripSpan / 2
                  : root.width - stripThick / 2 - stripSpan / 2)
            y: modelData === "bottom"
               ? root.height - stripThick
               : (modelData === "top"
                  ? 0
                  : root.height / 2 - stripThick / 2)
            rotation: modelData === "top" ? 180
                    : (modelData === "left" ? 90
                       : (modelData === "right" ? 270 : 0))
            transformOrigin: Item.Center
            opacity: root.shown ? root.clampedOpacity : 0

            Behavior on opacity {
                enabled: !root.usingSample
                NumberAnimation {
                    duration: VitrailTokens.duration("slow")
                    easing.type: Easing.OutCubic
                }
            }

            Canvas {
                id: edgeCanvas

                objectName: "desktopVisualizerEdgeCanvas-" + edgeStrip.modelData
                anchors.fill: parent
                visible: true
                onWidthChanged: if (visible) requestPaint()
                onHeightChanged: if (visible) requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: {
                    var ctx = getContext("2d")
                    if (ctx)
                        root.paintSpectrum(ctx, width, height, edgeStrip.edgeStyle, root.effectiveColorMode,
                                           root.effectiveValues, root.resolvedTint, true)
                }

                Connections {
                    target: root
                    function onEffectiveValuesChanged() { if (edgeCanvas.visible) edgeCanvas.requestPaint() }
                    function onVariantChanged() { if (edgeCanvas.visible) edgeCanvas.requestPaint() }
                    function onColorModeChanged() { if (edgeCanvas.visible) edgeCanvas.requestPaint() }
                    function onResolvedTintChanged() { if (edgeCanvas.visible) edgeCanvas.requestPaint() }
                }

                Connections {
                    target: VitrailTokens
                    function onPaletteChanged() { if (edgeCanvas.visible) edgeCanvas.requestPaint() }
                }
            }
        }
    }
}
