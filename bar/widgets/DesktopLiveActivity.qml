pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../dashboard/timers.js" as Timers
import "../downloads/downloads.js" as Downloads

// Lockscreen & AOD exclusive widget L5 (liveActivity): contextual capsule that
// appears only when a screen recording, Pomodoro/timer, or active download is
// running. Supports pill, card, and minimal styles, pure monochrome AOD, and
// realistic sample preview in Studio.
Item {
    id: root

    property date now: new Date()
    property bool recording: false
    property real recordStarted: 0
    property var timerEngine: null
    property var downloadsSnapshot: ({})
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showRecording: true
    property bool showTimers: true
    property bool showDownloads: true
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property string effectiveStyle: (root.variant === "card" || root.variant === "minimal")
                                           ? root.variant : "pill"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real padX: root.effectiveStyle === "minimal" ? VitrailTokens.gap("xs")
                               : (root.size === "sm" ? VitrailTokens.gap("sm")
                                  : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md")))
    readonly property real padY: root.effectiveStyle === "minimal" ? VitrailTokens.gap("xs")
                               : (root.size === "sm" ? VitrailTokens.gap("xs")
                                  : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm")))
    readonly property color fgColor: root.monochrome
                                     ? "#ffffff"
                                     : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: root.monochrome
                                        ? Qt.rgba(1, 1, 1, 0.72)
                                        : VitrailTokens.color("muted", "#9aa0a6")
    readonly property color bgColor: root.monochrome
                                     ? "#000000"
                                     : VitrailTokens.color("surface", "#1d2024")
    readonly property color borderColor: root.monochrome
                                         ? Qt.rgba(1, 1, 1, 0.28)
                                         : VitrailTokens.solid("foreground", 0.14)

    readonly property var realActivities: {
        var list = []
        var nowMs = root.timerEngine && root.timerEngine.now ? Number(root.timerEngine.now) : root.now.getTime()

        if (root.showRecording && root.recording) {
            var startedSec = Number(root.recordStarted) || 0
            var elapsed = startedSec > 0 ? Math.max(0, Math.floor(nowMs / 1000 - startedSec)) : 0
            list.push({
                key: "recording",
                icon: "screen_record",
                label: root.t("liveActivity.recording"),
                value: startedSec > 0 ? Timers.format(elapsed) : "REC",
                progress: -1,
                tone: "error"
            })
        }

        if (root.showTimers && root.timerEngine) {
            var pomo = root.timerEngine.pomodoro
            if (pomo && pomo.running) {
                var pLeft = Timers.remaining(pomo.end, nowMs)
                var pDur = Math.max(1, Number(pomo.duration) || 1)
                list.push({
                    key: "pomodoro",
                    icon: "hourglass_top",
                    label: root.t("liveActivity.pomodoro"),
                    value: Timers.format(pLeft),
                    progress: Math.max(0, Math.min(1, 1 - pLeft / pDur)),
                    tone: "primary"
                })
            }
            var tmr = root.timerEngine.timer
            if (tmr && tmr.running) {
                var tLeft = Timers.remaining(tmr.end, nowMs)
                var tDur = Math.max(1, Number(tmr.duration) || 1)
                list.push({
                    key: "timer",
                    icon: "timer",
                    label: root.t("liveActivity.timer"),
                    value: Timers.format(tLeft),
                    progress: Math.max(0, Math.min(1, 1 - tLeft / tDur)),
                    tone: "primary"
                })
            }
        }

        if (root.showDownloads && root.downloadsSnapshot) {
            var raw = root.downloadsSnapshot.active
            var down = []
            if (raw && raw.length !== undefined) {
                for (var i = 0; i < raw.length; i++) {
                    var item = raw[i]
                    if (item && item.direction !== "up")
                        down.push(item)
                }
            }
            if (down.length > 0) {
                var pct = Downloads.aggregate({ active: down, recent: [] })
                var speed = Downloads.totalSpeed(down)
                var label = root.t("liveActivity.downloads") + " (" + down.length + ")"
                var val = pct >= 0 ? (pct + "%") : (speed > 0 ? (Downloads.humanSize(speed) + "/s") : String(down.length))
                list.push({
                    key: "downloads",
                    icon: "downloading",
                    label: label,
                    value: val,
                    progress: pct >= 0 ? pct / 100 : -1,
                    tone: "primary"
                })
            }
        }

        return list
    }

    readonly property bool usingSample: root.previewSample && root.realActivities.length === 0
    readonly property var activities: root.usingSample
                                      ? [{
                                          key: "pomodoro",
                                          icon: "hourglass_top",
                                          label: root.t("liveActivity.pomodoro"),
                                          value: "18:42",
                                          progress: 0.62,
                                          tone: "primary"
                                      }]
                                      : root.realActivities
    readonly property var primaryActivity: root.activities.length > 0 ? root.activities[0] : null
    readonly property int overflowCount: Math.max(0, root.activities.length - 1)
    readonly property bool shown: root.activities.length > 0

    implicitWidth: root.effectiveStyle === "card"
                   ? (root.size === "sm" ? 280 : (root.size === "lg" ? 400 : 340))
                   : Math.min(root.size === "sm" ? 300 : (root.size === "lg" ? 420 : 340),
                              Math.max(150, pillRow.implicitWidth + 2 * root.padX))
    implicitHeight: root.shown
                    ? ((root.effectiveStyle === "card" ? cardCol.implicitHeight : pillRow.implicitHeight)
                       + 2 * root.padY)
                    : 0
    visible: root.shown

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function toneColor(tone) {
        if (root.monochrome)
            return "#ffffff"
        if (tone === "error")
            return VitrailTokens.color("error", "#ffb4ab")
        return VitrailTokens.color("primary", "#a8c7fa")
    }

    Rectangle {
        id: cardBg

        objectName: "desktopLiveActivityBg"
        anchors.fill: parent
        visible: root.effectiveStyle !== "minimal" && opacity > 0.01
        opacity: root.clampedBgOpacity
        radius: root.effectiveStyle === "pill" ? Math.min(height / 2, 32) : VitrailTokens.radius
        color: root.bgColor
        border.width: opacity > 0.05 ? 1 : 0
        border.color: root.primaryActivity && root.primaryActivity.tone === "error" && !root.monochrome
                      ? Qt.rgba(root.toneColor("error").r, root.toneColor("error").g, root.toneColor("error").b, 0.45)
                      : root.borderColor

        Behavior on opacity {
            enabled: !root.monochrome
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    // --- Pill & Minimal style -----------------------------------------------
    RowLayout {
        id: pillRow

        visible: root.effectiveStyle !== "card" && root.primaryActivity !== null
        anchors.centerIn: parent
        width: Math.min(parent.width > 0 ? parent.width - 2 * root.padX : 320,
                        root.size === "sm" ? 280 : (root.size === "lg" ? 390 : 320))
        spacing: VitrailTokens.gap("xs")

        VitrailIcon {
            Layout.alignment: Qt.AlignVCenter
            icon: root.primaryActivity ? root.primaryActivity.icon : "hourglass_top"
            pixelSize: root.size === "sm" ? 15 : (root.size === "lg" ? 19 : 17)
            container: false
            color: root.toneColor(root.primaryActivity ? root.primaryActivity.tone : "primary")
        }

        VitrailText {
            Layout.fillWidth: true
            variant: root.size === "sm" ? "label" : "body"
            family: root.fontFamily
            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
            italic: root.italic
            color: root.fgColor
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.primaryActivity ? root.primaryActivity.label : ""
        }

        VitrailText {
            variant: root.size === "sm" ? "label" : "body"
            family: root.fontFamily
            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
            italic: root.italic
            color: root.toneColor(root.primaryActivity ? root.primaryActivity.tone : "primary")
            text: root.primaryActivity ? root.primaryActivity.value : ""
        }

        Rectangle {
            objectName: "desktopLiveActivityMoreBadge"
            visible: root.overflowCount > 0
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: moreText.implicitWidth + 10
            implicitHeight: moreText.implicitHeight + 2
            radius: height / 2
            color: root.monochrome ? Qt.rgba(1, 1, 1, 0.16) : VitrailTokens.solid("foreground", 0.12)

            VitrailText {
                id: moreText

                anchors.centerIn: parent
                variant: "label"
                fontWeight: "bold"
                color: root.fgColor
                text: "+" + root.overflowCount
            }
        }
    }

    // --- Card style (up to 3 simultaneous activities with progress bars) ----
    ColumnLayout {
        id: cardCol

        visible: root.effectiveStyle === "card"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.padX
        anchors.rightMargin: root.padX
        spacing: VitrailTokens.gap("sm")

        Repeater {
            model: root.activities.slice(0, 3)

            delegate: ColumnLayout {
                id: actRow

                required property var modelData
                readonly property color accent: root.toneColor(actRow.modelData.tone)

                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    VitrailIcon {
                        icon: actRow.modelData.icon
                        pixelSize: root.size === "sm" ? 15 : 17
                        container: false
                        color: actRow.accent
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: root.size === "sm" ? "label" : "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                        italic: root.italic
                        color: root.fgColor
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: actRow.modelData.label
                    }

                    VitrailText {
                        variant: root.size === "sm" ? "label" : "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        color: actRow.accent
                        text: actRow.modelData.value
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: actRow.modelData.progress >= 0
                    implicitHeight: 4
                    radius: 2
                    color: root.monochrome ? Qt.rgba(1, 1, 1, 0.20) : VitrailTokens.solid("foreground", 0.12)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.max(0, Math.min(parent.width, parent.width * Math.max(0, actRow.modelData.progress)))
                        radius: 2
                        color: actRow.accent

                        Behavior on width {
                            enabled: !root.monochrome
                            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
