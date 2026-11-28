import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/brightness/brightness.js" as Brightness

// brightness element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: brightnessSection

    elementId: "brightness"

    Layout.fillWidth: true

    VitrailSlider {
        objectName: "brightnessStep"

        Layout.fillWidth: true
        label: brightnessSection.t("bar.brightness.step")
        suffix: "%"
        from: VitrailTokens.ranges.brightnessStep.min
        to: VitrailTokens.ranges.brightnessStep.max
        stepSize: VitrailTokens.ranges.brightnessStep.step
        value: prefs.brightnessStep
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.brightnessStep = value
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "bedtime"
        label: brightnessSection.t("bar.brightness.nightLight")
        description: brightnessSection.t("bar.brightness.nightLight.help")
        foreground: palette.foreground
        muted: palette.muted

        VitrailSwitch {
            objectName: "nightLightEnabled"
            checked: prefs.nightLightEnabled === true
            foreground: palette.foreground
            accent: palette.primary
            onToggled: function (value) { prefs.nightLightEnabled = value }
        }
    }

    VitrailSlider {
        objectName: "nightLightTemperature"

        Layout.fillWidth: true
        label: brightnessSection.t("bar.brightness.temperature")
        suffix: " K"
        from: Brightness.TEMPERATURE_MIN
        to: Brightness.TEMPERATURE_MAX
        stepSize: Brightness.TEMPERATURE_STEP
        value: prefs.nightLightTemperature
        foreground: palette.foreground
        accent: palette.primary
        onMoved: prefs.nightLightTemperature = Math.round(value)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        wrapMode: Text.WordWrap
        text: brightnessSection.t("bar.brightness.temperature.help")
    }

    VitrailSelect {
        objectName: "nightLightSchedule"

        Layout.fillWidth: true
        label: brightnessSection.t("bar.brightness.schedule")
        options: [
            { key: "off", label: brightnessSection.t("bar.brightness.schedule.off") },
            { key: "fixed", label: brightnessSection.t("bar.brightness.schedule.fixed") },
            { key: "sun", label: brightnessSection.t("bar.brightness.schedule.sun") }
        ]
        current: Brightness.scheduleOf(prefs.nightLightSchedule).mode
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) {
            prefs.nightLightSchedule = Brightness.withMode(prefs.nightLightSchedule, key)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: nightLightStart

            Layout.fillWidth: true
            label: brightnessSection.t("bar.brightness.start")
            text: Brightness.scheduleOf(prefs.nightLightSchedule).start
            error: Brightness.clock(nightLightStart.text) === null
            errorText: brightnessSection.t("bar.brightness.timeInvalid")
            onAccepted: {
                prefs.nightLightSchedule =
                    Brightness.withTime(prefs.nightLightSchedule, "start", nightLightStart.text)
            }
        }

        VitrailField {
            id: nightLightEnd

            Layout.fillWidth: true
            label: brightnessSection.t("bar.brightness.end")
            text: Brightness.scheduleOf(prefs.nightLightSchedule).end
            error: Brightness.clock(nightLightEnd.text) === null
            errorText: brightnessSection.t("bar.brightness.timeInvalid")
            onAccepted: {
                prefs.nightLightSchedule =
                    Brightness.withTime(prefs.nightLightSchedule, "end", nightLightEnd.text)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: Brightness.scheduleOf(prefs.nightLightSchedule).mode === "sun"
        variant: "label"
        wrapMode: Text.WordWrap
        text: brightnessSection.t("bar.brightness.sun.hint")
    }
}
