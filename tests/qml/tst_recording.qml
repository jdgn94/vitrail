import QtQuick
import QtTest
import "../../bar/kit"
import "../../bar/capture"
import "../../bar/capture/recording.js" as Recording

// Recording indicator, elapsed formatting, tooltips, and in-overlay audio toggle.
TestCase {
    id: testCase

    name: "Recording"
    when: windowShown
    visible: true
    width: 640
    height: 320

    readonly property var strings: ({
        "bar.widget.recording": "Stop recording",
        "bar.widget.recording.audio": "Audio on",
        "bar.widget.recording.muted": "Video only",
        "bar.widget.recording.clickToStop": "Click to stop",
        "capture.audio": "Record audio",
        "capture.audio.on": "Audio included",
        "capture.audio.off": "Video only"
    })

    function t(key) {
        return strings[key] === undefined ? key : strings[key]
    }

    VitrailPalette {
        id: palette
    }

    Component {
        id: buttonComponent

        RecordingButton {
            strings: testCase.strings
        }
    }

    Component {
        id: toolbarComponent

        CaptureToolbar {
            t: testCase.t
        }
    }

    SignalSpy { id: buttonClicks; signalName: "clicked" }
    SignalSpy { id: audioToggles; signalName: "audioToggled" }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function build(component, props) {
        var item = createTemporaryObject(component, testCase)
        verify(item !== null)
        for (var key in props)
            item[key] = props[key]
        return item
    }

    function find(item, name) {
        var out = []
        function walk(node) {
            if (node.objectName === name)
                out.push(node)
            var kids = node.children || []
            for (var i = 0; i < kids.length; i++)
                walk(kids[i])
        }
        walk(item)
        return out
    }

    // --- pure helper ---------------------------------------------------------

    function test_elapsed_seconds_handles_valid_and_invalid_inputs() {
        compare(Recording.elapsedSeconds(1700000000, 1700000000000), 0)
        compare(Recording.elapsedSeconds(1700000000, 1700000005900), 5)
        compare(Recording.elapsedSeconds(1700000000, 1700000065000), 65)
        compare(Recording.elapsedSeconds(1700000000, 1700003661000), 3661)
        compare(Recording.elapsedSeconds(1700000010, 1700000000000), 0)
        compare(Recording.elapsedSeconds(0, 1700000065000), 0)
        compare(Recording.elapsedSeconds(-10, 1700000065000), 0)
        compare(Recording.elapsedSeconds(undefined, 1700000065000), 0)
    }

    function test_format_elapsed_formats_minutes_and_hours() {
        compare(Recording.formatElapsed(0), "00:00")
        compare(Recording.formatElapsed(5), "00:05")
        compare(Recording.formatElapsed(65), "01:05")
        compare(Recording.formatElapsed(3599), "59:59")
        compare(Recording.formatElapsed(3600), "1:00:00")
        compare(Recording.formatElapsed(3661), "1:01:01")
        compare(Recording.formatElapsed(-3), "00:00")
        compare(Recording.formatElapsed(NaN), "00:00")
    }

    function test_tooltip_detail_reflects_audio_state() {
        compare(Recording.tooltipDetail("01:05", true, "/tmp/r.mp4", testCase.t),
                "01:05 · Audio on · Click to stop")
        compare(Recording.tooltipDetail("00:12", false, "", testCase.t),
                "00:12 · Video only · Click to stop")
    }

    // --- RecordingButton -----------------------------------------------------

    function test_recording_button_visibility_elapsed_tooltip_and_dot() {
        var button = build(buttonComponent, {
            recording: false,
            started: 1700000000,
            nowMs: 1700000065000,
            audio: false,
            recordPath: "/tmp/Recording.mp4"
        })
        compare(button.visible, false)
        compare(button.elapsedText, "01:05")
        compare(button.tooltip, "Stop recording")
        compare(button.tooltipDetail, "01:05 · Video only · Click to stop")

        button.recording = true
        button.nowMs = 1700000065000
        compare(button.visible, true)
        verify(button.implicitWidth > 0)
        verify(button.implicitHeight > 0)

        var dots = find(button, "recordingDot")
        compare(dots.length, 1)
        compare(dots[0].width, 8)
        compare(dots[0].height, 8)
        verify(dots[0].visible)

        var elapsedLabels = find(button, "recordingElapsed")
        compare(elapsedLabels.length, 1)
        compare(elapsedLabels[0].text, "01:05")
        verify(elapsedLabels[0].visible)

        var micIcons = find(button, "recordingMic")
        compare(micIcons.length, 1)
        compare(micIcons[0].icon, "mic")
        compare(micIcons[0].visible, false)

        button.audio = true
        compare(micIcons[0].visible, true)
        compare(button.tooltipDetail, "01:05 · Audio on · Click to stop")
    }

    function test_recording_button_vertical_mode_and_click() {
        var button = build(buttonComponent, {
            recording: true,
            started: 1700000000,
            nowMs: 1700000005000,
            audio: true,
            vertical: true
        })
        wait(10)

        var stopIcons = find(button, "recordingStopIcon")
        compare(stopIcons.length, 1)
        compare(stopIcons[0].icon, "stop_circle")
        verify(stopIcons[0].visible)

        var elapsedLabels = find(button, "recordingElapsed")
        compare(elapsedLabels.length, 1)
        compare(elapsedLabels[0].visible, false)

        buttonClicks.target = button
        buttonClicks.clear()
        mouseClick(button)
        compare(buttonClicks.count, 1)
    }

    // --- CaptureToolbar audio toggle -----------------------------------------

    function test_capture_toolbar_audio_toggle() {
        var toolbar = build(toolbarComponent, { recordAudio: false })
        audioToggles.target = toolbar
        audioToggles.clear()

        var toggles = find(toolbar, "captureAudioToggle")
        compare(toggles.length, 1)
        var toggle = toggles[0]
        compare(toggle.icon, "mic_off")
        compare(toggle.highlighted, false)
        compare(toggle.tooltip, "Record audio")
        compare(toggle.tooltipDetail, "Video only")

        mouseClick(toggle)
        compare(audioToggles.count, 1)

        toolbar.recordAudio = true
        compare(toggle.icon, "mic")
        compare(toggle.highlighted, true)
        compare(toggle.tooltipDetail, "Audio included")
    }
}
