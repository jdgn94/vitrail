import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"

// pomodoro element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: pomodoroSection

    elementId: "pomodoro"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "pomodoroWork"

        Layout.fillWidth: true
        label: pomodoroSection.t("bar.widgets.pomodoroWork")
        suffix: " min"
        from: VitrailTokens.ranges.pomodoroWork.min
        to: VitrailTokens.ranges.pomodoroWork.max
        stepSize: VitrailTokens.ranges.pomodoroWork.step
        value: prefs.pomodoroWork
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.pomodoroWork = value
    }

    VitrailSlider {
        objectName: "pomodoroRest"

        Layout.fillWidth: true
        label: pomodoroSection.t("bar.widgets.pomodoroRest")
        suffix: " min"
        from: VitrailTokens.ranges.pomodoroRest.min
        to: VitrailTokens.ranges.pomodoroRest.max
        stepSize: VitrailTokens.ranges.pomodoroRest.step
        value: prefs.pomodoroRest
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.pomodoroRest = value
    }

    VitrailSlider {
        objectName: "pomodoroCycles"

        Layout.fillWidth: true
        label: pomodoroSection.t("bar.widgets.pomodoroCycles")
        from: VitrailTokens.ranges.pomodoroCycles.min
        to: VitrailTokens.ranges.pomodoroCycles.max
        stepSize: VitrailTokens.ranges.pomodoroCycles.step
        value: prefs.pomodoroCycles
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.pomodoroCycles = value
    }

    VitrailSlider {
        objectName: "pomodoroTimerMinutes"

        Layout.fillWidth: true
        label: pomodoroSection.t("bar.widgets.timerMinutes")
        suffix: " min"
        from: VitrailTokens.ranges.timerMinutes.min
        to: VitrailTokens.ranges.timerMinutes.max
        stepSize: VitrailTokens.ranges.timerMinutes.step
        value: prefs.timerMinutes
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.timerMinutes = value
    }
}
