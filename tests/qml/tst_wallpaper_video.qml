import QtQuick
import QtTest
import "../../kit"
import "../../kit/base"

// A video must draw from the media item itself: the hidden layer that carries
// stills does not capture its texture, so the MultiEffect stays off. A picture
// keeps the hidden layer and the effect that draws it.
TestCase {
    id: testCase

    name: "WallpaperVideo"
    when: windowShown
    visible: true
    width: 320
    height: 180

    Component {
        id: wallpaperComponent

        VitrailWallpaper {
            width: 320
            height: 180
        }
    }

    function make(source) {
        var wallpaper = createTemporaryObject(wallpaperComponent, testCase, { source: source })
        verify(wallpaper !== null)
        wait(0)
        return wallpaper
    }

    function test_a_video_draws_directly_and_the_still_effect_stays_off() {
        var wallpaper = make("/tmp/vitrail-video-test.mp4")
        var media = findChild(wallpaper, "wallpaperMedia")
        var effect = findChild(wallpaper, "wallpaperStillEffect")
        verify(media !== null)
        verify(effect !== null)
        compare(media.visible, true)
        compare(effect.visible, false)
    }

    function test_a_picture_keeps_the_hidden_layer_and_the_effect() {
        var wallpaper = make("/tmp/vitrail-picture-test.png")
        var media = findChild(wallpaper, "wallpaperMedia")
        var effect = findChild(wallpaper, "wallpaperStillEffect")
        verify(media !== null)
        verify(effect !== null)
        compare(media.visible, false)
        compare(effect.visible, true)
    }

    function test_a_picture_transition_draws_the_media_while_it_runs() {
        // The shader lives in the media item: a hidden layer would freeze on
        // its first frame, so a still must show the media while it changes.
        var wallpaper = createTemporaryObject(wallpaperComponent, testCase, {
            source: String(Qt.resolvedUrl("../../assets/wallpapers/beautiful-clouds.jpg")).replace("file://", ""),
            transition: "fade",
            transitionTime: 2000
        })
        verify(wallpaper !== null)
        wait(0)
        var media = findChild(wallpaper, "wallpaperMedia")
        var effect = findChild(wallpaper, "wallpaperStillEffect")
        compare(media.visible, false)
        compare(effect.visible, true)

        wallpaper.source = String(Qt.resolvedUrl("../../assets/wallpapers/anime-cityscape-sunset.jpg")).replace("file://", "")
        compare(wallpaper.transitioning, true)
        compare(media.visible, true)
        compare(effect.visible, false)
    }

    function test_video_transition_slows_down_then_runs_shader_then_ramps_up() {
        var wallpaper = createTemporaryObject(wallpaperComponent, testCase, {
            source: "/tmp/a.mp4",
            transition: "stained",
            transitionTime: 200,
            videoSlowdownTime: 60,
            videoRampupTime: 60,
            cacheDir: "/tmp/vitrail-video-test-cache"
        })
        verify(wallpaper !== null)
        wait(0)
        compare(wallpaper.phase, "idle")
        compare(wallpaper.videoPlaybackRate, 1.0)

        wallpaper.source = "/tmp/b.mp4"
        compare(wallpaper.phase, "slowing")
        wait(25)
        verify(wallpaper.videoPlaybackRate < 1.0)

        tryCompare(wallpaper, "phase", "idle", 2000)
        compare(wallpaper.shownSource, "/tmp/b.mp4")
        compare(wallpaper.videoPlaybackRate, 1.0)
    }

    function test_image_to_video_ramps_up_after_transition() {
        var wallpaper = createTemporaryObject(wallpaperComponent, testCase, {
            source: "/tmp/a.png",
            transition: "ripple",
            transitionTime: 100,
            videoRampupTime: 60
        })
        verify(wallpaper !== null)
        wait(0)

        wallpaper.source = "/tmp/b.mp4"
        tryCompare(wallpaper, "phase", "idle", 2000)
        compare(wallpaper.shownSource, "/tmp/b.mp4")
        compare(wallpaper.videoPlaybackRate, 1.0)
    }

    function test_pausing_and_resuming_video_ramps_playback_rate_without_transition() {
        var wallpaper = createTemporaryObject(wallpaperComponent, testCase, {
            source: "/tmp/loop.mp4",
            videoSlowdownTime: 50,
            videoRampupTime: 50
        })
        verify(wallpaper !== null)
        wait(0)
        compare(wallpaper.phase, "idle")
        compare(wallpaper.videoPlaybackRate, 1.0)

        wallpaper.paused = true
        compare(wallpaper.phase, "pausing")
        compare(wallpaper.leavingSource, "")
        tryCompare(wallpaper, "phase", "paused", 500)
        compare(wallpaper.videoPlaybackRate, 0.0)

        wallpaper.paused = false
        compare(wallpaper.phase, "resuming")
        compare(wallpaper.leavingSource, "")
        tryCompare(wallpaper, "phase", "idle", 500)
        compare(wallpaper.videoPlaybackRate, 1.0)
    }
}
