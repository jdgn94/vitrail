pragma ComponentBehavior: Bound
import QtQuick
import "../kit"
import "../kit/base"
import "media.js" as Media

// Seekable playback progress control with six visual styles:
//   wave   animated sine wave over the shell slider
//   bar    clean shell slider without wave
//   bars   SoundCloud-style deterministic vertical waveform bars
//   dots   segmented rounded capsules that light up along progress
//   glow   thin continuous bar with a luminous pulsing head
//   oneui  glossy pill track with moving shimmer and crisp vertical thumb
Item {
    id: root

    property string sliderStyle: "wave"
    property real from: 0
    property real to: 0
    property real value: 0
    property bool playing: false
    property bool readOnly: false
    property string seed: ""
    property color accentColor: VitrailTokens.color("primary", "#a8c7fa")
    property color trackColor: VitrailTokens.solid("foreground", 0.2)
    property color thumbColor: accentColor
    property bool backdropMode: false

    readonly property bool pressed: dragArea.pressed || barSlider.pressed

    signal moved(real value)

    readonly property var look: VitrailTokens.media.slider
    readonly property var waveLook: VitrailTokens.media.progress
    readonly property string activeStyle: Media.normalizeSliderStyle(root.sliderStyle)
    readonly property real span: Math.max(0, root.to - root.from)
    readonly property real progress: root.span > 0
                                   ? Math.max(0, Math.min(1, (root.value - root.from) / root.span))
                                   : 0
    readonly property color effectiveTrackColor: root.backdropMode
                                                 ? Qt.rgba(1, 1, 1, 0.34)
                                                 : root.trackColor
    readonly property bool usesShellSlider: root.activeStyle === "wave" || root.activeStyle === "bar"
    readonly property var waveform: Media.waveformHeights(root.seed, root.look.waveformCount)
    property real hoverRatio: -1

    implicitWidth: VitrailTokens.media.panel.width
    implicitHeight: Math.max(barSlider.implicitHeight, root.look.height)

    activeFocusOnTab: !root.readOnly && !root.usesShellSlider && root.span > 0
    Keys.onLeftPressed: {
        if (!root.readOnly && root.span > 0)
            root.moved(Math.max(root.from, root.value - root.span * 0.05))
    }
    Keys.onRightPressed: {
        if (!root.readOnly && root.span > 0)
            root.moved(Math.min(root.to, root.value + root.span * 0.05))
    }

    // --- 1 & 2: shell slider ("wave" and "bar") -----------------------------
    Item {
        id: waveContainer

        property real energy: root.playing && root.activeStyle === "wave" ? 1 : 0
        property real phase: 0

        anchors.fill: parent
        visible: root.usesShellSlider

        Behavior on energy {
            NumberAnimation {
                duration: root.waveLook.settle
                easing.type: Easing.InOutQuad
            }
        }

        onEnergyChanged: waveCanvas.requestPaint()

        VitrailSlider {
            id: barSlider

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            size: "sm"
            stepSize: 0
            from: root.from
            to: Math.max(root.to, root.from)
            value: root.value
            readOnly: root.readOnly || root.span <= 0
            foreground: root.backdropMode ? Qt.rgba(1, 1, 1, 0.96) : VitrailTokens.color("foreground", "#e2e2e9")
            accent: root.accentColor
            fillOpacity: root.activeStyle === "wave" && waveContainer.energy > 0 ? 0 : 1
            onMoved: function (v) { root.moved(v) }
        }

        Canvas {
            id: waveCanvas

            readonly property real end: barSlider.activeEnd

            anchors.fill: barSlider
            visible: root.activeStyle === "wave" || waveContainer.energy > 0

            onEndChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Component.onCompleted: requestPaint()

            Connections {
                target: root

                function onAccentColorChanged() { waveCanvas.requestPaint() }
                function onActiveStyleChanged() { waveCanvas.requestPaint() }
            }

            Connections {
                target: VitrailTokens

                function onPaletteChanged() { waveCanvas.requestPaint() }
            }

            Connections {
                target: waveContainer

                function onPhaseChanged() { waveCanvas.requestPaint() }
            }

            FrameAnimation {
                running: waveContainer.visible && root.activeStyle === "wave"
                         && (root.playing || waveContainer.energy > 0)
                onTriggered: waveContainer.phase = (waveContainer.phase + 2 * Math.PI * frameTime * 1000
                                                    / root.waveLook.period * waveContainer.energy) % (2 * Math.PI)
            }

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var cfg = root.waveLook
                var thick = barSlider.track
                var cap = thick / 2
                var amplitude = cfg.amplitude * waveContainer.energy
                if (end <= 0 || waveContainer.energy <= 0)
                    return
                ctx.strokeStyle = root.accentColor
                ctx.lineWidth = thick
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.beginPath()
                var tip = Math.max(cap, end - cap)
                for (var x = cap; x < tip; x += cfg.step)
                    ctx.lineTo(x, height / 2 + Math.sin(2 * Math.PI * x / cfg.wavelength - waveContainer.phase) * amplitude)
                ctx.lineTo(tip, height / 2 + Math.sin(2 * Math.PI * tip / cfg.wavelength - waveContainer.phase) * amplitude)
                ctx.stroke()
            }
        }
    }

    // --- 3: SoundCloud-style vertical waveform bars ("bars") ----------------
    Item {
        anchors.fill: parent
        visible: root.activeStyle === "bars"

        Row {
            anchors.centerIn: parent
            width: parent.width
            height: root.look.height
            spacing: root.look.waveformGap

            Repeater {
                model: root.waveform

                delegate: Item {
                    id: wfCell

                    required property real modelData
                    required property int index

                    readonly property real barFraction: (wfCell.index + 0.5) / Math.max(1, root.waveform.length)
                    readonly property bool filled: root.progress >= wfCell.barFraction && root.span > 0
                    readonly property bool hoveredFill: !root.readOnly && dragArea.containsMouse
                                                        && root.hoverRatio >= wfCell.barFraction && !wfCell.filled

                    width: Math.max(2, (parent.width - Math.max(0, root.waveform.length - 1) * root.look.waveformGap)
                                       / Math.max(1, root.waveform.length))
                    height: parent.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: Math.max(3, Math.round(parent.height * Math.max(root.look.waveformMin, wfCell.modelData)))
                        radius: width / 2
                        color: wfCell.filled ? root.accentColor
                                             : (wfCell.hoveredFill ? Qt.alpha(root.accentColor, 0.55)
                                                                   : root.effectiveTrackColor)

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    }
                }
            }
        }
    }

    // --- 4: segmented rounded capsules ("dots") -----------------------------
    Item {
        anchors.fill: parent
        visible: root.activeStyle === "dots"

        Row {
            anchors.centerIn: parent
            width: parent.width
            height: root.look.height
            spacing: root.look.waveformGap

            Repeater {
                model: root.look.dotsCount

                delegate: Item {
                    id: dotCell

                    required property int index

                    readonly property real segStart: dotCell.index / Math.max(1, root.look.dotsCount)
                    readonly property real segEnd: (dotCell.index + 1) / Math.max(1, root.look.dotsCount)
                    readonly property bool active: root.span > 0 && root.progress >= dotCell.segStart && root.progress < dotCell.segEnd
                    readonly property bool filled: root.span > 0 && (root.progress >= dotCell.segEnd || dotCell.active)

                    width: Math.max(3, (parent.width - Math.max(0, root.look.dotsCount - 1) * root.look.waveformGap)
                                       / Math.max(1, root.look.dotsCount))
                    height: parent.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: dotCell.active ? root.look.dotHeight * 1.45 : root.look.dotHeight
                        radius: height / 2
                        color: dotCell.filled ? root.accentColor : root.effectiveTrackColor

                        Behavior on height { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    }
                }
            }
        }
    }

    // --- 5: thin continuous bar with luminous glowing head ("glow") ---------
    Item {
        id: glowContainer

        property real pulse: 0

        anchors.fill: parent
        visible: root.activeStyle === "glow"

        readonly property real headCenterX: Math.max(root.look.glowHead / 2,
                                                     Math.min(width - root.look.glowHead / 2,
                                                              width * root.progress))

        SequentialAnimation on pulse {
            running: glowContainer.visible && root.playing
            loops: Animation.Infinite

            NumberAnimation {
                from: 0
                to: 1
                duration: VitrailTokens.duration("slow") * 3
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                from: 1
                to: 0
                duration: VitrailTokens.duration("slow") * 3
                easing.type: Easing.InOutSine
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: root.look.glowHeight
            radius: height / 2
            color: root.effectiveTrackColor
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, Math.min(parent.width, parent.width * root.progress))
            height: root.look.glowHeight
            radius: height / 2
            color: root.accentColor
        }

        Rectangle {
            readonly property real haloSize: root.look.glowHead * (1.7 + 0.35 * glowContainer.pulse)

            x: glowContainer.headCenterX - width / 2
            y: (parent.height - height) / 2
            width: haloSize
            height: haloSize
            radius: width / 2
            visible: !root.readOnly || root.progress > 0
            color: Qt.alpha(root.accentColor, 0.28 + 0.14 * glowContainer.pulse)
        }

        Rectangle {
            readonly property real headSize: dragArea.pressed ? root.look.glowHead * 1.2 : root.look.glowHead

            x: glowContainer.headCenterX - width / 2
            y: (parent.height - height) / 2
            width: headSize
            height: headSize
            radius: width / 2
            visible: !root.readOnly || root.progress > 0
            color: root.thumbColor

            Behavior on width { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
        }
    }

    // --- 6: Samsung One UI 7 / Now Bar style ("oneui") ----------------------
    Item {
        id: oneuiContainer

        readonly property real fillWidth: Math.max(0, Math.min(width, width * root.progress))

        anchors.fill: parent
        visible: root.activeStyle === "oneui"

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: root.look.oneuiHeight
            radius: height / 2
            color: root.backdropMode
                   ? Qt.rgba(1, 1, 1, 0.34)
                   : Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), root.look.oneuiTrackAlpha)
        }

        Rectangle {
            id: oneuiFill

            anchors.verticalCenter: parent.verticalCenter
            width: oneuiContainer.fillWidth >= root.look.oneuiHeight
                   ? oneuiContainer.fillWidth
                   : (oneuiContainer.fillWidth > 0 ? root.look.oneuiHeight : 0)
            height: root.look.oneuiHeight
            radius: height / 2
            visible: root.progress > 0
            color: root.accentColor

            Rectangle {
                id: shimmerBand

                property real travel: 0

                visible: root.playing && oneuiFill.width > root.look.oneuiHeight * 2
                x: travel * Math.max(0, oneuiFill.width - width)
                y: 0
                width: Math.min(oneuiFill.width * 0.45, root.look.oneuiHeight * 3)
                height: oneuiFill.height
                radius: height / 2

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.alpha(VitrailTokens.color("foreground", "#ffffff"), 0.22) }
                    GradientStop { position: 1.0; color: "transparent" }
                }

                NumberAnimation on travel {
                    running: shimmerBand.visible
                    loops: Animation.Infinite
                    from: 0
                    to: 1
                    duration: root.look.oneuiShimmerPeriod
                    easing.type: Easing.InOutSine
                }
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.progress - width / 2))
            width: root.look.oneuiThumbWidth
            height: dragArea.pressed
                    ? Math.round(root.look.oneuiThumbHeight * VitrailTokens.slider.grow)
                    : root.look.oneuiThumbHeight
            radius: width / 2
            visible: !root.readOnly && root.span > 0
            color: root.thumbColor

            Behavior on height { NumberAnimation { duration: VitrailTokens.duration("fast"); easing.type: Easing.OutCubic } }
        }
    }

    // --- shared seek MouseArea for custom-drawn slider styles ---------------
    MouseArea {
        id: dragArea

        function seekAt(mouseX) {
            if (root.span <= 0)
                return
            var ratio = Math.max(0, Math.min(1, mouseX / Math.max(1, dragArea.width)))
            root.moved(root.from + ratio * root.span)
        }

        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.readOnly && !root.usesShellSlider && root.span > 0
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPressed: function (mouse) { seekAt(mouse.x) }
        onPositionChanged: function (mouse) {
            root.hoverRatio = Math.max(0, Math.min(1, mouse.x / Math.max(1, dragArea.width)))
            if (pressed)
                seekAt(mouse.x)
        }
        onExited: root.hoverRatio = -1
    }
}
