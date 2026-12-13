import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../launcher/commands.js" as Commands
import "updates.js" as Updates

// The updates element's popup: one card per enabled source with its count and
// its rows (`name  from → to`), the failures as a calm line each, a refresh,
// and one Update button beside the gear that updates every source at once in a
// kitty terminal. The rows a source cannot fit become "and N more". The gear
// opens the element's block in the editor's Bar tab.
Item {
    id: root

    property var strings: ({})
    property var snapshot: ({})

    signal settingsRequested()
    // Every source's command, quoted and joined for one shell line: the shell
    // opens it in a terminal.
    signal updateAllRequested(string line)
    signal refreshRequested()

    readonly property bool ready: Updates.ready(root.snapshot)
    readonly property var sourceList: Updates.sourcesOf(root.snapshot)
    readonly property int totalCount: Updates.total(root.snapshot)
    // About two full cards fit before the list starts to scroll.
    readonly property real listMax: VitrailTokens.size("display") * 12

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    // One shell line out of every source's command, quoted, so a single
    // terminal window updates all of them in order.
    function updateLine() {
        var list = Updates.allCommands(root.snapshot)
        var parts = []
        for (var i = 0; i < list.length; i++) {
            var words = []
            for (var j = 0; j < list[i].length; j++)
                words.push(Commands.quote(list[i][j]))
            parts.push(words.join(" "))
        }
        return parts.join(" && ")
    }

    implicitWidth: 380
    implicitHeight: body.implicitHeight

    ColumnLayout {
        id: body

        anchors.fill: parent
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            icon: "update"
            title: root.t("bar.widget.updates")
            badge: root.ready && root.totalCount > 0 ? String(root.totalCount) : ""
            tone: root.ready && root.totalCount > 0 ? "primary" : "muted"

            VitrailButton {
                objectName: "refresh"

                Layout.alignment: Qt.AlignTop
                variant: "plain"
                tone: "secondary"
                size: "sm"
                icon: "refresh"
                onClicked: root.refreshRequested()
            }

            VitrailButton {
                objectName: "updateAll"

                Layout.alignment: Qt.AlignTop
                variant: "tonal"
                tone: "primary"
                size: "sm"
                icon: "update"
                text: root.t("bar.updates.update")
                visible: root.ready && root.updateLine() !== ""
                onClicked: root.updateAllRequested(root.updateLine())
            }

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
            text: root.t("bar.updates.unreadable")
        }

        Flickable {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(blocks.implicitHeight, root.listMax)
            visible: root.ready && root.sourceList.length > 0
            contentWidth: width
            contentHeight: blocks.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: blocks

                width: list.width
                spacing: VitrailTokens.popup.cardGap

                Repeater {
                    model: root.sourceList

                    delegate: PopupCard {
                        id: block

                        required property string modelData

                        readonly property var rows: Updates.entries(root.snapshot, block.modelData)
                        readonly property string failure: Updates.errorOf(root.snapshot, block.modelData)
                        readonly property int hiddenRows: Updates.hidden(block.rows)

                        objectName: "sourceBlock"

                        icon: "update"
                        active: block.rows.length > 0
                        tone: block.failure !== "" ? "error" : (block.active ? "primary" : "muted")
                        title: root.t("bar.updates.source." + block.modelData)
                        caption: root.t(block.rows.length === 1 ? "bar.updates.tooltip.one" : "bar.updates.tooltip")
                                 .replace("%1", block.rows.length)

                        Repeater {
                            model: Updates.shown(block.rows)

                            delegate: RowLayout {
                                required property var modelData

                                objectName: "updateRow"

                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "body"
                                    elide: Text.ElideRight
                                    text: modelData.name || ""
                                }

                                VitrailText {
                                    variant: "label"
                                    text: Updates.versions(modelData)
                                }
                            }
                        }

                        VitrailText {
                            objectName: "more"

                            Layout.fillWidth: true
                            visible: block.hiddenRows > 0
                            variant: "label"
                            text: root.t("bar.updates.more").replace("%1", block.hiddenRows)
                        }

                        VitrailText {
                            objectName: "sourceError"

                            Layout.fillWidth: true
                            visible: block.failure !== ""
                            variant: "label"
                            wrapMode: Text.WordWrap
                            text: block.failure
                        }

                    }
                }
            }
        }

        VitrailText {
            Layout.fillWidth: true
            visible: root.ready && root.snapshot.checkedAt !== undefined
            variant: "label"
            text: root.t("bar.updates.checked").replace("%1",
                Qt.formatTime(new Date(root.snapshot.checkedAt), "HH:mm"))
        }
    }
}
