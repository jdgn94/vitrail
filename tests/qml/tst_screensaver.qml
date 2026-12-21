import QtQuick
import QtTest
import "../../kit"
import "../../bar/screensaver"
import "../../bar/screensaver/screensaver.js" as Screensaver

// Pure engine & UI tests for Vitrail's multi-monitor static-aware screensaver.
TestCase {
    id: testCase

    name: "Screensaver"
    when: windowShown
    visible: true
    width: 640
    height: 360

    VitrailPalette {
        id: palette
    }

    Component {
        id: viewComponent

        ScreensaverView {
            width: 640
            height: 360
        }
    }

    SignalSpy {
        id: wakeSpy
        signalName: "wakeRequested"
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function test_resolve_style_concrete_and_random() {
        compare(Screensaver.CONCRETE_STYLES.length, 9)
        compare(Screensaver.STYLES.length, 10)
        for (var i = 0; i < Screensaver.CONCRETE_STYLES.length; i++) {
            var s = Screensaver.CONCRETE_STYLES[i]
            compare(Screensaver.resolveStyle(s, 42), s)
        }
        var r1 = Screensaver.resolveStyle("random", 3)
        var r2 = Screensaver.resolveStyle("random", 3)
        compare(r1, r2)
        verify(Screensaver.CONCRETE_STYLES.indexOf(r1) >= 0)
        verify(Screensaver.resolveStyle("unknown", 7) !== "")
    }

    function test_ascii_frames_dimensions_and_motion() {
        var cols = 42
        var rows = 18
        var f0 = Screensaver.asciiMorphFrame(0.0, cols, rows)
        var f1 = Screensaver.asciiMorphFrame(9.5, cols, rows)
        var lines0 = f0.split("\n")
        var lines1 = f1.split("\n")
        compare(lines0.length, rows)
        compare(lines0[0].length, cols)
        compare(lines1.length, rows)
        verify(f0 !== f1)

        var t0 = Screensaver.asciiTideFrame(0.0, cols, rows)
        var t1 = Screensaver.asciiTideFrame(3.0, cols, rows)
        var tlines0 = t0.split("\n")
        compare(tlines0.length, rows)
        compare(tlines0[0].length, cols)
        verify(t0 !== t1)
    }

    function test_step_bubbles_wall_bounce_and_elastic_collision() {
        // Wall bounce
        var wall = [{ x: 15, y: 20, vx: -100, vy: -80, r: 20, hue: 0, wobblePhase: 0 }]
        Screensaver.stepBubbles(wall, 0.05, 200, 200)
        verify(wall[0].x >= 20)
        verify(wall[0].y >= 20)
        verify(wall[0].vx > 0)
        verify(wall[0].vy > 0)

        // Pairwise elastic collision separation
        var pair = [
            { x: 92, y: 100, vx: 80, vy: 0, r: 20, hue: 0, wobblePhase: 0 },
            { x: 120, y: 100, vx: -80, vy: 0, r: 20, hue: 0.5, wobblePhase: 0 }
        ]
        Screensaver.stepBubbles(pair, 0.1, 400, 400)
        var dx = pair[1].x - pair[0].x
        var dy = pair[1].y - pair[0].y
        verify(Math.hypot(dx, dy) >= 39.9)
        verify(pair[0].vx < 0)
        verify(pair[1].vx > 0)
    }

    function test_fireflies_constellations_orbits_and_stained_seeds() {
        var fireflies = Screensaver.createFireflies(10, 640, 360, 1)
        compare(fireflies.length, 10)
        var x0 = fireflies[0].x
        Screensaver.stepFireflies(fireflies, 0.05, 640, 360)
        verify(fireflies[0].x >= 0 && fireflies[0].x <= 640)
        verify(fireflies[0].y >= 0 && fireflies[0].y <= 360)
        verify(fireflies[0].x !== x0 || fireflies[0].vy !== 0)

        var nodes = Screensaver.createConstellations(8, 640, 360, 2)
        compare(nodes.length, 8)
        Screensaver.stepConstellations(nodes, 0.05, 640, 360)
        var links = Screensaver.constellationLinks(nodes, 900)
        verify(links.length > 0)
        verify(links[0].alpha > 0 && links[0].alpha <= 1)

        var pt = Screensaver.orbitPoint(2.5, 1, 320, 180, 140, 90)
        verify(isFinite(pt.x) && isFinite(pt.y))

        var seeds = Screensaver.createStainedSeeds(12, 640, 360, 4)
        compare(seeds.length, 12)
        Screensaver.stepStainedSeeds(seeds, 0.05, 640, 360)
        verify(seeds[0].x >= 0 && seeds[0].x <= 640)
    }

    function test_should_activate_static_monitor() {
        var base = {
            enabled: true,
            locked: false,
            inhibited: false,
            caffeine: false,
            fullscreen: false,
            focused: false,
            pointerInside: false,
            active: false,
            lastActivityMs: 1000
        }
        compare(Screensaver.shouldActivateStaticMonitor(base, 301000, 300000), true)
        compare(Screensaver.shouldActivateStaticMonitor(base, 100000, 300000), false)

        var blockers = ["locked", "inhibited", "caffeine", "pointerInside", "active", "fullscreenBlocked"]
        for (var i = 0; i < blockers.length; i++) {
            var blocked = Object.assign({}, base)
            blocked[blockers[i]] = true
            compare(Screensaver.shouldActivateStaticMonitor(blocked, 900000, 300000), false)
        }
        compare(Screensaver.shouldActivateStaticMonitor(Object.assign({}, base, { focused: true, userInputIdle: false }), 900000, 300000), false)
        compare(Screensaver.shouldActivateStaticMonitor(Object.assign({}, base, { focused: true, userInputIdle: true }), 900000, 300000), true)
        compare(Screensaver.shouldActivateStaticMonitor(Object.assign({}, base, { fullscreen: true, focused: false }), 900000, 300000), true)
        var disabled = Object.assign({}, base, { enabled: false })
        compare(Screensaver.shouldActivateStaticMonitor(disabled, 900000, 300000), false)
    }

    function test_view_renders_all_styles_and_clock_toggle() {
        var view = createTemporaryObject(viewComponent, testCase, { active: true })
        verify(view)
        waitForRendering(view)

        var clock = findChild(view, "screensaverClock")
        verify(clock)
        compare(clock.visible, true)
        view.showClock = false
        compare(clock.visible, false)
        view.showClock = true
        compare(clock.visible, true)

        var expectedObject = {
            asciiMorph: "sceneAscii",
            asciiTide: "sceneAscii",
            rainPuddle: "sceneRainPuddle",
            aurora: "sceneAurora",
            bubbles: "sceneCanvas",
            stainedGlass: "sceneCanvas",
            constellations: "sceneCanvas",
            orbits: "sceneCanvas",
            fireflies: "sceneCanvas"
        }

        for (var i = 0; i < Screensaver.CONCRETE_STYLES.length; i++) {
            var styleId = Screensaver.CONCRETE_STYLES[i]
            view.style = styleId
            compare(view.resolvedStyle, styleId)
            var scene = findChild(view, expectedObject[styleId])
            verify(scene)
            compare(scene.visible, true)
            if (expectedObject[styleId] === "sceneAscii") {
                var grid = findChild(view, "asciiGrid")
                verify(grid)
                verify(grid.text.length > 0)
            }
        }
        var canvasStyles = ["bubbles", "stainedGlass", "constellations", "orbits", "fireflies"]
        for (var ci = 0; ci < canvasStyles.length; ci++) {
            view.style = canvasStyles[ci]
            view.stepFrame(0.016)
            view.stepFrame(0.016)
            waitForRendering(view)
        }

        view.paletteMode = "mono"
        compare(view.colors.bg, "#07080a")
        view.paletteMode = "vivid"
        compare(view.colors.primary, "#5ef2ff")
        view.paletteMode = "theme"
        verify(view.colors.primary !== "")

        view.style = "random"
        view.seed = 4
        verify(Screensaver.CONCRETE_STYLES.indexOf(view.resolvedStyle) >= 0)
    }

    function test_view_wake_input_interactive_vs_preview() {
        var view = createTemporaryObject(viewComponent, testCase, {
            active: true,
            interactive: true,
            style: "asciiMorph"
        })
        verify(view)
        waitForRendering(view)
        wakeSpy.target = view
        wakeSpy.clear()

        mouseClick(view, view.width / 2, view.height / 2)
        compare(wakeSpy.count, 1)

        view.forceActiveFocus()
        keyClick(Qt.Key_Space)
        compare(wakeSpy.count, 2)

        // Significant pointer movement (> 12 px) triggers wakeRequested
        mouseMove(view, 40, 40)
        mouseMove(view, 80, 40)
        verify(wakeSpy.count >= 3)

        view.interactive = false
        wakeSpy.clear()
        mouseClick(view, view.width / 2, view.height / 2)
        mouseMove(view, 120, 40)
        keyClick(Qt.Key_Escape)
        compare(wakeSpy.count, 0)
    }
}
