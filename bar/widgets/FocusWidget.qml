import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// One clock widget in the dashboard or desktop: the phase, the time left,
// its progress, quick duration presets, and the three actions across 4 M3E
// styles (ring, card, pill, plain).
VitrailSurface {
    id: root

    // The name the tests and the caller use ("pomodoro", "timer").
    property string name: ""
    property string title: ""
    property string phase: ""
    property string remaining: "00:00"
    property real progress: 0
    property bool running: false
    property bool done: false
    property string startText: ""
    property string pauseText: ""
    property string resetText: ""
    // The timer's free length: shown while it is not running.
    property bool editableMinutes: false
    property int minutes: 0
    property string minutesLabel: ""
    // The common widget API: sm / md / lg, and 4 M3E styles (ring/card/pill/plain).
    property string size: "md"
    property string variant: ""
    // The widget's own typography; empty values keep the variant's look.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    // Desktop / Studio options.
    property real bgOpacity: 1.0
    property bool showPresets: true
    property bool showPhase: true
    property bool interactive: true
    property var quickPresets: [5, 15, 25, 45]

    readonly property string effectiveStyle: root.variant !== "" ? root.variant : "card"
    readonly property bool isRing: root.effectiveStyle === "ring"
    readonly property bool isPill: root.effectiveStyle === "pill"
    readonly property bool isPlain: root.effectiveStyle === "plain"
    readonly property string iconName: root.done ? "task_alt" : (root.name === "timer" ? "av_timer" : "timer")
    readonly property string ringTone: root.done ? "info" : "primary"
    readonly property int ringDiameter: root.size === "lg" ? 160 : (root.size === "sm" ? 116 : 136)
    readonly property int ringStroke: root.size === "lg" ? 12 : (root.size === "sm" ? 8 : 10)

    readonly property var metricsLook: ({
        sm: { title: "body", remaining: "subtitle", pad: "sm", button: "sm", symbol: "sm" },
        md: { title: "subtitle", remaining: "title", pad: "md", button: "md", symbol: "sm" },
        lg: { title: "title", remaining: "display", pad: "lg", button: "lg", symbol: "md" }
    })[root.size] || ({ title: "subtitle", remaining: "title", pad: "md", button: "md", symbol: "sm" })

    signal startRequested()
    signal pauseRequested()
    signal resetRequested()
    signal minutesEdited(int value)

    implicitWidth: root.isPill ? 280 : 300
    implicitHeight: (root.isPill
                     ? pillRow.implicitHeight
                     : (root.isRing ? ringColumn.implicitHeight : column.implicitHeight))
                    + 2 * VitrailTokens.gap(root.isPill ? "sm" : root.metricsLook.pad)
    radius: root.isPill ? Math.round(height / 2) : VitrailTokens.radius
    opacityLevel: root.isPlain ? 0 : Math.max(0, Math.min(1, root.bgOpacity)) * VitrailTokens.opacity

    // --- Ring Style ---------------------------------------------------------
    ColumnLayout {
        id: ringColumn

        visible: root.isRing
        x: VitrailTokens.gap(root.metricsLook.pad)
        y: VitrailTokens.gap(root.metricsLook.pad)
        width: root.width - 2 * VitrailTokens.gap(root.metricsLook.pad)
        spacing: VitrailTokens.gap("sm")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                implicitWidth: 24
                implicitHeight: 24
                radius: 12
                color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.iconName
                    pixelSize: VitrailTokens.size("body")
                    tone: root.ringTone
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: root.metricsLook.title
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                elide: Text.ElideRight
                text: root.title
            }

            Rectangle {
                visible: root.showPhase && root.phase !== ""
                implicitHeight: VitrailTokens.popup.pillHeight
                implicitWidth: ringHeaderPhaseText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                radius: height / 2
                color: VitrailTokens.solid(root.ringTone, VitrailTokens.popup.badgeAlpha)

                VitrailText {
                    id: ringHeaderPhaseText

                    objectName: root.isRing ? ("focusPhase_" + root.name) : ""
                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color(root.ringTone)
                    text: root.phase
                }
            }
        }

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.ringDiameter
            implicitHeight: root.ringDiameter

            VitrailRing {
                objectName: root.isRing ? ("focusProgress_" + root.name) : ""
                anchors.fill: parent
                value: root.progress
                startAngle: 135
                sweepSpan: 270
                strokeWidth: root.ringStroke
                tone: root.ringTone
            }

            VitrailText {
                objectName: root.isRing ? ("focusRemaining_" + root.name) : ""
                anchors.centerIn: parent
                variant: root.metricsLook.remaining
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                font.features: ({ "tnum": 1 })
                text: root.remaining
            }

            VitrailText {
                visible: root.showPhase && root.phase !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: VitrailTokens.gap("xs")
                width: Math.round(root.ringDiameter * 0.72)
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: VitrailTokens.color("muted")
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.phase
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            visible: root.editableMinutes && !root.running && root.showPresets
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.quickPresets

                delegate: Rectangle {
                    id: ringPresetChip

                    required property int modelData
                    readonly property bool activePreset: root.minutes === ringPresetChip.modelData

                    objectName: root.isRing ? ("focusPreset_" + root.name + "_" + ringPresetChip.modelData) : ""
                    implicitHeight: VitrailTokens.popup.pillHeight
                    implicitWidth: ringPresetText.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: height / 2
                    color: VitrailTokens.solid("primary", ringPresetChip.activePreset
                                                          ? VitrailTokens.popup.cardActiveAlpha
                                                          : VitrailTokens.popup.badgeAlpha)
                    border.width: 1
                    border.color: ringPresetChip.activePreset
                                  ? VitrailTokens.color("primary")
                                  : VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                    VitrailText {
                        id: ringPresetText

                        anchors.centerIn: parent
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: ringPresetChip.activePreset ? "bold" : "medium"
                        italic: root.italic
                        color: VitrailTokens.color("primary")
                        text: ringPresetChip.modelData + "m"
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.minutesEdited(ringPresetChip.modelData)
                    }
                }
            }
        }

        VitrailField {
            id: ringMinutesField

            objectName: root.isRing ? ("focusMinutes_" + root.name) : ""
            Layout.fillWidth: true
            visible: root.editableMinutes && !root.running && root.interactive
            size: root.size === "lg" ? "md" : "sm"
            label: root.minutesLabel
            text: String(root.minutes)
            onTextChanged: {
                if (!root.interactive || !root.isRing)
                    return
                var value = parseInt(ringMinutesField.text, 10)
                if (!isNaN(value) && value !== root.minutes)
                    root.minutesEdited(value)
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: VitrailTokens.gap("sm")

            VitrailButton {
                objectName: root.isRing ? ("focusToggle_" + root.name) : ""
                variant: root.running ? "tonal" : "flat"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                size: root.metricsLook.button
                icon: root.running ? "pause" : "play_arrow"
                text: root.running ? root.pauseText : root.startText
                enabled: root.interactive
                onClicked: root.running ? root.pauseRequested() : root.startRequested()
            }

            VitrailButton {
                objectName: root.isRing ? ("focusReset_" + root.name) : ""
                variant: "tonal"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                size: root.metricsLook.button
                tone: "secondary"
                icon: "restart_alt"
                text: root.resetText
                enabled: root.interactive
                onClicked: root.resetRequested()
            }
        }
    }

    // --- Card & Plain Styles ------------------------------------------------
    ColumnLayout {
        id: column

        visible: !root.isRing && !root.isPill
        x: VitrailTokens.gap(root.metricsLook.pad)
        y: VitrailTokens.gap(root.metricsLook.pad)
        width: root.width - 2 * VitrailTokens.gap(root.metricsLook.pad)
        spacing: VitrailTokens.gap("sm")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                implicitWidth: 24
                implicitHeight: 24
                radius: 12
                color: VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha)

                VitrailIcon {
                    anchors.centerIn: parent
                    icon: root.iconName
                    pixelSize: VitrailTokens.size("body")
                    tone: root.ringTone
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: root.metricsLook.title
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                elide: Text.ElideRight
                text: root.title
            }

            Rectangle {
                visible: root.showPhase && root.phase !== ""
                implicitHeight: VitrailTokens.popup.pillHeight
                implicitWidth: cardPhaseText.implicitWidth + 2 * VitrailTokens.popup.pillPadX
                radius: height / 2
                color: VitrailTokens.solid(root.ringTone, VitrailTokens.popup.badgeAlpha)

                VitrailText {
                    id: cardPhaseText

                    objectName: (!root.isRing && !root.isPill) ? ("focusPhase_" + root.name) : ""
                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color(root.ringTone)
                    text: root.phase
                }
            }
        }

        VitrailText {
            objectName: (!root.isRing && !root.isPill) ? ("focusRemaining_" + root.name) : ""
            variant: root.metricsLook.remaining
            family: root.fontFamily
            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
            italic: root.italic
            font.features: ({ "tnum": 1 })
            text: root.remaining
        }

        VitrailSlider {
            objectName: (!root.isRing && !root.isPill) ? ("focusProgress_" + root.name) : ""
            Layout.fillWidth: true
            readOnly: true
            continuous: true
            size: "thin"
            from: 0
            to: 1
            stepSize: 0
            value: root.progress
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.editableMinutes && !root.running && root.showPresets
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.quickPresets

                delegate: Rectangle {
                    id: cardPresetChip

                    required property int modelData
                    readonly property bool activePreset: root.minutes === cardPresetChip.modelData

                    objectName: (!root.isRing && !root.isPill)
                                ? ("focusPreset_" + root.name + "_" + cardPresetChip.modelData) : ""
                    implicitHeight: VitrailTokens.popup.pillHeight
                    implicitWidth: cardPresetText.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: height / 2
                    color: VitrailTokens.solid("primary", cardPresetChip.activePreset
                                                          ? VitrailTokens.popup.cardActiveAlpha
                                                          : VitrailTokens.popup.badgeAlpha)
                    border.width: 1
                    border.color: cardPresetChip.activePreset
                                  ? VitrailTokens.color("primary")
                                  : VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha)

                    VitrailText {
                        id: cardPresetText

                        anchors.centerIn: parent
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: cardPresetChip.activePreset ? "bold" : "medium"
                        italic: root.italic
                        color: VitrailTokens.color("primary")
                        text: cardPresetChip.modelData + "m"
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.minutesEdited(cardPresetChip.modelData)
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        VitrailField {
            id: minutesField

            objectName: (!root.isRing && !root.isPill) ? ("focusMinutes_" + root.name) : ""
            Layout.fillWidth: true
            visible: root.editableMinutes && !root.running && root.interactive
            size: root.size === "lg" ? "md" : "sm"
            label: root.minutesLabel
            text: String(root.minutes)
            onTextChanged: {
                if (!root.interactive || root.isRing || root.isPill)
                    return
                var value = parseInt(minutesField.text, 10)
                if (!isNaN(value) && value !== root.minutes)
                    root.minutesEdited(value)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            VitrailButton {
                objectName: (!root.isRing && !root.isPill) ? ("focusToggle_" + root.name) : ""
                variant: root.running ? "tonal" : "flat"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                size: root.metricsLook.button
                icon: root.running ? "pause" : "play_arrow"
                text: root.running ? root.pauseText : root.startText
                enabled: root.interactive
                onClicked: root.running ? root.pauseRequested() : root.startRequested()
            }

            VitrailButton {
                objectName: (!root.isRing && !root.isPill) ? ("focusReset_" + root.name) : ""
                variant: "text"
                fontFamily: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                size: root.metricsLook.button
                tone: "secondary"
                icon: "restart_alt"
                text: root.resetText
                enabled: root.interactive
                onClicked: root.resetRequested()
            }

            Item { Layout.fillWidth: true }
        }
    }

    // --- Pill Style ---------------------------------------------------------
    RowLayout {
        id: pillRow

        visible: root.isPill
        x: VitrailTokens.gap("sm")
        y: VitrailTokens.gap("sm")
        width: root.width - 2 * VitrailTokens.gap("sm")
        spacing: VitrailTokens.gap("sm")

        Item {
            implicitWidth: 34
            implicitHeight: 34

            VitrailRing {
                objectName: root.isPill ? ("focusProgress_" + root.name) : ""
                anchors.fill: parent
                value: root.progress
                startAngle: -90
                sweepSpan: 360
                strokeWidth: 3
                tone: root.ringTone
            }

            VitrailIcon {
                anchors.centerIn: parent
                icon: root.iconName
                pixelSize: VitrailTokens.size("body")
                tone: root.ringTone
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            VitrailText {
                objectName: root.isPill ? ("focusRemaining_" + root.name) : ""
                variant: "subtitle"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                font.features: ({ "tnum": 1 })
                elide: Text.ElideRight
                text: root.remaining
            }

            VitrailText {
                objectName: root.isPill ? ("focusPhase_" + root.name) : ""
                visible: root.showPhase && root.phase !== ""
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: VitrailTokens.color("muted")
                elide: Text.ElideRight
                text: root.phase
            }
        }

        VitrailButton {
            objectName: root.isPill ? ("focusToggle_" + root.name) : ""
            variant: root.running ? "tonal" : "flat"
            size: "sm"
            icon: root.running ? "pause" : "play_arrow"
            text: ""
            enabled: root.interactive
            onClicked: root.running ? root.pauseRequested() : root.startRequested()
        }

        VitrailButton {
            objectName: root.isPill ? ("focusReset_" + root.name) : ""
            variant: "plain"
            tone: "secondary"
            size: "sm"
            icon: "restart_alt"
            text: ""
            enabled: root.interactive
            onClicked: root.resetRequested()
        }
    }
}
