pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "../kit"

// A tray app's context menu as a bar popout: M3E segmented card groups
// separated by clean vertical gaps, circular icon/check badges, dimmed
// disabled entries and sliding submenus with a rounded back header.
StackView {
    id: root

    required property var handle
    property var strings: ({})

    signal done()

    implicitWidth: root.currentItem ? root.currentItem.implicitWidth : 0
    implicitHeight: root.currentItem ? root.currentItem.implicitHeight : 0

    initialItem: TrayMenuLevel {
        handle: root.handle
        strings: root.strings
        onSubmenuRequested: function (entry) { root.push(submenu, { handle: entry, nested: true }) }
        onBackRequested: root.pop()
        onDone: root.done()
    }

    pushEnter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base") }
        NumberAnimation { property: "x"; from: VitrailTokens.gap("lg"); to: 0; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
    }
    pushExit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
    }
    popEnter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base") }
    }
    popExit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
        NumberAnimation { property: "x"; to: VitrailTokens.gap("lg"); duration: VitrailTokens.duration("fast") }
    }

    Component {
        id: submenu

        TrayMenuLevel {
            strings: root.strings
            onSubmenuRequested: function (entry) { root.push(submenu, { handle: entry, nested: true }) }
            onBackRequested: root.pop()
            onDone: root.done()
        }
    }
}
