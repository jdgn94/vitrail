import QtQuick
import QtTest
import "../../kit"
import "../../bar/kit" as BarKit
import "../../bar/media"
import "../../bar/media/media.js" as Media

TestCase {
    id: testCase

    name: "Media"
    when: windowShown
    visible: true
    width: 400
    height: 200

    VitrailPalette {
        id: palette
    }

    Component {
        id: progressSliderComponent

        MediaProgressSlider {
            width: 300
            from: 0
            to: 100
            value: 40
        }
    }

    Component {
        id: coverPaletteComponent

        MediaCoverPalette {
            anchors.centerIn: parent
        }
    }

    Component {
        id: mediaButtonComponent

        MediaButton {
        }
    }

    Component {
        id: mediaPreviewCardComponent

        MediaPreviewCard {
        }
    }

    SignalSpy {
        id: sliderSpy

        signalName: "moved"
    }

    SignalSpy {
        id: buttonClickSpy

        signalName: "clicked"
    }

    SignalSpy {
        id: buttonVolumeSpy

        signalName: "volumeStepped"
    }

    function initTestCase() {
        var cfg = {
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground,
            info: palette.info
        }
        VitrailTokens.configure(cfg, true, "glass", ({}))
        BarKit.VitrailTokens.configure(cfg, true, "glass", ({}))
    }

    function test_clock_formats_minutes_and_hours() {
        compare(Media.clock(0), "0:00")
        compare(Media.clock(7), "0:07")
        compare(Media.clock(187), "3:07")
        compare(Media.clock(3723), "1:02:03")
    }

    function test_clock_tolerates_missing_values() {
        compare(Media.clock(undefined), "0:00")
        compare(Media.clock(-5), "0:00")
        compare(Media.clock("nope"), "0:00")
    }

    function test_label_joins_title_and_artist() {
        compare(Media.label({ title: "Song", artist: "Band" }, "Spotify"), "Song — Band")
        compare(Media.label({ title: "Song" }, "Spotify"), "Song")
        compare(Media.label({ artist: "Band" }, "Spotify"), "Band")
        compare(Media.label({}, "Spotify"), "Spotify")
        compare(Media.label(null, ""), "")
    }

    function test_html_entities_from_browsers_are_decoded() {
        compare(Media.decode("Kashita &quot;Riboba&quot;"), 'Kashita "Riboba"')
        compare(Media.decode("Rock &amp; Roll"), "Rock & Roll")
        compare(Media.decode("&lt;live&gt;"), "<live>")
        compare(Media.decode("plain"), "plain")
    }

    function test_the_glyph_follows_the_state() {
        compare(Media.glyph(true), "pause")
        compare(Media.glyph(false), "play_arrow")
        verify(Media.isPlaying(1))
        verify(Media.isPlaying("playing"))
        verify(!Media.isPlaying(0))
    }
    function test_ring_marks_are_equal_dots_when_paused() {
        for (var i = 0; i < 36; i++) {
            var beat = Media.beat(0.37, i)
            compare(Media.markLength(beat, 0, 3, 11), 3)
            compare(Media.markOpacity(beat, 0, 0.6, 0.4), 0.6)
        }
    }

    function test_ring_marks_bounce_when_playing() {
        compare(Media.markLength(1, 1, 3, 11), 11)
        compare(Media.markLength(0.5, 1, 3, 11), 7)
        compare(Media.markLength(0, 1, 3, 11), 3)
        compare(Media.markOpacity(1, 1, 0.6, 0.4), 1)
        compare(Media.markOpacity(0, 1, 0.6, 0.4), 0.4)
        // Halfway between the states it is halfway in length.
        compare(Media.markLength(1, 0.5, 3, 11), 7)
    }

    function test_beat_stays_in_range() {
        for (var i = 0; i < 36; i++) {
            var value = Media.beat(0.9, i)
            verify(value >= 0 && value <= 1)
        }
    }

    function test_style_normalizers_accept_known_and_fallback_to_defaults() {
        compare(Media.ART_STYLES, ["disc", "cassette", "cover", "backdrop", "minimal"])
        compare(Media.SLIDER_STYLES, ["wave", "bar", "bars", "dots", "glow", "oneui"])
        compare(Media.IDLE_MODES, ["show", "compact", "hide"])
        compare(Media.BAR_STYLES, ["icon", "pill", "controls", "nowbar"])
        compare(Media.BAR_SCROLL_ACTIONS, ["volume", "track", "none"])

        compare(Media.normalizeArtStyle("backdrop"), "backdrop")
        compare(Media.normalizeArtStyle("COVER"), "cover")
        compare(Media.normalizeArtStyle("unknown"), "disc")

        compare(Media.normalizeSliderStyle("oneui"), "oneui")
        compare(Media.normalizeSliderStyle("  Bars "), "bars")
        compare(Media.normalizeSliderStyle(""), "wave")

        compare(Media.normalizeIdleMode("compact"), "compact")
        compare(Media.normalizeIdleMode("invalid"), "show")

        compare(Media.normalizeBarStyle("nowbar"), "nowbar")
        compare(Media.normalizeBarStyle("bogus"), "icon")
    }

    function test_trackTitle_and_trackArtist_decode_html_and_fall_back() {
        compare(Media.trackTitle({ title: "Song &amp; Dance", artist: "The &quot;Band&quot;" }, "Spotify"), "Song & Dance")
        compare(Media.trackTitle({ "xesam:title": "MPRIS &#39;Title&#39;" }, "Firefox"), "MPRIS 'Title'")
        compare(Media.trackTitle({}, "Spotify"), "Spotify")
        compare(Media.trackTitle(null, ""), "")

        compare(Media.trackArtist({ artist: "Artist &amp; Co" }), "Artist & Co")
        compare(Media.trackArtist({ "xesam:artist": ["Alice", "Bob &amp; Eve"] }), "Alice, Bob & Eve")
        compare(Media.trackArtist({}), "")
    }

    function test_waveformHeights_are_deterministic_and_within_range() {
        var first = Media.waveformHeights("My Song", 28)
        var second = Media.waveformHeights("My Song", 28)
        var other = Media.waveformHeights("Another Song", 28)
        compare(first.length, 28)
        compare(first, second)
        verify(JSON.stringify(first) !== JSON.stringify(other))
        for (var i = 0; i < first.length; i++) {
            verify(first[i] >= 0.22 && first[i] <= 1.0, "height out of range: " + first[i])
        }
        compare(Media.waveformHeights("Any", 0), [])
    }

    function test_extractAccentFromPixels_handles_vibrant_grayscale_and_empty() {
        // Empty or transparent -> invalid
        compare(Media.extractAccentFromPixels([], true).valid, false)
        compare(Media.extractAccentFromPixels([255, 0, 0, 0, 0, 255, 0, 0], true).valid, false)

        // Vibrant red image in dark and light mode
        var redPixels = []
        for (var i = 0; i < 16; i++)
            redPixels.push(220, 30, 40, 255)
        var redDark = Media.extractAccentFromPixels(redPixels, true)
        var redLight = Media.extractAccentFromPixels(redPixels, false)
        verify(redDark.valid)
        verify(redLight.valid)
        verify(/^#[0-9a-f]{6}$/.test(redDark.accent))
        verify(/^#[0-9a-f]{6}$/.test(redDark.surface))
        verify(/^#[0-9a-f]{6}$/.test(redDark.secondary))
        verify(redDark.accentForeground === "#111114" || redDark.accentForeground === "#ffffff")
        verify(redLight.accentForeground === "#111114" || redLight.accentForeground === "#ffffff")
        // Red channel dominates
        verify(parseInt(redDark.accent.slice(1, 3), 16) > parseInt(redDark.accent.slice(5, 7), 16))
        verify(parseInt(redLight.accent.slice(1, 3), 16) > parseInt(redLight.accent.slice(5, 7), 16))

        // Vibrant blue image
        var bluePixels = []
        for (var j = 0; j < 16; j++)
            bluePixels.push(20, 80, 230, 255)
        var blueDark = Media.extractAccentFromPixels(bluePixels, true)
        verify(blueDark.valid)
        verify(parseInt(blueDark.accent.slice(5, 7), 16) > parseInt(blueDark.accent.slice(1, 3), 16))

        // Grayscale fallback
        var grayPixels = []
        for (var k = 0; k < 16; k++)
            grayPixels.push(128, 128, 128, 255)
        var gray = Media.extractAccentFromPixels(grayPixels, true)
        verify(gray.valid)
        verify(/^#[0-9a-f]{6}$/.test(gray.accent))
    }

    function test_findPlayerWindowAddress_matches_desktopEntry_and_identity() {
        var toplevels = [
            { address: "0x111", class: "firefox", initialClass: "firefox", title: "YouTube - Mozilla Firefox" },
            { address: "0x222", lastIpcObject: { address: "0x222", class: "Spotify", initialClass: "spotify", title: "Spotify Premium" } },
            { address: "0x333", class: "org.kde.elisa", title: "Elisa" }
        ]
        compare(Media.findPlayerWindowAddress(toplevels, "spotify.desktop", "Spotify"), "0x222")
        compare(Media.findPlayerWindowAddress(toplevels, "", "Mozilla Firefox"), "0x111")
        compare(Media.findPlayerWindowAddress(toplevels, "elisa", "Elisa"), "0x333")
        compare(Media.findPlayerWindowAddress(toplevels, "vlc", "VLC"), "")
        compare(Media.findPlayerWindowAddress(null, "spotify", "Spotify"), "")
    }

    function test_equalizerHeight_stays_in_bounds() {
        compare(Media.equalizerHeight(0.5, 0, false), 0.25)
        compare(Media.equalizerHeight(0.5, 2, false), 0.25)
        for (var i = 0; i < 3; i++) {
            var h = Media.equalizerHeight(0.35, i, true)
            verify(h >= 0.25 && h <= 1.0, "eq height out of range: " + h)
        }
    }

    function test_progress_slider_renders_all_styles_and_seeks() {
        var styles = Media.SLIDER_STYLES
        for (var i = 0; i < styles.length; i++) {
            var slider = createTemporaryObject(progressSliderComponent, testCase, {
                sliderStyle: styles[i],
                seed: "Track Name",
                playing: true,
                backdropMode: i % 2 === 1
            })
            verify(slider !== null, "failed to create slider for " + styles[i])
            verify(slider.implicitWidth > 0)
            verify(slider.implicitHeight >= VitrailTokens.media.slider.height)
            slider.moved.connect(function (val) { slider.value = val })
            sliderSpy.target = slider
            sliderSpy.clear()
            mouseClick(slider, slider.width * 0.75, slider.height / 2)
            verify(sliderSpy.count > 0, "click did not seek for " + styles[i])
            verify(slider.value > 60 && slider.value < 90, "unexpected seek value " + slider.value + " for " + styles[i])
        }
    }

    function test_progress_slider_readOnly_blocks_seek() {
        var customStyles = ["bars", "dots", "glow", "oneui"]
        for (var i = 0; i < customStyles.length; i++) {
            var slider = createTemporaryObject(progressSliderComponent, testCase, {
                sliderStyle: customStyles[i],
                readOnly: true
            })
            verify(slider !== null)
            sliderSpy.target = slider
            sliderSpy.clear()
            mouseClick(slider, slider.width * 0.8, slider.height / 2)
            compare(sliderSpy.count, 0, "readOnly slider emitted moved for " + customStyles[i])
            compare(slider.value, 40)
        }
    }

    function test_cover_palette_extracts_accent_and_resets() {
        var redSvg = "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><rect width="32" height="32" fill="#e61e28"/></svg>')
        var pal = createTemporaryObject(coverPaletteComponent, testCase, {
            active: true,
            dark: true,
            coverUrl: redSvg
        })
        verify(pal !== null)
        tryVerify(function () { return pal.adapted === true }, 3000, "MediaCoverPalette did not adapt from SVG cover")
        var extHex = String(pal._extractedAccent)
        verify(parseInt(extHex.slice(1, 3), 16) > parseInt(extHex.slice(5, 7), 16), "expected red-dominant extracted accent, got " + extHex)
        tryVerify(function () {
            var h = String(pal.accent)
            return parseInt(h.slice(1, 3), 16) > parseInt(h.slice(5, 7), 16)
        }, 1000, "MediaCoverPalette accent ColorAnimation did not settle to red, got " + pal.accent)

        pal.active = false
        compare(pal.adapted, false)
    }

    function test_media_button_styles_tooltips_and_clicks() {
        var toggleCount = 0
        var fakePlayer = {
            playbackState: 1,
            trackArtUrl: "",
            identity: "Spotify",
            metadata: { title: "Midnight Train", artist: "Night Band" },
            canTogglePlaying: true,
            canGoPrevious: true,
            canGoNext: true,
            volumeSupported: true,
            volume: 0.5,
            togglePlaying: function () { toggleCount += 1 },
            previous: function () {},
            next: function () {}
        }

        var styles = Media.BAR_STYLES
        for (var i = 0; i < styles.length; i++) {
            var btn = createTemporaryObject(mediaButtonComponent, testCase, {
                player: fakePlayer,
                barStyle: styles[i],
                maxWidth: 180,
                strings: ({ "media.playing": "Playing", "media.paused": "Paused", "media.nothing": "Nothing", "bar.media.wheelHint": "Scroll" })
            })
            verify(btn !== null, "failed to create MediaButton for " + styles[i])
            compare(btn.effectiveStyle, styles[i])
            verify(btn.implicitWidth > 0)
            verify(btn.implicitHeight > 0)
            verify(btn.tooltip.indexOf("Midnight Train") >= 0)
            verify(btn.tooltipDetail.indexOf("Playing") >= 0)
        }

        // Vertical always collapses to icon
        var vBtn = createTemporaryObject(mediaButtonComponent, testCase, {
            player: fakePlayer,
            barStyle: "nowbar",
            vertical: true
        })
        compare(vBtn.effectiveStyle, "icon")

        // Left click emits clicked(), middle click toggles playback
        var clickBtn = createTemporaryObject(mediaButtonComponent, testCase, {
            player: fakePlayer,
            barStyle: "pill"
        })
        buttonClickSpy.target = clickBtn
        buttonClickSpy.clear()
        mouseClick(clickBtn, clickBtn.width / 2, clickBtn.height / 2, Qt.LeftButton)
        compare(buttonClickSpy.count, 1)
        mouseClick(clickBtn, clickBtn.width / 2, clickBtn.height / 2, Qt.MiddleButton)
        compare(toggleCount, 1)
        compare(buttonClickSpy.count, 1)
    }

    function test_samplePlayer_provides_active_track_and_svg_art() {
        var sample = Media.samplePlayer()
        verify(sample !== null && typeof sample === "object")
        compare(sample.title, "Midnight Stained Glass")
        compare(sample.artist, "Vitrail Ensemble")
        compare(sample.identity, "Vitrail Music")
        compare(sample.desktopEntry, "vitrail-music")
        compare(sample.metadata.title, "Midnight Stained Glass")
        compare(sample.metadata.artist, "Vitrail Ensemble")
        compare(sample.playbackState, 1)
        verify(Media.isPlaying(sample.playbackState))
        compare(sample.position, 94)
        compare(sample.length, 228)
        compare(sample.shuffle, false)
        compare(sample.loopState, 0)
        verify(sample.trackArtUrl.indexOf("data:image/svg+xml;utf8,") === 0)
        verify(sample.trackArtUrl.indexOf("#") === -1)

        var pal = createTemporaryObject(coverPaletteComponent, testCase, {
            active: true,
            dark: true,
            coverUrl: sample.trackArtUrl
        })
        verify(pal !== null)
        tryVerify(function () { return pal.adapted === true }, 3000, "MediaCoverPalette did not adapt from samplePlayer SVG")
    }

    function test_media_preview_card_renders_sample_across_styles() {
        var styles = ["disc", "cover", "backdrop", "minimal"]
        for (var i = 0; i < styles.length; i++) {
            var card = createTemporaryObject(mediaPreviewCardComponent, testCase, {
                player: null,
                previewSample: true,
                style: styles[i],
                sliderStyle: "oneui"
            })
            verify(card !== null, "failed to create MediaPreviewCard for " + styles[i])
            compare(card.effectiveStyle, styles[i])
            compare(card.effectiveSliderStyle, "oneui")
            compare(card.implicitWidth, VitrailTokens.media.panel.width)
            verify(card.implicitHeight > 0, "expected positive implicitHeight for " + styles[i])
            verify(card.playing, "expected sample fallback playing for " + styles[i])
            compare(card.trackTitleText, "Midnight Stained Glass")
            compare(card.trackArtistText, "Vitrail Ensemble")
            verify(card.cover !== "", "expected sample cover for " + styles[i])
        }

        var emptyCard = createTemporaryObject(mediaPreviewCardComponent, testCase, {
            player: null,
            previewSample: false,
            style: "disc"
        })
        verify(emptyCard !== null)
        compare(emptyCard.playing, false)
        compare(emptyCard.trackTitleText, "")
        compare(emptyCard.cover, "")
    }
}
