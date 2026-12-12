import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "downloads.js" as Downloads

// The downloads element's popup: one row per running download with the same
// honest bar the notification card draws (determinate only when the downloader
// reserved a total, a sliding bar and the word "measuring" otherwise), its
// size, speed and elapsed time, and Open folder / Open file / Cancel; then the
// recent finished ones with their final name, size and the same two ways to
// open them. `downloadsRecent` says how many of those the list keeps. A calm
// line stands in when there is nothing, never an empty card. The gear opens
// the element's block in the editor's Bar tab.
Item {
    id: root

    property var strings: ({})
    property var snapshot: ({})
    // The `downloadsRecent` preference: how many finished rows the popup keeps.
    property int recentLimit: Downloads.RECENT_DEFAULT
    // The `downloadsShowSeeding` preference: list sharing torrents too.
    property bool showSeeding: true

    signal settingsRequested()
    // The element deletes and moves nothing itself: the shell answers these.
    signal openFolderRequested(string path)
    signal openFileRequested(string path)
    signal cancelRequested(string path)

    readonly property bool ready: Downloads.ready(root.snapshot)
    readonly property var downloadingRows: Downloads.downloading(root.snapshot)
    readonly property var seedingRows: root.showSeeding ? Downloads.seeding(root.snapshot) : []
    readonly property var recentRows: Downloads.recent(root.snapshot, root.recentLimit)
    readonly property int activeCount: root.downloadingRows.length + root.seedingRows.length
    readonly property bool empty: root.ready && root.activeCount === 0
                                  && root.recentRows.length === 0
    // About eight rows fit before the list scrolls.
    readonly property real listMax: VitrailTokens.size("display") * 8

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    implicitWidth: 400
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: "download"
            title: root.t("bar.widget.downloads")
            badge: root.ready && root.activeCount > 0 ? String(root.activeCount) : ""
            tone: root.ready && root.activeCount > 0 ? "primary" : "muted"

            VitrailPopupGear {
                Layout.alignment: Qt.AlignTop
                onClicked: root.settingsRequested()
            }
        }

        VitrailText {
            objectName: "unavailable"

            Layout.fillWidth: true
            visible: !root.ready
            variant: "body"
            wrapMode: Text.WordWrap
            text: root.t("bar.downloads.unreadable")
        }

        Flickable {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(content.implicitHeight, root.listMax)
            visible: root.ready
            contentWidth: width
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: content

                width: list.width
                spacing: VitrailTokens.popup.cardGap

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.downloadingRows.length > 0
                    variant: "label"
                    text: root.t("bar.downloads.active")
                }

                Repeater {
                    model: root.downloadingRows

                    delegate: DownloadRow {
                        required property var modelData

                        Layout.fillWidth: true
                        download: modelData
                        strings: root.strings
                        onOpenFolderRequested: function (path) { root.openFolderRequested(path) }
                        onOpenFileRequested: function (path) { root.openFileRequested(path) }
                        onCancelRequested: function (path) { root.cancelRequested(path) }
                    }
                }

                VitrailText {
                    objectName: "seedingHeader"

                    Layout.fillWidth: true
                    visible: root.seedingRows.length > 0
                    variant: "label"
                    text: root.t("bar.downloads.seeding")
                }

                Repeater {
                    model: root.seedingRows

                    delegate: DownloadRow {
                        required property var modelData

                        Layout.fillWidth: true
                        download: modelData
                        strings: root.strings
                        onOpenFolderRequested: function (path) { root.openFolderRequested(path) }
                        onOpenFileRequested: function (path) { root.openFileRequested(path) }
                        onCancelRequested: function (path) { root.cancelRequested(path) }
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.recentRows.length > 0
                    variant: "label"
                    text: root.t("bar.downloads.recent")
                }

                Repeater {
                    model: root.recentRows

                    delegate: Rectangle {
                        id: finished

                        required property var modelData

                        objectName: "recentRow"

                        Layout.fillWidth: true
                        implicitHeight: finishedContent.implicitHeight + 2 * VitrailTokens.popup.cardPadY
                        radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                        color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                        border.width: 1
                        border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                        RowLayout {
                            id: finishedContent

                            anchors.fill: parent
                            anchors.leftMargin: VitrailTokens.gap("md")
                            anchors.rightMargin: VitrailTokens.gap("md")
                            anchors.topMargin: VitrailTokens.popup.cardPadY
                            anchors.bottomMargin: VitrailTokens.popup.cardPadY
                            spacing: VitrailTokens.gap("sm")

                            DownloadIcon {
                                Layout.alignment: Qt.AlignVCenter
                                icon: String(finished.modelData.icon || "")
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "body"
                                elide: Text.ElideRight
                                text: String(finished.modelData.name || "")
                            }

                            VitrailText {
                                objectName: "recentSize"

                                variant: "label"
                                opacity: 0.7
                                text: Downloads.humanSize(finished.modelData.size)
                            }

                            VitrailButton {
                                objectName: "openFolder"

                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "folder_open"
                                enabled: String(finished.modelData.folder || "") !== ""
                                onClicked: root.openFolderRequested(String(finished.modelData.folder))
                            }

                            VitrailButton {
                                objectName: "openFile"

                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "open_in_new"
                                onClicked: root.openFileRequested(String(finished.modelData.path))
                            }
                        }
                    }
                }

                VitrailText {
                    objectName: "empty"

                    Layout.fillWidth: true
                    visible: root.empty
                    variant: "body"
                    wrapMode: Text.WordWrap
                    text: root.t("bar.downloads.empty")
                }
            }
        }
    }
}
