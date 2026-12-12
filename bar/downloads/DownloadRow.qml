import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "downloads.js" as Downloads

// One running transfer, downloading or seeding. An upload hides the progress
// track, percentage and Cancel: a torrent belongs to its client and its files
// are already complete. The row only draws; the popup owns the three signals.
Rectangle {
    id: root

    required property var download
    property var strings: ({})

    readonly property bool uploading: !!root.download && root.download.direction === "up"
    readonly property int percent: Downloads.percentOf(root.download)

    objectName: root.uploading ? "seedRow" : "downloadRow"

    Layout.fillWidth: true
    implicitHeight: downloadContent.implicitHeight + 2 * VitrailTokens.popup.cardPadY
    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

    signal openFolderRequested(string path)
    signal openFileRequested(string path)
    signal cancelRequested(string path)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    ColumnLayout {
        id: downloadContent

        anchors.fill: parent
        anchors.leftMargin: VitrailTokens.gap("md")
        anchors.rightMargin: VitrailTokens.gap("md")
        anchors.topMargin: VitrailTokens.popup.cardPadY
        anchors.bottomMargin: VitrailTokens.popup.cardPadY
        spacing: VitrailTokens.gap("xs")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")

            DownloadIcon {
                Layout.alignment: Qt.AlignVCenter
                icon: String(root.download.icon || "")
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "label"
                elide: Text.ElideRight
                text: String(root.download.name || "")
            }

            VitrailIcon {
                visible: root.uploading
                icon: "upload"
                tone: "primary"
            }

            VitrailText {
                objectName: "percent"

                visible: !root.uploading && root.percent >= 0
                variant: "label"
                text: !root.uploading && root.percent >= 0 ? root.percent + "%" : ""
            }

            VitrailText {
                objectName: "measuring"

                visible: !root.uploading && root.percent < 0
                variant: "label"
                opacity: 0.7
                text: root.t("bar.downloads.measuring")
            }
        }

        // The same bar as the notification card: the fill grows from the left
        // when the total is known, and slides when it is not. No percentage is
        // invented either way. An upload has nothing to fill: it is complete.
        Item {
            id: track

            objectName: "bar"

            Layout.fillWidth: true
            implicitHeight: VitrailTokens.slider.thin
            visible: !root.uploading

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: VitrailTokens.solid("foreground", 0.15)
            }

            Rectangle {
                id: progress

                height: parent.height
                radius: height / 2
                color: VitrailTokens.color("primary")
                width: root.percent >= 0 ? parent.width * root.percent / 100
                                         : parent.width * 0.25
                visible: String(root.download.state || "") !== "cancelling"
            }

            Binding {
                target: progress
                property: "x"
                value: 0
                when: root.percent >= 0 || String(root.download.state || "") === "cancelling"
                restoreMode: Binding.RestoreNone
            }

            SequentialAnimation {
                running: root.percent < 0 && String(root.download.state || "") !== "cancelling"
                loops: Animation.Infinite

                NumberAnimation {
                    target: progress
                    property: "x"
                    from: 0
                    to: Math.max(0, track.width - progress.width)
                    duration: VitrailTokens.duration("slow")
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    target: progress
                    property: "x"
                    from: Math.max(0, track.width - progress.width)
                    to: 0
                    duration: VitrailTokens.duration("slow")
                    easing.type: Easing.InOutCubic
                }
            }
        }

        VitrailText {
            objectName: "stats"

            Layout.fillWidth: true
            variant: "label"
            opacity: 0.7
            elide: Text.ElideRight
            text: Downloads.stateText(root.download, root.t) !== ""
                  ? Downloads.stateText(root.download, root.t)
                  : Downloads.stats(root.download, root.t)
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: VitrailTokens.gap("sm")

            VitrailButton {
                objectName: "openFolder"

                variant: "tonal"
                tone: "secondary"
                size: "sm"
                icon: "folder_open"
                text: root.t("downloads.action.folder")
                enabled: String(root.download.folder || "") !== ""
                onClicked: root.openFolderRequested(String(root.download.folder))
            }

            VitrailButton {
                objectName: "openFile"

                variant: "tonal"
                tone: "secondary"
                size: "sm"
                icon: "open_in_new"
                text: root.t("downloads.action.file")
                enabled: root.download.finalExists === true
                onClicked: root.openFileRequested(String(root.download.final))
            }

            VitrailButton {
                objectName: "cancel"

                variant: "tonal"
                tone: "error"
                size: "sm"
                icon: "close"
                text: root.t("downloads.action.cancel")
                // A torrent belongs to its client, and an upload has no part
                // file to remove: neither offers Cancel.
                visible: !root.uploading && root.download.torrent !== true
                onClicked: root.cancelRequested(String(root.download.path))
            }
        }
    }
}
