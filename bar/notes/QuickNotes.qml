pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "notes.js" as Notes

// Quick notes & checklist widget: quick-capture input, checklist/sticky/card
// presentations, and live persistence through notes.js.
Item {
    id: root

    property var strings: ({})
    // The stored text: JSON array of strings or { text, at, done } objects.
    property string text: ""
    // How many notes the widget lists.
    property int visibleCount: 3
    // sm / md / lg: "md" keeps the panel's compact field and buttons; "lg"
    // gives them the next size up.
    property string size: "md"
    // card / checklist / sticky / plain / minimal.
    property string style: ""
    // The widget's own typography; empty values keep the variant's look.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    // Desktop / Studio options.
    property real bgOpacity: 1.0
    property bool framed: false
    property bool showInput: true
    property bool showCounter: true
    property string stickyTone: "warning"
    property bool previewSample: false
    property bool interactive: true

    signal noteAdded(string note)
    signal noteRemoved(int index)
    signal noteToggled(int index)
    signal completedCleared()

    readonly property string effectiveStyle: root.style !== "" ? root.style : "card"
    readonly property string effectiveText: (root.text === "" && root.previewSample) ? Notes.sampleNotes() : root.text
    readonly property var shownList: Notes.shownEntries(root.effectiveText, root.visibleCount)
    readonly property var noteStats: Notes.stats(root.effectiveText)
    readonly property bool isSticky: root.effectiveStyle === "sticky"
    readonly property bool isChecklist: root.effectiveStyle === "checklist"
    readonly property var toneFamily: VitrailVariants.tone[root.stickyTone] || VitrailVariants.tone.warning
    readonly property color accentTone: VitrailTokens.color(root.toneFamily.role, VitrailTokens.color("primary", "#a8c7fa"))
    readonly property bool showFrame: (root.framed || root.isSticky)
                                      && root.effectiveStyle !== "plain"
                                      && root.effectiveStyle !== "minimal"
    readonly property color primaryAccent: VitrailTokens.color("primary", "#a8c7fa")
    readonly property color headerAccent: root.isSticky ? root.accentTone : root.primaryAccent

    implicitWidth: 300
    implicitHeight: frameBox.implicitHeight

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Item {
        id: frameBox

        readonly property real pad: root.showFrame ? VitrailTokens.gap("md") : 0

        anchors.fill: parent
        implicitWidth: 300
        implicitHeight: innerCol.implicitHeight + 2 * frameBox.pad

        Rectangle {
            id: frameBg

            anchors.fill: parent
            visible: root.showFrame
            radius: Math.round(VitrailTokens.radius * 0.9)
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: root.isSticky
                   ? Qt.tint(VitrailTokens.color("surface", "#1d2024"),
                             Qt.alpha(root.accentTone, VitrailTokens.dark ? 0.22 : 0.16))
                   : VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: root.isSticky
                          ? Qt.alpha(root.accentTone, 0.35)
                          : VitrailTokens.solid("foreground", 0.14)

            Rectangle {
                visible: root.isSticky
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 4
                topLeftRadius: frameBg.radius
                topRightRadius: frameBg.radius
                bottomLeftRadius: 0
                bottomRightRadius: 0
                color: root.accentTone
            }
        }

        ColumnLayout {
            id: innerCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: frameBox.pad
            spacing: VitrailTokens.gap("xs")

            RowLayout {
                Layout.fillWidth: true
                visible: root.showFrame
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 12
                    color: Qt.alpha(root.headerAccent, 0.16)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 14
                        icon: root.isChecklist ? "task_alt" : "edit_note"
                        color: root.headerAccent
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    variant: "body"
                    fontWeight: "demibold"
                    family: root.fontFamily
                    italic: root.italic
                    elide: Text.ElideRight
                    text: root.t("panel.widget.notes")
                }

                Rectangle {
                    visible: root.showCounter && root.noteStats.total > 0
                    implicitHeight: counterLabel.implicitHeight + 4
                    implicitWidth: counterLabel.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: height / 2
                    color: Qt.alpha(root.headerAccent, 0.16)

                    VitrailText {
                        id: counterLabel

                        objectName: "quickNotesCounter"
                        anchors.centerIn: parent
                        variant: "label"
                        fontWeight: "demibold"
                        color: root.headerAccent
                        text: root.isChecklist
                              ? (root.noteStats.done + "/" + root.noteStats.total)
                              : String(root.noteStats.total)
                    }
                }

                VitrailButton {
                    objectName: "quickNotesClearDone"
                    visible: root.isChecklist && root.noteStats.done > 0
                    variant: "plain"
                    size: "sm"
                    tone: "secondary"
                    icon: "delete_sweep"
                    enabled: root.interactive
                    onClicked: root.completedCleared()
                }
            }

            Rectangle {
                visible: root.isChecklist && root.noteStats.total > 0
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: VitrailTokens.solid("foreground", 0.12)

                Rectangle {
                    height: parent.height
                    width: parent.width * (root.noteStats.total > 0 ? root.noteStats.done / root.noteStats.total : 0)
                    radius: 2
                    color: root.primaryAccent

                    Behavior on width {
                        NumberAnimation {
                            duration: VitrailTokens.duration("fast")
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            VitrailField {
                id: field

                objectName: "quickNoteField"
                Layout.fillWidth: true
                visible: root.showInput || root.effectiveStyle === "minimal"
                enabled: root.interactive
                size: root.size === "lg" ? "md" : "sm"
                leadingIcon: root.isChecklist ? "task_alt" : "edit_note"
                placeholder: root.t("notes.placeholder")
                onAccepted: {
                    root.noteAdded(field.text)
                    field.text = ""
                }
            }

            Repeater {
                model: root.shownList

                delegate: RowLayout {
                    id: noteRow

                    required property var modelData
                    required property int index

                    visible: root.effectiveStyle !== "minimal"
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: "quickNoteCheck" + noteRow.index
                        visible: root.isChecklist
                        variant: "plain"
                        size: root.size === "lg" ? "md" : "sm"
                        tone: noteRow.modelData.done ? "primary" : "secondary"
                        icon: noteRow.modelData.done ? "check_box" : "check_box_outline_blank"
                        enabled: root.interactive
                        onClicked: root.noteToggled(noteRow.index)
                    }

                    Rectangle {
                        visible: !root.isChecklist && root.effectiveStyle !== "plain"
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 5
                        implicitHeight: 5
                        radius: 2.5
                        color: root.headerAccent
                    }

                    VitrailText {
                        objectName: "quickNote" + noteRow.index
                        Layout.fillWidth: true
                        variant: "content"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        font.strikeout: root.isChecklist && noteRow.modelData.done
                        opacity: (root.isChecklist && noteRow.modelData.done) ? 0.55 : 1.0
                        elide: Text.ElideRight
                        text: noteRow.modelData.text
                    }

                    VitrailButton {
                        variant: "plain"
                        visible: root.effectiveStyle !== "plain"
                        fontFamily: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        tone: "secondary"
                        size: root.size === "lg" ? "md" : "sm"
                        icon: "close"
                        enabled: root.interactive
                        onClicked: root.noteRemoved(noteRow.index)
                    }
                }
            }

            VitrailText {
                objectName: "quickNotesEmpty"
                visible: root.showFrame && root.effectiveStyle !== "minimal" && root.shownList.length === 0
                Layout.fillWidth: true
                variant: "label"
                color: VitrailTokens.color("muted", "#9aa0a6")
                wrapMode: Text.WordWrap
                text: root.t("notes.empty")
            }
        }
    }
}
