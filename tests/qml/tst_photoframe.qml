import QtQuick
import QtTest
import "../../bar/widgets"
import "../../bar/image/photoframe.js" as PhotoFrame
import "../../kit"

TestCase {
    id: testCase

    name: "PhotoFrame"
    when: windowShown
    visible: true
    width: 420
    height: 460

    VitrailPalette {
        id: palette
    }

    Component {
        id: imageComponent

        DesktopImage {
            width: 280
            strings: ({
                "panel.widget.image": "Photo frame",
                "image.sampleCaption": "Golden Hour"
            })
        }
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground,
            info: palette.info,
            infoForeground: palette.infoForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function test_photoframe_js_helpers() {
        compare(PhotoFrame.STYLES, ["rounded", "polaroid", "circle", "squircle", "cookie"])
        compare(PhotoFrame.FIT_MODES, ["cover", "contain"])
        compare(PhotoFrame.ROTATION_OPTIONS, [0, 15, 30, 60, 300, 900, 1800, 3600])

        compare(PhotoFrame.normalizeStyle("rounded"), "rounded")
        compare(PhotoFrame.normalizeStyle("polaroid"), "polaroid")
        compare(PhotoFrame.normalizeStyle("circle"), "circle")
        compare(PhotoFrame.normalizeStyle("squircle"), "squircle")
        compare(PhotoFrame.normalizeStyle("cookie"), "cookie")
        compare(PhotoFrame.normalizeStyle("frame"), "polaroid")
        compare(PhotoFrame.normalizeStyle("cover"), "rounded")
        compare(PhotoFrame.normalizeStyle("contain"), "rounded")
        compare(PhotoFrame.normalizeStyle(""), "rounded")
        compare(PhotoFrame.normalizeStyle("unknown"), "rounded")

        compare(PhotoFrame.shapeOf("circle"), "circle")
        compare(PhotoFrame.shapeOf("squircle"), "square")
        compare(PhotoFrame.shapeOf("cookie"), "cookie9")
        compare(PhotoFrame.shapeOf("rounded"), "")
        compare(PhotoFrame.shapeOf("polaroid"), "")

        compare(PhotoFrame.isSquareShape("circle"), true)
        compare(PhotoFrame.isSquareShape("squircle"), true)
        compare(PhotoFrame.isSquareShape("cookie"), true)
        compare(PhotoFrame.isSquareShape("rounded"), false)
        compare(PhotoFrame.isSquareShape("polaroid"), false)

        compare(PhotoFrame.isImagePath(""), false)
        compare(PhotoFrame.isImagePath("/tmp/clip.mp4"), false)
        compare(PhotoFrame.isImagePath("/tmp/clip.WEBM"), false)
        compare(PhotoFrame.isImagePath("/tmp/clip.mkv"), false)
        compare(PhotoFrame.isImagePath("/tmp/clip.mov"), false)
        compare(PhotoFrame.isImagePath("/tmp/clip.m4v"), false)
        compare(PhotoFrame.isImagePath("/tmp/clip.avi"), false)
        compare(PhotoFrame.isImagePath("/tmp/photo.png"), true)
        compare(PhotoFrame.isImagePath("/home/juan/pic.jpg"), true)
        compare(PhotoFrame.isImagePath("/home/juan/Downloads"), false)
        compare(PhotoFrame.isImagePath("data:image/svg+xml;utf8,<svg/>"), true)

        compare(PhotoFrame.toImageUrl(""), "")
        compare(PhotoFrame.toImageUrl("/tmp/clip.mp4"), "")
        compare(PhotoFrame.toImageUrl("file:///tmp/a.png"), "file:///tmp/a.png")
        compare(PhotoFrame.toImageUrl("data:image/svg+xml;utf8,<svg/>"), "data:image/svg+xml;utf8,<svg/>")
        compare(PhotoFrame.toImageUrl("qrc:/a.png"), "qrc:/a.png")
        compare(PhotoFrame.toImageUrl("/tmp/a.png"), "file:///tmp/a.png")

        compare(PhotoFrame.cleanInterval(0), 0)
        compare(PhotoFrame.cleanInterval(-5), 0)
        compare(PhotoFrame.cleanInterval("bad"), 0)
        compare(PhotoFrame.cleanInterval(3), 10)
        compare(PhotoFrame.cleanInterval(300), 300)
        compare(PhotoFrame.cleanInterval(999999), 86400)

        compare(PhotoFrame.nextIndex(0, 0, 1), 0)
        compare(PhotoFrame.nextIndex(0, 3, 1), 1)
        compare(PhotoFrame.nextIndex(2, 3, 1), 0)
        compare(PhotoFrame.nextIndex(0, 3, -1), 2)

        compare(PhotoFrame.captionOf("/home/me/sunset_beach-01.jpg", "  My Vacation  "), "My Vacation")
        compare(PhotoFrame.captionOf("/home/me/sunset_beach-01.jpg", ""), "sunset beach 01")
        compare(PhotoFrame.captionOf("data:image/svg+xml;utf8,<svg/>", ""), "")
        compare(PhotoFrame.captionOf("", ""), "")

        var sample = PhotoFrame.sampleSvgDataUrl()
        verify(sample.indexOf("data:image/svg+xml;utf8,") === 0)
    }

    function test_desktop_image_styles_and_preview_sample() {
        var styles = ["rounded", "polaroid", "circle", "squircle", "cookie"]
        for (var i = 0; i < styles.length; i++) {
            var widget = createTemporaryObject(imageComponent, testCase, {
                variant: styles[i],
                previewSample: true
            })
            verify(widget !== null, styles[i])
            waitForRendering(widget)
            compare(widget.effectiveStyle, styles[i])
            verify(String(widget.url).indexOf("data:image/svg+xml") === 0, styles[i] + " sample url")
            tryCompare(widget, "ready", true, 2000)

            var empty = findChild(widget, "photoFrameEmpty")
            verify(empty !== null)
            compare(empty.visible, false)
        }
    }

    function test_legacy_styles_and_polaroid_caption() {
        var widget = createTemporaryObject(imageComponent, testCase, {
            variant: "frame",
            previewSample: true
        })
        verify(widget !== null)
        waitForRendering(widget)
        compare(widget.effectiveStyle, "polaroid")
        compare(widget.resolvedCaption, "Golden Hour")
        var cap = findChild(widget, "photoFrameCaption")
        verify(cap !== null && cap.visible)
        compare(cap.text, "Golden Hour")

        widget.variant = "contain"
        waitForRendering(widget)
        compare(widget.effectiveStyle, "rounded")
        compare(widget.effectiveFit, "contain")
    }

    function test_slideshow_navigation_and_empty_placeholder() {
        var sample = PhotoFrame.sampleSvgDataUrl()
        var widget = createTemporaryObject(imageComponent, testCase, {
            variant: "polaroid",
            photoFiles: [sample, sample, sample],
            caption: "Trip",
            interactive: true
        })
        verify(widget !== null)
        waitForRendering(widget)
        compare(widget.hasSlideshow, true)
        compare(widget.clampedIndex, 0)

        var prevBtn = findChild(widget, "photoFramePrev")
        var nextBtn = findChild(widget, "photoFrameNext")
        verify(prevBtn !== null && prevBtn.visible)
        verify(nextBtn !== null && nextBtn.visible)

        // Ensure pointer starts outside the widget before testing hover
        mouseMove(testCase, testCase.width - 10, testCase.height - 10)

        // Not hovered: arrows are hidden (opacity 0) and disabled
        compare(widget.showArrows, false)
        compare(prevBtn.opacity, 0)
        compare(nextBtn.opacity, 0)
        compare(prevBtn.enabled, false)
        compare(nextBtn.enabled, false)

        // Hover over frame: arrows fade in and enable
        mouseMove(widget, widget.width / 2, widget.height / 2)
        tryCompare(widget, "showArrows", true, 1000)
        tryCompare(prevBtn, "opacity", 1, 1000)
        tryCompare(nextBtn, "opacity", 1, 1000)
        compare(prevBtn.enabled, true)
        compare(nextBtn.enabled, true)

        widget.step(1)
        compare(widget.clampedIndex, 1)
        mouseClick(nextBtn, nextBtn.width / 2, nextBtn.height / 2)
        compare(widget.clampedIndex, 2)
        mouseClick(nextBtn, nextBtn.width / 2, nextBtn.height / 2)
        compare(widget.clampedIndex, 0)
        mouseClick(prevBtn, prevBtn.width / 2, prevBtn.height / 2)
        compare(widget.clampedIndex, 2)

        // Leaving the frame hides and disables the arrows again
        mouseMove(testCase, testCase.width - 10, testCase.height - 10)
        tryCompare(widget, "showArrows", false, 1000)
        tryCompare(prevBtn, "opacity", 0, 1000)
        compare(prevBtn.enabled, false)
        compare(nextBtn.enabled, false)

        // Single image never shows arrows even while hovered
        var singleWidget = createTemporaryObject(imageComponent, testCase, {
            variant: "rounded",
            photoFiles: [sample],
            interactive: true
        })
        verify(singleWidget !== null)
        waitForRendering(singleWidget)
        mouseMove(singleWidget, singleWidget.width / 2, singleWidget.height / 2)
        compare(singleWidget.hasSlideshow, false)
        compare(singleWidget.showArrows, false)
        compare(findChild(singleWidget, "photoFramePrev").visible, false)
        compare(findChild(singleWidget, "photoFrameNext").visible, false)

        // Supports 15s through 1h rotation intervals
        var intervals = [0, 15, 30, 60, 300, 900, 1800, 3600]
        for (var j = 0; j < intervals.length; j++) {
            compare(PhotoFrame.cleanInterval(intervals[j]), intervals[j])
        }

        // Empty state without previewSample or valid image
        var emptyWidget = createTemporaryObject(imageComponent, testCase, {
            variant: "rounded",
            source: "/tmp/video.mp4",
            previewSample: false
        })
        verify(emptyWidget !== null)
        waitForRendering(emptyWidget)
        compare(String(emptyWidget.url), "")
        var empty = findChild(emptyWidget, "photoFrameEmpty")
        verify(empty !== null && empty.visible)
    }
}
