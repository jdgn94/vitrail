import QtQuick
import QtTest
import "../../kit"
import "../../kit/base"
import "../../kit/composed"
import "../../bar/widgets"
import "../../kit/visualiser.js" as Vis

// The visualiser: cava's frame numbers become bar levels, and the five
// approved looks resolve to their primitive (bars, reflection, panel, circle,
// waves).
TestCase {
    id: testCase

    name: "Visualiser"
    when: windowShown
    visible: true
    width: 800
    height: 400

    VitrailPalette {
        id: palette
    }

    Component {
        id: visualiserComponent

        VitrailVisualiser {
            width: 400
            height: 120
        }
    }

    Component {
        id: radialComponent

        VitrailRadial {
            width: 400
            height: 120
            values: [0, 25, 50, 75, 100]
        }
    }

    Component {
        id: wavesComponent

        VitrailWaves {
            width: 400
            height: 120
            values: [0, 25, 50, 75, 100]
        }
    }

    Component {
        id: desktopVisualizerComponent

        DesktopVisualizer {
            width: 520
            height: 140
        }
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function test_a_frame_is_padded_truncated_and_clamped() {
        var values = Vis.values("10;200;-5;oops", 6)
        compare(values.length, 6)
        compare(values[0], 10)
        compare(values[1], 100)
        compare(values[2], 0)
        compare(values[3], 0)
        compare(values[4], 0)
        compare(values[5], 0)
        compare(Vis.values("1;2;3", 2), [1, 2])
    }

    function test_a_document_is_accepted() {
        compare(Vis.values({ values: [25, 75] }, 3), [25, 75, 0])
        compare(Vis.values([40], 2), [40, 0])
    }

    function test_a_level_is_a_fraction_of_cava_max_range() {
        compare(Vis.level(0), 0)
        compare(Vis.level(50), 0.5)
        compare(Vis.level(100), 1)
        compare(Vis.level(undefined), 0)
        compare(Vis.level("120"), 1)
    }

    function test_the_five_looks_resolve() {
        var visualiser = createTemporaryObject(visualiserComponent, testCase)
        verify(visualiser)

        compare(visualiser.shape, "bars")
        compare(visualiser.look.panel, false)
        compare(visualiser.look.reflection, false)

        visualiser.variant = "reflection"
        compare(visualiser.shape, "bars")
        compare(visualiser.look.reflection, true)
        compare(visualiser.look.panel, false)

        visualiser.variant = "panel"
        compare(visualiser.shape, "bars")
        compare(visualiser.look.panel, true)
        compare(visualiser.look.reflection, false)

        visualiser.variant = "circle"
        compare(visualiser.shape, "circle")
        compare(visualiser.look.panel, false)
        compare(visualiser.look.reflection, false)

        visualiser.variant = "waves"
        compare(visualiser.shape, "waves")
        compare(visualiser.look.panel, false)
        compare(visualiser.look.reflection, false)
    }

    function test_an_unknown_look_falls_back_to_bars() {
        var visualiser = createTemporaryObject(visualiserComponent, testCase)
        visualiser.variant = "helix"
        compare(visualiser.shape, "bars")
        compare(visualiser.look.panel, false)
        compare(visualiser.look.reflection, false)
    }

    function test_the_component_keeps_the_frame_values() {
        var visualiser = createTemporaryObject(visualiserComponent, testCase)
        visualiser.values = [0, 25, 100]
        compare(visualiser.values, [0, 25, 100])
        compare(visualiser.bars, VitrailTokens.visualiser.bars)
    }

    function test_the_radial_places_one_bar_per_level_around_the_centre() {
        var ring = { radius: 1.0, inner: 0.5, coverage: 0.5 }
        var bars = Vis.radial([0, 50, 75, 100], 4, 200, 100, ring, 0.04)

        compare(bars.length, 4)
        compare(bars[0].rotation, -180)
        fuzzyCompare(bars[0].x, 100, 0.0001)
        verify(bars[0].y < 50)
        fuzzyCompare(bars[2].x, 100, 0.0001)
        verify(bars[2].y > 50)
        verify(bars[3].length > bars[1].length)
        verify(bars[1].length > bars[0].length)
        fuzzyCompare(bars[0].length, 50 * 0.04, 0.0001)
        compare(bars[0].thickness, bars[3].thickness)
        verify(bars[0].thickness >= 1)
    }

    function test_the_radial_uses_the_token_count() {
        var radial = createTemporaryObject(radialComponent, testCase)
        verify(radial)

        compare(radial.count, VitrailTokens.visualiser.circle.count)
        compare(radial.bars.length, VitrailTokens.visualiser.circle.count)
        verify(radial.bars[0].rotation === -180)
    }

    function test_the_waves_paint_one_polyline_per_line() {
        var wave = { lines: 3, amplitude: 0.4, spread: 0.2 }
        var lines = Vis.wave([50, 50, 50, 50], 4, 300, 100, wave)

        compare(lines.length, 3)
        compare(lines[0].length, 4)
        fuzzyCompare(lines[0][0].x, 0, 0.0001)
        fuzzyCompare(lines[0][3].x, 300, 0.0001)
        fuzzyCompare(lines[0][0].y, 30, 0.0001)
        fuzzyCompare(lines[1][0].y, 50, 0.0001)
        fuzzyCompare(lines[2][0].y, 70, 0.0001)

        var loud = Vis.wave([100, 100], 2, 100, 100, wave)
        fuzzyCompare(loud[1][0].y, 50 - 40, 0.0001)
    }

    function test_the_waves_component_uses_the_token_points() {
        var wave = createTemporaryObject(wavesComponent, testCase)
        verify(wave)

        compare(wave.count, VitrailTokens.visualiser.waves.count)
        compare(wave.lines.length, VitrailTokens.visualiser.waves.lines)
        for (var i = 0; i < wave.lines.length; i++)
            compare(wave.lines[i].length, VitrailTokens.visualiser.waves.count)
    }

    function test_sample_frame_is_silent_and_normalize_angle_helpers() {
        var defSample = Vis.sampleFrame(0)
        compare(defSample.length, 32)
        var minVal = 100
        var maxVal = 0
        for (var i = 0; i < defSample.length; i++) {
            verify(defSample[i] >= 12 && defSample[i] <= 95, "sampleFrame value out of 12..95: " + defSample[i])
            minVal = Math.min(minVal, defSample[i])
            maxVal = Math.max(maxVal, defSample[i])
        }
        verify(maxVal - minVal >= 20, "sampleFrame should have lively dynamic range")
        var shifted = Vis.sampleFrame(1.5, 16)
        compare(shifted.length, 16)
        verify(!Vis.isSilent(shifted))
        verify(JSON.stringify(Vis.sampleFrame(0, 16)) !== JSON.stringify(shifted))

        compare(Vis.isSilent(null), true)
        compare(Vis.isSilent([]), true)
        compare(Vis.isSilent([0, 0.2, 0.5]), true)
        compare(Vis.isSilent("0;0.1;0.5"), true)
        compare(Vis.isSilent([0, 0.6]), false)
        compare(Vis.isSilent({ values: [0, 12] }), false)

        compare(Vis.normalizeAngle(0), 0)
        compare(Vis.normalizeAngle(45), 45)
        compare(Vis.normalizeAngle(360), 0)
        compare(Vis.normalizeAngle(-90), 270)
        compare(Vis.normalizeAngle(450), 90)
        compare(Vis.normalizeAngle("180"), 180)
        compare(Vis.normalizeAngle("bad"), 0)
        compare(Vis.normalizeAngle(null), 0)
        compare(Vis.normalizeAngle(NaN), 0)
    }

    function test_desktop_visualizer_styles_rotation_silence_sample_and_tint() {
        var vis = createTemporaryObject(desktopVisualizerComponent, testCase, {
            values: [20, 60, 80, 40],
            audioPlaying: true
        })
        verify(vis !== null)
        waitForRendering(vis)

        var core = findChild(vis, "desktopVisualizerCore")
        verify(core !== null)
        compare(vis.effectiveStyle, "bars")
        compare(vis.implicitWidth, 520)
        compare(vis.implicitHeight, 140)
        compare(vis.shown, true)
        compare(core.variant, "bars")

        vis.variant = "waves"
        waitForRendering(vis)
        compare(vis.effectiveStyle, "waves")
        compare(core.shape, "waves")

        vis.variant = "circle"
        waitForRendering(vis)
        compare(vis.effectiveStyle, "circle")
        compare(vis.implicitWidth, 260)
        compare(vis.implicitHeight, 260)
        compare(core.shape, "circle")

        vis.variant = "reflection"
        waitForRendering(vis)
        compare(vis.effectiveStyle, "reflection")
        compare(core.look.reflection, true)

        // Rotation
        vis.angle = 90
        compare(core.rotation, 90)
        vis.angle = -45
        compare(core.rotation, 315)

        // Adaptive tint vs fallback primary
        vis.adaptiveTint = true
        vis.accentTint = "#ff5500"
        compare(vis.resolvedTint, Qt.color("#ff5500"))
        vis.adaptiveTint = false
        compare(vis.resolvedTint, VitrailTokens.color("primary", "#a8c7fa"))

        // Silence hides when hideOnSilence is true, stays visible when false or previewSample
        vis.audioPlaying = false
        vis.values = [0, 0, 0]
        compare(vis.hasLiveAudio, false)
        compare(vis.shown, false)
        tryCompare(core, "opacity", 0, 1000)

        vis.hideOnSilence = false
        compare(vis.shown, true)
        tryCompare(core, "opacity", 1, 1000)

        vis.hideOnSilence = true
        vis.previewSample = true
        compare(vis.usingSample, true)
        compare(vis.shown, true)
        compare(core.opacity, 1)
        verify(!Vis.isSilent(vis.effectiveValues))
    }

    function test_desktop_visualizer_horizon_gradient_and_edge_placements() {
        var vis = createTemporaryObject(desktopVisualizerComponent, testCase, {
            width: 800,
            height: 600,
            variant: "horizon",
            colorMode: "gradient",
            previewSample: true,
            audioPlaying: false,
            values: []
        })
        verify(vis !== null)
        waitForRendering(vis)

        compare(vis.effectiveStyle, "horizon")
        compare(vis.effectiveColorMode, "gradient")
        compare(vis.effectivePlacement, "free")
        compare(vis.isEdgeMode, false)
        compare(vis.shown, true)

        var canvas = findChild(vis, "desktopVisualizerCanvas")
        var core = findChild(vis, "desktopVisualizerCore")
        verify(canvas !== null)
        verify(core !== null)
        compare(canvas.visible, true)
        compare(core.visible, false)
        compare(canvas.opacity, vis.clampedOpacity)

        // Gradient mode on bars also uses canvas
        vis.variant = "bars"
        waitForRendering(vis)
        compare(canvas.visible, true)
        compare(core.visible, false)

        // Bottom edge mode
        vis.placement = "bottom"
        vis.edgeThickness = 110
        waitForRendering(vis)
        compare(vis.isEdgeMode, true)
        compare(vis.edgeList, ["bottom"])
        var bottomEdge = findChild(vis, "desktopVisualizerEdge-bottom")
        verify(bottomEdge !== null)
        compare(bottomEdge.x, 0)
        compare(bottomEdge.y, 600 - 110)
        compare(bottomEdge.width, 800)
        compare(bottomEdge.height, 110)
        compare(bottomEdge.rotation, 0)

        // Top + Bottom dual edges
        vis.placement = "topBottom"
        vis.variant = "horizon"
        waitForRendering(vis)
        compare(vis.edgeList, ["top", "bottom"])
        var topEdge = findChild(vis, "desktopVisualizerEdge-top")
        bottomEdge = findChild(vis, "desktopVisualizerEdge-bottom")
        verify(topEdge !== null && bottomEdge !== null)
        compare(topEdge.y, 0)
        compare(topEdge.rotation, 180)
        compare(bottomEdge.rotation, 0)

        // Left + Right edges
        vis.placement = "leftRight"
        waitForRendering(vis)
        var leftEdge = findChild(vis, "desktopVisualizerEdge-left")
        var rightEdge = findChild(vis, "desktopVisualizerEdge-right")
        verify(leftEdge !== null && rightEdge !== null)
        compare(leftEdge.rotation, 90)
        compare(rightEdge.rotation, 270)

        // All 4 edges render via unified continuous perimeter canvas (zero overlapping corner strips)
        vis.placement = "allEdges"
        waitForRendering(vis)
        compare(vis.edgeList, ["top", "bottom", "left", "right"])
        compare(vis.isPerimeterMode, true)
        var perimeter = findChild(vis, "desktopVisualizerPerimeter")
        verify(perimeter !== null && perimeter.visible)
        compare(findChild(vis, "desktopVisualizerEdge-top"), null)
        compare(findChild(vis, "desktopVisualizerEdge-bottom"), null)
        compare(findChild(vis, "desktopVisualizerEdge-left"), null)
        compare(findChild(vis, "desktopVisualizerEdge-right"), null)
    }

    function test_desktop_visualizer_edge_fused_and_frame_color_mode() {
        var vis = createTemporaryObject(desktopVisualizerComponent, testCase, {
            width: 800,
            height: 600,
            colorMode: "",
            placement: "free",
            previewSample: true
        })
        verify(vis !== null)
        waitForRendering(vis)

        // Unset colorMode defaults to "theme" in free mode and "frame" in edge mode
        compare(vis.isEdgeMode, false)
        compare(vis.effectiveColorMode, "theme")

        vis.placement = "bottom"
        waitForRendering(vis)
        compare(vis.isEdgeMode, true)
        compare(vis.effectiveColorMode, "frame")

        // Explicit colorMode overrides default
        vis.colorMode = "theme"
        compare(vis.effectiveColorMode, "theme")
        vis.colorMode = "gradient"
        compare(vis.effectiveColorMode, "gradient")
        vis.colorMode = "frame"
        compare(vis.effectiveColorMode, "frame")

        // Corner-friendly smooth envelope tapers first/last ~6% of samples
        verify(vis.edgeEnvelope(0, 64) <= 0.2)
        compare(vis.edgeEnvelope(32, 64), 1.0)
        verify(vis.edgeEnvelope(63, 64) <= 0.2)

        // Single/opposite edge styles use edgeCanvas directly (no VitrailVisualiser inside edge strips)
        vis.placement = "topBottom"
        var styles = ["bars", "horizon", "waves", "reflection"]
        for (var s = 0; s < styles.length; s++) {
            vis.variant = styles[s]
            waitForRendering(vis)
            var activeEdges = ["top", "bottom"]
            for (var e = 0; e < activeEdges.length; e++) {
                var strip = findChild(vis, "desktopVisualizerEdge-" + activeEdges[e])
                verify(strip !== null)
                var canvas = findChild(strip, "desktopVisualizerEdgeCanvas-" + activeEdges[e])
                verify(canvas !== null && canvas.visible)
                for (var c = 0; c < strip.children.length; c++) {
                    var child = strip.children[c]
                    verify(child.shape === undefined, "edgeStrip must not contain VitrailVisualiser")
                }
            }
        }

        // allEdges renders all styles via the single continuous perimeterCanvas
        vis.placement = "allEdges"
        var perimeter = findChild(vis, "desktopVisualizerPerimeter")
        verify(perimeter !== null)
        for (var p = 0; p < styles.length; p++) {
            vis.variant = styles[p]
            waitForRendering(vis)
            verify(perimeter.visible)
            compare(findChild(vis, "desktopVisualizerEdge-top"), null)
        }
    }

    function _recordingCtx() {
        var gradStub = { addColorStop: function () {} }
        var state = {
            fillCalls: [],
            strokeCount: 0,
            subpaths: [],
            current: null
        }
        function startSubpath(x, y) {
            state.current = [{ x: x, y: y }]
            state.subpaths.push(state.current)
        }
        var ctx = {
            _state: state,
            fillStyle: "",
            strokeStyle: "",
            lineWidth: 1,
            lineCap: "butt",
            lineJoin: "miter",
            globalAlpha: 1.0,
            clearRect: function () {},
            save: function () {},
            restore: function () {},
            translate: function () {},
            rotate: function () {},
            createLinearGradient: function () { return gradStub },
            createRadialGradient: function () { return gradStub },
            beginPath: function () {
                state.subpaths = []
                state.current = null
            },
            moveTo: function (x, y) { startSubpath(x, y) },
            lineTo: function (x, y) { if (state.current) state.current.push({ x: x, y: y }) },
            quadraticCurveTo: function (_cx, _cy, x, y) { if (state.current) state.current.push({ x: x, y: y }) },
            arcTo: function (_x1, _y1, x2, y2, _r) { if (state.current) state.current.push({ x: x2, y: y2 }) },
            closePath: function () {},
            fill: function (rule) { state.fillCalls.push(rule === undefined ? "nonzero" : String(rule)) },
            stroke: function () { state.strokeCount += 1 }
        }
        return ctx
    }

    function _signedArea(pts) {
        if (!pts || pts.length < 3)
            return 0
        var area = 0
        for (var i = 0; i < pts.length; i++) {
            var a = pts[i]
            var b = pts[(i + 1) % pts.length]
            area += (a.x * b.y - b.x * a.y)
        }
        return area * 0.5
    }

    function test_desktop_visualizer_perimeter_nonzero_winding_and_clean_bars() {
        var vis = createTemporaryObject(desktopVisualizerComponent, testCase, {
            width: 400,
            height: 300,
            placement: "allEdges",
            edgeThickness: 60,
            cornerRadius: 16,
            previewSample: false
        })
        verify(vis !== null)
        waitForRendering(vis)

        var activeValues = []
        for (var i = 0; i < 32; i++)
            activeValues.push(30 + (i % 5) * 15)

        var perimeterStyles = ["horizon", "waves", "bars", "reflection"]
        for (var s = 0; s < perimeterStyles.length; s++) {
            var style = perimeterStyles[s]
            var ctx = _recordingCtx()
            vis.paintPerimeter(ctx, 400, 300, style, "frame", activeValues, "#a8c7fa")
            verify(ctx._state.fillCalls.length > 0, style + " must fill perimeter")
            for (var f = 0; f < ctx._state.fillCalls.length; f++)
                compare(ctx._state.fillCalls[f], "nonzero", style + " must never pass evenodd")

            // For perimeter fill, outer rect is subpath[0] (CW => positive area in Y-down),
            // inner cutout is subpath[1] (CCW => negative area in Y-down) — verify on first fill call
            var ctxFill = _recordingCtx()
            var firstFillSubpaths = null
            var origFill = ctxFill.fill
            ctxFill.fill = function (rule) {
                if (firstFillSubpaths === null)
                    firstFillSubpaths = ctxFill._state.subpaths.slice()
                origFill(rule)
            }
            vis.paintPerimeter(ctxFill, 400, 300, style, "frame", activeValues, "#a8c7fa")
            verify(firstFillSubpaths !== null && firstFillSubpaths.length >= 2, style + " cutout needs outer + inner subpaths")
            var outerArea = _signedArea(firstFillSubpaths[0])
            var innerArea = _signedArea(firstFillSubpaths[1])
            verify(outerArea > 0, style + " outer rect must be CW (area=" + outerArea + ")")
            verify(innerArea < 0, style + " inner cutout must be CCW (area=" + innerArea + ")")
        }

        // Silent frame bars must have no 1px wireframe stroke and no little nubs above collarH
        var silentValues = []
        for (var z = 0; z < 32; z++)
            silentValues.push(0)
        var silentCtx = _recordingCtx()
        vis.paintEdgeBars(silentCtx, 400, 60, "frame", silentValues, "#a8c7fa", false, true, 0)
        compare(silentCtx._state.strokeCount, 0, "frame bars must not draw wireframe stroke")
        verify(silentCtx._state.subpaths.length === 1)
        var collarH = Math.max(3, Math.min(6, 60 * 0.06))
        var silentPts = silentCtx._state.subpaths[0]
        for (var p = 0; p < silentPts.length; p++)
            verify(silentPts[p].y >= 60 - collarH - 0.001, "silent edge bars must stay flush at collarH")

        // Real offscreen rendering check: center of allEdges perimeter must remain 100% transparent
        vis.colorMode = "frame"
        vis.values = activeValues
        vis.audioPlaying = true
        var perimeter = findChild(vis, "desktopVisualizerPerimeter")
        verify(perimeter !== null)
        for (var r = 0; r < perimeterStyles.length; r++) {
            vis.variant = perimeterStyles[r]
            perimeter.requestPaint()
            waitForRendering(perimeter)
            var ctx2d = perimeter.getContext("2d")
            var centerAlpha = ctx2d ? ctx2d.getImageData(200, 150, 1, 1).data[3] : -1
            var edgeAlpha = ctx2d ? ctx2d.getImageData(200, 2, 1, 1).data[3] : -1
            compare(centerAlpha, 0, perimeterStyles[r] + " center canvas pixel must be transparent (alpha=0)")
            verify(edgeAlpha > 0, perimeterStyles[r] + " edge canvas pixel must be painted (alpha=" + edgeAlpha + ")")
        }
    }

    function test_edges_for_placement_maps_all_placements() {
        compare(Vis.edgesForPlacement("bottom"), ["bottom"])
        compare(Vis.edgesForPlacement("top"), ["top"])
        compare(Vis.edgesForPlacement("left"), ["left"])
        compare(Vis.edgesForPlacement("right"), ["right"])
        compare(Vis.edgesForPlacement("topBottom"), ["top", "bottom"])
        compare(Vis.edgesForPlacement("leftRight"), ["left", "right"])
        compare(Vis.edgesForPlacement("allEdges"), ["top", "bottom", "left", "right"])
        compare(Vis.edgesForPlacement("free"), [])
        compare(Vis.edgesForPlacement(""), [])
        compare(Vis.edgesForPlacement(null), [])
        compare(Vis.edgesForPlacement("diagonal"), [])
    }
}
