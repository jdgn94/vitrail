import QtQuick
import ".."
import "../kit"
import "../kit/base"
import "pomodoro.js" as Pomodoro

// The pomodoro / timer bar element: the shell's one TimerEngine (the same one
// the dashboard's focus tab uses), so the bar and the dashboard never keep two
// countdowns. While a session runs or is paused it writes mm:ss beside a small
// progress ring; a fresh or finished session has no time to show and the
// element leaves the bar in its default "only while active" mode.
BarElementBase {
    id: root

    // The shell's TimerEngine (bar/dashboard/TimerEngine.qml).
    property var engine: null

    readonly property var face: Pomodoro.face(root.engine ? root.engine.pomodoro : null,
                                             root.engine ? root.engine.timer : null,
                                             root.engine ? root.engine.now : 0)

    icon: "timer"
    text: root.face.active ? root.face.text : ""
    active: root.face.active
    tooltip: Pomodoro.tooltipText(root.face, root.strings)
    tooltipDetail: root.face.active ? Pomodoro.detailText(root.face, root.strings)
                                    : root.t("bar.pomodoro.ready")

    content: root.face.active ? progressFace : null

    // An M3E tonal pill with a compact progress ring and countdown beside it,
    // when active; the button underneath keeps the icon-only face otherwise.
    Component {
        id: progressFace

        Rectangle {
            id: pill

            readonly property string activeTone: root.face.phase === "rest" ? "info" : "primary"

            objectName: "pomodoroPill"
            implicitWidth: pillRow.implicitWidth + 2 * VitrailTokens.gap("sm")
            implicitHeight: VitrailTokens.size("title") + VitrailTokens.gap("xs")
            radius: height / 2
            color: VitrailTokens.solid(activeTone, root.opened || root.hovered ? 0.24 : 0.16)
            border.width: root.opened ? 1 : 0
            border.color: VitrailTokens.solid(activeTone, 0.42)

            Behavior on color {
                ColorAnimation {
                    duration: VitrailTokens.duration("fast")
                }
            }

            Row {
                id: pillRow

                anchors.centerIn: parent
                spacing: VitrailTokens.gap("xs")

                VitrailRing {
                    objectName: "pomodoroRing"
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    implicitWidth: 16
                    implicitHeight: 16
                    strokeWidth: 2.2
                    tone: pill.activeTone
                    value: root.face.progress
                }

                VitrailText {
                    objectName: "pomodoroLabel"
                    anchors.verticalCenter: parent.verticalCenter
                    variant: "label"
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    color: VitrailTokens.color(pill.activeTone, VitrailTokens.color("foreground", "transparent"))
                    opacity: root.face.running === false ? 0.72 : 1.0
                    text: root.face.text
                }
            }
        }
    }
}
