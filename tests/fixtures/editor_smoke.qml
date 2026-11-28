import Quickshell
import QtQuick
import "bar"
import "bar/desktop"

// Loaded by tests/qml_smoke.sh inside a real (offscreen) Quickshell process.
// The editor's Bar tab draws the bar's preview with the shell's own element
// components (a Loader per element) and the three columns of rows; a component
// the shell cannot resolve leaves the strip empty with only a console warning,
// which the QML unit tests (Qt's engine imports the folders implicitly) cannot
// catch.
ShellRoot {
    id: root

    function findItem(item, name) {
        if (!item)
            return null
        if (item.objectName === name)
            return item
        var kids = item.children || []
        for (var i = 0; i < kids.length; i++) {
            var found = root.findItem(kids[i], name)
            if (found)
                return found
        }
        return null
    }

    // A stand-in for the shell's widget components.
    Component {
        id: face

        BarElementBase {
            icon: "circle"
        }
    }

    Item {
        id: host

        width: 1280
        height: 800

        DesktopEditMode {
            anchors.fill: parent
            active: true
            tab: "bar"
            strings: ({})
            componentFor: function (id) { return face }
            entryVisible: function (entry) { return true }
        }
    }

    Timer {
        interval: 2500
        running: true

        onTriggered: {
            var preview = root.findItem(host, "barPreviewElement-clock")
            var row = root.findItem(host, "editorBarEntry-clock")
            if (preview === null || row === null) {
                console.log("editor smoke: the preview or the rows did not load")
                Qt.exit(1)
                return
            }
            console.log("editor smoke: loaded")
            Qt.quit()
        }
    }
}
