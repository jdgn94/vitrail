import QtQuick
import QtQuick.Effects
import QtMultimedia
import ".."
import "../wallpaper.js" as Transition

// Wallpaper: an image or a looping, muted video.
//
// The media covers the whole screen, sharp to the very edges: it is never
// masked or blurred (the picture is the desktop, not a pane in a frame).
//
// Any wallpaper change (image or video) can carry a short shader transition
// (kit/shaders/wallpaper-transition). Outgoing videos smoothly decelerate to a
// stop before the shader runs against the incoming wallpaper (or incoming
// video's cached first frame), then the incoming video holds frame 0 while it
// starts and ramps back up to full speed.
Item {
    id: root

    // Absolute path to an image or a video file.
    property string source: ""
    // none | random | fade | ink | outline | stained | ripple | swirl | wave |
    // prism | glitch | burn | blinds.
    property string transition: "none"
    property int transitionTime: VitrailTokens.ranges.transition.value
    property string cacheDir: ""
    property int videoSlowdownTime: Transition.VIDEO_SLOWDOWN_MS
    property int videoRampupTime: Transition.VIDEO_RAMPUP_MS
    // A fullscreen window owns the screen: the video stops instead of decoding
    // behind it, and the change animation is skipped (nothing to animate for).
    property bool paused: false

    // "idle" | "slowing" | "transitioning" | "ramping" | "pausing" | "paused" | "resuming"
    property string phase: "idle"
    property real videoPlaybackRate: 1.0
    property bool incomingVideoReady: false
    property bool incomingFallbackUsed: false
    property bool leavingFallbackUsed: false
    property bool holdIncomingFrame: false

    readonly property bool video: root.isVideo(root.source)
    readonly property bool shownVideo: root.isVideo(root.shownSource)
    readonly property bool leavingVideo: root.isVideo(root.leavingSource)

    // A covered screen costs nothing: the player decelerates cleanly to a
    // pause and ramps back up when uncovered.
    onPausedChanged: {
        if (root.paused) {
            if (root.transitioning || root.phase === "slowing" || root.phase === "transitioning" || root.phase === "ramping") {
                root.completeTransition()
                if (root.shownVideo) {
                    player.pause()
                    root.videoPlaybackRate = 0.0
                    root.phase = "paused"
                }
                return
            }
            if (root.shownVideo) {
                resumeRampupAnimation.stop()
                root.phase = "pausing"
                pauseSlowdownAnimation.from = root.videoPlaybackRate
                pauseSlowdownAnimation.restart()
            }
            return
        }
        if (!root.shownVideo)
            return
        pauseSlowdownAnimation.stop()
        if (root.phase === "pausing" || root.phase === "paused" || root.videoPlaybackRate < 0.99) {
            root.phase = "resuming"
            let startRate = Math.max(0.08, root.videoPlaybackRate)
            root.videoPlaybackRate = startRate
            player.play()
            resumeRampupAnimation.from = startRate
            resumeRampupAnimation.restart()
        } else {
            player.play()
        }
    }

    // --- the change ---------------------------------------------------------
    // `shownSource` is on screen; `leavingSource` is what the animation is
    // replacing. Both are paths, so the shader can sample their textures while
    // the plain media stays out of the way.
    property string shownSource: ""
    property string leavingSource: ""
    property string transitionKind: "none"
    property real transitionProgress: 1
    property real transitionSeed: 0
    property real transitionOriginX: 0.5
    property real transitionOriginY: 0.5
    property int transitionDuration: 0
    property bool transitionPending: false
    // The shader's two textures need a frame or two to be captured: until
    // then the old picture stays on screen instead of a black frame.
    property bool texturesWarm: false

    readonly property bool transitioning: root.leavingSource !== ""
    readonly property bool shaderTransition: root.transitioning && root.transitionKind !== "none"
                                             && root.phase === "transitioning"
    readonly property bool shaderOn: root.shaderTransition && root.texturesWarm

    readonly property string incomingStillUrl: {
        if (root.source === "")
            return ""
        if (!root.video)
            return "file://" + root.source
        if (!root.transitioning && !root.holdIncomingFrame)
            return ""
        var framePath = root.incomingFallbackUsed
                        ? Transition.videoPreviewFrame(root.source, root.cacheDir)
                        : Transition.videoFirstFrame(root.source, root.cacheDir)
        return framePath !== "" ? "file://" + framePath : ""
    }

    readonly property string leavingStillUrl: {
        if (root.shownSource === "")
            return ""
        if (!root.leavingVideo)
            return root.shownVideo ? "" : "file://" + root.shownSource
        if (player.hasVideo)
            return ""
        var framePath = root.leavingFallbackUsed
                        ? Transition.videoPreviewFrame(root.shownSource, root.cacheDir)
                        : Transition.videoFirstFrame(root.shownSource, root.cacheDir)
        return framePath !== "" ? "file://" + framePath : ""
    }

    function isVideo(path) {
        return Transition.isVideo(path)
    }

    function stopMotionAnimations() {
        slowdownAnimation.stop()
        rampupAnimation.stop()
        rampRevealTimer.stop()
        pauseSlowdownAnimation.stop()
        resumeRampupAnimation.stop()
    }

    function finishTransition() {
        root.stopMotionAnimations()
        progressAnimation.stop()
        safety.stop()
        warm.stop()
        root.leavingSource = ""
        root.transitionKind = "none"
        root.transitionProgress = 1
        root.transitionPending = false
        root.texturesWarm = false
        root.incomingVideoReady = false
        root.incomingFallbackUsed = false
        root.leavingFallbackUsed = false
        root.holdIncomingFrame = false
        root.videoPlaybackRate = 1.0
        root.phase = "idle"
    }

    // The animation ended (or was skipped): the new picture takes over the
    // plain layer.
    function completeTransition() {
        root.shownSource = root.source
        root.finishTransition()
    }

    function beginRampup() {
        if (root.phase !== "ramping" || rampupAnimation.running)
            return
        rampRevealTimer.stop()
        root.holdIncomingFrame = false
        rampupAnimation.restart()
    }

    function startIncomingHandover() {
        progressAnimation.stop()
        safety.stop()
        warm.stop()
        root.transitionPending = false

        if (root.video && !root.paused) {
            root.holdIncomingFrame = incomingImage.status === Image.Ready
            root.incomingVideoReady = false
            root.phase = "ramping"
            root.videoPlaybackRate = 0.08
            root.shownSource = root.source
            root.leavingSource = ""
            root.transitionKind = "none"
            root.texturesWarm = false
            root.transitionProgress = 1
            player.position = 0
            player.play()
            rampRevealTimer.restart()
            return
        }
        root.completeTransition()
    }

    function enterShaderPhase() {
        root.phase = "transitioning"
        root.transitionPending = true
        safety.interval = root.transitionDuration + 1500
        safety.restart()
        root.maybeStart()
    }

    function beginTransition(leaving) {
        var spec = Transition.spec(root.source, root.transition, root.transitionTime)
        root.stopMotionAnimations()
        root.leavingSource = leaving
        if (spec.kind === "none") {
            root.completeTransition()
            return
        }
        root.transitionKind = spec.kind
        root.transitionDuration = spec.duration
        root.transitionSeed = spec.seed
        root.transitionOriginX = spec.originX
        root.transitionOriginY = spec.originY
        root.transitionProgress = 0
        root.texturesWarm = false
        root.incomingFallbackUsed = false
        root.leavingFallbackUsed = false
        root.holdIncomingFrame = false

        if (root.leavingVideo && !root.paused) {
            root.phase = "slowing"
            slowdownAnimation.from = root.videoPlaybackRate
            slowdownAnimation.restart()
            return
        }
        root.enterShaderPhase()
    }

    // The shader needs both textures loaded: starting earlier would flash a
    // blank frame at the first move.
    function maybeStart() {
        if (!root.transitionPending || !root.shaderTransition)
            return
        if (root.video && root.incomingStillUrl === "") {
            root.startIncomingHandover()
            return
        }
        if (incomingImage.status === Image.Error) {
            if (root.video && !root.incomingFallbackUsed) {
                root.incomingFallbackUsed = true
                if (root.incomingStillUrl === "")
                    root.startIncomingHandover()
                return
            }
            root.startIncomingHandover()
            return
        }
        if (!(root.leavingVideo && player.hasVideo)) {
            if (root.leavingStillUrl === "") {
                root.startIncomingHandover()
                return
            }
            if (currentImage.status === Image.Error) {
                if (root.leavingVideo && !root.leavingFallbackUsed) {
                    root.leavingFallbackUsed = true
                    if (root.leavingStillUrl === "")
                        root.startIncomingHandover()
                    return
                }
                root.startIncomingHandover()
                return
            }
        }
        var prevReady = (root.leavingVideo && player.hasVideo) || currentImage.status === Image.Ready
        if (!prevReady || incomingImage.status !== Image.Ready)
            return
        root.transitionPending = false
        warm.restart()
    }

    onSourceChanged: {
        var leaving = root.shownSource
        if (root.phase === "pausing" || root.phase === "paused" || root.phase === "resuming") {
            pauseSlowdownAnimation.stop()
            resumeRampupAnimation.stop()
            if (root.paused) {
                root.completeTransition()
                if (root.shownVideo) {
                    player.pause()
                    root.videoPlaybackRate = 0.0
                    root.phase = "paused"
                }
                return
            }
            root.phase = "idle"
        }
        if (root.transitioning || root.phase !== "idle") {
            // A second change cuts the first one short: go straight to the
            // newest picture instead of starting a third animation.
            root.completeTransition()
            return
        }
        if (leaving === "" || leaving === root.source || root.transition === "none") {
            root.completeTransition()
            return
        }
        root.beginTransition(leaving)
    }
    onTransitionChanged: if (root.transition === "none") root.completeTransition()

    Component.onCompleted: root.shownSource = root.source

    Timer {
        id: warm

        interval: 60
        onTriggered: {
            root.texturesWarm = true
            progressAnimation.restart()
        }
    }

    NumberAnimation {
        id: slowdownAnimation

        target: root
        property: "videoPlaybackRate"
        from: 1.0
        to: 0.0
        duration: root.videoSlowdownTime
        easing.type: Easing.OutCubic
        onFinished: {
            if (root.phase !== "slowing")
                return
            player.pause()
            root.enterShaderPhase()
        }
    }

    NumberAnimation {
        id: rampupAnimation

        target: root
        property: "videoPlaybackRate"
        from: 0.08
        to: 1.0
        duration: root.videoRampupTime
        easing.type: Easing.InOutCubic
        onFinished: {
            root.videoPlaybackRate = 1.0
            root.phase = "idle"
        }
    }

    NumberAnimation {
        id: pauseSlowdownAnimation

        target: root
        property: "videoPlaybackRate"
        from: 1.0
        to: 0.0
        duration: root.videoSlowdownTime
        easing.type: Easing.OutCubic
        onFinished: {
            if (root.phase !== "pausing")
                return
            player.pause()
            root.videoPlaybackRate = 0.0
            root.phase = "paused"
        }
    }

    NumberAnimation {
        id: resumeRampupAnimation

        target: root
        property: "videoPlaybackRate"
        from: 0.08
        to: 1.0
        duration: root.videoRampupTime
        easing.type: Easing.InOutCubic
        onFinished: {
            if (root.phase !== "resuming")
                return
            root.videoPlaybackRate = 1.0
            root.phase = "idle"
        }
    }

    Timer {
        id: rampRevealTimer

        interval: 120
        onTriggered: root.beginRampup()
    }

    NumberAnimation {
        id: progressAnimation

        target: root
        property: "transitionProgress"
        from: 0
        to: 1
        duration: root.transitionDuration
        easing.type: Easing.InOutCubic
        onFinished: root.startIncomingHandover()
    }

    // A shader that never starts (a missing .qsb, a backend without shaders)
    // must still end on the new picture.
    Timer {
        id: safety

        onTriggered: root.startIncomingHandover()
    }

    Rectangle {
        anchors.fill: parent
        color: VitrailTokens.color("surface")
    }

    // The media, full screen. A video draws here directly: a video texture is
    // not captured by the hidden layer the stills use. Stills stay hidden and
    // the MultiEffect below draws their layer.
    Item {
        id: media

        objectName: "wallpaperMedia"
        anchors.fill: parent
        // A still is normally drawn through the MultiEffect below. The
        // transition shader lives here: a hidden layer would keep its first
        // frame, so the media shows itself while a change is in flight and
        // every monitor paints the animation.
        visible: root.video || root.leavingVideo || root.transitioning
        layer.enabled: true

        // The pair the shader samples. While it runs, `hideSource` keeps these
        // out of the layer and the shader draws their textures instead.
        Image {
            id: currentImage

            anchors.fill: parent
            source: root.leavingStillUrl
            opacity: root.shownVideo && !(root.leavingVideo && !player.hasVideo) ? 0 : 1
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            onStatusChanged: root.maybeStart()
        }

        // The incoming picture only feeds the shader; it must never show
        // before the animation starts.
        Image {
            id: incomingImage

            anchors.fill: parent
            visible: false
            layer.enabled: true
            source: root.incomingStillUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            onStatusChanged: root.maybeStart()
        }

        Video {
            id: player

            anchors.fill: parent
            source: root.shownVideo && root.shownSource !== "" ? "file://" + root.shownSource : ""
            fillMode: VideoOutput.PreserveAspectCrop
            loops: MediaPlayer.Infinite
            muted: true
            playbackRate: root.videoPlaybackRate
            autoPlay: !root.paused
            opacity: root.shownVideo ? 1 : 0
            // A new video source does not always restart the player on its
            // own: a rotation from one video to another would stay blank.
            onSourceChanged: if (root.shownVideo && !root.paused) play()
            onHasVideoChanged: {
                if (root.phase === "ramping" && player.hasVideo) {
                    root.incomingVideoReady = true
                    if (player.playbackState === MediaPlayer.PlayingState)
                        root.beginRampup()
                }
            }
            onPlaybackStateChanged: {
                if (root.phase === "ramping" && player.hasVideo && player.playbackState === MediaPlayer.PlayingState) {
                    root.incomingVideoReady = true
                    root.beginRampup()
                }
            }
        }

        // Holds the incoming video's first frame rock-solid above `player`
        // until the player renders frame 0 and starts ramping up.
        Image {
            id: incomingHoldImage

            anchors.fill: parent
            z: 5
            visible: root.holdIncomingFrame
            opacity: root.holdIncomingFrame ? 1 : 0
            source: root.holdIncomingFrame ? root.incomingStillUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: true
        }

        // The old picture stays visible while the textures warm; once the
        // shader is on, it is hidden and sampled as `previous`.
        ShaderEffectSource {
            id: previousTexture

            sourceItem: root.leavingVideo && player.hasVideo ? player : currentImage
            hideSource: root.shaderOn
            live: root.shaderTransition
            width: media.width
            height: media.height
        }

        ShaderEffectSource {
            id: incomingTexture

            sourceItem: incomingImage
            hideSource: true
            live: root.shaderTransition
            width: media.width
            height: media.height
        }

        ShaderEffect {
            anchors.fill: parent
            z: 10
            // `visible` bindings do not update under this hidden layer: fade
            // the shader itself instead, and keep it out of the way at rest.
            opacity: root.shaderOn ? 1 : 0
            // The two samplers are declared in this order in the shader.
            property var previous: previousTexture
            property var incoming: incomingTexture
            property real progress: root.transitionProgress
            property real mode: Transition.modeIndex(root.transitionKind)
            property vector2d origin: Qt.vector2d(root.transitionOriginX, root.transitionOriginY)
            property real seed: root.transitionSeed
            property vector2d texel: Qt.vector2d(1.0 / Math.max(1, width), 1.0 / Math.max(1, height))
            fragmentShader: "../shaders/wallpaper-transition.frag.qsb"
        }
    }

    // The media is hidden for stills: this draws its layer across the whole
    // rect. A video is already drawing in `media`.
    MultiEffect {
        objectName: "wallpaperStillEffect"
        anchors.fill: parent
        visible: !media.visible
        source: media
    }
}
