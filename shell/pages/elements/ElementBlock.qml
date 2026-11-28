import QtQuick
import QtQuick.Layouts
import "registry.js" as Registry

// One element's settings in the Bar category's Elements tab: the block file
// that draws it (`<Id>Settings.qml`, from registry.js), handed the palette,
// the preferences and the words, and the one signal a block may raise (a
// shared setting that lives on another tab of the page).
//
// `prefs` is the settings window's QSettings view (shell/Prefs.qml): reading
// `prefs.<key>` reads the file and writing one persists it, as every page.
ColumnLayout {
    id: root

    property string elementId: ""
    property var palette
    property var prefs
    property var strings: ({})
    // ~/.cache/vitrail: the Disks block reads the bar's drive list there.
    property string cacheDir: ""
    // The block draws its own glyph and title: the page has no row around it.
    property bool titled: true

    signal openCategory(string category, string tab)

    spacing: 0

    Loader {
        id: loader

        Layout.fillWidth: true
        // Only the open row loads its block; the rest stay unbuilt.
        active: root.visible
        source: Registry.file(root.elementId) === "" ? "" : Registry.file(root.elementId)

        Binding {
            target: loader.item
            property: "palette"
            value: root.palette
            when: loader.item !== null
        }

        Binding {
            target: loader.item
            property: "prefs"
            value: root.prefs
            when: loader.item !== null
        }

        Binding {
            target: loader.item
            property: "strings"
            value: root.strings
            when: loader.item !== null
        }

        Binding {
            target: loader.item
            property: "cacheDir"
            value: root.cacheDir
            when: loader.item !== null
        }

        // The page names the block; the title is part of its design.
        Binding {
            target: loader.item
            property: "titled"
            value: root.titled
            when: loader.item !== null
        }
    }

    Connections {
        target: loader.item
        ignoreUnknownSignals: true

        function onOpenCategory(category, tab) {
            root.openCategory(category, tab)
        }
    }
}

