import QtQuick
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../../bar/disks/disks.js" as Disks

// Settings → Bar elements → Disks → "Mount at start": one switch per internal
// data drive, writing `disksBootMount` (the drive's UUID; Disks.withBootDrive
// also drops any label or node typed for it before). The settings window
// cannot ask udisks, so the drives come from the file the bar's own
// `vitrail.disks state` keeps, `disks.json` in the cache folder (only the
// internal drives, rewritten only when they change). An entry that names no
// known drive (typed by hand, or a drive not connected now) keeps a row with a
// remove button. Without the file (the bar has not run yet) the list is the
// typed entries and a field to add one, as before.
ColumnLayout {
    id: root

    property var palette
    property var prefs
    property var strings: ({})
    // The window's cache folder (~/.cache/vitrail); empty reads nothing.
    property string cacheDir: ""
    // The text of disks.json; empty or unreadable is "no list".
    property string cacheText: ""

    readonly property var drives: Disks.bootDrives(root.cacheText)
    readonly property bool listed: root.drives !== null
    readonly property var stray: Disks.strayBoot(root.prefs.disksBootMount, root.drives || [])

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function read() {
        if (root.cacheDir === "")
            return
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState === XMLHttpRequest.DONE)
                root.cacheText = String(request.responseText || "")
        }
        request.open("GET", "file://" + root.cacheDir + "/disks.json?_=" + Date.now())
        request.send()
    }

    Component.onCompleted: root.read()
    onCacheDirChanged: root.read()

    Layout.fillWidth: true
    spacing: VitrailTokens.gap("sm")

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: root.t("bar.disks.boot")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: root.t(root.listed ? "bar.disks.boot.help" : "bar.disks.boot.missing")
    }

    Repeater {
        model: root.drives || []

        delegate: VitrailSettingRow {
            id: drive

            required property var modelData

            objectName: "disksBootDrive"

            Layout.fillWidth: true
            icon: "hard_drive"
            label: Disks.nameOf(drive.modelData)
            description: [Disks.humanSize(drive.modelData.size)].concat(Disks.details(drive.modelData))
                         .concat([String(drive.modelData.name || "")]).join(" · ")
            foreground: root.palette.foreground
            muted: root.palette.muted

            VitrailSwitch {
                objectName: "disksBootSwitch"
                checked: Disks.bootWanted(root.prefs.disksBootMount, drive.modelData)
                foreground: root.palette.foreground
                accent: root.palette.primary
                onToggled: function (value) {
                    root.prefs.disksBootMount = Disks.withBootDrive(root.prefs.disksBootMount, drive.modelData, value)
                }
            }
        }
    }

    VitrailText {
        objectName: "disksBootNone"

        Layout.fillWidth: true
        visible: root.listed && root.drives.length === 0
        variant: "label"
        text: root.t("bar.disks.boot.none")
    }

    Repeater {
        model: root.stray

        delegate: VitrailSettingRow {
            id: startup

            required property string modelData

            objectName: "disksBootEntry"

            Layout.fillWidth: true
            icon: "storage"
            label: startup.modelData
            description: root.listed ? root.t("bar.disks.boot.stray") : ""
            foreground: root.palette.foreground
            muted: root.palette.muted

            VitrailButton {
                objectName: "disksBootRemove"

                variant: "text"
                tone: "error"
                icon: "delete"
                onClicked: root.prefs.disksBootMount = Disks.withBoot(root.prefs.disksBootMount, startup.modelData, false)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: !root.listed && root.stray.length === 0
        variant: "label"
        text: root.t("bar.disks.boot.empty")
    }

    RowLayout {
        Layout.fillWidth: true
        visible: !root.listed
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: bootField

            Layout.fillWidth: true
            label: root.t("bar.disks.boot.add")
        }

        VitrailButton {
            objectName: "disksBootAdd"

            Layout.alignment: Qt.AlignBottom
            variant: "tonal"
            icon: "add"
            text: root.t("action.add")
            enabled: bootField.text.trim() !== ""
            onClicked: {
                root.prefs.disksBootMount = Disks.withBoot(root.prefs.disksBootMount, bootField.text, true)
                bootField.text = ""
            }
        }
    }
}
