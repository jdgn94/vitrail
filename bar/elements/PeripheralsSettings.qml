import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../battery/battery.js" as Battery

// peripherals element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: peripheralsSection

    elementId: "peripherals"

    Layout.fillWidth: true

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: peripheralsSection.t("bar.peripherals.hide")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: peripheralsSection.t("bar.peripherals.hide.help")
    }

    Repeater {
        model: [
            { kind: "mouse", icon: "mouse" },
            { kind: "keyboard", icon: "keyboard" },
            { kind: "headphones", icon: "headphones" },
            { kind: "gamepad", icon: "sports_esports" }
        ]

        delegate: VitrailSettingRow {
            id: hiddenKind

            required property var modelData

            Layout.fillWidth: true
            icon: hiddenKind.modelData.icon
            label: peripheralsSection.t("bar.peripherals.kind." + hiddenKind.modelData.kind)
            foreground: colors.foreground
            muted: colors.muted

            VitrailSwitch {
                objectName: "peripheralsHide-" + hiddenKind.modelData.kind
                checked: Battery.hidden({ kind: hiddenKind.modelData.kind },
                                        Battery.parseHide(prefs.peripheralsHide))
                foreground: colors.foreground
                accent: colors.primary
                onToggled: function (value) {
                    prefs.peripheralsHide = Battery.withKind(prefs.peripheralsHide,
                                                                  hiddenKind.modelData.kind, value)
                }
            }
        }
    }

    VitrailSlider {
        objectName: "peripheralsLow"

        Layout.fillWidth: true
        label: peripheralsSection.t("bar.peripherals.low")
        suffix: "%"
        from: VitrailTokens.ranges.peripheralLow.min
        to: VitrailTokens.ranges.peripheralLow.max
        stepSize: VitrailTokens.ranges.peripheralLow.step
        value: prefs.peripheralsLow
        foreground: colors.foreground
        accent: colors.primary
        onMoved: prefs.peripheralsLow = value
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: peripheralsSection.t("bar.peripherals.low.help")
    }
}
