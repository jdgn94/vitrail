import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "recording.js" as Recording

// Live recording chip for the bar: pulsing indicator, elapsed timer, audio
// badge, and click-to-stop action.
Item {
    id: root

    property bool recording: false
    property real started: 0
    property bool audio: false
    property string recordPath: ""
    property bool vertical: false
    property var strings: ({})
    property real nowMs: Date.now()

    readonly property bool hovered: mouse.containsMouse
    readonly property string elapsedText: Recording.formatElapsed(Recording.elapsedSeconds(root.started, root.nowMs))
    property string tooltip: root.t("bar.widget.recording")
    property string tooltipDetail: Recording.tooltipDetail(root.elapsedText, root.audio, root.recordPath, root.t)

    signal clicked()

    function t(key) {
        var value = root.strings && root.strings[key]
        return value === undefined ? key : value
    }

    onRecordingChanged: if (root.recording) root.nowMs = Date.now()
    onStartedChanged: if (root.recording) root.nowMs = Date.now()

    visible: root.recording
    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    Timer {
        interval: 1000
        running: root.recording
        repeat: true
        onTriggered: root.nowMs = Date.now()
    }

    Rectangle {
        id: pill

        anchors.fill: parent
        implicitWidth: (root.vertical ? verticalContent.implicitWidth : horizontalContent.implicitWidth)
                       + 2 * VitrailTokens.gap("sm")
        implicitHeight: (root.vertical ? verticalContent.implicitHeight : horizontalContent.implicitHeight)
                        + 2 * VitrailTokens.gap("xs")
        radius: VitrailTokens.radius
        color: VitrailTokens.solid("error", root.hovered ? 0.28 : 0.18)
        border.width: 1
        border.color: VitrailTokens.solid("error", 0.45)

        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

        RowLayout {
            id: horizontalContent

            anchors.centerIn: parent
            visible: !root.vertical
            spacing: VitrailTokens.gap("xs")

            Rectangle {
                id: recordingDot

                objectName: "recordingDot"
                Layout.preferredWidth: 8
                Layout.preferredHeight: 8
                Layout.alignment: Qt.AlignVCenter
                radius: width / 2
                color: VitrailTokens.color("error")

                SequentialAnimation on opacity {
                    running: root.recording && root.visible && !root.vertical
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) recordingDot.opacity = 1.0
                    NumberAnimation { to: 0.25; duration: VitrailTokens.duration("slow") * 2; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: VitrailTokens.duration("slow") * 2; easing.type: Easing.InOutSine }
                }
            }

            VitrailText {
                objectName: "recordingElapsed"
                Layout.alignment: Qt.AlignVCenter
                variant: "label"
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: VitrailTokens.color("error")
                text: root.elapsedText
            }

            VitrailIcon {
                objectName: "recordingMic"
                Layout.alignment: Qt.AlignVCenter
                icon: "mic"
                visible: root.audio
                tone: "error"
                container: false
                pixelSize: VitrailTokens.size("label")
            }
        }

        ColumnLayout {
            id: verticalContent

            anchors.centerIn: parent
            visible: root.vertical
            spacing: VitrailTokens.gap("xs")

            Rectangle {
                id: verticalDot

                Layout.preferredWidth: 8
                Layout.preferredHeight: 8
                Layout.alignment: Qt.AlignHCenter
                radius: width / 2
                color: VitrailTokens.color("error")

                SequentialAnimation on opacity {
                    running: root.recording && root.visible && root.vertical
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) verticalDot.opacity = 1.0
                    NumberAnimation { to: 0.25; duration: VitrailTokens.duration("slow") * 2; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: VitrailTokens.duration("slow") * 2; easing.type: Easing.InOutSine }
                }
            }

            VitrailIcon {
                objectName: "recordingStopIcon"
                Layout.alignment: Qt.AlignHCenter
                icon: "stop_circle"
                tone: "error"
                container: false
                pixelSize: VitrailTokens.size("body")
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
