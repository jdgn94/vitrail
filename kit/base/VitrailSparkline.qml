import QtQuick
import ".."

// A line graph of `values`, oldest first, newest at the right edge. A null (or
// non-finite) value is a gap: the line breaks there instead of dropping to
// zero. The y axis runs from 0 to `maximum`; the area under the line is a
// soft gradient of the tone.
Item {
    id: root

    property var values: []
    property real maximum: 100
    // How many points the graph is wide; the ring's capacity.
    property int capacity: 60
    // Subtle dashed horizontal guide lines; a secondary series turns them off.
    property bool showGrid: true
    property bool smooth: true
    property bool showEndpoint: true
    // A family from VitrailVariants.tone.
    property string tone: "primary"
    readonly property var family: VitrailVariants.tone[root.tone] || VitrailVariants.tone.primary
    readonly property color stroke: VitrailTokens.color(root.family.role, "transparent")
    readonly property color grid: Qt.alpha(VitrailTokens.color("foreground", "transparent"), VitrailTokens.graph.grid)

    implicitWidth: VitrailTokens.size("display") * 6
    implicitHeight: VitrailTokens.size("display") * 1.2

    onValuesChanged: canvas.requestPaint()
    onMaximumChanged: canvas.requestPaint()
    onStrokeChanged: canvas.requestPaint()
    onGridChanged: canvas.requestPaint()
    onSmoothChanged: canvas.requestPaint()
    onShowEndpointChanged: canvas.requestPaint()
    onShowGridChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            var context = getContext("2d")
            context.reset()
            var w = width
            var h = height
            if (w <= 0 || h <= 0)
                return

            var g = VitrailTokens.graph
            var padY = g.padY
            var innerH = Math.max(1, h - 2 * padY)
            var list = root.values || []
            var top = root.maximum > 0 ? root.maximum : 1
            var step = root.capacity > 1 ? w / (root.capacity - 1) : w
            // The newest point sits on the right edge; a short list starts later.
            var first = w - (list.length - 1) * step

            if (root.showGrid) {
                context.strokeStyle = root.grid
                context.lineWidth = 1
                context.setLineDash([g.dashOn, g.dashOff])
                for (var guide = 1; guide <= 2; guide++) {
                    var gy = Math.round(h * guide / 3) + 0.5
                    context.beginPath()
                    context.moveTo(0, gy)
                    context.lineTo(w, gy)
                    context.stroke()
                }
                context.setLineDash([])
            }

            function at(index) {
                var value = Number(list[index])
                if (list[index] === null || list[index] === undefined || !isFinite(value))
                    return null
                var share = Math.max(0, Math.min(value / top, 1))
                return { x: first + index * step, y: padY + innerH * (1 - share) }
            }

            function tracePoints(ctx, run, startSubpath) {
                if (run.length === 0)
                    return
                if (startSubpath)
                    ctx.moveTo(run[0].x, run[0].y)
                else
                    ctx.lineTo(run[0].x, run[0].y)

                if (run.length === 1) {
                    if (startSubpath)
                        ctx.lineTo(run[0].x, run[0].y)
                    return
                }
                if (run.length === 2 || !root.smooth) {
                    for (var i = 1; i < run.length; i++)
                        ctx.lineTo(run[i].x, run[i].y)
                    return
                }
                for (var j = 1; j < run.length - 2; j++) {
                    var midX = (run[j].x + run[j + 1].x) / 2
                    var midY = (run[j].y + run[j + 1].y) / 2
                    ctx.quadraticCurveTo(run[j].x, run[j].y, midX, midY)
                }
                ctx.quadraticCurveTo(run[run.length - 2].x, run[run.length - 2].y,
                                     run[run.length - 1].x, run[run.length - 1].y)
            }

            var gradient = context.createLinearGradient(0, padY, 0, h)
            gradient.addColorStop(0, Qt.alpha(root.stroke, g.fillTop))
            gradient.addColorStop(1, Qt.alpha(root.stroke, g.fillBottom))

            var run = []
            function flush() {
                if (run.length === 0)
                    return

                context.beginPath()
                context.moveTo(run[0].x, h)
                tracePoints(context, run, false)
                context.lineTo(run[run.length - 1].x, h)
                context.closePath()
                context.fillStyle = gradient
                context.fill()

                context.beginPath()
                tracePoints(context, run, true)
                context.strokeStyle = root.stroke
                context.lineWidth = g.line
                context.lineCap = "round"
                context.lineJoin = "round"
                context.stroke()

                if (root.showEndpoint) {
                    var last = run[run.length - 1]
                    context.beginPath()
                    context.arc(last.x, last.y, g.dotHaloRadius, 0, Math.PI * 2)
                    context.fillStyle = Qt.alpha(root.stroke, g.dotHaloAlpha)
                    context.fill()

                    context.beginPath()
                    context.arc(last.x, last.y, g.dotRadius, 0, Math.PI * 2)
                    context.fillStyle = root.stroke
                    context.fill()
                }
                run = []
            }

            for (var index = 0; index < list.length; index++) {
                var point = at(index)
                if (point === null)
                    flush()
                else
                    run.push(point)
            }
            flush()
        }
    }
}
