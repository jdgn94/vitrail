import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/containers/containers.js" as Containers

// containers element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: containersSection

    elementId: "containers"

    Layout.fillWidth: true

    VitrailSelect {
        objectName: "containersEngine"

        Layout.fillWidth: true
        label: containersSection.t("bar.containers.engine")
        options: [
            { key: "auto", label: containersSection.t("bar.containers.engine.auto") },
            { key: "docker", label: "docker" },
            { key: "podman", label: "podman" }
        ]
        current: prefs.containersEngine || "auto"
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.containersEngine = key }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: containersSection.t("bar.containers.engine.help")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: containersSection.t("bar.containers.pins")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: containersSection.t("bar.containers.pins.help")
    }

    Repeater {
        model: Containers.parsePinned(prefs.containersPinned)

        delegate: VitrailSettingRow {
            id: pinned

            required property string modelData

            objectName: "containersPinnedEntry"

            Layout.fillWidth: true
            icon: "push_pin"
            label: pinned.modelData
            foreground: palette.foreground
            muted: palette.muted

            VitrailButton {
                objectName: "containersPinnedRemove"

                variant: "text"
                tone: "error"
                icon: "delete"
                onClicked: prefs.containersPinned =
                    Containers.withPinned(prefs.containersPinned, pinned.modelData, false)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: Containers.parsePinned(prefs.containersPinned).length === 0
        variant: "label"
        text: containersSection.t("bar.containers.pins.empty")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: pinField

            Layout.fillWidth: true
            label: containersSection.t("bar.containers.pins.add")
        }

        VitrailButton {
            objectName: "containersPinnedAdd"

            Layout.alignment: Qt.AlignBottom
            variant: "tonal"
            icon: "add"
            text: containersSection.t("action.add")
            enabled: pinField.text.trim() !== ""
            onClicked: {
                prefs.containersPinned =
                    Containers.withPinned(prefs.containersPinned, pinField.text, true)
                pinField.text = ""
            }
        }
    }
}
