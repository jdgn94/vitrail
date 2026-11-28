import QtQuick
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "elements"
import "../../bar/elements.js" as Elements

// The Bar category's Elements tab: one block per bar element (the block files
// in shell/pages/elements/), grouped by what the element is about. Every block
// carries what every element shares (when it shows: always, or only while it
// has something to say) and its own options; the bar's elements themselves are
// placed in the in-place editor's Bar tab.
//
// A popup's gear lands here, on its element's block (`focusElement`).
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    // ~/.cache/vitrail: the Disks block reads the bar's drive list there.
    property string cacheDir: ""
    // The element whose block the page brings into view (a gear or a link).
    property string focusElement: ""

    // A block may send the user to the tab that owns a shared setting (the Do
    // Not Disturb applications live on Bar → Notifications).
    signal openCategory(string category, string tab)

    property var blocks: ({})

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    function register(elementId, item) {
        var next = Object.assign({}, page.blocks)
        next[elementId] = item
        page.blocks = next
    }

    function reveal() {
        var block = page.blocks[page.focusElement]
        if (block === undefined)
            return
        var point = block.mapToItem(column, 0, 0)
        scroller.contentY = Math.max(0, Math.min(point.y - VitrailTokens.gap("md"),
                                                 Math.max(0, scroller.contentHeight - scroller.height)))
    }

    onFocusElementChanged: Qt.callLater(page.reveal)
    Component.onCompleted: Qt.callLater(page.reveal)

    Flickable {
        id: scroller

        objectName: "barElementsScroller"

        anchors.fill: parent
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: column

            width: parent.width
            spacing: VitrailTokens.gap("xl")

            Repeater {
                model: Elements.PAGE_GROUPS

                delegate: ColumnLayout {
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("md")

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "title"
                        color: page.palette.primary
                        text: page.t("bar.elements.group." + modelData.key)
                    }

                    Repeater {
                        model: modelData.ids

                        delegate: ElementBlock {
                            required property string modelData

                            objectName: "barElementBlock-" + modelData
                            Layout.fillWidth: true
                            elementId: modelData
                            palette: page.palette
                            prefs: page.prefs
                            strings: page.strings
                            cacheDir: page.cacheDir
                            titled: true
                            onOpenCategory: function (category, tab) {
                                page.openCategory(category, tab)
                            }

                            Component.onCompleted: page.register(modelData, this)
                        }
                    }
                }
            }

            // The clock is not a BarElementBase button: it has no group in the
            // table, so its block closes the page.
            ElementBlock {
                objectName: "barElementBlock-clock"
                Layout.fillWidth: true
                elementId: "clock"
                palette: page.palette
                prefs: page.prefs
                strings: page.strings
                cacheDir: page.cacheDir
                titled: true
                onOpenCategory: function (category, tab) {
                    page.openCategory(category, tab)
                }

                Component.onCompleted: page.register("clock", this)
            }
        }
    }
}
